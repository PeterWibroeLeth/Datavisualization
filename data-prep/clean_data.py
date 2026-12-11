#!/usr/bin/env python3
"""Clean the raw FAA wildlife-strike export into the Group 9 project subset.

Input : resources/data.xlsx  (raw FAA export, 357k rows x 102 cols, git-ignored)
Output: dashboard/data/clean.csv (TX/CA/NY/IL, 1990-2025, kept columns, fixed types)
        data-prep/clean_summary.txt  (row counts + missing % per column, for the report)

Uses only the Python standard library (streams the sheet XML, so no pandas needed).
Run from the repo root:  python3 data-prep/clean_data.py   (takes ~10 min)

Every step implements a decision in .claude/skills/dv-coach/references/dataset-codebook.md
(the corrected variable types asked for in the proposal feedback):
  1. Filter: STATE in {TX, CA, NY, IL} and INCIDENT_YEAR <= 2025 (2026 is a partial year).
  2. Keep ~70 relevant columns; drop constant, >95%-missing, free-text, ID/duplicate
     and reporting-metadata columns (reasons listed in the codebook).
  3. Fix storage types:
     - INCIDENT_DATE -> ISO date (YYYY-MM-DD)
     - TIME "HH:MM" -> kept, plus derived HOUR (0-23); blank strings -> missing
     - NUM_STRUCK, AC_MASS -> text (ordinal classes, not numbers)
     - 0/1 flags (INDICATED_DAMAGE, STR_*, DAM_*, ING_*) -> TRUE/FALSE (categorical nominal)
     - DAMAGE_LEVEL codes N/M/M?/S/D -> None/Minor/Uncertain/Substantial/Destroyed
       ("M?" kept as its own level "Uncertain"; order it as an ordered factor in R)
  4. Hidden unknowns -> missing: OPERATOR/AIRCRAFT "UNKNOWN", WARNED "Unknown".
     Species "Unknown bird ..." is kept as text, flagged by SPECIES_KNOWN = FALSE.
  5. Derived: FLYWAY from STATE (TX Central, CA Pacific, NY Atlantic, IL Mississippi).
  6. Coordinate fixes: two airports carry wrong coordinates in the FAA export (Del Rio TX
     was placed in Iowa, Naper Aero IL in Oregon). They are replaced with the FAA airport
     reference points (AirNav), and every airport is checked against its state's bounding
     box, so a new bad coordinate shows up in the summary instead of on the map.
"""
import csv, datetime, re, zipfile, os
import xml.etree.ElementTree as ET
from collections import Counter

RAW = 'resources/data.xlsx'
OUT = 'dashboard/data/clean.csv'
SUMMARY = 'data-prep/clean_summary.txt'
STATES = {'TX': 'Central', 'CA': 'Pacific', 'NY': 'Atlantic', 'IL': 'Mississippi'}
MAX_YEAR = 2025

PARTS = ['RAD', 'WINDSHLD', 'NOSE', 'ENG1', 'ENG2', 'ENG3', 'ENG4', 'PROP',
         'WING_ROT', 'FUSE', 'LG', 'TAIL', 'LGHTS', 'OTHER']
FLAGS = (['INDICATED_DAMAGE']
         + [f'{p}_{x}' for x in PARTS for p in ('STR', 'DAM')]
         + [f'ING_ENG{i}' for i in range(1, 5)])

OUT_COLS = (['INDEX_NR', 'INCIDENT_DATE', 'INCIDENT_YEAR', 'INCIDENT_MONTH', 'TIME', 'HOUR',
             'TIME_OF_DAY', 'AIRPORT_ID', 'AIRPORT', 'LATITUDE', 'LONGITUDE', 'STATE', 'FLYWAY',
             'OPERATOR', 'AIRCRAFT', 'AC_CLASS', 'AC_MASS', 'NUM_ENGS', 'PHASE_OF_FLIGHT',
             'HEIGHT', 'SPEED', 'DISTANCE', 'SKY', 'PRECIPITATION', 'SPECIES_ID', 'SPECIES',
             'SPECIES_KNOWN', 'SIZE', 'NUM_STRUCK', 'WARNED', 'INDICATED_DAMAGE', 'DAMAGE_LEVEL',
             'EFFECT', 'COST_REPAIRS_INFL_ADJ', 'SOURCE']
            + [f for f in FLAGS if f != 'INDICATED_DAMAGE'])

