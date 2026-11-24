# Ehdotus: aloitusalueen laajennus noin kolminkertaiseksi (23.11.2026, A)

Tila 24.11.2026: vaihe 2 (geometria, 16 kammiota ja yhteydet) ja vaihe 3 (24 tilaa datassa, 8 kerrosta, sisäänkäynnit ja näkymäkohteet, `test_spaces`) tehty; vaihe 4 (kulkijat, kätköt, rauniokokonaisuus) työn alla. Alkuperäinen teksti: Vaihe 1 / 4 (suunnitelma). Vaiheet: (1) tämä suunnitelma ja sijoittelun tarkistus, (2) geometria: 16 uutta kammiota, yhteydet ja testit (data tyhjänä), (3) tilojen sisältö (8 kerrosta, pääpiirre, löydettävät), (4) reviirit ja välimatkat, aarrehuoneen siirto, rauniokokonaisuus (patsas osana). Muut alueet vasta kun käyttäjä on pelannut aloitusalueen.

## Lähtötilanne ja rajaukset
- Nyt 8 kammiota (A–H), noin 130 x 110 m ala, kerrosta yksi (lattia y 5–11); luolan alaraja on lukittu (`min` ei saa siirtyä: pintaverkon ruudukko), vain `max` saa kasvaa.
- Tavoite: 24 kammiota (+16), vihollismäärä ei kasva samassa suhteessa. Alueen oma rakenne säilyy: sokkelo, mutkaiset silmukat, pienet kammiot.
- Generaattori jo tukee tätä: kammiot `ch`-taulukossa (`tools/gen_regions.js` r1-lohko), yhteydet ja tilat `data/spaces.json` r1. Oma satunnaisgeneraattori uusille osille ja `seed`-palautus lopussa, jotta muut alueet eivät muutu (tarkistetaan vertaamalla `regions.json`).

## Sijoittelu (tarkistettu: uudet kammiot eivät leikkaa toisiaan eivätkä vanhoja, väli vähintään 4 m)
Maataso (10 uutta), lattia y 5–7. Yläkerros (6 uutta), lattia y noin 19, vähintään 8 m vanhojen kammioiden kattojen yläpuolella ja pois kupolin (C) päältä.

| Tunnus | Taso | Paikka (x, z) | Säde | Liittyy | Pääpiirre (uusi, geometriaa) | Löydettävää |
|---|---|---|---|---|---|---|
| I | maa | -54, -16 | 6,5 | A, Q | porrastetut terassit (kolme tasoa alas) | vanha vartiotuli, jälkiä reviirin rajalta |
| J | maa | -52, 30 | 6 | F, R | pitkä kapea käytäväkammio (kaiku) | tuore raato, kuuluva kaiku johdattaa |
| K | maa | -22, 44 | 7 | E, L | upotettu kuoppa jyrkin reunoin | pudonneen tavaran kätkö, oikotie yläkertaan |
| L | maa | 14, 38 | 6,5 | E, K, M | kaksi savupiippumaista aukkoa katossa | lämmin ilmavirta, lepopaikka |
| M | maa | 46, 26 | 6,5 | D, L, N | vinolattia (rinne kammion läpi) | tuoreet jäljet ja raatoja pesien rajalla |
| N | maa | 60, -8 | 6 | H, O | tulvinut sali, matalat portaat | kaikkien lajien juomapaikka, jäljet |
| O | maa | 34, -30 | 7 | C, N, P | kivilaattojen sortuma (pystyyn nojaavat laatat) | piilopaikkoja ja yksi ahdas rako |
| P | maa | 12, -48 | 6,5 | O, G | sivuuttava siltakivi kuilun yli | reunalla vanhoja merkintöjä |
| Q | maa | -36, -42 | 6,5 | G, I | pylväsrivi (käytävä pylväiden välissä) | rikkoutuneet aseenvarret, edellisten jäänteet |
| R | maa | -56, 6 | 5,5 | A, J | pieni pyöreä kammio, katossa halkeama | kätkö, vihje tuuleen |
| S | yläkerros | -18, 4 | 6 | A tai B (kiipeily) | kaareva reunakäytävä (ylhäältä näkee alas) | näköala alas sokkelon ylle |
| T | yläkerros | 10, 22 | 6,5 | E (kiipeily) | rauniosali: sortunut kaari ja kynnys, osa rakennettua kokonaisuutta | historiaa, mahdollinen kätkö; tässä patsas osana kokonaisuutta |
| U | yläkerros | -40, -24 | 6 | I, S | kaksi toisiinsa auenevaa kuvetta | lepopaikka (turvallinen) |
| V | yläkerros | 28, -14 | 6,5 | C reunan kautta, O | kivipenkkien rivi (kerros kerrokselta) | oikotie takaisin alas |
| W | yläkerros | -8, -28 | 6 | B, G (kiipeily) | vuotava katto: hidas vesi putoaa kuoppaan | juomapaikka, jäljet |
| X | yläkerros | 44, 8 | 6 | H, M | matala, leveä ryömintäkammio | piilotettu rakennettu huone (aarrehuoneen paikka, ks. alla) |

