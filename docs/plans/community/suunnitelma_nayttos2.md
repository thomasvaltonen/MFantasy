# Näytös II: yhteisö, ekosysteemi ja vaikutusvalta (käyttäjän visio 3.12.2026)

Tila: **ensimmäinen polku (goblin-leiri) toteutettu 4.12.2026, ks. `docs/plans/community/sprintti_nayttos2.md`; käyttäjän päätökset 3.12.2026 alla (osio Päätökset).** Käyttäjän oma suunnitelmateksti (alla lähes sanatarkasti, jäsennelty). Agentin huomiot ja ristiriidat nykytilan kanssa erillisessä osiossa lopussa. Liittyy: `docs/core/story.md` (Ulkomaailma), `docs/core/systems.md` 5.9 ja 5.12, `docs/plans/community/suunnitelma_seikkailija.md`, `docs/plans/ecology/suunnitelma_heimot.md`, `docs/core/ideas.md` (epäkuolleiden kampanja).

## Pelin ydinidentiteetti
Kolmannen persoonan action RPG, jossa Ember Tribestä (Kekäleen heimo) hylätty goblin kehittyy heikosta olennosta vaikutusvaltaiseksi johtajaksi, rakentaa oman yhteisönsä ja muokkaa elävän maailman tasapainoa – **ilman että pelistä tehdään raskasta RTS- tai kaupunkirakennuspeliä.**

## 1. Yhteisön rakentaminen ja kehityspolut
Valinta ei ole vain kosmeettinen eikä tehdä heti alussa: pelaaja etsii ensin paikan ulkomaailmasta, pystyttää pienen leirin, kohtaa ensiasukkaat ja tekee valinnan vasta sitten.
- **Ihmiskylä:** järjestäytynyt, kaupallinen ja teknologisesti kehittyneempi (mm. seppä, kauppias, alkemisti, vartijat, muurit ja maatalous).
- **Goblin-leiri:** heimomainen, luonnonvaroja ja monsterien osia hyödyntävä (mm. shamaani evoluutioon ja magiaan, goblin-käsityöläiset, metsästäjät, soturit, ansat ja väijytykset).
- **Sekayhteisö (myöhempi mahdollisuus):** vaativampi polku, jossa molemmat ryhmät voivat asua yhdessä – tuo molempien palvelut mutta lisää kitkaa ja resurssikiistoja.
- **Roolikysymys (ratkaistava):** johtaako pelaaja yhteisöjä avoimesti goblinina vai piilotteleeko hän todellista olemustaan ihmisten joukossa.

## 2. Ekosysteemi ja luonnolliset konfliktit
Tukikohta ja ryhmät toimivat osana ekosysteemiä, eivät irrallisina kulisseina.
- **Ympäristövaikutukset:** metsästys, raivaus, viljely, rakentaminen ja melu verottavat saaliseläimiä, karkottavat lajeja ja voivat houkutella vaarallisia petoja.
- **Ristiriidat:** ihmisten ja goblinien konfliktit kumpuavat konkreettisista tarpeista (metsästysmaat, kauppareitit, laajentuminen, varkaudet, puolustus), eivät pelkästä lajivihasta.
- **Kolmas osapuoli:** esimerkiksi epäkuolleiden ryhmittymä voi hyödyntää keskinäistä sotaa ja levittäytyä alueelle.

## 3. Poliittiset suunnat, maine ja ryhmittymät
- **Kolme suuntaa:** rauha ja tasa-arvo, goblinien ylivalta tai ihmisten ylivalta.
- **Maine ja luottamus:** ryhmien suhteet rakentuvat vähitellen tekojen kautta; rauha ei avaudu yhdellä dialoginapilla.
- **Itsenäiset ryhmittymät:** ihmisten ja goblinien vahvat taistelijat sekä retkikunnat toimivat myös ilman pelaajaa (esim. luolissa ja resurssikilpailussa).
- **Kolme maailmantasoa:** Local activities (arki ja keräily), Regional conflicts (alueet ja luolat), Major campaigns (kuten Undead Campaign ja Dread Lord).

## 4. Neljä pääkehityssuuntaa ja checkpointit
- **Neljä suuntaa:** Become stronger (evoluutio), Build your civilization, Shape the world, Defeat legendary threats.
- **Checkpointit:** syntymäpaikka -> ulkomaailma (aktivoituu automaattisesti luolastosta poistuttaessa) -> myöhemmin oma yhteisö (herääminen omassa pesässä, kyläpaikassa tai neutraalissa turvapaikassa).
- **Toteutusjärjestys:** tekninen perusta pidetään yhteisenä (ei kahta täysin erillistä järjestelmäpakettia ihmis- ja goblinpolulle). Ulkomaailman checkpoint toteutetaan ensin yksinkertaisena ja luotettavana muutoksena ennen laajempia tukikohta- ja ryhmittymäjärjestelmiä.

## Agentin huomiot (3.12.2026)

