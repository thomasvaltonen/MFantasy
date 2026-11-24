# Käyttäjän tehtävälista (TEHTAVAT.md)

Tähän tiedostoon kirjoitat uudet tehtävät, ideat ja korjaustoiveet. Agentti lukee tämän tiedoston sessioiden alussa ja aina kun työvaihe päättyy (ks. CLAUDE.md kohta 1, "Käyttäjän tehtävälista").

**Näin lisäät tehtävän:** kirjoita yksi rivi tai lyhyt kappale kohdan **Uudet** alle. Merkitse tarvittaessa alkuun:
- `[KIIRE]` agentti tekee tämän heti kuluvan työvaiheen jälkeen
- `[ENNEN X]` tee ennen tiettyä työvaihetta (kirjoita X)
- ilman merkintää tehtävä menee jonoon työjärjestyksen (CLAUDE.md kohta 9) mukaan
- `[KYSY]` agentti kysyy sinulta tarkennuksen ennen aloitusta

Kirjoita tehtävä omin sanoin; spoilerisääntö koskee agentin raportteja, ei sinun merkintöjäsi. Agentti ei muokkaa kohtaa **Uudet** muuten kuin siirtämällä tehdyn tehtävän kohtaan **Tehty**.

---

## Uudet

[KYSY] **Taistelun muutokset, kohta 3 (jätetty myöhemmäksi käyttäjän ohjeella 21.11.).** Kohdat 1 ja 2 on tehty (ks. Tehty). Alkuperäinen teksti:

## 3. Hyökkäys takaa-ajossa

**Ongelma:** jahtaava vihollinen tulee ensin pelaajan luo ja vasta sitten lataa iskun. Jos pelaaja jatkaa liikkumista, isku ei osu koskaan, vaikka pelaaja olisi vihollista hitaampi.

**Muutos:**
- Vihollinen voi hyökätä liikkeestä: se aloittaa latauksen jo syöksyetäisyydellä, ja iskuun kuuluu syöksy eteenpäin.
- Latauksen aikana vihollinen kääntyy pelaajaa kohti, joten pelkkä liikkeessä pysyminen tai sivuaskel ei riitä väistöksi.
- Jos vihollinen on nopeampi, se saa pelaajan kiinni ja osuu. Karkuun pääseminen vaatii edun (tämä on jo aiemmin päätetty: yhtä suuri nopeus ei riitä pakoon).
- Osuma hidastaa pelaajaa hetkeksi, jotta osuma jahdin aikana on oikeasti vaarallinen.
- Tee syöksyhyökkäyksestä yleinen mekaniikka, jota säädetään lajikohtaisesti (syöksyn pituus, latausaika, kääntymisnopeus). Raskaiden olentojen pitkä ulottuvuus ja suora rynnäkkö avoimessa maastossa rakentuvat tämän päälle.

## Työtapa

- Tee muutokset ensin aloitusalueelle.
- Pienten korjausten välissä aja vain muutokseen liittyvät testit. Koko sarja ajetaan kerran ennen vientiä ja pushia.
- Raportoi järjestelmätasolla ilman sisällön nimiä. Kerro, mitä et pystynyt tarkistamaan itse (osumatuntuma, ajoitukset ja hauskuus selviävät vain minun testauksellani).
- Kun versio on valmis, kerro mitä testaan (taistelu joukkoa vastaan, oman kokoista vihollista vastaan ja jahdissa) ja kauanko testi kestää.


[ENNEN tekniset avoimet] **Vihollisten pakeneminen navigoinnin varaan (22.11.).** Tee tämä heti, kun työjärjestyksen (CLAUDE.md kohta 9) kolme seuraavaa kokonaisuutta on valmis: (1) alueiden työ r2–r6 loppuun, (2) luolan tasojen suurentaminen ja saumojen tarkistus, (3) avoimet F8-bugit. Sen jälkeen tämä ennen teknisiä avoimia tehtäviä.

