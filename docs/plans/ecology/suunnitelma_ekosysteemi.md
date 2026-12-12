# Ekosysteemin ja kohtaamisten uudistus (6.12.2026)

Käyttäjän suunnitelma: `docs/plans/ecology/suunnitelma_ecosysteemi_uudistus.txt` (englanniksi, alkuperäinen). Tämä tiedosto on agentin toteutussuunnitelma ja tila.

## Käyttäjän linjaukset 6.12.2026

- **Ei hyökkäysvuorojärjestelmää (attack slots) nyt.** Samanaikaisten hyökkääjien määrä hallitaan hälytysportailla, ryhmärakenteella ja sillä, että pelaaja näkee vaaran ja pystyy välttämään tilanteen, jossa 3+ hyökkää yhtä aikaa. Taistelukoordinaatio (kiertäminen, vuorot, lajikohtaiset erot) myöhemmin.
- **Vaikeus arvioidaan kohtaamisena, ei siiloissa:** yksilö, sen ryhmä, pesä ja niiden vuorovaikutus (hälytys, apujoukot, taistelun ääni, ohikulkijat) yhdessä: kuinka vaikea todellinen tilanne on pelaajalle.
- 3.12. etenemisanalyysi (1. evoluution jälkeen kaikki tavalliset voitettavissa) on väärä, koska se katsoi yksilöitä; 1. evoluutio kuolee ryhmille.
- Ensimmäinen iteraatio r1:ssä; ydinlogiikka (hälytysportaat, ryhmät, pesäluokat, mittaus) yhteistä koodia koko pelille.
- Olemassa olevia pesiä saa muokata vapaasti. Nykyinen uudelleenasutus (immigraatio, lisääntyminen) riittää farmauksen rajaksi.
- "Taso 15 heikko goblin" -profiilin yksityiskohdat (taidot, varusteet) eivät ole olennaisia; mittari käyttää profiilia balance.json `encounter.probe`.

## V1 mittaus (tehty 6.12.)

- `core/encounter.gd`: koko taistelun arvio rosterille [{species, at, until, cycle}] -> voitto-osuus, HP jäljellä, luokka favorable / challenging / dangerous / overwhelming (rajat balance.json `encounter.classes`). `core/matchup.gd`: yhteiset apufunktiot `fighter`, `damage_taken`, `enemy_cycle_s`.
- `debug/runs/encounter_probe.tscn -- <alue> list|<ankkuri> [siemen]`: lataa alueen, pelaaja ankkuriin (kulkija, vartija, pesän ulkoreuna, pesän ydin), yksi olento huomaa, pelaaja lyö takaisin profiilin vahingolla seisten paikallaan. Kirjaa jokaisen mukaan tulevan (laji, rooli, milloin jahtiin, milloin pelaajan luo, kuoli, pakeni, iskujen todellinen tahti), samanaikaiset hyökkääjät ja vahingon ilman väistöjä. Rosteri arvioidaan kaikille `encounter.profiles`-profiileille.
- `node tools/reports/encounter_census.js [alue] [siemen] [rinnakkain]`: kaikki ankkurit, tulos `debug/output/encounters/<alue>_s<siemen>.json` ja taulukko. r1: 15 ankkuria, noin 2,5 min (3 rinnakkain).
- **Löydös:** pelissä tavallinen olento iskee noin 1,0 s välein (RECOVER -> suoraan uusi TELEGRAPH, ei taukoa); Matchupin oletus 2,3 s (`enemy_gap_s` 0,8 + datan ajat). Matchup ja 3.12. analyysi aliarvioivat vihollisen vahinkotahdin 2–3-kertaisesti. Encounter käyttää mitattua tahtia (`cycle`).

### Lähtötaso r1, siemen 1 (mitattu tahti)

| Profiili | favorable | challenging | dangerous | overwhelming |
|---|---|---|---|---|
| goblin_weak L15 | 5 | 0 | 3 | 7 |
| goblin_weak L20 | 5 | 1 | 3 | 6 |
| goblin_brute L1 | 7 | 2 | 1 | 5 |
| goblin_shadow L1 | 5 | 3 | 1 | 6 |
| goblin_brute L10 | 10 | 0 | 0 | 5 |

Havainnot: favorable-kohteet ovat vain pieniä yksittäisiä kulkijoita (2 skirmisher, 2 slag_spider, 1 rattling_skeleton). n1:n (hautakumpu) ulkoreuna vetää 11 olentoa ja 7 hyökkää yhtä aikaa (kuolema noin 2 s); n3 (gloom_spider-kolo, 3–4 asukasta) on ulkoreunaltakin overwhelming jopa brute L10:lle. Kulkija w1 kulkee hautakummun ohi ja tuo 3 mukanaan. Raskaat yksittäiset (horned_boneguard, helmed_skeleton) ovat L15:lle dangerous.

