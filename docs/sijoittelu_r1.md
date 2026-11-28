# Aloitusalueen sijoittelu elinympäristön mukaan (luola V4, 28.11.2026)

Käyttäjä ei lue tätä (sisältönimiä). Linja: lajit asuvat siellä, missä niiden elinympäristö on; vaikeusportaita ei ole (decisions.md 27.11.). Tilojen ominaisuudet: `data/spaces.json` r1 `attrs`; lajien tarpeet: `data/ecology.json` `habitat`.

| Asukas | Paikka | Ruoka | Suoja / pimeys / tila | Vesi | Muutos |
|---|---|---|---|---|---|
| test_enemy-pesä | D (reitti H) | hehkusienet | suoja 0,6 (vaatii 0,5), lämmin | H vieressä | ei |
| test_enemy-kulkijat (w1, w10, w3, w4) | B-C, E-K, H-D | sienet reitin tiloissa | käytävien ja salien väliä | B, H | ei |
| gloom_spider-pesä + brood_warden | F (reitti B) | raadot; saaliina goblinit | pimeä, rosoinen, suoja 0,9 | F | ei |
| slag_spider (w5) | E -> K (ennen D -> H) | raadot | E pimeä, rosoinen, suoja 0,8; D oli goblinien oma leiritila eikä pimeä | - | **siirretty** |
| rock_lizard (w6, w8) | T <-> L, laidunpaikka | liha, kivi laidunpaikalla | T suoja 0,4 (vaatii 0,4), L 0,6 ja lämmin | - | ei |
| skirmisher (w9, w11) | N-O, U | raadot | pienet kulkijat; U:ssa vettä | N, U | ei (U ei ole pimeä: pieni liikkuva yksilö, ei pesä) |
| golem_large (vartija s1) | G | mineraalit | iso, pimeä, rosoinen | - | ei |
| crest_lizard (w12) | L <-> K | liha: goblinit ja pienemmät liskot lähellä | L lämmin, suoja 0,6 (vaatii 0,5), 7 x 6,5 m | - | **uusi yksin elävä iso** heikkojen viereen |

## Yksinäinen iso (w12) ja miksi sen voi kiertää
- `temper: territorial` (yksilökohtainen): varoittaa ennen hyökkäystä.
- Läsnäolon syy `patrol`; reviirin raja `survival.json` `territory`/`chase` mukaan.
- L:n ja K:n välillä on ryömintäyhteys (`space_links` K-L `crawl`); L:ään pääsee myös E:n kautta, ja M-T-yhteys kiertää molemmat.
- Elintilassa on käsin sijoitettu kätkö (`gen_regions.js` r1 `caches`), joten sinne kannattaa palata.

## Vaikeuden mukaan tehdyt kasaumat
Aloitusalueella ei löytynyt vaikeuden mukaan järjestettyjä ryppäitä: vahvimmat (vartija, pesän johtaja) ovat elinympäristönsä mukaisissa paikoissa. Varusteiden alueporras (`equipment_tier`) on avoin eikä sitä muutettu.

## Muut alueet
Odottavat käyttäjän hyväksyntää.
