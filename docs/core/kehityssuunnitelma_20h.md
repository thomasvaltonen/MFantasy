# Kehityssuunnitelma: 20 tunnin peli (docs/core/kehityssuunnitelma_20h.md)

Laadittu 7.12.2026 käyttäjän pyynnöstä: "dokumentti, joka ohjaa autonomista pelinkehitystä; tavoite 20 h pelattavaa". Tämä on **konkreettinen työsuunnitelma**: virstanpylväät, työpaketit, hyväksymisehdot, mittarit, tuotantoputket ja päätöspisteet. Periaatteet, tunne ja ydinideat ovat tiedostossa `docs/core/pelin_suunta.md`; kun tämä tiedosto ja se ovat ristiriidassa, `pelin_suunta.md` voittaa (etusijajärjestys siellä). Tiedosto saa sisältää sisältötietoa; chattiin, raportteihin, `TEHTAVAT.md`:n Tehty-riveihin ja commit-viesteihin ei sisältönimiä (CLAUDE.md kohta 1).

**Ylläpito:** päivitä luku 10 (Seuranta) ja työpakettien tila suoraan paikallaan, kun paketti valmistuu; älä lisää "Päivitys"-kappaleita. Kun suunnitelma muuttuu, korjaa teksti oikeaan kohtaan ja lisää rivi `docs/core/decisions.md`:hen (CLAUDE.md kohta 2).

---

## 0. Näin agentti käyttää tätä suunnitelmaa

### 0.1 Työsilmukka (jokainen työsessio)
1. Lue `TEHTAVAT.md` (CLAUDE.md kohta 1). `[KIIRE]` ja `[ENNEN X]` ohittavat tämän suunnitelman järjestyksen.
2. Valitse seuraava paketti luvusta 10: ensimmäinen tila **Seuraava** tai **Kesken**, jonka edellytykset täyttyvät. Jos se odottaa käyttäjää (🛑), ota seuraava riippumaton paketti (luku 0.3).
3. Lue paketin pohjadokumentit (mainittu paketissa) ja `docs/core/decisions.md`:n asiaan liittyvät merkinnät.
4. Toteuta pienin pelattava versio. Sisältö dataan, ei koodiin. Uusi järjestelmäominaisuus ensin aloitusalueelle tai yhteen paikkaan.
5. Tarkista: käännöstarkistus (`--import`), kuvat pelaajan kuvakulmasta, paketin mittari. Testit CLAUDE.md:n ja muistin linjan mukaan: harvoin, vain liittyvät nopeat, koko sarja vain ennen vientiä tai pyynnöstä.
6. Commit (selkeä viesti). Päivitä CLAUDE.md:n Nykytila ja Avoimet, tämän tiedoston luku 10 ja tarvittaessa decisions.md.
7. Virstanpylvään lopussa: **laatukatselmus** (luku 4b: jokainen raita arvioidaan 1–5 ja kirjataan lukuun 10), vienti (`build/gorbave.exe` ja kopio `build/Gorbave.exe`), raportti ja pelitestipyyntö (luku 0.4).

### 0.2 Pysähtymisehdot
Pysähdy ja kysy vain, kun: tarvitset assetin, jota ei ole (luku 7), tarvitset käyttäjän päätöksen (luku 8), tai seuraava askel vaatii pelitestin tuloksen eikä riippumatonta työtä ole jäljellä. Kaikessa muussa jatka (muisti: automaattinen jatko). Ristiriita päätöslokin kanssa kerrotaan käyttäjälle ennen toteutusta.

### 0.3 Rinnakkaiset jonot (ei tyhjäkäyntiä)
Työ on jaettu jonoihin, jotta käyttäjän odottaminen ei pysäytä kaikkea:
- **Jono A, näytösten sisältö** (virstanpylväät M1–M8 järjestyksessä).
- **Jono B, kasvu ja järjestelmät** (M3; voi edetä A:n rinnalla).
- **Jono C, jatkuvat:** F8-bugit (työjärjestyksen kohta 4 eli alueiden laajennuksen jälkeen), `TEHTAVAT.md`, assettien käyttöönotto (000b), tekninen velka.
- **Jono D, mekaniikka ja laatu** (luku 4b, raidat Q1–Q14): pelituntuma, liikkuminen, tekoäly, animaatio, efektit, ääni, UI, perehdytys, suorituskyky, vakaus, asetukset ja mekaniikkojen syventäminen. Käyttäjän linja 7.12.: kehitys kaikkiin suuntiin, tavoitteena tuotantotason indie-peli (`pelin_suunta.md` luvut 10–11).
Kun A odottaa hyväksyntää, tee B:tä, C:tä tai D:tä.

**Työn jakauma (jokainen virstanpylväs):** noin puolet sisältöä (A), neljännes mekaniikkoja (B ja D:n mekaniikkaraidat), neljännes esitystä ja laatua (D). Jokainen virstanpylväs nostaa vähintään kolmea luvun 4b raitaa, eikä yksikään raita saa jäädä kahta virstanpylvästä jälkeen tavoitearvostaan (luku 10). Uusi sisältö tehdään valmiiksi samalla tasolla: animaatio, ääni, efekti ja UI-teksti kuuluvat samaan pakettiin, ei myöhemmäksi.

### 0.4 Raportointi ja pelitestipyynnöt
- Raportin ensimmäinen rivi CLAUDE.md:n mukaan (commitit, ajettiinko koko sarja, onko `build/gorbave.exe` päivitetty ja milloin).
- Pelitestipyyntö kertoo vain järjestelmän ja keston: "Testaa uuden pelin ensimmäinen tunti ja kerro, missä kohtaa tylsistyit, noin 60 min." Ei paikkoja, lajeja eikä juonta.
- Kerro aina, mitä et pystynyt tarkistamaan (tuntuma, animaatiot, valaistus, hauskuus).
- Mitattu peliaika (kestomalli, pelaajan loki) raportoidaan lukuina: "näytös I: arvio 5,4 h, tavoite 6 h".

### 0.5 Työrytmi: yötyö ja aamuraportti (käyttäjä 7.12.2026)
Käyttäjän sanoin: (1) käyttäjä antaa kehitysaikaa nukkuessaan (autonominen), (2) agentti antaa aamulla raportin ja kysyy, jos on kysyttävää, (3) käyttäjä vastaa ja joskus kokeilee peliä, (4) käyttäjä antaa palautetta ja agentti jatkaa kehitystä. Kierros toistuu.

**Yön alussa**
1. Lue `TEHTAVAT.md`, käyttäjän edellisen aamun vastaukset ja palaute (chat ja `TEHTAVAT.md`) ja tämän tiedoston luku 10.
2. Vie palaute ensin töihin: käyttäjän pelitestihavainnot ja vastaukset menevät jonon kärkeen (pelituntumassa käyttäjän palaute voittaa suunnitelman).
3. Laadi yön työlista yöpäiväkirjaan `docs/yotyo/<pvm>.md` (agentille, saa sisältää sisältöä): valitut paketit luvusta 10 kaikista jonoista (sisältö, mekaniikka, laatu; jakauma 0.3), arvioitu kesto ja mitä aamulla on pelattavissa.

**Yön aikana**
- Ei kysymyksiä kesken yön (käyttäjä nukkuu): päätöstä vaativassa kohdassa valitse turvallisin vaihtoehto, joka pysyy käyttäjän suunnassa, kirjaa se `docs/core/kysymykset.md`:hen ja ota kysymys aamuraporttiin. Hyväksyntää odottavat asiat (luku 8, CLAUDE.md) eivät etene yöllä hyväksymättä; tee silloin toisen jonon työtä.
- Pieni commit paketti kerrallaan; peli pysyy pelattavana jokaisen commitin jälkeen.
- Koko testisarja saa yöllä ajaa testikopiossa (CLAUDE.md, Testisarja kiinteästä versiosta), koska se ei viivästytä käyttäjän pelaamista; aloita se viimeistään niin, että tulos ja vienti ehtivät ennen aamua.
- Kirjaa yöpäiväkirjaan, mitä tehtiin, mitä mitattiin ja mihin jäätiin.

**Yön lopussa (ennen aamua)**
1. Viimeinen commit on pelattava; vienti Windowsille (`build/gorbave.exe`) ja Macille (`build/mac/Gorbave.zip`).
2. Päivitä CLAUDE.md:n Nykytila ja Avoimet, tämän tiedoston luku 10 (tila, mitattu peliaika, laatukortti) ja `TEHTAVAT.md`:n Tehty-rivit.
3. Kirjoita aamuraportti chattiin ja sama teksti tiedostoon `AAMURAPORTTI.md` (juuressa; korvataan joka aamu, edellinen siirretään `docs/aamuraportit/<pvm>.md`). Sisällöt nimeltä.

**Aamuraportin rakenne**
1. Ensimmäinen rivi: viedyt versiot ja niiden ajat (Windows, Mac), ajettiinko koko sarja ja mikä commit testattiin.
2. **Tehty yöllä:** 3–8 riviä järjestelmätasolla, jaoteltuna sisältö / mekaniikat / esitys ja laatu / tekniikka.
3. **Missä ollaan:** peliaika-arvio nyt vs tavoite (näytöksittäin), virstanpylväiden tila, laatukortin muutokset.
4. **Kokeile, jos ehdit** (valinnainen): yksi tai kaksi spoileritonta testiohjetta, kesto ja mitä kannattaa tarkkailla ("uuden pelin ensimmäinen puoli tuntia, noin 30 min: oliko jokin kohta tylsä tai epäreilu?").
5. **Kysymykset** (enintään 5, numeroituina): spoilerittomia, jokaisessa agentin oletus, jota käytetään, jos käyttäjä ei vastaa. Vain asiat, joita agentti ei voi ratkaista itse (luku 8 ja käyttäjän rajat).
6. **Mitä en pystynyt tarkistamaan** (tuntuma, animaatio, valaistus, ääni, Mac-version toimivuus).
7. **Seuraavaksi:** mitä seuraava yö tekee, ellei käyttäjä ohjaa toisin.

