# Intron uudet assetit ja lisenssit (kierrokset, branch intro-cinematic)

Täydennys päälistaan `assets/CREDITS.md` (sinne on kirjattu sama rivi).

| Asset | Lähde | Lisenssi |
|---|---|---|
| `assets/audio/intro/*.wav` (rummut, sydämenlyönti, laulu, kuiskaukset, mutina, tuuli, vedenalainen, kuplat, isku, pinnan murtuminen) | Generoitu skriptillä `tools/audio/gen_intro_audio.py` (numpy/scipy, ei ulkoisia näytteitä) | CC0 (oma tuotos) |
| `assets/cemetery/bones_*.glb`, `assets/props/Skull.fbx` (käytetty pohjakohtauksessa) | Olemassa olevat projektin assetit | ks. `assets/CREDITS.md` |
| `assets/intro_meshy/*.glb` (kapaloitu vauva, kädet, 3 kalliokielekettä, luolan sisäänkäynti; tuonti `tools/assets/import_meshy_props.py`) | Meshy AI (käyttäjän generoimat mallit 25.11.2026, lähteet `assets/_source/Meshy_AI/`) | Käyttäjän omistama, tekoälygeneroitu (kuten muut Meshy-mallit, ks. `assets/CREDITS.md`) |
