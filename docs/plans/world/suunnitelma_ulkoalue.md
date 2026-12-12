# Ulkoalueen (r6) suunnitelma (23.11.2026; hyväksytty ja toteutettu 24.11.2026: O1-O8)

Käyttäjän linja: tarvitaan **rakenne** (selkeä tarina, reitti, metsä, kylä) ja **pieni ohjaus**; ei opasteketjuja, pakollisia maamerkkejä tai tehtävämerkkejä. Pelaajalle ei saa tulla oloa, että "minne pitää mennä". Chatissa tästä kerrotaan vain järjestelmätasolla (docs/ ei ole käyttäjän luettavaa).

## Lähtötilanne
- Alue r6, rajat x,z ±70, maanpinta y 14, SDF-maasto (pehmeästi kumpuileva). **3.12.2026: kalliotornit, luolansuun kupoli ja reunan pylväät poistettu** (käyttäjä: luonnottomia "Mario-pylväitä"); tilalle luonnollinen maasto: `cave.hills` (gaussiset kumpareet kiertyvällä soikiopohjalla, kylä ja kohteet tasaisina `flat_factor`illa), reunaa kiertävä vuorirengas (12 kumparetta sivua kohti, 11–18 m), kaivoksen takana maastovuori (18 m) ja kalliopaljastumat (`outdoor.outcrops`, kallio-malli osittain maahan upotettuna, 22 kpl). Alla mainitut tornit ovat historiaa.
- Sisäänkäynti luolasta: tunnelinpää (−9,0), pelaajan syntypiste (−4,0). Kylä (44,44), säde 18, 5 rengastaloa + reunarakennukset (talli, torni), aita, kaivo, kärryt.
- Tyyli: tyylitelty maasto (cave.look), Meshy-mallit (data/outdoor_assets.json), metsä 70 puuta tasaisesti satunnaisesti, ruoho 1800.
- Puute: metsä ja maasto ovat tasaisen satunnaista, joten mikään suunta ei erotu; kylä on 60 m päässä sisäänkäynnistä ilman muotoa, joka johtaisi sinne.

## Tarina (taustatarinan jatko, `data/lore.md`:n kanssa yhteensopiva)
- Luolasto on vanha kaivos. Sen ovat avanneet ihmiset kauan ennen goblineja; **kylä on kaivajien jälkeläisten asuinpaikka**. Kivisukuiset ovat kaivajien ja kaivoksen vartijoita (patsaslinja: vartijat vaihtuivat, kunnes joku lopetti vaihtamisen).
- Kaivos suljettiin, koska "alhaalla jokin heräsi". Kylän asukkaat eivät mene luolaan eivätkä puhu siitä; vanhat tarjoukset ja varoitukset jäivät luolansuulle. Kekäleen heimo on tullut sieltä, "ylhäältä pakoon", eli ihmisten maailmasta (joka palaa heimon myöhempään historiaan; ei paljasteta nyt).
- Kylä on elävä mutta varovainen: puolet taloista on hylätty (kaivon kuiva ämpäri, sulkeutuneet ikkunaluukut), ja asukkaat pitävät ovet kiinni ja aitaa pystyssä. Pelaaja (goblin) on heille uhka tai uteliaisuuden kohde muodosta riippuen (näytös II, dialogi, ei nyt).
- Kerronta ympäristöllä (ei dialogia nyt; tutkittavat esineet `props.json` `inspect`): (1) umpeen laudoitettu vanha kaivoksen suu luolansuulla (kiskot, lahonneet kärryt, murtunut kilpi), (2) tarjoukset ja varoituskivet, (3) kärryjen ajourat kylään (viittaavat siihen, että tie on käytössä), (4) kylän laidalla kaatunut vartiopiste, (5) kylän hylätyt talot.

## Rakenne
Alue luetaan kolmena vyöhykkeenä, jotka erottuvat muodoltaan (ei merkeillä):

1. **Luolansuun aukio** (−10…2, −8…8). Pieni avoin laakso kallioiden välissä; pelaaja astuu pimeästä valoon. Kallio (6,−6) rajaa itäpuolen, joten ainoa avoin suunta on koillinen, ja sieltä näkyy valo ja kaukaa tornin latva (kevyt ohjaus: aukeava näkymä reitin päässä).
2. **Metsäkäytävä** (−4,0) → (8,8) → (22,18) → (32,32) → kylän portti (28,44). Reitti kulkee loivasti mutkitellen (noin 70 m), 8–10 m leveä. Puiden asettelu: reitin keskilinjan 4 m:n sisällä ei puita, 4–14 m tiheä metsä (väli 4 m), sen ulkopuolella harva metsä (väli 8 m). Käytävä on siis luonnollinen "tie", mutta sivuille voi poiketa (harvaan metsään).
   - **Sivupoukamat** (2–3 kpl): lyhyitä umpikujia metsässä (esim. (14,−14), (34,10)): pieni aukio, jossa on löydettävä (tutkittava esine, leiripaikan jäänteet, kallion näköalapaikka). Täyttävät säännön "jokaisella pienellä alueella on jokin löydettävä".
   - **Kiviportti**: kaksi kalliotornia (22,12) ja (28,30) rajaavat käytävän puolivälissä; sen välistä kulkee reitti ja takaa avautuu kylälaakso.
3. **Kylälaakso ja kylä** (44,44). Maa nousee loivasti kylälle; aita ja portti käytävän puolella (aukko aidassa suuntaan (28,44)); kylän sisällä keskusaukio ja kaivo. Reunarakennukset (torni ja talli) seisovat tien varrella portilla ja kylän takana, jolloin torni näkyy käytävän päästä.
4. **Reunavyöhyke**: alueen reunat (|x| tai |z| > 55) ovat korkeita kallioseiniä ja tiheää metsää (esteenä, ei suljettuna kuiluna); lounaassa (−40,−6) kalliotorni ja hylätty vartiopiste.