DAMAGE = {'N': 'None', 'M': 'Minor', 'M?': 'Uncertain', 'S': 'Substantial', 'D': 'Destroyed'}
NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
EXCEL_EPOCH = datetime.date(1899, 12, 30)

# Wrong coordinates in the FAA export -> FAA airport reference point (airnav.com, Dec 2026)
COORD_FIX = {
    'KDRT': ('29.374207', '-100.927157'),  # Del Rio Intl, TX (export: 41.53, -93.66 = Iowa)
    'LL10': ('41.736278', '-88.20275'),    # Naper Aero Club, IL (export: 42.16, -121.73 = Oregon)
}
# Rough state bounding boxes (lat_min, lat_max, lon_min, lon_max) for the sanity check
STATE_BBOX = {'TX': (25.5, 36.6, -106.7, -93.4), 'CA': (32.4, 42.1, -124.5, -114.0),
              'NY': (40.4, 45.1, -79.8, -71.8), 'IL': (36.9, 42.6, -91.6, -87.4)}


def col_index(ref):
    n = 0
    for ch in re.match(r'[A-Z]+', ref).group():
        n = n * 26 + ord(ch) - 64
    return n - 1


def num(s):
    """Tidy a numeric cell: '12.0' -> '12'. Non-numbers are returned unchanged."""
    try:
        f = float(s)
    except ValueError:
        return s
    return str(int(f)) if f.is_integer() else repr(f)


def to_date(s):
    if re.fullmatch(r'\d{4}-\d{2}-\d{2}.*', s):
        return s[:10]
    try:  # Excel serial number
        return (EXCEL_EPOCH + datetime.timedelta(days=int(float(s)))).isoformat()
    except ValueError:
        return ''


def to_time(s):
    """Return ('HH:MM', 'H') or ('', '') if blank/invalid."""
    s = s.strip()
    m = re.fullmatch(r'(\d{1,2}):(\d{2})(:\d{2})?', s)
    if m:
        h, mi = int(m.group(1)), int(m.group(2))
    else:
        try:  # Excel time fraction of a day
            f = float(s)
            if not 0 <= f < 1:
                return '', ''
            total = round(f * 1440)
            h, mi = divmod(total, 60)
        except ValueError:
            return '', ''
    if not (0 <= h <= 23 and 0 <= mi <= 59):
        return '', ''
    return f'{h:02d}:{mi:02d}', str(h)


def flag(s):
    s = s.strip()
    if s in ('1', '1.0', 'TRUE', 'True'):
        return 'TRUE'
    if s in ('0', '0.0', 'FALSE', 'False'):
        return 'FALSE'
    return ''


def clean_row(r):
    o = {}
    g = lambda k: r.get(k, '').strip()
    o['INDEX_NR'] = num(g('INDEX_NR'))
    o['INCIDENT_DATE'] = to_date(g('INCIDENT_DATE'))
    o['INCIDENT_YEAR'] = num(g('INCIDENT_YEAR'))
    o['INCIDENT_MONTH'] = num(g('INCIDENT_MONTH'))
    o['TIME'], o['HOUR'] = to_time(g('TIME'))
    for k in ('TIME_OF_DAY', 'AIRPORT_ID', 'AIRPORT', 'STATE', 'AC_CLASS', 'PHASE_OF_FLIGHT',
              'SKY', 'PRECIPITATION', 'SPECIES', 'SIZE', 'EFFECT', 'SOURCE'):
        o[k] = g(k)
    for k in ('LATITUDE', 'LONGITUDE', 'NUM_ENGS', 'HEIGHT', 'SPEED', 'DISTANCE',
              'COST_REPAIRS_INFL_ADJ', 'AC_MASS', 'SPECIES_ID', 'NUM_STRUCK'):
        o[k] = num(g(k))
    if o['AIRPORT_ID'] in COORD_FIX:
        o['LATITUDE'], o['LONGITUDE'] = COORD_FIX[o['AIRPORT_ID']]
    o['FLYWAY'] = STATES[o['STATE']]
    o['OPERATOR'] = '' if g('OPERATOR').upper() == 'UNKNOWN' else g('OPERATOR')
    o['AIRCRAFT'] = '' if g('AIRCRAFT').upper() == 'UNKNOWN' else g('AIRCRAFT')
    o['WARNED'] = '' if g('WARNED').lower() == 'unknown' else g('WARNED')
    o['SPECIES_KNOWN'] = 'FALSE' if o['SPECIES'].lower().startswith('unknown') or not o['SPECIES'] else 'TRUE'
    o['DAMAGE_LEVEL'] = DAMAGE.get(g('DAMAGE_LEVEL'), '')
    for k in FLAGS:
        o[k] = flag(g(k))
    return o