## Nykyiset hälytyspolut (ennen V2:ta)

1. `Enemy._raise_alarm`: pesätyyli `alarm: true` (camp, sprawl, adit) -> ensimmäinen huomio herättää koko pesän; hautakumpu (`DenBarrow.resident_alert`): ydin -> koko pesä, ulompana 2 olennon partio, partiolaisen kaatuminen -> 90 s valppaus.
2. Reviirivartijat (`territorial`): saman ryhmittymän olennot `kin_alarm_radius` sisällä.
3. `Enemy._alert_kin` (taistelun ääni): saman lajin kaikki 14 m sisällä heräävät ja tulevat (pesässä käytännössä koko pesä).
4. `roar` (heimon johtaja, jättiläinen): koko heimo 70 m.
5. `Awareness.broadcast("death")`: toverin kuolema lähellä (johtajan kaatuminen hajottaa joukon).
6. Väijytys-/uinuvat pesät (`trigger_radius`): koko pesä laukeaa, kun pelaaja tulee lähelle.

## V2 hälytysportaat (yhteinen, kaikki pesät; tehty 6.12.)

Tiedosto `data/organization.json` (ladataan ajossa, ei vaadi `gen_regions.js`-ajoa): pesäluokat ja alueiden pesien luokka, ryhmät (V3).
- Pesäluokka `minor` / `established` / `stronghold` (`tiers`): `investigate` (montako lähtee ensimmäiseen huomioon huomaajan lisäksi), `reinforce` (montako lisää, kun taistelu jatkuu reviirillä), `reinforce_cd_s`, `full_on` (mikä nostaa koko pesän: ydin, vartija/johtaja huomaa, kaatuneita N).
- Portaat: 1 normaali; 2 epäily (olennon oma `_alert`, ennallaan); 3 paikallinen: huomaaja + sen ryhmä + `investigate` lähintä; 4 rajattu apu: taistelun ääni tai osuma reviirillä pyytää pesältä `reinforce` lisää (jäähdytys), ei koko pesää; 5 koko pesä: pelaaja ytimessä, vartija/johtaja mukana (stronghold) tai kaatuneita `full_after_deaths`.
- `Enemy._alert_kin`: pesän asukas ei herätä lajitovereitaan suoraan, vaan pyytää pesältä apua (porras 4); pesättömät herättävät oman ryhmänsä ja pesättömät lajitoverit.
- Lajien omat mekaniikat säilyvät: väijytyspesät laukeavat lähietäisyydeltä (ydin = porras 5), hautakummun nousut, johtajan kaatumisen hajoaminen, heimojen karjaisu.

Toteutus 6.12.: `core/organization.gd`, `Nest.resident_alert / combat_heard / _full_alarm / _rouse / _org_tick` (perusluokassa, kaikki pesämuodot; asukkaan `den_node` asetetaan `Nest.configure`ssa), hautakummun oma partio- ja valppauslogiikka poistettu (perii perusluokan, säilyttää nousut ja huudon `_alarm_voice`), leiripesän (sprawl) ketjuhälytys kulkee portaiden kautta, `Enemy._raise_alarm`in pesätyylin koko pesän herätys poistettu (`alarm`-lippu ei enää käytössä), `Enemy._alert_kin` pyytää pesältä apua eikä herätä asukkaita. Väijyjät laukeavat pyydettäessä (`spring`), uinuvat heräävät koko pesän hälytyksessä. Kartoitukseen lisätty ankkuri `n:<pesä>:route` (asukas tavataan ruokareitillään kaukana kotoa).

Tulos r1 (V2 jälkeen, ennen V3–V5): linnakkeen ruokareitillä tavattu asukas tuo 4 (ennen koko pesä 10–12); pienen pesän laita tuo vain huomaajan, ydin koko pesän (3); linnakkeen salin laidalla vartijat näkevät pelaajan ja koko linnake nousee (tarkoituksellinen). Kahden tavallisen olennon yhtäaikainen hyökkäys on L15:lle edelleen dangerous–overwhelming: ryhmäkoko ratkaisee enemmän kuin yksilön arvot (iskutahti ~1 s).

**Hämähäkkilajien karsinta (käyttäjä 6.12.):** käyttäjä vaihtoi hämähäkkien mallit, kokoja ja nimen ja merkitsi kolme ylimääräistä lajia poistettaviksi. Korvaukset (kaikki käytöt, vanhat tallennukset `WorldState.SPECIES_REPLACED`): gloom_spider -> glow_spider (r1 n3, pienen pesän laji), cellar_spider -> slag_spider (r2:n läpikulkureitti: pieni, pelaajaa hitaampi; skirmisher on pelaajaa nopeampi ja tarvitsee vettä), web_spider -> rock_spider (r2 heimon soturit). slag_spider sai cellar_spiderin elinympäristön (min_shelter 0,5). Sen bio-merkintä `warm` säilyi (kuuma kolopesä vaatii sen), ja se tarkoittaa nyt kuumuuden sietoa, ei tarvetta: lämmön tarve on `habitat.warm` (r2:n elinympäristötesti tulkitsee näin 6.12.).

