# Goblin-evoluutiopeli – suunnitelma (CLAUDE.md)

Päivitetty 17.11.2026. Lähde: suunnitelmadokumentti https://claude.ai/artifact/KWDTA8omWTYCHLbSBsk8zk

## Ohje Claude Code -agentille

Tämä dokumentti on pelin arkkitehtuuri- ja suunnitteluohje. Toteutat pelin tämän pohjalta. Käyttäjä on pelaaja ja live-testaaja, ei sisällön suunnittelija.

**Spoilerisääntö (tärkein sääntö):** käyttäjä ei halua tietää pelin sisältöä etukäteen. Kirjoita kaikki evoluutiot, taidot, viholliset, esineet ja salaisuudet itse datatiedostoihin kohdan "Sisällön suunnittelusäännöt" mukaan.

- Älä näytä, listaa tai tiivistä sisältöä käyttäjälle chatissa, commit-viesteissä tai README:ssä.
- Raportoi muutokset järjestelmätasolla, esim. "lisätty 2. evoluutiotason haarat (3 kpl)". Älä kerro, mitä ne ovat.
- Jos tarvitset käyttäjältä sisältöpäätöksen, muotoile kysymys niin, ettei se paljasta mitään ("tuntuiko alkuvaihe liian hitaalta?"). Älä kysy "haluatko tulielementin goblinille?".
- Pidä sisältö `data/`-kansiossa. Käyttäjä ei avaa sitä.

**Työtapa:** toteuta yksi vaihe kerrallaan (kohta "Vaiheistus"). Jokaisen vaiheen lopussa pelin on oltava pelattava. Testaa itse ennen kuin pyydät käyttäjää pelaamaan. Kun suunnitelma ja käyttäjän palaute ovat ristiriidassa, palaute voittaa pelituntuman osalta ja suunnitelma arkkitehtuurin osalta.

**Suunnanmuutos 15.11.2026:** peli tehdään Godot 4:llä reaaliaikaisena 3D-pelinä, ei selaimen ruudukkopelinä. Repossa oleva Vite- ja TypeScript-prototyyppi on käyttökelvoton pohjaksi. Siirrä se kansioon `_old_web_prototype/` ja aloita Godot-projekti repon juureen. Data- ja ehtokieliajattelun voi kopioida sieltä. Vanha suunnitelmatiedosto `CLAUDE.md.md` on vanhentunut, siirrä sekin samaan kansioon.

**Suunnanmuutos 16.11.2026:** irrallisista kerroksista ("läpäise taso, laskeudu") luovutaan. Tilalle tulee pysyvä ja yhtenäinen maailma, jossa on alueita, pesäekosysteemi ja ryhmittymät (kohdat "Maailman rakenne", "Ekosysteemi ja pesät", "Ryhmittymät" ja "Kuolema ja jatkuvuus"). Satunnainen vihollisten syntyminen poistetaan kokonaan. Tee nykyiselle koodille uudelleenjärjestely vaiheessa 4 ennen uusia ominaisuuksia. Taistelu, taidot ja evoluutio säilyvät ennallaan.

**Päivitys 17.11.2026 (alueiden rakenne, siirtymät, kartta):**
- Jokaisella alueella on oma, selvästi erilainen rakenteensa (ei "yksi iso sali ja pieniä sivuhuoneita" -kaavaa). Luolat generoidaan `tools/gen_regions.js`-skriptillä (`node tools/gen_regions.js`), joka kirjoittaa `data/regions.json`:n `cave`-, `spawn`-, `lights`-, `landmarks`- ja siirtymäkoordinaatit. Muutokset alueiden muotoon tehdään skriptiin, ei käsin JSONiin.
- `cave.areas`: asutusalueet (soikiot), joihin populaatio, esineet ja arkut sijoitetaan (`RegionGen.pick_floor`). Jos `areas` on tyhjä, käytetään `halls`-listaa.
- Siirtymät ovat tunnelin päitä, ei portaaleja: umpikujaksi päättyvä tunneli (`pos` = tunnelin pää, `inward` = suunta alueelle päin, `arrive` = saapumispisteen etäisyys sisäänpäin). Aukko on pimeä; kun reitin ehto (`requires`) ei täyty, sen tukkii sortunut kivikasa (`world/transition.gd`). Vuorovaikutus E:llä.
- Kartta: löydettävä esine (avainesine `{"kind":"key","id":"map"}` arkussa, jonka alueella on `map_chest`). Löytö asettaa `WorldState.flags["map"]`. M avaa alueen kartan (`ui/map_view.gd`: salit, käytävät, kuilut, siirtymät, pelaajan merkki), Esc tai M sulkee. Ilman karttaa M antaa viestin.
- Irtoesineet sijoitetaan vain tasaisille paikoille (`RegionGen.is_flat`) ja kiinnitetään lattiaan raycastilla (`Pickup._snap_to_ground`).
- Testit: `tests/test_region_layout.gd` tarkistaa, että aloituspisteet, siirtymät, saapumispisteet ja vartijat ovat seisottavissa ja että kartta löytyy arkusta. Alueiden koordinaatteja käyttävät testit (`test_ecology.gd`, `test_gameplay.gd`) on päivitetty uusiin luoliin.

