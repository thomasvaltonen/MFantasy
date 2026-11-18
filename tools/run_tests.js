// Testien ajaja: node tools/run_tests.js [fast|slow|all] [tiedosto.gd]
// Aikarajat: ryhmällä (fast 5 min, slow 30 min), yksittäisellä testillä 120 s (tests/pre_run.gd) ja jumivalvonta (ei tulostetta 180 s).
// Tulostaa yhteenvedon ja kestot; lokit test_<ryhmä>.log.
const { spawn, execSync } = require("child_process");
const fs = require("fs");
const GODOT = "C:/Users/thoma/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe";
const LIMITS = { fast: 600, slow: 1800 };
const IDLE_MS = 180000;
const ANSI = /\x1b\[[0-9;]*m/g;
const which = process.argv[2] || "all";
const one = process.argv[3];

function run(group) {
  return new Promise((resolve) => {
    const args = ["--headless", "--path", ".", "-s", "addons/gut/gut_cmdln.gd", "-gexit"];
    if (one) args.push("-gselect=" + one);
    else args.push("-gdir=res://tests/" + group, "-ginclude_subdirs");
    const t0 = Date.now();
    const p = spawn(GODOT, args, { cwd: process.cwd() });
    let out = "";
    let last = Date.now();
    const onData = (d) => { out += d; last = Date.now(); };
    p.stdout.on("data", onData);
    p.stderr.on("data", onData);
    const kill = () => { try { execSync("taskkill /PID " + p.pid + " /T /F", { stdio: "ignore" }); } catch (e) { /* jo päättynyt */ } };
    const killer = setTimeout(() => { out += "\nRYHMÄN AIKARAJA YLITTYI\n"; kill(); }, (one ? LIMITS.slow : LIMITS[group]) * 1000);
    // jumivalvonta: jos tulostus ei etene, ajo on jumissa (esim. pääsäie odottaa säiettä): kuolettaa ja kertoo viimeiset testit
    const idle = setInterval(() => {
      if (Date.now() - last > IDLE_MS) {
        const lastTests = out.replace(ANSI, "").split("\n").filter((l) => /^\* test_|^res:\/\/tests/.test(l)).slice(-2).join(" / ");
        out += "\nJUMI (ei tulostetta 180 s) AIKAKATKAISU, viimeiset: " + lastTests + "\n";
        kill();
      }
    }, 5000);
    p.on("close", () => {
      clearTimeout(killer);
      clearInterval(idle);
      const clean = out.replace(ANSI, "");
      fs.writeFileSync("test_" + group + ".log", clean);
      const pass = (clean.match(/Passing Tests\s+(\d+)/) || [0, "?"])[1];
      const fail = (clean.match(/Failing Tests\s+(\d+)/) || [0, "0"])[1];
      const total = (clean.match(/^Tests\s+(\d+)/m) || [0, "?"])[1];
      const timeout = /AIKAKATKAISU|AIKARAJA YLITTYI/.test(clean);
      console.log(`${group}: ${pass}/${total} läpi, ${fail} hylätty, kesto ${((Date.now() - t0) / 1000).toFixed(0)} s${timeout ? "  ** AIKAKATKAISU **" : ""}`);
      for (const l of clean.split("\n")) if (/AIKAKATKAISU|AIKARAJA|\[Failed\]/.test(l)) console.log("   " + l.trim().slice(0, 220));
      resolve(fail === "0" && !timeout && pass !== "?");
    });
  });
}

(async () => {
  const groups = one ? ["fast"] : which === "all" ? ["fast", "slow"] : [which];
  let ok = true;
  for (const g of groups) ok = (await run(g)) && ok;
  process.exit(ok ? 0 : 1);
})();
