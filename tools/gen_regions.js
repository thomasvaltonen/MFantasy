// Generoi alueiden luolat (SDF-primitiivit) datatiedostoon data/regions.json. Jokaisella alueella on oma rakenteensa.
// Käyttö: node tools/gen_regions.js
const fs = require("fs");
const d = JSON.parse(fs.readFileSync("data/regions.json", "utf8"));
const R = d.regions;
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
  area(x, y, z, rx, rz) { this.c.areas.push({ center: [x, y, z], radii: [rx, 10, rz], radius_low: 4 }); }
  bounds(extra = {}) {
    let minx = 1e9, maxx = -1e9, minz = 1e9, maxz = -1e9;
    this.pts.forEach(p => { minx = Math.min(minx, p[0]); maxx = Math.max(maxx, p[0]); minz = Math.min(minz, p[1]); maxz = Math.max(maxz, p[1]); });
    this.c.bounds = { min: [Math.floor(minx - 14), extra.ymin ?? -8, Math.floor(minz - 14)], max: [Math.ceil(maxx + 14), extra.ymax ?? 34, Math.ceil(maxz + 14)] };
    return this.c;
  }
}
// Pysäkki (siirtymän tunnelin pää): lähtee kammion seinästä suuntaan dir ja päättyy umpeen. Palauttaa siirtymän tiedot.
function stub(cave, m, y, dir, L = 10) {
  const e = [m[0] + dir[0] * L, m[1] + dir[1] * L];
  cave.tube([[m[0], y, m[1]], [e[0], y, e[1]]], [2.5, 2.2]);
  return { pos: e, inward: [-dir[0], -dir[1]], arrive: L + 4 };
}
function setTransition(rid, id, st) { const t = R[rid].transitions.find(x => x.id === id); t.pos = st.pos; t.inward = st.inward; t.arrive = st.arrive; t.tunnel = true; }

