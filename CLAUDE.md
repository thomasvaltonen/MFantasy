# Goblin-evoluutiopeli (CLAUDE.md)

Päivitetty 17.11.2026. Tämä tiedosto latautuu jokaisen session alussa ja on pelin arkkitehtuuri- ja suunnitteluohje.
Sisällön säännöt: `data/CLAUDE.md`. Päätösloki: `docs/decisions.md`. Vanha täysversio: `docs/archive/CLAUDE_2026-11-17.md`.

## 1. Ohje agentille

Käyttäjä on pelaaja ja live-testaaja, ei sisällön suunnittelija.

**Spoilerisääntö (tärkein sääntö).** Käyttäjä ei halua tietää pelin sisältöä etukäteen. **Tämä tiedosto on käyttäjälle näkyvä:** hän lukee sen ja kopioi sen claude.ai-projektiin. Siksi:
- Tähän tiedostoon, docs/decisions.md:hen, commit-viesteihin, README:hen tai chat-raportteihin ei kirjoiteta yhtään evoluution, taidon, vihollisen, esineen, ryhmittymän, alueen, hahmon, juonenkäänteen tai salaisuuden nimeä, kuvausta tai sijaintia. Käytä järjestelmätason kuvauksia ja lukumääriä ("6 aluetta", "3. tason muodot toteutettu").
- Agentti kirjoittaa kaiken sisällön datatiedostoihin kansiossa `data/`. Käyttäjä ei avaa sitä.
- Sisältöpäätöksen kysymys muotoillaan niin, ettei se paljasta mitään ("tuntuiko alkuvaihe liian hitaalta?").

