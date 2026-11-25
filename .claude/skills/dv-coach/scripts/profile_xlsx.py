#!/usr/bin/env python3
"""Profile every column of a large .xlsx sheet using only the Python standard library.

Streams the sheet XML, so it works on the 158 MB FAA export without pandas/openpyxl.
Takes about 10-15 minutes on the full file. Run it in the background.

Usage:
  python3 profile_xlsx.py resources/data.xlsx out.json
  python3 profile_xlsx.py resources/data.xlsx out.json --states TX,CA,NY,IL --years 1990-2025

Output JSON: nrows, and per column: name, nonempty count, cell kinds
('n' = stored as number, 's' = stored as text, 'b' = boolean), number of distinct
values (capped at 5000) and the 12 most common values.
Mixed kinds in one column (e.g. {'n': 318550, 's': 38038}) are a variable-type problem.
"""
import argparse, json, re, zipfile
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'

def col_index(ref):
    n = 0
    for ch in re.match(r'[A-Z]+', ref).group():
        n = n * 26 + ord(ch) - 64
    return n - 1

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('xlsx'); ap.add_argument('out')
    ap.add_argument('--states', help='comma-separated STATE codes to keep')
    ap.add_argument('--years', help='inclusive INCIDENT_YEAR range, e.g. 1990-2025')
    a = ap.parse_args()
    keep_states = set(a.states.split(',')) if a.states else None
    y0, y1 = (map(int, a.years.split('-')) if a.years else (None, None))

    z = zipfile.ZipFile(a.xlsx)
    shared = []
    for _, el in ET.iterparse(z.open('xl/sharedStrings.xml')):
        if el.tag == NS + 'si':
            shared.append(''.join(t.text or '' for t in el.iter(NS + 't'))); el.clear()

    header = None; nrows = 0
    nonempty = Counter(); kinds = defaultdict(Counter); distinct = defaultdict(Counter)
    for _, el in ET.iterparse(z.open('xl/worksheets/sheet1.xml')):
        if el.tag != NS + 'row':
            continue
        vals = {}
        for c in el.findall(NS + 'c'):
            v = c.find(NS + 'v'); t = c.get('t')
            if v is None:
                inline = c.find(NS + 'is')
                if inline is None: continue
                val, kind = ''.join(x.text or '' for x in inline.iter(NS + 't')), 's'
            elif t == 's':
                val, kind = shared[int(v.text)], 's'
            else:
                val, kind = v.text, (t or 'n')
            vals[col_index(c.get('r'))] = (val, kind)
        el.clear()
        if header is None:
            header = [vals.get(i, ('', ''))[0] for i in range(max(vals) + 1)]
            si = header.index('STATE'); yi = header.index('INCIDENT_YEAR')
            continue
        if keep_states and vals.get(si, ('',))[0] not in keep_states:
            continue
        if y0 is not None:
            y = int(float(vals.get(yi, ('0',))[0] or 0))
            if not (y0 <= y <= y1): continue
        nrows += 1
        for i, (val, kind) in vals.items():
            if val.strip() == '':
                continue
            nonempty[i] += 1; kinds[i][kind] += 1
            d = distinct[i]
            if len(d) < 5000 or val in d: d[val] += 1

    res = {'nrows': nrows, 'filter': {'states': a.states, 'years': a.years}, 'cols': []}
    for i, h in enumerate(header):
        d = distinct[i]
        res['cols'].append({'i': i, 'name': h, 'nonempty': nonempty[i],
                            'pct_missing': round(100 * (1 - nonempty[i] / nrows), 1) if nrows else None,
                            'kinds': dict(kinds[i]),
                            'ndistinct': len(d) if len(d) < 5000 else '5000+',
                            'top': d.most_common(12)})
    json.dump(res, open(a.out, 'w'), indent=1)
    print('done', nrows, 'rows,', len(header), 'columns ->', a.out)

if __name__ == '__main__':
    main()
