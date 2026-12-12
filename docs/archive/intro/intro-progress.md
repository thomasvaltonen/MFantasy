# Intron edistymisloki (haara intro-cinematic)

Lue tämä ennen jokaista kierrosta. Otoslista: `docs/archive/intro/intro-shotlist.md`. Kuvat: `debug/output/prologue/` (ei gitissä), parhaat `docs/intro-shots/`.

## Työkalut
- Kuvat: `godot --path . --resolution 1280x720 debug/shots/prologue_shots.tscn -- debug/output/prologue/<etuliite> 1.5,6,9,...` (ajat sekunteina; hiljainen), sitten `python debug/shots/prologue_montage.py <etuliite>` (kontaktiarkit).
  Aja komento aina `timeout 280`:llä: jos koodivirhe estää käynnistymisen, työkalu jää roikkumaan.
- Koko intro ikkunallisena ja ääniä myöten: `debug/play/play_intro.tscn` (käsin), mittaus `debug/runs/intro_run.tscn -- full 3` (kesto, virheet).
- Äänet: `python tools/audio/gen_intro_audio.py` (kirjoittaa `assets/audio/intro/`), sitten `--import`.

## Rakenne
- `ui/intro_prologue.gd`: 70 s, kaikki ajan funktio `_update(t)`; otokset `SHOTS`; äänet `_build_cues()`; ruututeksti `data/intro.json` (vain "Kirottu").
- `ui/intro.gd`: alkuosan jälkeen herätys jatkuu hetkestä `SEAM_T` (32 s, ~14 s) valkoisesta häivytyksestä; kokonaiskesto ~85 s.
- Leiri: `Outdoor._site_ember_camp` (`FlatOutdoor` intron tasaiselle näyttämölle).

## Kierrokset
### Kierros 1 (commit 0a2903d)
Muutokset: 11 otosta (siluetit, kasvo, rinki, varjoteatteri, päällikkö, reuna, pudotus, vesi, herääminen, nousu), synteettiset äänet, lyhennetty herätys (alkuosa 70 s + 14 s = 85,6 s mitattu).
Arvioijan (kuvat + otoslista) löydökset: karkotus ei välity (reunaa/kuilua ei näy, vain oranssi kiekko), pudotus kuin avaruudessa (ei seinää), vastasyntynyt ei näytä vauvalta, sininen neonhehku, kasvot otoksessa 10 epäselvät, "Kirottu" ilmoitusnauhassa, sauva irti kädestä, nousu: valoisuus väärin päin, 1.5 s otos tukkeja ja hehkupallo. Hyvää: varjoteatteri (4/5).
Suunta kierrokselle 2: reunan sivukuva (kuilu ja tähdet näkyviin), pudotukseen kalliosein ja lämmin aukko, pienempi vauva ja viileä sävy ilman hehkua, sauva käteen luusta, elokuvallinen teksti ilman nauhaa, nousun valo kohti pintaa.

### Kierros 2 (commit alla)
Muutokset: sauva kiinnitetty shamaanin käteen (luusta), teksti ilman ilmoitusnauhaa (iso ääriviivoitettu otsikko), pienempi vauva ja viileä sävy ilman neonhehkua, kasvolisävalo otoksessa 3, nousun ajoitus pintaan asti (T_SURFACE), liekit syttyvät vasta 3,6 s.
Kokeiltu ja hylätty: reunan yläkuva ja kallioseinä pudotuksessa (kierros 2b): kuva oli huonompi (lattia täytti ruudun, seinä muistutti pilveä), joten otokset 7–8 palautettiin kierroksen 1 versioon (vertailu: commit 0a2903d).
Arvioijan 2. löydökset (kuvat): otokset 5 (4/5) ja 1 (3/5) toimivat; otokset 7 ja 8 (1/5): karkotus ja pudotus eivät lue (ei kuilun reunaa profiilissa, oranssi kiekko = auringonlasku, sylinteri, 41,3 s laatikko, 44,5 s liian tumma); otokset 2–4 ja 6: liian tasainen valaistus (siluetit eivät tule esiin stilleissä), otos 3 ei näytä kättä, otos 10: kasvot ja rigi vääristyneet, silmät eivät aukea näkyvästi; nousun lopussa kuva tummuu; tyylisekoitus (leiriproput vs. low-poly goblinit vs. varjoteatteri).
### Avoimet ongelmat (kriteerit eivät täyty)
1. Otokset 7–8 (karkotus ja pudotus) uudelleen: profiilinäkymä reunasta (vauva ja kädet siluettina kylmää taivasta vasten), oikeat kalliomuodot, kapeneva lämmin aukko. Vaatii joko kalliorekvisiittaa tai erillisen kuilusetin.
2. Otos 3: oikea käden lähikuva (luukiinnitys epäonnistui; nyt kasvokuva).
3. Otos 10: silmien aukeaminen ja rigin vääristymät lähikuvassa (matalan polygonimäärän malli kestää huonosti).
4. Siluettiotokset 2 ja 4 stilleinä tasaisemmat kuin liikkeessä; täytevalo pois tarkistettava.
5. Ääniä ei ole kuultu (vain syntetisoitu ja ajettu virheittä); tasapaino ja rummun/laulun luonne tarkistettava korvalla.

### Kierros 3
Muutokset: kuilun reunalle oma näyttämö (`EX` = 800, kaukana leiristä): kalliolaatta, jonka reuna päättyy kuiluun, vastakkainen seinä ja tähtitaivas; kylmä kuunvalo vain tasolla 4; oranssi kiekko ja sylinterisauva pois; reunan kolmen neljänneksen kamera, vauva isommaksi ja viileä valo seuraa sitä; pudotus kulkee kallioseinää pitkin kameran ollessa alhaalla sivulla.
Arvioitu omin silmin (ei vielä erillistä arvioijaa): reuna ja kuilu lukevat nyt, pudotus lukee; reunan lattia on yhä tasaisen sininen eikä kallionnäköinen, kalliokappaleet ovat laatikoita, ja "työntö" puuttuu (sauva piilotettu).
Seuraavaksi: otos 3 (käsi), otos 10 (silmät), nousun loppu, täytevalot; sitten arvioija.

### Kierros 4–6
Kierros 4: avaus kertoo syntymän (kamera vauvassa, hengitys, ensimmäinen henkäys ja itku). Kierros 5: kapaloitu vauva (Meshy) otoksissa 1–6 ja käsien lähikuva otoksen 3 lopussa (16 s). Kierros 6: kuilun reunan seinä Meshy-kalliokielekkeistä, pystysuunnassa toistuva seinäpylväs pudotuksessa, vauvan valo seuraa putoamista. Luolan sisäänkäynti ja vuori ulkoalueelle (ei introon).
Avoimet: reunan lattia (tasainen sininen), työntö puuttuu, otos 10 silmät, nousun loppu tummuu; arvioija ajamatta kierrosten 4–6 jälkeen. Dialogi aloitettu: tekstitason ideointi kohtauksista käyttäjän kanssa (ks. keskustelu).

