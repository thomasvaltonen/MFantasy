# Päätösloki

Uusin päätös ylimpänä. Muoto: päivämäärä, otsikko, Päätös, Syy, Vaikutus. Järjestelmätasoa; ei sisältönimiä (ks. spoilerisääntö CLAUDE.md:ssä).

## 2026-11-20 – Taustalämmityksen jumin juurisyy, testimaailma kerran tiedostoa kohden, CLAUDE.md lyhennetty
Juurisyy: luolan välimuistitiedosto kirjoitettiin suoraan lopulliselle polulle, ja `is_cached` palautti tosi heti kun tiedosto syntyi. Kun taustalämmitys (sama säie kuin siirtymissä) vielä kirjoitti tiedostoa, pääsäie (siirtymä tai testi) luki vajaan tiedoston ("buff.size() != len"), sai rikkinäisen tai tyhjän luolan ja jäi jumiin. Korjaus: kirjoitus väliaikaiseen tiedostoon ja atominen uudelleennimeäminen, polkukohtainen lukko (sama luola ei synny kahteen kertaan, lukija odottaa kirjoittajaa), rikkinäinen välimuisti poistetaan. Taustalämmitys on takaisin testeissä, ja stressitesti (`tests/slow/test_warm_stress.gd`) lukee välimuistia kirjoituksen aikana ja ajaa siirtymiä lämmityksen kanssa; korjausta ennen se toisti jumin. Testien nopeutus: maailma rakennetaan kerran tiedostoa kohden niissä tiedostoissa, jotka eivät muuta sitä pysyvästi. CLAUDE.md lyhennettiin alle kolmannekseen: visio, pelijärjestelmät, arkkitehtuuri ja live-testaus siirrettiin sellaisenaan tiedostoon `docs/systems.md`. Pysyvät säännöt: rutiinit ilman lupaa (commit, testit, koko sarja, vienti, push), kuvatarkistus visuaalisten muutosten jälkeen, uudet asiat ensin aloitusalueelle.

## 2026-11-19 – Aarrehuone luolakitistä (aloitusalue)
Päätös: aloitusalueen aarrehuoneet (2) rakennetaan Kenneyn luolastokitin paloista (`assets/Models/GLB format`: room-small ja variaatio, template-wall, gate, gate-metal-bars) tyylillä `cave` (`world/treasure_room.gd` `_ready_cave`): kolme aukkoa tukitaan (yksi ritiläportilla), oven puolella avoin kaari, kallio maalataan alueen `cave.look`-shaderilla ja metalli tyylioppaan materiaalilla (Stylize), katto ja kaiverrus ovat SDF:n kalliota. Arkku Chest_Closed / Chest_Ingots (avattuna Chest_Open; kopioitu `assets/props/`), ympärillä Gold_Ingots, Coin, Crown, Chalice ja vartiotulet. Aiempi huone käytti Medieval Village MegaKit -paloja, Dungeon-assets-paketin arkkua ja kylän laatikoita; kitin palat eivät olleet käytössä. Muiden alueiden huoneet pysyvät ennallaan hyväksyntään asti.

## 2026-11-19 – Pesä on elämäntavan jälki, ei huonetyyppi (poistaa yhteisen tilapohjan)
Periaate: pesä on asukkaan elämäntavan jälki ympäristössä. Jokainen pesä suunnitellaan lajin biologiasta (miten se nukkuu, saalistaa, syö ja lisääntyy), ja siitä johdetaan muoto (huone, kuilu, katto, vesi, halkeamaverkosto, laaja alue ilman keskustaa tai ei kiinteää paikkaa), tapa jolla pelaaja sen huomaa ja kohtaamisen kulku. **Säännöt:** (1) kaksi pesää ei saa jakaa sijoittelusääntöä, sisääntulotapaa eikä kohtaamisen rakennetta; (2) koodissa pesillä on yhteistä vain koti-ankkuri (`Nest`: paikka, asukkaat, kestävyys, vihjeiden ja läsnäolon perusta), ei geometriaa eikä sceneä; jokainen pesämuoto on oma luokkansa (`world/dens/`) ja oma generaattorisääntönsä (`tools/gen_regions.js` -> `DENS`); (3) **testi:** jos asukkaan voi vaihtaa toiseen lajiin ja pesä toimii yhä, se on pohja ja suunnitellaan uudelleen; lajien elämäntapa on datassa (`ecology.json` -> `species.<laji>.bio`) ja pesämuoto vaatii piirteitä (`ecology.json` -> `dens.<muoto>.requires`), testi `tests/slow/test_dens.gd`. Poistettu: yhteinen pesähuone (`world/nest_room.gd`, `nest_rooms`-data, huoneiden generaattori ja kynnysmerkit sekä yhteinen askelkuvio). Vanhoilla alueilla (r3-r6) on yhä vanhat alustapesät (`Nest`-oletus), ja ne uusitaan alue kerrallaan hyväksynnän jälkeen. Pesien sisältöä ei kuvata käyttäjälle.

## 2026-11-19 – Liikenopeuksien tasapaino: juoksu lyhyt purske, pako vaatii edun
Päätös: pelaajan kävely 3,2 -> 2,6 m/s ja juoksu 5,6 -> 4,6 m/s; juoksu on kestävyyteen sidottu purske (kulutus 7 -> 16/s, ~3 s; kestävyyden palautuminen 16 -> 10/s ja viive 0,9 -> 1,5 s; kestävyyden loppuessa juoksu lukkiutuu, kunnes 40 % on palautunut). Nopeustilasto ei enää kasva tasoilla (kasvu 0,3 -> 0) vaan lisänopeus tulee evoluutioista ja taidoista (nopeuskerroin 0,02 -> 0,05 / tilastopiste). Useimpien saalistajien takaa-ajonopeus (2,8-5,8) on pelaajan peruskävelyä suurempi: tasaisella maalla juokseva pelaaja saadaan kiinni, ja pakoon pääsy vaatii edun (rako, matala katto, kiipeäminen, piiloutuminen, harhautus, reviirin raja). Mittausbotti (`debug/hunt_run.tscn`): tavoitteet salien todelliselle lattialle, jumivalvonta siirtää bottia reittiä pitkin ja siirtyy seuraavaan tavoitteeseen.

## 2026-11-19 – F8-bugit: pesähuoneet ja rekvisiitta
Päätös: seitti (epäsäännöllinen kehäseitti, ei puhtaita ympyröitä) ja kotelo (kyhmyinen kääre säikeineen, ei kapselia) uusittu proseduraalisesti; goblinien leiri alkeellisemmaksi (nahkasuoja ja olkikasa valmiiden telttojen ja laatikoiden tilalla, makuupaikka ei osu nuotioon); huoneen kaula käytävään kallionvärinen ja käytävän kokoinen, kynnystolpat vain tasaiselle lattialle; kivien upotus lattiaan 3 -> 7 cm ja irtokivien kallistus pienemmäksi; goblinin päämallin pienet reiät (valo paistoi läpi) kaksipuolisella pinnalla. Avoin: aarrehuoneen asset (käyttäjä pyysi toista, tarvitaan uusi malli tai suunta).

