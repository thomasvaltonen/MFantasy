# Maailma: lajit, ryhmittymät, alueet, tilat, valo ja ulkoalue

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: `ecology.json`, `factions.json`, `organization.json`, `regions.json`/`tools/gen_regions.js`, `spaces.json`, valot, `outdoor`, avainesineet ja arkut.

## Viholliset, ryhmittymät ja maailma
- Noin 10–15 lajia (rajana assettien saatavuus) ja 4–6 ryhmittymää. Jokaisella lajilla: kotipaikka, reviiri, ravinto, päivittäinen rutiini, suhde muihin lajeihin sekä `temper` (aggressiivinen / reviiriään puolustava / passiivinen) ja `social`-lippu (`ecology.json`, vain sosiaalisille lajeille toimivat lahjat ja uhkailu).
- Isot ja hitaat viholliset ovat knockback-immuuneja (`knockback_mult`).
- Jokaisella alueella on oma ekosysteemi: vähintään yksi saalistaja, yksi saalislaji ja yksi aluksi aivan liian vahva asia, jota pitää välttää. Jokaisella ryhmittymällä on tavoite, joka tuottaa toimintaa ilman pelaajaa, ja vähintään yksi ristiriita toisen kanssa, johon pelaaja voi puuttua.
- Pieniä salaisuuksia: piilotettuja reittejä, harvinaisia lajeja ja esineitä, jotka avaavat taitoja tai evoluutioehtoja.
- **Seuraajia (jäsenet seuraavat pelaajaa) ei toteuteta**, ellei käyttäjä nimenomaisesti pyydä.

- **Ryhmittymät ja reviirit (6.12.2026):** jokaisella luolan kulkijalla on alueella oman ryhmittymänsä koti (pesä, heimon kammio tai jättiläinen); kulkijan kotipaikka on enintään 2 tilan ja reitin pää enintään 3 tilan päässä kodista; samassa tilassa ei kulje kahden ryhmittymän kulkijoita. Yhden ryhmittymän alue on kokonaan sen reviiriä. Yksinäiset vartijat ja jättiläiset ovat poikkeuksia, samoin reviirien välissä elävät yksinäiset (`between: true` spaces.json:ssa: yksinäiset saaliit, eksyneet, raadonsyöjät; eivät tarvitse ryhmittymän kotia alueella mutta eivät asu vieraan ryhmittymän kodin vieressä; 6.12.2026, docs/plans/ecology/suunnitelma_ekosysteemi.md). Kohtaamisryhmät (partio, metsästyspari, raadonsyöjät) ja pesäluokat ovat `data/organization.json`:ssa. Rinnakkaiselo vain perustellusti (liitto, raja, yhteinen uhka) ja kirjataan dataan kommenttina. Testi: `tests/fast/test_faction_territories.gd`.
- **Johtaja ja seuraajat:** pesän johtaja (`leader`) ja heimon johtaja rohkaisevat lähellä olevia saman joukon jäseniä (eivät pakene), ja johtajan kaatuminen hajottaa lähellä olevat seuraajat hetkeksi pakoon (`ecology.json` awareness `leader_radius`, `leader_rout_s`); mielettömät (`fearless`) eivät reagoi.

