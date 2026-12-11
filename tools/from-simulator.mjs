#!/usr/bin/env node
// Write what the watch takes from the design's simulator (make terrain), or check that it is
// current (make check-terrain, --check):
//
//   resources/terrain/   the summits and the model's cones, as design/demo/panorama.html has them
//   source/tests/Golden.mc   what the simulator computes for some places, for the unit tests
//
// The simulator is the face's behavioural reference, so there is one peak list, in it, and the
// watch is tested against the simulator's results, never against its own. This runs the page's
// own script in Node, with no browser.
//
// The terrain is SYNTHETIC (design/DESIGN.md section 10): unchecked coordinates, cones for
// mountains, invented ridges.
import { readFileSync, writeFileSync } from 'node:fs';
import vm from 'node:vm';

const PAGE = 'design/demo/panorama.html';
const script = readFileSync(PAGE, 'utf8').match(/<script>\n"use strict";([\s\S]*?)<\/script>/);
if (!script) throw new Error(`${PAGE}: no script that starts with "use strict"`);

// Everything the page asks of a browser: an object that answers anything with itself.
const any = new Proxy(function () {}, {
  get: (_, key) => key === Symbol.toPrimitive ? () => 0
    : key === 'getBoundingClientRect' ? () => ({ width: 100, height: 100 }) : any,
  set: () => true, apply: () => any, construct: () => any,
});
const sim = vm.runInContext(script[1] + `;({ PEAKS, ELEMENTS, PRESETS, BANDS, BASE, N, compute, state,
  pickPeak, bandColors, bd, signedDiff, get model() { return model; } })`,
  vm.createContext({ document: any, window: any, performance, requestAnimationFrame: () => 0, Path2D: any }));
const { PEAKS, ELEMENTS, PRESETS, BANDS, N } = sim;

// ---- the watch's data: integers, the named summits first ------------------------------------
const elements = [...ELEMENTS.filter(e => e.real), ...ELEMENTS.filter(e => !e.real)];
if (elements.slice(0, PEAKS.length).some((e, i) => e.name !== PEAKS[i][0])) throw new Error('the summits are out of order');
const rows = elements.map(e => [e.lat * 1e5, e.lon * 1e5, e.h, e.s * 1e4].map(Math.round));
const json = values => JSON.stringify(values).replace(/(([^,]*,){16})/g, '$1\n') + '\n';

// ---- golden values --------------------------------------------------------------------------
const STEP = 5;                                        // simulator samples per watch column: 0.5 degrees
const PLACES = ['Zumikon', 'Rigi Kulm', 'Säntis', 'Glarus, in the valley'];
const f = (v, n = 4) => (Object.is(v, -0) ? 0 : v).toFixed(n);
const list = (values, type, width = 12) => {
  const lines = [];
  for (let i = 0; i < values.length; i += width) lines.push('            ' + values.slice(i, i + width).join(', '));
  return `[\n${lines.join(',\n')}\n        ] as Array<${type}>`;
};