## V3 ryhmät ja V4 yksinäiset saaliit r1:ssä (tehty 6.12.)

- Ryhmät: `data/organization.json` `behaviors` (patrol: jono, heti; pack: väljä, kumppani 0,8–1,8 s viiveellä; scavengers: väljä, 0,3–0,9 s) ja `regions.r1.groups`. `Region._link_groups` liittää kulkijat johtajaansa latauksessa (seuraaja aloittaa johtajan vierestä) ja uudelleenasutuksessa. `Enemy`: `group_id/kind/head/leader/slot`; rauhallisena seuraaja pitää paikkansa johtajan vierellä (`_follows_group`, `_group_slot_pos`), huomio tai taistelu hälyttää ryhmän (`_alarm_group`, kerran `calm_s` ajaksi), johtaja on joukon johtaja (`_same_band`, `_is_band_leader`): kaatuminen hajottaa seuraajat (epäkuolleet `fearless` eivät hajoa).
- r1 ryhmät: luurankopartio w14 (johtaja) + w12, w13; hämähäkkien metsästyspari w5 + uusi w22 (E); raadonsyöjäpari w26 + w27 (T, uusi laji alueelle: pieni raadonsyöjä `marsh_rat`, ryhmittymä beasts).
- r1 yksinäiset: w20 (skirmisher, I), w21 (slag_spider, R) hämähäkkien reviirillä; reviirien välissä (`between: true`): w23 (eksynyt rattling_skeleton, U), w24 (eksynyt, V), w25 (skirmisher, W), raadonsyöjät T. Sääntöpoikkeus data/CLAUDE.md ja `test_faction_territories`.
- Census r1 (siemen 1, 25 ankkuria) goblin_weak L15: favorable 8, challenging 2 kulkijoista ilman pesää (ennen 5 + 0); hämähäkkipari challenging brute L1:lle, partio challenging brute L10:lle. Kupolin (C) yksinäinen w3 vetää nyt partion mukaan (naapuritila O, taistelun ääni + ryhmähälytys): jätetty tarkoituksella, koska C on linnakkeen vieressä oleva solmukohta.
- Avoin V5:lle: pienen pesän (n3) ydin on overwhelming vielä brute L10:lle (3 glow_spideria + johtaja, iskutahti ~1 s); laji vaihtui käyttäjän karsinnassa vahvempaan.

## V3–V4 r2:ssa (tehty 6.12., käyttäjä: "muutama partio ja paljon yksinäisiä, jotka pelaaja voi kaataa")

- Läpikulkureitin kuusi hidasta hämähäkkiä jäivät yksinäisiksi saaliiksi, ja niitä lisättiin; jokainen asuu omassa huoneessaan reviirin kotitiloissa (reviirien kotitilat: länsi P, W, A, U; pohjoinen K, Z, Y, J; itä S, N, E, G). Yksinäiset: w2 (U), w6 (W), w15 (A), w10 (Y), w34 (J), w11 (S), w14 (G).
- Ryhmät (`organization.json` regions.r2): pohjoisen nopea metsästyspari w12 + w8 (pack, koti K siirtokunnan vieressä, ei Z:ssa: lajit eivät pinoudu ja pari tuo 3 eikä 6–8), idän hidas reittipari w13 + w35 (pack, N), raadonsyöjäpari w38 + w37 (scavengers, H, `between`).
- Census r2 (siemen 1, 28 ankkuria) goblin_weak L15: favorable 9, challenging 4, overwhelming 15. Yksinäiset ilman pesää favorable 5 (w2, w10, w11, w15, w34) ja challenging 2 (w6; w14, jonka taisteluun raadonsyöjät ehtivät myöhemmin), raadonsyöjäpari challenging (L20 96–98 %). Reittipari overwhelming L15:lle, favorable brute L10:lle (partio 1. evoluution jälkeen). Metsästyspari overwhelming kaikille (nopeampi kuin pelaaja: vältettävä). Heimon salit, vartio ja luolat overwhelming kaikille profiileille.
- Mittarin korjaus: olento, joka jahtaa toista olentoa (ryhmittymien sota, saalis), ei ole pelaajan taistelun liittyjä (`debug/runs/encounter_probe.gd`). Heimosalien ankkurit `t:<heimo>:<tila>`.
- Avoin: heimon oma hälytys (johtajan karjaisu 70 m) ei vielä kulje hälytysportaiden kautta.

