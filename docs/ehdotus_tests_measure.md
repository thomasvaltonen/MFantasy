# Ehdotus: tests/measure/ (23.11.2026, vaihe 5, ei toteutettu)

Tavoite: päivittäinen slow-ajo (ja `changed`) ei kuluta aikaa simulaatio- ja mittaustesteihin, jotka eivät muutu useimpien muutosten myötä. Mikään testi ei poistu: `tests/measure/` ajetaan komennolla `node tools/run_tests.js measure`, ja se kuuluu `all`-ajoon (siis ennen vientiä) sekä `changed`-komennon kartoitukseen niiden polkujen osalta, joita ne koskevat.

Arvioitu vain nämä tiedostot (ajat `tests/slow_times.json`, 1 vaiheen ajo). Muut slow-tiedostot ovat käyttäytymis- tai rakennetestejä, joita ei ehdoteta siirrettäväksi.

| Tiedosto | Aika | Ehdotus | Perustelu |
|---|---|---|---|
| `test_ecology.gd` | 654 s | Jaa: simulaatiotestit (determinismi 67 s, saalistus 72 s ja 68 s, palautuminen 36 s, lepo 58 s, pesän elinkaari 36 s, pelottavuus 51 s) uuteen `tests/measure/test_ecology_sim.gd`; datatarkistukset (ruokaketju, reaktion jatkuvuus) jäävät slow-ryhmään | Simulaatio ajaa pitkiä pelitunteja ja arvioi tasapainoa; muuttuu vain ekologia-, pesä- ja populaatiokoodin muutoksista. Yksin noin 11 min, eli koko slow-ryhmän alaraja. |
| `test_sim.gd` | 36 s | Siirrä sellaisenaan | Bottiajo ja tasapainon raja-arvot (ensimmäisen evoluution ajoitus). Tilastollinen mittaus, ei toiminnan tarkistus. |
| `test_strong_creatures.gd` | 304 s | Siirrä sellaisenaan | Jakaumien ja reitin mittausta useilla alueilla (jokainen testi 30–55 s alueen rakennuksen takia). Muuttuu vain lajien, alueiden ja sijoittelun muutoksista. |
| `test_enemy_slopes.gd` | 98 s | Jää slow-ryhmään | Kolme fysiikkatestiä, jotka suojaavat konkreettista bugia (jahtaaja jumittuu rinteeseen); kannattaa ajaa jokaisen vihollisliikkeen muutoksen jälkeen. |
| `test_no_scaling.gd` | 9 s | Jää | Nopea rakennetesti. |
| `test_survival.gd`, `test_nest_encounters.gd`, `test_hunt.gd`, `test_presence.gd` | 4–117 s | Jäävät | Käyttäytymistestejä: yksittäinen tapahtuma, selkeä pass/fail. |

Vaikutus: noin 1000 s prosessiaikaa pois päivittäisestä slow-ajosta (`test_ecology` simulaatio-osa noin 600 s, `test_strong_creatures` 304 s, `test_sim` 36 s). Kuuden alueen sijoittelutarkistukset (`test_strong_creatures`) ovat kuitenkin hyödyllisiä alueiden laajennuksen aikana, joten `test_map.json` ajaa `measure`-testit `data/regions.json`-, `data/spaces.json`- ja `data/ecology.json`-muutoksista.

Avoimet kysymykset käyttäjälle: (1) hyväksytäänkö jako, (2) ajetaanko `measure` aina `all`-ajossa (oletus: kyllä).