**Toteutustila 17.11.2026 (kirjattu git-historiasta):** vaiheet 0–6 on toteutettu ja viety repoon, vaihe 7 on osittain tehty. Järjestelmätasolla:
- Vaihe 4: SDF-/surface nets -luolageneraattori, `WorldState`, alueverkko, siirtymät (siirtymäportti `world/transition.gd`), autosave. Vanhat kerrokset ja satunnainen syntyminen poistettu.
- Vaihe 5: pesät, reviirit, rutiinit, ravintoketju, populaatiot, abstrakti simulaatio (`core/ecology.gd`, `core/ecosystem.gd`, `core/sim.gd`), bottiajo (`debug/bot_run`, `debug/eco_run`), sukupolvijäänteet ja ruumiin talteenotto.
- Vaihe 6: ryhmittymät (`core/factions.gd`): suhteet, maine, lahjat, uhkailu, ryöstöt. 6 aluetta, portitetut reitit, ulkomaailma ja maamerkit. Alueiden asettelu generoidaan työkalulla `tools/gen_regions.js` tiedostoon `data/regions.json`.
- Vaihe 7 -osia jo tehty: taitojen yhdistyminen, 3. tason muodot ja piilotetut haarat, äänet (CC0), asetukset, Windows-vienti (`build/`, `export_presets.cfg`), taukovalikko (Esc), hahmovalikko (inventaario, taidot, asetukset), aloitusnäyttö ja intro.
- Lisäyksiä, joita suunnitelmassa ei alun perin ollut: varustejärjestelmä (`core/equipment.gd`, `data/equipment.json`: paikat, statit ja taitotasot, varusteet näkyvät hahmolla), aarteet (arkut, pesien ja vartijoiden aarre, pysyvät löydöt), esineikonit, asentokerros (`core/posture.gd`, `data/posture.json`), iskun vaara-alue maahan (`actors/enemies/attack_zone.gd`), karttanäkymä (`ui/map_view.gd`), vihollisten aggressiivisuuserot (`temper`).
- **Poikkeama suunnitelmasta:** seuraajat (ryhmittymän jäsenet seuraavat pelaajaa taisteluun) poistettiin commitissa a7a4113. Kohdan "Ryhmittymät" vaatimus seuraajista on siis toistaiseksi pois käytöstä. Palauta se vain, jos käyttäjä sitä pyytää.
- Hitstop poistettu (kevyt ja raskas isku eriytetty, ks. e7b69fb). Kohdan "Taistelu ja liikkuminen" hitstop on vanhentunut, ja painavuus tulee muista keinoista.
- Hahmo: riggattu goblin (`assets/goblin`, työkalut `tools/rig_goblin.py`, `tools/export_for_mixamo.py`), animaatiot UAL-pohjaisia. Viholliset ovat GLB-malleja (`tools/blend_to_glb.py`, `actors/enemies/enemy_model.gd`).
- Projekti on ei-kaupallinen, joten assettien lisenssit eivät ole este (CREDITS.md).

## Visio ja ydinsilmukka

Pelaaja herää maailman heikoimpana goblinina 3D-luolastossa ja kasvaa selviytymisen, toiston ja evoluutiovalintojen kautta joksikin aivan muuksi. Pelin tunne on "heikko mutta ovela": alussa lähes kaikki voi tappaa pelaajan, ja jokainen uusi taito tuntuu ansaitulta.

Inspiraationa toimivat isekai-hirviötarinoiden pelillistetyt mekaniikat: näkyvät statit, ruudulle ilmestyvät järjestelmäviestit, taitojen kehittyminen tekemisen kautta ja haarautuva evoluutio. Kaikki nimet, hahmot ja taidot ovat omia. Mitään olemassa olevasta teoksesta ei kopioida.

**Ydinsilmukka:**

1. Tutki pysyvää luolamaailmaa reaaliajassa kolmannen persoonan kuvakulmasta. Alueet ovat yhteydessä toisiinsa, ja niihin voi palata.
2. Opettele, miten maailma toimii: kuka saalistaa ketä, missä pesät ovat, mitkä ryhmät ovat vihollisia keskenään ja kenen alueelle ei kannata mennä.
3. Taistele, väistä, hiiviskele, syö, kerää ja neuvottele. Jokainen teko kerryttää osaamista johonkin taitoon, ja osa teoista muuttaa maailmaa pysyvästi (tuhottu pesä, liittolaisuus, vihollisuus).
4. Kun taso on täynnä, valitse evoluutio. Uudet muodot avaavat pääsyn alueille, joihin aiemmin ei päässyt, ja muuttavat sitä, miten ryhmittymät suhtautuvat pelaajaan.
5. Etene syvemmälle tai ylöspäin kohti ulkomaailmaa, joka on pelin myöhäinen virstanpylväs.

**Pelin muoto:** semirealistinen 3D-toimintaroolipeli, jossa on pysyvä maailma ja "sukupolvi"-kuolema: kuollessaan pelaaja aloittaa uutena goblinina samassa maailmassa, joka muistaa edellisen hahmon teot. Yhden täyden läpipeluun tavoitepituus on 4–8 h.

**Visuaalinen tyyli:** tumma, tunnelmallinen luola, jossa valaistus tekee työn (soihdut, hehkuvat sienet, pimeä ja varjot). Mallit ovat semirealistisia tai tyyliteltyjä valmiita assetteja. Yhtenäinen tyyli on tärkeämpi kuin realistisuus: älä sekoita eri tyylien assetteja.

**Ei tavoitteena v1:ssä:** moninpeli, oma 3D-mallinnus, ääninnät, tarina dialogeineen ja avoin maailma.

## Pelijärjestelmät

Pelin sydän on kolme toisiinsa kytkettyä etenemisjärjestelmää: taso, taidot ja evoluutio. Kaikki muu palvelee niitä.

