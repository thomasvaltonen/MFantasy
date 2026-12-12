// Testien ajaja: node tools/run_tests.js [fast|slow|audit|all] [tiedosto.gd]  (audit = proppien monen siemenen tarkistus: ennen vientiä ja prop-/sijoittelumuutosten jälkeen)
// Aikarajat: ryhmällä (fast 5 min, slow 30 min), yksittäisellä testillä 120 s (tests/pre_run.gd) ja jumivalvonta (ei tulostetta 180 s).
// Tulostaa yhteenvedon ja kestot; lokit ja junit-XML:t kansioon tests/results/ (test_<ryhmä>.log, ei gitissä).
// `changed`: muuttuneista poluista johdetut testit + fast (tools/test_map.json).
// Rinnakkaisuus: slow jaetaan vaiheisiin (oletus 4; `--phases=N` tai TEST_PHASES), jokaisella oma user://; ajat tiedostossa tests/slow_times.json.
// Lukko: `all` ja `slow` ottavat koneen yhteisen testilukon (odottavat, jos toinen agentti ajaa sarjaa); `fast` ja yksittäiset tiedostot eivät.
const { spawn, execSync } = require("child_process");
const fs = require("fs");
const GODOT = "C:/Users/thoma/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe";
const GROUP_MULT = parseFloat(process.env.TEST_GROUP_MULT || "1");   // hidas kone: TEST_GROUP_MULT=2 kaksinkertaistaa ryhmien aikarajat
const LIMITS = { fast: 600 * GROUP_MULT, slow: 2700 * GROUP_MULT, audit: 1800 * GROUP_MULT };
const IDLE_MS = 180000;
const ANSI = /\x1b\[[0-9;]*m/g;
const which = process.argv[2] || "all";
const one = process.argv.slice(3).find((a) => !a.startsWith("--"));
const OUT = "tests/results";   // logs and junit XML (they used to land in the project root)
fs.mkdirSync(OUT, { recursive: true });
if (!fs.existsSync(OUT + "/.gdignore")) fs.writeFileSync(OUT + "/.gdignore", "");
const outPath = (name) => process.cwd().split("\\").join("/") + "/" + OUT + "/" + name;

// -gtest lisäisi tiedostot .gutconfig.json:n kansioiden päälle (ajaisi kaiken), joten tiedostolista annetaan omalla asetustiedostolla
let cfgN = 0;
function gutFileArgs(files, xml) {
  const cfg = require("path").join(require("os").tmpdir(), "mfantasy_gut_cfg_" + process.pid + "_" + (cfgN++) + ".json").split("\\").join("/");
  fs.writeFileSync(cfg, JSON.stringify({ tests: files.map((f) => "res://" + f), dirs: [], include_subdirs: false, prefix: "test_", suffix: ".gd", should_exit: true, pre_run_script: "res://tests/pre_run.gd", log_level: 1 }));
  return ["--headless", "--path", ".", "-s", "addons/gut/gut_cmdln.gd", "-gexit", "-gconfig=" + cfg, "-gjunit_xml_file=" + xml];
}

// Yksi Godot-prosessi: palauttaa {out, secs, timeout, xml}. Jokaisella rinnakkaisella vaiheella on oma APPDATA, jolloin user:// on erillinen.
function runProc(label, args, limitS, env, idleMs = IDLE_MS) {
  return new Promise((resolve) => {
    const t0 = Date.now();
    const p = spawn(GODOT, args, { cwd: process.cwd(), env: Object.assign({}, process.env, process.argv.includes("--heavy") ? { STRESS_HEAVY: "1" } : {}, env || {}) });
    let out = "";
    let last = Date.now();
    const onData = (d) => { out += d; last = Date.now(); };
    p.stdout.on("data", onData);
    p.stderr.on("data", onData);
    const kill = () => { try { execSync("taskkill /PID " + p.pid + " /T /F", { stdio: "ignore" }); } catch (e) { /* jo päättynyt */ } };
    const killer = setTimeout(() => { out += "\nRYHMÄN AIKARAJA YLITTYI\n"; kill(); }, limitS * 1000);
    // jumivalvonta: jos tulostus ei etene, ajo on jumissa (esim. pääsäie odottaa säiettä): kuolettaa ja kertoo viimeiset testit
    const idle = setInterval(() => {
      if (Date.now() - last > idleMs) {
        const lastTests = out.replace(ANSI, "").split("\n").filter((l) => /^\* test_|^res:\/\/tests/.test(l)).slice(-2).join(" / ");
        out += "\nJUMI (ei tulostetta " + Math.round(idleMs / 1000) + " s) AIKAKATKAISU, viimeiset: " + lastTests + "\n";
        kill();
      }
    }, 5000);
    p.on("close", () => {
      clearTimeout(killer);
      clearInterval(idle);
      const clean = out.replace(ANSI, "");
      resolve({ label, out: clean, secs: (Date.now() - t0) / 1000, timeout: /AIKAKATKAISU|AIKARAJA YLITTYI/.test(clean) });
    });
  });
}

function parseOut(r) {
  const clean = r.out;
  const n = (re, d) => { const m = clean.match(re); return m ? parseInt(m[1]) : d; };
  return { pass: n(/Passing Tests\s+(\d+)/, null), fail: n(/Failing Tests\s+(\d+)/, 0), total: n(/^Tests\s+(\d+)/m, null) };
}

// tiedostokohtaiset ajat junit-XML:stä: [[tiedosto, sekuntia], ...]
function fileTimes(xmlPath) {
  try {
    const x = fs.readFileSync(xmlPath, "utf8");
    return [...x.matchAll(/<testsuite name="([^"]+)"[^>]*?time="([0-9.]+)"/g)].map((m) => [m[1].replace("res://", "").replace(/^tests\//, ""), parseFloat(m[2])]);
  } catch (e) { return []; }
}

function report(group, procs, label) {
  const info = procs.map(parseOut);
  const timeout = procs.some((r) => r.timeout);
  const pass = info.some((i) => i.pass === null) ? "?" : info.reduce((a, i) => a + i.pass, 0);
  const fail = info.reduce((a, i) => a + i.fail, 0);
  const total = info.some((i) => i.total === null) ? "?" : info.reduce((a, i) => a + i.total, 0);
  const wall = Math.max(...procs.map((r) => r.secs));
  console.log(`${group}: ${pass}/${total} läpi, ${fail} hylätty, kesto ${wall.toFixed(0)} s${procs.length > 1 ? ` (${procs.length} vaihetta rinnakkain, vaiheiden summa ${procs.reduce((a, r) => a + r.secs, 0).toFixed(0)} s)` : ""}${timeout ? "  ** AIKAKATKAISU **" : ""}`);
  for (const r of procs) for (const l of r.out.split("\n")) if (/AIKAKATKAISU|AIKARAJA|\[Failed\]/.test(l)) console.log("   " + (procs.length > 1 ? "[" + r.label + "] " : "") + l.trim().slice(0, 220));
  const rows = procs.flatMap((r) => fileTimes(r.xml)).sort((a, b) => b[1] - a[1]).slice(0, 3);
  if (rows.length) console.log("   hitaimmat: " + rows.map((r) => `tests/${r[0]} ${r[1].toFixed(0)} s`).join(", "));
  return fail === 0 && !timeout && pass !== "?";
}

// Tulosten kirjanpito (tests/outcomes.jsonl): jokaisesta kaatuneesta testistä rivi {file, test, date, class}.
// Luokat: "failure" (kaatuu myös uusinnassa), "flaky" (läpi uusinnassa), "timeout" (aikakatkaisu: ei voida tietää, kuormasta vai viasta; viimeiset testit riviin).
function failedCases(xmlPath) {
  try {
    const x = fs.readFileSync(xmlPath, "utf8");
    return [...x.matchAll(/<testcase name="([^"]+)"[^>]*?status="fail"[^>]*?classname="([^"]+)"/g)].map((m) => ({ file: m[2].replace("res://", ""), test: m[1] }));   // oli m[3] (ei ryhmää): uusinta ei ajanut mitään ja kaikki merkittiin flaky
  } catch (e) { return []; }
}
// Tunnetut viat (tests/known_failures.json): dokumentoidut, korjausta odottavat hylkäykset. Ne raportoidaan, mutta eivät tee ajosta punaista;
// sama koskee kuorman hylkäyksiä, jotka menevät uusinnassa läpi. Punainen = uusi vika (kaatuu myös uusinnassa eikä ole listalla) tai aikakatkaisu.
// Listattu testi, joka meneekin läpi, ilmoitetaan poistettavaksi listalta.
function loadKnown() {
  try { return JSON.parse(fs.readFileSync("tests/known_failures.json", "utf8")).failures || []; } catch (e) { return []; }
}
const knownKey = (k) => k.file + "::" + k.test;
function passedCases(xmlPath) {
  try {
    const x = fs.readFileSync(xmlPath, "utf8");
    return [...x.matchAll(/<testcase name="([^"]+)"[^>]*?status="pass"[^>]*?classname="([^"]+)"/g)].map((m) => m[2].replace("res://", "") + "::" + m[1]);
  } catch (e) { return []; }
}
function reportKnownPassing(procs) {
  const known = loadKnown();
  const passed = new Set(procs.flatMap((r) => passedCases(r.xml)));
  for (const k of known) if (passed.has(knownKey(k))) console.log("   TUNNETTU VIKA MENEE NYT LÄPI (poista tests/known_failures.json:sta): " + knownKey(k));
}
async function recordOutcomes(procs, group, env) {
  const rows = [];
  const date = new Date().toISOString();
  const failed = procs.flatMap((r) => failedCases(r.xml));
  const files = [...new Set(failed.map((c) => c.file))];
  const flakyFiles = new Set();
  if (files.length && !process.env.TEST_NO_RERUN) {
    const xml = outPath("test_rerun.xml");
    const args = gutFileArgs(files, xml);
    console.log("   uusinta kaatuneille tiedostoille: " + files.join(", "));
    await runProc("rerun", args, LIMITS.slow, env || {}, 600000);
    const still = new Set(failedCases(xml).map((c) => c.file + "::" + c.test));
    for (const c of failed) if (!still.has(c.file + "::" + c.test)) flakyFiles.add(c.file + "::" + c.test);
  }
  const known = new Set(loadKnown().map(knownKey));
  for (const c of failed) rows.push({ file: c.file, test: c.test, date, group, class: flakyFiles.has(c.file + "::" + c.test) ? "flaky" : known.has(c.file + "::" + c.test) ? "known" : "failure" });
  for (const r of procs) if (r.timeout) {
    const last = r.out.split("\n").filter((l) => /^res:\/\/tests/.test(l)).slice(-1)[0] || "";
    rows.push({ file: last.trim(), test: "", date, group, class: "timeout", note: (r.out.match(/viimeiset: .*/) || ["ryhmän aikaraja"])[0].slice(0, 200) });
  }
  if (rows.length) {
    fs.appendFileSync("tests/outcomes.jsonl", rows.map((x) => JSON.stringify(x)).join("\n") + "\n");
    console.log("   kirjattu tests/outcomes.jsonl: " + rows.map((x) => x.class).join(", ") + " (luokka voidaan korjata käsin: kuormasta johtuva aikakatkaisu merkitään \"timeout_load\")");
  }
  const cnt = (c) => rows.filter((x) => x.class === c).length;
  const fresh = rows.filter((x) => x.class === "failure" || x.class === "timeout");
  console.log(`   luokitus: ${cnt("known")} tunnettua vikaa, ${cnt("flaky")} kuorman hylkäystä (läpi uusinnassa), ${cnt("failure")} UUTTA vikaa, ${cnt("timeout")} aikakatkaisua`);
  for (const x of fresh) console.log("   UUSI: " + (x.file + " " + x.test).trim());
  return fresh.length === 0;
}

const TIMES_FILE = "tests/slow_times.json";   // viimeisimmät tiedostokohtaiset ajat (jakoon); päivittyy joka ajossa
const SOLO = ["test_warm_stress.gd"];          // aikaherkät: ajetaan yksin rinnakkaisen vaiheen jälkeen
function loadTimes() {
  try { return JSON.parse(fs.readFileSync(TIMES_FILE, "utf8")); } catch (e) { /* ei vielä */ }
  const t = {};
  for (const [f, s] of fileTimes(outPath("test_slow.xml"))) t[f.replace(/^slow\//, "")] = s;
  return t;
}
// Jakaa tiedostot N vaiheeseen ajan mukaan (raskain ensin vähiten kuormitettuun); tuntemattomat saavat mediaanin
function split(files, n, times) {
  const known = Object.values(times).sort((a, b) => a - b);
  const med = known.length ? known[Math.floor(known.length / 2)] : 20;
  const phases = Array.from({ length: n }, () => ({ files: [], load: 0 }));
  for (const f of files.slice().sort((a, b) => (times[b] ?? med) - (times[a] ?? med))) {
    const ph = phases.reduce((m, q) => (q.load < m.load ? q : m));
    ph.files.push(f);
    ph.load += times[f] ?? med;
  }
  return phases.filter((q) => q.files.length);
}

// APPDATA vaihetta kohden -> user:// erillinen; luolavälimuisti kopioidaan kerran pääkäyttäjäkansiosta (muuten jokainen vaihe generoisi alueet uudelleen)
function phaseEnv(i) {
  const base = require("path").join(require("os").tmpdir(), "mfantasy_test_phases", "p" + i);
  fs.mkdirSync(base, { recursive: true });
  try {
    const cfg = fs.existsSync("override.cfg") ? fs.readFileSync("override.cfg", "utf8") : "";
    const name = (cfg.match(/custom_user_dir_name="([^"]+)"/) || [])[1];
    if (name && process.env.APPDATA) {
      const src = require("path").join(process.env.APPDATA, name, "caves");
      const dst = require("path").join(base, name, "caves");
      if (fs.existsSync(src) && !fs.existsSync(dst)) fs.cpSync(src, dst, { recursive: true });
    }
  } catch (e) { /* välimuistin kopiointi on vain nopeutus */ }
  return { APPDATA: base };
}

async function runSlow(nPhases) {
  const times = loadTimes();
  const all = fs.readdirSync("tests/slow").filter((f) => /^test_.*\.gd$/.test(f));
  const solo = all.filter((f) => SOLO.includes(f));
  const rest = all.filter((f) => !SOLO.includes(f));
  const phases = split(rest, nPhases, times);
  const mk = (name, files, env) => {
    const xml = outPath("test_slow_" + name + ".xml");
    const args = gutFileArgs(files.map((f) => "tests/slow/" + f), xml);
    return runProc(name, args, LIMITS.slow, Object.assign({ TEST_LIMIT_S: nPhases > 1 ? "200" : "120" }, env || {})).then((r) => Object.assign(r, { xml }));
  };
  const procs = await Promise.all(phases.map((ph, i) => mk("p" + (i + 1), ph.files, nPhases > 1 ? phaseEnv(i + 1) : {})));
  if (solo.length) procs.push(await mk("solo", solo, nPhases > 1 ? phaseEnv(0) : {}));
  fs.writeFileSync(outPath("test_slow.log"), procs.map((r) => "=== vaihe " + r.label + " (" + r.secs.toFixed(0) + " s) ===\n" + r.out).join("\n"));
  const nt = Object.assign({}, times);
  for (const r of procs) for (const [f, s] of fileTimes(r.xml)) nt[f.replace(/^slow\//, "")] = Math.round(s * 10) / 10;
  fs.writeFileSync(TIMES_FILE, JSON.stringify(nt, null, 1));
  let okSlow = report("slow", procs);
  reportKnownPassing(procs);
  if (!okSlow) okSlow = await recordOutcomes(procs, "slow", nPhases > 1 ? phaseEnv(0) : {});
  return okSlow;
}

async function run(group) {
  if (group === "slow" && !one) return runSlow(parseInt((process.argv.find((a) => a.startsWith("--phases=")) || "").slice(9) || process.env.TEST_PHASES || "4"));
  const xml = outPath("test_" + group + ".xml");
  const args = ["--headless", "--path", ".", "-s", "addons/gut/gut_cmdln.gd", "-gexit", "-gjunit_xml_file=" + xml];
  if (one) args.push("-gselect=" + one);
  else args.push("-gdir=res://tests/" + group, "-ginclude_subdirs");
  const r = Object.assign(await runProc(group, args, one ? LIMITS.slow : LIMITS[group], group === "audit" ? { TEST_LIMIT_S: "400" } : {}), { xml });   // proppitarkistuksen alueajo (r1 noin 125 s) ylittää 120 s:n oletusrajan
  fs.writeFileSync(outPath("test_" + group + ".log"), r.out);
  let okG = report(group, [r]);
  reportKnownPassing([r]);
  if (!okG) okG = await recordOutcomes([r], group);
  return okG;
}

// `changed`: muuttuneista poluista (työpuu + viimeisin commit + uudet tiedostot) johdetut testit (tools/test_map.json); nopea ryhmä aina
function changedPaths() {
  const sh = (c) => { try { return execSync(c, { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).split(/\r?\n/).map((l) => l.trim()).filter(Boolean); } catch (e) { return []; } };
  return [...new Set([...sh("git diff --name-only HEAD"), ...sh("git diff --name-only HEAD~1 HEAD"), ...sh("git ls-files --others --exclude-standard")])];
}
function selectTests(paths) {
  const map = JSON.parse(fs.readFileSync("tools/test_map.json", "utf8"));
  const sel = new Set();
  let wholeSlow = false;
  const unknown = [];
  for (const p of paths) {
    if (/\.(uid|import)$/.test(p)) continue;   // moottorin sivutiedostot
    const tm = p.match(/^tests\/(slow|audit)\/(test_[^/]+\.gd)$/);
    if (tm) { sel.add(tm[1] + "/" + tm[2]); continue; }
    if (/^tests\/fast\//.test(p)) continue;   // nopea ryhmä ajetaan aina
    const hits = map.rules.filter((r) => r.paths.some((q) => p.startsWith(q)));
    if (hits.length) { for (const h of hits) for (const t of h.tests) sel.add(t); continue; }
    if (map.ignore.some((q) => p.startsWith(q))) continue;
    unknown.push(p);
    wholeSlow = true;
  }
  return { sel: [...sel].filter((t) => fs.existsSync("tests/" + t)), wholeSlow, unknown };
}
async function runChanged() {
  const paths = changedPaths();
  const { sel, wholeSlow, unknown } = selectTests(paths);
  console.log(`changed: ${paths.length} muuttunutta polkua -> ${wholeSlow ? "koko slow (tuntematon polku: " + unknown.slice(0, 5).join(", ") + ")" : sel.length + " testitiedostoa"} + fast`);
  let ok = await run("fast");
  if (wholeSlow) return (await runSlow(parseInt(process.env.TEST_PHASES || "4"))) && ok;
  if (!sel.length) return ok;
  const xml = outPath("test_changed.xml");
  const args = gutFileArgs(sel.map((t) => "tests/" + t), xml);
  const r = Object.assign(await runProc("changed", args, LIMITS.slow, sel.some((t) => t.startsWith("audit/")) ? { TEST_LIMIT_S: "400" } : {}, 600000), { xml });
  fs.writeFileSync(outPath("test_changed.log"), r.out);
  console.log("   ajetut: " + sel.join(", "));
  let okC = report("changed", [r]);
  reportKnownPassing([r]);
  if (!okC) okC = await recordOutcomes([r], "changed");
  return okC && ok;
}

(async () => {
  if (which === "changed") process.exit((await runChanged()) ? 0 : 1);
  const groups = one ? ["fast"] : which === "all" ? ["fast", "slow", "audit"] : [which];
  // Koko sarja ja slow-ryhmä vain yksi kerrallaan (tools/test_lock.js); fast ja yksittäiset tiedostot ilman lukkoa
  const needLock = !one && (which === "all" || which === "slow");
  const release = needLock ? await require("./test_lock").acquire(which) : () => {};
  let ok = true;
  try {
    for (const g of groups) ok = (await run(g)) && ok;
  } finally {
    release();
  }
  process.exit(ok ? 0 : 1);
})();