**Ongelma:** pakeneminen näyttää typerältä. Viholliset säntäävät täyttä vauhtia suoraan pois päin, vaikka edessä olisi seinä. Syy: `Enemy._tick_flee` laskee suunnan suoraan uhkasta poispäin eikä käytä navigointia lainkaan (takaa-ajo, vaeltelu ja metsästys käyttävät). Sama tila laukeaa monesta syystä (`_begin_flee`: pelko huomatessa, matala HP, perääntymisreaktio, saalistajan väistö ym.), joten vika näkyy usein.

**Muutos:**
- Pakeneva valitsee päämäärän ja kulkee navigointireittiä pitkin: oma pesä tai suojaisa paikka, muuten navigointikartan piste, joka on reittiä pitkin kauempana uhkasta (ei linnuntietä).
- Näköyhteyden katkaisu: hakeutuu kulman taakse ja hidastaa, kun uhka ei enää näe sitä; täysi juoksu vain, jos uhka seuraa.
- Nurkkaan ajettu: jos poispäin ei ole reittiä, se kääntyy ja taistelee epätoivoisesti (tai painautuu seinää vasten) eikä juokse seinään.
- Lajikohtaisuus datassa: esim. pelokas pakenee pesäänsä, raadonsyöjä etäälle mutta jää tarkkailemaan, laumalaji lajitoveriensa luo.
- Testi: pakeneva ei juokse seinää päin eikä jää jumiin, kun reitti on olemassa.

Raportoi järjestelmätasolla ilman sisällön nimiä ja kerro, mitä testaan pelissä.


[ENNEN tekniset avoimet] **Vihollisten tilannetaju (22.11.).** Sama ajoitus kuin pakenemisella yllä, ja tehdään sen kanssa samana kokonaisuutena (pakeneminen on osa tilannetajua).

**Ongelma (käyttäjän havainnot):** (1) viholliset kävelevät toisiaan päin, (2) eivät reagoi toisiinsa muutenkaan, (3) eivät huomaa, jos pelaaja rikkoo niiden pesän, (4) eivät reagoi kuolleisiin tovereihin, ja niin edelleen. Koodissa: `Separation` estää vain toisen päällä seisomisen; `Events.enemy_died`:iä kuuntelee vain `Region`; pesän `is_destroyed` ei välity asukkaille.

**Muutos:**
- Väistäminen: viholliset kiertävät toisensa liikkeessä (esim. NavigationAgent3D:n avoidance tai vastaava), eivät törmää eivätkä jumitu jonoon käytävässä.
- Yhteinen ärsykejärjestelmä: tapahtumat (kuolema, pesän vahingoittaminen tai tuhoaminen, taistelun äänet, hälytys) leviävät aistien kautta (kuulo, näkö, haju) säteen ja näköyhteyden mukaan, ei koko kartalle.
- Reaktiot lajikohtaisesti datassa, ei kaikille samaa: esim. pesän rikkominen saa asukkaat raivoihinsa tai pakenemaan ja hylkäämään pesän; kuollut toveri herättää varovaisuutta, etsintää, kostoa tai paon (laumalaji vs. yksineläjä); raadonsyöjä houkuttuu raadosta. Älykkäät lajit reagoivat monipuolisemmin kuin eläimelliset.
- Reaktion pitää näkyä pelaajalle (asento, ääni, liike), jotta tilannetaju tuntuu pelissä.
- Kartoita lisäksi itse muut vastaavat aukot ("ja niin edelleen"): esim. lajitoverin taistelu pelaajaa vastaan ilman reaktiota, haavoittuneen käytös, lajien kohtaamiset vaelluksella. Tämä on myös opportunismin (lajien yllyttäminen, raadonsyönti, aistien harhauttaminen) pohja, joten rakenna se niin, että ne voidaan myöhemmin liittää tähän.
- Toisen lajin liittyminen taisteluun on erityinen tapahtuma: taistelun ääni ja haju voivat houkutella lähellä olevan muun kuin saman pesän olennon, joka toimii lajinsa mukaan (opportunisti odottaa, kunnes pelaaja on heikoilla, ja iskee tai asettuu pakoreitin eteen odottamaan; arka poistuu; raadonsyöjä jää odottamaan voittajaa). Harvinainen, koska viholliset ovat harvassa (ks. alueiden laajennus).
- Testit: väistäminen käytävässä, reaktio pesän tuhoon ja kuolleeseen toveriin aistien rajoissa.

