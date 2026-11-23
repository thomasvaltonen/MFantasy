# Ulkoalueen (r6) suunnitelma (23.11.2026, agentin ehdotus; ei toteutettu)

Käyttäjän linja: tarvitaan **rakenne** (selkeä tarina, reitti, metsä, kylä) ja **pieni ohjaus**; ei opasteketjuja, pakollisia maamerkkejä tai tehtävämerkkejä. Pelaajalle ei saa tulla oloa, että "minne pitää mennä". Chatissa tästä kerrotaan vain järjestelmätasolla (docs/ ei ole käyttäjän luettavaa).

## Lähtötilanne
- Alue r6, rajat x,z ±70, maanpinta y 14, SDF-maasto (pehmeästi kumpuileva), 6 kalliotornia (22,12), (34,−8), (−18,−24), (10,−30), (−40,−6), (28,30), kallio luolansuun vieressä (6,−6).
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

## Toteutus (vaiheet, aloitus vasta käyttäjän hyväksynnän jälkeen)
A. **Reittilogiikka datassa** (`gen_regions.js` r6: `outdoor.route` = pisteketju, leveys; `outdoor.pockets` = sivupoukamat): `Outdoor._forest` käyttää reitin etäisyyttä tiheyskertoimena (testi: reitti on puuton ja kuljettavissa navigoinnilla; kylän portti saavutettavissa luolansuulta). Kiviportin tornit siirretään tarvittaessa (`gen_regions.js`; r6 cave bounds säilyvät).
B. **Reitin sävy** shaderissa (`cave_stylized.gdshader` `path_pts`, `Region` asettaa datasta), ei ulkoalueella käytetä muille alueille.
C. **Luolansuun kerronta**: laudoitettu kaivoksen suu, kiskot, tarjoukset (propit Meshy-kivipaketista ja nykyisistä; `props.json` `inspect`-tekstit); sivupoukamien löydöt.
D. **Kylä**: asukkaiden paikat valmiiksi (hylätyt talot: ikkunaluukut kiinni, kaivon ämpäri); asukkaiden ja dialogin toteutus kuuluu näytökseen II (ei nyt).
E. **Tarkistus**: kuvat pelaajan kuvakulmasta reitin eri kohdista (aukio, käytävä, kiviportti, portti), `test_outdoor` laajennetaan (reitin kuljettavuus, puiden etäisyys reitistä, kylän saavutettavuus), proppitarkistus (audit).

## Mitä en voi tarkistaa ilman käyttäjää
Reitin luettavuus (löytääkö pelaaja kylän ilman ohjeita), mittakaava, metsän tiheyden tuntuma ja valon suunta.
