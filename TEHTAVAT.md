# Käyttäjän tehtävälista (TEHTAVAT.md)

Tähän tiedostoon kirjoitat uudet tehtävät, ideat ja korjaustoiveet. Agentti lukee tämän tiedoston sessioiden alussa ja aina kun työvaihe päättyy (ks. CLAUDE.md kohta 1, "Käyttäjän tehtävälista").

**Näin lisäät tehtävän:** kirjoita yksi rivi tai lyhyt kappale kohdan **Uudet** alle. Merkitse tarvittaessa alkuun:
- `[KIIRE]` agentti tekee tämän heti kuluvan työvaiheen jälkeen
- `[ENNEN X]` tee ennen tiettyä työvaihetta (kirjoita X)
- ilman merkintää tehtävä menee jonoon työjärjestyksen (CLAUDE.md kohta 9) mukaan
- `[KYSY]` agentti kysyy sinulta tarkennuksen ennen aloitusta

Kirjoita tehtävä omin sanoin. Agentti ei muokkaa kohtaa **Uudet** muuten kuin siirtämällä tehdyn tehtävän kohtaan **Tehty**.

---

## Uudet

### Pelitesti 28.11.: ulkopuolisen ensimmäinen läpipeluu

Ryhmitelty ehdotettuun tekojärjestykseen. "Koodista" = tarkistettu koodista tai datasta; "Todennäköinen" = arvaus, joka pitää ensin toistaa pelissä.

#### A. Selvät viat (pienet, ensin)
- [x] **A1. Isoa hämähäkkiä (Elder spider) voi lyödä alakerrasta.** (Korjattu 28.11.: iskut vaativat saman korkeuden ja vapaan välin; pelitarkistamatta.)
  - Koodista: pelaajan osumatarkistus mittaa vain vaakaetäisyyden ja suunnan; korkeutta ja seiniä ei tarkisteta, joten vika koskee kaikkia vihollisia.
  - Tehtävä: korkeus- ja näköyhteystarkistus pelaajan iskuihin, taitoihin ja pesän lyömiseen; sama korkeustarkistus vihollisten iskuihin; testi.
- [x] **A2. Ulkona render piirtää lähellä olevat kohteet väärin.** (Korjattu 28.11.: alle 40 m:n rajoihin ei enää kosketa; pelitarkistamatta.)
  - Todennäköinen: etäisyys mitataan kohteen keskipisteestä (isoilla ryhmillä kaukana, vaikka osa on vieressä), ja kolmiobudjetti kutistaa tarkkuusrajat ulkona jopa viidesosaan sekä keventää myös lähimallit.
  - Tehtävä: toista kuvilla; lähietäisyydelle alaraja, jota budjetti ei saa alittaa; ryhmät pienemmiksi; kuvat ennen ja jälkeen, kuvataajuus mitattuna.
- [x] **A3. Ember goblin syöksyy liian pitkälle eikä osu paikallaan seisovaan.** (28.11.: ei toistunut testissä, kaikki iskut osuivat; syöksy pysähtyy nyt kohteen kohdalle. Käyttäjä vahvisti pelissä 3.12.2026.)
  - Todennäköinen: yleinen syöksyhyökkäys vie eteenpäin sekä latauksen että iskun aikana (yhteensä useita metrejä) eikä pysähdy kohteen kohdalle.
  - Tehtävä: syöksy päättyy kohteen etäisyydelle; tarkista sama kaikilta lajeilta; testi paikallaan seisovaan pelaajaan.
- [x] **A4. Tab sulkee kaikki ruudut.** (Tehty 28.11.)
  - Koodista: nyt Esc sulkee useimmat, Tab vain osan (esim. kartta ja evoluutioruutu eivät sulkeudu sillä).
  - Tehtävä: yksi yhteinen sääntö: Tab sulkee minkä tahansa avoimen ruudun.
- [x] **A5. Asetukset Tab-valikosta Esc-valikkoon.** (Tehty 28.11.)
  - Tehtävä: asetukset ja näppäinlista taukovalikkoon, pois Tab-valikosta.

