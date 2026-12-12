# Pelin suunta: miltä pelin pitää toimia ja tuntua (docs/core/pelin_suunta.md)

Laadittu 7.12.2026 käyttäjän pyynnöstä. Tämä on autonomisen kehityksen **kompassi**: korkean tason periaatteet, tunne ja ydinideat, joihin jokainen päätös peilataan. Konkreettiset työvaiheet ovat tiedostossa `docs/core/kehityssuunnitelma_20h.md`. Tiedosto saa sisältää sisältötietoa (käyttäjä ei lue md-tiedostoja); chattiin, raportteihin ja commit-viesteihin ei sisältönimiä (CLAUDE.md kohta 1).

**Etusijajärjestys ristiriidassa:** (1) käyttäjän uusin sana (chat, `TEHTAVAT.md`), (2) `docs/core/decisions.md` (uusin merkintä voittaa), (3) tämä tiedosto, (4) `docs/core/kehityssuunnitelma_20h.md`, (5) vanhemmat suunnitelmatiedostot (`docs/suunnitelma_*.md`). Pelituntumassa käyttäjän palaute voittaa, arkkitehtuurissa suunnitelma (CLAUDE.md, Ristiriitasääntö). Kun tämä tiedosto ja päätösloki ovat ristiriidassa, noudata päätöslokia ja korjaa tämä tiedosto samassa commitissa.

---

## 1. Peli yhdellä lauseella

**Maailman heikoin goblin, joka heitettiin kuoliaaksi kuiluun, kasvaa syömällä, selviytymällä ja oveluudella legendaksi, joka lopulta palaa ylös ja kukistaa sen, joka hänet heitti.**

Pelaaja ei ole sankari, jota maailma odottaa. Hän on saalis, jota maailma ei huomaa, kunnes se on liian myöhäistä.

## 2. Tunteen kaari (20 tuntia)

Koko peli on yksi tunnekaari. Jokaisella näytöksellä on oma päätunteensa, ja siirtymä seuraavaan on ansaittu, ei annettu.

| Näytös | Tunnit (tyypillinen läpipeluu) | Päätunne | Pelaajan asema maailmassa |
|---|---|---|---|
| I Luola | 0–6 h | **pelko -> oveluus** | saalis, joka oppii olemaan näkymätön ja käyttämään maailmaa hyväkseen |
| II Ulkomaailma | 6–12 h | **ihmetys -> kuuluminen -> vaikutusvalta** | muukalainen hupun alla, josta tulee yhteisönsä keskeinen hahmo |
| III Legendaariset uhat | 12–17,5 h | **kosto pelolle -> hallinta** | metsästäjä, joka palaa kohtaamaan ne, joita ennen pakeni |
| IV Finaali | 17,5–20 h | **kosto -> täyttymys** | legenda, joka vie taistelun sille, joka hänet hylkäsi |

Pelaajan pitää muistaa jokainen siirtymä: ensimmäinen kerta, kun iso olento väistää häntä; ensimmäinen avoin taivas; ensimmäinen kerta, kun ihmiset puhuvat hänelle kuin yhdelle heistä; ensimmäinen kaatunut jättiläinen.

**Kaaren sääntö:** kauhun pitää säilyä jossain muodossa koko pelin ajan. Kun pelaaja vahvistuu, maailma ei muutu turvalliseksi: uhka vain siirtyy (luolan pedoista ihmisten epäluuloon, siitä jättiläisiin ja lopulta siihen, joka on kasvanut vielä nopeammin kuin pelaaja).

## 3. Pilarit

Seitsemän pilaria. Jokaisen uuden ominaisuuden on vahvistettava vähintään yhtä eikä saa heikentää yhtäkään. Kaiken yllä on laatulupaus (luku 10): tuotantotason indie-peli, jota kehitetään kaikkiin suuntiin (luku 11).