def main():
    z = zipfile.ZipFile(RAW)
    shared = []
    for _, el in ET.iterparse(z.open('xl/sharedStrings.xml')):
        if el.tag == NS + 'si':
            shared.append(''.join(t.text or '' for t in el.iter(NS + 't')))
            el.clear()

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    header = None
    n_raw = 0
    per_state = Counter()
    missing = Counter()
    damage_raw = Counter()
    bad_coords = {}
    n_out = 0
    with open(OUT, 'w', newline='', encoding='utf-8') as fh:
        w = csv.DictWriter(fh, fieldnames=OUT_COLS, extrasaction='ignore')
        w.writeheader()
        for _, el in ET.iterparse(z.open('xl/worksheets/sheet1.xml')):
            if el.tag != NS + 'row':
                continue
            vals = {}
            for c in el.findall(NS + 'c'):
                v = c.find(NS + 'v')
                t = c.get('t')
                if v is None:
                    inline = c.find(NS + 'is')
                    if inline is None:
                        continue
                    val = ''.join(x.text or '' for x in inline.iter(NS + 't'))
                elif t == 's':
                    val = shared[int(v.text)]
                else:
                    val = v.text or ''
                vals[col_index(c.get('r'))] = val
            el.clear()
            if header is None:
                header = [vals.get(i, '') for i in range(max(vals) + 1)]
                continue
            n_raw += 1
            r = {header[i]: v for i, v in vals.items() if i < len(header)}
            st = r.get('STATE', '').strip()
            try:
                yr = int(float(r.get('INCIDENT_YEAR', '0')))
            except ValueError:
                continue
            if st not in STATES or yr > MAX_YEAR:
                continue
            damage_raw[r.get('DAMAGE_LEVEL', '').strip()] += 1
            o = clean_row(r)
            w.writerow(o)
            n_out += 1
            per_state[st] += 1
            try:
                la, lo = float(o['LATITUDE']), float(o['LONGITUDE'])
                b = STATE_BBOX[st]
                if not (b[0] <= la <= b[1] and b[2] <= lo <= b[3]):
                    bad_coords[o['AIRPORT_ID']] = (o['AIRPORT'], st, la, lo)
            except ValueError:
                bad_coords[o['AIRPORT_ID']] = (o['AIRPORT'], st, 'missing', 'missing')
            for k in OUT_COLS:
                if o.get(k, '') == '':
                    missing[k] += 1

    with open(SUMMARY, 'w', encoding='utf-8') as fh:
        fh.write(f'Raw rows: {n_raw}\nClean rows (TX/CA/NY/IL, <= {MAX_YEAR}): {n_out}\n')
        fh.write('Per state: ' + ', '.join(f'{k} {v}' for k, v in per_state.most_common()) + '\n')
        fh.write('Raw DAMAGE_LEVEL codes: ' + ', '.join(f'{k or "(blank)"} {v}' for k, v in damage_raw.most_common()) + '\n')
        fh.write(f'Coordinates fixed: {", ".join(COORD_FIX)}\n')
        fh.write(f'Airports outside their state box after fixes: {len(bad_coords)}\n')
        for k, v in bad_coords.items():
            fh.write(f'  {k} {v}\n')
        fh.write(f'Columns kept: {len(OUT_COLS)}\n\nMissing % per column (after unknown -> missing):\n')
        for k in OUT_COLS:
            fh.write(f'  {k:24s} {100 * missing[k] / max(n_out, 1):5.1f}\n')
    print(open(SUMMARY).read())


if __name__ == '__main__':
    main()