// ---------- r1: käytäväsokkelo (ei isoa salia: monta pientä kammiota, mutkaisia silmukoita) ----------
{
  const c = new Cave(4242);
  c.c.noise = { amp_big: 1.5, amp_small: 0.1, freq_big: 0.04, freq_small: 0.09 };   // pehmeämpi, vähemmän rakeinen (tyylitelty)
  c.c.look = { floor: [0.46, 0.39, 0.33], wall: [0.38, 0.35, 0.36], ceil: [0.22, 0.22, 0.28], accent: [0.70, 0.62, 0.52], pattern_scale: 0.11, contrast: 0.45, strata: 0.1, crack_amount: 0.45 };
  const ch = { A: [-30, 8, 0, 8, 7], B: [-12, 9, -16, 7, 7], C: [8, 10, -8, 9, 8], D: [18, 7, 10, 7, 8], E: [-2, 8, 16, 8, 7], F: [-26, 6, 18, 6, 6], G: [-10, 5, -36, 6, 6], H: [36, 8, 2, 7, 7] };
  for (const k in ch) { const [x, y, z, rx, rz] = ch[k]; c.hall(x, y + 1.5, z, rx, 4.5, rz, 3.2); }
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
    else if (m.kind === "ring_arena") { const r = 0.5 * Math.min(rx, rz); for (let i = 0; i < m.count; i++) { if (i === 0) continue; const a = Math.PI * 2 * i / m.count; c.solid(x + Math.cos(a) * r, fl + 0.2, z + Math.sin(a) * r, 1.1, 2.3, 1.1); cands.push([x + Math.cos(a) * r, fl + 2.0, z + Math.sin(a) * r]); } focus = nearest(); frad = 1.1; }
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
  // kattoaukko (kuunvalo) kammiossa C
  c.tube([[8, 12, -8], [8, 40, -8], [8, 60, -8]], [2.4, 2.6, 3.0]);
  c.c.ground_y = 46; c.c.ground_amp = 2.0;
  const sA = stub(c, [ch.H[0] + 4, ch.H[2]], 9.5, [1, 0]);
  R.r1.cave = c.bounds({ ymax: 54 });
  setTransition("r1", "to_r2", sA);
  R.r1.spawn = [-28, 0];
  R.r1.guardian.pos = [-10, -36];
  R.r1.lights = [{ pos: [-30, 6, 0], color: [0.4, 0.65, 1.0], energy: 12, range: 40 }, { pos: [8, 6, -8], color: [0.9, 0.55, 0.25], energy: 10, range: 34 }, { pos: [-2, 6, 16], color: [0.5, 1.0, 0.8], energy: 9, range: 34 }, { pos: [36, 6, 2], color: [0.8, 0.5, 1.0], energy: 8, range: 30 }];
  R.r1.landmarks = [{ kind: "camp", pos: [-12, -16] }, { kind: "markers", pos: [18, 10] }];
  R.r1.cave.water = water;
  R.r1.cave.basins = basins;
  R.r1.glows = glows;
  R.r1.spaces = spaces;
  R.r1.space_links = SPD.links;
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
  c.solid(0, 7.3, 0, 14, 1.7, 1.9);          // siltakivi kuilun yli
  c.solid(-7, 8, -9, 3, 3, 3); c.solid(8, 8.5, 9, 3.5, 3.5, 3);  // kallionlohkareita rotkon pohjalla
  // reunakielekkeet ja sivukammiot kahdella tasolla
  c.hall(-30, 17, 18, 6, 4, 6, 3, false); c.wind([-28, 14, -4], [-30, 17, 18], 3.0, 2, 3);
  c.hall(24, 16, -14, 7, 4, 6, 3); c.wind([28, 14, 8], [24, 14.2, -14], 3.0, 2, 3);
  c.hall(14, 24, 24, 5, 3, 5, 2, false); c.wind([16, 14, 10], [14, 24, 24], 3.0, 2, 3);   // yläreunan kololuola
  // alakammio kuilun pohjalla, polku itärotkosta
  c.hall(0, -4, 12, 11, 5, 10, 3.5);
  c.tube([[28, 14, 8], [34, 10, 16], [30, 5, 24], [20, 0, 26], [10, -3, 20], [3, -3, 14]], 3.0);   // loiva ramppi alakammioon (n. 23 astetta)
  // oikopolku läntisestä rotkosta alakammioon
  c.tube([[-28, 14, -4], [-30, 10, 6], [-24, 5, 16], [-14, 1, 22], [-4, -2, 20], [0, -3, 14]], 3.0);   // loiva oikopolku alakammioon
  c.area(-44, 12, 8, 6, 6); c.area(-22, 12, -6, 8, 6); c.area(16, 12, 9, 8, 6); c.area(36, 12, 3, 8, 6);
  const sW = stub(c, [-48, 10], 14, [-1, 0]);
  const sE = stub(c, [50, -4], 14, [1, 0]);
  const sS = stub(c, [24, -18], 16, [0, -1]);
  R.r2.cave = c.bounds({ ymin: -16, ymax: 36 });
  setTransition("r2", "from_r1", sW); setTransition("r2", "to_r3", sE); setTransition("r2", "to_r4", sS);
  R.r2.spawn = [-44, 9];
  R.r2.guardian.pos = [32, 4];
  R.r2.lights = [{ pos: [0, 10, 0], color: [1.0, 0.45, 0.2], energy: 16, range: 60 }, { pos: [-28, 12, -4], color: [1.0, 0.55, 0.25], energy: 9, range: 40 }, { pos: [28, 12, 6], color: [0.95, 0.4, 0.2], energy: 9, range: 40 }, { pos: [0, -2, 16], color: [1.0, 0.3, 0.15], energy: 10, range: 36 }];
  R.r2.landmarks = [{ kind: "camp", pos: [-22, -6] }, { kind: "markers", pos: [36, 3] }, { kind: "statue_b", pos: [-34, 1] }];
}