#### B. Vaikeus ja tasapaino (tehdään yhtenä kokonaisuutena)
- [x] **B1. Fyysinen vastustus on liian vahva.** (Tehty 28.11.: käyttäjän linjalla vastustus poistettiin kokonaan; suojana on vain Defense, jota saa vaikeasti; vähimmäisvahinko 35 %; pelitarkistamatta.)
  - Koodista: vastustusta antaa 11 taitoa ja 49 varustetta; yksi taito yksinään ylittää huipputasolla 80 %:n katon; katolla isku tekee vain 20 %.
  - Tehtävä: matalampi katto, pienemmät lähteet, päällekkäisten lähteiden heikkenevä hyöty.
- [x] **B2. Viholliset tekevät liian vähän vahinkoa.** (Tehty 28.11.: iskut 25–120 % kovempia kokoluokan mukaan ja puolustuksen teho puolitettu; pelitarkistamatta.)
  - Koodista: lajien iskut ovat 3–40, ja puolustus ja vastustus leikkaavat niistä suuren osan.
  - Tehtävä: tavoite "montako osumaa pelaaja kestää" kokoluokittain ja pelin vaiheittain, luvut sen mukaan, mittarilla tarkistettuna. Aiemmat ehdotukset: `docs/plans/combat/tasapaino_v5.md`.
- [x] **B3. XP nousee liian nopeasti ja pelaaja pystyy tappamaan liikaa.** (Osa tehty 28.11.: taitotasoista vähemmän XP:tä; toistuvan tappojen vähennys poistettiin 1.12.2026 käyttäjän päätöksellä; ensimmäinen evoluutio bottiajossa noin 35–53 min, ennen 26–35 min; pelitarkistamatta.)
  - Koodista: XP tulee tapoista, taitojen tasoista ja tutkimisesta.
  - Tehtävä: mittaa lähteiden osuudet; heikkojen kohteiden ja toistuvien kaatojen vähenemissääntö ei käytössä. B1 ja B2 vähentävät tappoja. Liittyy vanhaan toiveeseen: goblin heikompi, jokainen tappo saavutus.

#### C. Alku ja löytäminen
- [x] **C1. Pidempi opetus, jossa hiiviskely on pääasia; asiat yksi kerrallaan ja hitaammin.** (Tehty 28.11.: hiiviskelyvaihe syömisen jälkeen, tauko rivien välissä, ohjeet väistävät isot ilmoitukset; pelitarkistamatta.)
  - Koodista: opetus on nyt uinti, hengähdys, syöminen ja evoluutio; hiiviskely mainitaan vain ensimmäisen kohtaamisen rivillä, ja ilmoituksia tulee useasta järjestelmästä yhtä aikaa.
  - Tehtävä: oma hiiviskelyvaihe turvallisessa tilanteessa; yksi yhteinen jono kaikille ilmoituksille (vain yksi asia ruudulla, tauko väliin); uudet asiat vasta, kun edellinen on tehty.
- [x] **C2. Kartan pitäisi löytyä nopeammin.** (Tehty 28.11.: kartta on lähellä alkua ja siitä saa aistivihjeen; koskee vain uusia maailmoja; pelitarkistamatta.)
  - Koodista: kartta on yhdessä ainoassa harvinaisessa löydössä kaukana alusta.
  - Tehtävä: kartta lähemmäs alkua, näkyvä vihje sen suuntaan.

#### D. Isommat uudistukset
- [x] **D1. Päällekkäiset taidot.** (Tehty 28.11.: 25 päällekkäistä poistettu, 8 evoluutiotaitoa uudistettu omilla vaikutuksilla, 4 uutta; yhteensä 69; pelitarkistamatta. Heittokivi näkyy nyt.)
  - Koodista: 90 taitoa, joista 75 passiivisia; 36 taitoa kuuluu 14 ryhmään, joissa vaikutustyypit ovat täsmälleen samat.
  - Tehtävä: käy ryhmät läpi, yhdistä tai poista, ja anna jokaiselle jäävälle selvästi oma vaikutus (mieluummin vähemmän taitoja). [KYSY] Saako taitojen määrä pudota selvästi?
