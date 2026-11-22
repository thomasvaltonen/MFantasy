# Ehdotukset ennen toteutusta (22.11.2026, A)

Kaksi bugilistan kohtaa pyysi ehdotusta ennen laajaa toteutusta. Kuvat otettu työkalulla `debug/room_door_shot.tscn` (aarrehuone) ja F8-raporteista (ulkoalue). Mitään ei ole muutettu.

## A10. Aarrehuoneen sovitus luolaan (kuvat: r1, huone 1)

**Mitä kuvissa näkyy** (`door_r1t1_tunnel/door/inside/side.png`):
1. Käytävä on pyöreä ja ruskea (luolan shaderi), huone suorakulmainen ja harmaa-vaaleanpunainen (kitin palat). Raja on äkillinen: pyöreä suu avautuu suoraan suorakulmaiseen oviaukkoon.
2. Sauman peittämiseksi oven eteen on kasattu kivikasa (`GATE_CLEAR`), joka peittää noin puolet oviaukosta ja näyttää satunnaiselta kasalta, ei rakenteelta.
3. Käytävä lähtee oviaukolta kohti salin keskipistettä, ei oven akselilla, joten sisäänkäynti on vino. Oven kehys työntyy käytävän seinään vinosti.
4. Oven kaari (vaaleanpunainen) on eri väriä kuin huoneen seinät ja luola: kolme eri materiaalia samassa kuvassa.

**Ehdotus (yksi huone ensin: r1 huone 1, kuvat ja hyväksyntä, sitten kaikki 8):**
- A. **Suora sisäänkäyntiosuus:** käytävän viimeiset 4 m kaiverretaan suorana oven akselia pitkin (suorakulmainen poikkileikkaus 2,4 m x 3,0 m, pehmeät kulmat), jolloin kehys istuu tasan eikä vino sauma synny.
- B. **Kivikasa pois:** kehyksen ulkoreunaan tulee kivinen kynnys (matala laatta ja kaksi pystykiveä), joka peittää saumalinjan ilman että se tukkii kulkua.
- C. **Yksi paletti:** kitin palat sävytetään alueen kallion värillä (`cave.look`) niin, että huoneen sisäpinnat ja kehys ovat saman perheen sävyjä kuin käytävä; vain kehyksen yksi korostusväri jää (huoneen "tunnusväri").
- D. **Ovelle johtava valo:** pieni lämmin valo kehyksen sisäpuolella, jotta oviaukko erottuu pimeässä (kuten HUD-vihjeet vaativat näkyvyyttä ennen kontaktia).
- Testit: oviaukon läpi pääsee (navigointi), ei reikiä (`test_cave_mesh`), audit läpi; kuvat ennen ja jälkeen.

**Tarvitaan päätös:** hyväksytäänkö A–D tämän huoneen toteutukseksi?

## A11. Ulkoalue (r6)

**Mitä kuvissa näkyy** (F8 14:41–14:44, esim. `2026-11-22_14-42-22`): maasto, ruoho, hajanaiset puut ja iso pystykivi ovat vanhaa realistista tyyliä (valokuvatekstuurit) eivätkä sovi luolien yhtenäiseen, tyyliteltyyn ulkoasuun. Alue on harva: kauas näkyvää avointa nummea, ei polkuja eikä tekemistä.

**Ehdotus (suunnitelma, ei vielä toteutusta):**
1. **Tyyli:** sama tyylitelty shaderi kuin luolissa (alueen oma paletti: lämmin ruoho, harmaat kivet), valokuvatekstuurit pois (`assets/rock/` jäljellä olevat), SDFGI-harkinta suorituskyvyn mukaan.
2. **Rakenne:** alue jaetaan kolmeen tunnistettavaan vyöhykkeeseen: tiheä metsä (puita 3–6 m välein, näkyvyys 15–25 m), polku metsän läpi kylälle (kuluneet kivet ja pehmeä pohja ohjaavat), avoin kallioharju (näköalapaikka, josta näkee luolan suun).
3. **Tekeminen:** polun varrella 3 pientä paikkaa (leiripaikka, kaatunut puu jossa jotain, kivikehä), ja metsässä asukkaita elämäntavan mukaan (ei satunnaisia).
4. **Kivitornit:** nykyiset pystykivet poistetaan tai muutetaan polun merkkikiviksi, joilla on syy (rajamerkki, tarinallinen paikka); ei hajasijoittelua.
5. **Järjestys:** (a) paletti ja shaderi, (b) maaston muoto ja polku, (c) metsä, (d) paikat ja asukkaat; kuva jokaisen jälkeen.

**Tarvitaan päätös:** hyväksytäänkö suunta (erityisesti kohdan 2 vyöhykejako) ennen toteutuksen aloitusta?
