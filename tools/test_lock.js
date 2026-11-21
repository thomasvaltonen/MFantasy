// Testilukko: koko sarja (all) ja tests/slow/ ajetaan vain yksi kerrallaan koneella (kaikki worktreet jakavat saman lukon).
// Lukko on kansio <git-common-dir>/mfantasy-test.lock, jonka sisällä owner.json {pid, worktree, group, started}. mkdir on atominen.
// Vanhentunut lukko (omistajaprosessia ei ole) vapautetaan automaattisesti; elävän prosessin lukkoa ei koskaan poisteta, vaan odotetaan.
// Lukko vapautetaan lopussa, virheessä, aikarajassa, Ctrl-C:ssä ja SIGTERMissä; `taskkill /F` ohittaa nämä, ja silloin vanhentuneen lukon tunnistus hoitaa asian.
const fs = require("fs");
const path = require("path");
const { execSync } = require("child_process");

const WAIT_MAX_MS = 90 * 60 * 1000;
const POLL_MS = 15000;

function lockDir() {
  const common = execSync("git rev-parse --git-common-dir", { cwd: process.cwd() }).toString().trim();
  return path.join(path.resolve(process.cwd(), common), "mfantasy-test.lock");
}

function alive(pid) {
  try { process.kill(pid, 0); return true; } catch (e) { return e.code === "EPERM"; }
}

function readOwner(dir) {
  try { return JSON.parse(fs.readFileSync(path.join(dir, "owner.json"), "utf8")); } catch (e) { return null; }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Ottaa lukon (odottaa tarvittaessa) ja palauttaa vapautusfunktion.
async function acquire(group) {
  const dir = lockDir();
  const t0 = Date.now();
  let told = 0;
  for (;;) {
    try {
      fs.mkdirSync(dir);
      const owner = { pid: process.pid, worktree: path.basename(process.cwd()), group, started: new Date().toISOString() };
      fs.writeFileSync(path.join(dir, "owner.json"), JSON.stringify(owner));
      let released = false;
      const release = () => {
        if (released) return;
        released = true;
        const o = readOwner(dir);
        if (o === null || o.pid === process.pid) fs.rmSync(dir, { recursive: true, force: true });
      };
      process.on("exit", release);
      for (const sig of ["SIGINT", "SIGTERM", "SIGBREAK", "SIGHUP"]) process.on(sig, () => { release(); process.exit(130); });
      process.on("uncaughtException", (e) => { console.error(e); release(); process.exit(1); });
      return release;
    } catch (e) {
      if (e.code !== "EEXIST") throw e;
    }
    const o = readOwner(dir);
    if (o === null) {
      // omistajatiedosto puuttuu: lukko on juuri luotu tai jäänyt kesken; vanhentuneeksi vasta 30 s jälkeen
      let age = 0;
      try { age = Date.now() - fs.statSync(dir).mtimeMs; } catch (e2) { continue; }
      if (age > 30000) { fs.rmSync(dir, { recursive: true, force: true }); console.log("Testilukko: omistajaton lukko vapautettu."); continue; }
    } else if (!alive(o.pid)) {
      fs.rmSync(dir, { recursive: true, force: true });
      console.log("Testilukko: vanhentunut lukko (prosessia " + o.pid + " ei ole, " + o.worktree + ", " + o.started + ") vapautettu.");
      continue;
    }
    if (Date.now() - t0 > WAIT_MAX_MS) {
      console.error("Testilukko: odotus yli 90 min, omistaja " + JSON.stringify(o) + ". Lukkoa ei poisteta; kysy käyttäjältä.");
      process.exit(2);
    }
    if (Date.now() - told > 60000) {
      told = Date.now();
      console.log("Testilukko: odotetaan, koko sarjaa ajaa " + (o ? o.worktree + " (" + o.group + ", alkoi " + o.started + ")" : "?") + " ...");
    }
    await sleep(POLL_MS);
  }
}

module.exports = { acquire, lockDir };