### Statit

HP, MP (taitojen käyttöön), Stamina (juoksu, hyökkäykset, väistäminen), Nälkä (laskee ajan kuluessa ja pakottaa liikkumaan ja syömään), Hyökkäys, Puolustus, Nopeus ja Taikavoima. Evoluutio muuttaa perusarvoja ja kasvuarvoja tasoa kohden.

### Taso ja kokemus

- Kokemusta saa vihollisista ja ensimmäisistä löydöistä (uusi alue, uusi esine, uusi vihollistyyppi arvioitu).
- Jokaisella evoluutiomuodolla on oma tasokatto, esim. 10, 20, 30. Taso nollautuu evoluutiossa, mutta statit säilyvät ja kasvavat.
- Tasonnousu antaa taitopisteitä sekä palauttaa osan HP:stä ja Staminasta.

### Taidot ja osaaminen (järjestelmän tärkein osa)

- Jokaisella taidolla on taso, esim. 1–10. Taidon tasoa nostaa osaaminen, jota kertyy tekemällä asiaa.
- Taitoja voi avata kolmella tavalla: (a) toistamalla tekoa, jolloin piilotettu laskuri täyttyy ja taito ilmestyy, (b) ostamalla taitopisteillä listasta, joka laajenee pelin edetessä, ja (c) evoluution, esineen tai tapahtuman kautta.
- Taidot voivat yhdistyä tai kehittyä korkeammiksi taidoiksi, kun ehdot täyttyvät, esim. kaksi taitoa tasolla 10.
- Taitoja on kolmea tyyppiä: aktiivisia (maksavat MP:tä tai Staminaa), passiivisia (aina päällä) ja vastustuksia (kasvavat, kun pelaaja kärsii kyseistä vahinkoa).
- Osa taidoista on "huonoja" tai outoja, esim. kivunsietoa kasvattava passiivi, joka kehittyy vain ottamalla vahinkoa. Nämä tekevät pelistä kiinnostavan.

### Järjestelmäviestit

Erillinen viestiloki ruudun reunassa. Viestit ovat lyhyitä ja muodollisia, esim. `[Osaaminen saavutti rajan. Taito X nousi tasolle 3.]`. Uuden taidon tai evoluution avautuminen saa korostetun viestin ja pienen tauon. Tämä on pelin tunnelman kannalta tärkeämpi kuin grafiikka.

### Evoluutio

- Kun taso on katossa, pelaaja voi kehittyä. Valintaruudussa näkyvät ne seuraavat muodot, joiden ehdot täyttyvät.
- Ehdot voivat perustua statteihin, taitoihin, tekoihin (esim. vihollisia tapettu piiloutumalla, syöty tiettyä asiaa) tai valintoihin.
- Haaroja on useita, ja ne johtavat selvästi erilaisiin pelityyleihin. Osa haaroista on piilossa, kunnes Arviointi-taito on tarpeeksi korkea, tai kunnes niiden ehdot täyttyvät.
- Pelaaja voi lykätä evoluutiota, jolloin kokemus kertyy talteen. Tämä mahdollistaa ehtojen täyttämisen kalliimpaan haaraan.
- Evoluutio muuttaa ulkonäköä, stattien kasvua ja tasokattoa. Se antaa myös 1–2 lajitaitoa.

### Arviointi

Aloitustaito, jolla voi tutkia vihollisia, esineitä ja itseään. Taso 1 näyttää pelkän nimen, korkeammat tasot paljastavat statit, taidot, heikkoudet ja lopulta piilotetut evoluutiohaarat. Arviointi kehittyy käyttämällä sitä. Näin tieto itsessään on palkinto.

### Taistelu ja liikkuminen

- Reaaliaikainen kolmannen persoonan toiminta. Ohjataan näppäimistöllä ja hiirellä (WASD, hiiri kääntää kameraa), ja myöhemmin myös ohjaimella.
- Toiminnot: kevyt ja raskas hyökkäys, väistö (maksaa Staminaa), hiipiminen, taitojen pikanäppäimet (1–4), lukitus kohteeseen ja Arviointi (katso kohteeseen ja paina näppäintä).
- Osumat ovat painavan tuntuisia: lyhyt hitstop, kameran tärähdys, horjahdusanimaatio ja selkeä vihollisen hyökkäyksen ennakkovaroitus (telegraph). Tämä on tärkeämpää kuin realistinen fysiikka.
- Hiiviskely on oikea vaihtoehto: viholliset huomaavat pelaajan näön, äänen ja valon perusteella, ja selustahyökkäys huomaamattomana tekee moninkertaisen vahingon. Heikko pelaaja voittaa vahvemman ympäristöä hyödyntämällä (pimeä, kapeat käytävät, ansat, vihollisten keskinäiset suhteet).
- Vihollisilla on tila-automaatti (vaeltaa, epäilee, jahtaa, hyökkää, pakenee) ja navigointi NavigationAgent3D:llä.

### Maailman rakenne