**Päivällä:** käyttäjä vastaa ja antaa palautetta chatissa tai `TEHTAVAT.md`:ssä. Jos käyttäjä on paikalla iteroimassa, toimi muistin linjan mukaan (nopea iterointi, ei testiajoja ilman pyyntöä); vastaukset ja palaute kirjataan seuraavan yön lähtötiedoiksi.

---

## 1. Lähtötila 7.12.2026

| Osa | Mitä on | Arvioitu peliaika |
|---|---|---|
| Näytös I (luola) | 5 luola-aluetta (r1–r5), heimopesät r2/r3, kirottujen torni r5, kivikansan kortteli ja holvi r4, ekosysteemi V1–V4, kohtaamiskartoitus | mittaamatta; arvio 2,5–4 h |
| Näytös II (ulkona) | 1 ulkoalue (r6): laakso, vuori, 400 m metsätie, goblin-leiri (yhteisöpolku 1), kylä majataloineen, 25 tehtävää, noin 22 puhuvaa dialogia, tien tapahtumat, vuorokausi | suunniteltu noin 1 h; mittaamatta |
| Näytös III | jättiläiset olemassa (r2: 2, r3: 1), voittoehto; kaivoksen oikotie r4:ään; ulkona vuoren lohikäärme ja tien lohikäärme | ei pelattavaa kaarta |
| Näytös IV | ei mitään | 0 |
| Kasvu | 22 muotoa tasoilla 0–4 (tasokatot 2/20/24/32/40/48), 68 taitoa (11 piilotettua), 170 varustetta | toisen tason muotoa ei ole bottiajossa saavutettu |
| **Yhteensä** | | **arvio 3,5–5 h**, varmistetaan M0:ssa |

Tunnetut esteet skaalautumiselle (CLAUDE.md Avoimet): navigoinnin reunavaroitus pois päältä, r2:n 4 tilaa näkyvät tavoittamattomina, muutama ennestään kaatuva testi, siirtymän ensikäynnin lataus 8–11 s, koko testisarja 19–31 min.

## 2. Tavoitebudjetti

### 2.1 Tunnit näytöksittäin ja alueittain
Tunnit ovat tyypillisen ensimmäisen läpipeluun aikoja (määritelmä `pelin_suunta.md` luku 6). "Kriittinen" = pääjuoneen pakollinen osuus.

| Näytös | Osa | Alue | Tavoite | Kriittinen |
|---|---|---|---|---|
| I | Herääminen, opetus, 1. evoluutio | r1 | 75–90 min | 60 min |
| I | Hämähäkkien heimopesän läpikulku | r2 | 60 min | 40 min |
| I | Liskoheimo, kristallit, tie ulos | r3 | 60 min | 45 min |
| I | Kivikansan kortteli ja holvi (sivuhaara) | r4 | 45–60 min | 0 |
| I | Kirottujen torni (sivuhaara, tarinan paljastus) | r5 | 45 min | 0 (suositeltu) |
| **I** | | | **6 h** | **2,5 h** |
| II | Ulostulo, laakso, metsätie, leiri, kylä (nyt noin 1 h) | r6 | 2,5 h | 1,5 h |
| II | Ihmispolku ja kylän syveneminen | r6 | 1 h | 0,5 h |
| II | Epäkuolleiden kampanja rajamaalla | r7 (uusi) | 1,5 h | 1 h |
| II | Demonien etujoukko ja poltettu sola | r6 / r9 juuri | 1 h | 0,5 h |
| **II** | | | **6 h** | **3,5 h** |
| III | Paluu muuttuneeseen luolaan, oikotiet | r1–r5 | 1 h | 0,5 h |
| III | Jättiläisjahdit (3 luolan jättiläistä) | r2, r3 | 2 h | 1,5 h |
| III | Syvyys: vanhojen viimeinen, kirouksen alkuperä | r8 (uusi) | 1,25 h | 1 h |
| III | Vuoret ja lohikäärmeet | r9 (uusi) + r6 huippu | 1,25 h | 0,75 h |
| **III** | | | **5,5 h** | **3,75 h** |
| IV | Valmistautuminen ja portti | r9 | 0,5 h | 0,5 h |
| IV | Helvettimaailma | r10 (uusi) | 1,25 h | 1 h |
| IV | Viimeinen kohtaaminen ja lopetus | r10 | 0,75 h | 0,75 h |
| **IV** | | | **2,5 h** | **2,25 h** |
| **Yhteensä** | | 10 aluetta | **20 h** | **12 h** |

Uudet aluetunnukset r7–r10 ovat työnimiä; lopullinen tunnus ja nimi `data/regions.json`:ssa. Alueita 10 vastaa alkuperäistä tavoitetta 6–10.

### 2.2 Sisällön määrä nyt -> tavoite
| Mittari | Nyt | Tavoite | Huomio |
|---|---|---|---|
| Alueet | 6 | 10 | r7 rajamaa, r8 syvyys, r9 vuoristo, r10 helvettimaailma |
| Tehtävät | 25 | noin 85 | II: 45, III: 25, IV: 10, I: tarinalöydöt ja ympäristötavoitteet (ei tehtäväluetteloa luolassa ennen puhuvia hahmoja) |
| Puhuvat hahmot | noin 22 dialogia | noin 50 | vain kommunikoivat lajit |
| Lajit | 57 | noin 75 | uudet r7–r10 ja ulkomaailman demonit; vanhoja käytetään uudelleen kun ekologia sallii |
| Legendaariset uhat | 3 luolan jättiläistä + 2 ulkona | 3 + 1 syvyyden + 2–3 lohikäärmettä + kampanjan johtaja + viimeinen vastus | jokainen oma kohtaaminen, ei pomopalkkia |
| Muodot | 22 | 22 | ei lisätä; viimeistellään (M3) |
| Taidot | 68 (11 piilotettua) | noin 80, kolmasosa piilotettuja | outoja, myöhään arvonsa paljastavia |
| Varusteet | 170 | porrastettu näytöksittäin | `equipment_tier` päätettävä (M3.4) |
| Lepopaikat | alueittain vaihteleva | vähintään 1 per alue + yhteisön paikat | jännitteen vaihtelu |
| Lopetukset | 0 | 3–4 epilogia | poliittinen suunta, yhteisöpolku, muoto |

### 2.3 Kasvun aikataulu (mitoitus XP:lle ja sisällölle)
| Tapahtuma | Tavoiteaika | Missä | Profiili kohtaamiskartoituksessa |
|---|---|---|---|
| Vauva -> heikko | 0–10 min | r1 | `act1_start` |
| 1. evoluutio | 60–90 min | r1 (lopussa) | `act1_t1` (tason 1 muoto L1) |
| 2. evoluutio | 3,5–4,5 h | r2/r3 | `act1_t2` (tason 2 muoto L1–L12) |
| Ulostulo | 5,5–6,5 h | r3 -> r6 | `act1_exit` (tason 2 muoto noin L14) |
| 3. evoluutio | 9–10 h | ulkona | `act2_t3` |
| 4. evoluutio | 14–15 h | näytös III | `act3_t4` |
| Finaali | 17,5–20 h | r10 | `act4_final` (tason 4 muoto lähellä kattoa) |

Profiilit lisätään `data/balance.json` `encounter.profiles`:iin M0:ssa. XP-käyrää (`balance.json` `progression.xp_tiers`) ei muuteta ennen käyttäjän pelitestiä (muistiinpano 3.12. ja decisions.md 4.12.); M3.5 säätää sen tämän taulukon mukaan.

---

## 3. Virstanpylväät (yleiskuva)

| # | Nimi | Jono | Tuottaa tunteja | Arvio (työsessioita) | Edellytys |
|---|---|---|---|---|---|
| M0 | Mittarit ja perusta | C | 0 (mittaa) | 2–3 | – |
| M1 | Luolan järjestelmät valmiiksi | A | +0,5–1 | 8–10 | M0 |
| M1b | Pystyleikkaus tuotantotasolle: ensimmäinen pelitunti | D | (asettaa laatutason) | 10–14 | M1 |
| M2 | Luola kuuteen tuntiin | A | +2–2,5 | 12–16 | M1b, käyttäjän hyväksyntä r1:n laajennukselle |
| M3 | Kasvun syvyys | B | (mahdollistaa II–IV) | 8–12 | M0 |
| M4 | Ulkomaailman ydin 3,5 tuntiin | A | +2,5 | 10–14 | M2 (tai rinnakkain), M3.2 |
| M5 | Maailma laajenee (rajamaa, demonit, suunnat) | A | +2,5 | 14–18 | M4 |
| M6 | Paluu luolaan, jättiläiset, syvyys | A | +4,25 | 16–20 | M5, M3 |
| M7 | Vuoret ja lohikäärmeet | A | +1,25 | 8–10 | M6 (tai rinnakkain M6:n jälkipuoliskon kanssa) |
| M8 | Finaali | A | +2,5 | 12–16 | M7 |
| M9 | Koko pelin tahti ja viimeistely | C | (varmistaa 20 h) | 10–14 | M8 |

Lisäksi jono D (luku 4b) kulkee koko ajan rinnalla, noin neljännes kaikesta työstä. Yhteensä noin 150–200 työsessiota. Järjestys perustuu siihen, että näytös I on perusta ja käyttäjän nykyinen testikohde; pystyleikkaus (M1b) asettaa laatutason ennen kuin sisältöä monistetaan; kasvujärjestelmät (M3) on tehtävä ennen kuin tason 3 ja 4 muotoja tarvitaan.

---

## 4. Virstanpylväät yksityiskohtaisesti

Merkinnät: 🛑 = vaatii käyttäjän hyväksynnän tai pelitestin ennen kuin asia viedään eteenpäin (ei pysäytä muita jonoja). 🎨 = vaatii assetin (luku 7). 📖 = tarinan aukko, luonnos ensin (luku 8, D1).

### M0. Mittarit ja perusta
**Tavoite:** tiedetään, montako tuntia pelissä nyt on ja missä, ennen kuin sisältöä lisätään. Ilman mittaria 20 h on arvaus.