- [x] **D2. Pesien hajottaminen tuntuu huonolta ja satunnaiselta.** (Tehty 28.11. käyttäjän linjalla: lyöminen pois; tyhjäksi tapettu pesä romahtaa, kun olet poistunut; osassa pesistä arvokas löytö; pelitarkistamatta.)
  - Koodista: vain osaa pesistä voi lyödä; heimojen pesärakennelmiin isku ei tee mitään; kestävyyttä ei näytetä mitenkään.
  - Tehtävä: sääntö, mitä voi rikkoa, ja se näkyy ennen lyömistä; selvä osumapalaute ja vaurioasteet; näkyvä romahdus; syy ja palkinto hajottamiselle. [KYSY] Saako kaikki pesät rikkoa vai poistetaanko lyöminen osalta?
- [x] **D3. Isojen pomojen hyökkäykset: osuvampia ja näyttävämpiä.** (Tehty 28.11.: jättiläisillä kolme ja suurilla 1–2 omaa hyökkäystä näkyvin merkein, pöly, tärähdys ja ääni; pelitarkistamatta.)
  - Koodista: useimmilla on vain yksi lyönti yleisellä animaatiolla, ja osuma tarkistetaan etäisyyden ja suunnan mukaan.
  - Tehtävä: jokaiselle 2–3 omaa hyökkäystä, näkyvä ennakko, osuma-alue samaksi kuin näkyvä liike, tärähdys, pöly ja ääni; yksi pomo ensin hyväksyttäväksi.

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


---

## Työn alla

**Aloitusruudun tausta (23.11., käyttäjä).** Tykkäsin vanhasta aloitusruudusta, jossa luolan muodot pyörivät taustalla. Nykyisen taustan voi ottaa kokonaan pois ja laittaa vanhan luolan muotojen pyörimisen taustalle. (Agentti B: tausta vaihdettu kameralennoksi pelin omassa luolassa vinjetilla; odottaa käyttäjän katsomista.)

**Ulkomaailmaan tunti pelattavaa (4.12., käyttäjä: toteuta koko suunnitelma itsenäisesti).** Vaiheet V1–V7 tehty sekä luolansuu ja vuori; odottaa pelitestiä ja palautetta.

(agentti siirtää tähän tehtävän, kun aloittaa sen)

---

## Tehty

- 11.12.2026 **Palaute (chat):** puiden juuret pois ja leijuminen korjattu; ulkomaailmalle oma kartta (Orrinilta tai kylän kauppiaalta); XP kokonaislukuina vasempaan alakulmaan 1–2 sanan syyllä; viestirivit ilman odotusta, enintään 5; syömisen voi keskeyttää; hyppyääni ja evoluution kello- ja vesiäänet pois; ilmoitusvälit puolitettu; Dark Sight 2 tulee 10 s aiemmin; pienten hämähäkkien aiempi kävely takaisin; ruumiit putoavat suoraan oikeaan korkeuteen; Play Dead kestää 25 s (ennen 6 s); nuijat (Scale, Iron, Bark, Bone Club) ovat nyt aseita eivätkä käsineitä; Crystal Deepin tunnelmaääni pidempi (9,5 s -> 73 s) ja hiljaisempi; Predator's Sight on aktiivinen taito, jonka usva näkyy vain näkymättömiin olentoihin; aktiivisia taitoja mahtuu 5; goblin lyö sitä vihollista, jota kohti osoitat, ei lähintä. Lisäksi: hälytetyn hämähäkkipesän tiedustelijat huomaavat sinut ja tappelevat takaisin; Moss Golemin minuutteja jatkunut karjunta korjattu ja kaikkien tehosteiden pituus rajattu. Toinen kierros: vain yksi Elder Spider ja Glowing Widow, tulipallo heikompi ja herättää koko lähistön, rynnäkkö vaikeampi väistää, Silent Cleftin ensimmäinen käytävä auki; kuolema vei ensimmäiseen puoleenpäivään, koska seuraavaa ei ehtinyt tulla. Vuorokausi kestää 20 minuuttia (ennen 36).
- 11.12.2026 **Ulkomaailman alueet (chat-pyyntö):** jokaisella alueella oma maa, kasvillisuus, ilma, äänimaisema ja rakennetut paikat; yhdeksän puhuvaa hahmoa, 12 tehtävää, 15 uutta löytöä ja eläimistöä. Pelitestaamatta.
- 9.12.2026 Puiden juuritörmäykset seuraavat näkyvää pintaa, ja pelaaja voi kävellä matalien juurien yli.

