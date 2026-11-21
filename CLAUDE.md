# Goblin-evoluutiopeli (CLAUDE.md)

Päivitetty 18.11.2026. Tämä tiedosto latautuu jokaisen session alussa ja on pelin arkkitehtuuri- ja suunnitteluohje.
Sisällön säännöt: `data/CLAUDE.md`. Päätösloki: `docs/decisions.md`. **Järjestelmäkuvaukset (visio, pelijärjestelmät kohta 5, tekninen arkkitehtuuri kohta 6, live-testaus kohta 7): `docs/systems.md`.** Ideapankki: `docs/ideas.md`. Vanha täysversio: `docs/archive/CLAUDE_2026-11-17.md`.

## 1. Ohje agentille

Käyttäjä on pelaaja ja live-testaaja, ei sisällön suunnittelija.

**Spoilerisääntö (tärkein sääntö).** Käyttäjä ei halua tietää pelin sisältöä etukäteen. **Tämä tiedosto on käyttäjälle näkyvä:** hän lukee sen ja kopioi sen claude.ai-projektiin. Siksi:
- Tähän tiedostoon, docs/decisions.md:hen, commit-viesteihin, README:hen tai chat-raportteihin ei kirjoiteta yhtään evoluution, taidon, vihollisen, esineen, ryhmittymän, alueen, hahmon, juonenkäänteen tai salaisuuden nimeä, kuvausta tai sijaintia. Käytä järjestelmätason kuvauksia ja lukumääriä ("6 aluetta", "3. tason muodot toteutettu").
- Agentti kirjoittaa kaiken sisällön datatiedostoihin kansiossa `data/`. Käyttäjä ei avaa sitä.
- Sisältöpäätöksen kysymys muotoillaan niin, ettei se paljasta mitään ("tuntuiko alkuvaihe liian hitaalta?").

**Pysyvä sääntö (testit):** työn aikana ajetaan vain korjaukseen liittyvät testit (`node tools/run_tests.js fast <tiedosto.gd>`) ja nopea ryhmä (`node tools/run_tests.js fast`). Koko sarja (`node tools/run_tests.js all`, kesto noin 30 min) ajetaan kerran jonon lopussa ennen vientiä ja pushia, ei jokaisen tehtävän jälkeen; käynnistä se taustalle heti, kun jono on tehty, ja jatka seuraavaa tehtävää samalla. Tarkista tulos ennen vientiä; jos sitä ei ehditä ajaa, se sanotaan raportin ensimmäisenä asiana. Raportoi myös sarjan kesto. Testit on jaettu kansioihin `tests/fast/` (ei lataa maailmaa) ja `tests/slow/` (lataa maailman, aluetta tai testimaailman); ajajalla on ryhmäkohtainen aikaraja (fast 10 min, slow 45 min), yksittäisellä testillä 120 s valvoja (`tests/pre_run.gd`, `TEST_LIMIT_S`) ja jumivalvonta, ja se tulostaa kolme hitainta tiedostoa. Uusi testi sijoitetaan kansioon sen mukaan, lataako se maailman. Taustalämmityksen stressitestistä (`tests/slow/test_warm_stress.gd`) ajetaan tavallisessa ajossa lyhyt versio; raskas versio (`node tools/run_tests.js slow test_warm_stress.gd --heavy`) ajetaan erikseen aina, kun taustalämmitystä tai luolan välimuistia (`world/cave_world.gd`, `world/world.gd`) muutetaan.

**Rutiinit ilman lupaa:** commit, liittyvät testit muutosten välissä, koko sarja, vienti ja push lopuksi. Pysähdy vain, jos tarvitset assetin, päätöksen tai pelitestin.

**Kuvatarkistus:** jokaisen visuaalisen tai sijoittelumuutoksen jälkeen ota kuvat muuttuneista kohdista pelaajan kuvakulmasta (`debug/style_slice.tscn`, `debug/space_shots.tscn`) ja tarkista ne itse (leijuminen, leikkautuminen, tyyliopas); korjaa ennen raportointia ja kerro, mitä tarkistit. F8-raportista avaa kohta (`debug/bug_open.tscn`) ja ota omat kuvasi ennen korjausta.