## 2026-11-18 – Evoluutio lepohetkenä, sukupolvijärjestelmä pois, pelin kaari
Päätös: (1) evoluutio on lepohetki (kestää 22 s, pelaaja puolustuskyvytön, `Survival.rest_risk`-riski kertoimella 1,4); (2) **sukupolvi-kuolema poistettu**: perintö (Meta, maineen puolitus), ruumiin talteenotto (Remains, `traces`), muistot ja sukupolvilaskuri sekä niiden testit; kuollessa pelaaja palaa viimeiseen lepopaikkaan ja levon jälkeinen eteneminen menetetään, lepo (ja evoluution päättyminen) on tallennus, jatkuva autosave pois; (3) pelin kaari kolmessa näytöksessä ja suunnitteluperiaatteet kirjattu docs/systems.md kohtaan 5.12 (syöminen, taidot, pelottavuus, tutkiminen suunniteltu, ei vielä toteutettu); (4) valikon vierityskohta säilyy uudelleenrakennuksessa. Syy: kuoleman rangaistus on ymmärrettävä ja reilu, evoluutiosta tulee riskin ja valmistautumisen hetki. Vaikutus: `autoload/game_state.gd`, `actors/player/player.gd`, `ui/hud.gd`, `core/world_state.gd`, `core/worlds.gd`, `world/region.gd`, `data/survival.json`; poistettu `core/meta.gd`, `world/remains.gd`.

## 2026-11-18 – Naapurialueen laajennus aloitusalueen mallilla
Päätös: aloitusalueen suora naapuri (r2) sai tyylitellyn shaderin (`cave.look`, oma geologia), pehmeämmän kohinan, 5 uniikkia tilaa (pääpiirteet: kuilu ja silta, tasanteet, kristallikehä, kallioterät, harjanne), 1 pesän omassa huoneessaan ja pesättömät kulkijat. Rajan siirtymä: shader sekoittaa naapurin värit 30 m vyöhykkeellä (`edge_*`-uniformit), `Sfx.set_edge_mood` sekoittaa naapurin tunnelman ja tunnelin suulla on naapurin valon sävy; vain jos molemmilla alueilla on `cave.look`. Generaattori lukee `tools/regions_base.json`. Muita alueita ei viety.

## 2026-11-18 – Tekoälymallien tuontiputki
Päätös: käyttäjän GLB-mallit tuodaan toistettavalla putkella (`tools/import_generated.py` + `tools/blender_process.py`): alkuperäinen säilyy `assets/_source/generated/`, käsitelty malli `assets/generated/`, tila `data/generated.json`. Tyypit: ihmismäinen (Mixamo-valmistelu, tila "tarvitsee_mixamon"), olento ja pomo (kevennys 12 000 / 20 000 kolmioon, proseduraalinen 6 luun selkärankaketju ja animaatiot IDLE/WALK/ATTACK/DIE; luut painotettu akselin mukaan, raajat seuraavat vartaloa), esine (ei rigiä). Ratkaisu pelikäytöstä tehtiin agentin harkinnalla (ks. data/models.json). Rajoitus: proseduraalinen rigi ei liikuta yksittäisiä raajoja, vain vartalon aaltoliikettä; varmistettava pelissä.

## 2026-11-18 – Pesät omiksi suljetuiksi huoneikseen, harvinaisemmiksi
Päätös: aloitusalueella pesiä on 2 (ennen 4), enintään 1-2 aluetta kohden ja osalla alueista ei yhtään. Jokainen pesä on oma suljettu huoneensa (SDF-kaiverrus + tyypin oma kuori trimesh-törmäyksellä + kaula sauman peitoksi, kuten aarrehuone) pitkän käytävän päässä; huonetyyppejä 3, kukin omalla geometrialla. Kynnys: merkit ja jäljet tihenevät käytävällä. Hylätyn pesän esimerkki poistui aloitusalueelta (elinkaaritila säilyy koodissa ja testataan synteettisellä pesällä). Muut alueet säilyttävät vanhat alustapesät hyväksyntään asti; naapurialue tehdään samalla mallilla. Generaattori lukee lähtötiedoston `tools/regions_base.json` (idempotentti); aja `node tools/gen_regions.js` ja sen jälkeen leivonta `tools/bake_sites.gd`. Vaikutus: `world/nest_room.gd`, `tools/gen_regions.js`, `tools/bake_sites.gd`, `world/region.gd`, `world/nest.gd`, `tests/slow/test_nest_rooms.gd`, `debug/nest_shots.tscn`.

## 2026-11-18 – F8-bugit: kehys, lammikko, seitit
Päätös: aarrehuoneen kehyksen kivet pinotaan päällekkäin lattian todellisella korkeudella (ei vapaasti leijuvia); lammikon reuna ja vesipinta ovat epäsäännöllisiä (`CaveSdf.basin_wobble`, sama funktio SDF:ssä ja vedessä, välimuistin versio 5); seittipesässä on pystysuoria seittilevyjä. `debug/bug_open.tscn` ottaa halutessa kuvan toisella argumentilla.

## 2026-11-18 – Testien ryhmittely ja aikarajat
Päätös: testisääntö tarkennettiin (pienten korjausten välissä vain liittyvät testit, koko sarja kerran ennen vientiä ja pushia). Testit jaettiin kansioihin `tests/fast` (ei lataa maailmaa, 88 testiä, noin 2,5 min) ja `tests/slow` (maailmaa lataavat, loput); ajaja `tools/run_tests.js` asettaa ryhmille aikarajan (5 / 30 min) ja `tests/pre_run.gd` valvoo yksittäisen testin 120 s rajaa (jumi kaatuu virheeseen, joka kertoo testin). Aiempi koko sarjan ajo (268 testiä) kesti 1237 s, eikä mikään testi ollut jumissa. Nopeutusehdotukset: ks. raportti. Vaikutus: `tests/`, `tools/run_tests.js`, `CLAUDE.md`.

## 2026-11-18 – F8-kentän näppäinesto
Syy: HUD käsittelee näppäimet myös pysäytettynä (process mode always), joten V, Tab, M ym. kirjoittaessa avasivat ja sulkivat valikoita ja poistivat pysäytyksen, jolloin hahmo liikkui. Päätös: `BugPrompt.typing` estää HUD:n näppäinkäsittelyn kentän ollessa auki, hiiri vapautetaan ja palautetaan. Vaikutus: `ui/bug_prompt.gd`, `ui/hud.gd`, `tests/test_bugreport.gd`.

## 2026-11-18 – F8-bugiraportti tekstillä
Päätös: F8 ottaa kuvakaappauksen ennen kenttää (kenttä ei näy kuvassa), pysäyttää pelin ja avaa tekstikentän; Enter tallentaa tekstin kanssa, Esc ilman. Teksti on samassa raporttikansiossa (`report.json` -> `note`), `bug_open` näyttää sen ja `debug/bug_list.tscn` listaa kaikki raportit. Vaikutus: `ui/bug_prompt.gd`, `core/bug_report.gd`, `autoload/input_setup.gd`, `debug/bug_*`, `tests/test_bugreport.gd`.

## 2026-11-18 – Pysyvä testisääntö, altaat, kivikehys, F8-bugiraportti
Päätös: (1) koko testisarja ajetaan aina ennen valmiiksi raportointia ja vientiä (CLAUDE.md kohta 1); (2) vesialtaat kaiverretaan SDF:llä loivareunaisina kosinipainaumina (`cave.basins`, syvyys enintään 1 m, ei kuilua), vesipinta ja altaan taso leivotaan lattian korkeudesta; (3) tunnelin suun kivikasa koostuu muutamasta isosta ja monesta pienestä kivestä sekä soraa; (4) F8-bugiraportti ja `debug/bug_open.tscn` raportin avaamiseen. Vaikutus: `core/cave_sdf.gd`, `tools/gen_regions.js`, `tools/bake_sites.gd`, `world/treasure_room.gd`, `core/bug_report.gd`, `autoload/input_setup.gd`, `debug/bug_open.*`, `tests/test_bugreport.gd`, `tests/test_spaces.gd`.

