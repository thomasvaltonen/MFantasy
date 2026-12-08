# Suunnitelma: 1 km metsätie luolansuulta kylään yhtenä kävelynä (4.12.2026)

## Lähtötilanne ja ongelma (käyttäjän palaute 4.12.)
- Metsätie on ollut olemassa 29.11. lähtien erillisenä alueena `forest` (`data/outdoor_life.json` `extra.forest`, `Region.build` haara `def.has("forest")`, `world/forest_route.gd`): 1000 m x 90 m, puut, ruoho, kohteet, kulkijat, tehtävä.
- r6:ssa luolansuu ja kylä ovat silti noin 50 m päässä toisistaan samassa luolakentässä (reitti (-4,0) -> (28,44), kylän keskus (44,44)). Väliin rakennettiin läpäisemätön tiheikkö (`barrier`, `Outdoor._barrier`) ja tien päihin viitat, joissa E-siirtymä vie metsäalueelle (`road_forest`, `road_village`).
- Pelaaja näkee: polku on ennallaan, kylä näkyy muurin takana noin 30 m päässä, eikä mikään kerro, että viitta on 1 km tien alku. Kokemus on "muuri, josta ei pääse läpi". Toteutus ei vastaa pyyntöä (fyysinen 1 km polku luolan ja kylän välillä).

## Tavoite
Pelaaja kävelee luolansuulta kylään yhtenä jatkumona ilman latausruutua tai siirtymäkehotetta. Kylää ei näe luolansuulta; ensimmäinen merkki kylästä on savu puiden yllä tien loppupuolella. Matka kestää juosten noin 3,5 min (juoksunopeus 4,6 m/s) ja tutkien 10–15 min.

## Toteutustapa (suositus: metsä osaksi r6:ta, kylä tien päähän)
1. **Kylä siirretään tien päähän.** Kylä (talot, portti, asukkaat, kauppa, tehtävät, lyhdyt, vartijat) rakennetaan metsäkaistan päähän (x noin 940–1060) tasoitetulle aukiolle. `Outdoor`-kylärakentaja saa maanpinnan maakorkeusrajapinnasta (`ground_at`), jonka toteuttavat sekä `CaveSdf` että `ForestRoute` (`docs/plans/tech/forest_proto.md` integraatiosuunnitelman kohta 1).
2. **Metsäkaista liitetään r6:een.** `Region.build` rakentaa r6:lle luolakentän lisäksi `ForestRoute`-kaistan (ei omaa aluetta), jonka alku osuu vuorirenkaaseen avattuun solaan luolansuun laakson reunalla. Kaistan maasto liukuu sauman kohdalla r6:n reunan korkeuteen (10 m sekoitusvyöhyke). Puiden törmäykset ja maaston törmäys virtautetaan kuten nyt.
3. **Tiheikkö, viitat ja tiesiirtymät poistetaan r6:sta** (`barrier`, `road_forest`, `road_village`). Vanhan kaivoksen tie r3:een säilyy. Vapautunut kylän paikka luolansuun laaksossa jää leiripaikoille, kumpareille ja kätköille (oman leirin 3 ehdokaspaikkaa pysyvät).
4. **Navigointi:** luolakentän verkko kattaa laakson kuten nyt. Metsäkaistalla ei ole verkkoa (kulkijat ovat reitinseuraajia, kuten nyt). Kylän aukiolle leivotaan oma pieni verkko asukkaille ja vartijoille.
5. **Data ja tallennus:** `forest`-alueen kohteet, tavarat, kulkijat ja tehtävän sijainnit (`quests.json` `standing_stones`) siirtyvät r6:n alle kaistan koordinaateilla. Vanhan tallennuksen `forest`-alueen tila siirretään r6:n alle; jos pelaaja on tallentanut metsään tai kylään, hänet sijoitetaan lähimpään tien kohtaan. Checkpoint säilyy ennallaan (luolansuu).
6. **Kartta:** r6:n kartta näyttää laakson ja tien kaistana.
7. **Suorituskyky:** tavoite on keskimäärin alle 10 ms ruutu laaksossa ja metsässä integroidulla näytönohjaimella. Kaista: 25 m palat, enintään 4000 puuta / km, kaukaisille puille kevennetty malli. Laakson ja metsän ei pidä näkyä yhtä aikaa täydellä tiheydellä: solan kohdalla tie kääntyy, jolloin näkyvyysalue rajaa.
8. **Testit ja mittarit:** `test_connectivity` (luolansuulta kylän portille kävellen, ei siirtymää), `test_forest_route`, ulkoalueen sijoittelutestit (kylä uudessa paikassa), läpipeluumittari laajennetaan: luolansuu -> kylän portti jalan, aika ja kohtaamiset kirjataan. Kuvatarkistus: sola, metsän puoliväli, kylän lähestyminen, kylä.
9. **Vaiheistus (jokainen vaihe pelattava):** (a) maakorkeusrajapinta ja kaista r6:n osaksi, siirtymät vielä paikallaan; (b) kylä tien päähän, tiheikkö ja siirtymät pois, data ja tallennuksen siirto; (c) rytmitys ja kohtaamiset (alla); (d) suorituskyky ja kuvat; (e) koko sarja ja vienti.

