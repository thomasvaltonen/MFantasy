# Ensimmäisen pelitunnin laatuauditointi (M1b.1, 10.12.2026)

Ensimmäinen versio. Lähteet: 3 siemenen läpipeluubotti (0 virhettä, 0 varoitusta), 24 tilan kuvat aloitusalueelta, kohtaamiskartoitus, F8-raportit, `tools/reports/coverage_audit.py`, `tools/reports/playtime_model.py`, asetusten koodi. **Agentti ei näe liikettä eikä kuule ääniä:** tuntumaa koskevat arvot ovat arvauksia ja vaativat käyttäjän arvion.

## Laatukortti (ensimmäinen tunti, 1–5)

| Raita | Arvio | Varmuus | Perustelu |
|---|---|---|---|
| Q1 Taistelu | 3 | matala | Järjestelmät olemassa (kombo, raskas, väistö, väijytys, 3 näkyvää kykyä); osumatuntuma tarkistamatta. |
| Q2 Hiiviskely | 3 | matala | Poiminta toimii kartoituksessa; epäilyn luettavuus tarkistamatta. |
| Q3 Liikkuminen ja tutkiminen | 3 | keski | Botti pääsee läpi, mutta tarvitsee satunnaisia jumisiirtoja; moni tila näyttää samalta. |
| Q4 Tekoäly ja ekosysteemi | 3 | keski | Kohtaamistavoitteet 8/8; takaa-ajon jumiosuus viimeksi 10–17 %. |
| Q5 Selviytyminen | 3 | matala | Syöminen ja lepo toteutettu; tuntuma tarkistamatta. |
| Q6 Sosiaalinen | – | – | Ei juuri esiinny ensimmäisellä tunnilla. |
| Q7 Animaatio | 3 | keski | Kattavuus 37/38 (puute ei ole aloitusalueella); siirtymiä ei voi arvioida kuvista. |
| Q8 Efektit ja valaistus | 2 | keski | Katso löydös 1. |
| Q9 Ääni | 2 | matala | Kaikilla lajeilla ääni; musiikkia ei ole, miksausta ei ole mitattu. |
| Q10 UI ja kirjoitus | 3 | keski | Yhtenäinen teema, tekstikoot korjattu. |
| Q11 Perehdytys | 3 | matala | Ohjeet etenevät; ajoitus tarkistamatta uudella pelaajalla. |
| Q12 Asetukset | 3 | hyvä | Herkkyys, kääntö, tärinä, tekstikoko, tekstitykset, 3 äänisäädintä. Grafiikkatasot puuttuvat. |
| Q13 Suorituskyky ja vakaus | 3 | keski | Ei virheitä; alueen lataus 10,6–14,1 s (budjetti 11 s ylittyy osassa ajoja). |
| Q14 Tietokirja | 1 | hyvä | Ei toteutettu. |

## Löydökset vakavuusjärjestyksessä

| # | Vakavuus | Raita | Löydös | Korjaus | Tila |
|---|---|---|---|---|---|
| 1 | Korkea | Q8, Q3 | Noin puolet aloitusalueen 24 tilasta näyttää sisäänkäynniltä pelkältä seinältä ja lattialta: pääpiirre ei erotu (liian pieni, matala tai pimeä), joten tiloja ei muista eikä suunnista. | 19 tilan pääpiirteet rakennettu kuvausten mukaan (`data/room_features.json`), kuvat sisäänkäynneiltä tarkistettu, kävelyverkon yhteydet ja proppitarkistus r1 läpi. | Avoin: rakennetut maamerkit hylättiin ja poistettiin 11.12. (käyttäjä) |
| 2 | Korkea | Q3 | Tilan P silta puuttui kokonaan (ohut kivimuoto katosi kohinaan). | Silta laataksi; kuilusta pääsee ylös molemmilta puolilta (lattiaruudukon täyttöhaku). | Korjattu 10.12., pelitestaamatta |
| 3 | Keski | Q1 | Käyttäjän lokissa aloitusalueella noin 9–11 kuolemaa pelitunnissa. | Kysytään käyttäjältä ennen säätöä (vaikeus on käyttäjän linja). | Odottaa vastausta |
| 4 | Keski | Q3 | Botti jumittuu satunnaisesti kahdessa aloitusalueen kohdassa (`(22, 6, -1)`, `(-12, 6, -16)`) ja toisen alueen kohdassa `(-13.5, 10.6, -17.4)` kaikilla kolmella siemenellä. | Toista kohdat `debug/probes/stuck_probe.tscn`:llä ja korjaa maasto tai reitti. | Aloitusalueen kaksi kohtaa eivät toistuneet 10.12. (1 siemen). Avoin: r2:n kohta toistuu; uudet bottipysähdykset `(-35, 5, -11)`, `(25, 6, -1)`, `(52, 5, 2)` (kaksi jälkimmäistä taistelussa) |
| 5 | Keski | Q3 | F8 30.11.: rauniopatsas ja arkku seisovat yhä käytävämäisessä tilassa; käyttäjä halusi kokonaisen huoneen. 7.12. päätös jätti nämä kaksi. | Kysytään: poistetaanko vai rakennetaanko ympärille huone. | Suljettu 10.12.: käyttäjä arkistoi raportit, uudet tarvittaessa |
| 6 | Keski | Q9 | Ei musiikkia eikä mitattua miksausta. | M1b-äänikierros. | Avoin |
| 7 | Matala | Q12 | Grafiikkatasot puuttuvat. | M1b.4. | Avoin |
| 8 | Matala | Q4 | F8 7.12. (jumittuvat vastustajat, näkymätön pesän asukas) avoinna; korjaus tehty koodissa, mutta kohtaa ei ole toistettu. | Toista `debug/bugs/bug_open.tscn`:llä ja merkitse tila. | Suljettu 10.12.: käyttäjä arkistoi raportit, uudet tarvittaessa |
| 9 | Matala | työkalu | Yhden F8-raportin `report.json` ei jäsenny (virhe `bug_list`:ssä). | Etsi ja korjaa raportti tai ohita rikkinäinen siististi. | Avoin |

## Seuraava korjausjärjestys
1. Löydös 1 (pääreitin tilat ensin).
2. Löydös 4 ja 8 (jumit).
3. Löydös 3 käyttäjän vastauksen mukaan.
4. Äänikierros (6), grafiikkatasot (7), tietokirja (Q14).

## Koko sarjan jälkeinen löydös (10.12., avoin)

**Korjattu 10.12. (pelitestaamatta):** `tests/slow/test_spawns.gd` kaatui satunnaisesti, koska SDF näki lattian kohdassa, jossa törmäysverkko oli eri korkeudella (ohut kieleke 2 m lattian yläpuolella tai kallion pinnan alle jäänyt piste). Kulkijan kotipisteen haku (`Region._wander_floor`) ja ryhmän seuraajien sijoitus (`_link_groups`) käyttävät nyt törmäyspintaa. 36 siemenellä ei virheitä; testiin lisätty kaksi aiemmin kaatunutta siementä. Seinäkiipeilijät näkyvät laajassa jäljityksessä kallion pinnassa tarkoituksella.