Raportoi järjestelmätasolla ilman sisällön nimiä ja kerro, mitä testaan pelissä.


[ENNEN tekniset avoimet] **Alueen uudelleenasutus muuttoliikkeellä (22.11.).** Sama ajoitus ja kokonaisuus kuin pakeneminen ja tilannetaju yllä.

**Ongelma:** kun alueen viholliset on tapettu, alueesta tulee pysyvästi tyhjä. Havainto koodista (tarkista): `Ecosystem` ajetaan vain alueille, joita pelaaja ei juuri nyt ole, joten alueella oleskeltaessa mikään ei palaudu; kulkijat jäävät pysyvästi kuolleiksi (`wanderers_dead`); tyhjän pesän ainoa palautus on hyvin hidas `immigration_per_hour`, ja tuhottu pesä vallataan vain vahvan naapurin kautta.

**Muutos:**
- Tyhjentyneeseen alueeseen alkaa vähitellen tulla olentoja muualta: naapurialueilta siirtymien kautta ja saman alueen muista osista. Muutto on läsnäolon syy (`muutto` on jo olemassa), ei tyhjästä syntymistä.
- Tulijat tulevat näkyvästi reittiä pitkin (käytävistä, siirtymistä), eivät ilmesty pelaajan lähelle tai näkökenttään.
- Tyhjät pesät ja reviirit voi vallata eri laji kuin ennen (ekologisesti järkevä: saalistaja saaliin perässä, raadonsyöjä taistelupaikoille), joten tyhjennetty alue muuttuu eikä vain palaa ennalleen.
- Uudet kulkijat korvaavat kuolleita vähitellen. Ainutkertaiset (jättiläiset, alueen yksilöt, kätkövartijat) eivät palaa.
- Tahti hidas ja säädettävä datassa: tyhjennys antaa hengähdystauon, mutta alue ei jää aavikoksi. Ei loputonta XP-farmia (esim. tulijoiden määrä riippuu tyhjistä paikoista, ei ajasta loputtomasti).
- Toimii myös ladatulla alueella, jolla pelaaja on.
- Testi: tyhjennetty alue saa ajan myötä asukkaita muualta, tulijat eivät synny näkökenttään, ainutkertaiset eivät palaa.

Raportoi järjestelmätasolla ilman sisällön nimiä ja kerro, mitä testaan pelissä.


[ENNEN F8-bugit] **Alueiden laajennus: noin 3 kertaa enemmän huoneita (22.11.).** Korvaa työjärjestyksen kohdan "luolan tasojen suurentaminen" (15 % suurempi kammio) tällä; tehdään siinä kohdassa, eli alueiden r2–r6 työn jälkeen ja ennen F8-bugeja. Tee ensin aloitusalueelle; muille alueille vasta kun käyttäjä on pelannut sen ja hyväksynyt.

**Tavoite:** alueella noin 3 kertaa nykyistä enemmän kammioita, tiloja ja käytäviä (ei isompia huoneita, vaan enemmän huoneita). Vihollismäärä ei kasva samassa suhteessa, joten viholliset eivät kuhise vieri vieressä.

**Perustelu (käyttäjä):** (1) viholliset eivät saa olla vieri vieressä; (1.1) ekosysteemissä vierekkäiset lajit olisivat jatkuvassa kitkassa, joten reviirit tarvitsevat välimatkaa; (2) kahden eri vihollisen (ei samasta pesästä) yhtäaikainen hyökkäys on erityinen tapahtuma, ei arkipäivää (ks. tilannetaju).