## Etenemisportaat (käyttäjä 6.12. ilta)

Taso kerrallaan ja alue kerrallaan. Hiiviskely tekee jokaisesta portaasta yhtä helpomman (käyttäjä: "with sneaking a patrol should be doable in the level 15-20").

| Vaihe | Avoin taistelu | Hiipien (porras helpompi) |
|---|---|---|
| Aloitusmuoto L15–20 | yksinäiset, heikot parit, pesän laidalta yksi | partiot ja parit (poiminta yksi kerrallaan) |
| 1. evoluutio L1–10 | partiot ja parit, pesän laita + tutkijat | koko pieni pesä |
| 2. evoluutio | koko pieni pesä (challenging) | linnakkeen laita ja ruokareitti |
| 3. evoluutio | linnakkeen ydin ja johtaja | – |

Ensimmäisen evoluution ei pidä kaataa kokonaista pesää avoimesti (käyttäjä 6.12.). Alueet portaina: r1 = aloitusmuodon alue; r2 = pääosin 1. evoluution alue, mutta r1:n puoleisessa päässä muutama aloitusmuodon saalis, ettei siirtymä ole seinä, ja hiipien aloitusmuoto pärjää syvemmälläkin.

Mittaus: `node tools/reports/encounter_census.js <alue> 1 3 sneak` = poimintaketju (`debug/runs/encounter_probe.gd`): pelaaja aloittaa kyyryssä kohteen takaa hiipivällä raskaalla iskulla; jos kohde kuolee, pelaaja vetäytyy 10 m näkyvistä ja katsoo, lähteekö joku perään; jos ei, odottaa paikan rauhoittumista ja hiipii seuraavan (saman ryhmän tai pesän jäsen ensin, muuten lähin tietämätön 16 m sisällä). Vain alkava taistelu arvioidaan. Rajaus: lähestymistä ei mitata (pelaaja asetetaan suoraan kohteen taakse). Profiilit lisätty: goblin_crusher L1, goblin_warlord L1. Pikakokeilu ilman maailmaa: `debug/runs/encounter_whatif.tscn -- "laji@saapuminen,..."`.

Löydös r1:ssä: luurankopartio (3) puretaan hiipien takapäästä: kaksi pientä kaatuu yhdellä iskulla huomaamatta (vain sama laji reagoi toverin kuolemaan, ja se näkee pelaajan vain, jos katsoo), johtaja jää iskusta 1 hp:hen. Johtajasta aloittaminen epäonnistuu (selviää ja hälyttää ryhmän).

## V5 pesärakenne, V6 tavoitteet

- V3: `organization.json` `groups`: {id, region, members (kulkija-id:t), leader, behavior (patrol / pack / scavengers …)}. Liikkuvat yhdessä (seuraajat johtajan reitillä muodostelmassa), hälyttävät yhdessä (porras 3). Lajikohtainen käytös myöhemmin taistelukoordinaation kanssa.
- V4: r1:n yksinäiset saaliit reviirien väliin uskottaviin elinympäristöihin (nuoret, pienet saalistajat, raadonsyöjät, eksyneet epäkuolleet); tavoite alla.
- V5: r1:n pesät luokkiin; hautakumpu pysyy linnakkeena (overwhelming L15:lle), kolo `minor`.
- V6 tavoitteet (census r1, goblin_weak L15): vähintään 8 favorable/challenging -ankkuria ilman pesää; pesän ulkoreuna ei vedä koko pesää (paitsi linnake ytimestä); linnakkeen ydin overwhelming L15 ja L20, mutta ei 2. tason muodolle. Lisätään profiili tasolle 2, kun V5 tehdään.

## V5 ja V6 tila (10.12.2026)

- V5 on valmis: r1:n pesäluokat ovat `data/organization.json`:ssa (linnake ja pieni pesä).
- V6 on valmis r1:ssä: `python tools/reports/encounter_targets.py r1` läpäisee 8/8. Tarkistus hylkää kartoituksen, jonka lähtödata on muuttunut (`<alue>_s1.inputs.json`), joten aja ensin `node tools/reports/encounter_census.js <alue> 1 3` (r1 noin 7 min).
- Korjattu tavoite: "linnakkeen ydin ei ylivoimainen 2. tason muodolle" oli ristiriidassa käyttäjän etenemisportaiden kanssa (6.12. ilta: ydin ja johtaja kuuluvat 3. evoluutiolle). Pesää ei muutettu; tavoite koskee nyt 3. evoluutiota, ja 2. evoluutiolle lisättiin ruokareitin tavoite.
- Heimon johtajan karjaisu: jätetty ennalleen. Se vastaa linnakkeen porrasta (johtajan huomio nostaa koko pesän) ja päätös 6.12. säilyttää sen lajin omana mekaniikkana.