## 2026-11-18 – Aarrehuoneet kiveksi ja sulautumaan, pomopalkki, vesipinta
Päätös (pelitestipalaute): (1) pomopalkki näkyy vain, kun pomo on hereillä ja alle 30 m päässä pelaajasta. (2) Puinen tyyli poistettiin: kaikki aarrehuoneet ovat tiiltä, katto laattoja tai kivirivoja (ei puupalkkeja), seinäpalojen puiset yläpalkit peitetään kivisellä reunalistalla, laastiseinät pois. (3) Tunnelin suun litteä laatikkokehys korvattiin näkymättömillä törmäyspalkeilla ja epäsäännöllisellä, luolan väriin sävytetyllä kivikasalla sekä oven edessä irtokivillä ja soralla, jotta huone ei näytä liimatulta. (4) Vesialtaiden pinta lasketaan altaan pohjasta (`bake_sites.gd`), ettei se leijuisi lattian yläpuolella (aiemmin noin 1,8 m). Vaikutus: `ui/hud.gd`, `world/treasure_room.gd`, `data/rooms.json`, `tools/gen_regions.js`, `tools/bake_sites.gd`.

## 2026-11-18 – Realistisempi vihollisten käytös
Päätös: (1) kylläisyys vaikuttaa käytökseen (kylläinen saalistaja lepää, nälkäinen ottaa riskejä ja on nopeampi); (2) kuulo kulkee navigointireittiä pitkin (reitin pituus enintään 1,15 x kantama), ei kiven läpi; (3) haju kulkee tilakohtaisen ilmavirran mukana (kerroin 0,3–1,6); (4) saalislaji vaihtaa reittiä, kun saalistaja on lähellä päämäärää (pelon maisema). Ilmavirta ja tilat ovat aloitusalueen datassa; muille alueille vasta hyväksynnän jälkeen. Ideapankki `docs/ideas.md` (yksilöiden vaihtelu ja pysyvät vammat, lajien muisti pelaajasta, ravintoketjun siirtymät liikametsästyksessä, lisääntymisaika) ei ole toteutettu. Vaikutus: `actors/enemies/enemy.gd`, `core/survival.gd`, `data/survival.json`, `testworld/test_world.gd`, `tests/test_behavior.gd`, `docs/ideas.md`.

## 2026-11-18 – Aloitusalueen pesät harvinaisiksi ja realistisiksi
Päätös: aloitusalueella on 3 asuttua pesää ja 1 hylätty (8 tilassa), pesä on aina sivukammiossa (ei salin keskellä; kammion suunta haetaan generaattorissa kulmasta, jossa ei ole yhteyksiä, muita saleja eikä aarrehuonetta), pesäpaikka täyttää lajin tarpeet (datassa), vyöhykkeet (makuu, ruoka, jätökset, vartio) sijoittuvat kammion muodon mukaan, jäljet ja reviirin merkit seuraavat reittiä (tiheys laskee etäisyyden mukana), reitit päättyvät yhteiselle vesipaikalle. Elinkaari (uusi, vakiintunut, hylätty, tuhottu, vallattu) kulkee `Ecosystem.step_hour`:ssa. Pesäalusta kaivetaan jalanjäljen alimman lattian tasolle (ylämäen puoli kaivetaan sisään), koska alusta voi vain laskea lattiaa. Vaikutus: `data/spaces.json`, `data/ecology.json`, `tools/gen_regions.js`, `tools/bake_sites.gd`, `core/ecosystem.gd`, `core/survival.gd`, `world/region.gd`, `world/nest.gd`, `world/prop_kit.gd`, `tests/test_nests_r1.gd`.

## 2026-11-18 – Aloitusalueen uniikit tilat
Päätös: aloitusalueen 8 tilaa määritellään datassa kahdeksalla kerroksella (`data/spaces.json`) ja rakennetaan generaattorilla: jokaisella tilalla on oma pääpiirteensä geometriana (8 eri tyyppiä, ei kahta samaa), ≥2 reittiä (yhteyksiä lisättiin 9 -> 11, tyypit ryömintä/kiipeily/vesi/tavallinen), sisäänkäynti, josta pääpiirre näkyy (testattu SDF-näkölinjalla), tilojen valot ja vesialtaat (`glows`, `cave.water`). Generaattori palauttaa satunnaislukujen tilan r1-lohkon jälkeen entiseen arvoon, joten muut alueet pysyvät täsmälleen ennallaan. Muille alueille tyyli viedään vasta hyväksynnän jälkeen. Vaikutus: `data/spaces.json`, `tools/gen_regions.js`, `world/region.gd`, `debug/space_shots.*`, `tests/test_spaces.gd`.

## 2026-11-18 – Pelaaja saaliina, takaa-ajon pitkittäminen
Päätös: palautteen mukaan viholliset eivät lähteneet perään. Mittaus (`debug/hunt_run.tscn`, 600 s, aloitusalue, kaikki 11 vihollista huomasi pelaajan): 97 takaa-ajojaksoa, mediaani 0,0 s, pisin 21,5 s; päättymissyyt reviirin raja 63, etäisyys 30, näköyhteys 4. Syyt: (1) sitkeyskerroin pienensi katoamisetäisyyttä näkökantaman alle, joten jahti päättyi heti huomaamisen jälkeen; (2) reviirin raja katkaisi jahdin heti ja sama vihollinen huomasi pelaajan uudelleen (edestakainen vilkuilu); (3) reitillä kulkevan raja laskettiin pesältä, ei reitin päästä. Korjaukset: katoamisetäisyyden alaraja on 1,3 x näkökantama; reviiriään puolustava ei huomaa pelaajaa reviirin ulkopuolella (raja = syyn raja + reitin pituus); sitkeydet nostettu (metsästys 2,4 x); pelaaja on saalis (kylläisyys, nälkäinen metsästää hajun, äänen ja jälkien perusteella, metsästys läsnäolon syynä, kylläinen saalistaja passiivinen); pimeässä näkökantamalla alaraja 35 %, syöminen kuuluu (7 m). Jälkeen: 16 jaksoa, mediaani 15,7 s, pisin 42,5 s; päättymissyyt näköyhteys 8, etäisyys 4, reviirin raja 2, muu 2. Ensimmäinen evoluutio bottiajossa 8,8–10,9 min (8–12). Syy: käyttäjän pelitestipalaute. Vaikutus: `actors/enemies/enemy.gd`, `data/survival.json`, `data/balance.json`, `autoload/game_state.gd`, `actors/player/player.gd`, `core/hunt_log.gd`, `debug/hunt_run.*`, `tests/test_hunt.gd`.

## 2026-11-18 – Survival Kit ja proseduraaliset rekvisiittaroolit
Päätös: Kenneyn Survival Kit siirrettiin kansioon `assets/_source/kenney_survival-kit/` (tuonnin ulkopuolella). Tyyliin sopivat mallit (teltta, makuumatto) kopioitiin `assets/props/`:iin ja kytkettiin puuttuviin rooleihin (`data/props.json`). Loput puuttuvat roolit (kotelo, seittimatto, muna, hiillos, liekki, tuhka) tehdään proseduraalisesti tyylioppaan matalla pinnalla (`PropKit.procedural`: matta pinta, palettivärit, pohjaorigo; liekki on hiukkastehoste, seitti ja tuhka läpikuultavia levyjä); `missing` on nyt tyhjä. Jyrkälle alustan reunalle osuvat pesän osat jätetään pois (`Placement.settle_node`, `max_spread`). Vaikutus: `world/prop_kit.gd`, `world/nest.gd`, `world/landmark.gd`, `core/placement.gd`, `data/props.json`, `assets/CREDITS.md`, `tests/test_props.gd`.

