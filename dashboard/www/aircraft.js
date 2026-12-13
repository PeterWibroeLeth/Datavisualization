// G11 - Where do birds hit a commercial jet? Custom D3 heatmap (r2d3, D3 v5).
//
// A top-down twin-engine airliner drawn from SVG paths, one shape per FAA part
// field (STR_* / DAM_*). Fill = % of strikes in which that part was struck (or
// damaged), on one sequential mint scale. "Play" animates month by month; the
// colour scale is fixed across all months, so a change in colour is a change in
// data, never a rescale (fixed axes in animations).
//
// From R (r2d3):
//   data    rows {month: 0-12 (0 = all months), part, str, dam, n}
//   options {metric: "str" | "dam", ramp: [colours], text, muted, faint, card}

svg.selectAll("*").remove();
if (window.__g11timer) { window.__g11timer.stop(); window.__g11timer = null; }

var o = options;
var metric = o.metric || "str";
var W = 640, H = 520;
svg.attr("viewBox", "0 0 " + W + " " + H)
   .attr("preserveAspectRatio", "xMidYMid meet")
   .style("width", "100%").style("height", "100%")
   .style("font-family", "Inter, system-ui, sans-serif");

var months = ["All months", "January", "February", "March", "April", "May", "June",
              "July", "August", "September", "October", "November", "December"];

var parts = [
  {id: "RAD",      label: "Radome (nose cone)"},
  {id: "WINDSHLD", label: "Windshield"},
  {id: "NOSE",     label: "Nose"},
  {id: "FUSE",     label: "Fuselage"},
  {id: "WING_ROT", label: "Wings"},
  {id: "ENG1",     label: "Engine 1 (left)"},
  {id: "ENG2",     label: "Engine 2 (right)"},
  {id: "LG",       label: "Landing gear"},
  {id: "TAIL",     label: "Tail"},
  {id: "LGHTS",    label: "Lights"},
  {id: "OTHER",    label: "Other parts"}
];
var labelOf = {};
parts.forEach(function (p) { labelOf[p.id] = p.label; });

// Shapes, nose up, aircraft centred on x = 200.
var shapes = [
  {part: "WING_ROT", d: "M178,215 L40,300 L40,318 L178,272 Z"},
  {part: "WING_ROT", d: "M222,215 L360,300 L360,318 L222,272 Z"},
  {part: "TAIL",     d: "M182,412 L118,452 L118,464 L186,444 Z"},
  {part: "TAIL",     d: "M218,412 L282,452 L282,464 L214,444 Z"},
  {part: "FUSE",     d: "M178,100 L222,100 L222,400 Q222,440 206,472 L194,472 Q178,440 178,400 Z"},
  {part: "TAIL",     d: "M197,398 L203,398 L203,474 L197,474 Z"},
  {part: "NOSE",     d: "M188,58 L212,58 Q222,72 222,100 L178,100 Q178,72 188,58 Z"},
  {part: "RAD",      d: "M188,58 Q200,20 212,58 Z"},
  {part: "WINDSHLD", d: "M190,68 L198,65 L198,76 L187,79 Z"},
  {part: "WINDSHLD", d: "M210,68 L202,65 L202,76 L213,79 Z"},
  {part: "ENG1",     d: "M106,240 Q115,226 124,240 L124,288 Q115,294 106,288 Z"},
  {part: "ENG2",     d: "M276,240 Q285,226 294,240 L294,288 Q285,294 276,288 Z"},
  {part: "LG",       d: "M195,118 h10 v16 h-10 Z", gear: true},
  {part: "LG",       d: "M183,258 h10 v20 h-10 Z", gear: true},
  {part: "LG",       d: "M207,258 h10 v20 h-10 Z", gear: true},
  {part: "LGHTS",    circle: [40, 309, 6]},
  {part: "LGHTS",    circle: [360, 309, 6]},
  {part: "LGHTS",    circle: [200, 478, 5]},
  {part: "OTHER",    d: "M40,40 h92 v44 h-92 Z", other: true}
];

// Look-up: month -> part -> row
var byMonth = {};
data.forEach(function (r) {
  (byMonth[r.month] = byMonth[r.month] || {})[r.part] = r;
});
var maxVal = d3.max(data, function (r) { return r[metric]; }) || 1;
var color = d3.scaleSequential(d3.interpolateRgbBasis(o.ramp)).domain([0, maxVal]);
var month = 0;

function val(part) {
  var r = byMonth[month] && byMonth[month][part];
  return r ? r[metric] : 0;
}

// ---- Aircraft ----
var g = svg.append("g").attr("transform", "translate(10,10)");
var marks = g.selectAll(".part").data(shapes).enter()
  .append(function (s) {
    return document.createElementNS("http://www.w3.org/2000/svg", s.circle ? "circle" : "path");
  })
  .attr("class", "part")
  .attr("d", function (s) { return s.d || null; })
  .attr("cx", function (s) { return s.circle ? s.circle[0] : null; })
  .attr("cy", function (s) { return s.circle ? s.circle[1] : null; })
  .attr("r",  function (s) { return s.circle ? s.circle[2] : null; })
  .attr("rx", function (s) { return s.other ? 8 : null; })
  .attr("stroke", o.card).attr("stroke-width", 1.5)
  .attr("stroke-dasharray", function (s) { return s.gear ? "3,2" : null; })
  .style("cursor", "pointer");

var otherTxt = g.append("text").attr("x", 86).attr("y", 67).attr("text-anchor", "middle")
  .attr("fill", o.text).attr("font-size", 12).attr("pointer-events", "none")
  .text("Other parts");