**Pysyvä sääntö (testit):** pienten korjausten välissä ajetaan vain korjaukseen liittyvät testit (`node tools/run_tests.js fast <tiedosto.gd>` tai `tools\godot.cmd ... -gselect=`). Koko sarja (`node tools/run_tests.js all`: nopeat ja hitaat) ajetaan kerran ennen vientiä ja pushia, eli ennen kuin versio annetaan käyttäjän testattavaksi; jos sitä ei ehditä ajaa, se sanotaan raportin ensimmäisenä asiana. Testit on jaettu kansioihin `tests/fast/` (ei lataa maailmaa) ja `tests/slow/` (lataa maailman, aluetta tai testimaailman); ajajalla on ryhmäkohtainen aikaraja (fast 5 min, slow 30 min) ja jokaisella yksittäisellä testillä 120 s valvoja (`tests/pre_run.gd`, muutettavissa ympäristömuuttujalla `TEST_LIMIT_S`), joten jumittunut testi kaatuu virheeseen testin nimellä. Uusi testi sijoitetaan kansioon sen mukaan, lataako se maailman.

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
node tools/gen_regions.js                                                          # alueiden luolat -> data/regions.json
tools\godot.cmd --headless --path . -s tools/bake_sites.gd                         # leipoo pesäalustojen ja aarrehuoneiden lattiakorkeudet (aja aina gen_regions.js:n jälkeen)
tools\godot.cmd --path . debug/ui_options.tscn                                    # UI-tyylivaihtoehtojen kuvat -> debug/ui_options/
tools\godot.cmd --headless --path . debug/bot_run.tscn -- 100 1                    # taistelu-/evoluutiobotti (kierrokset, siemen)
tools\godot.cmd --headless --path . debug/eco_run.tscn -- 500 7                    # ekosysteemin tasapaino (tunnit, siemen)
tools\godot.cmd --path . --export-release "Windows" build/Goblin.exe               # Windows-vienti
```
Testitiedostojen nimen on oltava `test_*.gd`. Koko testisarja kestää useita minuutteja (maailmoja ladataan oikeilla alueilla). Autoloadit eivät ole käytössä pelkillä `-s`-skripteillä. Peli käynnistetään ikkunallisella exellä (sama nimi ilman `_console`) komennolla `--path .`.

## 4. Visio ja ydinsilmukka

Pelaaja herää maailman heikoimpana goblinina 3D-luolastossa ja kasvaa selviytymisen, toiston ja evoluutiovalintojen kautta joksikin aivan muuksi. Tunne on "heikko mutta ovela": alussa lähes kaikki voi tappaa pelaajan, ja jokainen uusi taito tuntuu ansaitulta. Inspiraationa ovat isekai-hirviötarinoiden pelillistetyt mekaniikat (näkyvät statit, järjestelmäviestit, tekemällä kehittyvät taidot, haarautuva evoluutio); kaikki nimet, hahmot ja taidot ovat omia.

Ydinsilmukka: (1) tutki pysyvää luolamaailmaa reaaliajassa kolmannen persoonan kuvakulmasta; (2) opi maailman säännöt: ravintoketju, pesät, ryhmien väliset suhteet; (3) taistele, väistä, hiiviskele, syö, kerää, neuvottele, ja jokainen teko kerryttää osaamista, osa muuttaa maailmaa pysyvästi; (4) kun taso on täynnä, valitse evoluutio, joka avaa reittejä ja muuttaa ryhmittymien suhtautumista; (5) etene kohti ulkomaailmaa, jonka tarina ja pääjuoni kytkevät yhteen (kohta 5.10).

Pelin muoto: semirealistinen 3D-toimintaroolipeli, jossa on pysyvä maailma, "sukupolvi"-kuolema, ryhmittymät, tarina ja dialogi. Läpipeluun tavoitepituus 4–8 h. Visuaalinen tyyli: **tyylitelty ja yhtenäinen** (päätös 17.11.2026, ks. `docs/style.md`). Pimeä ja synkkä tunnelma tehdään valaistuksella, ei realistisilla tekstuureilla; luola, rakennelmat, pesät, esineet, hahmot ja ulkomaailma näyttävät kuuluvan samaan maailmaan. **Kaikki uudet assetit ja materiaalit noudattavat tyyliopasta**; rekvisiitta on valmiita malleja rooleittain (`data/props.json`, `world/prop_kit.gd`), mallittomat roolit tehdään proseduraalisesti tyylioppaan mukaan (`PropKit.procedural`), ja merkitsemättömiä primitiivejä ei sallita (`tests/test_props.gd`); ristiriitaiset assetit väritetään tai teksturoidaan uudelleen tai jätetään pois.

**Ei tavoitteena v1:ssä:** moninpeli, käsin mallinnus tyhjästä (kierrätetään valmiita ja tekoälyllä generoituja malleja, ks. kohta 6.6), ääninäyttely ja avoin maailma.

## 5. Pelijärjestelmät (vaatimukset)

### 5.1 Statit, taso, kokemus
- HP, MP, Stamina, Nälkä (laskee ajan kuluessa ja pakottaa syömään), Hyökkäys, Puolustus, Nopeus, Taikavoima. Evoluutio muuttaa perus- ja kasvuarvoja.
- Kokemusta saa vihollisista ja ensilöydöistä. Jokaisella muodolla on tasokatto; taso nollautuu evoluutiossa, statit säilyvät. Tasonnousu antaa taitopisteitä ja palauttaa osan HP:stä ja Staminasta.

### 5.2 Taidot ja osaaminen (järjestelmän tärkein osa)
- Taidoilla on taso 1–10, jota nostaa tekemällä kertyvä osaaminen. Avautuminen: toistolla (piilotettu laskuri), taitopisteillä ostamalla tai evoluution/esineen/tapahtuman kautta.
- Taidot voivat yhdistyä korkeammiksi taidoiksi (yhdistyminen on toteutettu). Tyypit: aktiivinen (MP/Stamina), passiivinen, vastustus (kasvaa vahinkoa kärsimällä). Osa taidoista on outoja tai "huonoja".
- Jokaisen taidon on tuntuttava pelaajan kädessä heti, ei vain luvuissa. Ehtojen on oltava sellaisia, että utelias pelaaja voi löytää ne vahingossa.

### 5.3 Käyttöliittymän tyyli ja järjestelmäviestit
**Tyyli: nahka ja pergamentti** (valittu 17.11.2026 kolmesta vaihtoehdosta). Vaatimukset:
- Yksi Theme-resurssi (`ui/rpg_theme.tres`, generoi `tools/gen_ui_theme.gd`, tekstuurit `assets/ui/`) kaikille näkymille: HUD, järjestelmäviestit, hahmovalikko, inventaario, taidot, evoluutioruutu, taukovalikko, aloitusnäyttö, asetukset, tekijät. Näkymäkohtaisia tyylimäärittelyjä, jotka kumoavat teeman, ei saa lisätä; käytä teeman tyyppivariaatioita (`HudPlate`, `Card`, `Plaque`, `PlaqueAlert`, `Slot`, `BloodBar`, `TitleLabel`, `InkLabel` ym.).
- Nahkapaneelit (kullattu sisäreuna, ompeleet, niitit) kehyksinä ja HUD-laattoina, pergamenttikortit sisällölle ja järjestelmäviesteille (tumma muste, `UiStyle.inkify`). Yksi fonttiperhe otsikoille (IM Fell English) ja yksi tekstille (Crimson Pro); väripaletti `UiStyle`-vakioissa.
- **Asettelu:** ruudun skaalaus `canvas_items`/`expand` (peruskoko 1600×900), HUD:n lohkot ovat ankkuroituja kontainereita (tilalaatta, ylä- ja alakeskus, viestiloki), eikä kovakoodattuja sijainteja käytetä. HUD piilotetaan modaalien (valikko, loot, kartta, tauko, kuolema) ajaksi. Asettelu tarkistetaan automaattisesti resoluutioilla 1280×720, 1920×1080, 2560×1440 ja 3440×1440 (`tests/test_ui_layout.gd`, kuvat `debug/ui_layout.tscn` -> `debug/ui_options/layout/`).
- Selkeys on koristeellisuutta tärkeämpää: teksti luettavaa pimeää taustaa vasten, HP, MP, Stamina ja Nälkä palkkeina numeroarvoineen, järjestelmäviestit erottuvat (tärkeät punareunaisella laatalla ja otsikkofontilla). Fontit ja UI-grafiikka vain ilmaisista lähteistä; kirjataan `assets/CREDITS.md`:hen (UI-grafiikka tuotetaan proseduraalisesti).

**Järjestelmäviestit.**
Viestiloki ruudun reunassa, lyhyet ja muodolliset viestit (`[Osaaminen saavutti rajan. ...]`). Uuden taidon tai evoluution avautuminen saa korostetun viestin ja pienen tauon. Tämä on tunnelmalle tärkeämpää kuin grafiikka. Tarinan ja dialogin sävyn tulee sopia tähän tyyliin.

### 5.4 Evoluutio
- Kun taso on katossa, pelaaja voi kehittyä; valintaruudussa näkyvät muodot, joiden ehdot täyttyvät (statit, taidot, teot, valinnat, ehtokieli). Haarat johtavat selvästi erilaisiin pelityyleihin; osa on piilossa kunnes Arviointi tai ehdot riittävät.
- Evoluution voi lykätä (kokemus kertyy talteen). Evoluutio muuttaa ulkonäköä, kasvuarvoja ja tasokattoa ja antaa 1–2 lajitaitoa.
- Evoluutio on avain maailmaan: osa reiteistä vaatii kyvyn, jonka vain tietyt muodot tai taidot antavat (lukitut siirtymät).

### 5.5 Arviointi
Aloitustaito (F-näppäin): taso 1 näyttää nimen, korkeammat tasot statit, taidot, heikkoudet ja lopulta piilotetut haarat. F tutkii myös elottomia asioita (arkut, siirtymät, esineet). Arviointi kehittyy käyttämällä.

### 5.6 Taistelu ja liikkuminen
- **Pelikamera on lähellä ja matalalla** (olkapään korkeus, hieman ylöspäin katsova kulma), jotta maailma tuntuu suurelta; etäisyys ja korkeus skaalautuvat hahmon koon mukaan evoluutioissa (`balance.json` -> `camera`, muodon `appearance.scale`, `core/camera_rig.gd`; testimaailman kameraasemalla vertailu eri etäisyyksistä).
- Reaaliaikainen kolmannen persoonan toiminta, WASD + hiiri; hyppy välilyönti, väistö Q (Stamina; **ei käytössä alusta asti**, ansaitaan; ohjevihjettä ei näytetä ennen sitä), hiipiminen, taidot 1–4, kohteeseen lukitus, E vuorovaikutus, Tab hahmovalikko (Inventaario/Taidot/Asetukset), M kartta, V evoluutio, Esc taukovalikko. **Ohjaintuki puuttuu** (ks. Avoimet tehtävät).
- Osumien painavuus tulee: kevyen ja raskaan iskun selvästä erosta (kevyt kombo päätösiskulla, raskas latautuva panssaroitu isku), kameran tärähdyksestä (`Fx.shake`), vihollisen horjahduksesta (STAGGER), knockbackista (isot viholliset ovat immuuneja) ja vihollisen ennakkovaroituksesta (TELEGRAPH-tila). **Vahinko aggroaa aina:** isku herättää kohteen (myös nukkuvan) ja se taistelee tai pakenee luonteensa mukaan, ei koskaan jää välinpitämättömäksi; taistelun ääni hälyttää saman lajin yksilöt kuuloetäisyydellä (`ecology.json` -> `nest`; testi `tests/test_damage_reaction.gd`). Hitstop on poistettu (`balance.json` → `feel.hitstop` oletuksena pois, koodi tallella). Iskun vaara-alue maassa ei näy oletuksena: sen näkeminen on opittava taito.
- **Taistelu on kallista, välttely kannattavaa (data: `data/survival.json`, logiikka `core/survival.gd`).** HP ei palaudu itsestään: vain syömällä, lepäämällä (Z) ja ansaituilla keinoilla; voitettukin taistelu jättää heikommaksi. **Lepo** palauttaa HP:tä ajan kanssa, mutta lepäävä voi joutua yllätetyksi: todennäköisyys lasketaan maailman tilasta (vuorokausirutiinien mukaan aktiivisten lajien partio- ja ruokailureitit ja pesät, raadot ja veri, valo, äskettäinen melu, kulkijat), ei vakiolla; yllättäjä on aina pesästä lähtevä kulkija, jolla on läsnäolon syy; ennen lepoa tulee epämääräinen vihje paikan turvallisuudesta (ei lukua), vihje voi herättää ennen hyökkäystä (todennäköisyys kasvaa selvityillä levoilla), keskeytetty lepo palauttaa vain osan. **Välttely kasvattaa:** hiipien huomaamatta ohittaminen ja tarkkailu (Arviointi) antavat kokemusta ja osaamista. **Luettava etu:** selustaisku, lajien keskinäiset taistelut ja Arvioinnin uhka-arvio (ylivoimainen/vaarallinen/tasaväkinen/heikompi). **Pako vaatii etua:** takaa-ajajan sitkeys määräytyy lajista ja läsnäolon syystä (reviiriä puolustava luovuttaa reviirin rajalla, nälkäinen ei), ei pelaajan staminasta; samannopeuksisesta ei pääse eroon juoksemalla, vaan etujen avulla (nopeus, koko ja raot/matala katto, näköyhteyden katkaisu ja pimeys, reviirin raja). **Lajien edut** (harvinaisia, ennakkoon varoitettuja, lyhytkantoisia, hitaasti latautuvia; vastakeinot suoja, matala katto, pimeys) ovat datassa. Kaikki iskut ovat väistettävissä liikkumalla (testattu); testi `tests/test_survival.gd`.
- **Pelaaja on saalis (data: `survival.json` -> `hunt`, `chase`).** Nälkäiset lajit (saalistajat kylläisyyden laskiessa alle rajan, muut vain nälkiintyneinä) metsästävät pelaajaa aktiivisesti kuten muitakin saalislajeja; metsästys on läsnäolon syy, ja pelaajan haju (kantama, hiipiessä puolet), ääni ja tuoreet jäljet houkuttelevat. Kylläinen saalistaja on passiivinen. Takaa-ajon pituus syyn mukaan: reviiriään puolustava luovuttaa reviirin rajalla (eikä lähde perään reviirin ulkopuolelle, ei edestakaista vilkuilua), metsästäjä ja nälkäinen jatkavat kunnes saavat kiinni tai pelaaja käyttää jotain etua; sitkeys ei saa pudottaa jahtia näkökantaman sisälle. Pimeys ei tee pelaajasta näkymätöntä: näkökantamalla on alaraja (`balance.json` -> `world.detection.min_sight_frac`), ja kuulo (juoksu, taistelu, syöminen) ja lähihavainto toimivat valosta riippumatta. Mittaus: `debug/hunt_run.tscn` (paikkamerkkipelaaja 10 min, `core/hunt_log.gd`); testi `tests/test_hunt.gd`.
- **Realistisempi käytös (aloitusalueella data tiloittain).** Kylläisyys näkyy käytöksessä: syönyt saalistaja makaa pesällään ja on passiivinen, nälkäinen ottaa riskejä (ei väistä vahvempaa pelaajaa, liikkuu nopeammin, haistaa ja metsästää); Arviointi (F) kertoo tilan. Ääni kulkee käytäviä pitkin, ei kiven läpi (kuulo mitataan navigointireitin pituudella). Haju kulkee ilmavirran mukana (`spaces.json` -> `senses.airflow`, `Survival.wind_at/scent_factor`): myötätuuleen haju kantaa kauemmas, vastatuuleen hiipiminen auttaa. Pelon maisema: saalislaji vaihtaa reittiä (pysyy kotona), kun saalistaja on lähellä päämäärää tai reittiä (`survival.json` -> `fear`). Testi `tests/test_behavior.gd`; testimaailman asemat 12 (kylläisyys) ja 13 (ilmavirta).
- **Hahmot eivät seiso toistensa päällä:** jos hahmon alla on toinen hahmo, se työnnetään vaakasuunnassa sivuun (`actors/separation.gd`, säde kerroksiin 2 ja 4; testattu).
- Hiiviskely on oikea vaihtoehto: viholliset huomaavat pelaajan näön, äänen ja valon perusteella; selustahyökkäys huomaamattomana tekee moninkertaisen vahingon.
- Viholliset: tila-automaatti (idle, vaeltaa, jahtaa, etsii, telegraph, isku, toipuu, horjuu, pakenee, kuollut, metsästää) ja `NavigationAgent3D`. Aggressiivisuus vaihtelee lajeittain (`temper`: aggressiivinen, reviiriään puolustava, passiivinen).
- Asentokerros (`core/posture.gd`, `PostureModifier`): dataohjattu luuston asento (kumara, kallellaan) ilman uusia animaatioita.

### 5.7 Maailman rakenne
- Yksi yhtenäinen pysyvä luolasto, nyt 6 aluetta (suunnitelma 6–10). Yhteydet muodostavat verkon, ei suoraa jonoa; osa reiteistä on portitettu (kyky, taito tai saavutus).
- Makrorakenne on suunniteltu datassa ja sama joka pelikerralla. Kaikki muutokset ovat pysyviä (tuhottu pesä, avattu reitti, kuollut pomo).
- **Siirtymät ovat tunnelin päitä:** umpikujaksi päättyvä tunneli, jonka pimeä aukko vie toiselle alueelle (E). Kun ehto ei täyty, aukon tukkii sortunut kivikasa ja viesti kertoo syyn. Alueet ladataan siirtymän yhteydessä: seuraavat naapurialueet lämmitetään taustasäikeessä ja kohteen luola haetaan välimuistista.
- Kartta on löydettävä avainesine: löytö asettaa `WorldState.flags["map"]`, M avaa alueen kartan (salit, käytävät, kuilut, siirtymät, pelaajan merkki), Esc/M sulkee; ilman karttaa M antaa viestin. Avainesineiden sijoitus: `data/CLAUDE.md`.
- Ympäristökerronta (leirit, jäljet, merkit) vihjaa historiasta ja ulkomaailmasta; tarina kerrotaan sen lisäksi dialogilla (kohta 5.10).

### 5.8 Luolien muoto
Luolien pitää näyttää luonnon muovaamilta; modulaariset laatikkopalat vain rakennetuissa paikoissa.
- **Jokaisella alueella on oma, selvästi erilainen rakenteensa** (ei "yksi iso sali ja pieniä sivuhuoneita" -kaavaa): esim. sokkelomainen, kuilu ja silta, pitkä pylväshalli, ryömintätilat, kerroksellinen torni, ulkoalue. Rakenteet generoidaan skriptillä `tools/gen_regions.js`.
- Vaihteleva mittakaava (ryömintätilat, onkalot, valtavat salit), elävä lattia (rinteet, kielekkeet, kuilut, lammikot), vertikaalisuus pelimekaniikkana, yksityiskohdat sääntöpohjaisesti pinnoille (tippukivet kattoon, sienet kosteisiin kohtiin), alueen oma geologia (väri, kosteus, muodot).
- **Arkut vain aarrehuoneissa.** Arkkujen satunnainen sijoittelu on lopetettu. Aarrehuone on oma suljettu kohtaus modulaarisista paloista (lattia, seinät, katto, oviaukko, eteinen; tiilet tai puu, pylväät, soihdut, rekvisiitta), jonka lattia on tasainen ja jonka keskellä on arkku. SDF kaivertaa sille huonetta isomman tyhjän tilan (`cave.rooms`, reunus 2 m), jottei luolan pinta voi tulla seinien läpi, ja tunneli päättyy oviaukon kehykseen, joka peittää sauman; luolashaderia ei ole huoneen sisällä. Huoneet ovat kiveä (ei puutyyliä), tunnelin suu sulautuu kivikasalla. Huonevariaatiot kootaan palojen yhdistelminä (`data/rooms.json`, `TreasureRoom.pick_variant`; testi `tests/test_treasure_rooms.gd`). Huoneet vaihtelevat kooltaan, tyyliltään, koristelultaan ja pylväiden/soihtujen määrältä. Pesien aarteet ovat pesässä, eivät satunnaisesti lattialla. (Lukitus ja vartiointi eivät ole vielä toteutettu.)
- **Sijoittelu:** esineen, pesän osan ja rakennelman lattia mitataan sen pohjan alueelta useasta pisteestä (keskipiste ja neljä kulmaa, `core/placement.gd`), ei yhdellä pisteellä. Jos korkeusero on liian suuri (yli 0,12 m), paikka hylätään; esine upotetaan 3 cm lattiaan ja sauma peitetään siirtymävyöhykkeellä (`world/seams.gd`). Lattia haetaan oikealta kerrokselta korkeusvihjeellä (`Region.floor_near`). Kaikkien mallien origo on mallin pohjassa; poikkeukset korjataan sijoituksessa (`Outdoor._base_offset`). Testi (`tests/test_placement.gd`) tarkistaa, ettei mikään sijoitettu kohde leiju yli 0,30 m eikä uppoa yli 0,35 m. **Kaikki lattialla lepäävän solmun sijoittelu kulkee `Placement.settle_node`/`rest_y`:n kautta** (pesä, aarrehuone, maamerkki, ulkoalue, ajonaikaiset pudotukset ja aarrekasat); `tests/test_placement_physical.gd` mittaa ne oikeaa törmäyspintaa vasten (ei SDF:ää), myös ulkoalueen ja ajonaikaiset.
- Irtoesineet sijoitetaan vain tasaisille paikoille ja kiinnitetään lattiaan raycastilla (`RegionGen.is_flat`, `Pickup._snap_to_ground`); arkut sijoitetaan seinän koloihin.

- **Uniikit tilat (aloitusalue valmis, muille alueille vasta hyväksynnän jälkeen).** Jokainen merkittävä tila on suunniteltu kohtaaminen, joka määritellään datassa kahdeksalla kerroksella (`data/spaces.json`): tehtävä pelissä (lepo, hiiviskely, taistelu, reitinetsintä, näköala, pako), pääpiirre ja 2–3 tukipiirrettä eri luokista (geologia, vesi, eliöt, historia, ilmiö), ensivaikutelma (pääpiirre näkyy sisäänkäynniltä), pelillinen rakenne (≥2 reittiä, suojat, tähystys, vaarat, pakoreunat), aistit (ääni, valo, ilmavirta, lattia → askelääni), tarina, muutos (ehtokielellä) ja rytmi (naapuritilat eroavat koon tai sävyn mukaan) sekä yhden lauseen muistettava kuvaus. Pääpiirteet ovat geometriaa (`tools/gen_regions.js` lukee spaces.json:n ja rakentaa ne SDF-primitiiveinä: kuilu, pylväät, kupoli, areena, sortuma, tippukivet, kielekkeet, allas), tilat yhdistävät vaihtelevat käytävät (ryömintä, kiipeily, vesi). Testi `tests/test_spaces.gd`; kuvat sisäänkäynneiltä `debug/space_shots.tscn` -> `debug/spaces/`.
- **Valaistus.** Pimeä luola on oletus. Värikristallit ovat harvoja, harkittuja korostuksia (tällä hetkellä kahdella alueella), eivät tasainen valonlähde. Valon pitää kertoa jotain: pesien tulet, aarrehuoneiden soihdut, harvat hehkuvat kohdat. Pelaajalla on heikko oma valo (`balance.json` -> `world.player_light`), jotta lähiympäristö on aina riittävän näkyvissä. **Havainto riippuu valosta** (`core/detection.gd`, `balance.json` -> `world.detection`): pelaajan valotaso (oma valo + lähellä olevat soihdut, tulet ja hehkut) kertoo vihollisen näkökantamaa. Pimeässä pysyminen ja oman valon himmentäminen hiipiessä (C) lyhentävät kantamaa, soihtujen ja tulien ääressä pelaaja näkyy kauemmas. Kuulo ja lähihavainto eivät riipu valosta. Bottiajo (`debug/bot_run.tscn`) tulostaa havaintokantamat eri tilanteissa.

### 5.9 Ekosysteemi, ryhmittymät, kuolema ja ulkomaailma
**Ekosysteemi ja pesät.** Viholliset eivät synny tyhjästä: jokaisella lajilla on pesä ja reviiri, rutiinit (saalistus, partiointi, ruoanhaku, lepo yöllä pesässä, puolustus) ja ravintoketju (alussa pelaaja on saalis; pelaajan arvo ketjussa nousee muodon mukana ja näkyy vihollisten väistelynä, pakenemisena tai varovaisuutena). Populaatiot ovat dynaamisia, ja pelaajan teot näkyvät myöhemmin. **Pesät ovat tarinallisia kohtaamisia omissa tiloissaan** (kammio tai huone, ei avoin rakennelma salissa): jokainen pesätyyppi on kohtaus, joka sopii lajin käytökseen (väijytys, nukkuva johtaja, hälyttävä lauma, kivenä seisovat vartijat, munia vartioiva emo). Väijytykset ja heräämiset varoitetaan etukäteen vihjeillä (ääni, pöly, tärinä), jotta yllätys tuntuu jälkikäteen reilulta; hiipimällä pääsee pidemmälle, tuhottu pesä ei väijytä, ja tilasta näkee ympäristökerronnan avulla, kuka siellä asuu. Pesä on lisäksi isoja, rakennettuja kohteita, joista näkee heti, kuka siellä asuu (lajikohtainen visuaalinen kieli: leiri tulisijoineen, seitit ja kotelot, luut ja oljet, kivipiiri, oksa- ja luupesä). Jokaisella pesällä on kiinteä paikka datassa ja tasainen kaiverrettu alusta SDF:ssä (`cave.platforms`); mikään osa ei saa upota lattiaan tai leijua (testattu). Pesissä on vartijoita, johtaja ja aarre; pesän tulet ja hehkut ovat osa alueen valaistusta.

**Läsnäolon syy (pakollinen).** Jokaisella viholliselle on syy ja ankkuri (`data/presence.json`, `core/presence.gd`, `Enemy.set_presence`): asuminen, vartiointi, ruokailu, partiointi, metsästys, raadonetsintä, muutto, ryöstöretki. Ketään ei synny ilman syytä. Pesän asukkaat ja vartijat saavat syyn pesästään; pesän ulkopuoliset yksilöt (kulkijat) syntyvät simulaation tapahtumista (ylikansoitus, nälkä, sota, tuhoutunut pesä), jotka on kirjoitettu ehtokielellä (`stat`-lähteet: pressure, hunger, at_war, ruined; vuorokohtainen `roam_hour`, myös abstrakti simulaatio ja `catch_up`). Kulkija irtoaa pesän populaatiosta, matkaa ankkurille, oleilee siellä ja palaa kotiin tai poistuu aikarajan jälkeen; poistuja katoaa alueelta perille päästyään. Käytös näkyy pelissä (matka ja oleilu ankkurilla), Arviointi taso 3 kertoo syyn. Testi `tests/test_presence.gd`; bottiajo (`debug/bot_run.tscn`, `debug/eco_run.tscn`) raportoi syyjakauman.

**Pesät aloitusalueella (harvinaisia ja realistisia; muille alueille vasta hyväksynnän jälkeen).** Pesiä on vähän (3 asuttua ja 1 hylätty 8 tilassa), eikä yksikään ole salin keskellä: pesä on sivukammiossa tilan seinän vieressä, ja paikka valitaan lajin elinympäristön tarpeiden perusteella (`ecology.json` -> `species.<laji>.habitat`: suojaisuus, pimeys, lämpö, kiinnittymispinnat, korkeus, vesi lähellä, etäisyys saalistajista; tilojen ominaisuudet `spaces.json` -> `attrs`). Pesätyypit: kolo, yhdyskunta, orsi, leiri, ei pysyvää pesää. Pesällä on vyöhykkeet (makuu, ruoka ja tähteet, jätökset, vartio sisäänkäynnillä), jotka asettuvat kammion muodon mukaan (ei kiinteää ympyrää), ja jäljet johtavat pesältä ruoka- ja vesipaikalle (tiheämmin pesän lähellä) sekä reviirin rajan merkit; reitit päättyvät yhteisille paikoille (vesi), joissa lajit kohtaavat. Elinkaari: uusi -> vakiintunut (24 h) -> hylätty (tyhjä 48 h), tuhottu -> vallattu (vahva naapurilaji, 12 h). Hylätyt pesät ovat ympäristökerrontaa ja riskialttiita lepopaikkoja (`Survival.rest_risk`). Testi `tests/test_nests_r1.gd`.

**Harvinaisuus.** Vahvat ja erikoiset lajit ovat yksittäisiä kohtaamisia (pesässä enintään 1 yksilö, johtaja vain todennäköisyydellä), tavalliset lajit ovat yleisiä. Sama maailma ei tarjoa samaa vahvaa kohtaamista joka pelikerralla.

**Vihollisten sijainti.** Viholliset ovat oletuksena pesässään tai sen välittömässä läheisyydessä (reviirin vaellussäde pieni, `ecology.json` -> `nest.territory`). Käytävillä liikutaan vain tarkoituksella ja luettavasti: asukkaat kulkevat kiinteää reittiä pesältä ruokapaikalle ja takaisin (`route`), ja saalistajat metsästävät saalislajien pesiltä. Ei satunnaista vaeltelua käytävillä. Populaatio ei levity satunnaisesti: asukkaat syntyvät pesän alustalle. Kaukana olevat alueet simuloidaan abstraktisti (1 pelitunti, `Ecosystem.catch_up`).

**Ryhmittymät.** Nyt 4 (suunnitelma 4–6). Suhteet toisiinsa, maine pelaajaan (−100…100; kynnykset vihamielinen/ystävällinen/liittolainen), maineeseen vaikuttavat teot, laji ja nykyinen muoto. Ryhmittymät toimivat myös ilman pelaajaa (ryöstöt, reviirien muutokset). Pelaaja voi antaa lahjoja (G, vain sosiaaliset lajit) ja uhkailla (H). Sosiaalinen vuorovaikutus laajenee dialogilla (kohta 5.10). **Seuraajat (jäsenet seuraavat pelaajaa taisteluun) on poistettu pysyvästi eikä niitä palauteta ilman käyttäjän nimenomaista pyyntöä.**

**Kuolema ja jatkuvuus.** Kuollessaan pelaaja aloittaa uutena heikkona goblinina samassa maailmassa. Maailma ei nollaudu: pesät, suhteet, reitit ja jäljet säilyvät. Edellisen hahmon ruumis ja kaksi parasta varustetta jäävät kuolinpaikalle (T poimii ruumiin ja esineet talteen). Maine periytyy osittain, nähdyt evoluutiohaarat näkyvät harmaina ("muistot") ja osa osaamisesta periytyy. Jatkuva autosave; vanhaa tallennusta ei voi ladata kuoleman kumoamiseksi.

**Ulkomaailma.** Pelin myöhäinen, rajattu alue (v1: 1–2 aluetta; nyt 1), joka kontrastoi luolastoa ja jonka olemassaolosta vihjataan koko pelin ajan. Toteutus: pehmeästi kumpuileva maasto (sama SDF kuin luolissa, tasaiset vyöhykkeet rakennuksille), ruoho- ja hiekkamateriaali korkeuden mukaan, päivänvalo ja taivas, metsä ja pienkasvillisuus siemenluvusta (MultiMesh, puille törmäys, ruohon näkyvyysraja suorituskyvyn vuoksi) sekä kylä, jonka talot kootaan modulaarisista paloista. Kylä liittyy ryhmittymiin ja tulevaan dialogijärjestelmään (asukkaat: alueen sosiaalinen laji; dialogi toteutetaan kohdan 5.10 mukaan).

### 5.10 Tarina ja dialogi (uusi, EI vielä toteutettu)
- **Rajaus:** dialogi ja kaikki sanallinen vuorovaikutus ovat vain harvoilla älykkäillä, sosiaalisilla lajeilla, joilla on selvä syy kommunikoida (ryhmittymä, kauppa, neuvottelu; data: `ecology.json` -> `communicates`, `Ecology.communicates`, testi `tests/test_communication.gd`). Kaikkien muiden lajien kanssa vuorovaikutus on pelkkää käytöstä: hyökkää, väistää, pakenee tai jättää rauhaan pelaajan muodon, vahvuuden ja ravintoketjuaseman mukaan (kohta 5.9). Pomot ja pedot eivät puhu.
- Pelissä on kevyt pääjuoni, joka johtaa kohti ulkomaailmaa ja kytkeytyy ryhmittymiin ja maailman historiaan. Juoni ei saa estää vapaata tutkimista eikä sukupolvi-kuolemaa: maailma ja juoni jatkuvat uuden goblinin kanssa.
- Kommunikoivien lajien avainhahmoilla on dialogi, jossa on 2–3 valintaa. Valinnat vaikuttavat maineeseen, ryhmittymien suhteisiin, `WorldState`-lippuihin ja mahdollisesti evoluutioehtoihin.
- Dialogi reagoi pelaajan nykyiseen muotoon, maineeseen ja sukupolvihistoriaan ("se goblin" muistetaan).
- Tekninen periaate: dialogi on dataa (`data/dialogue.json`), ehdot ja seuraukset käyttävät samaa ehtokieltä (`core/conditions.gd`), tapahtumat kulkevat `Events`-väylän kautta, koodissa ei ole repliikkejä eikä hahmojen nimiä. Dialogi-UI sopii nykyiseen tyyliin (`ui/ornate_panel.gd`, `ui/ui_style.gd`); dialogin aikana peli on pausella kuten loot-ikkunassa.
- Ei ääninäyttelyä. Intro pysyy ilman dialogia ja kertojaa (tunnelma, ks. docs/decisions.md).
- Vaiheistus (ks. Avoimet tehtävät): 1) dialogijärjestelmä ja yksi hahmo, 2) pääjuonen runko, 3) loput hahmot kommunikoiville lajeille.

### 5.11 Aloitusnäyttö, intro ja uusi sukupolvi
- **Aloitusnäyttö:** elävä 3D-luola taustalla (kamera liikkuu, sumua, valoja), pelin nimi logona (nimi on yhä valitsematta; agentti ehdottaa 3–5 vaihtoehtoa paljastamatta sisältöä), häivytykset. Valikko: **Pelaa / Testaa / Asetukset / Tekijät / Lopeta** (hiiri, näppäimistö, ohjain). **Pelaa** avaa maailmalistan: tallennetut maailmat (nimi, sukupolvi, viimeksi pelattu), Jatka valitulla, Poista (varmistus) ja Uusi maailma; maailmoja voi olla useita (kumoaa aiemman "yksi maailma" -linjan), ja jokaisella on oma tallennus kansiossa `user://worlds/<id>/` (`core/worlds.gd`). Sukupolvi-kuolema on maailmakohtainen: maailman oman tallennuksen palautus kuoleman kumoamiseksi ei ole mahdollista. **Testaa** vie suoraan erilliseen testimaailmaan (`testworld/`): oma kohtaus ilman WorldStatea, maailmatallennusta tai ekosysteemiä, jossa on vain sen hetken testattavat asemat (jokainen testaa yhtä järjestelmää, oletuksena paikkamerkkisisällöllä; oikeaa sisältöä vain jos testi vaatii sen, ja vain kyseisen kohteen). Kun käyttäjää pyydetään testaamaan jotain, asemat päivitetään (`TestWorld.STATIONS`), vanhentuneet poistetaan ja testattava järjestelmä kerrotaan järjestelmätasolla. Testaa-painike näkyy vain kehitysversiossa (`OS.is_debug_build()`), ei release-viennissä.
- **Intro (herääminen):** 46 s, ohitus pitämällä näppäintä pohjassa, tehty moottorilla, ei dialogia eikä kertojaa. Alkaa goblinin silmien tasolta hahmon vierestä: ensin vain äänet ja sumea, lähes pimeä kuva, aistit palaavat vähitellen (tarkkuus, valo), katse nousee valtavaan kattoon ja hahmo nousee; päättyy täsmälleen pelikameran asentoon (`Intro.camera_state`, `CameraRig`), jonka jälkeen peli alkaa lyhyellä häivytyksellä. Kameran reitti ei mene geometrian sisään (testi `tests/test_intro.gd` tarkistaa koko reitin pallokyselyillä). Intro valaistaan erikseen (viileä täytevalo kameran mukana + korotettu ympäristövalo), joten pimeä tunnelma säilyy mutta kuva on luettava. Testimaailman asemasta intron voi katsoa uudelleen. Intro peittää latauksen: luolat lämmitetään taustasäikeessä (`ui/intro.gd`); generointisäie ei koske kohtauspuuhun. Kontrollit opetetaan ensimmäisinä peliminuutteina vihjeillä, ei introssa.
- **Uusi sukupolvi:** vaatimus 5–10 s herätysjaksosta (vaihtelee syntymäpaikan mukaan, vihje että maailma muistaa, ohitettavissa). Ei vielä toteutettu: kuoleman jälkeen ruutu latautuu uudelleen suoraan.