### P1. Heikko mutta ovela
- Alussa lähes kaikki voi tappaa. Muutama osuma riittää. Jokainen tappo on saavutus, ei rutiini.
- Oveluus = **opportunismi**: maailma tarjoaa tilaisuudet (irtokivet, lajien väliset riidat, raadot, pimeys, äänet), pelaaja tunnistaa ja käyttää ne. Ei ansojen rakentelua eikä erillisiä ansaesineitä (`docs/core/systems.md` 5.14).
- Välttely kasvattaa yhtä lailla kuin taistelu: huomaamatta ohittaminen, tarkkailu ja Arviointi antavat kokemusta.
- Pako vaatii edun (rako, matala katto, pimeys, reviirin raja), ei pelkkää juoksua.

### P2. Elävä, pysyvä maailma, joka ei odota pelaajaa
- Kukaan ei synny tyhjästä. Jokaisella olennolla on syy olla paikallaan (läsnäolon syy) ja koti.
- Ravintoketju, reviirit, pesät, ryhmittymät ja vuorokausi toimivat ilman pelaajaa. Pelaajan teot näkyvät myöhemmin (tyhjentynyt pesä, siirtynyt saalistaja, vallattu reviiri).
- **Ei tasoskaalausta.** Vaikeus tulee lajista ja paikasta. Vahvistunut pelaaja näkee maailman reagoivan: heikommat väistävät, pakenevat, eivät hyökkää.
- Kaikki muutokset ovat pysyviä. Kun pelaaja palaa paikkaan, se on muuttunut joko hänen tekojensa tai maailman oman elämän vuoksi.

### P3. Kasvu tekemällä ja syömällä
- Taidot kasvavat käytöstä. Jokaisen taidon pitää tuntua kädessä heti, ei vain luvuissa.
- Osa taidoista on outoja tai "huonoja", ja niiden arvo selviää myöhemmin. Ehdot ovat sellaisia, että utelias pelaaja löytää ne vahingossa.
- **Evoluutio on identiteetti, ei statsipäivitys.** Jokainen muoto muuttaa pelityyliä, sitä, miten maailma reagoi (ravintoketju, ihmiset, ryhmittymät), ja sitä, mihin pelaaja mahtuu tai mistä hänet tunnistetaan.
- Evoluutio on lepohetki ja riski: se vaatii rauhallisen paikan ja kestää.
- Syöty laji vaikuttaa siihen, mitä pelaajasta voi tulla.

### P4. Maailma kertoo
- Tarina kerrotaan välähdyksinä, löytöinä, ympäristönä ja harvoina keskusteluina. Ei kertojaa, ei pitkiä välianimaatioita, ei ääninäyttelyä.
- Tehtävät syntyvät maailmasta (havainto, kuultu keskustelu, kaatunut kärry), eivät ilmoitustaululta. Teot lasketaan, vaikka tehtävää ei olisi otettu.
- **Ei opasteita maailmassa:** ei tehtävämerkkejä, ei kompassinuolia, ei hehkuvia polkuja. Tehtäväluettelo kertoo mitä ja kenelle, ei tarkkaa paikkaa.
- Puhuvat vain kommunikoivat lajit. Pedot ja jättiläiset eivät puhu; niiden tarina kerrotaan käytöksellä ja jäljillä.
- Järjestelmäviestit ovat lyhyitä ja muodollisia (`[Osaaminen saavutti rajan.]`). Niiden sävy on pelin ääni.

### P5. Reilu pelko
- Vaaran pitää tuntua: vihollinen kuuluu ennen kuin näkyy, iso liikkuu uhkaavasti ja yllättävän nopeasti, pimeys ja ääni rakentavat jännitystä.
- **Reiluus on ehdoton:** jokainen isku on ennakkoon varoitettu ja väistettävissä liikkumalla; jokainen yllätys tuntuu jälkikäteen reilulta, koska siitä oli vihje (ääni, pöly, tärinä, jäljet).
- Liian vahvat olennot sallitaan, kun ne tunnistaa vaarallisiksi ennen kontaktia, niiden ohi pääsee eivätkä ne tuki ainoaa reittiä.
- Pelaaja ei saa joutua tilanteeseen, jossa kolme tai useampi hyökkää yhtä aikaa ilman, että hän olisi voinut nähdä sen tulevan (hälytysportaat ja ryhmärakenne, ei hyökkäysvuoroja).