**Bugiraportit (F8).** Jokaisella raportilla (`report.json`, kentät `status` ja `summary`) on tila: *Avoin*, *Korjattu, tarkistettu* (todennettu testillä tai kuvalla), *Korjattu, tarkistamatta pelissä* (korjattu koodissa, ei vielä viety) tai *Odottaa vahvistusta* (käyttäjän pitää katsoa itse). Tila *Odottaa vahvistusta* annetaan vasta viennin jälkeen (`build/Goblin.exe` päivitetty); raportin ensimmäisellä rivillä kerrotaan aina, onko `build/Goblin.exe` viety ja mihin aikaan. Kun korjaat bugin, merkitse tila raporttiin (`debug/bug_mark.tscn -- <kansio> <tila> "<tiivistelmä>"`) ja kirjoita 1–2 lauseen tiivistelmä ratkaisusta. Merkintä poistetaan vasta, kun käyttäjä on vahvistanut korjauksen tai kun se on ollut tilassa "Korjattu, tarkistettu" vähintään yhden viennin yli; "tarkistamatta pelissä" -merkintöjä agentti ei poista itse. Kun avaat bugikansion (`debug/bug_list.tscn` näyttää tilat), siivoa ensin poistettavat merkinnät ja käsittele sitten avoimet. Raportissa luetellaan lyhyesti, mitkä bugit odottavat käyttäjän vahvistusta.

**UI-tekstien pohjat.** Jokaisella tekstillä, jonka pelaajan pitää lukea, on oma pohjansa. Valikot ja ikkunat käyttävät täyttä pergamenttipaneelia (`ui/ornate_panel.gd`); lyhyet ilmoitukset (järjestelmäviestit, kehotteet, vihjeet, tekstitykset) kevyttä, tummaa ja puoliläpinäkyvää nauhaa (`ui/band_label.gd`, `BandLabel`), joka ei peitä peliä. Uusi UI-teksti ilman pohjaa on virhe. Pelaajavalikon otsikkolaatikossa ovat nimi, taso ja taitopisteet; F ilman kohdetta ei avaa ikkunaa (vain hiljainen ääni); maailmojen nimeäminen tapahtuu Pelaa-valikon laatikossa paikallaan (`ui/world_row.gd`).

**Uudet asiat tehdään ensin aloitusalueelle**, ja muille alueille ne viedään vasta käyttäjän hyväksynnän jälkeen.

**Työtapa.** Yksi asia kerrallaan. Jokaisen työvaiheen lopussa pelin on oltava pelattava. Testaa itse (import + testit) ennen kuin pyydät käyttäjää pelaamaan, äläkä luovuta versiota, jos lokissa on virheitä.
**Ristiriitasääntö.** Pelituntuman osalta käyttäjän palaute voittaa suunnitelman. Arkkitehtuurin osalta suunnitelma voittaa palautteen.

**Agentin rajoitus.** Agentti ei näe pelin ikkunaa (vain debug-kuvakaappaustyökalut). Kameran tuntuma, animaatiot, valaistus, varusteiden istuvuus ja hauskuus varmistetaan vain käyttäjän testauksella. Kerro aina, mitä et pystynyt tarkistamaan.

**Raportointi.** Muutokset järjestelmätasolla ("lisätty 3 aluetta"). Vaiheen lopussa kerro, mitä järjestelmää testataan ja kuinka kauan siihen menee, kertomatta mitä pelistä löytyy.

## 2. Ylläpitosääntö (pakollinen)

Jokainen commit, joka muuttaa järjestelmää, päivittää samassa commitissa tämän tiedoston **Nykytila**- ja **Avoimet tehtävät** -osiot. Jos se muuttaa suunnitelmaa, korjaa suunnitelman teksti suoraan oikeaan kohtaan ja lisää rivi tiedostoon `docs/decisions.md`. Älä koskaan lisää muutoksia tiedoston alkuun erillisinä "Päivitys"- tai "Suunnanmuutos"-kappaleina. Ennen kuin palautat poistetun ominaisuuden, lue päätösloki. Pidä tämä tiedosto alle noin 300 rivissä.

## 3. Komennot