## 6. Tekninen arkkitehtuuri

Godot 4.7.2, GDScript, Forward+. Tekstimuotoiset `.tscn`/`.tres` mahdollistavat kohtausten muokkauksen ilman editoria.

### 6.1 Periaatteet
- Pelilogiikka erotettu esityksestä: `core/` on solmuista riippumatonta ja testattavaa.
- Kaikki sisältö on dataa (`data/*.json`), validoidaan latauksessa (`DataDB`). Koodissa ei ole sisällön nimiä. Tasapainoluvut ovat `balance.json`:ssa.
- Tapahtumaväylä: autoload `Events` (esim. `attacked`, `sneak_attack`, `ate`, `took_damage(type)`, `counter`, `message`, `loot_opened`). Osaaminen ja evoluutioehdot kuuntelevat sitä; uusi toistolla avautuva taito vaatii vain datarivin.
- Ehtokieli: JSON, esim. `{"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}`.
- Pelitila serialisoitavissa (`user://`), satunnaisuus siemenlukuun perustuvaa.
- Hahmot ovat `CharacterBody3D`; animaatiot `AnimationPlayer`/`AnimationTree`; pelaajamalli on riggattu goblin (`assets/goblin`), jonka animaatiot ovat Universal Animation Library -pohjaisia ja retargetoitu (`actors/goblin_rig.gd`); osa vihollisista käyttää samoja animaatioita (`ual`-lippu mallidatassa). Varusteet näkyvät hahmolla `BoneAttachment3D`-osina.