## Alueet: gen_regions.js-työnkulku
- `node tools/gen_regions.js` ja sen jälkeen `tools\godot.cmd --headless --path . -s tools/bake_sites.gd` (leipoo lattiakorkeudet) kirjoittavat `data/regions.json`:iin jokaisen alueen luolan (`cave`: `halls`, `tubes`, `pits`, `solids`, `areas`, kohina, rajat), `spawn`-pisteen, valot, maamerkit ja siirtymäkoordinaatit. **Alueiden muoto muutetaan skriptiin, ei käsin JSONiin** (käsin tehdyt muutokset ylikirjoittuvat).
- `cave.areas` = asutusalueet (soikiot), joihin populaatio, esineet ja arkut sijoitetaan; ilman niitä käytetään `halls`-listaa. Jokaisella alueella on vähintään 3 asutusaluetta.
- Jokaisella alueella on oma, selvästi erilainen rakenne. Älä kopioi rakennetta alueelta toiselle.
- Siirtymä (`transitions`): `pos` = umpikujatunnelin pää, `inward` = suunta alueelle päin, `arrive` = saapumispisteen etäisyys sisäänpäin, `to`/`to_id` = kohde ja sen siirtymä, valinnainen `requires` (ehtokieli) ja `blocked` (viesti). `scene` (gen_regions.js `stub(..., scene, side)`): `slump`/`split`/`choke`/`overhang`/`ruin`; kallio muodostaa aukon (`cave.slabs`: kallistetut laatat, `cave.calm`: kohinan vaimennus), käytävä jatkuu ja kääntyy pimeyteen (`corner`, `deep`; pimeään käveleminen siirtää). Ilman `scene`a vanha kapeneva rako. `light`: `far` (päivänvalo mutkan takaa, vain ulos johtavalla). Laatat eivät saa ulottua aukon kohdalle. Ks. decisions.md 5.12. Tunnelin pää (stub) tulee generoimaan aina kammion seinästä.
- Muutoksen jälkeen aja `tests/test_region_layout.gd` ja `tests/test_world_state.gd`; ensimmäinen luolan generointi voi kestää kymmeniä sekunteja.

## Tilat (data/spaces.json)
- Uusi tila täyttää kaikki 8 kerrosta ja saa yhden lauseen kuvauksen; pääpiirre on geometriaa (ei pelkkiä propseja) ja eri kuin muilla alueen tiloilla; sisäänkäynniltä pääpiirteen on näytävä (`tests/test_spaces.gd`); naapuritilat eroavat koon tai sävyn mukaan. Kun generaattoriin lisätään satunnaisuutta, palauta `seed` blokin lopussa, jottei muiden alueiden luolat muutu.

## Avainesineet ja arkut
- Avainesine on loot-rivi `{"kind": "key", "id": ...}`. Kartta (`id: "map"`) on aloitusalueen käsin sijoitetussa kätkössä (`caches`-rivi, jossa `map: true`; skripti `gen_regions.js`). Löytö asettaa `WorldState.flags["map"]`.
- Arkut ovat säiliöitä (`contents`) ja ne sijoitetaan **vain aarrehuoneisiin** (`treasure_rooms`), ei satunnaisesti. Pesien ja vartijoiden aarteet (kätkö) kuuluvat pesään. Irtoesineet (ruoka, mineraalit) vain tasaisille paikoille (`RegionGen.is_flat`).

## Valaistus ja havainto
- Havainto: `balance.json` -> `world.detection` (`dark_mult`, `lit_mult`, `light_ref`, `sneak_own_light_mult`). Uudet valonlähteet (OmniLight3D) lisätään ryhmään `light_sources`, jotta ne vaikuttavat pelaajan valotasoon.
- Kristalleja (`lights` + `crystal: true`) vain harkittuihin korostuksiin (nyt 2 aluetta). Muu valo: pesien tulet, aarrehuoneiden soihdut, maamerkit. Pelaajan oma valo: `balance.json` -> `world.player_light`.

## Ulkoalue (`outdoor`)
- Alueen `outdoor`-kenttä (generoi `tools/gen_regions.js`) aktivoi ulkoympäristön: `trees`, `grass`, `sand_y` (alle tämän lattia on hiekkaa), `sun_energy` ja `village` (`center`, `radius`, `houses`). Luolan `cave.outdoor` ja `cave.ground_flat` (tasaiset vyöhykkeet) ohjaavat materiaalia ja maastoa.
- Kylän asukkaiksi sopivat alueen sosiaaliset lajit (`social`) ja ryhmittymän hahmot; lisää asutusalue (`cave.areas`) kylän kohdalle, jotta pesät sijoittuvat sinne. Kylän dialogi kuuluu dialogijärjestelmään.
- Käytä vain assettejä, jotka on kirjattu `assets/CREDITS.md`:hen ja `assets/CREDITS_GAME.md`:hen.
