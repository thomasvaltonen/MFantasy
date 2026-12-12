# Pesät, aarrehuoneet ja harvinaisuus

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: pesät (`nests`, `nest_style`), `treasure_rooms`, pesien johtajat, vahvojen lajien harvinaisuus.

## Aarrehuoneet (`treasure_rooms`) ja pesät (`nests`)
- 6.12.2026: luolassa on yksi aarrehuone, kivikansan holvi r4:n rauniosalin takana (`treasure_rooms` tyyli `vault`, `origin`; rakennus ja mekanismit `world/ruin_vault.gd`, tila `WorldState.flags` `vault_r4_*`). `ROOM_PLAN` on tyhjä; vanha rakentaja (`TreasureRoom`, tyylit `brick`/`cave`) säilyy käyttämättömänä. Uutta aarrehuonetta ei lisätä ilman käyttäjää (käyttäjän valinta: yksi holvi).
- `NEST_PLAN`: pesän paikka on salin lattialla (tai ulkoalueen tasaisella maalla), alustan säde 5,5 m; `route` on ruokapaikka (toisen salin keskipiste). Lajin pesätyyli (`nest_style`: camp, web, bones, stones, roost) on `ecology.json`:ssa.
- Pesillä ja huoneilla on oltava tilaa: aja `tests/test_region_layout.gd` ja `tests/test_connectivity.gd` muutosten jälkeen.

## Harvinaisuus
- **Johtajasääntö (26.11.2026, käyttäjän linja):** pesällä ei ole erillistä johtajaa (`leader`); vartija on johtaja. Erillinen johtaja on poikkeus, jonka saa tehdä vain perustellusta syystä (iso pesä tai muu hyvä syy) ja joka asetetaan erikseen `spaces.json`:iin (nyt: r1:n kuilupesä). Generaattori poistaa johtajan, ellei se ole datassa.
- Vahvat ja erikoiset lajit (ekologian `rank` >= 3,5) ovat yksittäisiä kohtaamisia: pesän `cap` ja `start` enintään 1. Pesän johtaja (`leader`) on paikalla vain todennäköisyydellä `leader_chance` (enintään 0,5; aikaisilla alueilla selvästi pienempi), joten kohtaaminen vaihtelee pelikerroittain.
- Tavalliset lajit (rank <= 3) ovat yleisiä (pesän `cap` 4–6). Uusi vahva laji kirjataan samoilla säännöillä; `tests/test_rarity.gd` tarkistaa ne.

## Pesien suunnittelusäännöt (pesä on kohtaaminen, ei koriste)
- **Jokainen pesätyyppi on kohtaus, joka sopii lajin käytökseen.** Pesän tyyli (`ecology.json` -> `species.<laji>.nest_style`) määrää, miten laji puolustaa kotiaan (`ecology.json` -> `nest_styles`): `ambush` (väijytys: asukkaat piilossa kunnes pelaaja astuu laukaisualueelle), `sleep` (nukkuvat: huomaavat huonosti, hiipimällä pääsee pitkälle), `dormant` (liikkumattomat vartijat, jotka heräävät lähestyttäessä), `alarm` (ensimmäisen huomio hälyttää koko pesän). Uusi laji saa tyylin, joka vastaa sen luonnetta; älä kopioi samaa kohtausta kahdelle lajille.
- **Pesä on oma tila.** Pesä sijaitsee omassa kammiossaan tai huoneessaan (ei avoimessa salissa), tasaisella alustalla (`cave.platforms`) tai omassa huoneessa; aja `gen_regions.js` ja `bake_sites.gd`. Pelaaja tietää astuvansa jonkun kotiin: tilan täyttää lajikohtainen rakennelma ja jäänteet.
- **Ympäristökerronta:** tilasta näkee, kuka siellä asuu ja mitä se tekee (varastot, saaliin jäänteet, kääreet, munat, jäljet). Lisää jokaiselle tyylille `_remains()`-osia (`world/nest.gd`) ja pidä ne lattiassa kiinni (testi `test_nest_parts_sit_on_the_floor_for_every_style`).
- **Reilut yllätykset:** jokaisella väijytyksellä ja heräämisellä on varoitusvihje ennen laukeamista (`warn_radius` > `trigger_radius`; ääni, pöly, tärinä, valon välke), jotta tarkkaavainen pelaaja huomaa sen. Älä lisää yllätystä ilman vihjettä. Vihjeet toistuvat noin 3 s välein varoitusalueella.
- **Reagointi:** hiipimällä pääsee pidemmälle (nukkujat ja valo/ääni), tuhottu pesä pysyy tuhottuna (ei väijytä, ei varoita), ja pelaajan kehittyessä heikommat lajit pakenevat (ekologian `rank`).
- **Harvinaisuus:** vahvat lajit yksittäisinä (ks. Harvinaisuus). Tarkista ekosysteemi bottiajolla (`debug/runs/eco_run.tscn`) jokaisen pesämuutoksen jälkeen.

## Pesien sijoittelu (aloitusalue)
- Uusi pesä: lisää `spaces.json` -> `nests` (tila, laji, tyyppi, tila-ase, reitin kohde) ja lajille `habitat` (`ecology.json`); paikan on täytettävä lajin tarpeet (`tests/test_nests_r1.gd`). Pesä ei koskaan ole salin keskellä. Hylätty pesä ei sisällä asukkaita.