- 9.12.2026 Pelattavan ulkomaaston ensimmäinen renderöinnin virtautus ja maastosauman korjaus tehty.

- 8.12.2026 **Hiukkastehosteiden vaihtelu (chat-pyyntö):** neljä siluettia kutakin kolmea tehosteperhettä kohti. Hiukkanen valitsee muotonsa syntyessään. Godot-kuvissa tarkistettu, pelitestaamatta.
- 8.12.2026 **Muiden tehosteiden katselmus (chat-pyyntö):** viisi tehostetta tarkistettu kuvista, kolmen savua tai pölyä pehmennetty. Pelitestaamatta.
- 8.12.2026 **Tehosteiden tyylisovitus (chat-pyyntö):** kaksi hiukkastekstuuria uusittu matalapolygoniseen tyyliin, pölyn haihtumista säädetty. Vertailukuvat tarkistettu pelin malleilla, pelitestaamatta.
- 8.12.2026 **Tuli- ja maaosumatehosteet (chat-pyyntö):** kaksi generoitua hiukkastekstuuria käytössä. Ulkoasu tarkistettu erillisessä Godot-näkymässä, pelitestaamatta.
- 7.12.2026 **Ulkoalueen vanha koristemalli pois (chat-pyyntö):** malli poistettu ulkoa kokonaan (kaikki sijoitukset); yksi paikka, joka nojasi siihen, rakennettu uudelleen maastosta. Pelitestaamatta.
- 7.12.2026 **Yhden olennon animaatio korjattu (chat-pyyntö):** oma luuranko ja proseduraalinen liike kuten aiemmissa proseduraalisissa olennoissa (kävely, juoksu, lepo, isku, osuma, kuolema). Samalla 2 muuta olentotyyppiä siirretty proseduraaliseen liikkeeseen ja proseduraalisille olennoille kuolema-animaatiot. Pelitestaamatta.
- 7.12.2026 **Vihollisten omat kyvyt (chat-pyyntö):** 3 uutta kykyä 3 aloitusalueen vihollistyypille, jokaisella selvästi näkyvä ulkoasu ja vastakeino. Pelitestaamatta; muut alueet odottavat hyväksyntää.
- 7.12.2026 **Alun ohjaus (chat-pyyntö):** alkuohje ei enää odota pelaajan tekoja, yksi ristiriitainen kehote pois, tutkiminen kertoo vaaran karkeasti alusta asti, kannustin eteenpäin ensimmäisen evoluution jälkeen; kuolema palauttaa viimeiseen puoleenpäivään ja se selitetään ensimmäisellä kerralla. Pelitestaamatta.
- 7.12.2026 **Aloitusalueen hautapesä uusiksi (chat-pyyntö):** pesän ulkoasu vaihdettu käyttäjän uusilla malleilla noituuden pyhäkön tyyliseksi (mekaniikka ennallaan), yksi loppupelin näköinen vihollinen pois alueelta, tarkoituksettomat lattiaesineet raunioalttarin vierestä poistettu; pelitestaamatta (ulkoasu, valaistus, mittakaava).
- 6.12.2026 **Viides alue versio 2 (yötyö, chat-pyyntö):** suunnitelman vaiheet T0–T6 toteutettu: alueen uusi rakenne luonnon kalliosta (vapaaehtoinen sivupolku), uusi yleinen vihollisten käytösjärjestelmä datassa, 2 lepopaikkaa, 1 piilokätkö, oikotie alas, alueen asukkaille oma ääniperhe; läpipeluumittari kulkee alueen huipulle. Pelitestaamatta.
- 6.12.2026 **Viholliset ryhmittyminä (yötyö, chat-pyyntö):** kolmen alueen kulkijat ryhmitelty oman ryhmittymänsä kodin ympärille (ei sekaryhmiä samassa tilassa), johtaja rohkaisee lähellä olevia seuraajia ja sen kaatuminen hajottaa joukon; sääntö testinä. Pelitestaamatta.
- 6.12.2026 **Koko testisarja ja korjaukset (yötyö, chat-pyyntö):** vanhentuneet testit päivitetty nykyisiin päätöksiin, alueen rakentumista odottavat testit korjattu, laskurien päivitys kevennetty (sama tieto lasketaan kerran ruudussa; bottiajo nopeutui moninkertaisesti, myös pelissä vähemmän työtä ruutua kohti).
- 6.12.2026 **Aarrehuoneet uusiksi (chat-pyyntö, korvaa 22.11. tehtävän "Aarrehuoneet harvinaisiksi löydöiksi"):** koko luolassa yksi rakennettu aarrehuone, joka on osa yhtä raunioiden kokonaisuutta; kaksi yksinkertaista mekanismia, ei vihollisia sisällä; vanhat 2 huonetta ja niiden vihjeet, ahdas rako ja vartija poistettu. Pelitestaamatta.
- 5.12.2026 **Aloitusalueen luurankopesä uusittu (chat-pyyntö):** uusi pesätyyppi, noin kaksinkertainen asukasmäärä ja oma alakammio johtajalle; lähellä taisteltaessa koko pesä hyökkää, kauempana 2 partiolaista tutkii (partiolaisen kaatuminen hälyttää pesän); vartijat ja johtaja eivät enää peräänny taistelusta; johtaja nostaa kaatuneita (estettävissä); lajit erottuvat ulkonäöltä, 1 tyyliin sopimaton malli pois käytöstä, voimatasot säädetty. Pelitestaamatta.
- 4.12.2026 **Tahti (ulkomaailman suunnitelman V7):** tahtimittari (`python tools/reports/outdoor_pacing.py`): metsätiellä 24 kohtaa, pisin väli kävellen noin 17 s; tehtäviä 25/25, puhuvia hahmoja ulkona 22/30, kohtaamisryhmiä 15/8, pysyviä valintoja 6/3, sisätiloja 1/1. XP-käyrään ei koskettu (odottaa pelikokemusta). Lisätty 3 kyläläisen puhetta ja 1 tehtävä. Pelitestaamatta.
- 4.12.2026 **Elävä tie ja vuorokausi (ulkomaailman suunnitelman V6):** 6 tien tapahtumaa, jotka arvotaan maailman siemenestä ja osuvat tiettyihin vuorokaudenaikoihin (osa avaa pienen palkinnon), sekä pelilliset päivä/yö-erot kylässä (kauppa kiinni yöllä, majatalo auki, vieraan epäily nopeampi pimeällä). Pelitestaamatta.
- 4.12.2026 **Retket ja huipennus (ulkomaailman suunnitelman V5):** yksisuuntainen oikotie syvälle luolaan (avataan työkalulla, jonka saa leiristä tai kylästä), tarinan koukku näytökseen III, vuoren huipun tehtävä ja tähän asti puuttunut kohtaaminen tehtävälle, joka ei ollut suoritettavissa. Pelitestaamatta.
- 4.12.2026 **Leirin ja kylän ristiriita (ulkomaailman suunnitelman V4):** ristiriita alkaa kummalta puolelta tahansa, kun pelaaja on molempien tuntema; 4 ratkaisua (kumpikin puoli, sovittelu, molempien harhautus), joilla on pysyvät seuraukset (partiot tiellä, ansat, metsästyspaine, kaupan alennus, epäilyn nopeus, puhujien suhtautuminen). Pelitestaamatta.
- 4.12.2026 **Kylä eläväksi (ulkomaailman suunnitelman V3):** kylään 1 sisätila (lepo, kaupankäynti, juorut), asukkaiden päivärytmi (aamu, päivä, ilta, yö), 4 uutta puhujaa, osto ja myynti, 3 uutta tehtävää, kylän maineen portaat (pääsy, alennus, vartijoiden luottamus) ja näkyvä epäilymittari. Pelitestaamatta.
- 4.12.2026 **Leiri tarinan keskuksena (ulkomaailman suunnitelman V2):** tarinan käänne kerrotaan leirissä, uusi palvelu (kerran päivässä), 2 uutta päätöstä näkyvin seurauksin, uudet asukkaat kävelevät leiriin, yöhyökkäyksellä on jälkiseuraus ja oma tehtävä. Pelitestaamatta.
- 4.12.2026 **Luolansuu ja vuori:** luolansuu on nyt maanpinnan tasolla kallion sisässä, kallio jatkuu vuoreksi, jonka huipulle pääsee vuoren sisäistä reittiä, ja huipulla on yksi jättiläisistä. Pelitestaamatta: kiipeämisen tuntuma, mittakaava, valaistus vuoren sisällä, kohtaamisen vaikeus.
- 4.12.2026 **Metsän huoneet täyteen (ulkomaailman suunnitelman V1):** tehtävä voi alkaa löydöstä ilman antajaa, valinnat tallentuvat pysyvinä ja ohjaavat tehtäviä, dialogia ja olentojen käytöstä; kulkijoille vuorokaudenaika- ja arvontaehdot; arkut ja kätköt metsään. Sisältöä: 1 uusi puhuva hahmo pysyvällä valinnalla, jonka seuraus näkyy kylässä, 5 uutta tehtävää, 3 löydettävää kätköä/arkkua. Pelitestaamatta.
- 4.12.2026 **Metsän rakenne:** metsä jaettu kävelykelpoisiin saleihin ja tiheikköihin, tieltä sivupolut kuuteen huoneeseen, goblinien leiri siirretty metsään, yksi käyttämätön olentomalli otettu käyttöön omassa salissaan. Pelitestaamatta; seuraavaksi tekemistä huoneisiin.
- 4.12.2026 **Metsän ilme ja tien pituus:** metsä yhdellä puulajilla ja isoilla puilla, laaksossa puuryhmät aluskasvillisuuksineen, tiellä latvukset sulkeutuvat yläpuolelle; metsätie lyhennetty noin 400 metriin. Pelitestaamatta.
- 4.12.2026 **Ulkoalueen kasvillisuus ja yhteisöpolku:** maaston pikkukasvit harvennettu ja liimatun näköiset pensas- ja kukkamallit poistettu; kärry kulkee tien suuntaisesti ja maata myöten; oman leirin perustaminen korvattu liittymisellä olemassa olevaan leiriin (yhteisön muut osat ennallaan). Pelitestaamatta.
- 4.12.2026 **Kilometrin metsätie luolansuulta kylään:** ulkoalueelta pääsee nyt suoraan noin 1 km metsätielle ilman siirtymää tai muuria, ja kylä on tien päässä (ei enää näkyvissä luolansuulta). Pelitestaamatta.
- 4.12.2026 **Yötyö (korjauksia luolasta ulos -reitille):** läpipeluumittari kolmella siemenellä (reitti läpi kaikilla), uudelle alueelle saapuminen ei enää laskeudu vihollisen viereen, alueen lataus useita sekunteja nopeampi, yksi syntypaikkavika ja yksi tallennusvaroitus korjattu. Pelitestaamatta.
- 4.12.2026 **Näytös II, ensimmäinen yhteisöpolku:** ulos pääseminen tekee kertaluonteisen checkpointin (kuolema sen jälkeen palaa siihen), oma leiri valittavaan paikkaan, 2 ensiasukasta, 1 palvelu, metsästyksen vaikutus ympäristöön ja yöhyökkäykset, valta kasvaa teoista ja avaa ensimmäisen päätöksen. Pelitestaamatta.
- 3.12.2026 **Opetuksen rytmi:** alun palkinnot erillisiksi hetkiksi (taito vasta useammasta syönnistä, ensimmäinen taso tutkimalla eikä syömällä), isot ilmoitukset yksi kerrallaan tauon kanssa, evoluutiokehote viimeisenä, ohjerivit pysyvät luettavina vähintään 3 s. Pelitestaamatta.
- 3.12.2026 **Pelitestin syöksyvika (A3) ja mekanismilista 25.11.:** käyttäjä tarkisti pelissä, toimivat. Alkuperäinen merkintä: [KYSY] **Mekanismit (25.11., käyttäjän lista).** (1) Goblinin pitää olla heikompi (jokainen tappo on ihme, opportunismin tärkeys), eikä goblin saa pystyä tappamaan kaikkia ekassa paikassa ennen siirtymistä seuraavaan alueeseen: heikoimmat saa yllättämällä ja sitten siirrytään eteenpäin (muita alueita ei heikennetä). (2) Ensimmäinen tarkkailu vie kaikki MP. [TEHTY 25.11.] (3) Kuolemasta joutuu kokonaan alkuun (paitsi että syntyy eri kohtaan luolaa). [ristiriidassa päätöslokin 18.11. kanssa: kysytty] (4) Pelaajalle varustepaikat: kädet, torso, pää, amuletti, kaksi sormusta, vyö, saappaat, ase. (5) Hyökkäyksen visualisointi vain, kun isku tekisi yli 5 % vahinkoa. [TEHTY 25.11.] (6) Kartta vain kerää tietoa eikä kartoita kaikkia alueita valmiiksi.
- 1.12.2026 **Alkualueen tutkimuslöydöt:** kartta ja kiviaines ovat samassa kätkössä, pienlöydöt eivät sijoitu kätköjen viereen kaksoiskätköiksi ja välimatka testataan. Testit: kätköt ja pienlöydöt.
- 29.11.2026 **Kylään asukkaat:** 9 mallia riggattu, päivärytmi, vartijat; tunnistus huppua, etäisyyttä ja liikettä mukaan; vartijat yrittävät tappaa tunnistetun; kylä muistaa; vaihtokauppa. Ensin vain vartijoita voi vahingoittaa (kyläläiset myöhemmin). Pelitestaamatta.
- 28.11.2026 **Heimopesät reagoivat kuolemiin:** pesä muistaa ja huomaa menetyksensä, reagoi omalla tavallaan, pysyy valppaana; kivi harhauttaa; yksin jäänyt johtaja heikkenee ja pesä toipuu ajan mittaan; syöminen kestää tuplasti. Pelitestaamatta; syyllisyyden lavastaminen jätetty myöhemmäksi.
- 28.11.2026 **Kartta löytyy nopeammin (C2):** siirretty alun lähelle, aistivihje lähestyttäessä. Pelitestaamatta.
- 28.11.2026 **Vaikeus ja tasapaino (B1–B3):** vastustus heikompi, viholliset lyövät kovempaa, kokemus kertyy hitaammin toistuvista kaadoista. Pelitestaamatta.
- 28.11.2026 **Pelitestin selvät viat (A1, A2, A4, A5):** iskut eivät mene kerrosten läpi, lähellä olevat kohteet piirtyvät täydellä tarkkuudella, Tab sulkee kaikki ruudut ja asetukset ovat taukovalikossa. A3 (syöksyhyökkäys) odottaa havaintoa pelistä.
- 26.11.2026 **Pelottavuus (näytös I, kohta a):** merkitty tehdyksi käyttäjän päätöksellä; toteutettu osittain (heikko alku, vihjeäänet, reviirivaroitus, iskun ennakko), pelitestaamatta.
- 26.11.2026 **Alueiden r2–r5 työ aloitusalueen mallilla (osa):** r2 10 kammiota (+5), r3 ja r4 kumpikin 8 (+2), uudet kulkijat, pesien yöreitit kaikilla alueilla; aarrehuoneita koko luolassa 2 (muiden alueiden huoneet muutettu piilotetuiksi kätköiksi), r5:n huoneelle vihjejäljet, ahdas rako ja vartija. Tekemättä: r5:n uudet kammiot (torni), r6:n oma osuus.
- 26.11.2026 **Kiviheimon ohijuoksu estetty:** reviirin laukaisuetäisyys kasvaa pelaajan nopeuden mukana, välitön valppaus reviirin sisällä, pitkä ennakoiva syöksy ja heimon varoitusketju (kaikki kivisukuiset); uusi testi. Pelitestaamatta: tuntuma.
- 26.11.2026 **Siirtymäaukot luonnollisiksi:** ei porttia eikä kehystä, kallioon leikkautuva epäsäännöllinen musta rako; kolme tyyliä (kolo, tunnelin pää, matala rako).
- 26.11.2026 **Dialogijärjestelmä:** data (`data/dialogue.json`), ehdot ja vaikutukset, noir-dialogi-ikkuna (valinnat 1–9, Esc), E-laukaisin; 3 puhuvaa hahmoa ja ensimmäisen ulospääsyn kohtaus; testit. Pelitestaamatta: ikkunan ulkoasu ja tuntuma.
- 26.11.2026 **Ulkoalue:** reitinseuraaja (kärryt ja kulkijat tiellä, väistävät pelaajaa) ja 1 km metsäreitin suorituskykyprototyyppi ja luokka (`ForestRoute`, noin 107 fps); metsä ei vielä alueena (suunnitelma `docs/plans/tech/forest_proto.md`).
- 26.11.2026 **Bugiraportit:** 7 raporttia merkitty "Korjattu, tarkistamatta pelissä" (HP-luvut, nimenmuutokset, siirtymäaukko, kitin esineet, ?-näppäin).
- 25.11.2026 **Taistelun muutokset, kohta 3 (hyökkäys takaa-ajossa):** vihollinen lataa iskun jo syöksyetäisyydeltä liikkeessä, tähtää pelaajan ennakoituun paikkaan, syöksy on pidempi ja osuma hidastaa pelaajaa; lajikohtainen säätö datassa. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.
- 25.11.2026 **Aarrehuoneet harvinaisiksi (aloitusalue):** vihjejäljet, arvokkaampi palkinto ja fyysinen piilotus (ahdas rako, johon mahtuu vain pieni muoto). Muut alueet odottavat hyväksyntää.