- **M0.1 Kestomalli** `tools/reports/playtime_model.py` (+ kertoimet `tools/reports/playtime_model.json`). Laskee alueittain ja näytöksittäin minuutit datasta ja mittauksista:
  - liikkuminen: kriittisen polun pituus (`tools/playthrough.js`) ja tilojen määrä x tutkimiskerroin (alkuarvo 2,5 x suora matka), kävelynopeus 2,6 m/s;
  - kohtaamiset: kohtaamiskartoituksen ankkurit luokittain x kesto (favorable 30 s, challenging 60 s, dangerous 120 s + uusintayritys todennäköisyydellä 0,5, overwhelming 20 s havainnointi + kierto);
  - dialogit: rivit x 5 s; tehtävät: 2 min yleiskulu + tavoitteen matka; lepo, syöminen, evoluutio: datan kestot x arvioitu määrä;
  - kuolemakerroin (alkuarvo 1,25 näytös I, 1,15 muut).
  Tulos taulukkona (alue, kriittinen, sivusisältö, yhteensä) tiedostoon `debug/output/playtime_report.md` ja tämän tiedoston lukuun 10.
- **M0.2 Kalibrointi pelaajan lokista.** Peli kirjaa kierrokset `user://playtest-log.json`:iin (`core/playtest_log.gd`). Jos käyttäjän koneella on lokia, lue se (pelin user-kansio APPDATA:ssa) ja vertaa kestomallin arvioon; säädä kertoimet. Jos lokia ei ole tai se on vanha, 🛑 pyydä spoileriton pelitesti: "Pelaa uusi peli 45 min tavalliseen tapaan."
- **M0.3 Sisältöinventaario** `tools/reports/content_inventory.py`: alueittain tilat, pesät, kulkijat, kätköt, tarinalöydöt, tehtävät, puhujat, lepopaikat; vertaa luvun 2.2 tavoitteisiin.
- **M0.4 Kohtaamisprofiilit näytöksittäin** (`balance.json` `encounter.profiles`, luku 2.3) ja kartoitus r1–r3 nykyprofiileilla (`node tools/reports/encounter_census.js r1` jne.); tulos on lähtötaso M1:lle.
- **M0.5 Läpipeluubotin kattavuus:** `tools/playthrough.js` ajaa koko nykyisen kriittisen polun (uusi peli -> r6 kylä) ja sivuhaarat (`PLAY_BRANCH`). Botti mittaa reittisegmenttien keston, jumit ja tappavat kohdat. Sivuhaarat: r4 holvin ovelle (mekanismeilla oma testi), r5 laelle. R4 tarkistettu 8.12. siemenellä 1: perillä, 2 jumisiirtoa, 0 putoamista ja 3 mahdollista kuolemaa kuolemattomalla botilla. Pääreitti läpi myös siemenellä 2 (9.12.): 2 jumisiirtoa, 0 putoamista, tallennus ja paluu läpi. Viimeisellä osuudella 28/40 raakavahingon rajan ylitystä, joista viisi samassa jumikohdassa.
- **M0.6 Skaalautumisen tekninen velka** (vain se, mikä estää 10 alueen pelin):
  - navigoinnin reunavaroitus takaisin päälle, tunnetut reunat poikkeuksiksi datassa (Avoimet a);
  - r2:n tilojen tavoitettavuus tarkistettu 8.12. (`debug/runs/room_reach.tscn -- r2`): 25/25, aiemmat neljä virhehavaintoa tulivat irrallisista koristepinnoista;
  - siirtymän ensikäynnin lataus alle 11 s (populate-profilointi `SLICE_LOG=1`);
  - alueen rakennusaika ja ruutuaika budjetiksi (rakennus alle 11 s, ruutu enintään 16 ms tavoitekoneella) ja mittaus jokaisen uuden alueen yhteydessä.
- **M0.7 Dokumenttien yhtenäisyys (tehty 8.12.):** varmistettu 11 ryhmittymää ja 9 varustepaikkaa datasta. `CLAUDE.md` ja `docs/core/systems.md` päivitetty, näytösjako ja puolenpäivän tallennus vastaavat suunnitelmaa ja nykykoodia.

**Valmis, kun:** kestomalli antaa nykyiselle pelille tunnit alueittain, ja ne on kirjattu lukuun 10; kohtaamiskartoitus r1–r3 on ajettu uusilla profiileilla.

### M1. Luolan järjestelmät valmiiksi (näytös I)
**Tavoite:** näytöksen I avoimet järjestelmät (CLAUDE.md "Näytös I" a–f) toimivat ennen kuin luolaa laajennetaan, jotta laajennus täytetään valmiilla järjestelmillä. Pohjat: `docs/plans/ecology/suunnitelma_ekosysteemi.md`, `docs/core/systems.md` 5.12–5.14.

- **M1.1 Ekosysteemi V5 ja V6:** r1:n pesärakenne (hälytysportaat ja ryhmät valmiina) ja kartoituksen tavoitteet testiksi: `act1_t1`-profiilille r1:ssä vähintään 8 favorable/challenging-ankkuria ilman pesää ja enintään 2 tilannetta, joissa 3+ hyökkää ilman ennakkovaroitusta. Heimon karjaisu hälytysportaiden alle.
- **M1.2 Raskas syöminen (toteutettu, pelituntuma avoin):** suuret ateriat ovat hitaampia ja äänekkäämpiä. Siirrettävät ruhot raahataan lattiaa pitkin ja raskas ruho jättää hajujäljen. Arvioinnissa näkyvät aterian kesto ja lajin väliaikainen vaikutus. Ruokavalion etenemä näkyy tunnetuissa evoluutioehdoissa. Kohdennettu tarkistus 9.12.
- **M1.3 Oudot taidot ja piilotetut** (Näytös I c, Avoimet 7): 10–12 uutta taitoa, joiden ehto löytyy vahingossa ja joiden arvo paljastuu myöhemmin (näytöksissä II–IV: esim. kyky, jolla on merkitystä ihmisten parissa, korkeissa paikoissa tai jättiläistä vastaan). Tavoite: kolmasosa taidoista piilotettuja. Jokainen tuntuu kädessä (näkyvä vaikutus, ei pelkkä luku). Ensimmäinen uusi piilotettu taito tehty 9.12.; avautuminen ja tilannereaktio tarkistettu. Pelituntuma ja muut tämän paketin taidot avoinna.
- **M1.4 Tutkimuksen palkintojen tiheys** (Näytös I d): jokaisessa tilassa jotain löydettävää (`pelin_suunta.md` luku 6 rytmi); tarinalöydöt (kaiverrukset, jäänteet, edellisten goblinien jäljet), joista F-tutkiminen antaa tietoa ja pienen XP:n. Mittari: kestomallin "huomattavien asioiden väli" alle 90 s jokaisella alueella. Aloitusalue (9.12., siemen 4321): yksi pääreitti ja 24 huonereittiä tarkistettu kävelyverkolla. Kahden uuden löydön jälkeen viidellä aiemmin löydöttömällä sivureitillä näkyy vähintään yksi löytö. Pääreitin pisin arvioitu väli on 27 s. Todellinen etsintäaika ja muut alueet avoinna.
- **M1.5 Raskaiden olentojen rakopolku** (5.13: kivimuodostelma, opittu vastaus, kaivettu reitti pysyy).
- **M1.6 Vihollisten kyvyt muille alueille** 🛑 (aloitusalueen kolme kykyä odottavat hyväksyntää): jokaisen alueen tunnuslajille yksi selvästi näkyvä kyky; ehdolla olevat (CLAUDE.md): maavaara, tarttuminen/hidastus, katoaminen pimeään.
- **M1.7 Ensimmäinen tunti:** uintikehote näyttää nykyisen näppäinsidonnan ja taitopistevihje on täsmennetty ja lepovihje odottaa takaa-ajon päättymistä (9.12.); alkuohjaukseen merkityt kiireelliset vihjeet näkyvät ohjerivin aikana, muut odottavat. Ohje odottaa keskitettyjä ilmoituksia ja XP-palkinnot kirjataan oikean alakulman lokiin. Evoluution ajoitus avoinna; ensimmäinen evoluutio 60–90 min kohdalla (mittari: kestomalli + bottiajo + käyttäjän loki).
- **M1.8 Paluu kuoleman jälkeen (tehty, kohdennettu tarkistus 9.12.):** silmien avautuminen ja ensimmäisen tallennepisteeseen paluun kertaviesti ovat käytössä. Neljä tarkistuspistetestiä läpäisty. Siirtymän tuntuma tarkistetaan pelissä M1b.5:n yhteydessä.

**Valmis, kun:** M1.1–M1.5 ja M1.7–M1.8 pelattavissa r1:ssä, kuvat tarkistettu; 🛑 pelitesti: "uuden pelin ensimmäinen 90 min".

### M1b. Pystyleikkaus tuotantotasolle: ensimmäinen pelitunti
**Tavoite:** uuden pelin ensimmäinen tunti (aloitusnäyttö, intro, r1 ensimmäiseen evoluutioon) on tuotantotason indie-peliä jokaisella luvun 4b raidalla (arvo vähintään 4). Siitä tulee mittapuu: jokainen myöhempi alue ja järjestelmä tehdään samalle tasolle. Laajennus (M2) alkaa vasta tämän jälkeen, jotta keskeneräistä laatua ei monisteta.

