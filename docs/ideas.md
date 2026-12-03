# Ideapankki

Ideoita, joita **ei toteuteta ennen kuin käyttäjä pyytää**. Järjestelmätason kuvauksia, ei sisältöä.

## Yksilöiden vaihtelu ja pysyvät vammat
- Samalla lajilla yksilöiden koko, voima, nopeus ja varovaisuus vaihtelevat hieman (siemenluvusta, tallennetaan pesän populaatioon).
- Taistelussa saadut pysyvät vammat (ontuminen, heikentynyt näkö) pysyvät yksilöllä; vammainen yksilö ottaa vähemmän riskejä tai jää pesään.
- Pelaajan pysyvät vammat ovat vaihtoehto kuolemalle (ei tässä versiossa).

## Lajien muisti pelaajasta
- Yksilö muistaa pelaajan hajun ja muodon: aiemmin paennut tai loukkaantunut yksilö varoo tai vihaa, ja tieto leviää pesässä.
- Muisti vanhenee ajan mukana ja nollautuu osittain evoluutiossa (muoto muuttuu), mutta haju säilyy.

## Ravintoketjun siirtymät liikametsästyksessä
- Jos pelaaja tappaa paljon saalislajia, saalistajat siirtyvät muihin lajeihin tai pelaajaan; toisaalta ylimetsästetty laji voi hävitä alueelta.
- Vapautuneet elinympäristöt täyttyvät muilla lajeilla (pesän vallaus) ja ketju asettuu uuteen tasapainoon.

## Lisääntymisaika
- Lajeilla on lisääntymiskausi: pesissä on tiettyinä aikoina poikasia, jolloin emot ovat aggressiivisempia ja pesä on vartioidumpi.
- Poikaset ovat helppoa saalista saalistajille ja houkuttelevat niitä pesälle.

## Testien nopeutus (ehdotukset, ei toteutettu)
- Hitaan ryhmän ajo 3–4 rinnakkaisessa prosessissa: vaatii erilliset `user://`-tiedostopolut (testit jakavat nykyään samat tallennustiedostot, esim. maailma-, tallennus- ja meta-tiedostot).
- Pienempi testimaailma: testeille vain tarvittavat alueet ja pienempi luolaresoluutio, jolloin yhden maailman rakennus nopeutuu.
- Maailma kerran tiedostoa kohden on toteutettu niissä tiedostoissa, jotka eivät muuta sitä pysyvästi; loput (taistelu-, ryöstö- ja siirtymätestit) rakentavat maailman testi kerrallaan.

- (F8 19.11. 18:28) Lisää roikkuvia seittejä: nykyiset ovat hyvät, lisää kattoon roikkuvia.
- (F8 20.11. 19:30) Patsaat voisi riggata ja tehdä hahmoiksi (ks. patsaiden sijoittelu ja tarina A:n kohta 9).

## Ulkoalueen suunta (käyttäjän ehdotus 24.11.2026, ei vielä toteutettu; luonnos kuvana käyttäjällä)
- **Luolan suu:** pyöreä musta aukko harmaalla kivikehyksellä, ympärillä pyöreistä jättikivistä kasattu vuori; edessä leveä hiekkapolku, nurmi reunoilla.
- **Vuori ja lohikäärme:** lohikäärme on yksi ulkomaailman jäteistä. Sen löytää vain kiipeämällä vuoren huipulle (ei näy muualta; mahdollisesti tarinakohtaus, jossa se hyökkää kylän kimppuun). Ristiriita: päätöslogi 19.11. "Aluepomo pois" ja voitto = luolan jättiläiset; ulkomaailman jätti on uusi asia, joten päätöslokiin ennen toteutusta.
- **Reitti:** noin 1 km pitkä polku kylään kulkee oikean metsän läpi (nyt avoin pelto, jossa muutama puu).
- **Metsä:** kohtaamisia: Kekäleen heimon suuri leiri (kekäleloordi) ja seikkailijat, jotka kulkevat polkua hevoskärryillä; heitä pitää väistää, ettei joudu tappamaan heitä (väistämismekaniikka, uusi).
- **Avoimet kysymykset:** metsän suorituskyky 1 km:llä (instanssointi, alueen pilkkominen), oma ryhmittymä Kekäleen heimolle (`factions.json`), seikkailijoiden/kärryjen liike (reittiseuraaja, ei vihollinen), tapon seuraukset (maine).

- **Epäkuolleiden kampanja ulkomaailmassa (käyttäjä 3.12.2026):** luolassa epäkuolleet keskittyvät r1:lle; ulkomaailmassa voisi olla iso kampanja niitä vastaan (näytös II). Ks. `docs/suunnitelma_heimot.md`.
- **Demonien iso ryhmittymä ulkomaailmassa (käyttäjä 3.12.2026):** impeistä (`demons`, Ashen Brood) voisi tehdä isomman demoniryhmittymän luolan ulkopuolelle; luolassa vain pieni etuvartio r3:lla ja r4:llä. Ks. `docs/suunnitelma_heimot.md`.