- 25.11.2026 **Luolan rakennettu ympäristö: vain kivi** (kaikki luolan rekvisiitta kivisiksi vastineiksi: pylväät, kivenpalat ja työ- ja tulipaikka; tutkittavat tekstit päivitetty; aarrehuoneet ovat jo kivisiä). Tarkistamatta pelissä: sopivuus ilmeeseen; nahkasuojat ja olkivuoteet jäivät (eivät puuta).
- 23.11.2026 **Ei irrallisia patsaita:** irralliset patsaat poistettu kaikilta alueilta, patsaskoodi säilyy kokonaisuuksia varten.

- 24.11.2026 **Vihollisten pakeneminen, tilannetaju ja uudelleenasutus** (commitit 9ab2d85, 74c9c08 ja uudelleenasutuksen commit): pako kulkee navigointireittiä päämäärään ja nurkassa taistelee, toverin kuolema ja pesän tuho leviävät aistien kautta säteellä lajikohtaisin reaktioin, tyhjennettyyn alueeseen palaa asukkaita siirtymän kautta (ainutkertaiset eivät). Tarkistamatta pelissä: tuntuma ja tasapaino; vihollisten väistäminen toisiaan ja yhteinen ärsykejärjestelmä laajemmin (haju, ääni) jäävät jatkoon.
- 24.11.2026 **Aloitusalueen laajennus, vaiheet 2–4** (commitit 2036302, vaihe 3 ja e6c5162): 24 kammiota ja tilaa, 2 uutta kulkijaa, 2 kätköä, rauniokokonaisuus. Muut alueet vasta hyväksynnän jälkeen.