### P6. Valta ilman RTS:ää
- Näytöksessä II pelaajasta tulee yhteisön keskeinen hahmo, mutta peli ei muutu strategiapeliksi: ei resurssilaskureita UI:ssa, ei rakennusruudukkoa, ei yksiköiden komentamista.
- Yhteisö kasvaa tehtävien, asukkaiden saapumisen ja pelaajan tekojen kautta. Johtajuus kasvaa vallasta; ei "valitse johtaja" -hetkeä.
- **Ei seuraajia.** Liittolaiset ja asukkaat toimivat omista syistään ja auttavat paikaltaan (lepo, palvelut, tuki koettelemuksessa, avatut reitit). Tämä pätee myös finaaliin.

### P7. Yhtenäinen, synkkä, uskottava maailma
- Tyylitelty ja yhtenäinen ulkoasu (`docs/core/style.md`): pimeys tehdään valaistuksella, ei tummilla tekstuureilla.
- **"Sopii luontevasti"** on yleinen suunnittelusääntö: valo, kehys, portti tai rekvisiitta lisätään vain, jos paikalla on maailman sisäinen syy. Assettikitit käytetään kokonaisuuksina yhdessä paikassa.
- Luola näyttää luonnon muovaamalta; rakennettu on raunioitunutta kiveä. Ulkomaailma on kontrasti: avoin taivas, valo, ihmisten jäljet.
- UI on noir: hillitty, tekstiriveinä, väri vain merkityksellä.

## 4. Tuntuma järjestelmittäin

Agentti ei näe peliä. Tämä luku kertoo, miltä asioiden pitää tuntua, ja mittarit, joilla sitä voi arvioida ilman silmiä. Pelaajan kokemus varmistetaan aina käyttäjän pelitestillä.

| Järjestelmä | Tavoitetuntuma | Mitattava vastine |
|---|---|---|
| Liike | maahan sidottu, pieni hahmo isossa maailmassa; juoksu lyhyt purske | kävely 2,6 / juoksu 4,6 m/s, kamera lähellä ja matalalla |
| Taistelu | painava ja kallis; kevyen ja raskaan iskun selvä ero; voitettukin taistelu jättää heikommaksi | kohtaamiskartoitus (`tools/reports/encounter_census.js`): luokat favorable–overwhelming kokoluokittain ja vaiheittain |
| Hiiviskely | oikea vaihtoehto, ei pakotettu; pimeys auttaa mutta ei tee näkymättömäksi | havaintokantamat (`debug/runs/bot_run.tscn`), väijytys ×3 |
| Takaa-ajo | pelottava ja sitkeä, mutta päättyy edun käyttöön | `debug/runs/hunt_run.tscn`: jaksojen mediaani, päättymissyyt |
| Jättiläiset | lähes jumalallisia, välinpitämättömiä pienestä; iholle menevä kuolee | ensikohtaaminen tason 1 muodolla: ehtii perääntyä |
| Lepo ja evoluutio | hengähdys, jossa on riski | yllätysriski paikan mukaan, ei vakio |
| Syöminen | raskasta ja merkityksellistä, jättää jäljen | kesto, ääni, veri- ja raahausjälki |
| Kylä | jännite: kuulut joukkoon vain niin kauan kuin kukaan ei katso tarkkaan | epäilymittari (`VillageWatch.doubt`) |
| Yhteisö | kasvaa näkyvästi tekojen mukana | asukkaiden määrä, palvelut, päätökset |
| Palkinnot | jotain huomattavaa koko ajan, isoja hetkiä harvoin | ks. luku 6 rytmi |

