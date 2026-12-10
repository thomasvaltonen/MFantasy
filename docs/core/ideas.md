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

- **Epäkuolleiden kampanja ulkomaailmassa (käyttäjä 3.12.2026):** luolassa epäkuolleet keskittyvät r1:lle; ulkomaailmassa voisi olla iso kampanja niitä vastaan (näytös II). Ks. `docs/plans/ecology/suunnitelma_heimot.md`.
- **Demonien iso ryhmittymä ulkomaailmassa (käyttäjä 3.12.2026):** impeistä (`demons`, Ashen Brood) voisi tehdä isomman demoniryhmittymän luolan ulkopuolelle; luolassa vain pieni etuvartio r3:lla ja r4:llä. Ks. `docs/plans/ecology/suunnitelma_heimot.md`.

## Goblinin kykyjärjestelmä (käyttäjän alustava idea 7.12.2026; työstettävä, ei vielä toteutettu)
Käyttäjä: "Those are just preliminary ideas and should be worked on. Also that means the enemies should have abilities." Kyvyt saadaan kaatamalla tietyntyyppisiä olentoja, kehittämällä metsästystapoja ja löytämällä yliluonnollisia voimia. Edellyttää, että vihollisilla itsellään on vastaavat kyvyt (luonteva lähde kyvylle; jatkoa 7.12. vihollisten kyvyille: suojaus, rynnäkkö, avunhuuto).
1. **Olentoihin perustuvat:** Elemental Remnant (elementaalit -> alueiskut: maapiikit, laavatömistys, jäämaa, vesishokkiaalto); Burrow (syöpäläiset -> sukellus maan alle, pako, nousu muualta); Soul Devourer (epäkuolleet -> kaatuneiden sielut palauttavat HP:ta); Venom Spit (myrkylliset -> myrkkyammus, vahinko ajan yli); Thorn Hide (piikikkäät -> piikit vahingoittavat lähitaistelijaa); Terrifying Scream (luolan pedot -> huuto keskeyttää ja horjuttaa lähellä olevia).
2. **Käytökseen perustuvat:** Predator's Sight (hiipimistapot ja väijytykset -> viholliset näkyvät seinien läpi).
3. **Yliluonnolliset / tyhjyys:** Doppelganger (varjokaksonen harhauttaa tai hyökkää; hankintatapa avoin); Stamina Absorber (yliluonnollisen energian löytö -> imee vihollisen staminaa); Void Step (tyhjyyden olennot -> lyhyt teleportti vihollisten läpi); Cloak (varjo-olennot -> hetkellinen näkymättömyys); Madness Hex, Confusion Hex, Fear Hex (mieltä hallitsevat olennot -> viholliset hyökkäävät satunnaisesti / kadottavat kohteen / pakenevat); Void Trap (tyhjyysvoimien löytö -> vääristymä vetää vihollisia).
Huomioitavaa työstössä: nykyiset 38 taitoa ja evoluutioiden lajitaidot (päällekkäisyys), syödyn lajin vaikutus taitoihin (CLAUDE.md Näytös I b), uudet olentotyypit (elementaalit, tyhjyys, mielenhallinta) puuttuvat osin luolasta, ja jokaisella kyvyllä vastakeino ja selvä näkymä (7.12. linja).

## Pelinsisäinen päiväkirja olennoista (agentin ehdotus 10.12.2026; käyttäjä: ideapankkiin, ei toteuteta ennen pyyntöä)
Päiväkirja kirjaa, mitä pelaaja on oppinut kohtaamistaan olennoista (laatukortin raita Q14, ei toteutettu): antaa syyn tarkkailla eikä vain taistella tai väistää. Näkymä nykyiseen valikkoon samalla tyylillä, tietolähteenä pelin jo seuraamat asiat (Arviointi, kohtaamiset), tallennus mukaan.

## Kykyjärjestelmä: sparraus 10.12.2026 (käyttäjän linjaukset; keskustelu kesken, ei vielä toteuteta)
Tarkentaa yllä olevaa goblinin kykyjärjestelmää.
- **Hyviä sellaisinaan:** Burrow, Doppelganger, hexit.
- **Elemental Remnant:** vain maapiikit; saadaan taistelemalla sammalgolemeita vastaan riittävästi. Muita elementtiversioita ei tehdä.
- **Hylätty:** Thorn Hide, Stamina Absorber.
- **Life Absorber (elämän imu):** käyttäjä pitää siistinä: pieni käsianimaatio ja punainen "veriaura", joka lähtee vastustajasta. Suhde Soul Devouriin avoin.
- **Predator's Sight:** vihje vihollisten sijainnista, punainen usva näkyy hetken seinien takana (ei tarkkaa näkymää).
- **Ulkoasu:** kyvyt eivät muuta hahmon ulkonäköä; evoluutiot hoitavat sen.
- **Avoinna:** Venom Spit, Terrifying Scream, Void Step, Cloak, Void Trap; hankintatapa (taistelu, syöminen, löytö); jaetut taitopaikat vai oma näppäin.