- **M1b.1 Laatuauditointi:** käy ensimmäinen tunti läpi raita raidalta (Q1–Q14), kirjaa jokainen puute listaksi `docs/laatuauditointi.md` (paikka, raita, vakavuus, korjaus). Lähteet: kuvasarjat pelaajan kuvakulmasta, botin jumiraportti, äänikattavuus datasta, animaatiokattavuus `models.json`:sta, avoimet F8-raportit r1:stä, käyttäjän aiemmat pelitestit (`TEHTAVAT.md` 28.11.).
- **M1b.2 Korjaukset vakavuusjärjestyksessä:** ensin pelaajan kokemaa rikkovat (jumit, leikkautumiset, puuttuvat äänet ja animaatiot, epäselvät tilat), sitten tuntuma (osumapalaute, kamera, liike), sitten viimeistely (efektit, miksaus, UI-yksityiskohdat).
- **M1b.3 Ensimmäisen tunnin rytmi:** huomattavan asian väli alle 90 s, ensimmäinen evoluutio 60–90 min, ei tekstiseiniä; perehdytys opettaa tekemällä.
- **M1b.4 Asetukset ja saavutettavuus perustasolle** (Q12): näppäinasetukset (asetusteksti ja näppäinmerkinnät suurennettu 9.12.), hiiren herkkyys, äänen liukusäätimet ryhmittäin, grafiikkatasot, kameran tärinän säätö (tehty 9.12.), tekstitykset tärkeille äänimerkeille (neljä ensimmäistä tehty 9.12.).
- **M1b.5 Vakaus:** ei virheitä lokissa ensimmäisen tunnin bottiajoissa kolmella siemenellä; tallennus ja lataus jokaisessa vaiheessa.

**Valmis, kun:** `docs/laatuauditointi.md`:ssä ei ole ensimmäisen tunnin vakavia puutteita, jokainen raita on vähintään 4 tällä osuudella; 🛑 pelitesti: "uusi peli ensimmäiseen isoon muutokseen asti, noin 75 min; kerro jokainen kohta, joka tuntui keskeneräiseltä".

### M2. Luola kuuteen tuntiin (näytös I)
**Tavoite:** näytös I kestää tyypillisesti 6 h ilman täytettä. Pohjat: `TEHTAVAT.md` (alueiden laajennus noin 3 kertaa enemmän huoneita), CLAUDE.md työjärjestys, `docs/plans/ecology/lajikartoitus.md`, `docs/plans/world/suunnitelma_r5.md`, `docs/plans/world/suunnitelma_torni.md`.

- **M2.1 r1:n laajennus** (käyttäjän tehtävä 22.11.): noin 3x tilat, ei isommat huoneet; reviirit välimatkoin; lisätiloissa löydettävää (jäljet, raadot, kätköt, oikotiet, ympäristön laukaisimet, lepopaikat, historia); alueen oma rakenne säilyy; suorituskyky ja generointiaika seurataan. 🛑 käyttäjä pelaa ja hyväksyy ennen muita alueita.
- **M2.2 r2–r5 laajennus** samalla mallilla, alue kerrallaan (muistin automaattinen jatko pätee: raportti ja jatko). Jokainen alue tuotantoputken 5.1 mukaan.
- **M2.3 r5 ja r6 tyylin vienti** (työjärjestys 00): `cave.look`, `cave.noise`, tilat ja pesät; käyttämättömien realististen tekstuurien poisto.
- **M2.4 Lajikartoitus loppuun:** r6:n tilat, geologia, pesämuodot ja kätkövartijat.
- **M2.5 Tarinan siemenet luolassa** 📖 (story.md:n rajoissa): jättiläisten läsnäolo kuuluvina ja näkyvinä jälkinä (osittain tehty); kirottujen ja edellisten goblinien jäljet; r5:n paljastus (kirous ja legenda; "joku muu legenda joutui kaivoon"); vihjeet ulkomaailmasta (valo raoista). Kirottujen puhuvat repliikit 📖.
- **M2.6 Hengähdyspaikat:** jokaisella alueella vähintään yksi turvallisempi lepopaikka, jonka turvallisuus on luettava ympäristöstä (lepoyllätyksen laskenta ennallaan).
- **M2.7 Näytöksen III siemenet:** sinetöidyt tai yksisuuntaiset yhteydet (`shafts`, Transition ilman vastaparia), jotka avautuvat vasta paluussa; jättiläisten kätköjen ja reviirien näkyvät rajat, jotta pelaaja muistaa ne ja haluaa palata.
- **M2.8 Ulostulon ajoitus:** tyypillinen pelaaja pääsee ulos 5,5–6,5 h kohdalla tason 2 muodolla; rohkea pelaaja voi päästä aiemmin (ei lukkoja). Ulkomaailman alku ei saa olettaa vahvaa muotoa.
- **M2.9 F8-avoimet** (työjärjestys 4) alueiden laajennuksen jälkeen.

**Valmis, kun:** kestomalli: näytös I 5,5–6,5 h, kriittinen 2,5–3 h; kohtaamiskartoitus r1–r5 kunkin alueen profiilille ilman "pakollisia overwhelming"-kohtia kriittisellä polulla; 🛑 pelitesti: "koko luola omaan tahtiin, useassa istunnossa".

### M3. Kasvun syvyys (jono B)
**Tavoite:** jokainen muoto on oma pelityylinsä koko 20 tunnin ajan, ja kasvu on ajoitettu luvun 2.3 mukaan. Pohjat: `data/evolutions.json`, `data/skills.json`, `docs/core/systems.md` 5.2–5.4, `docs/plans/combat/tasapaino_v5.md`.

- **M3.1 Inventaario:** taulukko jokaisesta 22 muodosta: lajitaidot, tunnusmekaniikka, koko, nopeus, mihin mahtuu, miten ravintoketju ja ihmiset reagoivat. Puutteet näkyviin (muodot, joilla ei ole omaa tuntumaa).
- **M3.2 Tunnusmekaniikka jokaiselle haaralle** (ei jokaiselle muodolle erikseen; haaran muodot syventävät samaa): esim. varjo (pimeään sulautuminen ja takaa iskeminen), voima (työntäminen, murskaaminen, rakojen avaaminen), itiöt (myrkky, sienten kasvatus, raatojen hyödyntäminen), suomut (uinti, sukellus, kuumuuden sieto), kaivaja (lyhyt kaivautuminen, ahtaat reitit). Jokainen mekaniikka on oveluutta (`pelin_suunta.md` P1), ei pelkkää vahinkoa. Data ensin, kuvat ja yksinkertainen testi.
- **M3.3 Muodon vaikutus maailmaan:** koko ja muoto -> ravintoketju (`Ecology.caution`), ihmisten epäily (`VillageWatch`, hupun raja), raot ja matalat katot (mihin mahtuu), ryhmittymien `form_affinity`. Jokaisella tason 3–4 muodolla on toimiva tapa edetä näytöksessä II (pieni piiloutuu, iso neuvottelee tai toimii yöllä tai välikaupan kautta).
- **M3.4 Varusteporrastus:** `equipment_tier`-päätös (avoin 28.11.): porras sidotaan näytökseen ja paikkaan (aarrehuoneet, holvit, yhteisön käsityöläiset, legendaaristen uhkien kätköt), ei alueen vaikeuteen. Jokaisella näytöksellä 1–2 muistettavaa esinettä.
- **M3.5 XP-käyrä tavoiteaikoihin** 🛑 (vasta käyttäjän pelitestin jälkeen): `progression.xp_tiers` niin, että luvun 2.3 ajat toteutuvat kestomallissa ja pelaajan lokissa. Bottiajo (`tests/slow/test_sim.gd`) kertoo alarajan; botti ei hiivi, joten ihminen on nopeampi.
- **M3.6 Myöhäisen pelin taidot:** taidot ja yhdistymät (taso 10), jotka antavat keinoja legendaarisia uhkia vastaan ilman, että ne kumoavat oveluuden (esim. pidempi Arviointi, joka paljastaa rutiinin tai heikon hetken; kiipeäminen; äänen ja hajun hallinta).
- **M3.7 Haarojen kattavuus:** jokainen tason 4 muoto (3) saavutettavissa realistisella pelillä jokaisesta tason 1 haarasta jotain reittiä; evoluutioehdot luettavissa Arvioinnilla tasolla 3+.

**Valmis, kun:** inventaariotaulukko ilman aukkoja, jokaisella haaralla tunnusmekaniikka pelattavana, kasvun aikataulu kestomallissa toteutuu ±15 %.

### M4. Ulkomaailman ydin 3,5 tuntiin (näytös II, osa a)
**Tavoite:** nykyinen noin tunnin ulkomaailma kasvaa 3,5 tuntiin ja saa toisen yhteisöpolun. Pohjat: `docs/plans/community/suunnitelma_ulkomaailma_tunti.md` (V1–V7 tehty), `docs/plans/community/suunnitelma_nayttos2.md` (päätökset 3.12.), `docs/plans/community/sprintti_nayttos2.md`, `docs/plans/community/suunnitelma_seikkailija.md`, `docs/plans/world/suunnitelma_metsa_hauska.md`.

- **M4.1 Nykyisen tunnin pelitesti ja korjaukset** 🛑: "ensimmäinen tunti luolan ulkopuolella". Korjaa palautteen 1–3 isointa asiaa järjestelmätasolla (CLAUDE.md luku 7 / systems.md 7).
- **M4.2 Metsätien loput** (`suunnitelma_metsa_hauska.md` vaiheet 2–4) ja tyhjät huoneet täyteen.
- **M4.3 Ihmispolku** samalle yhteisöperustalle (`core/community.gd`, `data/community.json`; ei uutta järjestelmäpakettia): asema kylässä kasvaa -> oma paikka kylässä (majatalon huone, sitten hylätty talo kunnostettuna), ensiasukkaat (käsityöläinen, alkemisti tai vartija), yksi palvelu, yksi ekosysteemivaikutus (raivaus tai viljely verottaa saalista ja tuo petoja), ensimmäinen päätös vallan kasvaessa. Huppu ja salailu kuuluvat alkuun; avoimuus seuraa vallasta.
- **M4.4 Hupun ja muodon kattavuus:** tason 2–3 muodoilla (myös isoilla) on toimiva tapa käyttää kylää (M3.3).
- **M4.5 Tehtäväketjut** 25 -> 45: ketjuja, joissa on käänne, valinta tai seuraus toisaalla, ei "tapa N / tuo N". Uudet tavoitetyypit tarvittaessa (`escort`, `sneak`, `talk_chain`, `choose`; ulkomaailman tunti -suunnitelma 3.1).
- **M4.6 Puhujat** 22 -> 32; jokaisella puhujalla on syy, paikka vuorokaudessa ja muistettava piirre; dialogi reagoi muotoon, huppuun ja tekoihin (`alt`).
- **M4.7 Tason 3 evoluutio ulkona:** lepo- tai yhteisöpaikka, jossa evoluution voi tehdä; riski luettava; ajoitus 9–10 h.
- **M4.8 Näytöksen II keskikohdan käänne** 📖: tieto päällikön noususta ja heimon kohtalosta syvenee; leirin shamaanin ketju (`deep_fire`, `chief_trail`) johdattaa kohti näytöksiä III ja IV.

