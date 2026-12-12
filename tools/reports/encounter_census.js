// Encounter census (docs/plans/ecology/suunnitelma_ekosysteemi.md): every fight spot of a region measured in the game (debug/runs/encounter_probe.tscn), one Godot run each.
// Use: node tools/reports/encounter_census.js [region=r1] [seed=1] [parallel=3] [open|sneak]
// sneak: the pick-off chain (debug/runs/encounter_probe.gd): sneak kills one by one until someone catches the player; picked = how many fell first.
// Written as <region>_s<seed>_sneak.json.
// Writes debug/output/encounters/<region>_s<seed>.json and prints one row per spot plus the class counts per player profile.
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

// Data the result depends on; tools/reports/encounter_targets.py refuses a census whose inputs have changed since.
const INPUTS = ['organization', 'spaces', 'regions', 'monsters', 'balance', 'evolutions', 'survival'].map((n) => `data/${n}.json`);
const inputHashes = () => Object.fromEntries(INPUTS.map((f) => [f, crypto.createHash('sha1').update(fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n')).digest('hex')]));

const region = process.argv[2] || 'r1';
const seed = process.argv[3] || '1';
const parallel = parseInt(process.argv[4] || '3', 10);
const mode = process.argv[5] || 'open';

function run(anchor) {
  return new Promise((resolve) => {
    const p = spawn('cmd', ['/c', 'tools\\godot.cmd', '--headless', '--fixed-fps', '60', '--path', '.', 'debug/runs/encounter_probe.tscn', '--', region, anchor, seed, mode]);
    let out = '';
    p.stdout.on('data', (d) => { out += d; });
    p.stderr.on('data', (d) => { out += d; });
    const kill = setTimeout(() => { try { process.kill(p.pid); } catch (e) { /* gone */ } }, 240000);
    p.on('close', () => {
      clearTimeout(kill);
      const line = out.split(/\r?\n/).find((l) => l.startsWith(anchor === 'list' ? 'ANCHORS ' : 'ENCOUNTER '));
      if (!line) { resolve({ anchor, error: 'no result', tail: out.split(/\r?\n/).filter((l) => /ERROR/.test(l)).slice(0, 5) }); return; }
      resolve(JSON.parse(line.slice(line.indexOf(' ') + 1)));
    });
  });
}

(async () => {
  const t0 = Date.now();
  const hashes = inputHashes();
  const anchors = await run('list');
  if (!Array.isArray(anchors)) { console.error('anchor list failed', anchors); process.exit(1); }
  const results = [];
  let next = 0;
  async function worker() {
    while (next < anchors.length) {
      const a = anchors[next++];
      const r = await run(a);
      results.push(r);
      process.stderr.write(`  ${a} done (${results.length}/${anchors.length})\n`);
    }
  }
  await Promise.all(Array.from({ length: parallel }, worker));
  results.sort((a, b) => String(a.anchor).localeCompare(String(b.anchor)));
  fs.mkdirSync('debug/output/encounters', { recursive: true });
  const file = path.join('debug/output/encounters', `${region}_s${seed}${mode === 'sneak' ? '_sneak' : ''}.json`);
  fs.writeFileSync(file, JSON.stringify(results, null, 1));
  fs.writeFileSync(file.replace(/\.json$/, '.inputs.json'), JSON.stringify(hashes, null, 1));
  const profiles = Object.keys((results.find((r) => r.judged) || {}).judged || {});
  console.log(['spot', 'picked', 'joined', 'engaged', 'peak', 'dies_s', ...profiles].join('\t'));
  const counts = {};
  for (const r of results) {
    if (r.error) { console.log([r.anchor, 'ERROR', JSON.stringify(r.tail || r.error)].join('\t')); continue; }
    const m = r.measured;
    console.log([r.anchor, (r.picked || []).length, r.joined, r.engaged, m.peak_attacking, m.would_die_s < 0 ? '-' : m.would_die_s, ...profiles.map((p) => `${r.judged[p].class.slice(0, 4)} ${Math.round(r.judged[p].win * 100)}%`)].join('\t'));
    for (const p of profiles) { counts[p] = counts[p] || {}; counts[p][r.judged[p].class] = (counts[p][r.judged[p].class] || 0) + 1; }
  }
  console.log('classes per profile:');
  for (const p of profiles) console.log(`  ${p}: ${JSON.stringify(counts[p])}`);
  console.log(`written ${file}, ${Math.round((Date.now() - t0) / 1000)} s`);
})();
