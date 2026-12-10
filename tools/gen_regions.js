// Generoi alueiden luolat (SDF-primitiivit) datatiedostoon data/regions.json. Jokaisella alueella on oma rakenteensa.
// Käyttö: node tools/gen_regions.js
const fs = require("fs");
const d = JSON.parse(fs.readFileSync("tools/regions_base.json", "utf8"));
const R = d.regions;
const SKIP = (process.env.SKIP || "").split(",");
let seed = 12345;
const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
const jit = (a) => (rnd() - 0.5) * 2 * a;

class Cave {
  constructor(sd) { this.c = { seed: sd, cell: 0.7, chunk: 16, noise: { amp_big: 2.6, amp_small: 0.45, freq_big: 0.045, freq_small: 0.2 }, halls: [], tubes: [], pits: [], solids: [], areas: [] }; this.pts = []; }
  hall(x, y, z, rx, ry, rz, low, area = true) { this.c.halls.push({ center: [x, y, z], radii: [rx, ry, rz], radius_low: low }); if (area) this.c.areas.push({ center: [x, y, z], radii: [rx, ry, rz], radius_low: low }); this.pts.push([x - rx, z - rz], [x + rx, z + rz]); }
  tube(points, radius) { this.c.tubes.push({ points, radius: Array.isArray(radius) ? radius : points.map(() => radius) }); points.forEach(p => this.pts.push([p[0], p[2]])); }
  // mutkitteleva putki kahden pisteen välillä jitterillä ja korkeuseroilla
  wind(a, b, r, wob = 3, steps = 3, bulge = 0, jf = jit) {
    const pts = [a];
    for (let i = 1; i <= steps; i++) { const t = i / (steps + 1); pts.push([a[0] + (b[0] - a[0]) * t + jf(wob), a[1] + (b[1] - a[1]) * t + jf(wob * 0.25) + bulge * Math.sin(Math.PI * t), a[2] + (b[2] - a[2]) * t + jf(wob)]); }
    pts.push(b); this.tube(pts, r);
    return pts;
  }
  pit(x, y, z, rx, ry, rz) { this.c.pits.push({ center: [x, y, z], radii: [rx, ry, rz] }); }
  solid(x, y, z, rx, ry, rz) { this.c.solids.push({ center: [x, y, z], radii: [rx, ry, rz] }); }
  // late carving (6.12.2026): carved after the solids, so floors and climbs can be cut into a solid rock pillar (core/cave_sdf.gd bores)
  boreTube(points, radius) { (this.c.bores = this.c.bores || []).push({ kind: "tube", points, radius }); points.forEach(p => this.pts.push([p[0], p[2]])); }
  boreHall(x, y, z, rx, ry, rz, low) { (this.c.bores = this.c.bores || []).push({ kind: "hall", center: [x, y, z], radii: [rx, ry, rz], radius_low: low }); }
  boreBox(x, y, z, hx, hy, hz) { (this.c.bores = this.c.bores || []).push({ kind: "box", center: [x, y, z], half: [hx, hy, hz] }); }
  area(x, y, z, rx, rz) { this.c.areas.push({ center: [x, y, z], radii: [rx, 10, rz], radius_low: 4 }); }
  bounds(extra = {}) {
    let minx = 1e9, maxx = -1e9, minz = 1e9, maxz = -1e9;
    this.pts.forEach(p => { minx = Math.min(minx, p[0]); maxx = Math.max(maxx, p[0]); minz = Math.min(minz, p[1]); maxz = Math.max(maxz, p[1]); });
    this.c.bounds = { min: [Math.floor(minx - 14), extra.ymin ?? -8, Math.floor(minz - 14)], max: [Math.ceil(maxx + 14), extra.ymax ?? 34, Math.ceil(maxz + 14)] };
    return this.c;
  }
}
// Shared geometry for the main features of the chambers added in the 26.11. expansion (r3, r4); returns the focus point or null if the kind is not handled here
function expKind(c, m, x, cy, z, rx, rz, low, ux = 0, uz = 0) {
  const fl = cy - low;
  if (m.kind === "ridge_line") { for (let i = 0; i < 4; i++) c.solid(x - 4.5 + i * 3.0, fl + 0.3, z + (i % 2 ? 1.2 : -1.2), 2.0, 0.8, 1.1); return [x, fl + 1.6, z + 4.5]; }
  if (m.kind === "obelisks") { for (let i = 0; i < 5; i++) { const a = Math.PI * 2 * i / 5 + 0.5; if (Math.cos(a) * ux + Math.sin(a) * uz > 0.6) continue; c.solid(x + Math.cos(a) * 3.6, cy, z + Math.sin(a) * 3.6, 0.45, 4.0, 0.45); } return [x, fl + 1.8, z]; }
  if (m.kind === "stepping_stones") { for (let i = 0; i < 6; i++) c.solid(x - 5 + i * 2.0, fl + 0.2, z + Math.sin(i * 1.3) * 2.2, 0.9, 0.5, 0.9); return [x, fl + 1.6, z]; }
  if (m.kind === "toppled_pillar") { c.solid(x + 1.5, fl + 0.9, z + 1.0, 3.0, 0.9, 0.9); return [x - 1.8, fl + 1.6, z + 0.2]; }
  if (m.kind === "ring_wall") { for (let i = 1; i < 6; i++) { const a = Math.PI * 2 * i / 6; c.solid(x + Math.cos(a) * 3.5, fl + 0.8, z + Math.sin(a) * 3.5, 1.1, 0.9, 1.1); } return [x, fl + 1.6, z]; }
  if (m.kind === "hanging_slab") { c.solid(x, cy + 1.6, z, 3.6, 0.7, 2.6); return [x, fl + 1.4, z - 4.0]; }
  return null;
}
// ---- Laajennus 26.11. (noin 3x kammiota): uudet kammiot määritellään datassa (data/spaces.json: `ext` = paikka, koko ja yhteydet; `main.shape` = pääpiirteen muoto) ----
// Lisää kammiot ja yhteystunnelit; H[k] = [x, cy, z, rx, rz, low]. Oma satunnaisluku: vanhojen alueiden geometria ei siirry.
function extHalls(c, H, SP, seedBase, floors = {}) {
  let sx = seedBase; const jf = (a) => { sx = (sx * 1103515245 + 12345) & 0x7fffffff; return (sx / 0x7fffffff - 0.5) * 2 * a; };
  const ext = Object.entries(SP.spaces).filter(([, v]) => v.ext).map(([k, v]) => [k, Object.assign({ key: k }, v)]);
  for (const [k, v] of ext) { const e = v.ext, [x, cy, z] = e.pos; c.hall(x, cy, z, e.r[0], 4.2, e.r[1], e.low); H[k] = [x, cy, z, e.r[0], e.r[1], e.low]; }
  for (const [, v] of ext) {
    const e = v.ext, [x, cy, z] = e.pos;
    for (const q of e.parents) {
      const a = H[q];
      // `ramp` (r2, 3.12.2026): the passage runs from floor to floor (also between levels) and stays walkable; `via` = waypoints [x, z], `swing` = side of the switchback
      if (e.ramp) {
        // ends at each hall's edge on the side of the other hall (not at the centre, which the passage would dig lower)
        const L = Math.hypot(x - a[0], z - a[2]) || 1, ux = (x - a[0]) / L, uz = (z - a[2]) / L, ra = 0.6 * Math.min(a[3], a[4]), rb = 0.6 * Math.min(e.r[0], e.r[1]);
        const pa = (e.ends || {})[q] || [a[0] + ux * ra, a[2] + uz * ra];
        rampLink(c, [pa[0], floors[q] ?? a[1] - a[5], pa[1]], [x - ux * rb, floors[v.key] ?? cy - e.low, z - uz * rb], 2.6, (e.via || {})[q] || [], (e.swing || {})[q] || 1);
      }
      else c.wind([a[0], cy, a[2]], [x, cy, z], 2.5, 1.8, 3, 0, jf);
    }
  }
}
// Walkable passage between two floors (A, B = [x, floor_y, z]): the floor of the tube follows the floors, and a long enough path keeps the slope at most
// about 23 degrees (a sideways swing lengthens a short steep link); no random numbers, so other regions' geometry does not move.
function rampLink(c, A, B, r, via = [], swing = 1) {
  const pts2 = [[A[0], A[2]], ...via, [B[0], B[2]]];
  let flat = 0; for (let i = 1; i < pts2.length; i++) flat += Math.hypot(pts2[i][0] - pts2[i - 1][0], pts2[i][1] - pts2[i - 1][1]);
  const dy = B[1] - A[1], need = Math.abs(dy) * 2.35;
  const amp = need > flat * 1.02 ? Math.sqrt(Math.max((need / flat - 1) * 2, 0)) * flat * 0.4 : 0;
  const out = []; let walked = 0;
  for (let s = 1; s < pts2.length; s++) {
    const [ax, az] = pts2[s - 1], [bx, bz] = pts2[s], L = Math.hypot(bx - ax, bz - az) || 1, nx = -(bz - az) / L, nz = (bx - ax) / L;
    const N = Math.max(3, Math.ceil(L / 4));
    for (let i = (s === 1 ? 0 : 1); i <= N; i++) {
      const t = i / N, d = walked + L * t, T = d / flat, sw = Math.sin(Math.PI * T) * amp * swing;
      out.push([+(ax + (bx - ax) * t + nx * sw).toFixed(2), +(A[1] + dy * T + r - 0.35).toFixed(2), +(az + (bz - az) * t + nz * sw).toFixed(2)]);
    }
    walked += L;
  }
  c.tube(out, r);
  return out;
}
// Pääpiirteen muoto (solidit) kammiossa; ux, uz = suunta sisäänkäynnille. Keskus ja näkölinja sisäänkäynniltä jätetään vapaaksi. Palauttaa katseen kohteen.
function shapeFeature(c, sh, x, fl, cy, z, ux, uz) {
  const px = -uz, pz = ux, back = Math.min(2.8, Math.max(sh.back || 2.2, 1.8));
  const bx = x - ux * back, bz = z - uz * back;                       // piirteen keskus sisäänkäynnistä poispäin
  const sol = (ax, ay, az, s) => c.solid(ax, ay, az, s[0], s[1], s[2]);
  const clear = (a) => Math.cos(a) * ux + Math.sin(a) * uz < 0.55;     // ei sisäänkäynnin sektoriin
  const front = [bx + ux * 1.2, fl + 1.7, bz + uz * 1.2];
  switch (sh.p) {
    case "ring": for (let i = 0; i < sh.n; i++) { const a = Math.PI * 2 * i / sh.n + 0.4; if (clear(a)) sol(x + Math.cos(a) * sh.R, fl + sh.s[1] * 0.6, z + Math.sin(a) * sh.R, sh.s); } return [x, fl + 1.7, z];
    case "arc": for (let i = 0; i < sh.n; i++) { const a = Math.atan2(-uz, -ux) - sh.span / 2 + sh.span * i / (sh.n - 1); sol(x + Math.cos(a) * sh.R, fl + sh.s[1] * 0.7, z + Math.sin(a) * sh.R, sh.s); } return [x, fl + 1.7, z];
    case "row": for (let i = 0; i < sh.n; i++) { const t = (i - (sh.n - 1) / 2) * sh.gap; sol(bx + px * t, fl + sh.s[1] * 0.6, bz + pz * t, sh.s); } return front;
    case "pairs": for (let j = 0; j < sh.n; j++) for (const side of [-1, 1]) sol(x - ux * (back - 1.5 + j * 1.4) + px * side * sh.off, fl + sh.s[1] * 0.7, z - uz * (back - 1.5 + j * 1.4) + pz * side * sh.off, sh.s); return [x, fl + 1.7, z];
    case "cluster": for (let i = 0; i < sh.n; i++) { const a = i * 2.399, rr = 1.8 + (sh.R - 1.8) * ((i * 0.37) % 1); if (clear(a)) sol(x + Math.cos(a) * rr, fl + sh.s[1] * 0.5, z + Math.sin(a) * rr, sh.s); } return [x, fl + 1.6, z];
    case "lintel": c.solid(bx, fl + 2.6 + sh.y, bz, sh.s[0], sh.s[1], sh.s[2]); return front;
    case "shelves": c.solid(bx - ux * 0.6, fl + 0.5, bz - uz * 0.6, sh.s[0], sh.s[1], sh.s[2]); c.solid(bx - ux * 1.5, fl + 1.2, bz - uz * 1.5, sh.s[0] * 0.8, sh.s[1], sh.s[2]); return front;
    case "knot": for (let i = 0; i < sh.n; i++) { const a = i * 2.0; sol(bx - ux * 0.5 + px * Math.cos(a) * 1.8, fl + sh.s[1] * 0.5 + (i % 2) * 0.3, bz - uz * 0.5 + pz * Math.cos(a) * 1.8 - uz * Math.sin(a) * 0.5, sh.s); } return front;
    case "spiral": for (let i = 0; i < sh.n; i++) { const a = i * 0.75, rr = 3.6 - i * 0.22; if (clear(a)) sol(x + Math.cos(a) * rr, fl + 0.3, z + Math.sin(a) * rr, sh.s); } return [x, fl + 1.6, z];
    case "anvil": c.solid(bx, fl + 0.6, bz, 0.7, 0.9, 0.7); c.solid(bx, fl + 1.7, bz, 1.7, 0.45, 1.1); return [bx + ux * 1.6, fl + 1.8, bz + uz * 1.6];
    case "stack": for (let i = 0; i < 6; i++) c.solid(bx + px * i * 0.18, fl + 0.3 + i * 0.55, bz + pz * i * 0.18, 1.5 - i * 0.16, 0.35, 1.3 - i * 0.13); return [bx + ux * 1.8, fl + 1.8, bz + uz * 1.8];
    case "lines": for (let i = 0; i < sh.n; i++) for (const side of [-1, 1]) { const t = (i - (sh.n - 1) / 2) * 1.5; sol(x + ux * t + px * side * sh.off, fl + sh.s[1] * 0.6, z + uz * t + pz * side * sh.off, sh.s); } return [x, fl + 1.6, z];
    case "horns": for (const side of [-1, 1]) for (let i = 0; i < 4; i++) c.solid(bx + px * side * (2.6 - i * 0.45), fl + 0.5 + i * 0.75, bz + pz * side * (2.6 - i * 0.45), 0.65 - i * 0.1, 0.65, 0.65 - i * 0.1); return [bx + ux * 1.4, fl + 1.8, bz + uz * 1.4];
    case "grid": for (let i = 0; i < sh.n; i++) for (const side of [-1, 1]) { const t = (i - (sh.n - 1) / 2) * sh.off; sol(x + ux * t * 0.8 + px * side * sh.off, fl + sh.s[1] * 0.5, z + uz * t * 0.8 + pz * side * sh.off, sh.s); } return [x, fl + 1.6, z];
    case "disc": c.solid(bx, fl + 0.15, bz, 2.0, 0.35, 2.0); return [bx + ux * 0.4, fl + 1.7, bz + uz * 0.4];
    case "trio": [[0, 5.0], [1.3, 3.2], [-1.2, 2.0]].forEach(([t, h], i) => c.solid(bx + px * t - ux * 0.3 * i, fl + h * 0.5, bz + pz * t - uz * 0.3 * i, 0.55, h * 0.6, 0.55)); return front;
    case "arch": for (const side of [-1, 1]) c.solid(bx + px * side * 2.5, fl + 1.2 + (side > 0 ? 0.7 : 0), bz + pz * side * 2.5, 0.8, 1.4 + (side > 0 ? 0.7 : 0), 0.8); c.solid(bx - ux * 0.8, fl + 0.25, bz - uz * 0.8, 1.4, 0.45, 1.0); return front;
    case "slide": for (let i = 0; i < 7; i++) { const t = ((i % 3) - 1) * 1.2, d = back - 1.0 + Math.floor(i / 3) * 0.8; c.solid(x - ux * d + px * t, fl + 0.35 + Math.floor(i / 3) * 0.7, z - uz * d + pz * t, 0.8, 0.55, 0.8); } return [x, fl + 1.8, z];
    case "mono": c.solid(bx, fl + 2.0, bz, 0.65, 2.4, 0.45); return [bx + ux * 1.3, fl + 1.9, bz + uz * 1.3];
    case "hang": for (let i = 0; i < sh.n; i++) { const a = i * 2.399, rr = 0.8 + (i % 3) * 0.9; c.solid(x + Math.cos(a) * rr, cy + 2.9, z + Math.sin(a) * rr, 0.8, 1.2, 0.8); } return [x, fl + 1.7, z];
    case "frame": for (const side of [-1, 1]) c.solid(bx + px * side * 1.8, fl + 1.5, bz + pz * side * 1.8, 0.5, 1.9, 0.5); c.solid(bx, fl + 3.4, bz, 2.4, 0.4, 0.7); return front;
  }
  return null;
}
// Pysäkki (siirtymän tunnelin pää): lähtee kammion seinästä suuntaan dir ja päättyy umpeen. Palauttaa siirtymän tiedot.
// Pysäkki (siirtymän tunnelin pää): lähtee kammion seinästä suuntaan dir. Ilman kohtausta (scene) se kapenee umpeen (vanha rako; ulkoalue).
// Laatat eivät saa ulottua aukon kohdalle (z < 0.4): alueen lattiahaku löytäisi laatan päältä lattian.
// Kohtaus (5.12.2026, decisions.md): käytävä jatkuu aukon ohi ja kääntyy sivuun näkyvistä pimeyteen (`deep`), ja aukon muodostaa kallio itse
// (kallistuneet laatat `slabs`): "slump" (katosta pudonnut laatta nojaa seinään, alta pääsee), "split" (kallio haljennut kapeaksi raoksi),
// "choke" (sortuneet lohkot, polku kiemurtelee niiden välistä), "overhang" (raskas kallioreuna painuu matalaksi, käytävä laskee alas),
// "ruin" (leveä käytävä odottaa raunioportin malleja). side = kääntymisen suunta (+1 oikealle tulijan katsoessa aukkoa).
function stub(cave, m, y, dir, L = 10, scene = "", side = 1, bore = false) {   // bore: carve after the solids (a crack cut into a solid rock mass)
  const e = [m[0] + dir[0] * L, m[1] + dir[1] * L];
  const q = [m[0] + dir[0] * (L - 3.5), m[1] + dir[1] * (L - 3.5)];
  const st = { pos: e, inward: [-dir[0], -dir[1]], arrive: L + 4 };
  if (!scene) {
    cave.tube([[m[0], y, m[1]], [q[0], y, q[1]], [e[0], y - 0.5, e[1]]], [2.5, 2.2, 1.35]);   // the passage narrows to a low dark crack at its end (natural pinch, no gate)
    return st;
  }
  const F = dir, S = [dir[1], -dir[0]];   // S = local x (matches the slab basis: yaw turns +z to F, +x to S)
  const f0 = y - 2.2;                      // floor height at the mouth
  const W = (x, yy, z) => [+(e[0] + S[0] * x + F[0] * z).toFixed(2), +(f0 + yy).toFixed(2), +(e[1] + S[1] * x + F[1] * z).toFixed(2)];
  const yaw = +(Math.atan2(F[0], F[1]) * 180 / Math.PI).toFixed(1);
  const wide = scene === "ruin";
  const drop = scene === "overhang" ? 1.1 : 0.4;
  const c1 = W(0, 1.45, 3.0), c2 = W(side * 4.6, 1.45 - drop, 4.0), c3 = W(side * 8.0, 1.25 - drop, 5.0);
  // the passage runs on past the trigger (c2) and fades into the rock shader's darkness (region.gd _setup_passage_dark): no lit dead end in view
  (bore ? cave.boreTube.bind(cave) : cave.tube.bind(cave))([[m[0], y, m[1]], [q[0], y, q[1]], [e[0], y - 0.2, e[1]], c1, c2, c3], [2.5, 2.2, wide ? 2.2 : 2.0, wide ? 1.9 : 1.5, wide ? 1.8 : 1.35, wide ? 1.6 : 1.25]);
  cave.c.slabs = cave.c.slabs || [];
  cave.c.calm = cave.c.calm || [];
  cave.c.calm.push({ center: W(0, 1.5, 1.5), radius: 9, min: 0.15 });   // the noise would shift the floor and roof by up to 2 m and bury or float the set piece
  const slab = (x, yy, z, hx, hy, hz, pitch = 0, roll = 0, dyaw = 0) => cave.c.slabs.push({ center: W(x, yy, z), half: [hx, hy, hz], rot: [pitch, +(yaw + dyaw).toFixed(1), roll] });
  if (scene === "slump") {
    slab(-side * 1.2, 1.6, 2.5, 3.1, 0.8, 2.0, 3, side * 35, side * 5);    // the fallen roof slab: its low end sunk in the floor, the high end wedged into the far wall; the way on is under the raised end
    slab(-side * 1.7, 0.4, -0.9, 1.0, 0.7, 0.9, 12, -side * 16, 25);     // a broken-off chunk at its foot, half buried
  } else if (scene === "split") {
    slab(-1.5, 2.5, 0.6, 0.7, 2.8, 1.1, 0, -7, -4);    // the rock has split: two leaning faces pinch into a tall crack
    slab(1.55, 2.5, 1.2, 0.7, 2.8, 1.1, 0, 8, 5);
  } else if (scene === "choke") {
    slab(side * 1.25, 0.55, -3.4, 0.8, 0.8, 1.0, 10, side * 14, 18);     // fallen blocks; the path weaves between them
    slab(-side * 1.25, 0.6, -1.2, 0.85, 0.85, 0.9, -8, -side * 10, -22);
    slab(side * 1.2, 0.7, 1.1, 0.8, 0.9, 0.9, 6, side * 16, 12);
  } else if (scene === "overhang") {
    slab(0, 3.4, 2.7, 3.2, 1.2, 2.0, -9, side * 4, 0);   // a heavy lip of rock presses the roof down (sunk into roof and walls, underside about 2.2 m); the passage beyond slopes away
  }
  st.scene = scene;
  st.deep = c2;
  st.corner = c1;
  return st;
}
function setTransition(rid, id, st) { const t = R[rid].transitions.find(x => x.id === id); t.pos = st.pos; t.inward = st.inward; t.arrive = st.arrive; t.tunnel = true; for (const k of ["scene", "deep", "corner", "light"]) if (st[k] !== undefined) t[k] = st[k]; }

