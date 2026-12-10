# r4: kuollut kääpiökaupunki (suunnitelma, 10.12.2026)

Sovittu käyttäjän kanssa. **Kartta odottaa hyväksyntää; peliin ei rakenneta ennen sitä.** Referenssikuvat samassa kansiossa, massamalli `debug/ruins_blockout.tscn`.

## Käyttäjän päätökset
- Rauniot levittäytyvät koko r4:ään: useita rakennuksia ja raunioita, ei yhtä rakennusta.
- Vanha sivilisaatio (kääpiöt) rakensi kaupungin; golemit ovat heidän luomuksiaan.
- Golemit ovat jääneet hälytys- ja vartiotilaan ja hyökkäävät kaikkien olentojen kimppuun, myös goblinien.
- Keskellä piha.
- Aarrekammio on yhdessä rakennuksista (olemassa oleva ainoa aarrehuone siirretään, mekanismit säilyvät; ei toista).
- Aiemmat linjat: matalahko, kallio ja muuraus saumatta (muuraus murtuu kallion muodon mukaan, ei läpimenoja), ei tulia (autio), goottilaisuus vain pyhäkössä, sisällä luolaa ei juuri näy.

## Karttaluonnos (länsi = nykyinen sisäänkäynti)
```
                 [ Pyhäkkö ]
                /     |      \
 [Portti+silta]---[ PIHA ]---[ Valtaistuinsali ]---[ Aarrekammio ]
                \     |      /
                 [ Paja ]
 Ulkokehä: luolakäytäviä ja vanhan tien jäänteitä paikalta toiselle pihan ohi.
```

## Agentin ehdotukset (ei vielä vahvistettu)
- Vartiogolemilla on vartiopaikka: ne eivät jahtaa kauas vaan palaavat. Osa seisoo sammuneina ja herää läheltä. Näin vahvat golemit ovat väistettävissä.
- Muut olennot voi houkutella golemien eteen (opportunismi, systems.md 5.14).
- Paja: keskeneräisiä golemeja; kertoo tekijät ilman tekstiä.
- Muut olennot asuvat reunoilla, eivät kaupungin sisällä.
- Oikotie takaisin avautuu perältä.

## Työn vaikutukset
- r4:n kammiot ovat nyt noin 10 m leveitä: luolan geometria pitää tehdä uudelleen isommilla onteloilla (`gen_regions.js`, `bake_sites.gd`, välimuisti).
- `factions.json` `stone_kin`: kuvaus ("elävä kallio") ja suhteet (kauppa, liitto, neutraalit) ovat ristiriidassa uuden linjan kanssa; päivitettävä. Muiden alueiden golemit: päätettävä, koskeeko vartiotila niitäkin (oletus: vain r4).