**Valmis, kun:** kestomalli r6: 3,5 h (tyypillinen), kaksi yhteisöpolkua pelattavissa, tehtäviä vähintään 45; 🛑 pelitesti "ulkomaailma omaan tahtiin noin 2 h".

### M5. Maailma laajenee (näytös II, osa b)
**Tavoite:** ulkomaailma kasvaa alueellisiin konflikteihin (`suunnitelma_nayttos2.md`: Local activities -> Regional conflicts -> Major campaigns) ja poliittisiin suuntiin. Käyttää käyttäjän ideapankin ideoita (ks. luku 8 D2).

- **M5.1 r7 Rajamaa: epäkuolleiden kampanja** 🎨 (`docs/core/ideas.md`, käyttäjä 3.12.): kylän ja leirin takana raunioituneet tilat, hautakentät ja epäkuolleiden linnake. Kolmas osapuoli hyödyntää ihmisten ja goblinien kitkaa (`suunnitelma_nayttos2.md` kohta 2). Kampanja etenee maailmatapahtumina (läsnäolon syy `raid`, pesien leviäminen ehtokielellä), ja sen johtaja (käyttäjän termi "Dread Lord") on legendaarinen uhka: kaadettavissa tason 3 muodolla valmistautuneena, tai kampanja pysäytetään muuten (liittolaiset, pyhät paikat, nostopaikkojen tuhoaminen). Rakenne: tuotantoputki 5.1 + 5.6. Tavoite 1,5 h.
- **M5.2 Demonien etujoukko** 🎨📖 (`docs/core/ideas.md`: iso demoniryhmittymä ulkona; luolan imppien etuvartio r3/r4 on sen reuna): poltetulla solalla ja vuoriston juurella partioita ja leiri; ryöstöretket kylään ja leiriin maailmatapahtumina; jäljet kertovat, minne heimo lähti. Pohjustaa näytöksen IV portin. Tavoite 1 h.
- **M5.3 Poliittiset suunnat** (rauha ja tasa-arvo / goblinien ylivalta / ihmisten ylivalta): vasta kun kaksi polkua toimii (päätös 3.12.). Ei erillistä valintaruutua: suunta syntyy päätöksistä (`community decide`), maineesta ja ristiriitojen ratkaisuista. Jokaisella suunnalla pysyvät seuraukset (kauppa, partiot, kuka auttaa näytöksessä IV, lopetus).
- **M5.4 Sekayhteisö** (vaativa polku): molempien palvelut ja kitka (resurssikiistat, epäluulo) tapahtumina.
- **M5.5 Ryhmittymät toimivat ilman pelaajaa:** retkikunnat luolaan ja vuorille, vahvat taistelijat kilpailijoina (maailman tilaan vaikuttavia, ei seuraajia).

**Valmis, kun:** kestomalli näytös II 5,5–6,5 h; poliittinen suunta näkyy vähintään kolmessa paikassa maailmassa; 🛑 pelitesti "uusi ulkoalue noin 90 min".

### M6. Paluu luolaan, jättiläiset ja syvyys (näytös III, osa a)
**Tavoite:** luola, jota pelaaja pelkäsi, on nyt hänen metsästysmaansa, mutta syvemmällä odottaa jotain vanhempaa. Pohjat: `docs/plans/world/suunnitelma_luola.md`, `docs/plans/ecology/suunnitelma_heimot.md`, `docs/core/systems.md` 5.13, `data/lore.md`.

- **M6.1 Syy palata** 📖: shamaanin ketju ja kirouksen lähde (story.md: "Myöhäisimmissä palataan luolaan voittamaan jättiläiset"; seikkailijasuunnitelman "syvyyden vanhat tulet").
- **M6.2 Muuttunut luola:** poissaolon aika simuloidaan (`Ecosystem.catch_up`): pesät, joita pelaaja harvensi, on vallattu tai ne ovat elpyneet; heimot ovat reagoineet näytöksen I tekoihin; kirottujen torni on muuttunut. Jokaisella alueella vähintään kaksi näkyvää muutosta. Uudet sisäänkäynnit ulkoa (kaivoksen oikotie r4:ään tehty; lisää yksisuuntaisia kuiluja M2.7:stä).
- **M6.3 Jättiläisjahti-malli** (tuotantoputki 5.6) kolmelle luolan jättiläiselle: tutki (Arviointi, jäljet, rutiini), valmistaudu (ympäristö, liittolaisten siunaus `blessing_vs_giants`, varusteet, taidot), kohtaa oveluudella (yksilökohtainen oppiminen 5.13: jättiläinen oppii vastakeinon 1–2 käytön jälkeen), kaada, kätkö, maailman reaktio (heimopesä hajoaa, vallataan tai kostaa). Kuningattaren kuolema herättää emon raivoon (r2, suunniteltu). 30–40 min per jättiläinen.
- **M6.4 r8 Syvyys** 🎨📖: uusi syvin alue r3:n tai r5:n alla (lore: kivisukuiset kaivoivat luolan ensimmäisinä ja vartioivat vanhoja saleja; Syvyyden vartija on viimeinen vanhoista). Oma rakenne (esim. pystysuora kuilu ja muinaiset kerrokset), kivikansan kitti kokonaisuutena vain siellä, missä se on perusteltua. Kirouksen alkuperä paljastuu 📖. Syvyyden vartija on legendaarinen uhka, mutta kohtaaminen voi ratkaista muutenkin kuin taistelemalla (kivisukuisten maine, `stone_kin`).
- **M6.5 Tason 4 evoluutio** 14–15 h: rituaalinen, paikka ja riski luettavissa.
- **M6.6 Voittoehto ei lopeta peliä:** kaikkien luolan jättiläisten kaatuminen on virstanpylväs ja avaa tien näytökseen IV (story.md Toteutus).

**Valmis, kun:** kolme jättiläisjahtia pelattavissa alusta loppuun, r8 pelattavissa, kestomalli M6 noin 4,25 h; 🛑 pelitesti "yksi jättiläisjahti valmistautumisesta loppuun".

### M7. Vuoret ja lohikäärmeet (näytös III, osa b)
**Tavoite:** story.md: "kukistetaan vuorten lohikäärmeet". Pohjat: decisions.md 26.11. ja 4.12. (vuori, huipun lohikäärme ei ole aluepomo), `docs/core/kysymykset.md` 7.

- **M7.1 r9 Vuoristo** 🎨: korkea, avoin, tuulinen alue (kontrasti luolalle ja metsälle), yhteys r6:sta poltetun solan kautta. Vertikaalisuus pelimekaniikkana: kielekkeet, luolat vuoren sisällä, lohikäärmeiden pesät.
- **M7.2 Lohikäärmeet** (2–3, nykyinen huipun lohikäärme ja tien lohikäärme mukaan lukien): jokainen oma legendaarinen kohtaaminen tuotantoputken 5.6 mukaan. Ilma ja korkeus muuttavat taistelua (suojat, ahtaat paikat, joihin lohikäärme ei mahdu, oikea hetki laskeutumisen jälkeen). Ennakkovaroitus ja väistettävyys pätevät myös lentohyökkäyksiin.
- **M7.3 Portin löytäminen** 📖: demonien jäljet vuoristossa johtavat helvettimaailman porttiin (yhteys M5.2:een ja M8:aan).

**Valmis, kun:** r9 pelattavissa, vähintään 2 lohikäärmekohtaamista, portti löydettävissä; kestomalli noin 1,25 h.

### M8. Finaali (näytös IV)
**Tavoite:** story.md: "Hyökkäys helvettimaailmaan ja kosto Demon Kingille." Ei seuraajia (päätös), ei pomopalkkia (päätös; ks. D3).

- **M8.1 Valmistautuminen maailmatilana:** yhteisö ja liittolaiset valmistautuvat omista syistään: varusteet, siunaukset, portin avaaminen tai vartiointi. Liittolaiset taistelevat omana rintamanaan portilla maailmatapahtumana (eivät seuraa pelaajaa); heidän onnistumisensa riippuu yhteisön tilasta ja poliittisesta suunnasta. Mitä enemmän pelaaja on rakentanut, sitä enemmän apua on paikallaan.
- **M8.2 r10 Helvettimaailma** 🎨📖: oma tyyli `docs/core/style.md`:n laajennuksena (tyylitelty: tuhka, hiillos, mustunut kivi, lämmin ja uhkaava valo; samat materiaalisäännöt). Heimo, joka lähti päällikön mukana: osa muuttunut, osa epäröi (mahdollisuus kääntää heitä, maineen ja dialogin kautta 📖). 1,25 h.
- **M8.3 Viimeinen kohtaaminen** 📖: päällikkö on pelaajan peili (`pelin_suunta.md` luku 8): hänkin kehittyi. Kohtaaminen käyttää kaikkea opittua (oveluus, ympäristö, muodon tunnusmekaniikka); jokaisella tason 4 muodolla on reilu tapa voittaa. Vaiheittainen kohtaaminen, joka kerrotaan kehon, käytöksen ja ympäristön kautta.
- **M8.4 Lopetukset:** 3–4 epilogia poliittisen suunnan, yhteisöpolun ja muodon yhdistelmänä (lyhyet tekstikuvat noir-tyylillä, järjestelmäviestien sävyssä); peli jatkuu vapaana maailmana lopun jälkeen.
- **M8.5 Lopputekstit** (Tekijät, `assets/CREDITS_GAME.md`).

**Valmis, kun:** finaali pelattavissa alusta loppuun kaikilla kolmella tason 4 muodolla (botti ja kartoitus), kestomalli noin 2,5 h; 🛑 pelitesti "loppu omaan tahtiin".