// ---------- r3: katedraali (pitkä nave, kaksi pylväsriviä, sivukäytävät, kivikielekkeet, apsis) ----------
{
  const c = new Cave(9187);
  c.hall(0, 19, 0, 14, 17, 30, 10, false);
  for (let z = -22; z <= 22; z += 8) for (const x of [-7.5, 7.5]) c.solid(x + jit(0.6), 18, z + jit(1), 1.7, 17, 1.7);
  for (const x of [-12.5, 12.5]) for (const z of [-16, 0, 16]) c.solid(x, 18, z, 3.2, 1.3, 6);       // kivihyllyt seinillä
  c.area(0, 10, 0, 6, 26); c.area(-12, 10, 0, 3, 24); c.area(12, 10, 0, 3, 24);
  // sivukäytävät
  c.tube([[-18, 12, 28], [-18, 12, 0], [-18, 12, -24]], 3.6); c.tube([[18, 12, 28], [18, 12, 0], [18, 12, -24]], 3.6);
  c.tube([[-14, 13, 20], [-18, 12, 18]], 2.8); c.tube([[14, 13, -20], [18, 12, -18]], 2.8);
  // apsis (pomo)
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
  const sN = stub(c, [0, 48], 11, [0, 1]);
  const sW = stub(c, [-31, -24], 11, [-1, 0]);
  const sE = stub(c, [8, -46], 14, [1, 0]);
  R.r3.cave = c.bounds({ ymax: 38 });
  setTransition("r3", "from_r2", sN); setTransition("r3", "to_r5", sW); setTransition("r3", "to_r6", sE);
  R.r3.spawn = [0, 40];
  R.r3.guardian.pos = [0, -42];
  R.r3.lights = [{ pos: [0, 8, 10], color: [0.4, 0.65, 1.0], energy: 16, range: 60 }, { pos: [-12, 8, -14], color: [0.55, 0.5, 1.0], energy: 10, range: 42 }, { pos: [12, 8, 14], color: [0.5, 0.9, 1.0], energy: 10, range: 42 }, { pos: [0, 8, -44], color: [0.7, 0.4, 1.0], energy: 12, range: 40 }];
  R.r3.landmarks = [{ kind: "camp", pos: [3, 22] }, { kind: "markers", pos: [0, 30] }, { kind: "statue_a", pos: [0, -10] }, { kind: "statue_b", pos: [0, 18] }];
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
  const sA = stub(c, [-33, 0], 9, [-1, 0]);
  R.r4.cave = c.bounds({ ymax: 26 });
  setTransition("r4", "from_r2", sA);
  R.r4.spawn = [-28, 1];
  R.r4.lights = [{ pos: [2, 6, 4], color: [0.6, 0.7, 1.0], energy: 10, range: 34 }, { pos: [-14, 6, 10], color: [0.8, 0.6, 1.0], energy: 7, range: 26 }, { pos: [16, 5, 8], color: [0.5, 0.9, 1.0], energy: 7, range: 26 }];
  R.r4.landmarks = [{ kind: "markers", pos: [2, 4] }];
}