## 2026-11-18 – Äänien järjestys ja kytkentä
Päätös: äänitiedostot nimetään `<tunnus>_<n>_<lisenssi>.<pääte>` (lisenssi cc0, by tai nc); samalla tunnuksella olevat ovat variaatioita, ja `Sfx` lataa ne kansiosta automaattisesti (ei kovakoodattua listaa; variaatio ei toista samaa kahdesti peräkkäin, sävelkorkeus vaihtelee). Tunnelmat ovat `assets/audio/mood/`. Kytkennät ovat datassa (`data/audio.json`). Jokainen tiedosto on kirjattu CREDITS.md:hen (tekijä, Freesound-ID, lisenssi, luokka); tekijätön tai lisenssitön on merkitty CC0:ksi käyttäjän ohjeen mukaan (varmistamatta), ja ei-kaupallinen (nuotio) on ⚠️ ja vaihdetaan ennen julkaisua. Syy: käyttäjän lisäämät äänet. Vaikutus: `autoload/sfx.gd`, `core/audio.gd`, `data/audio.json`, `assets/audio/`, `assets/CREDITS*.md`, `tests/test_audio.gd`.

## 2026-11-18 – Koko näytön tila
Päätös: peli käynnistyy koko näytössä (reunaton), F11 ja asetusten valintaruutu (aloitusvalikko ja hahmovalikko) vaihtavat ikkunatilan, valinta tallentuu `user://settings.json`:iin. Ei vaikuta headless-ajoon. Vaikutus: `core/settings.gd`, `autoload/input_setup.gd`, `ui/start_screen.gd`, `ui/character_menu.gd`, `tests/test_fullscreen.gd`.

## 2026-11-17 – Intro uusiksi: herääminen
Päätös: intro on herääminen goblinin silmien tasolta (46 s, ei dialogia eikä kertojaa, ohitus pitämällä näppäintä pohjassa). Aistit palaavat vähitellen: ensin äänet ja sumea, lähes pimeä kuva (mip-pohjainen sumennus ja vinjetti kuvan päällä), sitten tarkkuus ja valo; maailma tuntuu valtavalta matalan kameran ja kattoon nousevan katseen ansiosta. Kamera päättyy täsmälleen pelikameran asentoon (`CameraRig`), ja peli alkaa lyhyellä häivytyksellä (aito saumaton jatkuvuus vaatisi saman kohtauksen käyttöä intron ja pelin välillä; ei toteutettu). Intro valaistaan erikseen (täytevalo kameran mukana, ei pelin valonlähteissä), ja kameran reitti tarkistetaan testissä pallokyselyin ja SDF:llä. Testimaailman asema 11 toistaa intron ja palaa testimaailmaan. Syy: käyttäjän pyyntö. Vaikutus: `ui/intro.gd`, `tests/test_intro.gd`, `testworld/test_world.gd`.

## 2026-11-17 – Pelikamera lähemmäs ja matalammaksi
Päätös: kamera siirtyi 4,4 m / 1,5 m korkeudelta 2,5 m / 1,0 m (olkapää) ja katsoo hieman ylöspäin (5°); etäisyys ja korkeus skaalautuvat muodon koon mukaan potenssilla 0,9 (`balance.json` -> `camera`, muodon `appearance.scale`), ja koon muutos kulkee sulavasti evoluution yli. Kameran ja intron lukujen yhteinen lähde on `CameraRig`. Testimaailman kameraasemalla voi verrata etäisyyskertoimia 0,8–1,8 (1,8 vastaa suunnilleen entistä). Syy: käyttäjän palaute (liian kaukana ja korkealla). Vaikutus: `core/camera_rig.gd`, `actors/player/player.gd`, `data/balance.json`, `tests/test_camera_rig.gd`, `testworld/test_world.gd`. Kameran tuntuma vaatii käyttäjän testauksen.

## 2026-11-17 – Dialogin rajaus kommunikoiviin lajeihin
Päätös: dialogi ja sanallinen vuorovaikutus ovat vain harvoilla älykkäillä, sosiaalisilla lajeilla, joilla on selvä syy kommunikoida (data-lippu `communicates`, enintään kolmannes lajeista, vaatii sosiaalisuuden ja ryhmittymän, ei pomoja). Muiden lajien kanssa vuorovaikutus on pelkkää käytöstä (hyökkää, väistää, pakenee tai jättää rauhaan muodon, vahvuuden ja ravintoketjuaseman mukaan). Aiempi suunnitelma "avainhahmot kaikille ryhmittymille" korvattiin: avainhahmot vain kommunikoiville lajeille. Syy: käyttäjän pyyntö; eläimelliset ja pedot eivät puhu, ja maailma pysyy uskottavana. Vaikutus: `CLAUDE.md` kohta 5.10 ja avoimet tehtävät, `data/ecology.json`, `core/ecology.gd`, `tests/test_communication.gd`.

## 2026-11-17 – Taistelu kallista, välttely kannattavaa, pako vaatii etua
Päätös: (1) Väistö ansaitaan (laskuri väistetyistä iskuista, data `survival.json` -> dodge); ohjevihje näytetään vasta ansaittuaan. (2) HP ei palaudu itsestään. Lepo (Z) palauttaa HP:tä ajan kanssa; yllätyksen todennäköisyys lasketaan maailman tilasta (`Survival.rest_risk`: reitit ja pesät vuorokausirutiinin mukaan, raadot ja veri, valo, melu, kulkijat), yllättäjä on pesästä lähtevä kulkija, jolla on voimassa oleva läsnäolon syy; ennen lepoa epämääräinen vihje (ei lukua), vihje voi herättää (valppaus kasvaa selvityillä levoilla), keskeytetty lepo palauttaa osan (itse lopetettu 70 %, yllätys 35 %). (3) Välttely kasvattaa: huomaamatta ohittaminen hiipien ja tarkkailu antavat kokemusta ja vahvistavat osaamista (taitojen mastery-laskurit). (4) Pako vaatii etua: takaa-ajon sitkeys lajista ja läsnäolon syystä (reviirin raja vs. nälkä), väsyminen vain hitaammalle takaa-ajajalle, iso takaa-ajaja ei mahdu matalaan käytävään, näköyhteyden katkaisu ja pimeys kuten ennen. (5) Lajien edut (ponnahdus, kaukohyökkäys) on valittu datassa muutamalle lajille; jokaisella on ennakkovaroitus (suunta lukitaan 70 %:n kohdalla), hidas lataus ja vastakeino. (6) Reiluus: nopeimpien lajien ennakkovaroitus nostettiin vähintään 0,55 s:iin; testi vaatii, että isku on väistettävissä liikkumalla; ensimmäinen evoluutio pysyy 8–12 min (bottiajo: keskiarvot 9,3–10,7 min). Syy: käyttäjän pyyntö. Vaikutus: `data/survival.json`, `core/survival.gd`, `actors/enemies/enemy.gd`, `actors/enemies/projectile.gd`, `actors/player/player.gd`, `world/region.gd`, `data/skills.json`, `data/monsters.json`, `ui/hud.gd`, `testworld/test_world.gd` (asemat 8–10), `tests/test_survival.gd`.

