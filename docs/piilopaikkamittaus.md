# Piilopaikkamittaus (24.11.2026, aloitusalue)

Työkalu: `godot --headless --path . debug/cover_probe.tscn -- r1` (vain luku). Salin lattialta otetaan 2 m:n välein näytepisteitä, ja salin asukkaan (pesä tai kulkijan kotipiste) paikalta ammutaan kolmen säteen testi (pää 0,95 m, vartalo 0,55 m, jalat 0,1 m) SDF:ää vasten. Mittaus ei sisällä rekvisiittaa, vain luolan muodot (seinät, pylväät, kielekkeet).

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