**Muutos:**
- Reviirit ja välimatkat realistisesti: pesät ja kulkijat erillään niin, että kohtaamiset ovat tarkoituksellisia, ja reviirien rajoilla näkyy kitkaa (jäljet, raadot, merkinnät).
- Lisätyt tilat eivät saa olla tyhjää kävelyä: niihin löydettävää (jäljet, raadot, kätköt, oikotiet, ympäristön laukaisimet, lepopaikat, historia), luolien muotosääntöjen mukaan vaihtelevaa mittakaavaa.
- Säilytä alueiden omat rakenteet (sokkelo, kuilu ja silta, pylväshalli, ryömintätilat, kerroksellinen r5) ja sovita data uudelleen (pesät, aarrehuoneet, tilat, kätköt, siirtymät).
- Seuraa suorituskykyä ja generointi-/testiaikoja (sarja nyt 19–31 min); jos aika kasvaa selvästi, kerro ja ehdota ratkaisu (esim. välimuisti) ennen kuin jatkat muille alueille.
- Tarkista samalla saumat, kulkuyhteydet, sijoittelu ja proppitarkistus kuten 20.11. suurennuksessa.

Raportoi järjestelmätasolla ilman sisällön nimiä ja kerro, mitä testaan pelissä.


[ENNEN F8-bugit] **Aarrehuoneet harvinaisiksi löydöiksi (22.11.).** Tehdään alueiden laajennuksen yhteydessä (sama kohta työjärjestyksessä).

**Tavoite:** koko luolassa noin 2 aarrehuonetta (nyt 8: r1 2, r2 2, r3 2, r4 1, r5 1), ja jokaisen pitää tuntua oikealta löydöltä, ei reitin varrelta osuvalta huoneelta. Esimerkki käyttäjältä: r5:n toinen kerros (liittyy r5:n yläkerrosten kammioihin, jotka ovat vielä tekemättä).

**Muutos:**
- Sijoitus vaikeasti löydettäviin, tutkimista vaativiin paikkoihin: yläkerrokset, piilotetut sivureitit, kulku joka pitää ensin huomata tai avata (esim. ympäristön laukaisin, ryömintärako, kiipeäminen). Ei pääreitin varrelle.
- Realistinen syy: jokaisella huoneella on oma tarina siitä, miksi se on siellä ja kuka sen rakensi tai kätki; vihjeitä ja jälkiä ympäristössä ennen löytöä (tutkimisen palkinto: tieto ja historia).
- Molemmat huoneet ovat ainutkertaisia ulkoasultaan, vartioinniltaan ja lukitukseltaan (lukitus- ja vartiointijärjestelmä on jo olemassa, `rooms.json` `security`).
- Palkinto vastaa harvinaisuutta (selvästi arvokkaampi kuin muut löydöt).
- Poistettujen aarrehuoneiden tilalle muuta löydettävää (kätköt, irtoesineet, raadot), jotta tutkiminen palkitsee edelleen tasaisin välein.

Raportoi järjestelmätasolla paljastamatta huoneiden paikkoja tai sisältöä, ja kerro, mitä testaan pelissä.


[ENNEN F8-bugit] **Ei irrallisia kivipatsaita: patsas vain rakennetun kokonaisuuden osana (22.11.).** Tehdään alueiden laajennuksen yhteydessä (lisätyt tilat antavat paikkoja raunioille).

**Ongelma:** kivipatsaat (`Landmark`, `statue_a` / `statue_b`; nyt r2:lla 1, r3:lla 2, r5:llä 1) seisovat keskellä ei mitään. Yksinäinen patsas luolassa ei ole uskottava.

**Muutos:**
- Patsas sijoitetaan vain osaksi rakennettua ympäristöä, jolla on syy olla siellä: esim. hylätty asumus tai huoneisto, pyhäkkö, raunioitunut eteinen, vanha vartiopaikka. Ympärillä muitakin rakennettuja jälkiä (seinänjäänteitä, kynnys, romahtanut kaari, esineitä), ja niiden kunto kertoo iän ja sen, mitä tapahtui.
- Kokonaisuudet ovat harvinaisia ja erilaisia keskenään (ei yhtä mallia monistettuna), ja ne ovat tutkimisen palkintoja: historiaa, vihjeitä, mahdollisesti kätkö.
- Sama periaate muille rakennetuille maamerkeille ja rekvisiitalle: rakennettu esine ei seiso yksin ilman yhteyttä. Tarkista nykyiset (myös `camp`, `markers`) ja kirjaa poikkeukset perusteluineen.
- Kunnes kokonaisuudet ovat valmiit, poista irralliset patsaat.