### M9. Koko pelin tahti, viimeistely ja julkaisuehdokas
**Tavoite:** 20 h on todennettu, ja peli on julkaisukelpoinen tuotantotason indie-peli: tasapainossa, vakaa, viimeistelty ja jokainen luvun 4b raita vähintään 4 koko pelissä.

- **M9.1 Koko pelin läpipeluubotti:** uusi peli -> loppu, kaikki näytökset, reitti- ja jumiraportti; tallennus ja lataus jokaisessa näytöksessä; puolenpäivän checkpoint toimii kaikkialla.
- **M9.2 Kestomalli ja pelaajan loki:** näytökset luvun 2.1 rajoissa (±10 %); kriittinen polku 11–13 h.
- **M9.3 Tasapaino kohtaamisina:** kartoitus jokaiselle alueelle sen profiilille; ei pakollisia overwhelming-kohtia kriittisellä polulla; jokainen haara pärjää.
- **M9.4 Suorituskyky:** alueen rakennus ja ruutuaika budjetissa kaikilla 10 alueella; latausaika siirtymissä.
- **M9.5 UI ja tekstit:** 720p-luettavuus (Avoimet 0), sulkuanimaatiot, kaikki uudet näkymät noir-teemassa.
- **M9.6 Äänet** (Avoimet e): perheäänet uusille lajeille, alueiden tunnelmat r7–r10, äänenvoimakkuuksien tasaus.
- **M9.7 Lisenssit ja tekijät** (Avoimet 2), `python tools/audit_assets.py --check`.
- **M9.8 Pelin nimi ja logo** (Avoimet 10) 🛑.
- **M9.9 Koko testisarja kiinteästä commitista** (CLAUDE.md) ja vienti.
- **M9.10 Koko pelin laatuauditointi** (kuten M1b.1, kaikki alueet): ei avoimia vakavia puutteita; F8-jono tyhjä vakavista.
- **M9.11 Julkaisupaketti:** versionumero näkyvissä, virheloki käyttäjän kansioon (kaatuessa), siisti asennus- tai zip-paketti, tallennusten siirto vanhoista versioista testattu.
- **M9.12 Käyttäjän koko läpipeluu** 🛑 useassa istunnossa; palaute järjestelmätasolla (CLAUDE.md luku 7) ja korjauskierrokset, kunnes käyttäjä pitää peliä valmiina.

---

## 4b. Mekaniikka- ja laaturaidat (jono D)

Raidat kulkevat kaikkien virstanpylväiden rinnalla. Jokaisella on nykytila (arvio 1–5, tarkistetaan M1b.1:ssä), tuotantotason tavoite, konkreettiset toimet ja varmistus. Raidan toimet kohdistetaan aina ensin ensimmäiseen tuntiin (M1b), sitten virstanpylvään omaan sisältöön. Arviot päivitetään lukuun 10 jokaisen virstanpylvään laatukatselmuksessa.

### Mekaniikkaraidat (syventävät pelattavuutta, jotta tunti 15 tuntuu eri peliltä kuin tunti 1)
- **Q1 Taistelu.** Nyt: kevyt kombo, raskas isku, väistö ansaittuna, väijytys, keskeytysväli, vihollisten kyvyt aloitusalueella. Tavoite: syötepuskuri ja peruutusikkunat datassa (`balance.json` `feel`), osumapalaute jokaisessa iskussa (ääni, reaktio, tärähdys, efekti), jokaisella haaralla oma taistelutapa (M3.2), vihollisilla 1–3 luettavaa kykyä lajeittain, ympäristö osana taistelua (kielekkeet, irtokivet, ahtaat kohdat), isot vastustajat vaiheittain (5.6). Varmistus: kohtaamiskartoitus, väistettävyystestit, osumapalautteen tarkistuslista lajeittain.
- **Q2 Hiiviskely ja oveluus.** Nyt: valoon perustuva havainto, ääni käytäviä pitkin, harhautus, irtokivet, raadonsyönti, ryhmittymien yllyttäminen. Tavoite: havaintotilat luettavia (vihollisen epäily näkyy ja kuuluu), ääni- ja hajuharhautuksen syvennys, ympäristön laukaisimia jokaiselle alueelle, opportunismin tilaisuuksia ekosysteemistä (lajien väliset kohtaamiset pelaajan nähtävissä), myöhäisen pelin keinot (M3.6). Varmistus: havaintokantamat, kartoitus "hiipien ohitettavissa" -ankkureille.
- **Q3 Liikkuminen ja tutkiminen.** Nyt: kävely, purskejuoksu, hyppy, uinti, ahtaat raot. Tavoite: sujuva liike epätasaisella maalla ilman tarttumista; kiipeäminen tai kielekkeiden käyttö vain siellä, missä se sopii luontevasti (luola, vuoristo); haarojen liikekyvyt (kaivautuminen, sukellus, murskaus); kartta ja oma tietokirja (Q14). Varmistus: botin jumiraportti, kameran törmäysmittaus.
- **Q4 Tekoäly ja ekosysteemi.** Nyt: tila-automaatti, läsnäolon syyt, hälytysportaat, ryhmät, takaa-ajon jumiosuus 10–17 %. Tavoite: jumiosuus alle 3 %, pyöriminen alle 0,5 %, lajien välinen reagointi näkyy pelaajalle (saalistus, reviirikiistat, raadonsyönti), yksilökohtainen oppiminen isoilla, ekosysteemi reagoi pelaajan tekoihin näkyvästi (M6.2). Varmistus: `hunt_run`, `eco_run`, kartoitukset.
- **Q5 Selviytyminen, syöminen ja lepo.** Nyt: nälkä, lepoyllätys, evoluutio lepohetkenä. Tavoite: raskas syöminen (M1.2), syödyn lajin vaikutus kasvuun, lepopaikkojen luettavuus, ulkomaailmassa ruoan ja levon lähteet yhteisön kautta. Varmistus: kestomallin lepo- ja syömiserät, pelitesti.
- **Q6 Sosiaalinen vuorovaikutus ja yhteisö.** Nyt: lahjat, uhkailu, dialogi `alt`-reaktioin, maine, valta, yhteisöpolku 1, huppu ja epäily. Tavoite: dialogi reagoi muotoon ja tekoihin joka hahmolla, yhteisön kasvu näkyy maailmassa (rakennukset, asukkaat, palvelut), päätösten seuraukset näkyvät useassa paikassa, poliittiset suunnat (M5.3). Varmistus: dialogikattavuus datasta, päätösten seurausten lista.

### Esitysraidat
- **Q7 Animaatio.** Tavoite: jokaisella toiminnolla animaatio (myös syöminen, raahaus, lepo, evoluutio, dialogi), ei liukumista, sujuvat siirtymät, osumareaktiot ja kuolemat jokaiselle lajille; UAL ensin (muisti). Varmistus: animaatiokattavuusskripti (`tools/anim_coverage.py`, rakennetaan) ja kuvasarjat.
- **Q8 Efektit ja valaistus.** Tavoite: jokaisella kyvyllä ja osumalla luettava efekti, valaistus kertoo paikasta (`docs/core/style.md`), sumu ja varjot alueittain, LOD ja kasvillisuus ilman ponnahduksia. Varmistus: `debug/shots/ability_shot.tscn`, `style_slice`, kuvat liikkeessä.
- **Q9 Ääni ja musiikki.** Nyt: CC0-äänet, perheäänet, alueiden tunnelmat, osa UI-äänistä puuttuu (`docs/plans/ui/ui_sounds.md`). Tavoite: jokaisella toiminnolla ja lajilla ääni variaatioineen, tasattu miksaus (väylät ja voimakkuudet), tunnelma muuttuu vaaran ja paikan mukaan (hiljaisuus, jännite, taistelu, hengähdys), musiikki harkiten (tunnelmaa tukeva, ei jatkuva), lisenssit kirjattu (Avoimet e). Varmistus: äänikattavuusskripti datasta (`data/audio.json` vs lajit ja toiminnot), voimakkuusmittaus.
- **Q10 UI, UX ja kirjoitus.** Tavoite: kaikki näkymät noir-teemassa ja luettavia 720p–4K, ei umpikujia, työkaluvihjeet, tehtäväluettelo ja tietokirja, järjestelmäviestien sävy yhtenäinen, pelin tekstit oikoluettuja ja ilman kehittäjäsanastoa. Varmistus: `test_ui_layout`, `debug/shots/ui_shots.tscn`, tekstien läpikäynti.
- **Q11 Perehdytys.** Tavoite: jokainen mekaniikka opetetaan, kun sitä tarvitaan ensimmäisen kerran, tekemällä ja yhdellä lyhyellä vihjeellä; pelaaja ei ole hukassa siitä, mitä voi tehdä; myös ulkomaailman ja yhteisön mekaniikoille. Varmistus: vihjejonon kattavuus (`data/hints.json` vs mekaniikat), pelitesti.

### Tekniset raidat
- **Q12 Asetukset ja saavutettavuus.** Tavoite: grafiikkatasot, äänen väylät, näppäinasetukset, hiiren herkkyys ja kääntö (pystysuunnan kääntö tehty 9.12.), kameran tärinän säätö, tekstikoko (kehotteiden, alkuohjeiden, viestilokin ja äänitekstitysten suurennus tehty 9.12.), tekstitykset tärkeille äänimerkeille (peli nojaa ääneen: "kuuluu ennen kuin näkyy"), vaaramerkit muotona ja liikkeenä eikä vain värinä. Ei vaikeustasoja, jotka rikkovat suunnittelua (ei tasoskaalausta); jos käyttäjä haluaa helpotuksen, se on erillinen päätös.
- **Q13 Suorituskyky ja vakaus.** Tavoite: 60 fps keskitason koneella 1080p:ssä, siirtymän lataus alle 11 s, ei yli 50 ms nykäyksiä, ei kaatumisia koko pelin bottiajossa, tallennusten siirto versioiden välillä. Varmistus: ruutuaikamittaus, latausprofilointi, läpipeluubotti, migraatiotestit.
- **Q14 Tieto ja muisti (uusi mekaniikka).** Arvioinnin tulokset kertyvät pelaajan tietokirjaan (lajit, tavat, heikkoudet, paikat, tarinalöydöt): pelaajan oppiminen näkyy, ja se palkitsee tutkimisen (`pelin_suunta.md` P4). Noir-UI, ei spoilaa mitään, mitä pelaaja ei ole itse havainnut. Varmistus: testi, että kirjaan tulee vain havaittua.

