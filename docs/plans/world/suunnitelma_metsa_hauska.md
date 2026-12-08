# Suunnitelma: metsä ja tie tutkittaviksi ja hauskoiksi (4.12.2026)

Käyttäjän palaute (metsän ilme hyväksytty suunnaksi): "puut tekevät metsästä tutkimiskelvottoman" ja "metsässä ei ole mitään tekemistä".

## Nykytila (miksi ei toimi)
- **Rakenne:** puut on siroteltu tasaisesti koko 100 m leveälle kaistalle (200 / 100 m, joista 40 % jättejä). Joka suuntaan on sama näkymä: runkoja, juuria ja pieniä puita niiden välissä. Ei ole paikkoja, joihin mennä, eikä reittejä niihin. Kaistan reunassa (44 m) on näkymätön seinä.
- **Sisältö:** kaikki on tiellä tai sen vieressä: kärry (132), leiri (210), kivet (264), hylky ja luut (298–301), pedon aukio (304), kulkijat. Lyhennyksen jälkeen ne ovat tiheässä, mutta ne näkyvät tieltä, joten metsään ei ole syytä poiketa. Tason 14 muodolle tien eläimet ja rosvot ovat vaarattomia (skaalausta ei ole eikä tule, decisions.md), joten kohtaamiset eivät jännitä.
- **Tie on ainoa tekeminen:** kävele päästä päähän.

## Periaate
Tie on selkäranka, ja metsä koostuu "huoneista": tieltä erkanee näkyviä sivupolkuja aukioille, joilla kullakin on yksi selvä tekeminen. Huoneiden välissä metsä on joko avointa jättipuusalia (kävelykelpoinen, pylväiden välissä on tilaa) tai tiheikköä (seinä, joka rajaa tilan ja ohjaa). Raja on näkyvä (tiheikkö, rinne, kallio), ei näkymätön seinä.

## A. Rakenne (tutkittavuus)
1. **Salit ja tiheiköt:** kaista jaetaan kohinan ja käsin asetettujen alueiden mukaan kahteen tyyppiin.
   - *Sali:* vain jättipuita 12–16 m välein, ei pieniä puita eikä aluskasvillisuutta rungon juurta lukuun ottamatta; maa avointa. Tässä voi kävellä vapaasti latvuskaton alla.
   - *Tiheikkö:* pienet puut ja pensasvyö tiheänä (läpäisemätön), käytetään seininä huoneiden ympärillä ja kaistan reunassa (korvaa näkymättömän seinän näkyvällä).
2. **Sivupolut:** 5 kapeaa polkua (leveys 2 m, haalea hiekka/neulaspinta, sama shaderi kuin tie) tieltä aukioille 25–40 m päähän. Jokaisen polun suulla tieltä näkyvä merkki (kaatunut runko kaarena polun yllä, kivipaasi, valoaukko latvuskatossa).
3. **Aukiot:** 5 aukiota (halkaisija 15–25 m), joiden yllä latvuskatossa on aukko: kirkas valoalue pimeän metsän keskellä näkyy kauas salin läpi ja vetää puoleensa (suunnistus, ei koriste).
4. **Juuret ja törmäys:** jättipuun törmäys vastaamaan juurakon kokoa (sylinteri + matala juurirengas), jottei pelaaja juutu näkymättömään tai kävele juurien läpi. Kaistan reunaseinä siirretään tiheikön taakse.
5. **Valoisuus:** salien pohja saa hieman lisävaloa (ympäristövalo kaistalla), jotta tutkiminen on mahdollista; aukiot kirkkaita.

## B. Tekeminen (yksi selvä tekeminen per aukio, tie rytmittää)
Järjestys tieltä kylään (400 m), noin 60–80 m välein:

| Kohta | Missä | Tekeminen | Olemassa vai uusi |
|---|---|---|---|
| 1. Kärry (130) | tiellä | ensimmäinen merkki vaarasta, jäljet johtavat sivupolulle **rosvojen piilopaikkaan** (aukio 1): varastettu tavara, vartija, hiivi tai taistele | kärry on, piilo uusi |
| 2. Rosvoleiri (210) | tien vieressä | dialogi/huppu/taistelu; valinta näkyy kylässä (maine) | olemassa, seuraus kylään uusi |
| 3. Pystykivet (264) | aukio 2 sivupolun päässä (siirretään tieltä) | tehtävän arvoitus; kivet näkyvät tieltä valoaukkona | olemassa, siirto |
| 4. Pedon reviiri (300) | aukio 3: hylky, luut, jäljet tieltä aukiolle | eliittipeto oikeana vaarana (ainoa, joka on tason 14 muodolle uhka), metsästäjä auttaa | olemassa, jäljet ja aukio uusia |
| 5. Leirin metsästysmaa | salit tien eteläpuolella | yhteisön metsästys: leirin asukas pyytää tiettyä saalista metsästä (riista elää saleissa, ei tiellä); metsästyspaine harventaa metsää näkyvästi | yhteisöjärjestelmä on, metsän riista ja tehtävä uusia |
| 6. Kätköt | aukiot 4 ja 5 (syrjäisimmät) | löytöpalkinto: varuste, kartta, harvinainen raaka-aine; ei näy tieltä, vaatii tutkimista | kätköjärjestelmä on (caches), sijoitus uusi |
| 7. Hehkusienet | pimeimmät salit | keräily leirin käsityöläiselle (palvelun raaka-aine) | esineet ovat, käyttö yhteisössä uusi |
| 8. Kylän laidun (430) | tien pää | rauhallinen saapuminen | olemassa |

Vuorokausi: yöllä sudet kulkevat tiellä ja rosvot sytyttävät tulen (näkyy salin läpi), päivällä riista laiduntaa aukioilla.

## Lisäykset (käyttäjä 4.12.)
- **Goblinien leiri metsään:** leiri siirretään luolansuun laaksosta metsän tasoitetulle aukiolle (huone `ember_camp`, x 160, tien pohjoispuoli), sisäänkäynti tietä kohti. Yhteisön sijainti on siemenestä riippuva (`Community.live_pos`), kiinni jäänyt jäljittäjä kaistan koordinaateissa (`community.json stranded.strip`).
- **Metsänvartijan sali:** käyttämätön käyttäjän paketti (forest_guardian, CC0) otetaan käyttöön salin asukkaana: aseet pois, UAL-riggaus (`autorig.json`, `body_h` pitkää päätä varten), laji `forest_guardian` (territoriaalinen, iso, hidas ja kova isku), sali `guardian_hall` (x 222, tien eteläpuoli), jättipuut kehänä, keskellä valoa.

## C. Toteutusjärjestys (jokainen vaihe pelattava, kuvat samoista kohdista)
1. **Rakenne** (A1–A5) ilman uutta sisältöä (tehty 4.12. ilta, samoin leirin siirto ja vartijan sali): salit, tiheiköt, sivupolut, aukiot ja valoaukot; reunaseinä tiheikön taakse; törmäykset. Kuvat tieltä, salista ja aukiolta; `test_forest_route`, `test_connectivity` (jokainen aukio kävellen saavutettavissa tieltä).
2. **Olemassa olevan sisällön siirto aukioille** (kivet, pedon reviiri, jäljet).
3. **Uudet tekemiset:** rosvojen piilo, kätköt, metsästys- ja keräilytehtävät leirille, rosvovalinnan seuraus kylässä.
4. **Läpipeluumittari:** reitti kiertää aukiot; tavoite 8–12 min tutkien, 1,5 min juosten suoraan.