// ---- Info panel (details on demand) ----
var px = 420;
var info = svg.append("g").attr("transform", "translate(" + px + ",40)");
var mLabel = info.append("text").attr("font-size", 26).attr("font-weight", 600).attr("fill", o.text);
var nLabel = info.append("text").attr("y", 24).attr("font-size", 12).attr("fill", o.muted);
var hTitle = info.append("text").attr("y", 78).attr("font-size", 14).attr("font-weight", 600).attr("fill", o.text);
var hLine1 = info.append("text").attr("y", 100).attr("font-size", 12).attr("fill", o.muted);
var hLine2 = info.append("text").attr("y", 118).attr("font-size", 12).attr("fill", o.muted);
var hovered = null;

function showInfo() {
  var tot = byMonth[month] && byMonth[month].FUSE ? byMonth[month].FUSE.n : 0;
  mLabel.text(months[month]);
  nLabel.text(d3.format(",")(tot) + " strikes");
  if (!hovered) {
    hTitle.text("Hover a part");
    hLine1.text("to see how often it was struck");
    hLine2.text("and how often it was damaged.");
    return;
  }
  var r = (byMonth[month] && byMonth[month][hovered]) || {str: 0, dam: 0};
  hTitle.text(labelOf[hovered]);
  hLine1.text("Struck in " + r.str.toFixed(1) + "% of strikes");
  hLine2.text("Damaged in " + r.dam.toFixed(1) + "% of strikes");
}

marks.on("mouseover", function (s) {
    hovered = s.part;
    marks.attr("stroke", function (t) { return t.part === hovered ? o.text : o.card; });
    showInfo();
  })
  .on("mouseout", function () {
    hovered = null;
    marks.attr("stroke", o.card);
    showInfo();
  });

// ---- Legend: fixed scale across months ----
var lg = svg.append("g").attr("transform", "translate(" + px + ",190)");
lg.append("text").attr("font-size", 12).attr("fill", o.muted)
  .text(metric === "str" ? "% of strikes that hit the part" : "% of strikes that damaged the part");
var gradId = "g11grad";
var grad = svg.append("defs").append("linearGradient").attr("id", gradId);
d3.range(0, 1.01, 0.1).forEach(function (t) {
  grad.append("stop").attr("offset", (t * 100) + "%").attr("stop-color", color(t * maxVal));
});
lg.append("rect").attr("y", 10).attr("width", 190).attr("height", 10).attr("rx", 3)
  .attr("fill", "url(#" + gradId + ")");
lg.append("text").attr("y", 36).attr("font-size", 11).attr("fill", o.muted).text("0%");
lg.append("text").attr("x", 190).attr("y", 36).attr("text-anchor", "end")
  .attr("font-size", 11).attr("fill", o.muted).text(maxVal.toFixed(1) + "%");
lg.append("text").attr("y", 56).attr("font-size", 11).attr("fill", o.faint)
  .text("Same scale for every month");

// ---- Month controls ----
var ctl = svg.append("g").attr("transform", "translate(" + px + ",270)");
var playBtn = ctl.append("g").style("cursor", "pointer");
playBtn.append("rect").attr("width", 92).attr("height", 30).attr("rx", 15)
  .attr("fill", "rgba(255,255,255,0.06)").attr("stroke", "rgba(255,255,255,0.14)");
var playTxt = playBtn.append("text").attr("x", 46).attr("y", 19).attr("text-anchor", "middle")
  .attr("font-size", 12).attr("fill", o.text).text("▶  Play");

var dotsG = ctl.append("g").attr("transform", "translate(0,52)");
var dots = dotsG.selectAll("g").data(d3.range(0, 13)).enter().append("g")
  .attr("transform", function (m) {
    return m === 0 ? "translate(0,0)" : "translate(" + (((m - 1) % 6) * 36) + "," + (26 + Math.floor((m - 1) / 6) * 26) + ")";
  })
  .style("cursor", "pointer")
  .on("click", function (m) { stop(); setMonth(m); });
dots.append("rect").attr("width", function (m) { return m === 0 ? 92 : 33; })
  .attr("height", 20).attr("rx", 10);
dots.append("text").attr("x", function (m) { return m === 0 ? 46 : 16.5; }).attr("y", 14)
  .attr("text-anchor", "middle").attr("font-size", 11)
  .text(function (m) { return m === 0 ? "All months" : months[m].slice(0, 3); });

function setMonth(m) {
  month = m;
  marks.transition().duration(450).attr("fill", function (s) { return color(val(s.part)); });
  // Dark text once the "Other" box turns light, so the label stays readable
  otherTxt.attr("fill", val("OTHER") > 0.6 * maxVal ? "#0b0d0f" : o.text);
  dots.select("rect").attr("fill", function (d) { return d === month ? o.ramp[o.ramp.length - 2] : "rgba(255,255,255,0.05)"; });
  dots.select("text").attr("fill", function (d) { return d === month ? "#0b0d0f" : o.muted; });
  showInfo();
}
function stop() {
  if (window.__g11timer) { window.__g11timer.stop(); window.__g11timer = null; }
  playTxt.text("▶  Play");
}
playBtn.on("click", function () {
  if (window.__g11timer) { stop(); return; }
  playTxt.text("❚❚  Pause");
  setMonth(month >= 12 ? 1 : month + 1);
  window.__g11timer = d3.interval(function () { setMonth(month >= 12 ? 1 : month + 1); }, 1100);
});

ctl.append("text").attr("y", 150).attr("font-size", 11).attr("fill", o.faint)
  .text("Dashed = landing gear (under the aircraft)");

setMonth(0);