### 6.2 Luolageometria
- Alueen luola määritellään datassa primitiiveinä: `halls` (soikiot), `tubes` (putket), `pits` (kuilut), `solids` (kallio takaisin ilmaan), `areas` (asutusalueet: populaatio, esineet ja arkut sijoitetaan niihin; jos tyhjä, käytetään `halls`) ja kohina. Niistä lasketaan SDF (`core/cave_sdf.gd`) ja pinta surface nets -algoritmilla chunkeittain (`core/surface_nets.gd`, `world/cave_world.gd`); törmäysmuodot chunkeittain; tulos välimuistiin levylle.
- Triplanar-shaderi (`world/cave_rock.gdshader`), lattia/seinä/katto valitaan kaltevuuden mukaan. Navigointiverkko leivotaan ajonaikaisesti staattisista törmäysmuodoista. Valonlähteitä rajataan suorituskyvyn takia.
- `tools/gen_regions.js` tuottaa alueiden luolat, aloituspisteet, valot, maamerkit ja siirtymäkoordinaatit. Muodon muutokset tehdään skriptiin, ei käsin JSONiin.

### 6.3 Maailman simulointi
- `WorldState` on yksi serialisoitava rakenne: alueiden tila (pesät, populaatiot, esineet, arkut, jäljet), ryhmittymien suhteet ja maine, liput, pelikello (90 s = 1 h), sukupolvi.
- Lähin alue ajetaan täysin; muut abstraktisti `core/ecosystem.gd`/`core/factions.gd`-logiikalla. Simulaatio on deterministinen ja testattava ilman grafiikkaa; `debug/eco_run.tscn` ajaa satoja tunteja ja raportoi tasapainon.