Godot 4.7.2 (tavallinen, ei .NET; GUT 9.6.1 kansiossa `addons/gut`). Windowsilla komennot toimivat sellaisinaan kääreen `tools/godot.cmd` kautta (se kutsuu winget-asennettua `Godot_v4.7.2-stable_win64_console.exe`:ä). Git Bashista: `cmd //c "tools\\godot.cmd ..."`.

```
tools\godot.cmd --headless --path . --import                                        # tuonti
node tools/run_tests.js all                                                         # kaikki testit (fast + slow, aikarajat); tai fast / slow
tools\godot.cmd --headless --path . -s addons/gut/gut_cmdln.gd -gexit -gdir=res://tests/fast   # yksi ryhmä suoraan
tools\godot.cmd --headless --path . -s addons/gut/gut_cmdln.gd -gexit -gselect=test_region_layout.gd   # yksi tiedosto
python tools/import_generated.py [nimi]                                           # tekoälymallien tuonti: assets/generated glb models/ (+ <nimi>.txt: mikä, työkalu, ihmismäinen kyllä/ei) -> Blender-käsittely -> assets/generated/, data/generated.json
node tools/gen_regions.js                                                          # alueiden luolat -> data/regions.json
tools\godot.cmd --headless --path . -s tools/bake_sites.gd                         # leipoo pesäalustojen ja aarrehuoneiden lattiakorkeudet (aja aina gen_regions.js:n jälkeen)
tools\godot.cmd --path . debug/ui_options.tscn                                    # UI-tyylivaihtoehtojen kuvat -> debug/ui_options/
tools\godot.cmd --headless --path . debug/bot_run.tscn -- 100 1                    # taistelu-/evoluutiobotti (kierrokset, siemen)
tools\godot.cmd --headless --path . debug/eco_run.tscn -- 500 7                    # ekosysteemin tasapaino (tunnit, siemen)
tools\godot.cmd --path . --export-release "Windows" build/Goblin.exe               # Windows-vienti
```
Testitiedostojen nimen on oltava `test_*.gd`. Koko testisarja kestää useita minuutteja (maailmoja ladataan oikeilla alueilla). Autoloadit eivät ole käytössä pelkillä `-s`-skripteillä. Peli käynnistetään ikkunallisella exellä (sama nimi ilman `_console`) komennolla `--path .`.

## 4. Visio (yhteenveto; täysi kuvaus `docs/systems.md`)
Semirealistinen 3D-toimintaroolipeli, jossa heikoin goblin kasvaa selviytymisen, toiston ja evoluutiovalintojen kautta; pysyvä maailma, lepo tallennuksena (kuolema palauttaa viimeiseen lepopaikkaan), ryhmittymät, tarina ja dialogi (vain kommunikoivilla lajeilla). Tyylitelty yhtenäinen ulkoasu (`docs/style.md`). Läpipeluu 4–8 h. Kohdat 5 (pelijärjestelmät), 6 (arkkitehtuuri) ja 7 (live-testaus) ovat `docs/systems.md`:ssä samoilla numeroilla.

## 8. Nykytila (18.11.2026)