## 5. Mitä tämä peli ei ole

Nämä on päätetty. Älä lisää niitä oma-aloitteisesti, ja tarkista päätösloki ennen kuin palautat mitään poistettua.
- Ei seuraajia eikä komennettavia liittolaisia.
- Ei tasoskaalausta eikä aluekohtaista voimakerrointa.
- Ei satunnaista syntymistä (spawneria); populaatio tulee pesistä ja simulaatiosta.
- Ei pelimäisiä aluepomoja: ei pomopalkkia, ei suljettua areenaa. Isot olennot ovat osa maailmaa.
- Ei tehtävämerkkejä, ilmoitustaulua eikä maailmaan piirrettyjä opasteita.
- Ei RTS:ää: ei resurssilaskureita, ei rakennusruudukkoa.
- Ei hyökkäysvuorojärjestelmää (käyttäjä: myöhemmin, ei nyt).
- Ei koriste-efektejä ilman pelillistä merkitystä (leijuvat lehdet, tuuliefektit).
- Ei grindiä etenemisen ehtona: yksikään eteneminen ei vaadi saman asian toistamista kokemuksen takia.
- Ei lukittuja alueita (päätös 27.11.): yhteydet ovat auki; pienet salaisuudet voivat vaatia muodon kyvyn.
- Ei moninpeliä, ei ääninäyttelyä, ei ohjaintukea (PC-peli).

## 6. 20 tuntia ilman täytettä

**Määritelmä.** "20 h" = tyypillinen ensimmäinen läpipeluu pelaajalta, joka tekee suurimman osan sivusisällöstä normaalilla tahdilla, kuolemat ja uusintayritykset mukaan lukien. Kriittinen polku (pelkkä pääjuoni) on noin 12–13 h; kaiken löytävä pelaaja noin 25 h.

**Pituus tulee tiheydestä, ei venyttämisestä.** Kielletyt keinot: kävelymatkan pidentäminen ilman sisältöä, XP-vaatimusten nosto niin, että pelaaja joutuu toistamaan, pakotettu paluu samaan paikkaan ilman muutosta, satunnaiset vihollisaallot, keräilytehtävät ilman tarinaa.

**Rytmi (tavoitteet, joihin sisältö mitoitetaan):**
| Väli | Mitä tapahtuu |
|---|---|
| 60–90 s | jotain huomattavaa: olento, jälki, löytö, näkymä, ääni, valinta |
| noin 5 min | palkinto: esine, taitotaso, tieto, oikotie, maine tai valta |
| 20–30 min | uutta: tila, mekaniikka, lajin käytös, tarinan pala, keskustelu |
| 60–90 min | iso hetki: uusi alue tai kohtaus, tehtäväketjun huipennus, ensikohtaaminen |
| 2–4 h | evoluutio (tasot 1–4) tai näytöksen käänne |

**Jännitteen vaihtelu:** vaara ja hengähdys vuorottelevat. Jokaisella alueella on paikka, jossa on rauhallista (lepopaikka, leiri, näköala), ja jokaisen ison jännitteen jälkeen tulee palkinto ja hengähdys.

**Paluu tuo aina jotain uutta:** oikotien, uuden muodon avaaman salaisuuden, muuttuneen populaation, uuden ryhmittymän tilanteen tai tarinan uuden kerroksen.

## 7. Kasvun kaari