### 6.4 Tiedostorakenne
```
project.godot, export_presets.cfg
autoload/   events, game_state, data_db, fx, sfx, input_setup
core/       solmuton logiikka: skills/skill_set, progression, vitals, stats, conditions, run_state,
            equipment, posture, meta, save, settings, playtest_log, world_state, ecology, ecosystem,
            factions, presence, sim, cave_sdf, surface_nets, region_gen
data/       SISÄLTÖ (spoilereita): skills, evolutions, monsters, items, equipment, regions, factions,
            ecology, posture, models, cave_test, balance (.json), lore.md   [+ dialogue.json myöhemmin]
actors/     player/, enemies/ (enemy, enemy_model, attack_zone), goblin_rig, pickup, posture_modifier
world/      world, region, cave_world, transition, nest, chest, landmark, remains, props, test_hall
ui/         hud, start_screen, intro, character_menu, map_view, item_icon, ornate_panel, ui_style, crosshair, damage_number
assets/     mallit, animaatiot, tekstuurit, äänet + CREDITS.md
debug/      kuvaus- ja bottiajokohtaukset (bot_run, eco_run, *_view, *_shot)
tools/      godot.cmd, gen_regions.js, rig_goblin.py, blend_to_glb.py, export_for_mixamo.py
tests/      GUT-testit (core/ ja pelikulku)
docs/       decisions.md, archive/
build/      Windows-vienti (ei gitissä)
```
`mixamo_export/` ja `build/` ovat gitignoressa. Vanhaa web-prototyyppiä ei ole repossa (poistettu, ks. päätösloki).