// ---------- r5: kerroksellinen torni (kolme tasoa, kehäkäytävät, spiraalirampit, keskikuilu) ----------
{
  const c = new Cave(6612);
  const ring = (r, y, n = 12) => { const pts = []; for (let i = 0; i <= n; i++) { const a = (i / n) * Math.PI * 2; pts.push([Math.cos(a) * r, y, Math.sin(a) * r]); } return pts; };
  c.tube(ring(17, 9), 3.5);           // alataso
  c.tube(ring(12, 19), 3.5);          // keskitaso
  c.hall(0, 30, 0, 13, 6, 13, 4);     // yläsali
  c.tube([[0, 9, 0], [0, 20, 0], [0, 31, 0]], 3.6);     // keskikuilu
  c.tube([[0, 12, 0], [8, 12, 0], [15, 11, 0]], 2.4);   // alatason keskiyhteys
  // spiraalirampit: alataso -> keskitaso -> yläsali kaaria pitkin
  const spiral = (r, y0, y1, a0, a1, n = 9) => { const pts = []; for (let i = 0; i <= n; i++) { const t = i / n, a = a0 + (a1 - a0) * t; pts.push([Math.cos(a) * r, y0 + (y1 - y0) * t, Math.sin(a) * r]); } return pts; };
  c.tube(spiral(15, 9, 19, 0, Math.PI), 3.5);
  c.tube(spiral(11, 19, 30, Math.PI, Math.PI * 2), 3.5);
  // kammiot kehien varrella
  c.hall(17, 10.5, 0, 5, 3.5, 5, 2.5); c.hall(-17, 10.5, 0, 5, 3.5, 5, 2.5); c.hall(0, 10.5, -17, 5, 3.5, 5, 2.5);   // (etelän puoleinen rengaskammio puuttuu: spiraaliramppi kulkee siitä)
  c.hall(12, 20.5, 0, 4.5, 3.2, 4.5, 2.3); c.hall(-12, 20.5, 0, 4.5, 3.2, 4.5, 2.3);
  // sisääntulokammio etelässä
  c.hall(0, 10, -36, 7, 4, 7, 3);
  c.tube([[0, 9, -14], [0, 9, -26], [0, 9.5, -34]], 3.4);
  const sA = stub(c, [0, -40], 11.5, [0, -1]);
  R.r5.cave = c.bounds({ ymax: 40 });
  setTransition("r5", "from_r3", sA);
  R.r5.spawn = [0, -34];
  R.r5.lights = [{ pos: [0, 12, 0], color: [0.7, 0.5, 1.0], energy: 14, range: 50 }, { pos: [0, 24, 0], color: [0.4, 0.9, 1.0], energy: 12, range: 40 }, { pos: [17, 10, 0], color: [0.6, 0.6, 1.0], energy: 8, range: 28 }];
  R.r5.landmarks = [{ kind: "camp", pos: [-17, 0] }, { kind: "statue_a", pos: [0, -24] }];
}