- Maailma on yksi yhtenäinen luolasto, joka koostuu 6–10 alueesta (eri syvyyksiä ja ekosysteemejä). Alueiden väliset yhteydet muodostavat verkon, eivät suoraa jonoa: reittejä on useita, ja osa on oikoteitä, jotka avautuvat myöhemmin.
- Maailman makrorakenne (alueet, niiden yhteydet, ryhmittymien kotipaikat ja tärkeimmät maamerkit) suunnitellaan käsin datassa ja on sama joka pelikerralla. Alueiden sisällä luolan muoto generoidaan siemenluvusta kerran maailman luonnissa (kohta "Luolien muoto"), minkä jälkeen se pysyy samana.
- Kaikki muutokset ovat pysyviä: tuhottu pesä pysyy tuhottuna, avattu ovi auki ja kuollut pomo kuolleena.
- Evoluutio on avain maailmaan (kevyt metroidvania-rakenne): osa reiteistä vaatii kyvyn, jonka vain tietyt muodot tai taidot antavat (esim. kiipeily, uinti, pimeynäkö, kapeista raoista mahtuminen, myrkynkestävyys). Näin pelaajan valinnat muuttavat sitä, mitä hän maailmasta näkee.
- Maailmassa on tarinaa ilman dialogia: ympäristökerrontaa (vanhat taistelupaikat, hylätyt leirit, raunioita, merkit kivissä), joka vihjaa maailman historiasta ja ulkomaailmasta.

### Luolien muoto

Luolien pitää näyttää luonnon muovaamilta, ei rakennetuilta. Modulaarisista laatikkopaloista luovutaan luolaympäristöissä, ja niitä käytetään vain rakennetuissa paikoissa (esim. ryhmittymien leireissä tai raunioissa).

- **Vaihteleva mittakaava:** ahtaita ryömintäkäytäviä, keskikokoisia onkaloita ja jokaisella alueella vähintään yksi valtava sali, jonka katto on kymmenien metrien korkeudessa ja joka näkyy kaukaa.
- **Elävä lattia:** rinteitä, kielekkeitä, kivikasoja, kuiluja, portaittaisia tasanteita, vesilammikoita ja maanalaisia puroja. Isoissa saleissa on useita kerroksia, joiden välillä kulkeminen voi vaatia kiipeilyä tai hyppäämistä.
- **Vertikaalisuus on pelimekaniikkaa:** korkeat kielekkeet ovat turvapaikkoja, väijytyspaikkoja ja pesien sijainteja. Osa paikoista on saavutettavissa vain tietyillä evoluutioilla.
- **Yksityiskohdat:** tippukivet, kivipilarit, kristallit, sienet, juuret ja irtokivet sijoitetaan pinnoille säännöillä (esim. tippukivet kattoon, sienet kosteisiin painanteisiin).
- **Jokaisella alueella on oma geologia:** kivilaji, väri, kosteus ja muodot (esim. kapeat rotkot, pyöreät laavaputket, kerrostuneet kalliot).

### Ekosysteemi ja pesät

- Viholliset eivät synny tyhjästä. Jokaisella lajilla on pesä, leiri tai kotipaikka, josta uudet yksilöt tulevat, sekä reviiri, jolla ne liikkuvat.
- Lajeilla on rutiinit: saalistus, partiointi, ruoan haku, lepo pesässä ja reviirin puolustus. Pelaaja voi tarkkailla niitä ja ajoittaa toimensa sen mukaan.
- Ravintoketju: lajit saalistavat toisiaan. Alussa pelaaja on saalis. Kun pelaaja kehittyy, hänen asemansa ravintoketjussa nousee, ja sen pitää näkyä vihollisten käytöksessä (ne väistelevät, pakenevat tai alkavat varoa).
- Populaatiot ovat dynaamisia: pesä tuottaa uusia yksilöitä hitaasti, jos sitä ei häiritse. Pesän tuhoaminen tai ruoan loppuminen pienentää populaatiota. Saalistajan katoaminen voi kasvattaa saaliseläinten määrää. Pelaajan teot näkyvät alueella myöhemmin.
- Pesät ovat kohteita: niissä on vartijoita, mahdollisesti johtaja tai emo, ja palkintona ruokaa, esineitä tai osaamista.

### Ryhmittymät

- Maailmassa on 4–6 ryhmittymää (esim. älykkäitä heimoja, hirviöyhteisöjä ja ulkomaailmasta tulevia tunkeutujia). Agentti suunnittelee niiden luonteen, tavoitteet ja historian.
- Ryhmittymillä on suhteet toisiinsa (sota, liitto, kauppa, välinpitämättömyys) sekä maine pelaajaan päin. Maineeseen vaikuttavat pelaajan teot, laji ja nykyinen evoluutiomuoto.
- Ryhmittymät toimivat myös ilman pelaajaa: ne ryöstävät toistensa alueita, laajentavat reviiriään ja reagoivat heikkouteen. Maailman tila muuttuu ajan kuluessa.
- Pelaaja voi liittoutua, auttaa, pettää, kerjätä, alistaa tai johtaa. Vähintään yhden ryhmittymän kanssa pitää voida rakentaa niin vahva suhde, että sen jäsenet seuraavat pelaajaa taisteluun (yhteys "joukkojen johtamisen" tyyppisiin evoluutiopolkuihin).
- Vuorovaikutus ilman dialogia: lahjat, uhkailu, eleet, yhteinen vihollinen. Ei dialogipuita v1:ssä.

### Kuolema ja jatkuvuus ("sukupolvi"-malli)

- Kuollessaan pelaaja aloittaa uutena, heikkona goblinina samassa maailmassa. Maailma ei nollaudu: tuhotut pesät, ryhmittymien suhteet, avatut reitit ja edellisen hahmon jäljet säilyvät.
- Edellisen hahmon ruumis ja osa sen tavaroista jäävät kuolinpaikalle. Paikallinen laji voi vielä asua siellä, joten niiden hakeminen on riski.
- Ryhmittymien maine siirtyy osittain: ne muistavat "sen goblinin", ja uusi hahmo perii osan sen maineesta (hyvässä ja pahassa).
- "Muistot": kerran nähdyt evoluutiohaarat näkyvät valintaruudussa harmaana, ja pieni osa taitojen osaamisesta periytyy. Uuden goblinin syntymäpaikka voi riippua maailman tilasta.
- Tallennus on jatkuvaa (autosave). Pelaaja ei voi ladata vanhaa tallennusta kuoleman kumoamiseksi.