## 2026-11-17 – Rekvisiitta valmiista malleista (PropKit)
Päätös: pesien, maamerkkien, saumakivien, irtoesineiden ja arkkukasan primitiivit (pallot, kartiot, sylinterit) korvattiin valmiilla malleilla rooleittain (`data/props.json`, `world/prop_kit.gd`; kaikki rooleilla tyyliopasta noudattava matta pinta, mallin origo pohjassa). Käytetyt paketit olivat jo luokiteltu sopiviksi (Quaternius-rekvisiitat ja luontopaketti, CC0); tarvittavat FBX-mallit kopioitiin `assets/props/`:iin. Roolit, joille ei ole mallia (`missing` datassa: teltta, kotelo, seittimatto, muna, olkipeti, liekki, hiillos, tuhka), ovat väliaikaisia primitiivejä, jotka on merkitty `placeholder`-metalla; `tests/test_props.gd` sallii primitiivit vain niissä ja listaa ne. Syy: käyttäjän pyyntö. Vaikutus: `world/nest.gd`, `world/landmark.gd`, `world/seams.gd`, `actors/pickup.gd`, `world/region.gd`, `autoload/data_db.gd`, `assets/CREDITS.md`.

## 2026-11-17 – Aarrehuoneet suljetuiksi huonemalleiksi
Päätös: aarrehuone on oma suljettu kohtaus modulaarisista paloista (lattia, seinät, katto, oviaukko, eteinen ja tunnelin suun kehys). SDF kaivertaa sille huonetta isomman tyhjän tilan (reunus 2 m joka sivulle, `data/rooms.json` -> `margin`), joten luolan pinta ei voi tulla seinien läpi eikä luolashaderia näy huoneen sisällä (testattu fysiikkasäteillä). Luolatunneli alkaa kaiverruksen reunalta ja päättyy kehykseen, joka peittää sauman. Kehyksen aukko on 2,8 m leveä, koska kapeampi (2 m) pudotti navigointiverkon pois (agentin säde 0,5 m). Entinen "sortunut nurkka" (kallio takaisin huoneeseen) poistettiin, koska se toi kalliopinnan huoneeseen. Variaatiot kootaan palojen yhdistelminä datasta (`data/rooms.json`: lattia- ja seinäpalat, seinäsekoitus, katto laatat/palkit/molemmat, pylväs- ja kehysmateriaali, laatikoiden määrä; `TreasureRoom.pick_variant`). Vaikutus: `world/treasure_room.gd`, `tools/gen_regions.js`, `tools/bake_sites.gd`, `data/rooms.json`, `autoload/data_db.gd`, `data/regions.json` (generoitu), `tests/test_treasure_rooms.gd`.

## 2026-11-17 – Kaikki sijoittelu Placementin kautta, fysiikkatesti
Päätös: leijuvien proppien syy oli, että sijoittelutesti mittasi vain `grounded`-merkityt, rakennusvaiheessa sijoitetut kohteet ja vertasi niitä samaan SDF:ään, josta ne oli sijoitettu; neljä polkua jäi testin ohi: (1) ajonaikaiset sijoitukset (aarrekasat ja pudotetut esineet käyttivät kuolinpaikan korkeutta sellaisenaan, ja esineen lattiaan kiinnitys ylsi vain 2,4 m alaspäin ja jäi tallentamatta), (2) maamerkkien osat (yhden pisteen korkeus usean metrin leviämällä alueella), (3) ulkoalueen talot, aidat ja kojut (yhden pisteen korkeus), (4) testi ei tarkistanut oikeaa törmäyspintaa. Korjaus: `Placement.settle_node` on ainoa tapa asettaa lattialla lepäävä solmu (pesä, aarrehuone, maamerkki ja ulkoalue käyttävät sitä), aarrekasa mitataan `Placement.heights/rest_y`:llä, esineen lattiaan kiinnitys ylettyy 14 m alas ja tallentaa paikan WorldStateen (`item_moved`), ja maamerkin osa, jonka alla ei ole lattiaa, poistetaan. Uusi testi `tests/test_placement_physical.gd` mittaa kaiken oikeaa törmäyspintaa vasten (staattiset kohteet, ulkoalue, ajonaikaiset pudotukset). Vaikutus: `core/placement.gd`, `world/nest.gd`, `world/treasure_room.gd`, `world/landmark.gd`, `world/outdoor.gd`, `world/region.gd`, `actors/pickup.gd`, `core/world_state.gd`.

## 2026-11-17 – Läsnäolon syy
Päätös: jokaisella viholliselle on pakollinen syy ja ankkuri (data: `data/presence.json`; 8 syytä; koodi `core/presence.gd`, `Enemy.set_presence`). Pesän asukkaat saavat syyn roolistaan (asuminen, vartiointi, ruokailu, partiointi). Pesän ulkopuoliset yksilöt syntyvät vain simulaation tapahtumista (ehdot ehtokielellä, 4 tapahtumaa, enintään 3 kulkijaa/alue): kulkija vähentää lähtöpesän populaatiota, matkaa ankkurille ja palaa kotiin tai poistuu aikarajan jälkeen. Kuolleen kulkijan paikkaa ei täytetä erikseen (populaatio pieneni jo lähtiessä). Syy: käyttäjän pyyntö; vihollisten käytöksen pitää olla luettavaa ja syyllistä. Vaikutus: `core/presence.gd`, `core/ecosystem.gd`, `autoload/data_db.gd`, `actors/enemies/enemy.gd`, `world/region.gd`, `tests/test_presence.gd`, bottiajojen raportit, testimaailman asema 7. Arviointi taso 3 näyttää syyn.

## 2026-11-17 – Vahinko aggroaa aina
Päätös: jokainen vahinko herättää kohteen (myös nukkuvan, lepotilaisen ja väijyjän) ja antaa sille tiedon pelaajan paikasta 6 s ajaksi (`ecology.json` -> `nest.aggro_memory`), joten kohde ei koskaan jää välinpitämättömäksi. Luonne ratkaisee: passiiviset pakenevat, muut (ja pomot) taistelevat. Taistelun ääni hälyttää saman lajin yksilöt 14 m säteellä (`nest.combat_alert_radius`), ja nekin reagoivat luonteensa mukaan. Syy: käyttäjän bugiraportti (pesän asukkaat eivät aina reagoineet). Vaikutus: `actors/enemies/enemy.gd` (`take_hit`, `heard_combat`), `tests/test_damage_reaction.gd`, testimaailman asema 6.

## 2026-11-17 – Assettien tyyliluokitus
Päätös: kaikki assetit luokiteltiin tyylioppaan vasten (sopii / sopii uudelleenvärityksellä / ei sovi; CREDITS.md Tyyliluokitus). Aiemmin hylätyt modulaarinen luolapaketti ja rekvisiittapaketit sopivat tyyliin; realistiset kivitekstuurit, stone.OBJ ja laattasetti eivät sovi. Testialue (r1) ei tarvinnut uusia assetteja. Realististen tekstuurien poisto odottaa tyylin vientiä muille alueille. Goblinin ja laastiseinien sopivuus arvioidaan pelissä.

