# Showcase-valmius (27.11.2026)

Polku: aloitusruutu → latausruutu ja intro → herääminen vedessä, rantautuminen, alkuohjaus, taso 2, evoluutio → ensimmäinen tutkiminen, taistelu, syöminen, piiloutuminen, löydöt, kartta, inventaario, taidot → kuolema, uudelleen aloitus, lopetus ja jatkaminen.

Vakavuudet: **BLOCKER** (kaatuminen, jumi, skriptivirhe, ei etene), **VISIBLE** (katsoja huomaa), **MINOR**.
Tila: avoin / korjattu / korjattu, tarkistettu kuvasta / jätetty.

Työkalu: `debug/showcase_run.tscn` (eristetty `APPDATA`, ottaa kuvat ja kirjaa nykäykset).

## BLOCKER
Ei löytynyt kahdessa läpiajossa: ei kaatumisia eikä skriptivirheitä pelin aikana (vain moottorin sulkemisen vuotovaroitukset).

## VISIBLE
| # | Havainto | Tila |
|---|---|---|
| V1 | Rantautumisen jälkeen katse jää ylöspäin ja kamera painuu hahmon sisään (lähes musta ruutu); sama uudelleenaloituksessa | korjattu, tarkistettu kuvasta |
| V2 | Suomenkielisiä tekstejä englanninkielisessä pelissä (alueiden nimet, lukitut siirtymät, varustepaikat, 6 taitoa, maailmojen nimet, kuolemaruutu, latausviesti, tekijäruutu) | korjattu |
| V3 | Evoluution lähellä viestit pinoutuvat: ohjevihje evoluutiovalikon alla, sama näppäinkehote kahdesti | korjattu |
| V4 | Evoluution jälkeinen ohjevihje jää ruudulle taisteluun asti | korjattu |
| V5 | Lahja/uhkailu-kehote näkyy kesken taistelun | korjattu |
| V6 | Osumavälähdys värjää vihollisen täysin yksiväriseksi | korjattu |
| V7 | Pelaajahahmo näkyy mustana siluettina | korjattu (heikko oma hohto, `balance.json` `player.self_fill`; 0 = pois) |
| V8 | Intro pysähtelee, kun maailmaa rakennetaan sen takana | korjattu: pisin pysähdys oli 1,6 s (löytöjen sijoittelu), nyt jaettu kuville; jäljellä kolme ~0,5 s pysähdystä intron aikana (M3) |
| V9 | Kotelo ja munat näyttivät alkeellisilta (sileät muodot renkailla) | korjattu (särmikäs pinta ja juosteet), tarkistettava kuvasta |
| V10 | Valikkojen pienet tekstit himmeitä | korjattu (vaaleampi himmeän tekstin sävy), tarkistettava 720p:llä |

## MINOR
| # | Havainto | Tila |
|---|---|---|
| M1 | Kuvataajuus laskee tutkimisessa ja taistelussa (~45 fps tässä koneessa) | avoin |
| M2 | Aloitusruudun "Test"-rivi näkyy vain kehitysversiossa; viedyssä pelissä sitä ei ole | ei toimenpiteitä (näytä peli viedystä exestä) |

| M3 | Kolme ~0,5 s pysähdystä intron aikana (aarrehuoneet, maamerkit) | avoin |
| M4 | Latausruutu seisoo ~5 s paikallaan ennen introa (maailman synkroninen rakennus) | avoin |

## Päätökset (turvallisin peruttava vaihtoehto)
- Hahmon oma hohto on materiaalin heikko emissio, ei valonlähde (linja "pelaajalla ei ole näkyvää valoa" säilyy: ympäristö ei kirkastu). Pois: `self_fill: 0`.
- Alueiden ja taitojen nimet käännettiin englanniksi suorina käännöksinä; tarinatekstejä ja introkuvia ei muutettu.

## Ei voitu tarkistaa kuvista
Tuntuma, ajoitus, äänet ja niiden voimakkuus, hauskuus, hiiren käytös.