### Ulkomaailma

- Ulkomaailma on pelin myöhäinen ja rajattu alue, ei avoin maailma. Sinne pääseminen on iso virstanpylväs, ja se vaatii tietyn kehitystason tai reitin.
- Ulkomaailma kontrastoi luolaston kanssa: valoa, avaruutta ja uudenlaisia uhkia. Sen olemassaolosta vihjataan luolastossa koko pelin ajan.
- V1:ssä ulkomaailmassa on yksi tai kaksi aluetta. Agentti suunnittelee, mitä siellä on, ja miten se liittyy luolaston ryhmittymiin.

### Aloitusnäyttö ja intro

Ensivaikutelma ratkaisee pelin tunnelman. Aloitusnäytön ja intron pitää kertoa heti, että maailma on tumma, elävä ja vaarallinen, ja että pelaaja on siinä pieni.

**Aloitusnäyttö**

- Taustalla on elävä 3D-näkymä luolasta, ei still-kuva: kamera liikkuu hitaasti, näkyy sumua ja valonlähteitä, ja kuuluu tippuvaa vettä ja kaukaisia ääniä. Näkymä ei paljasta pelin sisältöä.
- Pelin nimi on logona. Agentti ehdottaa käyttäjälle 3–5 nimivaihtoehtoa ilman perusteluja, jotka paljastaisivat sisältöä, ja käyttäjä valitsee.
- Valikko: Jatka (näkyy vain, jos maailma on olemassa), Uusi maailma (varoittaa, että nykyinen maailma poistetaan, koska maailmoja on yksi), Asetukset, Tekijät (CREDITS.md-tiedoston sisältö) ja Lopeta.
- Valikko toimii hiirellä, näppäimistöllä ja ohjaimella. Siirtymät ovat pehmeitä (häivytys mustaan), ei kovia leikkauksia.

**Intro (uuden maailman alussa)**

- Kesto on 30–60 sekuntia, ja sen voi ohittaa pitämällä näppäintä pohjassa. Yksi painallus ei riitä, jotta intro ei ohitu vahingossa.
- Intro tehdään pelimoottorilla (kameran liikkeet, valot, äänet ja tekstit), ei videona. Siinä ei ole dialogia eikä kertojaa. Tarina välitetään kuvilla, äänillä ja muutamalla järjestelmäviestillä.
- Intro päättyy saumattomasti pelattavaan hetkeen: kamera siirtyy kolmannen persoonan kuvakulmaan, ja ohjaus annetaan pelaajalle ilman latausruutua.
- Intro peittää latauksen: uuden maailman generointi (luolat, navigointi, WorldState) ajetaan taustasäikeessä intron aikana. Jos generointi on vielä kesken intron lopussa, näytetään tunnelmallinen latausnäkymä, ei tavallista edistymispalkkia.
- Kontrollit opetetaan ensimmäisillä peliminuuteilla ruudun reunaan ilmestyvillä vihjeillä tilanteen mukaan, ei introssa.

**Uusi sukupolvi (kuoleman jälkeen)**

- Kuoleman jälkeen näytetään lyhyt 5–10 sekunnin jakso, jossa uusi goblin herää. Jakso vaihtelee sen mukaan, missä uusi goblin syntyy, ja siinä voi näkyä vihje siitä, että maailma muistaa edellisen hahmon. Jakson voi ohittaa.

**Toteutusjärjestys:** aloitusnäytön ja intron voi tehdä heti vaiheen 4 testisalin rinnalla, koska ne eivät riipu maailmajärjestelmästä. Intron ja taustageneroinnin yhdistäminen sekä uuden sukupolven jakso tehdään, kun WorldState ja sukupolvi-kuolema ovat valmiita (vaiheet 4–5). Generointisäie ei saa koskea kohtauspuuhun, vaan valmiit tulokset siirretään pääsäikeeseen.

## Sisällön suunnittelusäännöt

Agentti keksii kaiken sisällön itse näiden reunaehtojen mukaan. Tavoitteena on, että pelaaja yllättyy, mutta jälkikäteen yllätys tuntuu reilulta.

**Evoluutiopuu**

- Lähtömuoto on heikko goblin. V1:ssä on 4 evoluutiotasoa ja yhteensä 6–8 muotoa. Muotoja on vähemmän kuin 2D:ssä, koska jokainen tarvitsee 3D-ulkoasun.
- Joka tasolla on 2–3 haaraa. Vähintään yksi haara koko puussa on piilotettu ja vaatii epätavallisen pelityylin.
- Haarat edustavat selvästi eri arkkityyppejä (esim. lihasvoima, oveluus ja varjot, taika, outo tai mutatoitunut). Arkkityypit ovat vain esimerkkejä. Agentti saa keksiä omansa.
- **Ulkoasu:** suunnittele evoluutiot sen mukaan, mitä assetteja on oikeasti saatavilla. Varhaiset muodot voivat käyttää samaa riggattua mallia, jonka kokoa, mittasuhteita, väriä, materiaalia ja kiinnitettyjä lisäosia muutetaan (sarvet, panssari, hehku, partikkelit). Myöhäisemmät muodot voivat vaihtaa kokonaan eri malliin. Jokaisen evoluution on näytettävä pelaajalle selvästi erilaiselta.
- Goblin-teemaa saa venyttää: myöhäisten muotojen ei tarvitse olla goblineita.