## Pieni ohjaus (kaikki hienovaraisia)
- **Näkymä**: reitin päässä kylän tornin latva ja savu (kaksi–kolme savupiippua kylän talojen päällä; ei paikannusmerkki, vaan elämän merkki).
- **Valo**: aurinko (rotation y 38°) käännetään niin, että valo tulee reitin suunnasta tai viistosti sen mukaan; käytävä on paljaampi ja valoisampi kuin metsä (tiheässä metsässä puiden varjot).
- **Maa**: reitin keskilinja maalataan maastosävyssä vaaleammaksi (kulunut maa), noin 1,5 m leveä; shaderin parametri `path_pts` (enintään 8 pistettä; väri `sand`-sävy). Ajourat tai pieniä kiviä reunalla.
- **Esineet**: ajettu kärry reitin varrella, rikkoutunut aita reitin alussa; ei kylttejä tai nuolia. Portilla kyltti (ainoa teksti; sisältö datassa).
- Ei tehtävämerkkejä, ei karttamerkintää, ei pakotettua reittiä: pelaaja voi poiketa mihin tahansa.

## Toteutus: 8 osaa (hyväksytty 24.11.2026; jokainen osa on oma commit ja oma tarkistus)
Järjestys on sama kuin numerointi; jokaisen osan jälkeen peli on pelattava. Jokaisessa osassa: kuvat pelaajan kuvakulmasta (`debug/shots/village_shot.tscn`, `debug/play/play_outdoor.tscn`), `test_outdoor`, proppitarkistus (audit) ja `changed`-testit.

| Osa | Sisältö | Tiedostot | Tarkistus |
|---|---|---|---|
| O1 Reitti ja metsä | `outdoor.route` (pisteketju + leveys) ja `outdoor.pockets` datassa; metsän tiheys reitin etäisyyden mukaan (keskilinjan 4 m puuton, 4–14 m tiheä, ulompana harva); alkupiste (−4,0), loppu kylän portti (28,44) | `tools/gen_regions.js` (r6), `world/outdoor.gd` (`_forest`) | Uusi testi: reitti puuton, puut ≥4 m reitistä, portti saavutettavissa luolansuulta navigoinnilla; `test_connectivity` r6 |
| O2 Maaston muoto | Laakso reitin ympärille: kiviportti (tornit (22,12), (28,30)), reunavyöhykkeen kalliot, kylälaakson loiva nousu; r6:n `bounds.min` ei muutu (vain max saa kasvaa) | `tools/gen_regions.js` (r6 `c.solid`, `c.area`), `bake_sites` | `test_cave_mesh`, `test_cave_islands` (audit), kuvat reitin kohdista (aukio, käytävä, portti) |
| O3 Reitin sävy | Shaderin `path_pts` (enintään 8 pistettä): kulunut maa 1,5 m leveänä keskilinjalla, sama paletti (`sand`-sävy) | `world/cave_stylized.gdshader`, `world/cave_world.gd` | Kuva; shaderi toimii alueilla ilman reittiä (path_pts tyhjä) |
| O4 Valo ja näkymä | Auringon suunta reitin mukaan; reitin päästä näkyy tornin latva ja kaksi savupiippua savuineen (elämän merkki, ei opaste) | `world/outdoor.gd` (`_sun`), kylän talot | Kuva reitin alusta ja puolivälistä |
| O5 Luolansuun kerronta | Laudoitettu kaivoksen suu, kiskot, murtuneet kärryt, tarjoukset ja varoituskivet; tutkittavat tekstit (`props.json` `inspect`) | `data/props.json`, `world/outdoor.gd` tai oma kokonaisuus (`world/landmark.gd`) | Proppitarkistus; F-tutkinta toimii; kuva aukiolta |
| O6 Sivupoukamat | 2–3 umpikujaa metsässä (esim. (14,−14), (34,10)): pieni aukio ja löydettävä (tutkittava esine, leirin jäänteet, näköalapaikka) | `tools/gen_regions.js`, `world/outdoor.gd` | Poukamat saavutettavissa; kuva jokaisesta |
| O7 Kylä | Puolet taloista hylättyjä (luukut kiinni), kaivon kuiva ämpäri, portti ja kyltti (teksti datassa), asukkaiden paikat valmiiksi (dialogi kuuluu näytökseen II) | `world/outdoor.gd`, `data/outdoor_assets.json` | `test_outdoor` (talojen määrä, portin kohta), audit |
| O8 Viimeistely | Kuvat kaikista kohdista, `test_outdoor` laajennus, CLAUDE.md ja decisions.md, `docs/plans/world/suunnitelma_ulkoalue.md` merkitään toteutetuksi | testit, dokumentit | Koko `slow`/audit ennen vientiä |

Riippuvuudet: O1 → O2 → O3; O4 vaatii O1:n; O5–O7 ovat toisistaan riippumattomia O1:n jälkeen. Pelitestaus (käyttäjä): reitin luettavuus (löytääkö kylään ilman ohjetta), mittakaava, metsän tiheys ja valon suunta; aloitetaan tarkistus O1–O3:n jälkeen.

## Mitä en voi tarkistaa ilman käyttäjää
Reitin luettavuus (löytääkö pelaaja kylän ilman ohjeita), mittakaava, metsän tiheyden tuntuma ja valon suunta.