---

## 5. Tuotantoputket (Definition of Done)

Jokainen uusi sisältö kulkee oman putkensa läpi. Kopioi tarkistuslista työn alle ja merkitse rivit.

### 5.1 Uusi alue tai alueen laajennus
1. Suunnitelma `docs/suunnitelma_<alue>.md`: tunnelma yhdellä lauseella, oma rakenne (ei toista muiden rakennetta), tuntibudjetti (luku 2.1), kriittinen polku ja sivusisältö, ryhmittymät ja lajit elinympäristön mukaan, legendaariset uhat, lepopaikat, tarinalöydöt, yhteydet.
2. Geometria `tools/gen_regions.js` (ei käsin JSONiin) -> `data/regions.json`; `tools/bake_sites.gd`.
3. Tilat `data/spaces.json` 8 kerroksella (systems.md 5.8); naapuritilat eroavat koon tai sävyn mukaan.
4. Ekologia: pesät (`world/dens/`, harvinaisia), kulkijat läsnäolon syineen, ryhmät ja hälytysportaat (`data/organization.json`), reviirit välimatkoin.
5. Tyyli: `cave.look`/geologia tai ulkoalueen paletti, valot vain syystä, saumat.
6. Löydettävää joka tilassa: kätköt (`data/stashes.json`), tarinalöydöt, oikotiet, näkymät.
7. Tarkistukset: kuvat (`debug/shots/space_shots.tscn`), proppitarkistus, `debug/runs/room_reach.tscn`, läpipeluubotti, kohtaamiskartoitus alueen profiilille, kestomalli, rakennus- ja ruutuaika.
8. Kirjaus: CLAUDE.md Nykytila, `data/lore.md` (alkuperät), tämän tiedoston luku 10.

### 5.2 Tila (space)
Tehtävä pelissä, pääpiirre + 2–3 tukipiirrettä, ensivaikutelma sisäänkäynniltä, vähintään 2 reittiä, suoja ja tähystys, aistit, tarina, muutos (ehtokieli), muistettava lause. Tila, jossa ei ole mitään löydettävää, on keskeneräinen.

### 5.3 Tehtävä
- Syntyy maailmasta (havainto, kuultu, tapahtuma; `starts_on`), ei ilmoitustaululta. Antaja on hahmo, jolle asia kuuluu.
- Teot lasketaan, vaikka tehtävää ei ole otettu.
- Vähintään yksi seuraavista: valinta, käänne, seuraus toisaalla, uusi paikka, uusi tieto. Pelkkä "tapa N / tuo N" on sallittu vain osana ketjua.
- Palkinto rytmin mukaan (`pelin_suunta.md` luku 6), data `data/quests.json`.
- Tarkistus: tehtäväketju läpi botilla tai testillä, Tab-valikon teksti spoileriton suhteessa sijaintiin (ei tarkkaa paikkaa).

### 5.4 Puhuva hahmo
Kommunikoiva laji (`ecology.json` `communicates`), syy olla paikalla, päivärytmi (`Villager.pick_spot`), 2–3 valintaa dialogissa, reaktio muotoon, huppuun, maineeseen ja tekoihin (`alt`), repliikit dataan (`data/dialogue.json`). Sävy: lyhyt, maailmaan sopiva; ei selittävää kerrontaa.

### 5.5 Uusi laji
Elinympäristö ja ravintoketju (`ecology.json`), ryhmittymä, kokoluokka (`size_class`), läsnäolon syyt, käytös (temper, rutiinit), yksi tunnistettava piirre tai kyky näkyvällä ennakolla, ääni (perheääni), Arvioinnin tasot, malli ja animaatiot (UAL ensin), kuvatarkistus.

### 5.6 Legendaarinen uhka (jättiläinen, lohikäärme, kampanjan johtaja, viimeinen vastus)
1. **Läsnäolo ennen kohtaamista:** äänet, jäljet, tuhot, muiden lajien pelko; nähtävissä kaukaa ennen kuin se on vaarallinen.
2. **Rutiini:** syö, kulkee, nukkuu; välinpitämätön pienestä (`attention`), luettava suuttumisen raja.
3. **Tutkittava:** Arviointi paljastaa tasoittain rutiinin, heikon hetken ja vastakeinot.
4. **Valmistautuminen:** ympäristö (rakoja, korkeuksia, sortuvia kohtia), liittolaisten apu paikaltaan, varusteet, taidot.
5. **Kohtaaminen:** 2–3 omaa hyökkäystä näkyvin ennakoin; vaiheet kerrotaan kehon ja käytöksen kautta; oppii vastakeinon 1–2 käytön jälkeen (5.13); ei pomopalkkia, ei suljettua areenaa.
6. **Ratkaisu:** kaato tai vaihtoehtoinen ratkaisu, kätkö, maailman reaktio (heimo, ekologia, maine), järjestelmäviesti.
7. **Tarkistus:** väistettävyys- ja ennakkotestit (`tests/test_survival.gd` -periaatteet), kartoitus profiilille, kuvat.

### 5.7 Muoto (evoluutio)
Tunnusmekaniikka (haaran), 1–2 lajitaitoa, ulkonäkö (malli, koko, kamera), ehdot ehtokielellä (löydettävissä vahingossa, luettavissa Arvioinnilla), vaikutus maailmaan (M3.3), toimiva tapa edetä jokaisessa myöhemmässä näytöksessä.

### 5.8 Tarina-aines 📖
Story.md:n kiinteät pisteet ennallaan. Luonnos `docs/tarina_luonnos.md`:hen, sitten luvun 8 D1:n mukaan. Kerronta: välähdykset, löydöt, ympäristö, lyhyet repliikit; ei kertojaa eikä ääninäyttelyä.

---

## 6. Mittarit ja työkalut

| Työkalu | Mitä mittaa | Tila |
|---|---|---|
| `tools/reports/playtime_model.py` | peliaika alueittain ja näytöksittäin | **rakennetaan M0.1** |
| `tools/reports/content_inventory.py` | sisällön määrä vs tavoite | **rakennetaan M0.3** |
| `node tools/playthrough.js` | kriittinen polku, jumit, tappavat kohdat, tallennus | olemassa; laajennetaan näytöksiin |
| `node tools/reports/encounter_census.js <alue>` | todellisten kohtaamisten vaikeus profiileittain | olemassa |
| `python tools/reports/outdoor_pacing.py` | ulkoalueen tahti ja XP suhteessa tasokattoon | olemassa; yleistetään kestomalliin |
| `debug/runs/route_census.tscn`, `debug/runs/room_reach.tscn` | reitin varren uhat, tilojen saavutettavuus | olemassa |
| `debug/runs/hunt_run.tscn` | takaa-ajon tuntuma | olemassa |
| `debug/runs/eco_run.tscn` | ekosysteemin vakaus | olemassa |
| `tests/slow/test_sim.gd`, `debug/runs/bot_run.tscn` | evoluutioiden ajoitus (alaraja) | olemassa |
| `user://playtest-log.json` | käyttäjän todellinen peliaika ja kuolinsyyt | olemassa; luetaan kalibrointiin |
| `debug/shots/space_shots.tscn`, `debug/shots/style_slice.tscn` | kuvatarkistus | olemassa |

---

## 7. Assettitarpeet

Assetit pyydetään **etupainotteisesti ja niputettuina**, jotta käyttäjä voi tuottaa niitä samalla kun agentti tekee muuta. Pyyntö on tekninen ja spoileriton (CLAUDE.md 6.6): muoto, koko, asento, määrä, kansio (`assets/_source/incoming/` + `<nimi>.txt`), ei käyttötarkoitusta tarinassa. Tarkista ensin tuodut ja käyttämättömät (`assets/_unused/KARTOITUS.md`, `assets/_source/could_use/`, `*_owner`-paketit) ennen kuin pyydät uutta (muisti: kitit kokonaisuuksina).

| Virstanpylväs | Tarve (agentin tieto) | Pyydä viimeistään |
|---|---|---|
| M5.1 | epäkuolleiden kampanjan uudet lajit (2–4), johtaja, linnakkeen ja hautakenttien rakennuskitti (yksi kokonaisuus) | M4:n alussa |
| M5.2 | demonien etujoukon lajit (2–3, imp-mallin jatkoksi), leirin rekvisiitta | M4:n alussa |
| M4.3 | ihmispolun asukkaat (2–3 ihmishahmoa), kunnostettavan talon sisätila (Modular Village -kitti olemassa) | M3:n aikana |
| M6.4 | syvyyden vanhojen vartijan malli (jättiläiskokoluokka), syvyyden ympäristön kitti | M5:n alussa |
| M7 | 1–2 lohikäärmeen lisämallia (nykyiset tarkistetaan ensin), vuoriston kasvillisuus ja kalliot | M6:n alussa |
| M8 | helvettimaailman ympäristö (kitti), muuttuneet heimolaiset (2–3), viimeinen vastus (iso, kehittynyt goblin-hahmo; ihmismäinen, riggaus UAL) | M6:n lopussa |
| M9.6 | äänet uusille alueille ja lajeille (OpenGameArt-paketit, synteesi `tools/audio/synth_sfx.py`) | jatkuva |

---

## 8. Käyttäjän päätöspisteet

Kysy spoilerittomasti, ehdota oletus ja jatka muuta työtä odottaessa. Kirjaa vastaus decisions.md:hen ja tähän lukuun.

