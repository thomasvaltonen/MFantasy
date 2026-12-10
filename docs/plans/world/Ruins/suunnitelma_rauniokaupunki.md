# r4: kuollut kääpiökaupunki (suunnitelma, 10.12.2026)

Sovittu käyttäjän kanssa. **Kartta odottaa hyväksyntää; peliin ei rakenneta ennen sitä.** Referenssikuvat samassa kansiossa, massamalli `debug/ruins_blockout.tscn`.

## Käyttäjän päätökset
- Rauniot levittäytyvät koko r4:ään: useita rakennuksia ja raunioita, ei yhtä rakennusta.
- Vanha sivilisaatio (kääpiöt) rakensi kaupungin; golemit ovat heidän luomuksiaan.
- Golemit ovat jääneet hälytys- ja vartiotilaan ja hyökkäävät kaikkien olentojen kimppuun, myös goblinien.
- Keskellä piha.
- Aarrekammio on yhdessä rakennuksista (olemassa oleva ainoa aarrehuone siirretään, mekanismit säilyvät; ei toista).
- Aiemmat linjat: matalahko, kallio ja muuraus saumatta (muuraus murtuu kallion muodon mukaan, ei läpimenoja), ei tulia (autio), goottilaisuus vain pyhäkössä, sisällä luolaa ei juuri näy.

## Asettelu (10.12., käyttäjä: tähtimalli liian rakenteellinen)
Portti (hyvä sellaisenaan), venytetty luola, tavallista luolaa väleissä ja viisi erillistä rauniokohdetta, jotka sulautuvat luolaan. Massamalli: `debug/city_blockout.tscn` (pelin oma luolageneraattori, harmaat laatikot; `-- --walk` kävelee reitit, `-- --shots <kansio>` kuvat ja yläkartta). Noin 250 x 170 m, korkeuserot -3..+3 m, useita silmukoita, pitkä paluureitti. Kävelyajat: sisäänkäynti-piha 38 s, kohteiden väli 28-45 s, paluureitti 2 min. Odottaa käyttäjän kävelyä.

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

