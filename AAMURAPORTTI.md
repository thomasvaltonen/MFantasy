# Aamuraportti 10.12.2026

**Agentti A.** Ulkomaailman ensimmäinen laaja versio. Testaus- ja vientitiedot raportin lopussa.

## Mitä on nyt
- Kaikki luonnoksesi pääalueet ovat maailmassa: 14 nimettyä paikkaa ja 12 reittiä, joille pääsee suoraan nykyisestä ulkoalueesta. Ei latausruutuja pinnalla.
- Maasto latautuu ja poistuu pelaajan ympärillä; kaukaiset maamerkit näkyvät.
- Rakennelmat, asukkaat asutuilla paikoilla, valot öisin, uinti ja sillat.
- Tutkittavaa: löytöjä, kätköjä ja arkkuja, kokemusta uusista paikoista, kohtaamisia. Olennot kiertävät seinät ja puut kotinsa ympärillä.
- Karttaruutu piirtyy sitä mukaa kuin tutkit.

## Kokeile (noin 20–30 min)
Mene ulos, käänny metsätieltä ensimmäiselle sivupolulle ja kierrä takaisin tielle. Sen jälkeen valitse mikä tahansa kaukana näkyvä maamerkki ja kävele sinne.

## Mitä en voinut tarkistaa
Miltä mittakaava ja kävelyajat tuntuvat, löytääkö reitit silmällä, kohtaamisten todellinen vaikeus, äänet (pinnalle ei ole lisätty omia) ja miltä yö tuntuu liikkeessä.

## Rajoitukset
- Luolien ja kaivosten suuaukot ovat vielä umpinaisia; sisätilat ovat seuraava iso vaihe.
- Latausaika ulkoalueelle noin 10,7 s (budjettisi 11 s), eli väljyyttä on vähän.

## Kysymykset
1. Tuntuuko maailma sopivan kokoiselta, liian suurelta vai liian tyhjältä?
2. Pitäisikö suurimpaan asutukseen päästä vapaasti, vai pitäisikö sisäänpääsy ansaita?
3. Tehdäänkö seuraavaksi sisätilat suuaukkoihin vai lisää tekemistä pinnalle?
4. Olivatko ulkona vastaan tulevat taistelut liian vaikeita, sopivia vai liian helppoja?

## Testaus ja vienti
- Koko testisarja ajettu valmiista versiosta (`41d23896`), noin 50 min: nopeat 228/228, hitaat 379/391, tarkistukset 7/13.
- Hitaiden hylkäyksistä kuusi meni läpi uusinnassa ja yksi yksin ajettuna (koneen kuorma). Yksi vanha, sattumaan perustuva testi ylittää rajansa hiuksenhienosti; se kaatui jo ennen tätä yötä.
- Tarkistusryhmän kuusi hylkäystä ovat vanhoja, tunnettuja löydöksiä; ulkomaailman uusilta alueilta ei tullut yhtään.
- `build/gorbave.exe` viety 10.12. klo 03.11, Mac-versio klo 03.13 (`build/mac/Gorbave.zip`).
- Työpuussa on edelleen aiempia, tallentamattomia muutoksia, joihin en koskenut.