Raportoi järjestelmätasolla paljastamatta paikkoja tai tarinaa, ja kerro, mitä testaan pelissä.


[ENNEN F8-bugit] **Luolan rakennettu ympäristö: vain kivi, dwarf castle -tyyli (22.11.).** Tehdään alueiden laajennuksen yhteydessä; koskee kaikkea luolan rakennettua (aarrehuoneet, rauniot ja asumukset, patsaskokonaisuudet, portit, kehykset, rekvisiitta).

**Linja (käyttäjä):** luolassa käytetään rakennuksissa vain kivitiiltä ja mukulakiveä. Ei mitään puista. Kaikki rakennettu on dwarf castle -tyyliä (massiivinen, kulmikas, veistetty kivi, kaiverrukset ja kuviot kiveen, raskaat kaaret ja pylväät). Koskee luolaa; ulkomaailman kylä ei kuulu tähän.

**Muutos:**
- Poista luolasta puiset rakenteet ja rekvisiitta (esim. `props.json`: tynnyrit, laatikot, lankut ja puutavara; `rooms.json`: puumateriaali) tai korvaa ne kivisillä vastineilla (kiviarkut, kiviruukut, kivipenkit).
- Aarrehuoneet ja muut rakennelmat yhteen dwarf castle -tyyliin: yhtenäinen kivi, ei sekoitusta muihin rakennustyyleihin (esim. temppelikitin osat vain jos ne sopivat tähän ilmeeseen).
- Assetit: sopivaa dwarf castle -pakettia ei löytynyt nykyisistä `assets/_source`-paketeista. Kartoita ensin, mitä olemassa olevista kivikiteistä voi käyttää; jos ei riitä, ehdota käyttäjälle 2–3 ilmaista pakettia lisenssineen (käyttäjä lataa ne itse), lisenssisäännöt kuten aiemmin.
- Lisää linja `docs/style.md`:hen pysyväksi säännöksi.

Raportoi järjestelmätasolla ja kerro, mitä testaan pelissä.

---

## Työn alla

**Aloitusruudun tausta (23.11., käyttäjä).** Tykkäsin vanhasta aloitusruudusta, jossa luolan muodot pyörivät taustalla. Nykyisen taustan voi ottaa kokonaan pois ja laittaa vanhan luolan muotojen pyörimisen taustalle. (Agentti B: tausta vaihdettu kameralennoksi pelin omassa luolassa vinjetilla; odottaa käyttäjän katsomista.)

(agentti siirtää tähän tehtävän, kun aloittaa sen)

---

## Tehty

- 24.11.2026 **Vihollisten pakeneminen, tilannetaju ja uudelleenasutus** (commitit 9ab2d85, 74c9c08 ja uudelleenasutuksen commit): pako kulkee navigointireittiä päämäärään ja nurkassa taistelee, toverin kuolema ja pesän tuho leviävät aistien kautta säteellä lajikohtaisin reaktioin, tyhjennettyyn alueeseen palaa asukkaita siirtymän kautta (ainutkertaiset eivät). Tarkistamatta pelissä: tuntuma ja tasapaino; vihollisten väistäminen toisiaan ja yhteinen ärsykejärjestelmä laajemmin (haju, ääni) jäävät jatkoon.
- 24.11.2026 **Aloitusalueen laajennus, vaiheet 2–4** (commitit 2036302, vaihe 3 ja e6c5162): 24 kammiota ja tilaa, 2 uutta kulkijaa, 2 kätköä, rauniokokonaisuus. Muut alueet vasta hyväksynnän jälkeen.

- 21.11.2026 **Taistelun muutokset, kohdat 1 ja 2** (commit e24f7a9): kevyt isku yhteen kohteeseen, raskas enintään kolmeen kapeassa kaaressa (sivukohteet 1/3 vahinkoa, ei keskeytystä); sitkeys: immuniteetti keskeytyksen jälkeen, koko ratkaisee, jatkuva hakkaaminen laukaisee lajikohtaisen reaktion; luvut `balance.json` ja `survival.json` (`poise`); testi `test_poise`. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.