Pääpiirteet eivät toista vanhoja (halkeama, pylväät, kupoli, rengasareena, sortuma, tippukivimetsä, kielekkeet, allas); 16 uutta ovat keskenään erilaisia.

## Yhteydet
- Jokaisessa kammiossa vähintään kaksi reittiä (silmukka), tyypit kuten nyt: normaali, ryömintä, kiipeily, vesi. Yläkerroksen kammioihin pääsee vähintään kahta kautta, joista toinen on tutkimista vaativa (kiipeily tai ryömintä).
- Yhteensä noin 28 uutta käytävää (nykyiset 11 säilyvät). Käytävät mutkitellen kuten nykyiset (`c.wind`), jotta alueen sokkelomaisuus säilyy.
- Kulkuyhteystesti (`test_connectivity`) kattaa uudet kammiot; kaikki ovat saavutettavissa aloituspisteestä.

## Reviirit, välimatkat ja vihollismäärä
- Pesät pysyvät kahtena (D:n yhdyskunta, F:n kolo). Niiden reviiriä ei laajenneta; uudet kammiot ovat ensisijaisesti rauhallisia tai löydettäviä tiloja.
- Kulkijat: enintään 2 uutta (yläkerroksessa ja kaukaisessa idässä), ja ne valitaan ekologisesti (esim. saalistaja saaliin lähelle). Kokonaismäärä kasvaa alle 25 %.
- Kahden eri pesän olennot eivät asu viereisissä kammioissa. Pesien rajalla näkyy kitka: jäljet, raadot, merkinnät (L, M, N).
- Kahden eri vihollisen samanaikainen hyökkäys on harvinainen tapahtuma (tilannetaju-tehtävässä), ei arkea.

## Löydettävää ja tasainen palkitseminen
Jokaisessa uudessa kammiossa on jotain: jäljet, raato, kätkö, oikotie, ympäristön laukaisin (esim. M:n rinne vierittää kiviä, K:n kuopasta pääsee yläkertaan), lepopaikka tai historia (T). Ei tyhjää kävelyä.

## Aarrehuoneet (kytketty tehtävään "harvinaiset löydöt")
- Aloitusalueen kaksi huonetta (`t1` -48,30 ja `t2` 56,-22) poistetaan pääreitin varrelta. Yksi säilyy vaikeasti löydettävänä kammiossa X: ryömintäkammiosta johtaa piilotettu käytävä, ja huoneeseen vihjaavat jäljet ja merkit (lukitus ja vartiointi `rooms.json` `security` uudelleen). Toinen huone poistuu, ja sen tilalle tulee kätkö (kuoppa K).
- Koko luolassa tavoite noin 2 huonetta (toinen r5:n yläkerroksessa, vaihe myöhemmin).

## Rakennettu ympäristö ja patsaat
- Kammio T on rauniokokonaisuus (kivitiilet, sortunut kaari, kynnys, patsas osana), dwarf castle -tyyli: tehdään valmiiksi, kun Meshy-kivipaketti on tuotu `assets/_source`-kansioon; siihen asti T on pelkkä geometria (ei patsasta).

## Suorituskyky ja testit
- Luolan mesh: nykyinen aloitusalue noin 18 s; uusi ala kasvaa noin 1,5-kertaiseksi (kenttälaatikon `max` z 45 -> 58), generointi arviolta 25-30 s ja välimuisti vastaavasti. Raportoin mitatun ajan ennen kuin jatkan muille alueille.
- Testit: `test_cave_mesh` (reiät, saumat), `test_connectivity`, `test_dens`, `test_spaces` (24 tilaa, jokaisella 8 kerrosta), proppitarkistus (audit), saarekkeet (`test_cave_islands`), `test_spawns`; ajoaika kasvaa muutamalla minuutilla.

## Päätettävää (käyttäjä)
1. Hyväksytäänkö sijoittelu ja pääpiirteet (taulukko) vaiheeksi 2? Muutokset voi pyytää kammio kerrallaan.
2. Pidetäänkö aloitusalueella yksi aarrehuone (X) ja poistetaan toinen?
3. Saako rauniokammio T odottaa kivipaketin tuontia (kuvauksena geometria ensin)?