## 2026-11-17 – Aloitusvalikko: Pelaa / Testaa, useita maailmoja
Päätös: päävalikko on Pelaa / Testaa / Asetukset / Tekijät / Lopeta. Pelaa avaa maailmalistan (nimi, sukupolvi, viimeksi pelattu; Jatka, Poista varmistuksella, Uusi maailma). Maailmoja voi olla useita, jokaisella oma tallennuskansio (`user://worlds/<id>/`: maailma, hahmo, muistot); vanha yhden maailman tallennus siirretään ensimmäiseksi maailmaksi. Tämä kumoaa aiemman "yksi maailma" -linjan. Sukupolvi-kuolema pysyy maailmakohtaisena eikä maailman omaa tallennusta voi palauttaa kuoleman kumoamiseksi. Testaa vie erilliseen testimaailmaan (oma kohtaus, ei maailmatallennusta tai ekosysteemiä; hahmon ja HUD:n tarvitsema väliaikainen tila ei tallennu, autosave pois), jossa on vain sen hetken testattavat asemat; näkyy vain kehitysversiossa. Syy: käyttäjän pyyntö; testaus ei saa sotkea pelaajan maailmoja eikä vaatia pelin pelaamista läpi. Vaikutus: `core/worlds.gd`, `ui/start_screen.gd`, `testworld/`, `core/world_state.gd` (nimi, viimeksi pelattu), `tests/test_start_screen.gd`, `tests/test_testworld.gd`.

## 2026-11-17 – Sijoittelu usealla mittauspisteellä
Päätös: lattia mitataan esineen pohjan alueelta viidestä pisteestä (`core/placement.gd`), liian kalteva paikka hylätään, esine upotetaan 3 cm; lattiakyselyt käyttävät korkeusvihjettä (monikerroksiset tilat: aiempi "ylin lattia" antoi väärän kerroksen, esim. aloitusalueen kattoaukon reunalle); pesän osat ja huoneen pylväät asetetaan uudelleen kierron jälkeisen pohjan mukaan. Syy: käyttäjän palaute (esineet leijuivat tai uppoavat). Vaikutus: `core/placement.gd`, `actors/pickup.gd`, `world/nest.gd`, `world/treasure_room.gd`, `world/seams.gd`, `world/outdoor.gd`, `core/region_gen.gd`, `tools/bake_sites.gd` (maamerkkien y), `tests/test_placement.gd`.

## 2026-11-17 – Tyylisuunta: aloitusalue valmiiksi (luola, saumat)
Päätös: aloitusalue (r1) viedään ensin valmiiksi: tyylitelty triplanar-shaderi (`cave_stylized.gdshader`, paletti `cave.look`), pehmeämpi kohina, siirtymävyöhykkeet (`world/seams.gd`) pesien, aarrehuoneiden ja maamerkkien ympärille, pyöristetyt aarrehuoneet sortuneine nurkkineen, valaistus ja kosketusvarjot (SSAO). Muille alueille tyyli viedään vasta käyttäjän hyväksynnän jälkeen; realististen tekstuurien poisto odottaa sitä. Kuvat: `debug/style_slice/`.

## 2026-11-17 – Tyylisuunta: tyylitelty ja yhtenäinen
Päätös: käyttäjä valitsi tyylitellyn suunnan (aiempi linja "semirealistinen" kumottu). Syy: realistinen luola ja tyylitellyt assetit eivät sopineet yhteen, joten kaikki tuntui päälle liimatulta; tavoite on yhtenäisyys ja pimeä tunnelma valaistuksella. Vaikutus: `docs/style.md` (tyyliopas), luolan tyylitelty triplanar-shaderi, rakennelmien ja pesien saumat (siirtymävyöhykkeet, kosketusvarjot), yksi alue (aloitusalue) viedään ensin valmiiksi ja testataan ennen muita (`debug/style_slice/`). Realististen tekstuurien poisto tehdään vasta, kun tyyli on hyväksytty muille alueille.

## 2026-11-17 – Pesät tarinallisiksi kohtaamisiksi
Päätös: pesän tyyli määrää kohtaamisen (väijytys, nukkujat, liikkumattomat vartijat, hälytys; `ecology.json` -> `nest_styles`). Väijyjät ovat piilossa ja ilmestyvät, kun pelaaja astuu laukaisualueelle; varoitusvihjeet (ääni, pöly, tärinä) kuuluvat jo varoitusalueella. Pesien jäänteet kertovat asukkaasta. Pesät sijaitsevat omissa kammioissaan (r3:n kaksi pesää siirrettiin salista sivukammioihin). Syy: käyttäjän palaute (pesät olivat koriste, eivät kohtaaminen). Vaikutus: `world/nest.gd`, `actors/enemies/enemy.gd`, `world/region.gd`, `tools/gen_regions.js`, `tests/test_nest_encounters.gd`.

## 2026-11-17 – Vahvat lajit harvinaisiksi
Päätös: vahvojen lajien pesät ovat yksittäisiä (cap 1), pesien johtajat ovat paikalla todennäköisyydellä (`leader_chance`, 0,12–0,5). Syy: käyttäjä näki vahvan lajin jatkuvasti. Vaikutus: `data/regions.json`, `core/region_gen.gd`, `tests/test_rarity.gd`; ekosysteemin bottiajo vakaa.

## 2026-11-17 – UI-asettelu kontaineriksi ja automaattinen tarkistus
Päätös: HUD:n tilapalkit ovat yhden VBoxContainerin rivejä, ylä- ja alakeskusta ovat omia kontainereitaan ja HUD piilotetaan modaalien ajaksi (viestiloki peitti aiemmin valikkoja); ruudun skaalaus canvas_items/expand. Asettelutarkistus (`ui/layout_check.gd`) testissä ja kuvaustyökalussa. Syy: käyttäjä näki päällekkäisyyksiä.

## 2026-11-17 – Kamera ahtaissa tiloissa
Päätös: SpringArm3D sai pallomuodon; aarrehuoneen kattopalkistolle ja kylän talojen katoille lisättiin törmäysmuodot (kerros 1). Syy: kamera pääsi rakennettujen tilojen katon yläpuolelle, koska katolla ei ollut törmäystä ja säde mahtui rakoihin. Vaikutus: `actors/player/player.gd`, `world/treasure_room.gd`, `world/outdoor.gd`, `tests/test_camera.gd`.

## 2026-11-17 – Hahmojen pinoutumisen esto
Päätös: hahmo, jonka alla on toinen hahmo, työnnetään sivuun (`actors/separation.gd`). Syy: pelaaja ja viholliset jäivät jumiin toistensa päälle (lattiakontakti toiseen hahmoon ei näy liukukolariluettelossa, joten alla oleva haetaan säteellä). Vaikutus: pelaaja ja viholliset kutsuvat sitä move_and_slide-kutsun jälkeen; testi `test_gameplay.gd`.

## 2026-11-17 – Valoon perustuva havainto
Päätös: vihollisten näkökantama riippuu pelaajan valotasosta (`core/detection.gd`): oma valo (himmenee hiipiessä) + lähellä olevat soihdut, tulet ja hehkut. Pimeässä hiipien kantama lyhenee, tulen ääressä kasvaa. Arvot `balance.json` -> `world.detection`; bottiajo tulostaa kantamat tilanteittain.
Syy: suunnitelmassa viholliset huomaavat pelaajan näön, äänen ja valon perusteella, mutta toteutus ei käyttänyt valoa.
Vaikutus: `core/detection.gd`, `actors/player/player.gd`, `actors/enemies/enemy.gd`, `debug/bot_run.gd`, `tests/test_lighting.gd`. Samalla korjattiin loot-ikkunan kaatuminen avainesineellä (kartta) ja kartta sai pergamenttiulkoasun; UI-näkymien kuvat: `debug/ui_options/final/` (`debug/ui_final.tscn`).

