# Piilopaikkamittaus (24.11.2026, aloitusalue)

Työkalu: `godot --headless --path . debug/probes/cover_probe.tscn -- r1` (vain luku). Salin lattialta otetaan 2 m:n välein näytepisteitä, ja salin asukkaan (pesä tai kulkijan kotipiste) paikalta ammutaan kolmen säteen testi (pää 0,95 m, vartalo 0,55 m, jalat 0,1 m) SDF:ää vasten. Mittaus ei sisällä rekvisiittaa, vain luolan muodot (seinät, pylväät, kielekkeet).

Tulos (aloitusalue, ennen rekvisiitan täydennystä):

| Sali | Pisteitä | Kokonaan piilossa | Osittain | Näkyvillä |
|---|---|---|---|---|
| B pylväistö | 40 | 10 % | 3 % | 88 % |
| C kupoli | 59 | 0 % | 0 % | 100 % |
| D areena | 46 | 11 % | 7 % | 83 % |
| E sortuma | 46 | 4 % | 9 % | 87 % |
| G kielekkeet | 32 | 3 % | 9 % | 88 % |
| H vesisali | 41 | 0 % | 0 % | 100 % |
| N tulvasali | 21 | 0 % | 0 % | 100 % |
| T rauniosali | 24 | 21 % | 8 % | 71 % |

(F on mittausvirhe: pesä on kuilussa ylhäällä, joten kaikki näyttää piilossa.)

Johtopäätös: avoimimmat salit ovat C, H ja N (ei lainkaan suojaa), seuraavaksi B, D, E, G (alle 15 %). Suojaa kannattaa lisätä ensin C:hen, H:hon ja N:ään. Rekvisiitan täydennys (kivikitin kivet ja pilarit reittien viereen) on päätetty jättää odottamaan käyttäjän hyväksyntää, koska se muuttaisi maastoa (24.11.: ei isoja muutoksia maastoon vielä).

## Muut alueet (24.11.2026, sama työkalu: `-- r2` ... `-- r5`)

Pienet otokset (alle 15 pistettä) ja saleissa, joissa asukas on kuilussa tai sivukammiossa (r2 N, r4 E, r5 B), tulos on harhainen: lähes kaikki näyttää piilossa tai näkyvissä asukkaan paikan vuoksi. Luotettavimmat rivit ovat isot salit.

| Alue / sali | Pisteitä | Kokonaan piilossa | Osittain | Näkyvillä |
|---|---|---|---|---|
| r2 E | 23 | 9 % | 4 % | 87 % |
| r2 L | 70 | 6 % | 9 % | 86 % |
| r2 R | 27 | 0 % | 7 % | 93 % |
| r3 E | 32 | 0 % | 3 % | 97 % |
| r3 N | 59 | 53 % | 14 % | 34 % |
| r3 P | 36 | 0 % | 11 % | 89 % |
| r3 Q | 37 | 24 % | 19 % | 57 % |
| r3 W | 21 | 14 % | 10 % | 76 % |
| r4 A | 13 | 8 % | 15 % | 77 % |
| r4 D | 19 | 0 % | 0 % | 100 % |
| r4 F | 25 | 16 % | 16 % | 68 % |
| r5 A | 32 | 13 % | 9 % | 78 % |
| r5 C | 4 | 25 % | 0 % | 75 % |
| r5 D | 8 | 0 % | 0 % | 100 % |

Johtopäätös: avoimimmat (ei suojaa lainkaan) ovat r2 R, r3 E ja P, r4 D ja r5 D. r3 N ja Q ovat selvästi suojaisimmat. Aloitusalueen kupoli, vesisali ja tulvasali ovat edelleen ensisijaiset täydennyskohteet.
