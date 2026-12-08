# Suunnitelma: seikkailija, tehtävät, liittolaiset ja koettelemukset (29.11.2026)

Käyttäjän tilaus: (A) kuusi aiempaa kohtaa loppuun (huppu, kylän laajennus, hupun raja, HP, metsäpolku, ulkomaailman eläimet ja viholliset); (B) seikkailijaksi kylässä; (C) maailmasta syntyvät tehtävät; (D) ensimmäiset oikeat liittolaiset; (E) isot koettelemukset ulkomaailmassa ja paluu luolaan.

Tämä tiedosto on agentin työsuunnitelma. Se saa sisältää sisältötietoa (käyttäjä ei lue md-tiedostoja); chattiin ei sisältönimiä.

## 0. Periaatteet
- **Maailma kertoo, ei ilmoitustaulu** (`docs/core/story.md`): tehtävä syntyy siitä, mitä maailmassa on (susia tiellä, kärryt myöhässä, ruoka loppu). Antaja on hahmo, jolle asia kuuluu.
- **Teot lasketaan, vaikka tehtävää ei ole otettu.** Jos sudet on jo kaadettu, antaja kiittää ja palkitsee. Ei "ota tehtävä ennen kuin saat laskea".
- **Ei opasteita eikä merkkejä maailmassa.** Tehtäväluettelo (Tab-valikon välilehti) kertoo, mitä on luvattu ja kenelle, ei missä tarkalleen.
- **Ei seuraajia** (päätösloki: seuraajat poistettu pysyvästi). Liittolaiset auttavat paikaltaan: lepo, varusteet, tarvikkeet, taitopiste, reitti, paikallaan seisova tuki koettelemuksessa, siunaus.
- Dataohjattu: `data/quests.json` (tehtävät), `data/dialogue.json` (puhe), `data/outdoor_life.json` (alueiden lisäykset). Koodissa ei nimiä.
- Kaikki nollautuu kuolemassa (voimassa oleva päätös: uusi maailma). Tallennus (jatkaminen) säilyttää tehtävätilan (`WorldState.flags`).

## A. Aiemman listan viimeistely
1. Huppu: tehty (commit 9d5a9240).
2. Hupun raja koon mukaan ja HP-kasvu: tehty (e35572a7).
3. Metsäpolku: `forest`-alue (`data/outdoor_life.json` `extra`), `Region._build_forest`, r6:n tukko (`Outdoor._barrier`) ja tien päät `roads`. Jäljellä: maaston törmäys (ConcavePolygon `backface_collision`), liikkuminen ilman navigointiverkkoa (suora ohjaus), kuvatarkistus, savutesti.
4. Eläimet ja viholliset: susi, rotta, käärme, hevonen, lehmä, lammas, maantierosvo (`temper` aggressive/territorial/skittish/passive). Jäljellä: kuvatarkistus pelissä, mittakaava.
5. Kylän laajennus: kylän säde 18 → 24, talot 5 → 10, asukkaat 8 → 12 (uudet käyttävät olemassa olevia malleja eri sävyillä), tontit kahdelle kehälle. `ground_flat` kylän alle kasvatettava (alueen maasto on generoitu: tarkista `regions.json` r6 `ground_flat` säde 22 → 30 ohituksena `outdoor_life.json`:ssa, jotta generaattoria ei tarvitse ajaa). Huomaa luolan välimuisti: `cave`-sanakirjan muutos generoi r6:n uudelleen (hyväksyttävä). Tukko ja tien pää eivät saa osua taloihin.

## B. Asema kylässä ("seikkailija")
- **Maine** on jo olemassa (`Factions`, ryhmittymä `humans`). Uusi: **asema** = tehtyjen kylän tehtävien paino (`quests.json` `standing`).
- Portaat (`quests.json` `ranks`): 0 muukalainen; 2 apukäsi; 4 seikkailija; 7 tien vartija. Portaan nousu näkyy keskellä ruutua.
- Hyödyt:
  - **apukäsi:** kylässä voi levätä (kauppias tarjoaa vuoteen: täysi HP, kylläisyys ennallaan);
  - **seikkailija:** huppupäisenä juokseminen tai hiipiminen kylässä ei enää paljasta (etäisyys = läheltä katsominen), uusi vaihtokauppa (parempi varustetaso), metsästäjä tarjoaa suuren tehtävän;
  - **tien vartija:** paljain päin tunnistusetäisyys puolittuu hetkeksi nähneillä? Ei: päätetään myöhemmin; nyt palkinnoksi varuste.
- Hälytys (tunnistettu) ei nollaa asemaa, mutta maine laskee (nykyinen) ja valpas kylä ei käy kauppaa (nykyinen).