Riskit: r6:n rakennusaika kasvaa (kaistan rakennus noin 0,5 s); kylän asukkaiden ja vartijoiden koodi olettaa r6:n luolakentän; noin 10 testiä silmukoi alueita ja olettaa luolakentän.

## Miten matka pelaa (rytmitys)
Periaate: jotain huomattavaa noin 150–200 m välein, vuorotellen uhka ja hengähdys. Tie on turvallisin linja; tieltä poikkeaminen tiheään metsään antaa löytöjä ja oikopolkuja, mutta siellä näkyvyys on huono ja eläimet yllättävät. Yöllä tie on vaarallisempi (sudet liikkuvat, rosvot sytyttävät tulen), päivällä tiellä on liikennettä (kärryt ja kulkijat, jotka väistävät).

| Osuus | Matka | Mitä (nykyinen sisältö `extra.forest`) | Tunnelma ja pelaaminen |
|---|---|---|---|
| 1. Sola | 0–100 m | laakso jää taakse, tie kääntyy metsään | kynnys: valo muuttuu, ensimmäinen näkymä pitkälle tielle |
| 2. Avoin laidun | 100–250 m | villihevoset (110), suorottat (190) | rauhallinen: suuret eläimet eivät hyökkää, pienet koettelevat; opettaa, että ulkona kaikki ei ole vihollista |
| 3. Ensimmäinen vaara | 250–420 m | kyy (270), kärry (330), sudet (380) | kaatunut kärry kertoo, että tiellä on vaarallista; susipari opettaa laumat |
| 4. Puoliväli | 420–560 m | rosvojen leiri (520–525) | ensimmäinen ihmisten paikka: hiipiminen, huppu ja dialogi ratkaisevat, taistellaanko |
| 5. Arvoitus | 560–700 m | hevoset (620), pystykivet ja tehtävä (660), kyy (700) | sivupolku tieltä kiville; tutkimisen palkinto |
| 6. Pedon reviiri | 700–830 m | hylky (744), luut (752), aukio (760), peto (760), metsästäjä ja tehtävä (772), susilauma (790) | matkan huippu: jäljet ennen petoa, liittolainen auttaa paikaltaan |
| 7. Kylän lähestyminen | 830–940 m | rosvo (900), savu puiden yllä | jännitys laskee, kylän äänet kuuluvat ennen kuin se näkyy |
| 8. Kylä | 940–1060 m | portti, asukkaat, kauppa, tehtävät | näytöksen II keskus |

Lisättäviä (kevyitä, olemassa olevista osista): 2–3 sivupolkua tieltä metsään (kätkö tai oikopolku), yksi levähdyspaikka (nuotiopaikka, jossa voi levätä/tallentaa) puolivälin jälkeen, ja oman leirin ehdokaspaikka tien varrelle, jotta yhteisöpolku liittyy tiehen.