## 2026-11-17 – UI-tyyli: nahka ja pergamentti
Päätös: käyttäjä valitsi vaihtoehdon 2 (nahka ja pergamentti). Tyyli toteutettu yhtenä Theme-resurssina (`ui/rpg_theme.tres`), jonka tekstuurit (nahkapaneeli, pergamenttikortit, painikkeet, esinepaikka) ja teema generoidaan proseduraalisesti (`tools/gen_ui_theme.gd`); näkymäkohtaiset tyylit poistettu ja korvattu teeman tyyppivariaatioilla. Fontit: IM Fell English (otsikot), Crimson Pro (teksti). HP/MP/Stamina/Nälkä näytetään palkkeina numeroarvoineen, järjestelmäviestit pergamenttilaattoina.
Syy: käyttäjän valinta ja palaute (ensimmäinen versio näytti huonolaatuiselta: lisätty rakeinen nahka, kullattu reunus, ompeleet, niitit, kuitumainen pergamentti ja palaneet reunat).
Vaikutus: `ui/ui_style.gd`, `ui/ornate_panel.gd`, `ui/hud.gd`, `ui/character_menu.gd`, `ui/start_screen.gd`, `assets/ui/`.

## 2026-11-17 – Arkut aarrehuoneisiin, rakennetut pesät, harvat kristallit, UI-tyylivaihtoehdot
Päätös: (1) arkkujen satunnainen sijoittelu lopetettu, arkut vain rakennetuissa aarrehuoneissa (SDF-kaiverrettu tasainen huone, modulaariset seinät, soihdut, tunneli saliin); (2) pesät ovat kiinteitä, lajikohtaisesti rakennettuja kohteita tasaisella kaiverretulla alustalla, asukkaat pysyvät pesän lähellä ja kulkevat kiinteää reittiä ruokapaikalle (reviirin säde 15 -> 6 m); lattiakorkeudet leivotaan skriptillä `tools/bake_sites.gd`, koska käytävät pehmentävät salien lattiaa; (3) kristalleja vain kahdella alueella, muu valo pesien tulista ja soihduista, pelaajalle heikko oma valo (`balance.json`); vihollisten havainto ei riipu valosta; (4) UI-tyylistä tehtiin kolme vaihtoehtokuvaa, valinta odottaa käyttäjää.
Syy: käyttäjän palaute (arkut satunnaisia, pesät huonoja ja uppoavia, viholliset hengailivat sattumanvaraisesti, kristallit liikaa).
Lisäksi: navigointiverkon reunasuodatus (`filter_ledge_spans`, `filter_low_hanging_obstacles`) poistettiin, koska se pirstoi verkon pieniksi saarekkeiksi (viholliset jäivät jumiin); kulkuyhteystesti kattaa nyt myös pesät, arkut ja siirtymät (r5:n ylin sali poikkeus).
Vaikutus: `core/cave_sdf.gd` (`rooms`, `platforms`), `world/nest.gd`, `world/treasure_room.gd`, `tools/gen_regions.js`, `tools/bake_sites.gd`, `actors/enemies/enemy.gd`, testit.

## 2026-11-17 – Umpikujamontut pois ja kulkuyhteystesti
Päätös: lattiakuopat, joista ei pääse pois (hyppy noin 1,3 m), poistettiin tai tehtiin matalaksi/loivaksi; kuilun pohja yhdistettiin alakammioon loivilla rampeilla; ulkoalueen aloituskuoppaan lisättiin ramppi pinnalle. Uusi testi tarkistaa navigointiverkon kautta, että pesät, esineet, arkut ja siirtymät ovat kävelyreitin päässä aloituspisteestä. Navigointiverkon `agent_max_climb` nostettiin 0,75 m:iin.
Syy: käyttäjä löysi luolista montun, josta ei päässyt pois.
Vaikutus: `tools/gen_regions.js`, `world/region.gd`, `tests/test_connectivity.gd`.

## 2026-11-17 – Ulkomaailman ympäristö (maasto, kasvillisuus, kylä)
Päätös: ulkoalue käyttää samaa SDF-maastoa kuin luolat (maanpinta, pehmeämpi kohina, tasaiset vyöhykkeet), mutta oma ruoho/hiekka-materiaali, päivänvalo ja taivas. Kasvillisuus (puut, ruoho, pienkasvit) sijoitetaan siemenluvusta MultiMeshinä, puille törmäys. Kylä kootaan modulaarisista seinä-, katto- ja lattiapaloista (`assets/village/`). Kylän asukkaat: sama sosiaalinen laji ja ryhmittymä kuin alueen asutusalueilla; dialogi liitetään myöhemmin dialogijärjestelmään. Pelin Tekijät-ruutu lukee erillistä `assets/CREDITS_GAME.md`-listaa (vain käytössä olevat aineistot, pakettitasolla).
Syy: käyttäjän toive (metsä, kylä, ruoho, hiekka kontrastiksi luolastolle); modulaarinen kylä tarvitsi vain osan paketista, joten käytetyt palat kopioitiin omaan kansioon eikä koko paketin `.gdignore`-suojausta purettu.
Vaikutus: `world/outdoor.gd`, `world/cave_rock.gdshader`, `core/cave_sdf.gd` (`ground_flat`), `tools/gen_regions.js`, `ui/start_screen.gd`, `tests/test_outdoor.gd`.

## 2026-11-17 – Kytkemättömien mallien kytkeminen
Päätös: kytkettiin 1 uusi hirviömalli (uusi laji, ekologia ja ryhmittymä datassa, pesä yhdellä alueella) ja 2 koristemallia (maamerkkeinä, törmäyksellä). Ekosysteemi pysyy vakaana (500 h bottiajo). Golem-malli jätettiin kytkemättä, koska käyttäjä ei pitänyt sen ulkonäöstä; yksi malli ei ole järkevästi riggattavissa ilman omia animaatioita ja tekstuuria.
Syy: käyttäjän pyyntö hyödyntää käyttämättömät mallit.
Vaikutus: `models.json`, `monsters.json`, `ecology.json`, `factions.json`, `landmark.gd`, `gen_regions.js`.

## 2026-11-17 – Assettien siivous
Päätös: poistettu kaksoiskappaleet, toisen moottorin viennit ja esikatselut (noin 140 MB). Lähdetiedostot (.blend, alkuperäiset mallit) säilytetään kansiossa `assets/_source/` (`.gdignore`). Tyyliin sopimattomia paketteja ei poistettu, koska osaa käytetään ulkomaailmassa.
Syy: repo oli turhan iso ja assets-kansio sekava; inventaario (CREDITS.md) erotteli käytön.
Vaikutus: poistetut tiedostot ovat git-historiassa (vanhat commitit), historiaa ei kirjoitettu uudelleen, joten .git ei pienene.

## 2026-11-17 – Dokumentaation uudelleenjärjestely
Päätös: dokumentaatio jaetaan kolmeen: `CLAUDE.md` (ohje, komennot, vaatimukset, nykytila, avoimet tehtävät), `data/CLAUDE.md` (sisällön säännöt) ja `docs/decisions.md` (tämä loki). Vanha täysversio arkistoitu `docs/archive/CLAUDE_2026-11-17.md`. Ylläpitosääntö: jokainen järjestelmää muuttava commit päivittää Nykytila ja Avoimet tehtävät.
Syy: tiedostoon oli lisätty muutoksia alkuun erillisinä kappaleina, jolloin se oli ristiriidassa itsensä kanssa, osin vanhentunut, sisälsi spoilerin eikä sopinut ladattavaksi jokaisen session alussa.
Vaikutus: CLAUDE.md lyheni, lisätty `tools/godot.cmd` (testikomento toimii sellaisenaan Windowsilla).