### 6.5 Testaus
Agentti ajaa importin ja GUT-testit jokaisen muutoksen jälkeen. Alueiden rakenteen tarkistaa `tests/test_region_layout.gd` (aloituspisteet, siirtymät, saapumispisteet ja vartijat seisottavissa, asutusalueita ≥3, kartta löytyy arkusta); alueiden koordinaatteja käyttävät testit (ekologia, pelikulku, maailmatila) on päivitettävä, kun `gen_regions.js` muuttuu. Hahmon ohjaus testataan epätasaisella maalla (rinteet, kielekkeet, kameran törmäys). Bottiajo (`debug/bot_run.tscn`) raportoi ajan ensimmäiseen evoluutioon ja haarojen jakauman.

### 6.6 Assetit ja lisenssit
Nyt kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta **jokaisen assetin lisenssi kirjataan `assets/CREDITS.md`:hen** luokituksella ✅ (kaupallinen käyttö sallittu) / ⚠️ (vain ei-kaupallinen tai epäselvä) / ❓ (lähde tuntematon), jotta tiedetään, mitkä pitää vaihtaa ennen julkista tai kaupallista julkaisua (ilmainen Steam-julkaisu harkinnassa). Tekoälyllä generoidut mallit (esim. Hugging Facen image-to-3D) kirjataan omaan kohtaansa: työkalu, mallin lisenssi ja käyttöehdot, lähdekuva. Valmiita ja tekoälymalleja saa käyttää rinnakkain vain, jos yhtenäinen tyyli säilyy (materiaali, värimaailma, mittakaava). Jos lataus vaatii selainta tai kirjautumista, pyydä käyttäjää lataamaan tarkka tiedosto ja kerro kansio; kuvaile tarvittavat assetit vain teknisesti, spoilaamatta käyttöä.

