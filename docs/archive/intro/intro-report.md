**Tila: osittain valmis.** Intro on uusittu elokuvamaiseksi (85,6 s, ei selostusta, yksi sana ruudulla), mutta hyväksymiskriteerit eivät täyty: karkotus ja pudotus (otokset 7–8) eivät vielä lue kuvasta, ja käden lähikuva puuttuu.

1. **Kierroksia:** 2 (+ yksi hylätty kokeilu 2b, palautettu). Paras: `3e51c84` (haara `intro-cinematic`, ei yhdistetty mainiin).
2. **Tehtiin:** otoslista `docs/archive/intro/intro-shotlist.md`; alkuosa 70 s (hiillos, siluettitanssi, vastasyntyneen kasvot, rinki, varjoteatteri + "Kirottu", päällikön silmät, reuna, pudotus, vesi luiden keskellä, herääminen, nousu); synteettiset äänet (rummut, laulu, kuiskaus, tuuli, veden alla, isku); lyhennetty vanha herätys perään; leiri oikeilla Meshy-malleilla.
3. **Arvioija (2. kierros, vain kuvat):** parhaat: varjoteatteri 4/5, hiillos 3/5. Huonoimmat 1/5: karkotus (ei kuilun reunaa, oranssi kiekko = auringonlasku, sylinteri), pudotus (liian tumma, laatikko), käden lähikuva puuttuu, heräämisen kasvot ja rigi vääristyneet. Lisäksi tasainen täytevalo siluettiotoksissa ja tyylisekoitus.
4. **Avoimet:** otokset 7–8 uusiksi (profiilinäkymä reunasta, kallioseinät, kapeneva aukko), otos 3 (kasvokuva käden tilalla), otos 10 (silmät, rigi), nousun loppu tummuu; **ääniä ei ole kuultu** (generoitu ja ajettu virheittä, mutta luonne ja tasapaino tarkistettava korvalla); uinti ohjattuna jätetty pois (vaatisi vesifysiikkaa pelilogiikkaan: nousu on automaattinen).
5. **Kuvat:** `docs/intro-shots/` (6 parasta otosjärjestyksessä); edistymisloki `docs/archive/intro/intro-progress.md`.
6. **Käynnistys Testaa-tilassa (ei koske Pelaa-tallennuksiin):** `godot --path . debug/play/play_intro.tscn` (uusi maailma, autosave pois, koko intro ääniä myöten; ohitus: pidä näppäintä). Kuvat otoksista: `godot --path . debug/shots/prologue_shots.tscn -- debug/output/prologue/x 6,14,29` + `python debug/shots/prologue_montage.py x`. Kesto- ja virhemittaus: `debug/runs/intro_run.tscn -- full 3`.

**Testit (koko sarja, testikopio, commit `3e51c84`, kesto noin 35 min):** fast 144/144; slow 5 hylättyä; audit 12/13.
- Slow: (a) `test_first_evolution_timing`: ensimmäinen evoluutio 32–45 min vs. tavoite 6–14 min (testin ikkuna on vanhentunut 24.11. hidastuksen jälkeen, ei liity introon); (b) myrkytys-, lepo- ja lajitoveritestit hylkäytyivät rinnakkaisajossa (myrkkytesti meni yksin läpi 24.11.; todennäköisesti kuorma, uusinta yksitellen tekemättä); (c) yksi jumi-aikakatkaisu.
- Audit: r6 `proppilöydöksiä` 102 (ulkoalueen Kekäleen leirin uudet rakennelmat 25.11. ovat todennäköisin syy: päällekkäisyys tai upotus; tarkistettava `node tools/run_tests.js audit` ja `data/prop_rules.json`). Ei liity tämän yön intro-muutoksiin.
- Introtestit (7/7) ja ulkoalue (9/9) menivät läpi erikseen.