**Mihin nykyinen koodi jo taipuu (rakennetaan näiden päälle, ei uusia rinnakkaisia):**
- Maine (−100…100), ryhmittymien keskinäiset suhteet ja tekojen vaikutus maineeseen: `docs/core/systems.md` 5.9. Kohta 3 "rauha ei avaudu yhdellä napilla" sopii suoraan.
- Heimomieli (`core/tribe_mind.gd`: muisti, valppaus, toipuminen, rekrytointi) on valmis pohja yhteisön asukkaiden reagoinnille ja "ryhmittymä toimii ilman pelaajaa" -käytökselle.
- Ekosysteemi (`Ecosystem`, pesät, populaatiot, läsnäolon syy `presence.json`, kulkijat simulaatiotapahtumista) on valmis pohja kohdalle 2: leirin melu/metsästys voidaan mallintaa uutena `stat`-lähteenä (paine saalispesille, houkutin pedoille).
- Leirin liittolaisuus, välikauppa, huppu ja muodon koon vaikutus kylään (`suunnitelma_seikkailija.md`, decisions 3.12.) ovat jo kohdan 1 "roolikysymyksen" ensimmäinen versio.
- Epäkuolleiden ryhmittymä on jo olemassa luolassa (r1); kolmas osapuoli ja Undead Campaign laajentavat sitä (ideas.md).

**Ristiriidat / ratkaistava ennen toteutusta:**
1. **Checkpoint vs. "lepo on tallennus".** Nykyinen linja: tallennus vain levossa ja evoluutiossa, ei jatkuvaa autosavea (systems.md 5.9, päätös 25.11.). "Ulkomaailman checkpoint aktivoituu automaattisesti" = alueen ensimmäinen saapuminen asettaa lepopaikan ja tallentaa. Suositus: toteutetaan kertaluonteisena, nimettynä tapahtumana (lepopaikka siirtyy ulos + yksi tallennus), ei yleisenä autosavena; kirjataan decisions.md:hen.
2. **Seuraajat on poistettu pysyvästi** (systems.md 5.9). Yhteisön asukkaat, soturit ja retkikunnat eivät saa liukua seuraajamekaniikaksi (asukkaat taistelevat omasta syystään, eivät pelaajan perässä). Jos käyttäjä haluaa saattajia, se on erillinen päätös.
3. **Tarinan aikajana** (`story.md`): päällikkö on lähtenyt helvettimaailmaan ja jäljelle jäänyt leiri on liittolainen. Goblin-polun "oma leiri" pitää sovittaa tähän (jatkaako pelaaja jäljelle jääneiden leiriä vai perustaako uuden?).
4. **Laajuus.** Kolme yhteisöpolkua × kolme poliittista suuntaa on iso kombinaatioavaruus. Suositus: ensin yksi polku pystyyn läpi asti (paikan valinta -> leiri -> ensiasukas -> yksi palvelu -> yksi ekosysteemivaikutus), sitten toinen samalla perustalla; sekayhteisö ja poliittiset suunnat vasta kun kaksi polkua toimii.
5. **"Ei RTS:ää" -raja käytännössä:** ei resurssilaskureita UI:ssa, ei rakennusten sijoittelua ruudukolle; yhteisö kasvaa tehtävien, asukkaiden saapumisen ja pelaajan tekojen kautta (palvelu avautuu, kun sen tekijä on houkuteltu/pelastettu).

**Ehdotettu ensimmäinen toteutusaskel (käyttäjän toteutusjärjestyksen mukaan):** ulkomaailman checkpoint (kohta 4). Pieni, testattava ja hyödyllinen jo nyt: kuolema ulkona ei palauta luolaan.

## Päätökset (käyttäjä 3.12.2026)
Käyttäjä hyväksyi agentin huomiot 1–3 ja ratkaisi roolikysymyksen. **Ei toteutusta ennen käyttäjän erillistä pyyntöä.**
1. **Laajuus:** yksi yhteisöpolku viedään ensin läpi asti (paikka -> leiri -> ensiasukas -> yksi palvelu -> yksi ekosysteemivaikutus), toinen polku samalle perustalle; sekayhteisö ja poliittiset suunnat vasta kun kaksi polkua toimii. "Ei RTS:ää": ei resurssilaskureita UI:ssa eikä rakennusten ruudukkosijoittelua; yhteisö kasvaa tehtävien, asukkaiden saapumisen ja pelaajan tekojen kautta.
2. **Checkpoint:** ulos saapuminen on kertaluonteinen, nimetty tapahtuma: lepopaikka siirtyy ulkomaailmaan ja peli tallentaa kerran. "Lepo on tallennus" pysyy muuten voimassa; jatkuvaa autosavea ei tule.
3. **Seuraajat:** yhteisön asukkaat, soturit ja retkikunnat toimivat omista syistään eivätkä seuraa pelaajaa taisteluun. Seuraajien poisto (systems.md 5.9) pysyy voimassa.
4. **Roolikysymys / johtaminen:** johtajuus kasvaa luonnollisesti eikä ole valinta. Aluksi pelaaja on vain mukana yhteisössä; kun hänestä tulee keskeinen tilanteissa ja hän saa valtaa (teot, maine, ratkaisut), hän voi alkaa päättää avoimesti. Ei "valitse johtaja" -hetkeä. Toteutusajatus: valta/asema on maineen kaltainen kertyvä arvo yhteisökohtaisesti; avoimen päätösvallan muodot (päätökset yhteisön suunnasta, myöhemmin poliittinen suunta) avautuvat kynnysten mukaan. Ihmisten parissa huppu ja salailu kuuluvat alkuvaiheeseen; avoimuus seuraa vallasta.