Alkuperäiset vaiheet 0–6 on toteutettu ja vaihe 7 osittain; alkuperäinen vaiheistus on arkistossa (`docs/archive/`). Järjestelmätasolla:
- Liikkuva goblin, taistelu, väistö, hiiviskely, tila-automaatilla ja navigoinnilla toimivat viholliset (13 lajia), kolme kokoluokkaa: tavalliset, suuret ja jättiläiset (ei aluepomoja).
- Taso, osaaminen, 38 taitoa (4 piilotettua, 4 yhdistymistä), Arviointi, järjestelmäviestit, HUD, tallennus ja autosave.
- Evoluutio: ehtokieli, evoluutioruutu, 10 muotoa 4 tasolla (tasot 0–3), 1 data-merkitty piilotettu haara; nälkä, syöminen, esineet, varustejärjestelmä (5 paikkaa, näkyvät hahmolla, ikonit, arkut/loot-ikkuna).
- Pysyvä maailma: 6 aluetta, tunnelinpäätiin perustuvat siirtymät (3 portitettua), `WorldState`, alueiden lataus ja taustalämmitys, kartta, pesät/reviirit/rutiinit/populaatiot, abstrakti simulaatio, kuolema palauttaa viimeiseen lepopaikkaan (lepo on tallennus; sukupolvijärjestelmä poistettu 18.11.2026), 4 ryhmittymää (suhteet, maine, lahjat, uhkailu, ryöstöt).
- Rakennetut kohteet: aloitusalueella 2 ja naapurialueella 1 harvinainen pesä; jokainen pesä on asukkaan elämäntavan jälki ja oma luokkansa (`world/dens/`, yhteistä vain koti-ankkuri; periaate decisions.md, testi `tests/slow/test_dens.gd`), muilla alueilla vanhat alustapesät; 8 aarrehuonetta (arkut vain niissä), kiinteät asukasreitit, harvat kristallit ja pelaajan heikko valo; UI: nahka ja pergamentti -teema (`ui/rpg_theme.tres`).
- Naapurialue (aloitusalueen suora naapuri, r2) laajennettu aloitusalueen mallilla: tyylitelty luolashaderi ja oma geologia (ei valokuvatekstuureja), pehmeämpi kohina, 5 uniikkia tilaa (8-kerroksinen määrittely, `data/spaces.json` r2; pääpiirteet eivät toistu aloitusalueelta), 1 pesä (oma muoto), 4 pesätöntä kulkijaa, ilmavirta tiloittain; rajan siirtymä (geologia, ääni, valo vaihtuvat vähitellen 30 m vyöhykkeellä, `Region._setup_blends`). Muita alueita ei ole viety.
- Maamerkit: leirit, kivet ja 2 patsasmallia (GLB, törmäys, F tutkii).
- Ulkoalue: maasto, päivänvalo, metsä, ruoho ja 5 talon kylä (`world/outdoor.gd`); Tekijät-ruutu lukee erillistä pelin tekijäluetteloa (`assets/CREDITS_GAME.md`).
- UI: aloitusnäyttö, intro (taustalämmitys), taukovalikko, hahmovalikko, asetukset, äänet (CC0), asentokerros, Windows-vienti (`build/Goblin.exe`, päivitetty 17.11.2026; vie komennolla `--export-release "Windows" build/Goblin.exe` suoraan konsoli-exellä, ei `cmd //c`-kääreen kautta, jolloin lainausmerkit katoavat).
- Äänet: tiedostot nimetty `<tunnus>_<n>_<lisenssi>` (`assets/audio/sfx/`, `assets/audio/mood/`; variaatiot kuuluvat samaan tunnukseen, automaattinen lataus `Sfx`), tapahtumakytkennät datassa (`data/audio.json`: tunnelmat alueittain, askelpinnat, lajien äänet, hengitys, pisarat, nuotio); jokainen tiedosto kirjattu CREDITS.md:hen (`tests/test_audio.gd`). Yksi ⚠️-ääni (ei-kaupallinen nuotioääni) vaihdetaan ennen julkaisua.
- F8-bugiraportti ja avaustyökalu (ks. kohta 7). Vesialtaat ovat loivareunaisia SDF-painaumia (`cave.basins`, syvyys enintään 1 m).
- Tekoälymallit: tuontiputki (`tools/import_generated.py`, `tools/blender_process.py`; kevennys polygonibudjettiin, tekstuurit, matta materiaali, origo pohjaan, proseduraalinen rigi ja liike ei-ihmismäisille, ihmismäisille Mixamo-valmistelu; tila `data/generated.json`, kirjaus CREDITS.md), 2 mallia valmiina ja käytössä; testi `tests/fast/test_generated.gd`, testimaailman asema 14.
- Koko näyttö: oletuksena päällä, F11 ja valintaruutu asetuksissa (`core/settings.gd`, tallentuu).
- Pelikamera (lähellä, matalalla, skaalautuu koon mukaan) ja uusi herätysintro (46 s, kameran reitti testattu).
- Pelaaja saaliina: nälkä/kylläisyys, haju-, ääni- ja jälkimetsästys, reviirin raja ilman vilkuilua, pimeän näkökantaman alaraja; takaa-ajomittaus (aloitusalue, 10 min): ennen 97 jaksoa mediaani 0,0 s, jälkeen 16 jaksoa mediaani 15,7 s.
- Ei tasoskaalausta: lajiarvot kiinteät, vaikeus jakautuu lajien ekologisella jakaumalla alueittain, reaktio on jatkuva ja tilastoihin sidottu (`Ecology.caution`), harvinaiset yksilöt erottuvat ulkonäöltä, aloitusalueen liian vahvat olennot täyttävät kolme ehtoa (testit `test_no_scaling`, `test_strong_creatures`).
- Ei aluepomoja: kaksi kokoluokkaa ekologiassa: jättiläisiä vain muutama koko luolassa (omassa elintilassaan, kätkö, voitto kun kaikki kaadettu) ja suuria (tavallisia vahvempia, oma elintila tai pesä, epätasaisesti alueilla; testi `tests/slow/test_strong_creatures.gd`); pomopalkki, areenat ja `guardian` poistettu.
- Liikenopeudet: peruskävely 2,6 ja juoksu 4,6 m/s, juoksu lyhyt kestävyyspurske (lukkiutuu väsyneenä), saalistajat peruskävelyä nopeampia, lisänopeus evoluutioista (testi `tests/fast/test_chase_balance.gd`).
- Taistelun hinta ja välttely: väistö ansaittava, lepo ja yllätys, takaa-ajon sitkeys syystä, 2 lajietua vastakeinoineen, uhka-arvio Arvioinnissa (ks. 5.6).
- Läsnäolon syy: 8 syytä, 4 simulaatiotapahtumaa, kulkijat pesän ulkopuolella (ks. 5.9).
- Lajikartoitus (`docs/lajikartoitus.md`, agentin oma suunnitelma): vaihe 1 tehty aloitusalueella (pesän kasti ja johtaja, paikallaan seisova suuri kätköllä, laiduntaja, Arvioinnin lisääntymisrivi, siluettierot); muut alueet ja loput kohdat odottavat; sisällön tarkistus pelissä tekemättä.
- F8-bugiraportit: tilamerkinnät (Avoin / Korjattu, tarkistettu / Korjattu, tarkistamatta pelissä) ja tiivistelmä raportissa; kierros 3 korjattu (14 raporttia), 13 odottaa käyttäjän vahvistusta pelissä, 1 avoin (maailmojen nimeäminen).
- UI: lyhyet ilmoitukset kevyellä nauhalla (`BandLabel`), valikot pergamenttipaneelilla; pelaajavalikon otsikkolaatikko; maailmalaatikot paikallanimeämisellä; F ilman kohdetta ei avaa ikkunaa. Kuvista tarkistettu HUD, pelaajavalikko ja maailmalista; intro, loot ja evoluutioruutu tarkistamatta.
- Luolaverkko: kiertosuunta kentän merkistä, pehmennetty kenttä, yhteinen näyteruudukko (r1 noin 18 s), geometriatesti kaikille alueille (`tests/slow/test_cave_mesh.gd`; työkalu `debug/mesh_check.tscn`, kuvat `debug/mesh_shots.tscn`).
- Kaatumisjälki: moottorin kaatumisia (julkaisuversio, c0000005/c0000374) ei ole saatu toistettua; `CrashTrail` (autoload) jättää jäljen (`user://logs/session_trail.json`, `crashes.log`), loki tyhjennetään jatkuvasti, pitkä kävelyajo `debug/soak_run.tscn` (ks. decisions.md 20.11.). Raportoi exen kaatumiset aina (myös omissa ajoissa). **Oletukseen perustuva korjaus (20.11.):** kaatumisen juurisyytä ei löydetty, joten säikeiden jaettu tila poistettiin varmuuden vuoksi (luolan generointi solmuttomassa `CaveGen`issä, rinnakkaisten tehtävien tulokset omissa paikoissaan, säikeille sanakirjakopiot) ja alue vapautetaan siirtymässä `queue_free`:llä; CrashTrail vahvistaa tai kumoaa korjauksen (jos kaatumisia jatkuu, jälki kertoo alueen ja sijainnin).
- Takaa-ajo: jahtaaja kulkee vain navigointiverkon reittiä (3 verkkoa kokoluokittain), jumiosuus mitataan `hunt_run`issa (vanha 39–44 %, uusi 13–23 %); kamera rajataan säteellä kallion sisään menon estämiseksi, kameratestin raja johdetaan geometriasta (decisions.md 20.11.).
- Liike: yhteinen `Enemy._move_to` kulkee verkon reittiä (indeksistä 1; ei verkkoa tai verkon ulkopuolella: suoraan), askelnosto `_step_up`; mittarit `hunt_run`issa: jumiosuus ja pyöriminen syineen (vanha 19,9 % → 6,6 %, decisions.md 20.11.).
- Intro: pelataan pelin omassa maailmassa (`Intro.host`, `World._boot_intro`), alue rakentuu kuvakohtaisesti (`Region.async_build`), siirtymä peliin ilman latausruutua; mittaus `debug/intro_run.tscn` (decisions.md 20.11.).
- Evoluutio: peruuttamaton, vaiheet kaatuminen -> kotelo -> kaivautuminen ulos; vihollisen isku rikkoo kotelon (ei evoluutiota, HP puolet) (decisions.md 20.11.).
- Proppitarkistus: tarkistusryhmä `tests/audit` (upotus, päällekkäisyys, kiinnitys; rajat proppityypeittäin `data/prop_rules.json`), mukana koko sarjassa ennen vientiä ja ajetaan prop- ja sijoittelumuutosten jälkeen (`node tools/run_tests.js audit`, noin 4 min); vanhat alustapesät r3–r6 ovat tunnettuja avoimia.
- Luolan tasot: aloitusalueen kammiot 15 % suuremmat ja korkeammat (`HALL_SCALE`); muut alueet odottavat hyväksyntää.
- Käyttäjän omistamat assettipaketit (`assets/_source/*_owner`, käyttäjä on tarkistanut ne sopiviksi; kaikki käytettävissä, ks. Avoimet tehtävät 000b): käytössä 5 pakettia: rekvisiittakirjaston roolit pesiin ja aarrehuoneisiin (`data/props.json`), aseet aarrehuoneisiin, UI-kitin palkkikuvat HUD:iin (`ui/hud.gd` `_bar_fill`), pieniä kylän esineitä ulkoalueelle (`world/outdoor.gd` `_village_dressing`).
- F8-kierros 6 (21.11.): luolaverkon kärkinormaalit pehmennetty (kulmat; CACHE_VERSION 44), aarrehuoneen portin kehyskivet siirretty ulos portin tieltä; 4 raporttia "Korjattu, tarkistamatta pelissä".
- Testit: 292 testiä (fast 89, slow 203; koko ajo noin 12 min), kaikki läpi (20.11.2026, ajettu ennen vientiä ja pushia); `lore.md` on olemassa mutta lyhyt (9 riviä).