function golden(name) {
  const p = PRESETS.find(q => q.name === name);
  sim.compute(p);
  const m = sim.model;
  // The watch puts every summit's own height into the column nearest to it, so that a summit is
  // never cut off between columns: those columns differ from the simulator's by design.
  const apex = new Set(ELEMENTS.map(e => sim.bd(p.lat, p.lon, e.lat, e.lon)).filter(q => q.d >= 300 && q.d <= 260000)
    .map(q => Math.round(q.b * 2) % 720));
  // One visible band per column: the nearest with the skyline's own height there.
  const columns = [];
  for (let c = 0; c < 720; c += 1) {
    if (apex.has(c)) continue;
    const j = c * STEP % N;
    const k = m.band.findIndex(b => b.a[j] >= m.sky[j] - 1e-6);
    columns.push([c, f(m.sky[j], 3), k, m.band[k].h[j] > 2600 ? 1 : 0]);
  }
  const some = columns.filter((_, i) => i % 5 === 0);
  // Summits well clear of the visibility tolerance, either way.
  const clear = PEAKS.map((q, i) => {
    const { d, b } = sim.bd(p.lat, p.lon, q[1], q[2]);
    if (d < 300 || d > 260000) return null;
    const v = m.vis.find(x => x.name === q[0]);
    const R = 6371000 / (1 - 0.13);
    const ang = Math.atan2(q[3] - d * d / (2 * R) - m.obs.h, d) * 180 / Math.PI;
    const margin = ang - (m.sky[Math.round(b * 10) % N] - 0.03);
    return Math.abs(margin) < 0.02 ? null : [i, v ? 1 : 0, f(b, 3), f(ang, 3), Math.round(d)];
  }).filter(Boolean);
  // The labelled summit for headings all round, where no rival is within a hair.
  const picks = [];
  for (let h = 0; h < 360; h += 7) {
    const at = x => { sim.state.heading = (x + 360) % 360; return sim.pickPeak()?.name ?? null; };
    const here = at(h);
    if (at(h - 0.1) !== here || at(h + 0.1) !== here) continue;
    picks.push(h, here === null ? -1 : PEAKS.findIndex(q => q[0] === here));
  }
  const id = name.split(',')[0].normalize('NFD').replace(/[^A-Za-z]/g, '').toUpperCase();
  return `
    // ${name}
    const ${id}_PLACE = [${Math.round(p.lat * 1e5)}, ${Math.round(p.lon * 1e5)}, ${p.h}] as Array<Number>;
    // The eye's height, raised to the model's ground if the place's is below it.
    const ${id}_EYE = ${m.obs.h};
    // The skyline's lowest angle less 0.05, and its highest.
    const ${id}_RANGE = [${f(m.aBase)}, ${f(m.aMax)}] as Array<Float>;
    // Columns, and for each its skyline, its nearest band and whether it is snow.
    const ${id}_COLUMNS = ${list(some.map(c => c[0]), 'Number', 16)};
    const ${id}_SKY = ${list(some.map(c => c[1]), 'Float')};
    const ${id}_BAND = ${list(some.map(c => c[2]), 'Number', 24)};
    const ${id}_SNOW = ${list(some.map(c => c[3]), 'Number', 24)};
    // Summits: index, visible, then bearing, angle and distance.
    const ${id}_SUMMITS = ${list(clear.flatMap(c => [c[0], c[1]]), 'Number', 20)};
    const ${id}_AT = ${list(clear.flatMap(c => [c[2], c[3], c[4] + '.0']), 'Float', 9)};
    // Heading, and the summit named there, or -1.
    const ${id}_PICKS = ${list(picks, 'Number', 20)};
`;
}

function colours() {
  const hex = c => '0x' + c.slice(1).toUpperCase();
  const out = [];
  for (const shade of ['day', 'night']) for (const haze of [15, 50, 200]) {
    Object.assign(sim.state, { shade, haze });
    BANDS.forEach((_, k) => { const c = sim.bandColors(k); out.push(hex(c.fill), hex(c.line), hex(c.snow)); });
  }
  Object.assign(sim.state, { shade: 'day', haze: 50 });
  return `
    // Fill, line and snow of each band, for daylight then night, at a haze of 15, 50 and 200 km.
    const COLOURS = ${list(out, 'Number', 9)};
`;
}

const files = {
  'resources/terrain/elements.json': json(rows.flat()),
  'resources/terrain/tiers.json': json(PEAKS.map(p => p[4])),
  'resources/terrain/names.json': json(PEAKS.map(p => p[0])),
  'source/tests/Golden.mc': `import Toybox.Lang;


// GENERATED by tools/from-simulator.mjs (make terrain) from ${PAGE}, the
// face's behavioural reference. Never copy the watch's own output in here.
(:test)
module Golden {
${PLACES.map(golden).join('')}${colours()}
}
`,
};

const stale = [];
for (const [path, text] of Object.entries(files)) {
  let have = null;
  try { have = readFileSync(path, 'utf8'); } catch { /* not written yet */ }
  if (have === text) continue;
  if (process.argv.includes('--check')) stale.push(path);
  else { writeFileSync(path, text); console.log(`Wrote ${path}.`); }
}
if (stale.length) { console.error(`Out of date with ${PAGE}: ${stale.join(', ')}. Run make terrain.`); process.exit(1); }
console.log(`The terrain (${elements.length} cones, ${PEAKS.length} summits) and the golden values are the simulator's.`);