## 7. Live-testauksen prosessi
Käyttäjä antaa palautteen tunteina (mikä oli tylsintä, paras hetki, oliko kuolema reilu, halusiko jatkaa, bugit), agentti kääntää sen 1–3 konkreettiseksi muutokseksi ja kertoo ne spoilaamatta. Tasapainomuutokset `balance.json`:iin ja bottiajo perään. Mekaniikkapalautteeseen korjataan järjestelmä, ei vain numeroita. Peli kirjaa kierrokset `user://playtest-log.json`-tiedostoon (`core/playtest_log.gd`: kesto, kuolinsyy, taso, polku, taidot, siemen). **Debug:** F8-bugiraportti on toteutettu (F8 ottaa kuvakaappauksen ensin, pysäyttää pelin ja avaa lyhyen tekstikentän teeman tyylillä: Enter tallentaa raportin tekstin kanssa, Esc ilman tekstiä; raportti sisältää kuvan, pelaajan sijainnin, kameran suunnan, alueen, siemenen, ajan ja tekstin kansiossa `user://bugreports/<aika>/`, ruudulle tulee vahvistus; `ui/bug_prompt.gd`; `debug/bug_list.tscn` listaa kaikki raportit (aika, alue, teksti); `debug/bug_open.tscn` näyttää tekstin avatessaan; `core/bug_report.gd`; raportin sijainnin avaa pelissä `debug/bug_open.tscn -- [kansio]`, oletuksena uusin raportti; testi `tests/test_bugreport.gd`); F9-debugtilaa ei ole toteutettu; debug-työkalut ovat `debug/`-kohtauksia (kuvaus, botit). Debug ei saa näyttää evoluutiopuuta käyttäjälle.

## 8. Nykytila (17.11.2026)

