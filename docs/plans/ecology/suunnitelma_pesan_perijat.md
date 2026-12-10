# Tuhotun pesän perijät (ehdotus 10.12.2026, odottaa käyttäjän päätöstä; ei toteuteta ennen sitä)

## Nykytila (koodista luettu)
- Tuho (`Region._on_nest_destroyed`): pesä romahtaa, palkinto kerran (60 XP, 2 taitopistettä, kätkö), ryhmittymät reagoivat, asukkaat provosoituvat.
- Valtaus (`Ecosystem._lifecycle`): 12 pelituntia (18 min) tuhon jälkeen ensimmäinen saman alueen muu pesä, jossa eri laji ja pop >= 3, muuttaa sisään (pop 1, cap vähintään 3).
- Seuraukset datalla: r1:n barrow (n1) ei koskaan saa uutta asukasta (n3:n cap 2); r1:n n3 voi saada luurangot; r2, r4, r5, r6 (yksi pesä) eivät koskaan; r3:n imput ja hohtohämähäkit voivat vaihtaa.
- Pelaajalle ei näy mitään merkkiä.
- **Vika:** valtaus ei vaihda `n["leader"]`:ia (r1 n3: Glow Spider johtaisi luurankoja) eikä uusi palkintoa (`rewarded` jää). Pesän rakennemuoto pysyy vanhana.

## Ehdotus: kolme näkyvää vaihetta
| Vaihe | Pelitunnit tuhosta (min) | Näkyy | Pelaaja voi |
|---|---|---|---|
| Raunio | 0–8 (0–12) | romu, ruumiit; raadonsyöjät käyvät | syödä, ryöstää |
| Valtaus alkaa | 8–20 (12–30) | 2 tiedustelijaa ja lajin merkit (verkot, luumerkit, nokijäljet) | tappaa tiedustelijat -> seuraava ehdokas |
| Asettunut | 20+ (30+) | uusi pieni pesä (pop 2, kasvaa), oma ulkonäkö | tuhota uudelleen (pienempi palkinto) |

Jos kaikki ehdokkaat ajetaan pois, paikka jää pysyvästi tyhjäksi (turvallinen lepopaikka).

## Kuka muuttaa (ehdotus)
| Alue / pesä | 1. ehdokas | 2. ehdokas |
|---|---|---|
| r1 hautakumpu (Rattling Skeleton) | Magma Gecko (raadonsyöjät) | Slag Spider |
| r1 kuilu (Glow Spider) | Rattling Skeleton | Magma Gecko |
| r2 (Slag Spider) | Rock Spider | Magma Gecko |
| r3 imppien kaivos (Crystal Imp) | Rock Lizard | Glow Spider |
| r3 (Glow Spider) | Crystal Imp | Rock Lizard |
| r4 (Cinder Imp) | Slag Spider | Crystal Imp |
| r5 (Cursed Goblin) | Hollow Wraith (aavepaikka, ei lisäänny) | – |
| r6 (Winged Drake) | jää tyhjäksi (ainutkertainen) | – |

Data: pesän def `successors: [{species, signs, scouts}]`; ehdokas voi tulla alueen ulkopuolelta, joten yhden pesän alueetkin muuttuvat. Magma Gecko tarvitsee `birth_per_hour`-arvon, jos se saa pesän.

## Valinnaiset (päätettävä)
1. Syötti: raunioon raahattu ruumis suosii tiettyä ehdokasta (hyödyntää raahausta).
2. Näytös II: tyhjän pesän voi antaa goblinien leirin käyttöön (resurssi tai vartiopaikka).

## Toteutusjärjestys (aloitusalue ensin)
1. Vika korjattu: valtaus vaihtaa johtajan ja kastin, palkinto uusitaan pienempänä.
2. Vaiheet ja ehdokasdata r1:lle, merkit ja tiedustelijat.
3. Pelitesti, sitten muut alueet.
Valtaus ei tapahdu pelaajan nähden (etäisyys `nest.spawn_min_player_dist`).