## 9. Avoimet tehtävät (prioriteettijärjestyksessä)
- **000b. Käyttäjän assettipaketit (21.11.):** käyttäjä lisäsi kansioon `assets/_source` paketteja nimellä `*_owner` ja sanoo tarkistaneensa ne; kaikki käytetään. Tehty: pesien leirirekvisiitta, aseet aarrehuoneissa, UI-palkit, kylän esineet. **Tekemättä:** (a) uudet paketit kartoittamatta ja käyttöön ottamatta (ympäristökit arkistoina, jotka pitää purkaa; temppelikit; hirviöaseet; ihmishahmopaketti), (b) UI-kitin paneelit, napit ja vierityspalkit nykyisen teeman tilalle tai rinnalle, (c) kylän talojen rakentaminen Modular Village -kitillä (osien mitat ja ruudukko selvitettävä), (d) aseiden koko ja asento tarkistettava pelissä, (e) hirviöaseet viholliskäyttöön, (f) CREDITS.md:hen rivit uusille paketeille (kaikki CC0 kenneyn ja KayKitin osalta; muut lähteet tarkistettava). Proppitarkistus (audit) läpi 21.11. uusilla rekvisiitoilla.
- **Työjärjestys (20.11.):** (1) proppitarkistus ja sen löydösten korjaus, (2) alueiden työ r2–r6 alue kerrallaan (lajikartoitus, pesät, aarrehuoneet, aluekertoimen poisto, jättiläiset ja suuret; vienti jokaisen alueen jälkeen), (3) luolan tasojen suurentaminen ja saumakohtien uudelleentarkistus, (4) vasta sitten avoimet F8-bugit (montussa seisovat viholliset, arkun upotus; kulmien normaalit ja portin kehyskivet korjattu 21.11., odottavat pelitarkistusta).
- **Lajikartoitus:** vaihe 1 (aloitusalue) ja vaihe 2 (naapurialue r2: pesän johtaja, laiduntava suuri, kitin aarrehuoneet, jättiläisen siirto) tehty ja pelitestaamatta; r3–r6: datatason osa tehty (kitin aarrehuoneet, pysyvättömät kulkijat, ulkoalueen lajit); jäljellä uudet pesämuodot ja kätkövartijat r3–r6:lle (vaativat oman tilarakenteen ja pesäluokat).
**Pelin kaari (docs/systems.md 5.12): I luolasta selviytyminen (nyt), II ulkomaailma ja ihmiset, III paluu luolaan ja jättiläisten kaataminen.**
- **Näytös I (toteutettu osittain):** evoluutio lepohetkenä, kuolema palauttaa lepopaikkaan (tehty); **seuraavaksi:** (a) pelottavuus: pelkkä vaarallisuus (muutama osuma tappaa, vihollinen kuuluu ennen näkyä, isot liikkuvat uhkaavasti ja nopeasti, ääni ja pimeys) ja pomojen läsnäolo jo luolassa kuuluvina ja näkyvinä jälkinä; (b) raskas syöminen (kesto, rauhallinen paikka, saaliin kantaminen ja raahaaminen, ääni ja jälki, syödyn lajin vaikutus taitoihin ja evoluutioehtoihin); (c) outoja ja yllättäviä taitoja (arvo selviää myöhemmin); (d) tutkimuksen palkinnot tasaisin välein (tieto, esineet, oikotiet, historia, salaisuudet).
- **Näytös II:** ulkoalue, kylä ja ihmiset, dialogi (kohta 1 alla), ryhmittymien suhtautuminen muotoon.
- **Näytös III:** paluu luolaan uusin reitein ja oikoteinä, jättiläisten kaataminen (kaikki luolan jättiläiset) on loppukaaren tavoite ja voitto.
000. **Assettien tyyliluokitus tehty (CREDITS.md, Tyyliluokitus):** testialueelle ei otettu uusia assetteja. Avoimet: arvioi pelissä, sopiiko goblinin tekstuuri tyyliin (muuten uudelleenvärjäys tai korvaaja; mallia ei poisteta ilman korvaajaa), ja tummennetaanko Medieval-laastiseinien vaalea sävy. Muiden alueiden assettivalinnat tehdään tyylin viennin yhteydessä.
00. **Tyylisuunnan jatko:** tyyli on hyväksytty aloitusalueella (r1; kuvat `debug/style_slice/`, `debug/space_shots.tscn`). Muille alueille (r3–r6) vienti odottaa aloitusalueen ja naapurialueen (r2) hyväksyntää; sen jälkeen: `cave.look` ja pehmeämpi `cave.noise` kullekin alueelle (alueen geologia sävyinä), tilat (`spaces.json`) ja pesät (kammiot, habitat) samalla tavalla, ulkomaailman paletti ja valaistus, käyttämättömien realististen tekstuurien (`assets/rock/`: Rock030, Gravel021, dark_rock_02, aerial_grass_rock, coast_sand_01; kirjaa CREDITS.md:hen) ja vanhan `cave_rock.gdshader`:n poisto. SDFGI:n harkinta suorituskyvyn mukaan on auki.
0. **UI-tyylin viimeistely:** teema on käytössä HUD:ssa ja hahmovalikossa (tarkistettu kuvista); aloitusnäyttö, intro, evoluutioruutu, taukovalikko, loot-ikkuna, kartta ja kuolemaruutu käyttävät teemaa mutta niiden ulkoasua ei ole tarkistettu kuvista. Pelissä ei vielä tarkistettu: tekstien luettavuus liikkeessä ja viestilaattojen sijoittelu.
0b. **Aarrehuoneiden lukitus/vartiointi ja pesien yöreitit:** huoneet eivät ole vielä lukittuja tai vartioituja; reitit ovat yksinkertainen pesä-ruokapaikka-kierto.
1. **Tarina ja dialogi (laaja versio, kohta 5.10)**, vaiheittain: (a) dialogijärjestelmä + yksi hahmo (`data/dialogue.json`, `Events`-signaalit, dialogi-UI, ehdot/seuraukset ehtokielellä), (b) pääjuonen runko ja `lore.md`:n laajennus, (c) loput avainhahmot vain kommunikoiville lajeille (ei kaikille ryhmittymille). Pelattavuus säilyy joka vaiheessa.
2. **Lisenssiauditointi:** päivitä `assets/CREDITS.md` luokituksella ✅/⚠️/❓ ja kirjaa tekoälymallien kohta. Selvitä ⚠️/❓-assettien lähteet ennen julkaisua.
3. **Evoluutiopuun ja ryhmittymien tarkistus:** puun muotomäärä (10) ylittää alkuperäisen 6–8:n tavoitteen; päätä pidetäänkö se. Tarkista, onko jokin haara tai ryhmittymämekaniikka riippuvainen poistetusta seuraajamekaniikasta.
4. **Kuoleman jälkeinen paluu lepopaikkaan:** lyhyt siirtymä ja viesti (toiminnallisuus on tehty, ulkoasu ei).
5. **Ohjaintuki** (pelaaminen, valikot, aloitusnäyttö); nyt vain intron ohitus tunnistaa ohjaimen.
6. **Tasapainotus:** bottiajo ja ensimmäisen evoluution ajoitus (8–12 min) palautteen perusteella; tarkista `balance.json`:n kattavuus.
7. **Taitomäärä ja piilotetut:** 38 taitoa, joista 4 piilotettua (tavoite noin kolmasosa) — lisää piilotettuja tai päätä muuttaa tavoitetta.
8. **Ryhmittymiä 4 → 4–6** ja ulkomaailman sisällön laajentaminen (pääjuonen yhteydessä); alueita 6 (tavoite 6–10).
9. **F9-debugtila** (F8-bugiraportti on toteutettu) tai poista maininta, jos ei tarvita.
10. **Pelin nimi:** ehdota 3–5 vaihtoehtoa käyttäjälle; aloitusnäytön logo.
11. **Varusteiden istuvuus, luolien tuntuma, kartan selkeys:** vaativat käyttäjän testauksen.
12. **Torni-alueen ylin sali (yritetty, ei onnistunut):** kulkuyhteystesti (`tests/test_connectivity.gd`) ohittaa tornialueen ylimmän salin (y>24). Yritetyt korjaukset: spiraaliramppien ja kehien leventäminen (säde 3,5), ramppia tukkineen rengaskammion poisto. Navigointiverkko ei silti yhdisty alatasolta ylös; syy on selvittämättä (todennäköisesti ramppien ja kehien liitoskohtien lattiat tai kohinan kaventamat putket). Seuraava askel: tarkista ramppien navigointi paloittain (reittikyselyt ramppipisteisiin) tai korvaa spiraali suoralla leveällä rampilla. Myös r2:n kaksi sivukammiota ovat poissa asutuksesta (eivät ole `areas`-listalla), koska niiden sisäänkäynti ei yhdisty verkkoon.
13. **Ulkoalue ja kylä:** kylässä ei ole vielä asukkaita eikä sisätiloja (talot ovat umpinaisia ulkoa katsottuina, ovi auki); lisää asukkaat ja dialogi (liittyy kohtaan 1). Ulkoalueen suorituskyky ja ulkoasu vaativat käyttäjän testauksen.
14. **Viimeistely:** Windows-vienti uusilla muutoksilla, ääniasetukset, jäljelle jääneiden käyttämättömien assettien siivous (laattasetit; ks. CREDITS.md).
15. **Dokumentaation hygienia:** pidä CLAUDE.md ajan tasalla ylläpitosäännön mukaan; claude.ai-projektin kopio päivitetään käsin.