| Vaihe | Muoto (taso) | Tavoiteaika | Mitä muuttuu tuntumassa |
|---|---|---|---|
| Synty | vauva -> heikko (taso 0) | 0–10 min | uinti, ensimmäinen ateria, ensimmäinen pelko |
| 1. evoluutio | tason 1 muoto (5 haaraa) | 60–90 min | ensimmäinen oma pelityyli; pienet alkavat väistää |
| 2. evoluutio | tason 2 muoto (7) | 3,5–4,5 h | pelaajan kokoiset ovat reiluja vastustajia; pääsy ulos on realistinen |
| 3. evoluutio | tason 3 muoto (5) | 9–10 h (ulkona) | ihmiset reagoivat kokoon ja muotoon voimakkaasti; isot ovat voitettavissa valmistautuneena |
| 4. evoluutio | tason 4 muoto (3) | 14–15 h | jättiläiset voitettavissa oveluudella ja valmistautumalla |
| Finaali | tason 4 huippu | 17,5–20 h | legenda; vastassa ainoa, joka on kasvanut yhtä pitkälle |

Haarat johtavat selvästi erilaisiin pelityyleihin (voima, varjo, itiöt, suomut, kaivaja ja niiden jatkot). Jokaisen haaran on oltava pelattavissa loppuun asti: jokainen tason 4 muoto pystyy kohtaamaan finaalin omalla tavallaan.

## 8. Tarinan kehys

Kanoninen pohja on käyttäjän käsikirjoitus `docs/core/story.md`. Sen kiinteät pisteet:
- Pelaaja syntyy Kekäleen heimoon erivärisenä; väri on ennustuksen merkki mutta muistuttaa kirottuja. Päällikkö pelkää, shamaani julistaa pelaajan kirotuksi, ja hänet heitetään kuiluun.
- Luolan karkotetut ovat oikeasti kirottuja ja sekaisin; pelaaja ei ole. Pelaaja on legendan mahdollisuus, ei valmis legenda.
- Ulos pääsee ennen kuin jättiläisiä voi kohdata.
- Ulkona päällikkö on noussut Demon Kingiksi ja vienyt suurimman osan heimosta helvettimaailmaan; pieni osa jäi ja heistä tulee liittolaisia. Pelaaja menee ihmisten kylään, pitää huppua ja ryhtyy seikkailijaksi. Evoluutiovalinnat vaikuttavat ihmisten kanssa toimimiseen.
- Myöhäisissä tehtävissä palataan luolaan voittamaan jättiläiset ja kukistetaan vuorten lohikäärmeet.
- Loppu: hyökkäys helvettimaailmaan ja kosto Demon Kingille.

**Agentin rajat tarinassa:** kiinteitä pisteitä ei muuteta. Aukot (kirouksen alkuperä, syvyyden vartijan merkitys, Demon Kingin luonne, helvettimaailman portti) täyttää agentti (käyttäjä 7.12.2026: vapaat kädet, kunhan käyttäjän suunta säilyy; `docs/core/kehityssuunnitelma_20h.md` luku 8): luonnos kirjoitetaan ensin tiedostoon `docs/tarina_luonnos.md` johdonmukaisuuden varmistamiseksi ja viedään sitten peliin. Teemat, joihin aukkojen täyttö nojaa:
- **Peili:** Demon King on pelaajan peilikuva: hänkin kehittyi, mutta pelolla ja muiden kustannuksella. Pelaaja kasvaa syömällä, selviytymällä ja oppimalla; päällikkö kasvoi ottamalla.
- **Hylätyt:** luola on täynnä hylättyjä (kirotut, vanhat kuolleet, kivisukuisten unohtuneet vartijat). Pelaaja on ensimmäinen, joka nousee ylös.
- **Kirous ja legenda ovat saman kolikon puolet:** se, mikä näytti kiroukselta, on mahdollisuus.

## 9. Päätöksenteon kompassi