**Taidot**

- V1:ssä on noin 30–40 taitoa, joista noin kolmasosa on piilotettuja.
- Jokaiselle taidolle on määritelty selkeä vaikutus. Taidon on tunnuttava pelaajan kädessä heti, ei vain luvuissa.
- Toistolla avautuvat taidot palkitsevat pelaajan omaa tekemistä. Ehtojen on oltava sellaisia, että utelias pelaaja voi löytää ne vahingossa.

**Viholliset, ryhmittymät ja maailma**

- Koko maailmassa on noin 10–15 lajia ja 4–6 ryhmittymää (rajana on assettien saatavuus). Jokaisella lajilla on kotipaikka, reviiri, ravinto, päivittäinen rutiini ja suhde muihin lajeihin.
- Jokaisella alueella on oma ekosysteeminsä: vähintään yksi saalistaja, yksi saalislaji ja yksi asia, joka on aluksi aivan liian vahva ja jota pitää välttellä.
- Jokaisella ryhmittymällä on tavoite, joka tuottaa toimintaa ilman pelaajaa, sekä vähintään yksi ristiriita toisen ryhmittymän kanssa, johon pelaaja voi puuttua.
- Maailman historia kerrotaan ympäristöllä. Agentti kirjoittaa taustatarinan kansioon `data/` (lore.md), jotta ympäristökerronta on johdonmukaista. Käyttäjä ei lue sitä.
- Pieniä salaisuuksia: piilotettuja reittejä, harvinaisia lajeja ja esineitä, jotka avaavat taitoja tai evoluutioehtoja.

**Tasapainotus**

- Ensimmäisen evoluution pitäisi tapahtua noin 8–12 minuutin pelaamisen jälkeen.
- Kaikki arvot ovat datassa, ja niille on keskitetty `balance.json`, jotta säätäminen palautteen perusteella on nopeaa.
- Älä tee yhtään haaraa ylivoimaisesti parhaaksi. Pelaajan on voitettava peli usealla eri reitillä.

## Tekninen arkkitehtuuri

Peli tehdään Godot 4:n uusimmalla vakaalla versiolla. Käytössä on tavallinen (ei .NET) versio, kielenä GDScript ja Forward+-renderöinti. Godot valittiin, koska sen kohtaus- ja resurssitiedostot (`.tscn`, `.tres`) ovat tekstiä, joten agentti voi rakentaa ja muokata kohtauksia suoraan ilman editoria.

