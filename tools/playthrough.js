// Läpipeluuajo usealla siemenellä (debug/runs/playthrough_run.tscn); laskee lokin virheet ja varoitukset ja kirjoittaa yhteenvedon.
// Käyttö: node tools/playthrough.js [siemenet pilkulla, oletus 1,2,3] [aikaraja_s_per_alue]
const { spawnSync } = require('child_process');
const fs = require('fs');
const seeds = (process.argv[2] || '1,2,3').split(',');
const limit = process.argv[3] || '420';
const out = [];
for (const s of seeds) {
  const t0 = Date.now();
  const r = spawnSync('cmd', ['/c', 'tools\\godot.cmd', '--headless', '--path', '.', 'debug/runs/playthrough_run.tscn', '--', s, limit], { encoding: 'utf8', maxBuffer: 1 << 28, timeout: 3600 * 1000 });
  const log = (r.stdout || '') + (r.stderr || '');
  const lines = log.split(/\r?\n/);
  const errors = lines.filter(l => /SCRIPT ERROR|^ERROR|\bERROR:/.test(l));
  const warnings = lines.filter(l => /^WARNING|\bWARNING:/.test(l));
  const line = lines.find(l => l.startsWith('PLAYTHROUGH '));
  const res = line ? JSON.parse(line.slice(12)) : { seed: +s, finished: false, why: 'no report (crash?)' };
  res.wall_s = Math.round((Date.now() - t0) / 1000);
  res.errors = errors.length; res.warnings = warnings.length;
  res.error_lines = [...new Set(errors)].slice(0, 12); res.warning_lines = [...new Set(warnings)].slice(0, 12);
  out.push(res);
  fs.mkdirSync('debug/output', { recursive: true });
  fs.writeFileSync(`debug/output/playthrough_${s}.log`, log);
  console.log(`siemen ${s}: läpi=${res.finished} ${res.why || ''} kesto ${res.wall_s} s virheet ${res.errors} varoitukset ${res.warnings}`);
}
fs.writeFileSync('debug/output/playthrough_report.json', JSON.stringify(out, null, 1));
