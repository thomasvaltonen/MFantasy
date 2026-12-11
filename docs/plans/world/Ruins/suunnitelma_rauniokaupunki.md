# r4: kuollut kääpiökaupunki (suunnitelma, 10.12.2026)

Sovittu käyttäjän kanssa. **Kartta odottaa hyväksyntää; peliin ei rakenneta ennen sitä.** Referenssikuvat samassa kansiossa, massamalli `debug/ruins_blockout.tscn`.

## Käyttäjän päätökset
- Rauniot levittäytyvät koko r4:ään: useita rakennuksia ja raunioita, ei yhtä rakennusta.
- Vanha sivilisaatio (kääpiöt) rakensi kaupungin; golemit ovat heidän luomuksiaan.
- Golemit ovat jääneet hälytys- ja vartiotilaan ja hyökkäävät kaikkien olentojen kimppuun, myös goblinien.
- Keskellä piha.
- Aarrekammio on yhdessä rakennuksista (olemassa oleva ainoa aarrehuone siirretään, mekanismit säilyvät; ei toista).
- Aiemmat linjat: matalahko, kallio ja muuraus saumatta (muuraus murtuu kallion muodon mukaan, ei läpimenoja), ei tulia (autio), goottilaisuus vain pyhäkössä, sisällä luolaa ei juuri näy.

## Asettelu (10.12.)
Käyttäjän palaute järjestyksessä: tähtimalli liian rakenteellinen -> venytetty luola liian putkimainen ("enemmän kuin vanha r4: avoin, monta huonetta vie monta huonetta") -> liian avoin ("muut huoneet pienemmiksi, jotta rauniohuoneet erottuvat"). Nykyinen `debug/city_blockout.tscn`: vanhan r4:n huonekaavio noin 2,3-kertaisena, viisi rauniohuonetta ja portti isoina, 12 tavallista huonetta pieninä (11 x 10 m säde) ja aukot 4,2 m. Odottaa käyttäjän kävelyä; kynnykset ja oviaukot tarkistamatta. Seuraava palaute: "koko alue voisi olla pienempi" -> huoneet noin neljänneksen lähempänä toisiaan, rakennukset samankokoisia, tavalliset huoneet 9,5 x 9 m säde, aukot 3,8 m (korvaa yllä olevat luvut). Latautuu; kävelemättä.

## Luolaosuus (10.12.)
Käyttäjä hyväksyi asettelun ("layout is looking good") ja valitsi luolaideoista: terävämpi kallio, syvyys jalkojen alla (vesiuoma, sillat, kielekkeet), keskenään erilaiset käytävät, kääpiöiden jäljet rakennusten välissä. **Ei valittu:** roikkuva kivi ja pylväät, valokiilat ja usva (älä lisää ilman uutta pyyntöä).
Toteutettu massamalliin: `cave.crags` (CaveSdf, oletuksena pois) + shaderin `facet`; vesiuoma ja 3 siltaa; huoneilla omat piirteet (allas, kieleke, nojaavat laatat, sortuma) ja käytävillä (mutka, rako, matala leveä, romahtanut); tie, kivituet, veistetyt seinät. Tarkistus `-- --reach` (headless): 17/17 paikkaa ja sillat kuljettavissa. Luolan ensirakennus 28-45 s (ennen 14 s, ruutu 0,8 m): mitattava ennen peliin vientiä. Himmeä apuvalo on vain massamallissa. Odottaa käyttäjän kävelyä. Palaute kävelystä: suunta hyvä ja vesi hieno, mutta lattia on liian epätasainen (suuria korkeuseroja, esim. altaan peti nousee maasta kuin suihkulähde). Laatat, tie ja kivet ovat hyviä, älä poista niitä. Kolme F8-raporttia (kuoppa, möykky, koholla oleva peti) -> koko alueen lattia tasattu korkeuteen 0 (`cave.level`, oletuksena pois), allaspedit, kielekkeet ja kivikummut poistettu, altaat lattian tasossa. Mittari `-- --heights <png>`: yhtään avointa kohtaa yli 0,4 m matalalla; korkeat vain seinän juuressa. Odottaa käyttäjän kävelyä.

## Rakennusvaihe (10.12.)
Käyttäjä: "I love it! Now start building it!" (tasattu lattia). Järjestys: (1) oikea kivirakentaminen massamalliin kohde kerrallaan, portti ensin, hyväksyntä portin ilmeelle ennen muita; (2) piha, paja, pyhäkkö, valtaistuinsali, aarrekammio, sillat, tie ja tuet samalla tavalla; (3) vienti r4:ään (golemit, historia, aarrehuoneen mekanismit, latausaika, testit).
Tehty: portti (`debug/city_masonry.gd`, käyttää `ruins_blockout.gd`:n paloja; muuraus murtuu kallion kohdalla luolan SDF:n mukaan). Kuvilla tarkistettu, odottaa käyttäjän kävelyä. Käyttäjä hyväksyi portin ("continue to the other ones") ja antoi luvan siirtyä seuraavaan vaiheeseen itsenäisesti. **Vaihe 2 tehty (10.12.):** piha, paja, pyhäkkö, valtaistuinsali, aarrekammio, sillat, tie, tuet, veistopaneelit. Kevyet muodot `debug/city_lite/` (Blender, alkuperäiset materiaalit): 15,2 M -> 1,3 M kolmiota ruudussa, 18 -> 9 ms. 17/17 paikkaa kuljettavissa.