**Käyttäjän vastaus 7.12.2026:** "You are free to do however you like but keep in mind the direction I was taking the game." Agentti ratkaisee sisältö- ja suunnittelupäätökset D1–D3 ja D6–D8 taulukon oletusten mukaan, kunhan ratkaisu pysyy käyttäjän suunnassa (`docs/core/story.md`:n kiinteät pisteet, `docs/core/decisions.md`, käyttäjän suunnitelmat, muistiin kirjatut linjat, `pelin_suunta.md` luvut 3 ja 5):
- **D1:** agentti kirjoittaa tarinan aukot (`docs/tarina_luonnos.md` ensin) ja vie ne peliin; kiinteitä pisteitä ei muuteta.
- **D2:** ideapankin käyttäjän omat ideat (epäkuolleiden kampanja, demonien ryhmittymä ulkona) ovat käytössä tässä suunnitelmassa.
- **D3, D6, D8:** taulukon oletukset ovat voimassa.
- **D4 (XP-käyrä) ja D5 (vienti aloitusalueelta muualle) eivät muutu:** ne odottavat yhä käyttäjän pelitestiä tai hyväksyntää (CLAUDE.md:n hyväksyntäsääntö ennallaan); odotus ei pysäytä työtä (rinnakkaiset jonot 0.3).
- Käyttäjän uusin palaute voittaa aina; jos ratkaisu on ristiriidassa aiemman käyttäjän linjan kanssa, kysy.

| # | Päätös | Spoileriton kysymys käyttäjälle | Oletus | Tarvitaan ennen |
|---|---|---|---|---|
| D1 | Tarinan aukkojen täyttö (kirouksen alkuperä, syvyyden merkitys, viimeisen vastuksen luonne, portti, lähteneen heimon kohtalo) | "Tarinan myöhempiin osiin tarvitaan muutama uusi käänne käsikirjoituksesi pohjalta. Saanko kirjoittaa ne itse niin, ettet näe niitä etukäteen?" | kyllä; agentti pysyy story.md:n kiinteissä pisteissä | M2.5 (kirotut), M4.8 |
| D2 | Ideapankin käyttäjän omien sisältöideoiden käyttö myöhempien näytösten pohjana (ideas.md: ei toteuteta ilman pyyntöä) | "Saanko käyttää aiemmin ideapankkiin kirjaamiasi sisältöideoita myöhempien näytösten rakennuspalikoina?" | kyllä | M5 |
| D3 | Viimeinen kohtaaminen ja "ei pomopalkkia" -sääntö | "Saako pelin viimeisessä kohtaamisessa olla poikkeuksellisesti pomopalkki, vai pysytäänkö linjassa, että vaara luetaan olennosta itsestään?" | linja pysyy (ei palkkia) | M8.3 |
| D4 | XP-käyrä | pelitestin jälkeen: "Tuntuiko kasvu liian hitaalta, sopivalta vai liian nopealta?" | ennallaan pelitestiin asti | M3.5 |
| D5 | Uusien järjestelmäominaisuuksien vienti aloitusalueelta muualle | "Uusi järjestelmä on aloitusalueella; testaa se noin 20 min. Saako sen viedä muualle?" (niputetaan virstanpylväittäin) | odota hyväksyntää | M1.6, M2.2 |
| D6 | Kuolema finaalissa | "Pitäisikö pelin lopussa kuoleman palauttaa samaan tapaan kuin muualla?" | kyllä, puolenpäivän checkpoint | M8 |
| D7 | Pelin nimi | 3–5 spoileritonta vaihtoehtoa | – | M9.8 |
| D8 | Toimitusjärjestys | "Haluatko ensin pidemmän luolan vai pidemmän ulkomaailman?" | luola ensin (M1–M2), ulkomaailma rinnalla (M4) | vain jos käyttäjä haluaa muuttaa |

---

## 9. Riskit ja vastatoimet

| Riski | Vaikutus | Vastatoimi |
|---|---|---|
| Kestomalli on epätarkka (agentti ei pelaa) | 20 h on näennäinen | kalibrointi pelaajan lokista jokaisen pelitestin jälkeen; raportoi arvio ja epävarmuus erikseen |
| Pituus kasvaa kävelystä | tylsyys | rytmimittari (huomattavan väli alle 90 s), kielletyt keinot (`pelin_suunta.md` luku 6) |
| Testisarja hidastuu alueiden myötä (nyt 19–31 min) | kehitys hidastuu | alueiden välimuisti, rinnakkaisajo, uudet testit tiedostokohtaisesti nopeaan ryhmään kun mahdollista; muistin testilinja |
| Suorituskyky 10 alueella | ruutuaika, lataukset | budjetit M0.6, mittaus jokaisen alueen kohdalla |
| Hyväksyntäjono pysäyttää työn | tyhjäkäynti | rinnakkaiset jonot (0.3), niputetut pelitestipyynnöt |
| Tarina ajautuu käyttäjän näkemyksestä | käyttäjän tarina ei toteudu | story.md kiinteänä, luonnos-tiedosto, D1 |
| Haarojen määrä x polut x suunnat = kombinaatioräjähdys | keskeneräisiä polkuja | yksi polku läpi ensin (päätös 3.12.), tunnusmekaniikka haaroittain (ei muodoittain), lopetukset yhdistelminä |
| Assetit viivästyvät | sisältö jumittuu | pyynnöt etupainotteisesti (luku 7), käytä olemassa olevaa ensin |
| Isot muodot eivät mahdu luolan raoista tai kylään | etenemisen este | M3.3 ennen M4:ää ja M6:ta |
| Laajuus syö laadun (20 h karkeaa sisältöä) | ei tuotantotasoa | pystyleikkaus ensin (M1b), työn jakauma (0.3), laatukortti; laatu menee tuntibudjetin edelle (`pelin_suunta.md` luku 10) |
| Agentti ei näe tuntumaa (animaatio, valaistus, miksaus) | laatuarvio vinoutuu | kattavuusskriptit ja kuvasarjat agentille, laatukortin "tuntuma"-arvot vain käyttäjän pelitestin perusteella |

---

## 10. Seuranta

Päivitä paketin valmistuessa. Tila: Seuraava / Kesken / Odottaa käyttäjää / Valmis (pelitestaamatta) / Valmis (pelitestattu).

| Virstanpylväs | Tila | Mitattu peliaika | Tavoite | Huomiot |
|---|---|---|---|---|
| M0 Mittarit ja perusta | Kesken: M0.1 kestomalli, M0.2 kalibrointi lokista, M0.3 inventaario, M0.4 profiilit tehty 7.12.; M0.7 tehty 8.12.; M0.5–M0.6 jäljellä | – | – | `python tools/reports/playtime_model.py --write` -> `debug/output/playtime_report.md` |
| M1 Luolan järjestelmät | Kesken (ekosysteemi V1–V6 valmis 10.12., tavoitteet 8/8; M1.3 ja M1.5 avoinna) | – | +0,5–1 h | |
| M1b Pystyleikkaus | Kesken: M1b.1 ensimmäinen auditointi 10.12. (`docs/laatuauditointi.md`) | – | laatukortti 4 ensimmäiselle tunnille | |
| M2 Luola 6 tuntiin | Odottaa M1 | – | näytös I 6 h | käyttäjän laajennustehtävä `TEHTAVAT.md` |
| M3 Kasvun syvyys | Kesken (jono B) | – | – | M3.1: 22 muodon inventaario (docs/plans/evolution/form_inventory.md). M3.2: kolmen päähaaran palaute ja käyttö tarkistettu pelaajakamerasta ja kohtaamisajossa. M3.3: yksi kokoon reagoiva vuorovaikutus tehty ja tarkistettu. Ääni ja pelituntuma avoinna. Työjärjestys: docs/core/implementation_order.md. |
| M4 Ulkomaailman ydin | Odottaa käyttäjän pelitestiä (M4.1) | suunniteltu noin 1 h | 3,5 h | 11.12. (käyttäjän pyyntö): alueiden oma ilme, äänet, rakennetut paikat, 9 puhujaa, 12 tehtävää; peliaika mittaamatta |
| M5 Maailma laajenee | Ei aloitettu | – | 2,5 h | D2 |
| M6 Paluu luolaan | Ei aloitettu | – | 4,25 h | D1 |
| M7 Vuoret | Ei aloitettu | – | 1,25 h | |
| M8 Finaali | Ei aloitettu | – | 2,5 h | D1, D3, D6 |
| M9 Viimeistely | Ei aloitettu | – | 20 h todennettu | |
| **Peli yhteensä** | | **7.12.: kalibroitu 3,2 h (näytös I 1,7 h, II 1,5 h; kriittinen 1,6 h); kalibroimaton 9,7 h** | **20 h** | kalibrointi: käyttäjän lokin r1:n läpäisy noin 11 min (toistava pelaaja) x 1,5; kuolemia pelitunnissa r1 11, r2 4,7, r3 6,9, r4 3,8, r6 11,4 |

### Laatukortti (jono D)
Arvio 1–5 (1 prototyyppi, 3 toimiva mutta karkea, 5 julkaisukelpoinen indie). Ensimmäinen arvio M1b.1:ssä; päivitä jokaisen virstanpylvään laatukatselmuksessa. Tavoite M1b:n jälkeen ensimmäiselle tunnille 4, julkaisuun koko pelille vähintään 4.

| Raita | Ensimmäinen tunti | Koko peli | Huomiot |
|---|---|---|---|
| Q1 Taistelu | – | – | |
| Q2 Hiiviskely ja oveluus | – | – | |
| Q3 Liikkuminen ja tutkiminen | – | – | |
| Q4 Tekoäly ja ekosysteemi | – | – | |
| Q5 Selviytyminen | – | – | |
| Q6 Sosiaalinen ja yhteisö | – | – | |
| Q7 Animaatio | – | – | 7.12.: `tools/reports/coverage_audit.py`: 18/38 lajia alueittain täysin animoitu (ei laske koodin varakäytöksiä); proseduraalinen kuolema 2 ryhmälle, peura proseduraaliseksi |
| Q8 Efektit ja valaistus | – | – | |
| Q9 Ääni ja musiikki | – | – | 7.12.: 35/38 lajia alueittain omalla tai perheäänellä; 6 perhettä ilman perheääntä |
| Q10 UI, UX ja kirjoitus | – | – | |
| Q11 Perehdytys | – | – | |
| Q12 Asetukset ja saavutettavuus | – | – | |
| Q13 Suorituskyky ja vakaus | – | – | |
| Q14 Tieto ja muisti | – | – | |