// ---------- r6: ulkoalue (kumpuileva maasto, kalliotornit, rotko, luolansuu) ----------
{
  const c = new Cave(7733);
  c.hall(0, 10, 0, 14, 6, 14, 4);
  c.tube([[0, 9, 0], [12, 11, 8], [22, 13.5, 14], [30, 15.5, 19]], 3.2);   // loiva ramppi luolansuun kuopasta maanpinnalle
  c.c.ground_y = 14; c.c.ground_amp = 3.2;
  c.c.noise = { amp_big: 0.9, amp_small: 0.25, freq_big: 0.03, freq_small: 0.12 };   // pehmeä, kumpuileva maasto
  c.pit(-30, 14.8, 22, 6, 2.2, 20);   // matala painanne (ei ansaa: syvyys alle hypyn ja loiva reuna)
  for (const [x, z, h] of [[22, 12, 12], [34, -8, 16], [-18, -24, 11], [10, -30, 14], [-40, -6, 18], [28, 30, 10]]) c.solid(x, 14 + h * 0.4, z, 3 + rnd() * 2, h, 3 + rnd() * 2);  // kalliotornit
  c.solid(6, 14, -6, 5, 5, 4);        // kallio luolansuun vieressä
  c.area(6, 14, 18, 12, 10); c.area(-8, 14, -14, 10, 8); c.area(44, 14, 44, 10, 10);
  c.c.outdoor = { sand_y: 11.5 };                       // ulkoalueen maasto: ruoho, alavilla mailla hiekka
  c.c.ground_flat = [{ center: [44, 44], radius: 22 }];  // tasainen maa kylälle
  const sA = stub(c, [-9, 0], 11, [-1, 0]);
  R.r6.cave = c.bounds({ ymin: -4, ymax: 44 });
  c.c.bounds.min = [-70, -4, -70]; c.c.bounds.max = [70, 44, 70];
  setTransition("r6", "from_r3", sA);
  R.r6.spawn = [-4, 0];
  R.r6.moon = false;
  R.r6.outdoor = { village: { center: [44, 44], radius: 18, houses: 5 }, trees: 70, grass: 1800, sand_y: 11.5, sun_energy: 1.5 };
  R.r6.lights = [{ pos: [4, 8, 2], color: [1.0, 0.8, 0.5], energy: 8, range: 34 }];
  R.r6.landmarks = [{ kind: "markers", pos: [12, 4] }, { kind: "camp", pos: [-4, -12] }];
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
  r2: { n1: [3, 0, 0, 1], n2: [1, 0, 0, 3], n3: [[-30, -2], 0, 0, 3] },
  r3: { n1: [3, 0, 0, 0], n2: [4, 0, 0, 0], n3: [5, 0, 0, 0] },
  r4: { n1: [4, 0, 0, 3], n2: [2, 0, 0, 1] },
  r5: { n1: [1, 0, 0, 2], n2: [2, 0, 0, 1] },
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
{ // r1: pesät omissa kammioissaan (ei koskaan salin keskellä): sivukammio salin seinän vieressä, vyöhykkeet kammion muodon mukaan, jäljet reittiä pitkin
  const SPN = JSON.parse(fs.readFileSync("data/spaces.json", "utf8")).r1.nests;
  const cave = R.r1.cave; cave.platforms = cave.platforms || [];
  const sp = R.r1.spaces, lt = R.r1._lt; delete R.r1._lt;
  R.r1.sites = R.r1.sites || { nests: [], rooms: [] };
  let s3 = 4321; const r3 = () => { s3 = (s3 * 1103515245 + 12345) & 0x7fffffff; return s3 / 0x7fffffff; };
  const links = R.r1.space_links;
  const nbrs = (k) => links.filter(l => l[0] === k || l[1] === k).map(l => (l[0] === k ? l[1] : l[0]));
  const bfs = (a, b) => { const prev = { [a]: null }; const q = [a]; while (q.length) { const k = q.shift(); if (k === b) break; for (const n2 of nbrs(k)) if (!(n2 in prev)) { prev[n2] = k; q.push(n2); } } const path = []; for (let k = b; k !== null; k = prev[k]) path.unshift(k); return path; };
  const tubePts = (a, b) => { const t = lt[a + b] ? lt[a + b].pts : (lt[b + a] ? lt[b + a].pts.slice().reverse() : null); return t || []; };
  for (const id in SPN) {
    const np = SPN[id]; let n = R.r1.nests.find(x => x.id === id);
    if (!n) { n = { id, species: np.species, cap: 6, start: 0, guards: 0 }; R.r1.nests.push(n); }
    n.species = np.species; n.status = np.status; n.nest_type = np.type; n.space = np.space; n.territory = np.territory;
    if (np.status === "abandoned") { n.start = 0; n.cap = 1; n.guards = 0; delete n.leader; }
    const [hx, hy, hz, rx, rz] = sp[np.space].hall;
    const ar = np.radius;
    // kammion suunta: lähin kulma toivotusta, jossa ei ole yhteyksiä, muita saleja, aiempia kammioita eikä aarrehuonetta lähellä
    const linkAngles = links.filter(l => l[0] === np.space || l[1] === np.space).map(l => { const o = sp[l[0] === np.space ? l[1] : l[0]].hall; return Math.atan2(o[2] - hz, o[0] - hx); });
    const others = Object.keys(sp).filter(k => k !== np.space).map(k => ({ c: [sp[k].hall[0], sp[k].hall[2]], r: Math.max(sp[k].hall[3], sp[k].hall[4]) }));
    const taken = (R.r1.nests.filter(x => x.alcove && x.id !== id).map(x => ({ c: [x.alcove[0], x.alcove[1]], r: x.alcove[2] })));
    const roomsXZ = [[-48, 30, 8], [56, -22, 6]].map(r => ({ c: [r[0], r[1]], r: r[2] + 3 }));
    let best = null;
    for (let off = 0; off <= 180 && !best; off += 10) for (const sg of off === 0 ? [1] : [1, -1]) {
      const a0 = (np.angle_deg + sg * off) * Math.PI / 180;
      const cx = hx + Math.cos(a0) * (rx * 0.8 + ar * 0.9), cz = hz + Math.sin(a0) * (rz * 0.8 + ar * 0.9);
      const angOk = linkAngles.every(la => { let df = Math.abs(a0 - la) % (2 * Math.PI); if (df > Math.PI) df = 2 * Math.PI - df; return df > 0.9; });
      const farOk = others.concat(taken, roomsXZ).every(o => Math.hypot(cx - o.c[0], cz - o.c[1]) > ar + o.r * 0.7 + 1.5);
      const geomOk = cave.tubes.every(t => t.points.every((p, i) => { const rr = (Array.isArray(t.radius) ? t.radius[i] : t.radius) || 2; return Math.hypot(cx - p[0], cz - p[2]) > ar + rr + 1.0; }))
        && cave.pits.every(p => Math.hypot(cx - p.center[0], cz - p.center[2]) > ar + Math.max(p.radii[0], p.radii[2]) + 1.0)
        && cave.solids.every(q => Math.hypot(cx - q.center[0], cz - q.center[2]) > ar + Math.max(q.radii[0], q.radii[2]) + 0.5);
      if (angOk && farOk && geomOk) best = a0;
    }
    const a = best === null ? np.angle_deg * Math.PI / 180 : best, d = [Math.cos(a), Math.sin(a)], pr = [-d[1], d[0]];
    const ax = hx + d[0] * (rx * 0.8 + ar * 0.9), az = hz + d[1] * (rz * 0.8 + ar * 0.9);
    const ay = hy + 0.7;
    cave.halls.push({ center: [ax, ay, az], radii: [ar, 3.2, ar * 0.85], radius_low: 2.6 });
    cave.tubes.push({ points: [[hx + d[0] * rx * 0.55, hy - 0.68, hz + d[1] * rz * 0.55], [ax - d[0] * ar * 0.55, hy + 0.1, az - d[1] * ar * 0.55]], radius: [2.0, 2.0] });   // pohja samalla tasolla kuin alusta (ei kuoppaa alustan alle)
    const floor = hy - 1.9;
    const nx = ax + d[0] * 1.4, nz = az + d[1] * 1.4;   // pesä kammion perällä (alusta ei ulotu sisäänkäynnin sisäänajon alle)
    n.pos = [+nx.toFixed(2), +floor.toFixed(2), +nz.toFixed(2)];
    n.alcove = [+ax.toFixed(2), +az.toFixed(2), ar];
    // vyöhykkeet kammion muodon mukaan: makuu perällä, vartio sisäänkäynnillä, ruoka ja jätökset sivuilla (ei kiinteää ympyrää)
    const z = (k, f, g) => ({ kind: k, off: [+(d[0] * (ar * f - 1.4) + pr[0] * ar * g).toFixed(2), +(d[1] * (ar * f - 1.4) + pr[1] * ar * g).toFixed(2)] });
    n.zones = [z("lying", 0.4, 0.0), z("guard", -0.65, 0.1), z("food", 0.05, 0.62), z("waste", 0.15, -0.62)];
    const tgt = sp[np.route_to].hall; n.route = [[tgt[0], tgt[2]]];
    cave.platforms.push({ center: [+nx.toFixed(2), +nz.toFixed(2)], y: +floor.toFixed(2), radius: 3.8, height: 4.0 });
    R.r1.sites.nests.push({ id, platform: cave.platforms.length - 1 });
    // jäljet pesältä reitin varrella (tiheämmin pesän lähellä) ja reviirin rajan merkit
    const route = bfs(np.space, np.route_to), poly = [[ax, az], [hx, hz]];
    for (let i = 0; i + 1 < route.length; i++) { for (const p of tubePts(route[i], route[i + 1])) poly.push([p[0], p[2]]); const h2 = sp[route[i + 1]].hall; poly.push([h2[0], h2[2]]); }
    const traces = []; let dist = 0, next = 0.8; poly[0] = [nx, nz];
    for (let i = 0; i + 1 < poly.length; i++) {
      const A = poly[i], B = poly[i + 1], L = Math.hypot(B[0] - A[0], B[1] - A[1]); if (L < 0.01) continue;
      for (let t = 0; t < L; t += 0.25) {
        if (dist + t < next) continue;
        const px = A[0] + (B[0] - A[0]) * t / L + (r3() - 0.5) * 0.8, pz = A[1] + (B[1] - A[1]) * t / L + (r3() - 0.5) * 0.8;
        const sD = dist + t; traces.push({ pos: [+px.toFixed(2), +pz.toFixed(2)], kind: "footprint", s: +sD.toFixed(1) });
        next = sD + 1.2 + 0.2 * sD;   // tiheys laskee etäisyyden mukana: enemmän jälkiä pesää lähestyessä
      }
      dist += L;
    }
    // reviirin rajan merkit: reitin kohdalta reviirin säteellä
    let acc = 0;
    for (let i = 0; i + 1 < poly.length; i++) { const A = poly[i], B = poly[i + 1], L = Math.hypot(B[0] - A[0], B[1] - A[1]); if (acc + L >= np.territory) { const t = (np.territory - acc) / L; traces.push({ pos: [+(A[0] + (B[0] - A[0]) * t).toFixed(2), +(A[1] + (B[1] - A[1]) * t).toFixed(2)], kind: "marker", s: np.territory }); break; } acc += L; }
    n.traces = traces;
  }
  const b = cave.bounds; b.min = [b.min[0] - 6, b.min[1], b.min[2] - 6]; b.max = [b.max[0] + 6, b.max[1], b.max[2] + 6];
}
{ // ulkoalue: pesät tasaisella maalla
  const cave = R.r6.cave; cave.platforms = [];
  const spots = { n1: [18, 32, 26, 40], n2: [-30, -46, -22, -34], n3: [30, -30, 20, -22] };
  for (const n of R.r6.nests) {
    const p = spots[n.id]; if (!p) continue;
    n.pos = [p[0], 14, p[1]]; n.route = [[p[2], p[3]]];
    cave.platforms.push({ center: [p[0], p[1]], y: 14, radius: 5.5, height: 4.5 });
    R.r6.sites = R.r6.sites || { nests: [], rooms: [] };
    R.r6.sites.nests.push({ id: n.id, platform: cave.platforms.length - 1 });
  }
}
// aarrehuoneet: [alue, salin indeksi, keskipiste, leveys, syvyys, tyyli, pylväitä, soihtuja, kartta]
const ROOM_PLAN = [
  ["r1", 5, [-48, 30], 10, 6, "brick", 0, 2, false],
  ["r1", 7, [56, -22], 6, 6, "brick", 0, 1, false],
  ["r2", [28, 8], [44, 24], 6, 6, "brick", 0, 2, true],
  ["r2", [-40, 6], [-56, 22], 10, 6, "brick", 2, 2, false],
  ["r3", 1, [-34, -62], 10, 10, "brick", 4, 3, false],
  ["r3", 2, [24, 52], 6, 6, "brick", 0, 1, false],
  ["r4", 5, [-8, -48], 6, 10, "brick", 2, 2, false],
  ["r5", 6, [22, -50], 10, 6, "brick", 2, 2, false],
];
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
  const MARGIN = 2.0;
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
for (const rid in R) { delete R[rid].chest_chance; delete R[rid].map_chest; }

// Valaistus (17.11.): kristallit ovat harkittuja korostuksia, ei tasaisesti joka paikassa. Pimeä luola on oletus;
// muu valo tulee pesien tulista, aarrehuoneiden soihduista ja maamerkeistä (ks. data/CLAUDE.md).
for (const rid in R) {
  const keep = { r3: 1, r5: 3 }[rid] || 0;   // montako kristallivaloa alueella säilytetään
  R[rid].lights = (R[rid].lights || []).slice(0, keep).map(l => Object.assign({}, l, { crystal: true }));
}
fs.writeFileSync("data/regions.json", JSON.stringify(d));
console.log("regions.json päivitetty");