Kun suunnitelma ei kerro, miten jokin tehdään, kysy järjestyksessä:
1. **Vahvistaako tämä tunnetta, jota näytös tavoittelee?** (luku 2)
2. **Onko paikalla maailman sisäinen syy?** Jos asia ei sovi luontevasti, sitä ei tehdä.
3. **Onko se luettava ja reilu?** Pelaaja ymmärtää, mitä tapahtui ja miksi, ja olisi voinut toimia toisin.
4. **Kunnioittaako se elävää maailmaa?** Ei tyhjästä syntyviä olentoja, ei maailmaa, joka pysähtyy odottamaan.
5. **Onko se dataa?** Sisältö on `data/*.json`:ssa, ei koodissa; uusi asia tarvitsee mieluiten vain datarivin.
6. **Onko tämä pienin pelattava versio?** Yksi asia kerrallaan, peli pelattavana jokaisen vaiheen jälkeen.
7. **Tehdäänkö se ensin aloitusalueelle tai yhteen paikkaan?** Järjestelmän uudet ominaisuudet viedään muualle vasta käyttäjän hyväksynnän jälkeen.

Jos vastaus johonkin on "ei", muuta suunnitelmaa tai kirjaa kysymys `docs/core/kysymykset.md`:hen ja tee turvallisin vaihtoehto.

## 10. Laatutaso: tuotantotason indie-peli (käyttäjä 7.12.2026)

Tavoite ei ole prototyyppi, jossa on 20 tuntia sisältöä, vaan **tuotantotason, korkealaatuinen indie-peli**: sellainen, jonka pelaaja ostaisi ja jota hän suosittelisi. Mittapuuna ovat pienten tiimien parhaat kolmannen persoonan toimintaroolipelit ja selviytymispelit: rajattu laajuus, mutta kaikki, mikä on pelissä, on viimeisteltyä ja yhtenäistä. **Vähemmän ja valmiimpaa voittaa enemmän ja keskeneräisempää**: jos aika ei riitä molempiin, laatu menee laajuuden edelle ja tuntibudjetti joustaa ennemmin kuin laatu.

**Tuotantotason vaatimukset näkökulmittain.** Jokainen näkökulma arvioidaan asteikolla 1–5 (1 = prototyyppi, 3 = toimiva mutta karkea, 5 = julkaisukelpoinen indie). Julkaisu vaatii vähintään 4 jokaisesta.

| Näkökulma | Taso 5 tarkoittaa | Miten agentti varmistaa ilman silmiä |
|---|---|---|
| Pelituntuma | ohjaus vastaa heti; syötepuskuri ja peruutusikkunat; jokaisella osumalla ääni, reaktio, tärähdys ja näkyvä vaikutus; säännöt johdonmukaisia | syöteviive ja peruutusikkunat datassa ja testissä; osumapalautteen tarkistuslista lajeittain |
| Liikkuminen ja kamera | ei tarttumista geometriaan, kamera ei leikkaa seinien läpi eikä peitä uhkaa, korkeuserot ja uinti sujuvia | botin jumiraportti, kameran törmäysmittaus, kuvasarjat |
| Tekoäly | ei pyörimistä, ei jumeja, tilat luettavia (huomio, epäily, jahti, luovutus), ryhmät käyttäytyvät uskottavasti | `hunt_run` jumiosuus alle 3 %, pyöriminen alle 0,5 %, kartoitukset |
| Animaatio | jokainen toiminto animoitu, ei jalkojen liukumista eikä T-asentoja, sujuvat siirtymät, osumareaktiot ja kuolemat | animaatiokattavuuden tarkistus datasta (`models.json`), kuvasarjat |
| Visuaalinen ilme | yhtenäinen tyyli, valaistus kertoo, ei leijuvia tai leikkautuvia esineitä, LOD ilman näkyvää ponnahdusta, jokaisella kyvyllä luettava efekti | proppitarkistus, `space_shots`, `style_slice`, tyyliopas |
| Ääni ja musiikki | jokaisella toiminnalla ääni ja variaatiot, tasattu miksaus, tilan ja vaaran mukaan muuttuva tunnelma, 3D-vaimennus seinien takaa | äänikattavuuden tarkistus (`data/audio.json`), äänenvoimakkuusmittaus |
| UI ja UX | luettava 720p–4K, jokainen tieto löydettävissä, ei umpikujia valikoissa, työkaluvihjeet, johdonmukainen noir | `test_ui_layout`, kuvat resoluutioilla |
| Perehdytys | ensimmäiset 15 min opettavat ilman tekstiseiniä; pelaaja ei koskaan ole hukassa siitä, mitä voi tehdä | pelitesti, vihjejonon ajoitus |
| Kirjoitus | yhtenäinen sävy, oikoluettu pelin kieli, ei kehittäjäsanastoa näkyvissä | tekstien läpikäynti datasta |
| Suorituskyky | 60 fps keskitason koneella 1080p:ssä, siirtymän lataus alle 8 s, ei yli 50 ms nykäyksiä pelatessa | ruutuaikamittaus, latausprofilointi |
| Vakaus ja tallennus | ei kaatumisia koko pelin bottiajossa, tallennus ja lataus luotettavia, vanhat tallennukset siirtyvät uuteen versioon | läpipeluubotti, tallennusmigraatiotestit |
| Asetukset ja saavutettavuus | grafiikkatasot, äänen liukusäätimet, näppäinasetukset, hiiren herkkyys, kameran tärinän säätö, tekstikoko, tekstitykset tärkeille äänimerkeille, vaaramerkit erottuvat myös värisokealle | asetusten tarkistuslista |
| Julkaisukelpoisuus | nimi, logo, tekijät, lisenssit kunnossa, versionumero, virheloki käyttäjälle, siisti asennuspaketti | `audit_assets.py --check`, vientitarkistus |