**Godot-ohjelman polku:** `C:\Users\thoma\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe` (Godot 4.7.2, asennettu wingetillä; GUT 9.6.1 kansiossa `addons/gut`). Testit: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit`.

**Periaatteet**

- Pelilogiikka on erotettu esityksestä. Taidot, osaaminen, evoluutio ja ehdot ovat tavallisia GDScript-luokkia, jotka eivät riipu solmuista tai kohtauksista. Näin ne voi testata ilman pelin käynnistämistä.
- Kaikki sisältö on dataa. Taidot, evoluutiot, viholliset, esineet ja alueet ovat JSON-tiedostoja kansiossa `data/`, ja ne validoidaan latauksessa. Koodissa ei ole yhtään taidon tai evoluution nimeä. Evoluution data viittaa ulkoasuresurssiin (malli, materiaali, lisäosat, skaala).
- Tapahtumaväylä: autoload-singleton `Events`, jonka signaaleja ovat esim. `attacked`, `sneak_attack`, `ate` ja `took_damage(type)`. Osaamisjärjestelmä ja evoluutioehdot kuuntelevat niitä. Uuden toistolla avautuvan taidon lisääminen vaatii vain datarivin.
- Ehtokieli: evoluutioiden ja taitojen ehdot kirjoitetaan datassa pienellä JSON-ehtokielellä, esim. `{"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}`.
- Pelitila on serialisoitavissa (tallennus `user://`-kansioon), ja satunnaisuus perustuu siemenlukuun (seed), jotta bugit voi toistaa.
- Hahmot ovat CharacterBody3D-solmuja. Animaatiot ajetaan AnimationTreellä, ja Mixamon animaatiot retargetoidaan Godotin humanoidiluurankoon.

**Luolageometrian generointi**

- Alueen luolasto määritellään datassa primitiiveinä: salit (soikiot ja muodot, joilla on koko ja korkeus), käytävät (käyriä pitkin kulkevia putkia, joilla on vaihteleva leveys) ja kuilut. Näistä lasketaan etäisyyskenttä (SDF), jota muokataan 3D-kohinalla (FastNoiseLite), jotta pinnoista tulee epäsäännöllisiä.
- Pinta muutetaan meshiksi marching cubes- tai surface nets -algoritmilla paloittain (chunkit), ja jokaiselle palalle tehdään törmäysmuoto. Generointi tehdään kerran maailman luonnissa, ja tulos tallennetaan levylle, jotta lataus on nopea.
- Materiaalina on triplanar-shaderi, jossa on realistiset kivitekstuurit (Poly Haven, ambientCG). Lattian, seinien ja katon tekstuuri valitaan pinnan kaltevuuden mukaan (esim. sora tasaisella, paljas kallio seinillä, kostea kivi katossa).
- Navigointiverkko leivotaan generoidusta meshistä ajonaikaisesti. Asetuksissa huomioidaan maksimikaltevuus ja askelkorkeus, ja lajikohtaiset liikkumiskyvyt (esim. kiipeilevät lajit) tehdään erillisillä navigointikerroksilla tai linkeillä.
- Hahmon ohjaus pitää testata epätasaisella maalla: rinteissä liukuminen, kielekkeiltä putoaminen ja kameran törmäys ahtaissa paikoissa (SpringArm3D).
- Valaistus: isoissa saleissa käytetään volumetrista sumua ja muutamaa voimakasta valonlähdettä (hehkuvat kristallit, valokuilut, laava), jotta mittakaava näkyy. Valonlähteiden määrää rajataan suorituskyvyn takia.
- Tee ensin erillinen testikohtaus, jossa on yksi iso sali ja yksi käytävä, ja anna käyttäjän testata sitä ennen kuin generaattoria käytetään koko maailmassa.

**Maailman simulointi**

- Maailman tila on yksi serialisoitava rakenne (`WorldState`): alueet, pesät ja niiden populaatiot, ryhmittymien suhteet ja maine, pysyvät muutokset sekä edellisten hahmojen jäljet.
- Kaksi tarkkuustasoa: pelaajan lähellä olevat alueet ajetaan täysin (solmut, tekoäly, fysiikka). Kaukana olevat alueet simuloidaan abstraktisti `core/`-logiikalla esim. kerran pelimaailman tunnissa: populaatiot kasvavat, ryhmittymät ryöstävät ja reviirit muuttuvat. Kun pelaaja saapuu alueelle, sen sisältö rakennetaan abstraktista tilasta.
- Alueet ladataan ja vapautetaan sitä mukaa, kun pelaaja liikkuu (alueiden välillä on käytävä tai siirtymä, jonka aikana seuraava ladataan).
- Abstrakti simulaatio on deterministinen ja testattava ilman grafiikkaa. Bottiajo laajennetaan simuloimaan maailmaa satoja tunteja eteenpäin ja raportoimaan, pysyykö ekosysteemi tasapainossa (ei sukupuuttoja tai räjähdyksiä ilman syytä).

**Tiedostorakenne**

```
project.godot, export_presets.cfg
autoload/        Events, GameState, DataDB, Fx, Sfx, input_setup
core/            logiikka ilman solmuja (testattava)
  skills, mastery, evolution, conditions, stats, vitals, progression,
  skill_set, equipment, posture, run_state, meta, save, settings,
  playtest_log, world_state, ecology, ecosystem, factions, sim,
  cave_sdf, surface_nets, region_gen
data/            SISÄLTÖ – spoilereita, käyttäjä ei lue
  skills, evolutions, monsters, items, equipment, regions, factions,
  ecology, posture, models, cave_test, balance (.json), lore.md
actors/          player/, enemies/ (enemy, enemy_model, attack_zone),
                 goblin_rig, pickup, posture_modifier
world/           world, region, cave_world, transition, nest, chest,
                 landmark, remains, props, test_hall, cave_rock.gdshader
ui/              hud, start_screen, intro, character_menu, map_view,
                 item_icon, ornate_panel, ui_style, crosshair, damage_number
assets/          ladatut mallit, animaatiot, tekstuurit + CREDITS.md
debug/           kehittäjätyökalut, kuvaus- ja bottiajokohtaukset (F9)
tools/           blend_to_glb.py, rig_goblin.py, export_for_mixamo.py, gen_regions.js
tests/           GUT-yksikkötestit
build/           Windows-vienti
```

**Assetit:** käytä vain ilmaisia ja kaupalliseen käyttöön sallittuja lähteitä (Quaternius, Kenney, Poly Haven, Mixamo). Kirjaa jokaisen assetin lähde ja lisenssi tiedostoon `assets/CREDITS.md`. Jos lataus vaatii selainta tai kirjautumista (esim. Mixamo), pyydä käyttäjää lataamaan tarkka tiedosto ja kerro, mihin kansioon se tallennetaan. Kun tarvitset assetteja, kerro niistä vain tekninen kuvaus, esim. "humanoidi-idle- ja juoksuanimaatio", spoilaamatta mihin niitä käytetään.

**Testaus ja ajaminen:** Godot-ohjelman polku kirjataan tähän tiedostoon, kun se on asennettu. Agentti ajaa `godot --headless --path . --import` sekä GUT-testit komentoriviltä jokaisen muutoksen jälkeen, eikä luovuta versiota testattavaksi, jos lokissa on virheitä. Tasapainotusta varten tehdään "bottiajo": skripti, joka simuloi core-logiikalla satoja taisteluja ja etenemisiä ilman grafiikkaa ja raportoi ajan ensimmäiseen evoluutioon sekä haarojen jakauman.

**Agentin rajoitus:** agentti ei näe pelin ikkunaa. Kameran tuntuma, animaatiot, valaistus ja hauskuus varmistetaan vain käyttäjän live-testauksella. Kerro aina, mitä et ole pystynyt tarkistamaan itse.

## Vaiheistus

Peli rakennetaan kahdeksassa vaiheessa (0–7). Jokainen vaihe päättyy pelattavaan versioon, jonka käyttäjä testaa ennen seuraavaa vaihetta.

0. **Ympäristö.** Vanha prototyyppi siirretään sivuun, Godot asennetaan (winget tai käyttäjän lataama), projekti luodaan, GUT asennetaan ja headless-ajo ja testit toimivat. *Valmis, kun:* tyhjä projekti aukeaa ja testit menevät läpi.
1. **Liikkuva goblin.** Yksi testihuone luolapaloista, valaistus, pelaajahahmo riggatulla mallilla, juoksu- ja idle-animaatio, kolmannen persoonan kamera, hyökkäys, väistö, HP ja Stamina, yksi vihollistyyppi, jolla on yksinkertainen tekoäly, kuolema ja uusi yritys. *Valmis, kun:* liikkuminen ja yksi taistelu tuntuvat hyviltä käyttäjän mielestä. Tähän vaiheeseen kannattaa käyttää aikaa, koska kaikki muu rakentuu sen päälle.
2. **Taso ja taidot.** Kokemus, tasot, taitopisteet, tapahtumaväylä, osaaminen, toistolla avautuvat taidot, Arviointi, järjestelmäviestit ja HUD. Taitoja on noin 10, ja mukana on hiiviskely. *Valmis, kun:* pelaaja huomaa saaneensa taidon tekemällä jotain.
3. **Ensimmäinen evoluutio.** Ehtokieli, evoluutioruutu, kaksi ensimmäistä evoluutiotasoa ulkoasumuutoksineen, Nälkä, syöminen, esineet sekä tallennus ja lataus. *Valmis, kun:* kaksi eri pelityyliä johtavat näkyvästi eri muotoihin.
4. **Pysyvä maailma.** Uudelleenjärjestely: kerroksittainen laskeutuminen ja satunnainen syntyminen poistetaan. Tilalle tulevat luolageometrian generaattori (ensin testisali käyttäjän hyväksyttäväksi), `WorldState`, alueverkko datasta, alueiden lataus ja vapautus, pysyvät muutokset ja autosave. Aluksi 3 toisiinsa yhteydessä olevaa aluetta. *Valmis, kun:* pelaaja voi kulkea alueiden välillä edestakaisin, ja tehdyt muutokset säilyvät.
5. **Elävä ekosysteemi.** Pesät, reviirit, rutiinit, ravintoketju, dynaamiset populaatiot ja abstrakti simulaatio kaukana olevilla alueilla. Lisäksi sukupolvi-kuolema (uusi goblin, ruumis ja tavarat kuolinpaikalla) sekä bottiajo ekosysteemin tasapainolle. *Valmis, kun:* käyttäjä huomaa, että viholliset elävät jossain ja että hänen tekonsa näkyvät alueella myöhemmin.
6. **Ryhmittymät ja koko maailma.** Ryhmittymät, suhteet ja maine, ryhmittymien omat toimet, ei-sanallinen vuorovaikutus ja seuraajat. Kaikki 6–10 aluetta, evoluutioilla avautuvat reitit, pomot, ympäristökerronta ja ulkomaailma. *Valmis, kun:* läpipeluu on mahdollinen, ja kaksi eri pelikertaa tuntuvat erilaisilta pelaajan valintojen takia.
7. **Viimeistely ja syvyys.** Loput evoluutiot, taitojen yhdistyminen, piilotetut haarat, tasapainotus palautteen perusteella, äänitehosteet (ilmaiset CC0-äänet), valikot ja asetukset sekä Windows-.exe-käännös. *Valmis, kun:* käyttäjä haluaa pelata uudelleen kokeillakseen toista reittiä.

Aika-arvio agentin kanssa: vaiheet 4–5 ovat noin 2–3 viikon iltoja, ja vaihe 6 on pelin isoin työ (useita viikkoja). Ekosysteemi ja ryhmittymät vaativat paljon tasapainotusta, joten testikierroksia tarvitaan enemmän kuin aiemmissa vaiheissa.

## Live-testauksen prosessi

Käyttäjä antaa palautteen tunteina, ja agentti kääntää sen muutoksiksi. Käyttäjän ei tarvitse ehdottaa ratkaisuja.

**Agentti jokaisen vaiheen lopussa**

- Kerro, mitä järjestelmää testataan ja kuinka kauan siihen menee, esim. "pelaa 2–3 kierrosta, katso kehittyykö hahmo sinusta järkevään tahtiin". Älä kerro, mitä pelistä löytyy.
- Kirjaa peli automaattisesti `playtest-log.json`-tiedostoon: kesto, kuolinsyy, taso, evoluutiopolku, avatut taidot ja seed. Käyttäjän ei tarvitse muistaa yksityiskohtia.

**Käyttäjä palautteessa** (riittää muutama lause)

- Missä kohtaa oli tylsintä tai turhauttavinta?
- Mikä oli paras hetki?
- Tuntuiko kuolema reilulta vai halvalta?
- Halusitko jatkaa pelaamista? Miksi tai miksi et?
- Bugit: mitä tapahtui, ja seed, jos pelin oma bugiraportti (F8) ei toimi.

**Agentti palautteen jälkeen**

- Muotoile palautteesta 1–3 konkreettista muutosta. Kerro ne käyttäjälle spoilaamatta, esim. "alkuvaihetta helpotettu, ensimmäinen taito avautuu aiemmin".
- Tasapainomuutokset tehdään `balance.json`-tiedostoon. Tarkista bottiajolla, ettei muutos rikkonut muuta.
- Jos palaute koskee mekaniikkaa (esim. "hiiviskely tuntuu turhalta"), korjaa järjestelmä. Pelkät numerot eivät riitä.

**Debug-tila (F9)** on tarkoitettu vain agentille ja bugien toistamiseen. Sillä voi hypätä kerrokseen, antaa kokemusta tai ladata seedin. Debug-tila ei näytä evoluutiopuuta, jotta käyttäjä ei näe sitä vahingossa.