Alkuperäiset vaiheet 0–6 on toteutettu ja vaihe 7 osittain; alkuperäinen vaiheistus on arkistossa (`docs/archive/`). Järjestelmätasolla:
- Liikkuva goblin, taistelu, väistö, hiiviskely, tila-automaatilla ja navigoinnilla toimivat viholliset (13 lajia), 3 pomoa.
- Taso, osaaminen, 38 taitoa (4 piilotettua, 4 yhdistymistä), Arviointi, järjestelmäviestit, HUD, tallennus ja autosave.
- Evoluutio: ehtokieli, evoluutioruutu, 10 muotoa 4 tasolla (tasot 0–3), 1 data-merkitty piilotettu haara; nälkä, syöminen, esineet, varustejärjestelmä (5 paikkaa, näkyvät hahmolla, ikonit, arkut/loot-ikkuna).
- Pysyvä maailma: 6 aluetta, tunnelinpäätiin perustuvat siirtymät (3 portitettua), `WorldState`, alueiden lataus ja taustalämmitys, kartta, pesät/reviirit/rutiinit/populaatiot, abstrakti simulaatio, sukupolvi-kuolema (ruumis, tavarat, talteenotto), 4 ryhmittymää (suhteet, maine, lahjat, uhkailu, ryöstöt).
- Rakennetut kohteet: kiinteät pesät lajikohtaisine rakennelmineen ja tasaisine alustoineen, 8 aarrehuonetta (arkut vain niissä), kiinteät asukasreitit, harvat kristallit ja pelaajan heikko valo; UI: nahka ja pergamentti -teema (`ui/rpg_theme.tres`).
- Maamerkit: leirit, kivet ja 2 patsasmallia (GLB, törmäys, F tutkii).
- Ulkoalue: maasto, päivänvalo, metsä, ruoho ja 5 talon kylä (`world/outdoor.gd`); Tekijät-ruutu lukee erillistä pelin tekijäluetteloa (`assets/CREDITS_GAME.md`).
- UI: aloitusnäyttö, intro (taustalämmitys), taukovalikko, hahmovalikko, asetukset, äänet (CC0), asentokerros, Windows-vienti (`build/Goblin.exe`, päivitetty 17.11.2026; vie komennolla `--export-release "Windows" build/Goblin.exe` suoraan konsoli-exellä, ei `cmd //c`-kääreen kautta, jolloin lainausmerkit katoavat).
- Äänet: tiedostot nimetty `<tunnus>_<n>_<lisenssi>` (`assets/audio/sfx/`, `assets/audio/mood/`; variaatiot kuuluvat samaan tunnukseen, automaattinen lataus `Sfx`), tapahtumakytkennät datassa (`data/audio.json`: tunnelmat alueittain, askelpinnat, lajien äänet, hengitys, pisarat, nuotio); jokainen tiedosto kirjattu CREDITS.md:hen (`tests/test_audio.gd`). Yksi ⚠️-ääni (ei-kaupallinen nuotioääni) vaihdetaan ennen julkaisua.
- F8-bugiraportti ja avaustyökalu (ks. kohta 7). Vesialtaat ovat loivareunaisia SDF-painaumia (`cave.basins`, syvyys enintään 1 m).
- Koko näyttö: oletuksena päällä, F11 ja valintaruutu asetuksissa (`core/settings.gd`, tallentuu).
- Pelikamera (lähellä, matalalla, skaalautuu koon mukaan) ja uusi herätysintro (46 s, kameran reitti testattu).
- Pelaaja saaliina: nälkä/kylläisyys, haju-, ääni- ja jälkimetsästys, reviirin raja ilman vilkuilua, pimeän näkökantaman alaraja; takaa-ajomittaus (aloitusalue, 10 min): ennen 97 jaksoa mediaani 0,0 s, jälkeen 16 jaksoa mediaani 15,7 s.
- Taistelun hinta ja välttely: väistö ansaittava, lepo ja yllätys, takaa-ajon sitkeys syystä, 2 lajietua vastakeinoineen, uhka-arvio Arvioinnissa (ks. 5.6).
- Läsnäolon syy: 8 syytä, 4 simulaatiotapahtumaa, kulkijat pesän ulkopuolella (ks. 5.9).
- Testit: 268 testiä (fast 88, slow 180; ajo noin 16 min), kaikki läpi (17.11.2026, ajettu `tools/godot.cmd`-kääreellä); `lore.md` on olemassa mutta lyhyt (9 riviä).

## 9. Avoimet tehtävät (prioriteettijärjestyksessä)
000. **Assettien tyyliluokitus tehty (CREDITS.md, Tyyliluokitus):** testialueelle ei otettu uusia assetteja. Avoimet: arvioi pelissä, sopiiko goblinin tekstuuri tyyliin (muuten uudelleenvärjäys tai korvaaja; mallia ei poisteta ilman korvaajaa), ja tummennetaanko Medieval-laastiseinien vaalea sävy. Muiden alueiden assettivalinnat tehdään tyylin viennin yhteydessä.
00. **Tyylisuunnan jatko (odottaa käyttäjän hyväksyntää):** aloitusalue (r1) on viety tyylitellyksi (`debug/style_slice/`, `debug/style_slice.tscn`). Kun käyttäjä on testannut ja hyväksynyt, vie tyyli muille alueille (`cave.look` ja pehmeämpi `cave.noise` kullekin alueelle, alueen geologia sävyinä), päivitä ulkomaailman paletti ja valaistus, poista käyttämättä jäävät realistiset tekstuurit (`assets/rock/`: Rock030, Gravel021, dark_rock_02, aerial_grass_rock, coast_sand_01; kirjaa CREDITS.md:hen) ja vanha `cave_rock.gdshader`. Pesien telttojen ja muiden proseduraalisten rakennelmien viimeistely (nyt yksinkertaisia muotoja) sekä SDFGI:n harkinta suorituskyvyn mukaan ovat auki.
0. **UI-tyylin viimeistely:** teema on käytössä HUD:ssa ja hahmovalikossa (tarkistettu kuvista); aloitusnäyttö, intro, evoluutioruutu, taukovalikko, loot-ikkuna, kartta ja kuolemaruutu käyttävät teemaa mutta niiden ulkoasua ei ole tarkistettu kuvista. Pelissä ei vielä tarkistettu: tekstien luettavuus liikkeessä ja viestilaattojen sijoittelu.
0b. **Aarrehuoneiden lukitus/vartiointi ja pesien yöreitit:** huoneet eivät ole vielä lukittuja tai vartioituja; reitit ovat yksinkertainen pesä-ruokapaikka-kierto.
1. **Tarina ja dialogi (laaja versio, kohta 5.10)**, vaiheittain: (a) dialogijärjestelmä + yksi hahmo (`data/dialogue.json`, `Events`-signaalit, dialogi-UI, ehdot/seuraukset ehtokielellä), (b) pääjuonen runko ja `lore.md`:n laajennus, (c) loput avainhahmot vain kommunikoiville lajeille (ei kaikille ryhmittymille). Pelattavuus säilyy joka vaiheessa.
2. **Lisenssiauditointi:** päivitä `assets/CREDITS.md` luokituksella ✅/⚠️/❓ ja kirjaa tekoälymallien kohta. Selvitä ⚠️/❓-assettien lähteet ennen julkaisua.
3. **Evoluutiopuun ja ryhmittymien tarkistus:** puun muotomäärä (10) ylittää alkuperäisen 6–8:n tavoitteen; päätä pidetäänkö se. Tarkista, onko jokin haara tai ryhmittymämekaniikka riippuvainen poistetusta seuraajamekaniikasta.
4. **Uuden sukupolven herätysjakso (5–10 s)** ja kuoleman jälkeinen siirtymä.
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