## 11. Kehitys kaikkiin suuntiin (käyttäjä 7.12.2026)

20 tuntia ei synny pelkästä sisällön lisäämisestä. Jokainen virstanpylväs kehittää **neljää suuntaa yhtä aikaa**:
1. **Sisältö:** alueet, lajit, tehtävät, hahmot, tarina.
2. **Mekaniikat:** olemassa olevien järjestelmien syventäminen (taistelu, hiiviskely, liikkuminen, ekosysteemi, syöminen, sosiaalinen vuorovaikutus, yhteisö) ja uudet mekaniikat, jotka antavat myöhemmille tunneille uutta tekemistä. Myöhäisen pelin pitää tuntua erilaiselta kuin alun, ei vain isommilta luvuilta.
3. **Esitys:** animaatio, efektit, ääni, valaistus, UI, kirjoitus.
4. **Tekniikka ja laatu:** suorituskyky, vakaus, työkalut, testit, asetukset.

Sääntö: uusi sisältö rakennetaan valmiin laadun päälle. **Pystyleikkaus ensin:** ensimmäinen pelitunti viedään tuotantotasolle ennen kuin luolaa laajennetaan, ja siitä tulee mittapuu kaikelle myöhemmälle. Kun uusi alue tai järjestelmä valmistuu, se täyttää saman tason eikä jätä viimeistelyä loppuun.

## 12. Laadun mittapuu: milloin jokin on "valmis"

Ominaisuus tai alue on valmis, kun:
- se toimii pelissä ilman virheitä lokissa ja nopeat testit menevät läpi;
- se täyttää luvun 10 tason niiltä osin kuin se koskee asiaa: animaatio, ääni, efekti, UI-teksti ja tekoäly ovat mukana, eivät "myöhemmin";
- agentti on tarkistanut sen kuvista pelaajan kuvakulmasta (leijuminen, leikkautuminen, tyyliopas) ja mittareilla (kohtaamiskartoitus, tahti, läpipeluubotti);
- se on kirjattu CLAUDE.md:n Nykytilaan ja tarvittaessa decisions.md:hen;
- sen pelattavuus on käyttäjän pelitestattavissa, ja testiohje on spoileriton ("testaa uuden alueen ensimmäinen tunti, noin 40 min").

"Pelitestaamatta" ei ole häpeä vaan tila. Se kirjataan aina.