// ---------- r1: käytäväsokkelo (ei isoa salia: monta pientä kammiota, mutkaisia silmukoita) ----------
{
  let SPACE_LINKS_EXTRA = [];
  const c = new Cave(4242);
  c.c.noise = { amp_big: 1.5, amp_small: 0.1, freq_big: 0.04, freq_small: 0.09 };   // pehmeämpi, vähemmän rakeinen (tyylitelty)
  c.c.look = { floor: [0.46, 0.39, 0.33], wall: [0.38, 0.35, 0.36], ceil: [0.22, 0.22, 0.28], accent: [0.70, 0.62, 0.52], pattern_scale: 0.11, contrast: 0.45, strata: 0.1, crack_amount: 0.45 };
  const ch = { A: [-30, 8, 0, 8, 7], B: [-12, 9, -16, 7, 7], C: [8, 10, -8, 9, 8], D: [18, 7, 10, 7, 8], E: [-2, 8, 16, 8, 7], F: [-26, 6, 18, 6, 6], G: [-10, 5, -36, 6, 6], H: [36, 8, 2, 7, 7] };
  // Luolan tasojen suurennus (20.11.): kammioiden säteet 15 % suuremmiksi ja katto korkeammalle (4,5 -> 5,3); kammioiden välit säilyvät (vierekkäiset eivät sulaudu yhteen)
  const HALL_SCALE = 1.15;
  for (const k in ch) { ch[k][3] = +(ch[k][3] * HALL_SCALE).toFixed(2); ch[k][4] = +(ch[k][4] * HALL_SCALE).toFixed(2); }
  for (const k in ch) { const [x, y, z, rx, rz] = ch[k]; c.hall(x, y + 1.5, z, rx, 5.3, rz, 3.2); }
  const P = (k) => [ch[k][0], ch[k][1] + 1.5, ch[k][2]];
  // Tilat ja yhteydet (data/spaces.json): yhteyksillä on tyyppi (ryömintä, kiipeily, vesi), ja jokaisella tilalla on oma pääpiirteensä geometriana.
  const SPD = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r1;
  let s2 = 777; const r2 = () => { s2 = (s2 * 1103515245 + 12345) & 0x7fffffff; return s2 / 0x7fffffff; };
  const j2 = (a) => (r2() - 0.5) * 2 * a;
  const water = [];
  const basins = [];
  const linkTubes = {};
  const orig = ["AB", "BC", "CD", "DE", "EF", "FA", "BG", "DH", "CE"];
  const linkType = (a, b) => { const l = SPD.links.find(x => x[0] === a && x[1] === b); return l ? l[2] : "normal"; };
  const addLink = (a, b, jf) => {
    const type = linkType(a, b);
    const r0 = orig.includes(a + b) ? 2.3 + rnd() * 0.9 : 2.4 + r2() * 0.6;
    const pts = c.wind(P(a), P(b), type === "crawl" ? 1.3 : r0, 3.5, 3, type === "climb" ? 2.5 : 0, jf);
    linkTubes[a + b] = { pts, rev: false };
    if (type === "wet") {
      const m = pts[2], rr = r0;
      const bidx = basins.length; basins.push({ center: [+m[0].toFixed(2), +m[2].toFixed(2)], y: +(m[1] - rr).toFixed(2), radius: 2.6, depth: 0.6 });
      water.push({ center: [m[0], m[2]], radius: 1.5, y: +(m[1] - rr - 0.2).toFixed(2), basin: bidx });
    }
  };
  for (const l of SPD.links) if (orig.includes(l[0] + l[1])) addLink(l[0], l[1], jit);
  for (const l of SPD.links) if (!orig.includes(l[0] + l[1])) addLink(l[0], l[1], j2);
  c.solid(-4, 8, 4, 1.4, 9, 1.4);  // pylväs keskellä sokkelon risteystä
  // pääpiirteet geometriana
  const glows = [];
  const spaces = {};
  for (const k in SPD.spaces) {
    if (!ch[k]) continue;   // uudet tilat (I-X) käsitellään laajennuslohkossa
    const sp = JSON.parse(JSON.stringify(SPD.spaces[k]));
    const [x, y, z, rx, rz] = ch[k]; const cy = y + 1.5, fl = cy - 3.2, m = sp.main;
    let focus = [x, fl + 1.5, z];
    const fromH = ch[sp.entrance.from]; const edx = fromH[0] - x, edz = fromH[2] - z, eL = Math.hypot(edx, edz) || 1;
    const ent = [x + edx / eL * rx * 0.75, z + edz / eL * rz * 0.75];
    const cands = []; let frad = 0;
    const nearest = () => { const q = cands.slice().sort((p1, p2) => Math.hypot(p1[0] - ent[0], p1[2] - ent[1]) - Math.hypot(p2[0] - ent[0], p2[2] - ent[1])); return q[0]; };   // lähin pylväs: näkyy varmasti sisäänkäynniltä
    if (m.kind === "fissure") { const fx = x + (m.dx || 0), fz = z + (m.dz || 0); c.tube([[fx, cy, fz], [fx, cy + 8, fz], [fx, cy + 16, fz]], [1.6, 1.2, 1.0]); focus = [fx, cy + 4.0, fz]; }
    else if (m.kind === "pillars") { const r = 0.62 * Math.min(rx, rz); const ea = Math.atan2(edz, edx); for (let i = 0; i < m.count; i++) { const a = Math.PI * 2 * i / m.count + 0.3; let dfa = Math.abs(a - ea) % (Math.PI * 2); if (dfa > Math.PI) dfa = Math.PI * 2 - dfa; if (dfa < 0.45) continue; c.solid(x + Math.cos(a) * r, cy, z + Math.sin(a) * r, 0.9, 6, 0.9); cands.push([x + Math.cos(a) * r, fl + 2.0, z + Math.sin(a) * r]); } focus = nearest(); frad = 0.9; }
    else if (m.kind === "dome") { c.hall(x, cy + 4.0, z, rx + 1, 8.5, rz + 1, 3.2, false); focus = [x, cy + 10.0, z]; }
    else if (m.kind === "ring_arena") { const r = 0.62 * Math.min(rx, rz); for (let i = 0; i < m.count; i++) { if (i === 0) continue; const a = Math.PI * 2 * i / m.count; c.solid(x + Math.cos(a) * r, fl + 0.2, z + Math.sin(a) * r, 1.1, 2.3, 1.1); cands.push([x + Math.cos(a) * r, fl + 2.0, z + Math.sin(a) * r]); } focus = nearest(); frad = 1.1; }
    else if (m.kind === "rubble") { for (let i = 0; i < 5; i++) { c.solid(x + (m.dx || -0.5) * rx * 0.7 - i * 1.0, fl + 0.5 + i * 0.7, z + j2(0.5), 2.0, 1.4, 2.4); } focus = [x + (m.dx || -0.5) * rx * 0.7 - 2.0, fl + 2.4, z]; frad = 0.0; }
    else if (m.kind === "stalagmites") { for (let i = 0; i < m.count; i++) { const a = r2() * Math.PI * 2, rr = 0.35 + 0.4 * r2(); const px = x + Math.cos(a) * rx * rr, pz = z + Math.sin(a) * rz * rr; if (Math.abs(pz - z) < 1.6) continue; c.solid(px, fl + 0.3, pz, 0.6, 1.8, 0.6); if (i % 3 === 0) c.solid(px + j2(1), cy + 4.0, pz + j2(1), 0.5, 1.6, 0.5); cands.push([px, fl + 1.6, pz]); } focus = nearest(); frad = 0.6; }
    else if (m.kind === "ledges") { const sg = Math.sign(m.dz || -1); for (let i = 0; i < 4; i++) c.solid(x, fl + 0.4 + i * 0.55, z + sg * (rz * 0.25 + i * 1.2), 3.2, 0.9, 1.4); c.solid(x, fl + 2.0, z + sg * (rz * 0.25 + 4.8), 3.4, 0.8, 2.2); focus = [x, fl + 2.9, z + sg * (rz * 0.25 + 3.0)]; }
    else if (m.kind === "pool") { const px = x + (m.dx || 0), pz = z + (m.dz || 0); const bidx = basins.length; const br = +(Math.min(rx, rz) * 0.5).toFixed(2); basins.push({ center: [+px.toFixed(2), +pz.toFixed(2)], y: +fl.toFixed(2), radius: br, depth: 0.9 }); water.push({ center: [px, pz], radius: +(br * 0.57).toFixed(2), y: +(fl - 0.35).toFixed(2), basin: bidx }); focus = [px, fl - 0.3, pz]; }
    if (frad > 0) { const fx = ent[0] - focus[0], fz = ent[1] - focus[2], fL = Math.hypot(fx, fz) || 1; focus = [focus[0] + fx / fL * (frad + 0.9), focus[1], focus[2] + fz / fL * (frad + 0.9)]; }
    m.focus = focus.map(v => +v.toFixed(2));
    const from = ch[sp.entrance.from]; const dx = from[0] - x, dz2 = from[2] - z, L = Math.hypot(dx, dz2) || 1;
    const ex = x + dx / L * rx * 0.75, ez = z + dz2 / L * rz * 0.75, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
    sp.entrance.pos = [+ex.toFixed(2), +(cy - 3.2 * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];
    sp.hall = [x, cy, z, rx, rz];
    if (sp.glow) glows.push({ space: k, pos: [m.focus[0], Math.max(m.focus[1], fl + 2.5), m.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
    spaces[k] = sp;
  }
  // The way from the pool hall to the spider den is closed (25.11.): a rockfall fills the passage mouth on the den side, so the start never leads straight into it
  c.solid(-27, 8.0, 11.0, 12.5, 10.0, 1.3);
  // kattoaukko (kuunvalo) kammiossa C
  c.tube([[8, 12, -8], [8, 40, -8], [8, 60, -8]], [2.4, 2.6, 3.0]);
  // ---- Laajennus (23.11.): 16 uutta kammiota (10 maatasolla, 6 yläkerroksessa); suunnitelma docs/plans/proposals/ehdotus_aloitusalue_laajennus.md ----
  // Oma satunnaisgeneraattori (r3) ja lisäys vasta vanhan geometrian jälkeen: vanhat kammiot ja käytävät pysyvät samoina (luolan `min` lukitaan alla).
  {
    let s3 = 31337; const r3 = () => { s3 = (s3 * 1103515245 + 12345) & 0x7fffffff; return s3 / 0x7fffffff; };
    const j3 = (a) => (r3() - 0.5) * 2 * a;
    // [x, y, z, rx, rz]; y: lattia noin y + 1,5 - 3,2 (maataso 8 -> lattia 6,3; yläkerros 20,7 -> lattia 19)
    const NEW = {
      I: [-48, 8, -16, 6.5, 6.5], J: [-46, 8, 32, 3.6, 10], K: [-22, 8, 44, 7, 6], L: [14, 9, 38, 7, 6.5], M: [46, 9, 26, 6.5, 6.5],
      N: [60, 9, -8, 6, 6], O: [34, 9, -30, 7, 6.5], P: [12, 8, -48, 6.5, 6], Q: [-36, 7, -42, 6.5, 6.5], R: [-47, 8, 10, 5.5, 5.5],
      S: [-30, 8, -20, 6, 6], T: [28, 9, 28, 6.5, 6], U: [-48, 8, -32, 6, 6], V: [44, 9, -16, 6.5, 6.5], W: [6, 8, -30, 6, 6], X: [60, 9, 16, 6, 6],
    };
    const NP = (k) => [NEW[k][0], NEW[k][1] + 1.5, NEW[k][2]];
    for (const k in NEW) { const [x, y, z, rx, rz] = NEW[k]; c.hall(x, y + 1.5, z, rx, 5.3, rz, 3.2); }
    // yhteydet: [a, b, tyyppi]; jokaisessa kammiossa vähintään kaksi reittiä, yläkerrokseen kiipeily tai ryömintä
    const NEWLINKS = [["A", "I", "normal"], ["I", "Q", "crawl"], ["F", "J", "normal"], ["J", "R", "crawl"], ["R", "A", "normal"], ["E", "K", "normal"], ["K", "L", "crawl"], ["E", "L", "normal"],
      ["L", "M", "normal"], ["D", "M", "normal"], ["M", "N", "normal"], ["H", "N", "normal"], ["N", "O", "crawl"], ["C", "O", "normal"], ["O", "P", "normal"], ["G", "P", "crawl"],
      ["G", "Q", "normal"], ["Q", "I", "normal"],
      ["B", "S", "normal"], ["I", "S", "crawl"], ["S", "U", "normal"], ["Q", "U", "normal"], ["I", "U", "crawl"], ["L", "T", "normal"], ["M", "T", "crawl"], ["O", "V", "normal"], ["N", "V", "crawl"], ["V", "X", "normal"], ["G", "W", "normal"], ["P", "W", "crawl"], ["M", "X", "normal"], ["H", "X", "crawl"]];
    const PT = (k) => (NEW[k] ? NP(k) : P(k));
    // käytävän pää kammion reunalla (ei keskellä): keskikohta on usein altaan tai pesän paikka, ja käytävä siinä muuttaisi lattiaa (test_spaces: altaan reunat)
    const PTO = (k, toward) => {
      const h = NEW[k] || ch[k], base = PT(k), t = PT(toward);
      const dx = t[0] - base[0], dz = t[2] - base[2], L = Math.hypot(dx, dz) || 1, rr = 1.0 * Math.min(h[3], h[4]);
      return [base[0] + dx / L * rr, base[1], base[2] + dz / L * rr];
    };
    // Nousu (kiipeily tai ryömintä ylös): jyrkkyys enintään noin 25 astetta, joten polku mutkittelee sivulle, jos suora matka olisi liian lyhyt (navigointi ei nouse jyrkkää)
    const ramp = (pa, pb, r0) => {
      const dxz = Math.hypot(pb[0] - pa[0], pb[2] - pa[2]) || 1, dy = Math.abs(pb[1] - pa[1]);
      const target = dy * 2.3;
      const nx = -(pb[2] - pa[2]) / dxz, nz = (pb[0] - pa[0]) / dxz;
      let amp = 0; if (target > dxz * 1.02) { amp = Math.sqrt(Math.max((target / dxz - 1) * 2, 0)) * dxz * 0.4; }
      const sg = r3() < 0.5 ? -1 : 1, N = 9, pts = [];
      for (let i = 0; i <= N; i++) { const t = i / N, sw = Math.sin(Math.PI * t) * amp * sg; pts.push([pa[0] + (pb[0] - pa[0]) * t + nx * sw, pa[1] + (pb[1] - pa[1]) * t, pa[2] + (pb[2] - pa[2]) * t + nz * sw]); }
      c.tube(pts, r0); return pts;
    };
    for (const [a, b, type] of NEWLINKS) {
      const up0 = Math.abs(PT(a)[1] - PT(b)[1]) > 3;
      const r0 = type === "crawl" ? 1.3 : (up0 ? 3.1 + r3() * 0.3 : 2.2 + r3() * 0.6);   // nousut leveämpiä: kapea kohinan kaventama putki ei päästä navigointia ylös
      const up = Math.abs(PT(a)[1] - PT(b)[1]) > 3;
      const pa = PTO(a, b), pb = PTO(b, a);
      const pts = up ? ramp(pa, pb, r0) : c.wind(pa, pb, r0, 3.0, 3, 0, j3);
      if (type === "wet") { const m = pts[2]; basins.push({ center: [+m[0].toFixed(2), +m[2].toFixed(2)], y: +(m[1] - r0).toFixed(2), radius: 2.6, depth: 0.6 }); water.push({ center: [m[0], m[2]], radius: 1.5, y: +(m[1] - r0 - 0.2).toFixed(2), basin: basins.length - 1 }); }
    }
    // pääpiirteet geometriana (kullakin oma, erilainen kuin vanhoilla): lattia fl = hallin keskikorkeus - 3,2
    for (const k in NEW) {
      const [x, y, z, rx, rz] = NEW[k]; const cy = y + 1.5, fl = cy - 3.2;
      if (k === "I") { for (let i = 0; i < 4; i++) c.solid(x - 4.5 + i * 2.4, fl + 0.3 + i * 0.5, z, 1.5, 0.8, 5.0); }                      // porrastetut terassit
      else if (k === "J") { c.solid(x + 1.8, fl + 0.4, z - 4, 0.9, 1.6, 1.6); c.solid(x - 1.8, fl + 0.4, z + 2, 0.9, 1.6, 1.6); }              // pitkä kaikukäytävä (kapea, kaksi pilaria)
      else if (k === "K") { c.pit(x, fl - 0.4, z, 3.2, 2.6, 3.2); }                                                                           // upotettu kuoppa
      else if (k === "L") { c.tube([[x - 2.6, cy + 1, z], [x - 2.6, cy + 9, z], [x - 2.6, cy + 17, z]], [1.3, 1.1, 1.0]); c.tube([[x + 2.6, cy + 1, z + 1], [x + 2.6, cy + 9, z + 1], [x + 2.6, cy + 16, z + 1]], [1.2, 1.0, 0.9]); }   // kaksi savupiippua
      else if (k === "M") { for (let i = 0; i < 5; i++) c.solid(x - 4.2 + i * 1.8, fl + 0.3 + i * 0.5, z + j3(0.3), 1.1, 0.7, rz * 0.7); }       // vinolattia: rinne kammion läpi
      else if (k === "N") { }   // tavallinen sali (rinnerakenteet aiheuttivat proppilöydöksiä)
      else if (k === "O") { for (let i = 0; i < 6; i++) c.solid(x - 5.2 + i * 1.5, fl + 1.2, z + j3(2.5), 0.45, 1.5, 1.8); }                         // pystyyn nojaavat laatat
      else if (k === "P") {   // chasm and bridge stone: a thin ellipsoid was eaten by the noise (10.12.2026), so the bridge is a slab. No extra calm zone: the noise is what leaves a walkable way out of the chasm
        c.pit(x, fl - 1.2, z, rx * 0.8, 3.5, 1.8); c.c.slabs = c.c.slabs || [];
        c.c.slabs.push({ center: [x, fl - 0.6, z], half: [rx * 0.95, 0.85, 1.0], rot: [0, 0, 0] });
      }
      else if (k === "Q") { for (let i = 0; i < 4; i++) { c.solid(x - 3.9 + i * 2.6, fl + 0.3, z - 2.8, 0.55, 2.6, 0.55); c.solid(x - 3.9 + i * 2.6, fl + 0.3, z + 2.8, 0.55, 2.6, 0.55); } }   // pylväsrivi
      else if (k === "R") { c.tube([[x, cy + 2, z], [x + 0.4, cy + 9, z + 0.3], [x + 0.8, cy + 15, z + 0.4]], [0.9, 0.6, 0.5]); }                   // katossa halkeama
      else if (k === "S") { }   // tavallinen sali
      else if (k === "T") { c.solid(x - 3.2, fl + 1.2, z, 0.9, 2.6, 0.9); c.solid(x + 3.2, fl + 1.2, z, 0.9, 2.6, 0.9); c.solid(x, fl + 3.1, z, 3.3, 0.5, 0.9); }   // sortunut kaari (kaksi pylvästä ja poikkipalkki)
      else if (k === "U") { c.pit(x - 2.8, fl - 0.4, z, 2.4, 1.6, 2.4); c.pit(x + 2.8, fl - 0.4, z + 1.0, 2.2, 1.5, 2.2); }                      // kaksi kuvetta
      else if (k === "V") { for (let i = 0; i < 4; i++) c.solid(x, fl + 0.3 + i * 0.5, z - 3.4 + i * 1.7, rx * 0.6, 0.6, 0.7); }                    // penkkirivi (porrastus)
      else if (k === "W") { c.tube([[x, cy + 2, z], [x, cy + 9, z], [x, cy + 16, z]], [0.7, 0.5, 0.5]); c.pit(x, fl - 0.4, z, 1.8, 1.4, 1.8); }    // vuotava katto ja kuoppa
      else if (k === "X") { }                                                                                                                      // matala ryömintäkammio (ei lisäpiirteitä; paikka piilotetulle huoneelle)
    // uusien tilojen tiedot (data/spaces.json I-X): sisäänkäynti, näkymäkohde ja sali kuten vanhoilla tiloilla
    const FOCUS = { I: (x, fl, z) => [x + 2, fl + 3.6, z], J: (x, fl, z) => [x, fl + 3.4, z], M: (x, fl, z) => [x, fl + 3.8, z], O: (x, fl, z) => [x, fl + 5.0, z], V: (x, fl, z) => [x, fl + 4.2, z], L: (x, fl, z) => [x - 2.6, fl + 3.0, z], R: (x, fl, z) => [x + 0.4, fl + 3.0, z], T: (x, fl, z) => [x, fl + 2.0, z + 1.5] };   // muut: salin keskipiste
    for (const k in NEW) {
      const sp = JSON.parse(JSON.stringify(SPD.spaces[k])); const [x, y, z, rx, rz] = NEW[k]; const cy = y + 1.5, fl = cy - 3.2;
      const from = PT(sp.entrance.from), dx = from[0] - x, dz2 = from[2] - z, L = Math.hypot(dx, dz2) || 1;
      const ef = k === "J" ? 0.4 : 0.75;
      const ex = x + dx / L * rx * ef, ez = z + dz2 / L * rz * ef, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
      sp.entrance.pos = [+ex.toFixed(2), +(cy - 3.2 * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];
      sp.main.focus = (FOCUS[k] ? FOCUS[k](x, fl, z) : [x, fl + 1.6, z]).map(v => +v.toFixed(2));
      sp.hall = [x, cy, z, rx, rz];
      if (sp.glow && !glows.some(g => g.space === k)) glows.push({ space: k, pos: [sp.main.focus[0], Math.max(sp.main.focus[1], fl + 2.5), sp.main.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
      spaces[k] = sp;
    }
    SPACE_LINKS_EXTRA = NEWLINKS;
    }
  }
  c.c.ground_y = 46; c.c.ground_amp = 2.0;
  const sA = stub(c, [62, 2], 9.5, [1, 0], 10, "slump", 1);   // east wall of the merged eastern space (the old spot at H+4 ended up in the middle of open air after the expansion)
  R.r1.cave = c.bounds({ ymax: 54 });
  R.r1.cave.bounds.min = [-56, -8, -57];   // alaraja lukitaan (vain max kasvaa): lopullinen [-62,-8,-63] (huoneiden käsittely vähentää 6 m); pintaverkon ruudukko ja vanhat kammiot pysyvät samoina
  setTransition("r1", "to_r2", sA);
  R.r1.transitions.find(x => x.id === "to_r2").blend = 30;   // geologia, ääni ja valo vaihtuvat vähitellen rajan tuntumassa
  R.r1.spawn = [-28, 0];
  R.r1.lights = [{ pos: [-30, 6, 0], color: [0.4, 0.65, 1.0], energy: 12, range: 40 }, { pos: [8, 6, -8], color: [0.9, 0.55, 0.25], energy: 10, range: 34 }, { pos: [-2, 6, 16], color: [0.5, 1.0, 0.8], energy: 9, range: 34 }, { pos: [36, 6, 2], color: [0.8, 0.5, 1.0], energy: 8, range: 30 }];
  R.r1.landmarks = [{ kind: "camp", pos: [-12, -16] }, { kind: "ruin", pos: [28, 28], y: 7.3 }, ...(SPD.landmarks || [])];   // 5.12.: hautakummun keskikivi korvaa pystykivimerkit (päällekkäin pesän kanssa)   // rauniosali T: kivikitistä koottu kokonaisuus (patsas osana)
  // Herätysallas (25.11.): iso uimaallas aloituskammion keskellä (spawn = altaan keskipiste), josta pelaaja uiden nousee rannalle (Player.swimming, Intro)
  { const sh = { c: [-30, 9.5, 0], rx: 9.2, rz: 8.05, low: 3.2 }, px = -28.0, pz = 0.0;
    const dx = (px - sh.c[0]) / sh.rx, dz = (pz - sh.c[2]) / sh.rz, pf = +(sh.c[1] - sh.low * Math.sqrt(Math.max(1 - dx * dx - dz * dz, 0))).toFixed(2);
    basins.push({ center: [px, pz], y: pf, radius: 11.5, depth: 10.0, bucket: 0.6, swim: true, beach: { angle: 163, half_angle: 55, d0: 5.5, y0: 0.7, d1: 15.0, y1: 3.0, headroom: 6.0 } });   // leveä, lähes tasainen ranta länteen (pelaajan alkukatse): suoraan eteenpäin uiden pääsee maihin
    water.push({ center: [px, pz], radius: 5.3, y: +(pf - 0.35).toFixed(2), basin: basins.length - 1 }); }
  // Reikä katossa altaan yläpuolella (tarina: pelaaja putosi tästä): pystykuilu hallin katosta ylös ja kylmä valo sen päässä
  R.r1.cave.tubes.push({ points: [[-28, 12, 0], [-28, 38, 0]], radius: [2.6, 2.2] });
  R.r1.lights.push({ pos: [-28, 33, 0], color: [0.62, 0.78, 1.0], energy: 12, range: 36 });
  R.r1.cave.water = water;
  R.r1.cave.basins = basins;
  R.r1.moon = false;                                    // suorituskyky: kuu ei pääse luolaan, mutta sen varjopassi piirsi luolan uudestaan joka kuvassa
  R.r1.start_dir = 163;                                 // alkukatse rannalle (asteina x-akselista kohti z-akselia)
  R.r1.start_mushrooms = [[-39.0, -1.8], [-40.5, -4.4], [-40.5, -7.2]];   // hehkuvat sienet rannalla, tulokulmasta oikealla
  // rannan takaosasta loivat käytävät naapurikammioihin (länsi ja luode): rannalta pääsee eteenpäin ilman etsimistä
  R.r1.cave.tubes.push({ points: [[-38.6, 4.4, 4.8], [-39.0, 6.3, 12.8], [-45.4, 8.9, 14.4]], radius: [2.6, 2.6, 2.6] });
  R.r1.cave.tubes.push({ points: [[-40.4, 4.4, -3.4], [-44.0, 6.4, -9.0], [-48.0, 8.9, -15.6]], radius: [2.6, 2.6, 2.6] });
  R.r1.glows = glows;
  R.r1.caches = [{ pos: [-29.7, -17.5], y: 5.1, hoard: { equipment: 0 }, items: { mineral: 3 }, map: true, style: 'remains' }, { pos: [-22, 44], hoard: { equipment: 1 }, items: { mineral: 4 }, gear: ['charm_tooth'], egg: 'sleeper', yaw_deg: 30 }, { pos: [-49.8, 8.6], hoard: { equipment: 1 } }, { pos: [17, 40], hoard: { equipment: 1 }, items: { mineral: 2 }, egg: 'supper' }];   // 7.12.: two of the three are one-off scenes (data/stashes.json eggs; user: caches more like easter eggs, not all)   // kartta ja kiviaines ovat samassa kätkössä
  R.r1.spaces = spaces;
  R.r1.space_links = SPD.links.concat(SPACE_LINKS_EXTRA);
  R.r1._lt = linkTubes;
  seed = 856871424;   // muiden alueiden satunnaisluvut pysyvät ennallaan
}

// ---------- r2: rotko ja kuilu (pitkä S-käyrä, valtava kuilu, kapea siltakivi, reunakielekkeet, alakammio) ----------
{
  const c = new Cave(7311);
  const west = [[-50, 14, 10], [-40, 14, 6], [-28, 14, -4], [-16, 14, -8], [-7, 14, -3]];
  const east = [[7, 14, 3], [16, 14, 10], [28, 14, 8], [40, 14, 0], [52, 14, -4]];
  c.tube(west, 5.8); c.tube(east, 5.8);
  c.pit(0, 6, 0, 12, 13.5, 9);               // kuilu (pohja samalla tasolla kuin alakammion lattia)
  c.solid(0, 7.3, 0, 14, 1.7, 2.7);          // siltakivi kuilun yli
  c.solid(-7, 8, -9, 3, 3, 3); c.solid(8, 8.5, 9, 3.5, 3.5, 3);  // kallionlohkareita rotkon pohjalla
  // reunakielekkeet ja sivukammiot kahdella tasolla
  c.hall(-30, 17, 18, 6, 4, 6, 3, false); c.wind([-28, 14, -4], [-30, 17, 18], 3.0, 2, 3);
  c.hall(24, 16, -14, 7, 4, 6, 3); c.wind([28, 14, 8], [24, 14.2, -14], 3.0, 2, 3);
  c.hall(14, 24, 24, 5, 3, 5, 2, false); c.wind([16, 14, 10], [14, 24, 24], 3.0, 2, 3);   // yläreunan kololuola
  // alakammio kuilun pohjalla, polku itärotkosta
  // länsikielekkeen kammion sisäänkäynti: aiempi tunneli alkoi rotkon seinästä korkealta (saareke); ramppi nousee oikopolun lattiasta. Itäinen yläkammio (matala linssi) on edelleen poissa asutuksesta: kolme ramppiyritystä ei yhdistänyt sitä (ks. CLAUDE.md avoimet)
  c.tube([[-26, 5.8, 18], [-22, 7.8, 22], [-26, 9.8, 27], [-32, 11.8, 25], [-33, 13.2, 20]], 2.8);
  c.hall(0, -4, 12, 11, 5, 10, 3.5);
  c.tube([[28, 14, 8], [34, 10, 16], [30, 5, 24], [20, 0, 26], [10, -3, 20], [3, -3, 14]], 3.0);   // loiva ramppi alakammioon (n. 23 astetta)
  // oikopolku läntisestä rotkosta alakammioon
  c.tube([[-28, 14, -4], [-30, 10, 6], [-24, 5, 16], [-14, 1, 22], [-4, -2, 20], [0, -3, 14]], 3.0);   // loiva oikopolku alakammioon
  // Expansion (approved 25.11.): five more chambers on the rift's outer edges; deterministic, own rng so older geometry stays put
  c.hall(-48, 16, -14, 6, 4, 6, 3); c.wind([-40, 14, 6], [-48, 16, -14], 3.0, 2, 3);      // P: west outer chamber
  c.hall(-16, 16, -24, 6, 4, 6, 3); c.wind([-16, 14, -8], [-16, 16, -24], 3.0, 2, 3);      // Q: north-west chamber
  c.hall(58, 16, 18, 6, 4, 6, 3); c.tube([[52, 14, -4], [55, 14.6, 4], [57, 15.2, 11], [58, 15.8, 15]], 3.0);            // S: south-east chamber
  c.hall(-4, 26, -22, 5, 3.5, 5, 2.5); c.tube([[-14, 16, -24], [-10, 20, -24], [-6, 24, -22]], 2.4);   // U: upper chamber above Q (climb)
  // X (3.12.2026, user: grander): the widow's hall, a vast low nave below P and Q (floor about -2, ceiling about 12); passages from P and Q come down to its floor
  c.hall(-26, 1, -31, 12, 10, 11.5, 3); c.tube([[-46, 15, -16], [-40, 11, -20], [-33, 6, -23], [-29, 2.5, -25], [-28, 0.5, -27]], 3.0);
  c.tube([[-18, 15, -26], [-22, 10, -26], [-24, 5, -26], [-26, 1.5, -28]], 2.6);
  c.tube([[54, 15, 14], [48, 14.6, 8], [41, 14.2, 1]], 2.8);                                  // second route S -> east rift
  c.tube([[-6, 25, -20], [-8, 22, -14], [-12, 17, -10], [-14, 14.5, -8]], 2.4);               // second route U -> west rift (climb)                              // second route Q -> X (steep)
  c.area(55, 12, 4, 5, 8); c.area(58, 12, 15, 5, 5); c.area(-30, 12, 18, 5, 5); c.area(-44, 12, 8, 6, 6); c.area(-22, 12, -6, 8, 6); c.area(16, 12, 9, 8, 6); c.area(36, 12, 3, 8, 6);
  const sW = stub(c, [-48, 10], 14, [-1, 0], 10, "slump", -1);
  const sE = stub(c, [50, -4], 14, [1, 0], 10, "split", 1);
  const sS = stub(c, [24, -18], 16, [0, -1], 10, "ruin", 1);   // towards the ruined halls (r4); gate models pending
  // Tyyli: oma geologia (lämmin, punertava ja voimakkaasti kerroksellinen kallio) ja pehmeämpi kohina; ei valokuvatekstuureja
  c.c.noise = SKIP.includes("noise") ? { amp_big: 2.6, amp_small: 0.45, freq_big: 0.045, freq_small: 0.2 } : { amp_big: 2.6, amp_small: 0.3, freq_big: 0.045, freq_small: 0.2 };
  c.c.look = { floor: [0.29, 0.29, 0.30], wall: [0.23, 0.23, 0.26], ceil: [0.11, 0.11, 0.14], accent: [0.74, 0.77, 0.70], pattern_scale: 0.09, contrast: 0.45, strata: 0.12, crack_amount: 0.35 };   // 3.12.2026: the weavers' region: cold, grey rock with a pale silk accent (was warm red)
  // lisäyhteydet: jokaisella tilalla vähintään kaksi reittiä
  if (!SKIP.includes("tubes")) c.wind([-30, 17, 18], [-3, -4, 13], 3.0, 2, 3);     // länsikielekkeet -> alakammio
  if (!SKIP.includes("tubes")) c.wind([14, 24, 24], [24, 16, -14], 2.0, 2, 4);     // yläpoukama -> itäkielekkeet (ahdas)
  // Tilat (data/spaces.json r2): jokaisella oma pääpiirre geometriana; ei toisteta aloitusalueen pääpiirteitä
  const SP2 = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r2;
  const H2 = { R: [0, 14, 0, 12, 9, 5.8], W: [-30, 17, 18, 6, 6, 3], E: [24, 16, -14, 7, 6, 3], N: [14, 24, 24, 5, 5, 2], L: [0, -4, 12, 11, 10, 3.5], P: [-48, 16, -14, 6, 6, 3], Q: [-16, 16, -24, 6, 6, 3], S: [58, 16, 18, 6, 6, 3], U: [-4, 26, -22, 5, 5, 2.5], X: [-26, 1, -31, 12, 11.5, 3] };
  // measured floors (debug/room_floors.tscn, 3.12.2026): the noise lowers the floors by several metres from cy - low, so the walkable passages land on the real floor
  const F2 = { A: 10.8, B: 0.4, C: 1.0, D: -0.9, E: 10.0, F: 7.6, G: 10.1, H: 10.1, I: 12.2, J: 9.5, K: 10.1, L: -9.5, M: 0.9, N: 18.2, P: 12.3, Q: 10.6, R: 9.1, S: 13.6, T: -11.5, U: 16.9, V: 15.7, W: 7.4, X: -2.0, Y: 13.6, Z: 8.4 };
  extHalls(c, H2, SP2, 2222, F2);
  c.c.platforms = c.c.platforms || []; c.c.platforms.push({ center: [14, 24], y: 18.2, radius: 5.0, height: 4.0 });   // N: one flat floor at the level of the old shaft (the floor was a jumble of 18-26 m)
  rampLink(c, [-4.1, F2.H, -38.1 + 3.3], [-4, F2.U, -22 - 3.0], 2.6, [], 1);   // 3.12.2026: walkable way up to the upper chamber U (before: climb only)
  const spaces2 = {}, glows2 = [];
  for (const k in SP2.spaces) {
    const sp = JSON.parse(JSON.stringify(SP2.spaces[k])), m = sp.main;
    if (SKIP.includes("feat")) { m.kind = "none"; }
    const [x, cy, z, rx, rz, low] = H2[k], fl = (sp.ext || k === "N") ? F2[k] : cy - low;   // 3.12.2026: shaped features stand on the measured floor (they floated 2-4 m above it)
    let focus = [x, fl + 1.5, z];
    if (m.kind === "chasm") focus = [0, 10.8, 0];
    else if (m.kind === "terraces") { c.c.platforms = c.c.platforms || []; [[4.8, 0.6], [3.5, 1.2], [2.2, 1.8]].forEach(([r, d]) => c.c.platforms.push({ center: [x, z], y: +(fl - d).toFixed(2), radius: r, height: 4.0 })); focus = [x, fl - 1.8 + 1.6, z]; }
    else if (m.kind === "geode") { for (let i = 0; i < m.count; i++) { const a = Math.PI * 2 * i / m.count + 0.2; c.solid(x + Math.cos(a) * 4.2, fl + 0.3, z + Math.sin(a) * 4.2, 0.7, 2.0 + 0.6 * (i % 3), 0.8); } focus = [x, fl + 1.8, z]; }
    else if (m.kind === "fins") { for (let i = 0; i < m.count; i++) c.solid(x - 2.4 + i * 2.4, fl + 1.2, z + (i % 2 ? 1.5 : -1.5), 0.35, 2.4, 2.6); focus = [x + 1.2, fl + 2.2, z]; }
    else if (m.kind === "mound") { c.solid(x, fl - 0.5, z - 5.0, 6.0, 1.9, 3.6); focus = [x, fl + 2.6, z - 5.0]; }
    else if (m.kind === "split_boulder") { c.solid(x, fl + 2.2, z - 3.3, 2.6, 2.6, 2.0); c.solid(x, fl + 2.2, z + 3.3, 2.6, 2.6, 2.0); focus = [x, fl + 2.0, z]; }
    else if (m.kind === "stalactites") { let sd = 4242 + k.charCodeAt(0); const rg = () => { sd = (sd * 1103515245 + 12345) & 0x7fffffff; return sd / 0x7fffffff; }; for (let i = 0; i < m.count; i++) { const a = rg() * Math.PI * 2, rr = 0.3 + 0.5 * rg(); c.solid(x + Math.cos(a) * rx * rr, cy + 3.0, z + Math.sin(a) * rz * rr, 0.6, 1.9, 0.6); } focus = [x, fl + 1.6, z]; }
    else if (m.kind === "dunes") { [[-2.5, -1.5, 3.5, 3.0], [2.8, 1.2, 3.0, 2.6], [0.5, 3.8, 2.6, 2.0], [-1.5, -4.2, 2.4, 2.2]].forEach(d => c.solid(x + d[0], fl - 0.3, z + d[1], d[2], 1.2, d[3])); focus = [x, fl + 1.2, z]; }
    else if (m.kind === "rib_arches") { for (let i = 0; i < 2; i++) { const zz = z - 3.5 + 7 * i; c.solid(x - 3.5, cy, zz, 0.7, 4.2, 0.7); c.solid(x + 3.5, cy, zz, 0.7, 4.2, 0.7); c.solid(x, cy + 2.2, zz, 3.8, 0.7, 0.7); } focus = [x, fl + 1.8, z]; }
    else if (m.kind === "silk_nave") { const f0 = H2[sp.entrance.from], ea = Math.atan2(f0[2] - z, f0[0] - x), near = (a, b) => Math.abs(Math.atan2(Math.sin(a - b), Math.cos(a - b))) < 0.5; for (let i = 0; i < 8; i++) { const a = Math.PI * 2 * i / 8 + Math.PI / 8; if (near(a, ea) || near(a, -Math.PI / 2)) continue; c.solid(x + Math.cos(a) * rx * 0.62, fl + 6.5, z + Math.sin(a) * rz * 0.62, 0.95, 8.0, 0.95); } c.solid(x, fl - 0.6, z - rz * 0.62, 6.0, 1.4, 4.2); focus = [x, fl + 2.6, z - rz * 0.62]; }   // ring of pillars (floor to ceiling; the ones in the line of sight from the entrance and in front of the dais are left out) and a broad dais at the far (south) end
    else if (m.kind === "fallen_vault") { c.solid(x + 1.8, fl + 0.8, z - 1, 2.0, 1.4, 2); c.solid(x + 3.2, fl + 1.4, z + 1.5, 1.6, 1.9, 1.8); c.solid(x + 1.0, fl + 0.4, z + 3.8, 2.6, 0.9, 1.4); focus = [x - 0.6, fl + 2.0, z - 1.0]; }
    if (m.shape) { const f0 = H2[sp.entrance.from], q = Math.hypot(f0[0] - x, f0[2] - z) || 1; focus = shapeFeature(c, m.shape, x, fl, cy, z, (f0[0] - x) / q, (f0[2] - z) / q) || focus; if (m.shape.lift) focus = [focus[0], focus[1] + m.shape.lift, focus[2]]; delete sp.ext; }
    m.focus = focus.map(v => +v.toFixed(2));
    const from = H2[sp.entrance.from], dx = from[0] - x, dz = from[2] - z, L = Math.hypot(dx, dz) || 1;
    const ex = x + dx / L * rx * 0.75, ez = z + dz / L * rz * 0.75, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
    sp.entrance.pos = [+ex.toFixed(2), +(fl + low - low * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];   // same floor basis as the feature
    sp.hall = [x, cy, z, rx, rz];
    if (sp.glow) glows2.push({ space: k, pos: [m.focus[0], Math.max(m.focus[1], fl + 2.5), m.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
    spaces2[k] = sp;
  }
  R.r2.spaces = spaces2; R.r2.space_links = SP2.links; R.r2._lt = {}; R.r2.glows = glows2;
  const b2min = R.r2.cave.bounds.min;   // lähtötiedoston alaraja säilytetään: pintaverkon ruudukko ei saa siirtyä (ohut siltakivi)
  R.r2.cave = c.bounds({ ymin: -16, ymax: 36 }); R.r2.cave.bounds.min = b2min.map((v, i) => { const need = R.r2.cave.bounds.min[i]; return i === 1 || need >= v ? v : +(v - Math.ceil((v - need) / 0.7) * 0.7).toFixed(2); });   // laajentuu vain kokonaisina soluina (ruudukko ei siirry)
  setTransition("r2", "from_r1", sW); R.r2.transitions.find(x => x.id === "from_r1").blend = 30; setTransition("r2", "to_r3", sE); setTransition("r2", "to_r4", sS);
  R.r2.spawn = [-44, 9];
  // 3.12.2026 (docs/plans/ecology/suunnitelma_heimot.md): emo (Elder Spider, siirretty r5:ltä) alimmassa salissa L, kuningatar (Glowing Widow) omassa siivessään X; kuningattaren kuolema herättää ja raivostuttaa emon (`avenges`)
  R.r2.giants = [
    { id: "g1", species: "elder_spider", pos: [4, 9], y: -7, cache_at: [1.5, 7], hoard: { equipment: 3 }, avenges: "g2" },   // flat floor in the hall (the default offset lands on a slope)
    { id: "g2", species: "widow_giant", pos: [-26, -38], y: 0, cache_at: [-26, -33], hoard: { equipment: 3 } },   // on the dais of the widow's hall X
  ];
  // 3.12.2026: r2 is the weavers' tribe nest (data/tribes.json r2: mother, queen, three colonies, court; golem border watch); one small nest and wanderers on the outer galleries
  R.r2.monsters = [{ type: "slag_spider", weight: 3 }];   // 3.12.2026: only small, outrunnable spiders along the through-route (user: the region was impassable)
  R.r2.nests = [{ id: "n2", species: "slag_spider", cap: 4, start: 2, guards: 1 }];   // one nest: every nest in the cave has its own structure (test_dens); the burrow moved here from the r4 spider nest (removed 3.12.2026)
  R.r2.theme = { fog: [0.04, 0.05, 0.06], lava: false, tint: [0.80, 0.88, 0.92] };
  R.r2.landmarks = [{ kind: "markers", pos: [36, 3] }];   // no camp: nobody but the weavers lives here
}

// ---------- r3: katedraali (pitkä nave, kaksi pylväsriviä, sivukäytävät, kivikielekkeet, apsis) ----------
{
  const c = new Cave(9187);
  c.hall(0, 19, 0, 14, 17, 30, 10, false);
  for (let z = -22; z <= 22; z += 8) for (const x of [-7.5, 7.5]) c.solid(x + jit(0.6), 18, z + jit(1), 1.7, 17, 1.7);
  for (const x of [-11.9, 11.9]) for (const z of [-16, 0, 16]) c.solid(x, 18, z, 3.2, 1.3, 6);       // kivihyllyt seinillä
  c.area(0, 10, 0, 6, 26); c.area(-12, 10, 0, 3, 24); c.area(12, 10, 0, 3, 24);
  // sivukäytävät
  c.tube([[-18, 12, 28], [-18, 12, 0], [-18, 12, -24]], 3.6); c.tube([[18, 12, 28], [18, 12, 0], [18, 12, -24]], 3.6);
  c.tube([[-14, 13, 20], [-18, 12, 18]], 2.8); c.tube([[14, 13, -20], [18, 12, -18]], 2.8);
  // The eastern service route stays outside the central encounter and joins the exit beyond the rear chamber.
  c.tube([[3, 10.5, 42], [9, 10.7, 39], [15, 11.6, 33], [18, 12, 27]], 3.2);
  c.tube([[18, 12, -23], [19, 12.0, -30], [20.5, 12.3, -37], [17.5, 12.4, -45.4]], 3.2);
  // apsis
  c.hall(0, 13, -46, 13, 10, 12, 8);
  c.tube([[0, 12, -26], [0, 12, -34]], 4.5);
  // sisääntulokammio ja luoteiskammio
  c.hall(0, 10, 44, 8, 5, 7, 3);
  c.tube([[0, 12, 22], [0, 11, 32], [0, 10.5, 40]], 3.6);   // tulee saliin sen sisältä (ei jyrkän päätyseinän kautta)
  c.hall(-28, 10, -24, 6, 4, 6, 3);
  c.tube([[-18, 12, -24], [-28, 10, -24]], 2.8);
  c.tube([[-8, 10, -22], [-18, 11, -23], [-28, 10, -24]], 3.0);   // suora yhteys navesta luoteiskammioon
  // pesäkammiot sivukäytävien takana (oma tila: pesä ei ole avoimessa salissa)
  c.hall(34, 13, -14, 8, 5, 8, 3.5, false); c.tube([[18, 12, -14], [26, 12.5, -14], [34, 13, -14]], 3.2);
  c.hall(-34, 13, 14, 8, 5, 8, 3.5, false); c.tube([[-18, 12, 14], [-26, 12.5, 14], [-34, 13, 14]], 3.2);
  // Expansion 26.11.: two more chambers off the side tunnels (own rng)
  { let sx = 9191; const jx = (a) => { sx = (sx * 1103515245 + 12345) & 0x7fffffff; return (sx / 0x7fffffff - 0.5) * 2 * a; };
    c.hall(40, 12, 22, 6, 4, 6, 3); c.wind([18, 12, 24], [40, 12, 22], 2.8, 2, 3, 0, jx);
    c.hall(-42, 12, -6, 6, 4, 6, 3); c.wind([-18, 12, -4], [-42, 12, -6], 2.8, 2, 3, 0, jx); }
  // Tyyli (21.11.): oma geologia (kylmä, sinertävä kallio) ja pehmeämpi kohina; ei valokuvatekstuureja
  c.c.noise = { amp_big: 2.6, amp_small: 0.3, freq_big: 0.045, freq_small: 0.2 };
  c.c.look = { floor: [0.30, 0.30, 0.38], wall: [0.24, 0.25, 0.34], ceil: [0.13, 0.14, 0.22], accent: [0.55, 0.62, 0.90], pattern_scale: 0.08, contrast: 0.45, strata: 0.14, crack_amount: 0.35 };
  // lisäyhteydet: jokaisella tilalla vähintään kaksi reittiä (data/spaces.json r3 links); oma satunnaisluku (ei siirrä muiden alueiden lukuja)
  let sj3 = 777; const j3 = (a) => { sj3 = (sj3 * 1103515245 + 12345) & 0x7fffffff; return (sj3 / 0x7fffffff - 0.5) * 2 * a; };
  c.wind([0, 10.5, 40], [-30, 13, 17], 2.4, 2, 3, 0, j3);      // sisääntulokammio -> hyllyjen kammio (ahdas)
  c.wind([30, 13, -16], [4, 13, -42], 2.4, 2, 3, 0, j3);       // murskeen kammio -> korotettu pohja
  c.wind([-28, 10, -24], [-6, 13, -42], 2.8, 2, 3, 0, j3);     // kaatuneet laatat -> korotettu pohja
  // Tilat (data/spaces.json r3): jokaisella oma pääpiirre geometriana, eri kuin muilla alueilla
  const SP3 = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r3;
  const H3 = { N: [0, 19, 0, 14, 30, 10], A: [0, 13, -46, 13, 12, 8], E: [0, 10, 44, 8, 7, 3], W: [-28, 10, -24, 6, 6, 3], P: [34, 13, -14, 8, 8, 3.5], Q: [-34, 13, 14, 8, 8, 3.5], R: [40, 12, 22, 6, 6, 3], S: [-42, 12, -6, 6, 6, 3] };
  extHalls(c, H3, SP3, 3340);
  const spaces3 = {}, glows3 = [];
  for (const k in SP3.spaces) {
    const sp = JSON.parse(JSON.stringify(SP3.spaces[k])), m = sp.main;
    const [x, cy, z, rx, rz, low] = H3[k], fl = cy - low;
    let focus = [x, fl + 1.5, z];
    if (m.kind === "colonnade") focus = [0, 15, 4];   // pylväsrivit ovat salin omaa geometriaa
    else if (m.kind === "dais") { c.solid(0, fl + 0.3, -47, 5.5, 1.1, 4.5); c.solid(0, fl + 1.1, -47.5, 3.2, 0.9, 2.6); focus = [0, fl + 3.4, -44.5]; }
    else if (m.kind === "veins") { for (let i = 0; i < 6; i++) c.solid(x + (i % 2 ? 6.0 : -6.0), fl + 1.6 + (i % 3) * 0.8, z - 3 + i * 1.2, 0.6, 0.35, 1.4); focus = [x - 4.6, fl + 2.4, z]; }
    else if (m.kind === "slabs") { c.solid(x - 3.4, fl + 1.4, z + 1.6, 0.4, 1.4, 1.6); c.solid(x - 1.8, fl + 1.4, z - 0.3, 0.4, 1.4, 1.6); c.solid(x - 3.2, fl + 1.4, z - 2.2, 0.4, 1.4, 1.5); focus = [x - 2.6, fl + 3.6, z - 0.2]; }   // pystyssä nojaavat laatat, joiden välissä on kapeita koloja
    else if (m.kind === "tailings") { c.solid(x + 3.0, fl + 0.4, z + 2.5, 2.4, 0.9, 2.0); c.solid(x + 4.4, fl + 0.3, z + 1.4, 1.5, 0.6, 1.3); c.solid(x + 2.0, fl + 0.25, z + 3.9, 1.3, 0.5, 1.0); focus = [x + 3.0, fl + 2.4, z + 2.5]; }
    else if (m.kind === "shelf") { c.solid(x - 6.0, fl + 2.2, z - 1, 1.6, 0.5, 4.2); focus = [x - 4.2, fl + 3.1, z - 1]; }
    else { const f0 = H3[sp.entrance.from], q0 = Math.hypot(f0[0] - x, f0[2] - z) || 1; const ek = expKind(c, m, x, cy, z, rx, rz, low, (f0[0] - x) / q0, (f0[2] - z) / q0); if (ek) focus = ek; }
    if (m.shape) { const f0 = H3[sp.entrance.from], q = Math.hypot(f0[0] - x, f0[2] - z) || 1; focus = shapeFeature(c, m.shape, x, fl, cy, z, (f0[0] - x) / q, (f0[2] - z) / q) || focus; if (m.shape.lift) focus = [focus[0], focus[1] + m.shape.lift, focus[2]]; delete sp.ext; }
    m.focus = focus.map(v => +v.toFixed(2));
    const from = H3[sp.entrance.from], dx = from[0] - x, dz = from[2] - z, L = Math.hypot(dx, dz) || 1;
    const ex = x + dx / L * rx * 0.75, ez = z + dz / L * rz * 0.75, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
    sp.entrance.pos = [+ex.toFixed(2), +(cy - low * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];
    sp.hall = [x, cy, z, rx, rz];
    if (sp.glow) glows3.push({ space: k, pos: [m.focus[0], Math.max(m.focus[1], fl + 2.5), m.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
    spaces3[k] = sp;
  }
  R.r3.spaces = spaces3; R.r3.space_links = SP3.links; R.r3._lt = {}; R.r3.glows = glows3;
  const sN = stub(c, [0, 48], 11, [0, 1], 10, "split", -1);
  const sW = stub(c, [-31, -24], 11, [-1, 0], 10, "split", 1);   // ends in a small chamber with a cache in its middle: no roof slab here
  const sE = stub(c, [8, -46], 14, [1, 0], 10, "choke", -1); sE.light = "far";   // daylight comes round the bend: the way out
  R.r3.cave = c.bounds({ ymax: 38 });
  setTransition("r3", "from_r2", sN); R.r3.transitions.find(x => x.id === "from_r2").blend = 30; R.r2.transitions.find(x => x.id === "to_r3").blend = 30; setTransition("r3", "to_r5", sW); setTransition("r3", "to_r6", sE);
  R.r3.spawn = [0, 40];
  R.r3.giants[0].pos = [-2, -4];
  R.r3.giants[0].space = "N";
  R.r3.lights = [{ pos: [0, 8, 10], color: [0.4, 0.65, 1.0], energy: 16, range: 60 }, { pos: [-12, 8, -14], color: [0.55, 0.5, 1.0], energy: 10, range: 42 }, { pos: [12, 8, 14], color: [0.5, 0.9, 1.0], energy: 10, range: 42 }, { pos: [0, 8, -44], color: [0.7, 0.4, 1.0], energy: 12, range: 40 }];
  R.r3.landmarks = [{ kind: "camp", pos: [4, 14] }, { kind: "markers", pos: [0, 30] }];
}

// ---------- r4: ryömintätilat (matalat mutkaiset putket, risteyskammiot, silmukoita ja umpikujia) ----------
{
  const c = new Cave(5521);
  const J = { J1: [-30, 8, 0], J2: [-14, 7, 10], J3: [2, 6, -6], J4: [16, 5, 8], J5: [28, 4, -10], J6: [-8, 6, -26], J7: [8, 5, 24], J8: [-26, 7, -20] };
  for (const k in J) c.hall(J[k][0], J[k][1] + 1.2, J[k][2], 4.5 + rnd() * 2, 3.2, 4.5 + rnd() * 2, 2.4);
  c.hall(2, 7, 4, 7, 4, 6, 3);   // keskuskammio
  const L = [["J1", "J2"], ["J2", "J3"], ["J3", "J4"], ["J4", "J5"], ["J3", "J6"], ["J4", "J7"], ["J2", "J6"], ["J1", "J8"], ["J8", "J6"]];
  for (const [a, b] of L) c.wind([J[a][0], J[a][1] + 1.2, J[a][2]], [J[b][0], J[b][1] + 1.2, J[b][2]], 1.6 + rnd() * 0.5, 3, 4);
  c.tube([[2, 8, 4], [2, 7, -2], [2, 6.5, -6]], 2.0);
  // Tyyli (21.11.): oma geologia (viileä, violetin harmaa) ja pehmeämpi kohina
  c.c.noise = { amp_big: 2.6, amp_small: 0.3, freq_big: 0.045, freq_small: 0.2 };
  c.c.look = { floor: [0.26, 0.24, 0.28], wall: [0.20, 0.19, 0.24], ceil: [0.11, 0.10, 0.15], accent: [0.62, 0.55, 0.72], pattern_scale: 0.10, contrast: 0.4, strata: 0.08, crack_amount: 0.5 };
  // Tilat (data/spaces.json r4): kuusi kammiota; kammiot J1, J2, J3, J5, J6 ja keskuskammio (c.c.halls: 0, 1, 2, 4, 5, 8)
  const SP4 = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r4;
  const hh = (i) => { const h = c.c.halls[i]; return [h.center[0], h.center[1], h.center[2], +h.radii[0].toFixed(2), +h.radii[2].toFixed(2), h.radius_low]; };
  // Expansion 26.11.: two more chambers (appended after the old halls so the old indices stay put)
  c.hall(40, 6.2, 8, 5, 3.2, 5, 2.4); c.hall(-42, 9.2, -8, 5, 3.2, 5, 2.4);
  const H4 = { A: hh(0), B: hh(1), C: hh(2), D: hh(4), E: hh(5), F: hh(8), G: hh(9), H: hh(10) };
  let sj4 = 4141; const j4 = (a) => { sj4 = (sj4 * 1103515245 + 12345) & 0x7fffffff; return (sj4 / 0x7fffffff - 0.5) * 2 * a; };   // oma satunnaisluku: muiden alueiden luvut eivät siirry
  c.wind([2, 7, 4], [-12, 8.2, 8], 1.7, 2, 3, 0, j4);       // keskuskammio -> J2
  c.wind([2, 7, 4], [26, 5.2, -8], 1.7, 2, 3, 0, j4);       // keskuskammio -> J5
  c.wind([16, 6.2, 8], [40, 6.2, 8], 1.8, 2, 3, 0, j4);      // J4 -> east chamber (G)
  c.wind([28, 5.2, -10], [40, 6.2, 8], 1.8, 2, 3, 0, j4);     // J5 -> east chamber (second route)
  c.wind([-30, 9.2, 0], [-42, 9.2, -8], 1.8, 2, 3, 0, j4);   // J1 -> west chamber (H)
  c.wind([-26, 8.2, -20], [-42, 9.2, -8], 1.8, 2, 3, 0, j4); // J8 -> west chamber (second route)
  extHalls(c, H4, SP4, 4444);
  const spaces4 = {}, glows4 = [];
  for (const k in SP4.spaces) {
    const sp = JSON.parse(JSON.stringify(SP4.spaces[k])), m = sp.main;
    const [x, cy, z, rx, rz, low] = H4[k], fl = cy - low;
    const from = H4[sp.entrance.from], dx = from[0] - x, dz = from[2] - z, L = Math.hypot(dx, dz) || 1, ux = dx / L, uz = dz / L;
    const front = (px, pz, r) => [px + ux * (r + 0.9), fl + 1.6, pz + uz * (r + 0.9)];   // piirteen eteen sisäänkäyntiä kohti
    let focus = [x, fl + 1.5, z];
    if (m.kind === "narrows") { const px = -uz, pz = ux; c.solid(x + px * 1.9, fl + 1.0, z + pz * 1.9, 0.9, 1.6, 0.9); c.solid(x - px * 1.9, fl + 1.0, z - pz * 1.9, 0.9, 1.6, 0.9); focus = [x, fl + 1.6, z]; }   // kapeikko: kaksi kalliota sisäänkäynnin suuntaa vastaan kohtisuorassa, aukko suunnassa
    else if (m.kind === "chimney") { c.tube([[x, cy, z], [x, cy + 6, z], [x, cy + 12, z]], [1.6, 1.3, 1.2]); focus = [x, cy + 1.0, z]; }
    else if (m.kind === "boulders") { const px = -uz, pz = ux; c.solid(x + px * 2.2, fl + 0.9, z + pz * 2.2, 1.3, 1.2, 1.3); c.solid(x - px * 2.2, fl + 0.8, z - pz * 2.2, 1.1, 1.0, 1.1); c.solid(x - ux * 2.8, fl + 0.8, z - uz * 2.8, 1.0, 1.0, 1.0); focus = [x, fl + 1.8, z]; }
    else if (m.kind === "gouges") { for (const dg of [-110, -80, -50]) { const a = dg * Math.PI / 180, mx = x + Math.cos(a) * rx * 0.9, mz = z + Math.sin(a) * rz * 0.9; c.tube([[mx, fl + 1.3, mz], [mx + Math.cos(a) * 2.2, fl + 1.3, mz + Math.sin(a) * 2.2], [mx + Math.cos(a) * 4.0, fl + 1.3, mz + Math.sin(a) * 4.0]], [1.1, 1.0, 1.0]); } focus = [x + Math.cos(-80 * Math.PI / 180) * rx * 0.62, fl + 1.5, z + Math.sin(-80 * Math.PI / 180) * rz * 0.62]; }
    else if (m.kind === "sill") { c.solid(x, fl + 0.3, z, rx * 0.8, 0.3, 1.5); focus = front(x, z, 0.0); focus[1] = fl + 1.3; }
    else if (m.kind === "spire") { c.solid(x, fl + 3.5, z, 1.3, 3.6, 1.3); focus = front(x, z, 1.3); }
    else { const ek = expKind(c, m, x, cy, z, rx, rz, low, ux, uz); if (ek) focus = ek; }
    if (m.shape) { const f0 = H4[sp.entrance.from], q = Math.hypot(f0[0] - x, f0[2] - z) || 1; focus = shapeFeature(c, m.shape, x, fl, cy, z, (f0[0] - x) / q, (f0[2] - z) / q) || focus; if (m.shape.lift) focus = [focus[0], focus[1] + m.shape.lift, focus[2]]; delete sp.ext; }
    m.focus = focus.map(v => +v.toFixed(2));
    const ddx0 = from[0] - x, ddz0 = from[2] - z, L0 = Math.hypot(ddx0, ddz0) || 1;
    const ex = x + ddx0 / L0 * rx * 0.75, ez = z + ddz0 / L0 * rz * 0.75, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
    sp.entrance.pos = [+ex.toFixed(2), +(cy - low * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];
    sp.hall = [x, cy, z, rx, rz];
    if (sp.glow) glows4.push({ space: k, pos: [m.focus[0], Math.max(m.focus[1], fl + 2.5), m.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
    spaces4[k] = sp;
  }
  R.r4.spaces = spaces4; R.r4.space_links = SP4.links; R.r4._lt = {}; R.r4.glows = glows4;
  // 5.12.2026: the hall of the stone kin behind the ruin gate (decisions.md): a tall chamber west of J1, reached by a wide passage; the gate
  // opens from its west wall. Appended after the spaces so the space indices stay put; no jitter (the other passages keep their shapes).
  c.hall(-47, 10.15, 6.5, 16, 6.0, 13, 1.2);   // 7.12.2026: widened from 21x19 m to a quarter-sized cavern: the ruined settlement (data/ruins.json) needs streets, houses and a temple
  c.wind([-32, 11.2, 1.5], [-38, 11.2, 3.0], 2.3, 0, 2, 0, () => 0);   // short connector at the settlement floor level (the old long tube trenched the floor)
  c.c.calm = c.c.calm || [];
  c.c.calm.push({ center: [-47, 9.0, 6.5], radius: 18, min: 0.03 });   // a level built floor: the noise would heave the cobbles and pillars
  const sA = stub(c, [-59.5, 10], 10.2, [-1, 0], 4, "ruin", -1);   // the ruined halls' own side: the gate in the west wall of the hall
  R.r4.cave = c.bounds({ ymax: 26 });
  setTransition("r4", "from_r2", sA); R.r4.transitions.find(x => x.id === "from_r2").blend = 30; R.r2.transitions.find(x => x.id === "to_r4").blend = 30;
  R.r4.spawn = [-28, 1];
  R.r4.lights = [{ pos: [2, 6, 4], color: [0.6, 0.7, 1.0], energy: 10, range: 34 }, { pos: [-14, 6, 10], color: [0.8, 0.6, 1.0], energy: 7, range: 26 }, { pos: [16, 5, 8], color: [0.5, 0.9, 1.0], energy: 7, range: 26 }];
  R.r4.landmarks = [{ kind: "markers", pos: [6, 7] }, { kind: "dwarf_hall", pos: [-50, 10], y: 7.8 }];
}

// ---------- r5: hullujen goblinien torni, versio 2 (6.12.2026, docs/plans/world/suunnitelma_torni.md): luonnon kalliotorni korkeassa ontelossa ----------
// Ontelo (sali 0) korvaa version 1 kehät, spiraalit, keskikuilun ja yläsalin; vanhat alatason kammiot (B, C, D) jäävät ontelon pohjan laidoille.
// Torni on kalliopilari (pystykapseli: sisus on kohinaltaan tyyni, joten kaiverrukset pysyvät muodossaan) ja sen kyljessä kohinallisia
// kallioulokkeita (juuren levennys, kylkikielekkeet). Nousu on pilarin kylkeen kaiverrettu hyllypolku (myöhäinen kaiverrus, bores), joka kiertää
// kaksi kierrosta ontelon pohjalta laelle; jokaisen puolikierroksen kohdalla pilarin sisään on kaiverrettu kerroksen kammio ja siitä ikkuna-aukko.
const TOWER5 = { r: 7.2, base: 7.6, pitch: 16, gr: 6.3, tr: 1.9, a0: -Math.PI / 2, turns: 2 };   // a0: polku alkaa etelästä (sisääntulon puolelta näkyy nousun alku)
{
  const c = new Cave(6612);
  const T = TOWER5;
  c.hall(0, 10.5, 0, 22, 41, 22, 3, false);   // ontelo: matala, lähes tasainen pohja (y noin 7,5), korkea kupoli (laki noin 51)
  c.area(0, 9, 0, 20, 20);
  // kammiot ontelon pohjan laidoilla (version 1:n alatason kammiot; salien järjestys säilyy: 1 C, 2 D, 3 B)
  c.hall(17, 10.5, 0, 5, 3.5, 5, 2.5); c.hall(-17, 10.5, 0, 5, 3.5, 5, 2.5); c.hall(0, 10.5, -17, 5, 3.5, 5, 2.5);
  // kalliopilari: ydin pystykapselina (säde T.r), laki noin y 43 (lattea huippu kaiverretaan, ks. alla)
  c.solid(0, 23, 0, T.r / 0.85, 20, T.r / 0.85);
  // juuren levennys: kohinalliset kalliot pilarin tyvellä (torni kasvaa kalliosta, ei seiso lattialla)
  for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2 + 0.4; c.solid(Math.cos(a) * 7.6, 9.0, Math.sin(a) * 7.6, 3.4, 3.0 + (i % 3) * 0.6, 3.4); }
  // kylkikielekkeet: ulokkeet hyllypolun kierrosten välissä (polku on 16 m välein; kieleke puolivälissä ei osu siihen)
  const galY = (th) => T.base + th / (Math.PI * 2) * T.pitch;   // hyllypolun lattia kulmassa th (alusta mitattuna)
  for (let i = 0; i < 9; i++) { const th = 0.9 + i * 1.35, a = T.a0 + th; const y = galY(th) + 8.6; if (y > 38) continue; c.solid(Math.cos(a) * 8.0, y, Math.sin(a) * 8.0, 2.6, 2.0 + (i % 2) * 0.6, 2.6); }
  // hyllypolku: kaiverrettu kylkeen (keskiviiva pilarin pinnan sisäpuolella, joten lattia on kalliota ja ulkoreuna aukeaa onteloon)
  // alku: polku nousee ontelon pohjalta juuren kallioiden ohi (ilman tätä polku alkoi juuren kallion sisältä eikä yhtynyt lattiaan)
  const gal = [[+(Math.cos(T.a0 - 0.75) * 12.5).toFixed(2), T.base + T.tr - 0.2, +(Math.sin(T.a0 - 0.75) * 12.5).toFixed(2)], [+(Math.cos(T.a0 - 0.4) * 9.2).toFixed(2), T.base + T.tr - 0.1, +(Math.sin(T.a0 - 0.4) * 9.2).toFixed(2)]];
  for (let th = 0; th <= T.turns * Math.PI * 2 + 0.001; th += Math.PI / 9) { const a = T.a0 + th; gal.push([+(Math.cos(a) * T.gr).toFixed(2), +(galY(th) + T.tr).toFixed(2), +(Math.sin(a) * T.gr).toFixed(2)]); }
  c.boreTube(gal, T.tr);
  // kerrosten kammiot: polun puolikierroksen kohdalla (kulma th), oviaukko polulta ja ikkuna-aukko vastakkaiseen suuntaan
  T.floors = {};
  for (const [k, th] of [["N", Math.PI], ["O", Math.PI * 2], ["Q", Math.PI * 3]]) {
    const a = T.a0 + th, y = galY(th);
    c.boreBox(0, y + 1.6, 0, 2.3, 1.6, 2.3);
    c.boreTube([[Math.cos(a) * 1.5, y + 1.4, Math.sin(a) * 1.5], [Math.cos(a) * 5.6, y + 1.4, Math.sin(a) * 5.6]], 1.4);
    c.boreTube([[-Math.cos(a) * 1.5, y + 1.5, -Math.sin(a) * 1.5], [-Math.cos(a) * 9.5, y + 1.5, -Math.sin(a) * 9.5]], 0.85);
    T.floors[k] = [0, +(y + 3.2).toFixed(2), 0, 2.3, 2.3, 3.2];
  }
  // kerroksen 2 piilokätkö (T4, 6.12.): ahdas ryömintärako kammion länsiseinästä pieneen luonnon onkaloon (yllä polun seuraava kierros 2 m kiven takana)
  { const y = galY(Math.PI);
    c.boreTube([[-1.9, y + 0.75, 0.3], [-3.2, y + 0.75, 0.3]], 0.9);
    c.boreHall(-4.2, y + 0.5, 0.3, 1.3, 1.15, 1.3, 0.5);
    T.cache = [-4.2, 0.3, +y.toFixed(2)]; }
  // juuren onkalo: matala sisäänkäynti pohjoisesta ontelon pohjalta (polku kulkee pohjoisen kohdalla jo 8 m korkeammalla)
  c.boreBox(0, T.base + 1.5, 0.5, 2.4, 1.5, 2.6);
  c.boreTube([[0, T.base + 1.6, 2.0], [0, T.base + 1.6, 9.0], [0, T.base + 1.7, 13.0]], 1.75);
  c.c.calm = (c.c.calm || []).concat([{ center: [0, T.base + 1.5, 11.5], radius: 4.5, min: 0.15 }, { center: [+(Math.cos(T.a0 - 0.6) * 11).toFixed(2), T.base + 1.5, +(Math.sin(T.a0 - 0.6) * 11).toFixed(2)], radius: 4.5, min: 0.2 }]);   // suuaukot ontelon pohjaan: kohina ei saa nostaa kynnystä (juuren onkalon suulla 3 m kumpu)
  // takaryömintä (T3 6.12.): ahdas rako juuren onkalosta länteen ontelon pohjalle (toinen reitti: riivatut pakenevat tätä kautta, pelaaja voi hiipiä sisään)
  c.boreTube([[-1.6, T.base + 1.0, 0.2], [-6.0, T.base + 0.95, -0.3], [-10.2, T.base + 1.05, -0.8]], 1.05);
  c.c.calm.push({ center: [-9.8, T.base + 1.0, -0.8], radius: 3.5, min: 0.15 });
  T.floors.R = [0, +(T.base + 3.2).toFixed(2), 0.5, 2.4, 2.6, 3.2];
  // laki: lattea kallio (kaiverrus leikkaa pyöreän laen tasaiseksi), polku päättyy sen reunalle
  const topY = galY(T.turns * Math.PI * 2);
  c.boreBox(0, topY + 3.0, 0, 9.5, 3.0, 9.5);
  T.floors.P = [0, +(topY + 3.2).toFixed(2), 0, 5, 5, 3.2];
  // sisääntulokammio etelässä
  c.hall(0, 10, -36, 7, 4, 7, 3);
  c.tube([[0, 9, -14], [0, 9, -26], [0, 9.5, -34]], 3.4);
  // Tyyli (21.11.): oma geologia (violetti kristallikallio) ja pehmeämpi kohina
  c.c.noise = { amp_big: 2.6, amp_small: 0.3, freq_big: 0.045, freq_small: 0.2 };
  c.c.look = { floor: [0.30, 0.26, 0.38], wall: [0.24, 0.20, 0.34], ceil: [0.13, 0.11, 0.22], accent: [0.70, 0.55, 0.95], pattern_scale: 0.09, contrast: 0.45, strata: 0.12, crack_amount: 0.3 };
  // Tilat (data/spaces.json r5): ontelon laidan kammiot (c.c.halls: A 4, B 3, C 1, D 2, E 5, F 6) ja tornin kerrokset (TOWER5.floors: R juuri, N, O, Q, P laki)
  const SP5 = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r5;
  const hh5 = (i) => { const h = c.c.halls[i]; return [h.center[0], h.center[1], h.center[2], +h.radii[0].toFixed(2), +h.radii[2].toFixed(2), h.radius_low]; };
  // Expansion 26.11.: two more chambers outside the lower ring (appended after the old halls so old indices stay)
  c.hall(31, 10.5, 6, 6, 3.2, 6, 2.5); c.hall(-31, 10.5, -6, 6, 3.2, 6, 2.5);
  const H5 = { A: hh5(4), B: hh5(3), C: hh5(1), D: hh5(2), E: hh5(5), F: hh5(6), R: T.floors.R, N: T.floors.N, O: T.floors.O, Q: T.floors.Q, P: T.floors.P };   // tornin kerrokset: [x, lattia + 3,2, z, rx, rz, 3,2] (kulkijan lattiahaku käyttää tätä korkeutta)
  let sj5 = 5151; const j5 = (a) => { sj5 = (sj5 * 1103515245 + 12345) & 0x7fffffff; return (sj5 / 0x7fffffff - 0.5) * 2 * a; };
  c.wind([5, 10, -34], [14, 10.5, -3], 2.4, 2, 3, 0, j5);     // sisääntulokammio -> itäkammio
  c.wind([-5, 10, -34], [-14, 10.5, -3], 2.4, 2, 3, 0, j5);   // sisääntulokammio -> länsikammio
  c.wind([17, 10.5, 0], [31, 10.5, 6], 2.4, 2, 3, 0, j5);     // C -> outer east chamber (E)
  c.wind([0, 10, -17], [31, 10.5, 6], 2.4, 2, 3, 0, j5);      // B -> E (second route)
  c.wind([-17, 10.5, 0], [-31, 10.5, -6], 2.4, 2, 3, 0, j5);  // D -> outer west chamber (F)
  c.wind([0, 10, -36], [-31, 10.5, -6], 2.4, 2, 3, 0, j5);    // entrance chamber -> F (second route)
  extHalls(c, H5, SP5, 5555);
  const spaces5 = {}, glows5 = [];
  for (const k in SP5.spaces) {
    const sp = JSON.parse(JSON.stringify(SP5.spaces[k])), m = sp.main;
    const [x, cy, z, rx, rz, low] = H5[k], fl = cy - low;
    const from = H5[sp.entrance.from], dx = from[0] - x, dz = from[2] - z, L = Math.hypot(dx, dz) || 1, ux = dx / L, uz = dz / L, px = -uz, pz = ux;
    let focus = [x, fl + 1.5, z];
    if (m.kind === "cairn") { const cxp = x + px * 2.8, czp = z + pz * 2.8; c.solid(cxp, fl + 0.5, czp, 1.3, 0.7, 1.3); c.solid(cxp, fl + 1.2, czp, 0.9, 0.6, 0.9); c.solid(cxp, fl + 1.8, czp, 0.55, 0.5, 0.55); focus = [cxp + ux * 0.0, fl + 2.6, czp]; }   // kasa sivussa (ei sisäänkäynnin ja siirtymän päälle)
    else if (m.kind === "portal") { c.solid(x + px * 2.4, fl + 2.0, z + pz * 2.4, 0.7, 2.4, 0.7); c.solid(x - px * 2.4, fl + 2.0, z - pz * 2.4, 0.7, 2.4, 0.7); c.solid(x, fl + 4.0, z, 3.4, 0.5, 1.0); focus = [x, fl + 1.8, z]; }
    else if (m.kind === "spikes") { for (let i = 0; i < 9; i++) { const side = i % 2 ? 1 : -1, lat = side * (1.7 + (i % 3) * 0.8), along = (i - 4) * 0.9; c.solid(x + px * lat + ux * along, fl + 1.2, z + pz * lat + uz * along, 0.35, 1.7 + 0.2 * (i % 3), 0.35); } focus = [x, fl + 2.0, z]; }   // piikit polun kummallakin puolella, kaita polku suunnassa
    else if (m.kind === "buttresses") { c.solid(x + px * 3.2 - ux * 2.5, fl + 2.0, z + pz * 3.2 - uz * 2.5, 1.0, 2.4, 1.0); c.solid(x - px * 3.2 - ux * 2.5, fl + 2.0, z - pz * 3.2 - uz * 2.5, 1.0, 2.4, 1.0); focus = [x - ux * 1.0, fl + 1.8, z - uz * 1.0]; }
    else { const ek = expKind(c, m, x, cy, z, rx, rz, low, ux, uz); if (ek) focus = ek; }
    if (m.shape) { const f0 = H5[sp.entrance.from], q = Math.hypot(f0[0] - x, f0[2] - z) || 1; focus = shapeFeature(c, m.shape, x, fl, cy, z, (f0[0] - x) / q, (f0[2] - z) / q) || focus; if (m.shape.lift) focus = [focus[0], focus[1] + m.shape.lift, focus[2]]; delete sp.ext; }
    m.focus = focus.map(v => +v.toFixed(2));
    const ex = x + dx / L * rx * 0.75, ez = z + dz / L * rz * 0.75, ddx = (ex - x) / rx, ddz = (ez - z) / rz;
    sp.entrance.pos = [+ex.toFixed(2), +(cy - low * Math.sqrt(Math.max(1 - ddx * ddx - ddz * ddz, 0))).toFixed(2), +ez.toFixed(2)];
    sp.hall = [x, cy, z, rx, rz];
    if (sp.glow) glows5.push({ space: k, pos: [m.focus[0], Math.max(m.focus[1], fl + 2.5), m.focus[2]], color: sp.glow.color, energy: sp.glow.energy, range: sp.glow.range });
    spaces5[k] = sp;
  }
  R.r5.giants = [];   // 3.12.2026: Elder Spider siirretty r2:lle (docs/plans/ecology/suunnitelma_heimot.md); r5 suunnitellaan kirottujen torniksi
  R.r5.spaces = spaces5; R.r5.space_links = SP5.links; R.r5._lt = {}; R.r5.glows = glows5;
  const sA = stub(c, [0, -40], 11.5, [0, -1], 10, "overhang", -1);
  // yksisuuntainen paluu huipulta (T4, 6.12.): syvä allas ontelon pohjalla laen itäreunan alla; pudotus veteen, uiden rantaan (pudotusvahinkoa ei ole)
  const POOL5 = { c: [10.3, 10.3], y: 9.0, r: 5.6 };
  c.c.basins = [{ center: POOL5.c, y: POOL5.y, radius: POOL5.r, depth: 3.2, bucket: 0.6, swim: true }];
  R.r5.cave = c.bounds({ ymax: 54 });
  R.r5.cave.water = [{ center: POOL5.c, radius: 3.4, y: +(POOL5.y - 0.35).toFixed(2), basin: 0 }];
  R.r5.caches = [{ pos: [T.cache[0], T.cache[1]], y: T.cache[2], hoard: { equipment: 1 }, items: { mineral: 2 }, style: "remains" }];
  setTransition("r5", "from_r3", sA); R.r5.transitions.find(x => x.id === "from_r3").blend = 30; R.r3.transitions.find(x => x.id === "to_r5").blend = 30;
  R.r5.spawn = [0, -34];
  const tf = T.floors;
  // valo (T5 tarkentaa): kylmä kajo ontelon katon raosta tornin laen yllä (vihje "ylös ja ulos"); kristallit vain ontelon seinissä
  R.r5.lights = [{ pos: [3, 48, -2], color: [0.55, 0.7, 1.0], energy: 6, range: 30 }, { pos: [-19, 13, 9], color: [0.7, 0.5, 1.0], energy: 7, range: 24 }];   // T5: kristallivaloista vain yksi (suunnitelma: juuri pimeä, valo selväjärkisten tulista ja laen raosta)
  R.r5.landmarks = [{ kind: "camp", pos: [-17, 0] },
    // toisen legendan merkit (docs/plans/world/suunnitelma_r5.md): juuri, kerros 3 (laskijan seinä), laki ja tyhjä makuusija; y = kerroksen lattia (tornin kerrokset ovat päällekkäin)
    { kind: "mark_root", pos: [2, -33], y: 5.7 }, { kind: "mark_mid", pos: [-1.4, 1.4], y: +(tf.O[1] - 3.2).toFixed(2) }, { kind: "mark_top", pos: [2.6, -2.2], y: +(tf.P[1] - 3.2).toFixed(2) }, { kind: "stone_bed", pos: [-2.4, 2.0], y: +(tf.P[1] - 3.2).toFixed(2) },
    // kerroksen 3 hiillos (T2): selväjärkisten tuli ikkunan puolella, tornin ensimmäinen turvallinen lepopaikka
    { kind: "hearth", pos: [1.0, 1.1], y: +(tf.O[1] - 3.2).toFixed(2) },
    { kind: "hearth", pos: [-1.0, -1.1], y: +(tf.Q[1] - 3.2).toFixed(2) }];   // T5: portaiden vartijan tuli ikkunan puolella
}

// ---------- r6: ulkoalue (kumpuileva maasto, kumpareet ja kallioharjanteet, luolansuu) ----------
{
  const c = new Cave(7733);
  // 4.12.2026 (user): the cave mouth is no longer a hollow below the valley: the entrance hall opens at ground level (floor 14) into the rock
  // shoulder above it, and that rock continues west into a mountain (MOUNTAIN below) with a summit crater (the dragon's place).
  c.hall(-2, 17.5, 0, 9, 5.5, 7, 3.5);
  c.c.ground_y = 14; c.c.ground_amp = 3.2;
  c.c.noise = { amp_big: 0.9, amp_small: 0.25, freq_big: 0.03, freq_small: 0.12 };   // pehmeä, kumpuileva maasto
  // (4.12.2026: the shallow dip at (-30, 22) was removed: it now lies under the mountain and opened a void below the passage)
  // 3.12.2026 (user: the free-standing rock towers and edge columns looked artificial, "like platforming geometry"): natural landforms instead.
  // Hills raise the ground itself (core/cave_sdf.gd hill_height: smooth rises without overhangs; steep slopes take the rock colour in the shader),
  // and rocky outcrops are rock models placed by world/outdoor.gd (`outcrops`). The old towers consumed 12 random numbers; keep consuming them so later regions do not shift.
  for (let i = 0; i < 12; i++) rnd();
  const hills6 = [];
  const hill = (x, z, h, rx, rz, angle = 0) => hills6.push({ center: [x, z], height: h, radii: [rx, rz], angle });
  // edge rim: a ring of high, overlapping hillsides so the valley closes naturally (was: ten tall columns)
  let hs = 9;
  const hj = () => { hs = (hs * 1103515245 + 12345) & 0x7fffffff; return hs / 0x7fffffff; };
  for (let t = -66; t <= 66; t += 17) {
    hill(t + (hj() - 0.5) * 6, -68 + hj() * 4, 11 + hj() * 7, 15 + hj() * 5, 9 + hj() * 3, 0);
    hill(t + (hj() - 0.5) * 6, 68 - hj() * 4, 11 + hj() * 7, 15 + hj() * 5, 9 + hj() * 3, 0);
    hill(-68 + hj() * 4, t + (hj() - 0.5) * 6, 11 + hj() * 7, 9 + hj() * 3, 15 + hj() * 5, 0);
    hill(68 - hj() * 4, t + (hj() - 0.5) * 6, 11 + hj() * 7, 9 + hj() * 3, 15 + hj() * 5, 0);
  }
  // the village (44, 44) sits near the north-east corner: rim hills close to it move 7 m outward, so their slopes do not reach the village fence (props there floated, prop audit)
  for (const h of hills6) {
    const [hx, hz] = h.center;
    if (Math.hypot(hx - 44, hz - 44) < 34) { if (Math.abs(hx) > Math.abs(hz)) h.center[0] = hx + Math.sign(hx) * 7; else h.center[1] = hz + Math.sign(hz) * 7; }
  }
  // 4.12.2026: the forest road (data/outdoor_life.json patch.r6.strip) leaves the valley through a pass in the east rim at z = 14: the rim hills there are left out
  for (let i = hills6.length - 1; i >= 0; i--) { const [hx, hz] = hills6[i].center; if (hx > 55 && Math.abs(hz - 14) < 20) hills6.splice(i, 1); }
  // valley hills (height / radius at most about 0.6, so they read as rises and not as domes): a broad rocky hill in the west, rolling rises in the south and north-west, a long low ridge in the east,
  // and two rocky shoulders on either side of the route halfway to the village (the "gate" of the earlier plan, now as landform)
  // the mountain (4.12.2026): a massif west of the cave mouth and a rock shoulder over the entrance hall; the summit is reached only through
  // a winding passage inside the mountain (entrance on its north-east foot) that ends in an open crater at the top
  const MOUNTAIN = { c: [-40, 10], h: 48, rx: 24, rz: 22 };
  hill(MOUNTAIN.c[0], MOUNTAIN.c[1], MOUNTAIN.h, MOUNTAIN.rx, MOUNTAIN.rz, 0); hill(-9, 0, 18, 10, 10, 0);   // shoulder: narrow north-south so the mine yard (-11, -14) south of it does not sink into a bowl
  hill(-42, -8, 8, 16, 12, 20); hill(-23, -37, 18, 15, 13, 64);   // the second: the mountain behind the old mine mouth (-11, -14), the mine sits at its foot (was a heap of scaled rock props); far enough back that its slope does not reach the flat yard in front of the mine (a wider base sank the yard into a closed bowl)
  hill(-36, -26, 7, 12, 10, 20); hill(-6, -44, 7, 13, 10, 0); hill(8, -40, 6, 14, 10, 10); hill(40, -14, 5, 14, 8, 70);
  hill(41, 24, 5, 10, 7, 30); hill(-1, 31, 4.5, 11, 8, -20);   // (41, 24): kept clear of the ramp out of the cave-mouth hollow (tube end (30, 19); a hill on it buried the exit)
  hill(-34, 32, 6, 13, 10, 15); hill(-46, 48, 8, 15, 12, 0); hill(-14, 54, 6, 13, 10, 40);
  c.c.hills = hills6;
  // 7.12.2026 (user): the rock-pile model is gone from the outdoor area entirely (mine arch, mountain rows, hill outcrops); the hills are bare terrain

  c.area(6, 14, 18, 12, 10); c.area(-8, 14, -14, 10, 8); c.area(44, 14, 44, 10, 10);
  c.c.look = { floor: [0.30, 0.40, 0.19], wall: [0.46, 0.40, 0.34], ceil: [0.26, 0.23, 0.22], accent: [0.64, 0.66, 0.30], sand: [0.70, 0.62, 0.42], pattern_scale: 0.17, contrast: 1.0, strata: 0.25, crack_amount: 0.12 };   // ulkoalueen geologia: ruohoinen maa, lämmin kallio, hiekka (tyylitelty, ei valokuvia)
  c.c.outdoor = { sand_y: 11.5, rock_y: 27, route: { points: [[-4, 0], [12, 8], [22, 14], [30, 19], [44, 15], [58, 14], [70, 14]], width: 1.6 } };   // 4.12.2026: from the cave mouth to the east pass, where the forest road begins   // route: reitin sävy shaderissa (O3)                       // ulkoalueen maasto: ruoho, alavilla mailla hiekka
  c.c.ground_flat = [{ center: [44, 44], radius: 22 }, { center: [-11, -14], radius: 9 }, { center: [14, -14], radius: 17 }, { center: [36, 8], radius: 6 },
    { center: [47, 3], radius: 8 }, { center: [13, 0], radius: 6 }];   // (13, 0): level yard in front of the cave mouth (the hall floor meets it at y 14)  // 4.12.2026: oman leirin ehdokaspaikat (data/community.json sites)
  //  // tasainen maa kylälle ja kohteille (laudoitettu aukko, leiri, näköalapaikka; suunnitelma O5-O6)
  // passage up the mountain: from the north-east foot inward, then a spiral around the core rising to the crater floor (grade about 1:4)
  {
    const [mx, mz] = MOUNTAIN.c, pts = [];
    const a0 = Math.atan2(26 - mz, -14 - mx), turns = 2.1, crater_floor = 53;
    for (let i = 0; i <= 8; i++) { const t = i / 8; const r = 31 - 19 * t; pts.push([mx + Math.cos(a0 + t * 0.6) * r, 17.4 + 2.2 * t, mz + Math.sin(a0 + t * 0.6) * r]); }   // the tube floor sits about 2 m under its centre line (cave noise): the mouth starts at ground level
    const n = 40;
    for (let i = 1; i <= n; i++) { const t = i / n; const a = a0 + 0.6 + t * turns * Math.PI * 2; const r = 12 - 3 * t; pts.push([mx + Math.cos(a) * r, 19.6 + (crater_floor + 4.0 - 19.6) * t, mz + Math.sin(a) * r]); }
    c.tube(pts.map(q => q.map(v => +v.toFixed(2))), 2.4);
    c.hall(mx, crater_floor + 5, mz, 13, 14, 13, 5, false);   // the summit crater, open to the sky
    R.r6.summit = { pos: [mx, mz], floor: crater_floor, entrance: pts[0] };
  }
  const sA = stub(c, [-9, 0], 16.5, [-1, 0], 11, "split", 1);   // 5.12.2026: the way into the cave is a crack in the rock running into the dark (was a black patch on a closed wall)
  // 7.12.2026: the old mine mouth is a crack cut into the mountain's foot (was a rock-pile model in front of a smooth slope). The transition itself
  // is the `shafts` row in data/outdoor_life.json (one-way, locked); copy pos/inward/arrive/scene/corner/deep from the line printed here.
  c.solid(-12.6, 15.5, -21.6, 9.5, 8.0, 5.5);   // the rock face at the mountain's foot: the yard ends against it, the crack is cut into it
  const sM = stub(c, [-10.7, -12.5], 16.4, [-0.2, -0.98], 4.0, "split", -1, true); console.log("r6 mine_shaft", JSON.stringify(sM));
  R.r6.cave = c.bounds({ ymin: -4, ymax: 80 });
  c.c.bounds.min = [-70, -4, -70]; c.c.bounds.max = [70, 80, 70];
  setTransition("r6", "from_r3", sA);
  R.r6.spawn = [-4, 0, 21];   // third value: floor search starts under the rock over the cave mouth
  R.r6.moon = false;
  R.r6.outdoor = { village: { center: [44, 44], radius: 18, houses: 5 }, trees: 150, tree_spacing: 8, grass: 1800, sand_y: 11.5, sun_energy: 1.5,
    // reitti luolansuulta kylän portille (ulkoalueen suunnitelma O1): keskilinja, leveys (m); metsä tiheä reitin reunoilla, reitti puuton
    route: { points: [[-4, 0], [12, 8], [22, 14], [30, 19], [44, 15], [58, 14], [70, 14]], width: 9 },   // 4.12.2026: to the east pass (forest road; the village is at the road's end)
    // kohteet (O5 luolansuun kerronta, O6 sivupoukamat): kind, pos [x, z], tyhjä aukio (säde) metsälle
    bare: [[-40, 10, 30], [-10, 0, 13], [-24, 6, 14], [-12.5, -21, 10]],   // last: the rock face behind the old mine (7.12.2026)   // 4.12.2026: the mountain and the rock over the cave mouth stay bare (rock colour, no trees or grass)
    sites: [{ kind: "mine_mouth", pos: [-11, -14], clear: 8, mouth: sM.pos, inward: sM.inward }, { kind: "ember_camp", pos: [14, -14], clear: 12 }, { kind: "view", pos: [36, 8], clear: 7 },
      // 3.12.2026 (näytös II): päällikön lähtöjälki leiristä etelän solaan; palaneet askeleet maastossa (decal), kuolleet puut, palanut kivikko solassa (tehtävän paikka scorched_pass)
      { kind: "scorched_trail", pos: [23, -48], clear: 6, path: [[17, -23], [17, -30], [19, -38], [23, -48]] },
      { kind: "camp_site", id: "east_rise", pos: [47, 3], clear: 10 }] };
  R.r6.lights = [{ pos: [4, 8, 2], color: [1.0, 0.8, 0.5], energy: 8, range: 34 }];
  R.r6.landmarks = [{ kind: "markers", pos: [12, 4] }, { kind: "camp", pos: [-4, -12] }];
  // kätköt kumpareiden rinteillä tasaisimmissa kohdissa kalliopaljastumien lähellä (debug/slope_probe.gd) (3.12.: tutkimisen palkinto uudessa maastossa; yksi suuren pesän lähellä on riskin palkinto)
  R.r6.caches = [{ pos: [-20, -26], hoard: { equipment: 1 }, style: 'niche' }, { pos: [-24, 50], hoard: { equipment: 1 }, items: { glow_mushroom: 3 }, style: 'remains' },   // 4.12.: the first two moved off the new mountain
    { pos: [37.5, -14.5], hoard: { equipment: 2 }, style: 'remains' }, { pos: [13.5, -40.6], hoard: { equipment: 1 }, items: { mineral: 2 }, style: 'dig' }];
}

// ---------- Rakennetut kohteet: pesäalustat, reitit ja aarrehuoneet (17.11.) ----------
// Pesillä on kiinteä paikka (salin lattialla tai ulkoalueen tasaisella maalla) ja tasainen kaiverrettu alusta.
// Aarrehuoneet ovat rakennettuja huoneita (tasainen lattia, seinät, soihdut) käytävän päässä salista. Arkut sijoitetaan vain niihin.
const hallFloor = (h, x, z) => {
  const dx = (x - h.center[0]) / h.radii[0], dz = (z - h.center[2]) / h.radii[2];
  return h.center[1] - h.radius_low * Math.sqrt(Math.max(1 - dx * dx - dz * dz, 0));
};
for (const rid in R) delete R[rid].sites;
const NEST_PLAN = {
  // alue: nest-id -> [salin indeksi, dx, dz, reitin kohteena olevan salin indeksi]
};
// Lajikartoitus: kivisukuiset työläiset ja lämmön kansa eivät pidä pysyvää pesää (ei pesäpopulaatiota): ne kulkevat reittiä ja laiduntavat (kivi-ainesta palkintona).
R.r4.nests = R.r4.nests.filter(n => n.id !== "n1");
R.r5.nests = R.r5.nests.filter(n => n.id !== "n1");
const wander = (rid, id, species, ha, hb) => {
  const a = R[rid].cave.halls[ha], g = R[rid].cave.halls[hb];
  const fl = (h) => hallFloor(h, h.center[0], h.center[2]);
  R[rid].wanderers = R[rid].wanderers || [];
  R[rid].wanderers.push({ id, species, space: "h" + ha, pos: [a.center[0] + 2.0, a.center[2] + 1.5], route: [[g.center[0], g.center[2]]], reason: "feeding", route_to: "h" + hb,
    grazing: [[+(a.center[0] - a.radii[0] * 0.25).toFixed(2), +(a.center[2] + a.radii[2] * 0.1).toFixed(2)], [+(g.center[0] + g.radii[0] * 0.25).toFixed(2), +(g.center[2] - g.radii[2] * 0.1).toFixed(2)]] });
};
for (const rid in NEST_PLAN) {
  const cave = R[rid].cave; cave.platforms = cave.platforms || [];
  for (const n of R[rid].nests) {
    const plan = NEST_PLAN[rid][n.id]; if (!plan) continue;
    const explicit = Array.isArray(plan[0]);
    const h = explicit ? { center: [plan[0][0], 14, plan[0][1]], radii: [1, 1, 1], radius_low: 5.8 } : cave.halls[plan[0]];
    const x = h.center[0] + plan[1], z = h.center[2] + plan[2], y = explicit ? 8.2 : +hallFloor(h, x, z).toFixed(2);
    n.pos = [x, y, z];
    const t = cave.halls[plan[3]];
    n.route = [[t.center[0], t.center[2]]];
    cave.platforms.push({ center: [x, z], y, radius: 5.5, height: 4.5 });
    R[rid].sites = R[rid].sites || { nests: [], rooms: [] };
    R[rid].sites.nests.push({ id: n.id, platform: cave.platforms.length - 1 });
  }
}
// Pesämuodot: jokainen asettaa itse ankkurinsa, geometriansa ja vyöhykkeensä omalla säännöllään. Ei yhteistä sijoittelua.
const angdiff = (a, b) => { let x = Math.abs(a - b) % (2 * Math.PI); return x > Math.PI ? 2 * Math.PI - x : x; };
const DENS = {
  // laaja keskustaton asutus: vuodepaikkoja salin reunoilla eri puolilla, vartio sisäänkäyntien suilla (ei kaiverrettua tilaa)
  sprawl({ np, n, sp, links }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - 3.2;
    const la = links.filter(l => (l[0] === np.space || l[1] === np.space) && !(np.ignore_nbrs || []).includes(l[0] === np.space ? l[1] : l[0])).map(l => { const o = sp[l[0] === np.space ? l[1] : l[0]].hall; return Math.atan2(o[2] - hz, o[0] - hx); });   // ignore_nbrs: laajennuksen uudet naapurit eivät siirrä vanhoja petipaikkoja
    const spots = [];
    for (let k = 0; k < 14 && spots.length < 6; k++) { const a = k * 2 * Math.PI / 14 + 0.25; if (!la.every(q => angdiff(a, q) > 0.55)) continue; spots.push([+(hx + Math.cos(a) * rx * (np.spot_r || 0.66)).toFixed(2), +(hz + Math.sin(a) * rz * (np.spot_r || 0.66)).toFixed(2)]); }
    const posts = la.slice(0, 2).map(a => [+(hx + Math.cos(a) * rx * 0.55).toFixed(2), +(hz + Math.sin(a) * rz * 0.55).toFixed(2)]);
    n.pos = [hx, +fl.toFixed(2), hz];
    n.den = { spots, posts };
    n.zones = spots.map(s => ({ kind: "lying", off: [+(s[0] - hx).toFixed(2), +(s[1] - hz).toFixed(2)] })).concat(posts.map(s => ({ kind: "guard", off: [+(s[0] - hx).toFixed(2), +(s[1] - hz).toFixed(2)] })));
  },
  // hautakumpu: kuolleet nousevat haudoistaan. Hautarivit salin reunoilla kivikehän ja seinän välissä (ei käytävien suilla), kivikehän keskellä alttarikivi,
  // ja salin laidalta laskeutuu ramppi kallion alle hautakammioon, jossa johtaja lepää (np.crypt: putken pisteet [x, dy, z] lattiasta, kammio [x, z, rx, ry, rz]).
  barrow({ np, n, sp, cave, links }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - 3.2, cr = np.crypt;
    const la = links.filter(l => (l[0] === np.space || l[1] === np.space) && !(np.ignore_nbrs || []).includes(l[0] === np.space ? l[1] : l[0])).map(l => { const o = sp[l[0] === np.space ? l[1] : l[0]].hall; return Math.atan2(o[2] - hz, o[0] - hx); });
    const tp = cr.tube.map(q => [q[0], fl + q[1], q[2]]);
    cave.tubes.push({ points: tp, radius: tp.map(() => cr.tube_r) });
    const cy = fl + cr.floor_dy + cr.radius_low, cfl = +(fl + cr.floor_dy).toFixed(2);
    cave.halls.push({ center: [cr.hall[0], cy, cr.hall[1]], radii: [cr.hall[2], cr.hall[3], cr.hall[4]], radius_low: cr.radius_low });
    const cfl2 = +(cfl + 0.4).toFixed(2);   // kammion pohjalle tasainen kivilaatta: kupin pohja täyttyy, lattia on tasainen (sarkofagi ja patsaat eivät leiju)
    cave.slabs = cave.slabs || []; cave.slabs.push({ center: [cr.hall[0], +(cfl2 - 0.8).toFixed(2), cr.hall[1]], half: [+(cr.hall[2] * 0.62).toFixed(2), 0.8, +(cr.hall[4] * 0.62).toFixed(2)], rot: [0, 0, 0] });
    const ma = Math.atan2(tp[0][2] - hz, tp[0][0] - hx);   // rampin suun suunta salista
    const graves = [];
    for (let k = 0; k < 18 && graves.length < 10; k++) {
      const a = k * 2 * Math.PI / 18 + 0.1;
      if (!la.every(q => angdiff(a, q) > 0.5) || angdiff(a, ma) < 0.5) continue;
      graves.push([+(hx + Math.cos(a) * rx * 0.72).toFixed(2), +(hz + Math.sin(a) * rz * 0.72).toFixed(2), +a.toFixed(3)]);
    }
    for (let k = 0; k < 4; k++) {   // sisäkehä: neljä hautaa kivikehän sisällä alttarikiven ympärillä (kehän kivien väleihin osoittaen)
      const a = Math.PI / 8 + k * Math.PI / 2;
      graves.push([+(hx + Math.cos(a) * 3.3).toFixed(2), +(hz + Math.sin(a) * 3.3).toFixed(2), +a.toFixed(3)]);
    }
    const posts = [[+(hx + Math.cos(la[0]) * rx * 0.55).toFixed(2), +(hz + Math.sin(la[0]) * rz * 0.55).toFixed(2)],
      [+(tp[0][0] + (hx - tp[0][0]) * 0.25).toFixed(2), +(tp[0][2] + (hz - tp[0][2]) * 0.25).toFixed(2)]];   // pääsisäänkäynti ja rampin suu
    n.pos = [hx, +fl.toFixed(2), hz];
    n.cap = 7; n.start = 6; n.guards = 2; n.platform_r = 3.2;   // keskellä tasainen kehä (alttarikivi)   // laajennettu 5.12.: kaksi vartijaa, enemmän asukkaita
    n.den = { graves, posts, core_r: +(Math.max(rx, rz) + 1.5).toFixed(2), mouth: [+tp[0][0].toFixed(2), +tp[0][2].toFixed(2)],
      ramp: tp.map(q => [+q[0].toFixed(2), +(q[1] - cr.tube_r).toFixed(2), +q[2].toFixed(2)]), crypt: [cr.hall[0], cfl2, cr.hall[1]], crypt_r: Math.min(cr.hall[2], cr.hall[4]) };
    n.zones = graves.map(g => ({ kind: "lying", off: [+(g[0] - hx).toFixed(2), +(g[1] - hz).toFixed(2)] })).concat(posts.map(s => ({ kind: "guard", off: [+(s[0] - hx).toFixed(2), +(s[1] - hz).toFixed(2)] })));
  },
  // pystysuora kuilu salin reunasta ylös, pesä kuilun yläpäässä (ulottumattomissa); asukkaat väijyvät ylhäältä
  shaft({ np, n, sp, cave }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - 3.2, a = np.angle_deg * Math.PI / 180;
    const sx = +(hx + Math.cos(a) * rx * 0.45).toFixed(2), sz = +(hz + Math.sin(a) * rz * 0.45).toFixed(2);
    const lairY = hy + 19.5;
    cave.tubes.push({ points: [[sx, hy, sz], [sx, hy + 9, sz], [sx, hy + 17, sz]], radius: [2.4, 2.2, 2.2] });
    cave.halls.push({ center: [sx, lairY, sz], radii: [9.5, 2.6, 9.5], radius_low: 2.0 });
    const ly = +(lairY - 2.0).toFixed(2);
    // pesän lattia on kuilun aukon ympärillä oleva rengas (aukon kohdalla ei ole lattiaa): ankkuri ja vyöhykkeet renkaalla
    const ring = 5.6, ax = +(sx + ring).toFixed(2), az = sz;
    n.pos = [ax, ly, az];
    n.den = { base: [sx, sz], base_y: +fl.toFixed(2), lair_y: ly, ring };
    n.platform_r = 3.4;   // koti-ankkurin tasainen merkkilaatta renkaalla
    n.zones = [0, 1, 2].map(i => ({ kind: "lying", off: [+(sx + Math.cos(i * 2.1 + 0.5) * ring - ax).toFixed(2), +(sz + Math.sin(i * 2.1 + 0.5) * ring - az).toFixed(2)] }));
  },
  // halkeamaverkosto kallion sisällä: kapeita putkia salin seinästä taskuihin, joissa asukkaat lepäävät
  fissures({ np, n, sp, cave }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - (np.floor_low || 3.5);
    const base = np.angle_deg * Math.PI / 180, mouths = [], pockets = [];
    for (let i = 0; i < 3; i++) {
      const a = base + (i - 1) * 0.42, len = 7.5 + i * 1.6;
      const mx = hx + Math.cos(a) * rx * 0.9, mz = hz + Math.sin(a) * rz * 0.9;
      const px = hx + Math.cos(a + 0.12 * (i - 1)) * (rx * 0.9 + len), pz = hz + Math.sin(a + 0.12 * (i - 1)) * (rz * 0.9 + len);
      cave.tubes.push({ points: [[mx, fl + 1.1, mz], [(mx + px) / 2, fl + 1.0, (mz + pz) / 2], [px, fl + 1.2, pz]], radius: [1.15, 0.95, 1.2] });
      cave.halls.push({ center: [px, fl + 2.0, pz], radii: [3.7, 1.8, 3.7], radius_low: 1.2 });
      mouths.push([+mx.toFixed(2), +mz.toFixed(2)]);
      pockets.push([+px.toFixed(2), +pz.toFixed(2)]);
    }
    const ax = +(hx + (-6.5)).toFixed(2), az = +(hz + (3)).toFixed(2);   // koti-ankkuri salin tasaiselle kohdalle (ei käytävien päiden päälle)
    n.pos = [ax, +fl.toFixed(2), az];
    n.den = { mouths, pockets, floor_y: +fl.toFixed(2) };
    n.platform_r = 3.6;
    n.zones = pockets.map(p => ({ kind: "lying", off: [+(p[0] - ax).toFixed(2), +(p[1] - az).toFixed(2)] })).concat(mouths.map(m => ({ kind: "guard", off: [+(m[0] - ax).toFixed(2), +(m[1] - az).toFixed(2)] })));
  },
  // kaivoskäytävä: yksi suora pääkäytävä suoraan kallioon (seinästä), kaksi sivuhaaraa ja työpinnat (pienet kammiot) päissä
  adit({ np, n, sp, cave }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - (np.floor_low || 3.5);
    const a = np.angle_deg * Math.PI / 180, ca = Math.cos(a), sa = Math.sin(a);
    const mx = hx + ca * rx * 0.9, mz = hz + sa * rz * 0.9;
    const p = (t, off) => [mx + ca * t - sa * off, mz + sa * t + ca * off];
    const Lm = 12, faces = [];
    const m1 = p(Lm * 0.5, 0), m2 = p(Lm, 0);
    cave.tubes.push({ points: [[mx, fl + 1.4, mz], [m1[0], fl + 1.4, m1[1]], [m2[0], fl + 1.5, m2[1]]], radius: [1.8, 1.7, 1.8] });
    const f0 = p(Lm + 1.0, 0); cave.halls.push({ center: [f0[0], fl + 2.1, f0[1]], radii: [3.7, 1.9, 3.7], radius_low: 1.3 }); faces.push([+f0[0].toFixed(2), +f0[1].toFixed(2)]);
    for (const off of [-1, 1]) {
      const b0 = p(4.5, 0), b1 = p(6.5, off * 3.0), b2 = p(8.0, off * 5.5);
      cave.tubes.push({ points: [[b0[0], fl + 1.4, b0[1]], [b1[0], fl + 1.4, b1[1]], [b2[0], fl + 1.5, b2[1]]], radius: [1.3, 1.2, 1.3] });
      cave.halls.push({ center: [b2[0], fl + 2.0, b2[1]], radii: [3.6, 1.7, 3.6], radius_low: 1.1 }); faces.push([+b2[0].toFixed(2), +b2[1].toFixed(2)]);
    }
    const ax = +(hx - sa * 4.5).toFixed(2), az = +(hz + ca * 4.5).toFixed(2);   // koti-ankkuri käytävän suun vierellä salin tasaisella lattialla (ei keskellä)
    n.pos = [ax, +fl.toFixed(2), az];
    n.den = { mouth: [+mx.toFixed(2), +mz.toFixed(2)], faces, axis: [+ca.toFixed(3), +sa.toFixed(3)], floor_y: +fl.toFixed(2) };
    n.platform_r = 3.2;
    n.zones = faces.map(f => ({ kind: "lying", off: [+(f[0] - ax).toFixed(2), +(f[1] - az).toFixed(2)] })).concat([{ kind: "guard", off: [+(mx - ax).toFixed(2), +(mz - az).toFixed(2)] }]);
  },
  // kuonakummut: lämpöä rakastava laji kasaa lattialle kovettuneen kuonan kupuja, joiden alla se väijyy; ei kaiverrettua tilaa (rakenteen osat ovat pesäluokan omia)
  burrow({ np, n, sp }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - (np.floor_low || 2.4);
    const a0 = np.angle_deg * Math.PI / 180, r = 0.5 * Math.min(rx, rz), mounds = [];
    for (let k = 0; k < 3; k++) { const a = a0 + (k - 1) * 0.95; mounds.push([+(hx + Math.cos(a) * r).toFixed(2), +(hz + Math.sin(a) * r).toFixed(2)]); }
    const ax = +(hx + Math.cos(a0 + Math.PI) * 2.2).toFixed(2), az = +(hz + Math.sin(a0 + Math.PI) * 2.2).toFixed(2);
    n.pos = [ax, +fl.toFixed(2), az];
    n.den = { mounds, floor_y: +fl.toFixed(2), crust: 1.0 };
    n.platform_r = 2.6;
    n.zones = mounds.map(q => ({ kind: "lying", off: [+(q[0] - ax).toFixed(2), +(q[1] - az).toFixed(2)] }));
  },
  // luuluola: yksinäinen laji nukkuu kuopassa, jota ympäröi se itse kasaama luu- ja kivivalli; ei kaiverrettua tilaa (rakenne on pesäluokan oma)
  ossuary({ np, n, sp }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - (np.floor_low || 2.5);
    const a0 = np.angle_deg * Math.PI / 180, r = 0.5 * Math.min(rx, rz);
    const cx = +(hx + Math.cos(a0) * r).toFixed(2), cz = +(hz + Math.sin(a0) * r).toFixed(2), heaps = [];
    for (let k = 0; k < 7; k++) { const a = a0 + Math.PI * 0.35 + k * (Math.PI * 1.3) / 6; heaps.push([+(cx + Math.cos(a) * 3.3).toFixed(2), +(cz + Math.sin(a) * 3.3).toFixed(2)]); }   // valli, aukko sisäänkäynnin puolella
    n.cap = 1; n.start = 1; n.guards = 0;   // vahva yksinäinen laji: pesällä yksi asukas (data/CLAUDE.md Harvinaisuus)
    n.pos = [cx, +fl.toFixed(2), cz];
    n.den = { heaps, bed: [cx, cz], floor_y: +fl.toFixed(2), wall_r: 3.3 };
    n.platform_r = 3.0;
    n.zones = [{ kind: "lying", off: [0, 0] }, { kind: "lying", off: [1.3, 0.9] }, { kind: "lying", off: [-1.3, 0.9] }];
  },
  // seittiristikko: neljä kapeaa pilaria salissa, joiden väliin virittyy seittilankoja eri korkeuksille; asukkaat väijyvät lankojen päissä
  lattice({ np, n, sp, cave }) {
    const [hx, hy, hz, rx, rz] = sp[np.space].hall, fl = hy - (np.floor_low || 3.5);
    const a0 = np.angle_deg * Math.PI / 180, r = 0.5 * Math.min(rx, rz), anchors = [];
    for (let k = 0; k < 4; k++) { const a = a0 + k * Math.PI / 2 + 0.4, x = hx + Math.cos(a) * r, z = hz + Math.sin(a) * r; cave.solids.push({ center: [+x.toFixed(2), +(fl + 4.0).toFixed(2), +z.toFixed(2)], radii: [0.85, 5.2, 0.85] }); anchors.push([+x.toFixed(2), +z.toFixed(2)]); }
    const ax = +(hx + Math.cos(a0) * (r + 2.4)).toFixed(2), az = +(hz + Math.sin(a0) * (r + 2.4)).toFixed(2);
    n.pos = [ax, +fl.toFixed(2), az];
    n.den = { anchors, height: 4.2, floor_y: +fl.toFixed(2), web_levels: 3 };
    n.platform_r = 3.0;
    n.zones = anchors.map(q => { const dx = hx - q[0], dz = hz - q[1], L = Math.hypot(dx, dz) || 1; const lx = q[0] + dx / L * 1.9, lz = q[1] + dz / L * 1.9; return { kind: "lying", off: [+(lx - ax).toFixed(2), +(lz - az).toFixed(2)] }; });   // asukkaan paikka pilarin juurella salin puolella (ei kiven sisällä)
  },
};
for (const RID of ["r1", "r2", "r3", "r4", "r5"]) { // pesät: jokainen muoto omalla säännöllään (ei koskaan salin keskellä): sivukammio salin seinän vieressä, vyöhykkeet kammion muodon mukaan, jäljet reittiä pitkin
  const SPN = JSON.parse(fs.readFileSync("data/spaces.json", "utf8"))[RID].nests;
  const cave = R[RID].cave; cave.platforms = cave.platforms || [];
  const sp = R[RID].spaces, lt = R[RID]._lt; delete R[RID]._lt;
  R[RID].sites = R[RID].sites || { nests: [], rooms: [] };
  let s3 = 4321; const r3 = () => { s3 = (s3 * 1103515245 + 12345) & 0x7fffffff; return s3 / 0x7fffffff; };
  const links = R[RID].space_links;
  const nbrs = (k) => links.filter(l => l[0] === k || l[1] === k).map(l => (l[0] === k ? l[1] : l[0]));
  const bfs = (a, b) => { const prev = { [a]: null }; const q = [a]; while (q.length) { const k = q.shift(); if (k === b) break; for (const n2 of nbrs(k)) if (!(n2 in prev)) { prev[n2] = k; q.push(n2); } } const path = []; for (let k = b; k !== null; k = prev[k]) path.unshift(k); return path; };
  const tubePts = (a, b) => { const t = lt[a + b] ? lt[a + b].pts : (lt[b + a] ? lt[b + a].pts.slice().reverse() : null); return t || []; };
  R[RID].nests = R[RID].nests.filter(x => SPN[x.id]);
  for (const id in SPN) {
    const np = SPN[id]; let n = R[RID].nests.find(x => x.id === id);
    if (!n) { n = { id, species: np.species, cap: 6, start: 0, guards: 0 }; R[RID].nests.push(n); }
    if (!np.leader)   // general rule (26.11.): no separate leader; the guard is the leader (exceptions are set explicitly in spaces.json)
     { delete n.leader; delete n.leader_chance; }
    if (np.cast) n.cast = np.cast; if (np.leader) { n.leader = np.leader; n.leader_chance = np.leader_chance; }
    n.species = np.species; n.status = np.status; n.nest_type = np.type; n.space = np.space; n.territory = np.territory;
    if (np.status === "abandoned") { n.start = 0; n.cap = 1; n.guards = 0; delete n.leader; }
    const [hx, hy, hz, rx, rz] = sp[np.space].hall;
    // Jokainen pesämuoto on oma sijoittelusääntönsä ja oma rakenteensa (docs/core/decisions.md: pesä on elämäntavan jälki, ei huonetyyppi).
    // Yhteistä on vain koti-ankkuri `n.pos` (asukkaiden läsnäolon syy) ja sen pieni tasainen merkkilaatta (`platforms`, lattiakorkeuden leivonta).
    const ctx = { np, id, n, cave, sp, links, RID };
    if (!DENS[np.den]) throw new Error("tuntematon pesämuoto: " + np.den);
    DENS[np.den](ctx);
    n.den.kind = np.den;
    for (const k of ["cap", "start", "guards"]) if (np[k] !== undefined) n[k] = np[k];   // nest size set in spaces.json wins (docs/plans/ecology/suunnitelma_ekosysteemi.md V5: nest tiers)
    if (np.platform_r) n.platform_r = np.platform_r;   // pienen kammion pesä: leveämpi tasainen alusta (r5 n2, test_region_layout)
    if (np.style) n.style = np.style;
    cave.platforms.push({ center: [n.pos[0], n.pos[2]], y: n.pos[1], radius: n.platform_r || 1.6, height: 3.0 });
    R[RID].sites.nests.push({ id, platform: cave.platforms.length - 1 });
    const tgt = sp[np.route_to].hall; n.route = [[tgt[0], tgt[2]]];
    if (np.night_route_to) { const ntg = sp[np.night_route_to].hall; n.night_route = [[ntg[0], ntg[2]]]; }   // yöreitti: toinen ruokapaikka, jota aktiivinen asukas käyttää yöllä
    n.traces = [];   // jäljet ovat pesäkohtaisia (pesäluokka), ei yhteistä askelkuviota
  }
  // paikallaan seisovat suuret (vartijat): seisoo kapean sivukäytävän suulla salin seinässä, käytävän päässä on kammio, jossa on kätkö (syy palata); ohi pääsee muuta reittiä
  R[RID].sentinels = (JSON.parse(fs.readFileSync("data/spaces.json", "utf8"))[RID].sentinels || []).map(sn => {
    const [hx, hy, hz, rx, rz] = sp[sn.space].hall, fl = hy - 3.2;
    const la = links.filter(l => l[0] === sn.space || l[1] === sn.space).map(l => { const o = sp[l[0] === sn.space ? l[1] : l[0]].hall; return Math.atan2(o[2] - hz, o[0] - hx); });
    let a = sn.angle_deg * Math.PI / 180;
    for (let k = 0; k < 24 && !la.every(q => angdiff(a, q) > 0.8); k++) a += 0.26;
    const mx = hx + Math.cos(a) * rx * 0.62, mz = hz + Math.sin(a) * rz * 0.62;
    const cx = hx + Math.cos(a) * (rx + 9), cz = hz + Math.sin(a) * (rz + 9);
    cave.tubes.push({ points: [[mx, fl + 1.7, mz], [(mx + cx) / 2, fl + 1.7, (mz + cz) / 2], [cx, fl + 1.9, cz]], radius: [1.9, 1.6, 1.9] });
    cave.halls.push({ center: [cx, fl + 2.2, cz], radii: [4.2, 3.0, 4.2], radius_low: 2.0 });
    return { id: sn.id, species: sn.species, pos: sn.pos || [+(hx + Math.cos(a) * rx * 0.55).toFixed(2), +(hz + Math.sin(a) * rz * 0.55).toFixed(2)], hoard_pos: [+cx.toFixed(2), +cz.toFixed(2)], hoard: { equipment: 2 }, facing: sn.facing || [+(-Math.cos(a)).toFixed(2), +(-Math.sin(a)).toFixed(2)] };
  });
  // pesättömät yksilöt: kulkevat tilasta toiseen kiinteää reittiä (ei pesää, ei populaatiodynamiikkaa); pitävät käytävät elävinä
  R[RID].wanderers = JSON.parse(fs.readFileSync("data/spaces.json", "utf8"))[RID].wanderers.map(w => {
    const a = sp[w.space].hall, g = sp[w.route_to].hall;
    const off = w.off || [2.0, 1.5];   // saman salin toinen kulkija omalle kohdalleen (ei päällekkäisiä kapseleita)
    const via = (w.route_via || []).map(k => [sp[k].hall[0], sp[k].hall[2]]);   // välipisteet: kulkija käy tilat järjestyksessä ja palaa
    const out = { id: w.id, species: w.species, space: w.space, pos: [a[0] + off[0], a[2] + off[1]], route: via.concat([[g[0], g[2]]]) };
    if (w.temper) out.temper = w.temper;
    if (w.madness !== undefined) out.madness = w.madness;   // hulluuden kerroin (selkeys kerroksittain, docs/plans/world/suunnitelma_torni.md kohta 6; 0 = ei kohtauksia)
    if (w.stay) out.stay = true;   // pysyy kotipaikallaan (puhuvat hahmot ja vartiopaikat)
    if (w.talk) out.talk = w.talk;   // puhuttava hahmo: { dialogue, name } (data/dialogue.json)
    if (w.kill_counter) out.kill_counter = w.kill_counter;   // tappo kasvattaa tätä laskuria (dialogin ehdot)   // a single individual may warn first instead of charging
    // laiduntava suuri olento: kaksi laidunpaikkaa (salien reunoilla), joilla kivi-ainesta (palkinto, jonka vuoksi paikoille kannattaa palata)
    if (w.grazing) { out.grazing = [[+(a[0] - a[3] * 0.25).toFixed(2), +(a[2] + a[4] * 0.1).toFixed(2)], [+(g[0] + g[3] * 0.25).toFixed(2), +(g[2] - g[4] * 0.1).toFixed(2)]]; out.reason = "feeding"; out.route_to = w.route_to; if (w.grazing_spots) out.grazing = w.grazing_spots; }   // grazing_spots: käsin valitut laidunpaikat (tasaista lattiaa on vähän)
    return out;
  });
  const b = cave.bounds; if (RID === "r1") b.min = [b.min[0] - 6, b.min[1], b.min[2] - 6]; b.max = [b.max[0] + 6, b.max[1], b.max[2] + 6];
}
{ // ulkoalue: pesät tasaisella maalla
  const cave = R.r6.cave; cave.platforms = [];
  const spots = { n3: [30, -30, 20, -22] };   // ulkomaailmassa on lajeja vain, jos niillä on siellä syy: vain luolan suun kalliolla pesivä laji jää
  R.r6.nests = R.r6.nests.filter(n => spots[n.id]);
  for (const n of R.r6.nests) {
    const p = spots[n.id]; if (!p) continue;
    n.pos = [p[0], 14, p[1]]; n.route = [[p[2], p[3]]];
    cave.platforms.push({ center: [p[0], p[1]], y: 14, radius: 5.5, height: 4.5 });
    R.r6.sites = R.r6.sites || { nests: [], rooms: [] };
    R.r6.sites.nests.push({ id: n.id, platform: cave.platforms.length - 1 });
  }
}
// aarrehuoneet: [alue, salin indeksi, keskipiste, leveys, syvyys, tyyli, pylväitä, soihtuja, kartta]
// 6.12.2026: the separate rooms (r1, r5) were removed; the cave's only treasure room is the stone kin's vault behind the ruined hall (below).
const ROOM_PLAN = [];
R.r2.caches = [{ pos: [30.5, 31.5], y: -6, hoard: { equipment: 1 } }, { pos: [24, -14], hoard: { equipment: 1 } }];   // the deep dead-end chamber (flat floor, 3.12.) and the split boulder chamber
R.r3.caches = [{ pos: [-25, -27], hoard: { equipment: 1 } }, { pos: [2, 40.5], hoard: { equipment: 1 } }];
R.r4.caches = [{ pos: [-10, -24], hoard: { equipment: 1 } }];
for (const rid in R) R[rid].treasure_rooms = [];
for (const [rid, hi, c, w, d, style, pillars, torches, map] of ROOM_PLAN) {
  const cave = R[rid].cave; cave.rooms = cave.rooms || [];
  const explicitR = Array.isArray(hi);
  const h = explicitR ? { center: [hi[0], 14, hi[1]], radii: [1, 1, 1], radius_low: 5.8 } : cave.halls[hi];
  const fy = explicitR ? 8.2 : +hallFloor(h, h.center[0], h.center[2]).toFixed(2);
  const dx = h.center[0] - c[0], dz = h.center[2] - c[1];
  const door = Math.abs(dx) > Math.abs(dz) ? (dx > 0 ? "+x" : "-x") : (dz > 0 ? "+z" : "-z");
  // Huone on suljettu kohtaus: SDF kaivertaa sille huonetta isomman tyhjän tilan (reunus MARGIN joka sivulle, 2,6 m puolikorkeus),
  // jottei luolan pinta voi tulla seinien läpi. Huoneen palat (lattia, seinät, katto, oviaukko ja eteinen) rakennetaan tämän tyhjän tilan sisään.
  const MARGIN = 0.75;
  cave.rooms.push({ center: [c[0], fy + 2.6, c[1]], half: [w / 2 + MARGIN, 2.6, d / 2 + MARGIN] });
  const outv = { "+x": [1, 0], "-x": [-1, 0], "+z": [0, 1], "-z": [0, -1] }[door];
  // luolatunneli alkaa kaiverruksen reunalta ja päättyy oviaukon kehykseen (kehys peittää sauman)
  const dp = door === "+x" ? [c[0] + w / 2 + MARGIN - 0.1, c[1]] : door === "-x" ? [c[0] - w / 2 - MARGIN + 0.1, c[1]] : door === "+z" ? [c[0], c[1] + d / 2 + MARGIN - 0.1] : [c[0], c[1] - d / 2 - MARGIN + 0.1];
  const L = Math.hypot(dx, dz) || 1, reach = explicitR ? 0 : 0.75 * Math.min(h.radii[0], h.radii[2]);
  const endp = [h.center[0] - dx / L * reach, h.center[2] - dz / L * reach];   // tunneli päättyy salin laidalle (ei keskelle, jossa pesä voisi olla)
  cave.tubes.push({ points: [[dp[0], fy + 1.8, dp[1]], [endp[0], fy + 2.5, endp[1]]], radius: [1.8, 2.5] });   // kapenee kehykselle
  const b = cave.bounds;
  b.min = [Math.min(b.min[0], c[0] - 14), b.min[1], Math.min(b.min[2], c[1] - 14)];
  b.max = [Math.max(b.max[0], c[0] + 14), b.max[1], Math.max(b.max[2], c[1] + 14)];
  R[rid].sites = R[rid].sites || { nests: [], rooms: [] };
  R[rid].sites.rooms.push({ room: cave.rooms.length - 1, tube: cave.tubes.length - 1, tr: R[rid].treasure_rooms.length, hall: [h.center[0], h.center[2]] });
  R[rid].treasure_rooms.push({ id: "t" + (R[rid].treasure_rooms.length + 1), pos: [c[0], fy, c[1]], w, d, door, style, pillars, torches, map });
}
// 6.12.2026 (decisions.md): the stone kin's vault, the cave's only treasure room, built from the stone kit as one whole with the gate and the
// ruined hall. Four carved boxes north of the hall: a passage from a sealed door in the hall's north wall, an antechamber (two turnable
// guardian statues open the inner door), a short neck and the vault with the chest. The floor meets the hall's slope at the door
// (the hall is a bowl; fy = its floor at x -50, z 18). The narrow boxes reach about 1 m into the wide ones: each box rounds its edges
// (0.8 m), and where two boxes only touched, the rounding left a knee-high ridge across the floor. Mechanisms and pieces: world/ruin_vault.gd.
{
  const cave = R.r4.cave; cave.rooms = cave.rooms || [];
  const fy = 8.95;
  for (const [x, z, hx, hy, hz] of [[-50, 22.0, 1.6, 1.9, 3.3], [-50, 28.5, 4.2, 2.2, 4.2], [-50, 33.75, 1.6, 1.9, 2.0], [-50, 40.0, 4.2, 2.5, 5.2]])
    cave.rooms.push({ center: [x, fy + hy, z], half: [hx, hy, hz] });
  R.r4.treasure_rooms.push({ id: "t1", pos: [-50, fy, 42.4], w: 8, d: 10, door: "-z", style: "vault", pillars: 0, torches: 0, map: false, origin: [-50, fy, 18.7] });
}
for (const rid in R) { delete R[rid].chest_chance; delete R[rid].map_chest; }

// Valaistus (17.11.): kristallit ovat harkittuja korostuksia, ei tasaisesti joka paikassa. Pimeä luola on oletus;
// muu valo tulee pesien tulista, aarrehuoneiden soihduista ja maamerkeistä (ks. data/CLAUDE.md).
for (const rid in R) {
  const keep = { r3: 1, r5: 2 }[rid] || 0;   // r5: laen raon valojuova + yksi seinäkristalli (T5)   // montako kristallivaloa alueella säilytetään
  R[rid].lights = (R[rid].lights || []).slice(0, keep).map(l => Object.assign({}, l, { crystal: true }));
}
// Verkotuksen palakoko 32 ruutua: pehmennys ja siivous laskevat reunan yli viisi näytekerrosta, joten isompi pala vähentää päällekkäistä laskentaa (aika noin puolet).
for (const rid in R) R[rid].cave.chunk = 32;
// No area is locked (27.11.), so you arrive deep in the passage: a narrow place with the way back right behind you, before anything has seen you.
for (const rid of ["r2", "r3", "r4", "r5"]) for (const t of R[rid].transitions) t.arrive = 5;
fs.writeFileSync("data/regions.json", JSON.stringify(d));
console.log("regions.json päivitetty");