## 2026-11-17 – Tarina ja dialogi v1:een (laaja versio)
Päätös: peliin tulee kevyt pääjuoni ja ryhmittymien avainhahmoille dialogi (2–3 valintaa), jonka seuraukset kulkevat maineen, suhteiden, `WorldState`-lippujen ja ehtokielen kautta. Dialogi on dataa (`data/dialogue.json`). Kumoaa aiemman linjan "ei dialogia v1:ssä". Toteutus on avoimissa tehtävissä, ei vielä tehty.
Syy: käyttäjän päätös; ryhmittymien vuorovaikutus (lahjat, uhkailu) kaipasi syvyyttä ja ulkomaailma tarvitsee perustelun.
Vaikutus: CLAUDE.md kohta 5.10, data/CLAUDE.md. Intro pysyy ilman dialogia ja kertojaa: tunnelma välittyy kuvilla ja järjestelmäviesteillä paremmin eikä intro saa kasvaa 30–60 sekunnista.

## 2026-11-17 – Lisenssilinja
Päätös: kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta jokaisen assetin lisenssi kirjataan luokituksella ✅/⚠️/❓ `assets/CREDITS.md`:hen, jotta tiedetään, mitä vaihtaa ennen julkista tai kaupallista julkaisua.
Syy: käyttäjä harkitsee ilmaista Steam-julkaisua. Aiempi linja ("ei-kaupallinen, lisenssit eivät ole este", commit 3d5b50d) ja alkuperäinen "vain kaupalliseen käyttöön sallittuja" olivat ristiriidassa.
Vaikutus: CLAUDE.md kohta 6.6; lisenssiauditointi avoimissa tehtävissä. Tekoälyllä generoidut mallit kirjataan omaan kohtaansa.

## 2026-11-17 – Alueiden erilaiset rakenteet ja siirtymät tunnelin päinä
Päätös: jokaisella alueella on oma, selvästi erilainen rakenteensa (generoidaan `tools/gen_regions.js`:llä, `cave.areas` asutusalueille). Siirtymäportaalit korvataan umpikujatunnelin päillä (pimeä aukko; lukitun tukkii kivikasa). Lisätty löydettävä kartta (M). Irtoesineet vain tasaisille paikoille ja lattiaan kiinni.
Syy: käyttäjän palaute: alueet näyttivät toistensa kaltaisilta ("yksi iso huone ja pieniä"), portaalit eivät sopineet estetiikkaan.
Vaikutus: commit da0f9ba; alueiden koordinaatteja käyttävät testit päivitetty.

## 2026-11-16 – Seuraajien pysyvä poisto
Päätös: ryhmittymän jäsenet eivät seuraa pelaajaa taisteluun. Mekaniikka poistettu eikä sitä palauteta ilman käyttäjän nimenomaista pyyntöä.
Syy: seuraaminen ei toiminut hyvin (käyttäjän palaute); aggressiivisuuteen haluttiin erot (`temper`) seuraajien sijaan.
Vaikutus: commit a7a4113. Alkuperäinen vaatimus (ryhmittymä, jonka jäsenet seuraavat, ja "joukkojen johtamisen" -evoluutiopolut) poistettu CLAUDE.md:stä; avoimissa tehtävissä tarkistus, nojaako jokin haara poistettuun mekaniikkaan.

## 2026-11-16 – Lahjat ja uhkailu vain sosiaalisille lajeille; knockback-immuuniys isoille
Päätös: lahjat ja uhkailu toimivat vain lajeilla, joilla on `social`-lippu; isot ja hitaat viholliset ovat knockback-immuuneja. Siirtymät tehtiin selkeämmiksi (portti, myöhemmin tunnelin pää).
Syy: käyttäjän palaute (lahjonta ei sovi kaikille lajeille; isoja ei pitäisi pystyä työntämään).
Vaikutus: commit a7a4113.

## 2026-11-16 – Hitstopin poisto
Päätös: hitstop on pois päältä oletuksena (`balance.json` → `feel.hitstop`, koodi tallella). Osumien painavuus tulee kevyen ja raskaan iskun erosta, kameran tärähdyksestä, horjahduksesta ja ennakkovaroituksesta.
Syy: hidastus taistelussa ei tuntunut hyvältä (kommentti `autoload/fx.gd`).
Vaikutus: commit e7b69fb.

## 2026-11-16 – Iskun vaara-alue opittavaksi taidoksi
Päätös: vihollisen iskun vaara-alue ei näy maassa oletuksena; sen näkeminen on opittava taito. Ennakkovaroitus säilyy animaationa.
Syy: käyttäjän palaute (alue ei saa näkyä ennen iskua, mutta jonkin merkin on oltava).
Vaikutus: commit c422a07.

## 2026-11-16 – Luolageometria: laattasetistä SDF-generaattoriin
Päätös: luolat generoidaan SDF-primitiiveistä (surface nets) laattapohjaisen luolan sijaan; käytössä chunkit, välimuisti ja ajonaikainen navigointileivonta.
Syy: laattaluolat näyttivät rakennetuilta; CLAUDE.md:n luolien muoto -vaatimus (luonnonmuovaama, vaihteleva mittakaava). Tarkempaa syytä ei kirjattu.
Vaikutus: commitit 3c3a8c8…a02ebf2; laattasetit assets-kansiossa ovat käyttämättömiä.

## 2026-11-16 – Satunnaisen syntymisen poisto ja ekosysteemi
Päätös: viholliset eivät synny satunnaisesti. Pesät, reviirit, rutiinit, ravintoketju, dynaamiset populaatiot ja abstrakti simulaatio kaukana olevilla alueilla.
Syy: suunnanmuutos (maailma elää ilman pelaajaa; teot näkyvät myöhemmin).
Vaikutus: commit 05c8785.

## 2026-11-16 – Kerroksista luopuminen ja pysyvä maailma
Päätös: irralliset kerrokset ("läpäise taso, laskeudu") korvataan pysyvällä yhtenäisellä maailmalla, jossa on alueita (`WorldState`), ryhmittymät ja sukupolvi-kuolema (maailma ei nollaudu).
Syy: käyttäjän suunnanmuutos; syvempi maailma, ekosysteemi ja ryhmittymät vaativat pysyvyyttä.
Vaikutus: commit abb1978; vanha kerrosgeneraattori ja portaat poistettu.

## 2026-11-15 – Siirtyminen web-prototyypistä Godot 4:ään
Päätös: peli tehdään Godot 4:llä reaaliaikaisena 3D-pelinä (GDScript, Forward+), ei selaimen ruudukkopelinä.
Syy: käyttäjän suunnanmuutos; Vite/TypeScript-prototyyppi oli käyttökelvoton pohjaksi. Godotin tekstimuotoiset kohtaustiedostot sopivat agentille.
Vaikutus: commit 7c799d3. Suunnitelman mukainen siirto `_old_web_prototype/`-kansioon ohitettiin: käyttäjä päätti poistaa kaiken vanhan, joten prototyyppi on poistettu (ei arkistoitu repoon).