- 21.11.2026 **Taistelun muutokset, kohdat 1 ja 2** (commit e24f7a9): kevyt isku yhteen kohteeseen, raskas enintään kolmeen kapeassa kaaressa (sivukohteet 1/3 vahinkoa, ei keskeytystä); sitkeys: immuniteetti keskeytyksen jälkeen, koko ratkaisee, jatkuva hakkaaminen laukaisee lajikohtaisen reaktion; luvut `balance.json` ja `survival.json` (`poise`); testi `test_poise`. Tarkistamatta pelissä: osumatuntuma ja ajoitukset.

- 7.12.2026 **Kaksi yksin kaatuvaa testiä korjattu:** lahja kohdennetaan nyt oikeaan sosiaaliseen viholliseen (vapautetaan olemassa olevat viholliset ennen lahjatestejä) ja pelaajan oma iskun lataus säilyttää hiiviskelyn (vihollinen ei pakota nousemaan kyyrystä latauksen aikana). `test_factions` 15/15 ja `test_sneak_strike` 1/1 yksin ajettuina.
- 7.12.2026 **Heikomman kaadon XP 50 %:** `survival.json` `threat.kill_xp.weaker` 1.0 -> 0.5 ja `core/survival.gd` `additive_kill_xp` pienentää perustaa, kun kerroin on alle 1 (yli 1 säilyttää additiivisen vaikeusbonuksen); sovellettu kaikkiin muotoihin. `test_balance_rules` päivitetty ja laajennettu heikommalle kohteelle.