## C. Maailmasta syntyvät tehtävät
### Järjestelmä (`core/quests.gd`)
- Tila `WorldState.flags["quests"] = {id: "active"|"done"}`; teot `flags["kills"] = {laji: n}`, `flags["visited"] = {paikka: true}`.
- Tilan arvo ehtokielessä `{"quest": id, "eq": 0|1|2|3}`: 0 ei tarjolla (ehto `when` ei täyty), 1 tarjolla, 2 käynnissä, 3 valmis lunastettavaksi, 4 lunastettu.
- Tavoitteet: `kill` (laji, määrä), `deliver` (pussin esine, määrä; kulutetaan lunastaessa), `visit` (alue, x, z, säde), `giants` (kaatuneiden jättiläisten määrä maailmassa).
- Palkinnot: `rep`, `standing`, `give`, `gear`, `skill_points`, `counter`, `message`.
- Dialogivaikutus `{"quest": id, "action": "accept"|"claim"}`; `{"heal": 1}` (lepo kylässä tai leirissä).
- Seuranta `world/quest_tracker.gd` (World lisää): `Events.enemy_died` → kills; pelaajan sijainti 0,5 s välein → visit; valmistumisilmoitus kerran.
- UI: Tab-valikkoon välilehti "Tasks": käynnissä (nimi, kenelle, edistyminen) ja tehdyt; asema rivinä yläreunassa.
### Tehtävät (ensimmäinen sarja)
| id | antaja | synty | tavoite | palkinto |
|---|---|---|---|---|
| mine_vermin | kylän nainen | heti | 3 rottaa | ruokaa, asema 1 |
| winter_stores | kauppias | heti | 8 hehkusientä | varuste, asema 1 |
| road_wolves | metsästäjä | heti | 3 sutta | varuste t2, rep, asema 1 |
| lost_carts | portin vartija | heti | 2 rosvoa | rep, asema 1 |
| old_stones | vanhin | heti | käy seisovilla kivillä metsätiellä | tieto, asema 1 |
| road_beast | metsästäjä | asema ≥ seikkailija | tapa tien suurpeto | varuste t3, taitopisteet, asema 3, metsästäjä liittolaiseksi |
| ember_food | leirin tiedustelija | heti | 5 lihaa | hearth-liitto, lepo leirissä, päivittäiset tarvikkeet |
| ember_watch | tiedustelija | ember_food lunastettu | käy kaivoksen suulla | taitopiste |
| deep_fire | šamaani | ember_watch lunastettu | (lunastus avaa kaivosreitin: counter `mine_opened`) vie 3 kiviainesta | paluureitti auki, siunaus |
| giants_end | šamaani | deep_fire lunastettu | 3 jättiläistä | loppuilmoitus, suuri palkinto |

## D. Ensimmäiset liittolaiset
- **Kekäleen jäänne (hearth-leiri):** `ember_food` → liittolaisuus. Hyödyt: lepo leirissä (täysi HP), tarvikkeet kerran pelivuorokaudessa (liha, sieni), `ember_watch` taitopiste, `deep_fire` avaa paluureitin ja antaa **siunauksen** (counter `ember_blessing`: pelaajan isku jättiläisiin +30 %).
- **Metsästäjä:** `road_beast` otettuna → metsästäjä seisoo suurpedon aukion reunassa (paikallaan, `world/ally_archer.gd`) ja ampuu petoa muutaman sekunnin välein, kun taistelu on käynnissä. Ei liiku pelaajan perässä. Voiton jälkeen liittolainen: kylässä maine ja alennettu vaihto.
- Liittolaisuus näkyy Tab → Tasks -sivulla.

## E. Koettelemukset ja paluu
### Ulkomaailman suurpeto
- Metsätien aukio noin x 760, sivuun tiestä 24 m (`ForestRoute.clearings` pitää puut pois). Laji `road_drake` (jättiläisluokka, olemassa oleva lohikäärmemalli, erikoishyökkäykset ympäri-isku, hengitys (kartio), syöksy). Temper `indifferent` (GiantLife: ei välitä pienestä ennen kuin liian lähellä tai lyöty) — sopii: pedon voi ohittaa.
- Ennakkovihje: luut ja jäljet aukion ympärillä, ääni.
- Kaatuminen: world flags kills; tehtävä valmis.
### Paluu luolaan
- Syy tarinasta: šamaani kertoo, että syvyyden vanhat tulet (jättiläisten hallussa) ovat ainoa keino seurata päällikköä; kirouksen lähde on alhaalla.
- **Reitti:** vanha laudoitettu kaivoksen suu (r6) avautuu (`mine_opened`) ja vie suoraan syvälle (r3), pois jättiläisen vierestä; r3:n päässä sama reitti takaisin. Toteutus `roads`-merkinnöillä (ei `transitions`: kartta ja testit eivät muutu), ehto `requires` laskurilla/tehtävän tilalla.
- **Loppu:** `giants_end` kun kaikki kolme jättiläistä kaadettu; nykyinen voittoviesti pysyy.

## Toteutusjärjestys (commit joka vaiheen jälkeen)
1. Metsäpolku ja eläimet valmiiksi (törmäys, liike, kuvat) → commit.
2. Kylän laajennus → commit.
3. Tehtäväjärjestelmä (core, ehtokieli, dialogivaikutukset, seuranta, data, testit nopeassa ryhmässä) → commit.
4. Dialogit ja puhuttavat hahmot, asema ja sen hyödyt, Tab-välilehti → commit.
5. Liittolaiset (leirin lepo ja tarvikkeet, siunaus, jousiampuja) → commit.
6. Suurpeto, aukio, paluureitti → commit.
7. Savutesti koko ketjulle (debug-ajo), kuvat, nopeat testit, CLAUDE.md, decisions.md, raportti.

## Riskit ja rajaukset
- Metsätiellä ei ole navigointiverkkoa: olennot kulkevat suoraan ja voivat tarttua puihin.
- Luolan välimuisti: kylän tasaisen alueen muutos generoi r6:n uudelleen ensimmäisellä käynnillä.
- Koko testisarjaa ei ajeta (käyttäjän linja); nopeat testit ja kohdennetut savuajot.
- Tasapaino (pedon HP ja vahinko, tehtävien määrät) on arvausta.
- Kaikki on pelitestaamatonta.