## Agentin ehdotukset (ei vielä vahvistettu)
- Vartiogolemilla on vartiopaikka: ne eivät jahtaa kauas vaan palaavat. Osa seisoo sammuneina ja herää läheltä. Näin vahvat golemit ovat väistettävissä.
- Muut olennot voi houkutella golemien eteen (opportunismi, systems.md 5.14).
- Paja: keskeneräisiä golemeja; kertoo tekijät ilman tekstiä.
- Muut olennot asuvat reunoilla, eivät kaupungin sisällä.
- Oikotie takaisin avautuu perältä.

## Työn vaikutukset
- r4:n kammiot ovat nyt noin 10 m leveitä: luolan geometria pitää tehdä uudelleen isommilla onteloilla (`gen_regions.js`, `bake_sites.gd`, välimuisti).
- `factions.json` `stone_kin`: kuvaus ("elävä kallio") ja suhteet (kauppa, liitto, neutraalit) ovat ristiriidassa uuden linjan kanssa; päivitettävä. Muiden alueiden golemit: päätettävä, koskeeko vartiotila niitäkin (oletus: vain r4).

## Kääpiöiden historia kaupungissa (käyttäjä 10.12.: "add dwarf history into the cave")
Kerrotaan ympäristössä (reliefit, patsaat, kirjoitukset; tarkasteltavat löydöt, jokaisesta XP). **Älä lainaa käyttäjälle.** Luonnos (agentti), sopii vanhaan loreen (kivikansa kaivoi luolan ensin, `kehityssuunnitelma_20h.md` M6.4):
1. Portti: kaupunki perustettiin kaivajien ensimmäiseksi saliksi; portin sääntö: kukaan vieras ei kulje aseistettuna.
2. Pihan patsaat: kolme hallitsijaa; kolmannen patsaan kasvot on jätetty kesken.
3. Valtaistuinsali: pitkä reliefi: kaivaminen syveni, jotain heräsi alhaalla, kuningas määräsi vartijat.
4. Paja: miten golemit tehtiin; viimeinen merkintä: käsky "älkää päästäkö ketään läpi" annettiin ilman peruutussanaa.
5. Pyhäkkö: evakuointi; nimiluettelo katkeaa.
6. Ulkokehä: lähtijöiden jäljet; joku jäi ulkopuolelle eivätkä omat vartijat enää tunteneet häntä.
7. Aarrekammion eteinen: mitä jätettiin ja miksi; vihjaa sukukalleudesta, jota ei saa ilman kääpiötä.
Golemit hyökkäävät kaikkien kimppuun, koska käsky on yhä voimassa.

## Kääpiöiden sukukalleus (käyttäjän idea 10.12.)
Luolassa on kääpiöille ominainen aarre. Kun pelaaja myöhemmin tapaa kääpiön, hän voi kertoa siitä, ja he lähtevät yhdessä hakemaan sen. Eri asia kuin tavallinen aarrekammio. Avoin: näkeekö pelaaja aarteen jo ensikäynnillä (ehdotus: näkee suljetun oven tai aarteen, muttei saa sitä), missä se on, kuka kääpiö on ja missä hänet tavataan.

**Päätös (käyttäjä 11.12.):** kalleutta ei näe ensikäynnillä, vain vihjeen (aarretalon vierusveistos, tarinamerkki `heirloom_hint`). Vihje kerrotaan myöhemmin kääpiölle, joka tietää jotain (kääpiötä ei vielä ole).

## Vaihe 3: pelissä (10.12.)
- r4 korvattu kaupungilla. Huoneet A–Z säilyttävät kirjaimet (`data/spaces.json` r4), huoneen paikka kentässä `at`.
- Aarrehuone: sama holvi ja mekanismit, julkisivu aarretalon itäseinässä, holvi kaiverrettu kallioon sen taakse.
- Golemit: `guard_family: "golem"` (vain r4). Vartiopaikat portilla ja pyhäkön edustalla (`stay`), heimon päämies valtaistuinsalissa; muut olennot länsi- ja etelälaidalla.
- Historia: 7 veistosta (`world/city/dwarf_city.gd` HISTORY), jokainen oma löytönsä.
- Putoaminen veteen tai kuiluun palauttaa viimeiselle kiinteälle kohdalle ilman vahinkoa.
- Tekemättä: kääpiö ja sukukalleuden haku, oikotie takaisin, sammuneet golemit, olentojen houkuttelun oma tarkistus.
