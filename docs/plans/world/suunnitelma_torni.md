# Suunnitelma: hullujen goblinien torni (r5, versio 2)

Tila: suunnitelma 6.12.2026 (käyttäjän pyyntö "make a plan on how to implement the mad goblin tower"), ei toteutettu. **Käyttäjän päätökset 6.12.: ei rakennettua kivitornia (kirotut eivät pystyisi rakentamaan sellaista), luonnon kalliotorni; alue pysyy vapaaehtoisena sivupolkuna.** Pohja: versio 1 (`docs/plans/world/suunnitelma_r5.md`, toteutettu 3.12.), tarina `docs/core/story.md`, heimosuunnitelma `docs/plans/ecology/suunnitelma_heimot.md` kohta 8. Versio 1:n hyväksytyt tekstit, puhujat, merkit ja vartijan koe säilyvät; tämä suunnitelma vaihtaa paikan, rakenteen ja hulluuden pelillisyyden.

## 1. Lähtötilanne (versio 1)
- Geometria (`tools/gen_regions.js` r5): SDF-luola, jossa alakehä (y 9), puolikas keskikehä (y 19), yläsali (y 30), keskikuilu ja kaksi spiraaliramppia; 15 tilaa (A–M alakehällä ja sen ulkopuolella, N/O keskitasolla, P yläsali).
- Asukkaat: `cursed_goblin` (riivattu, huudahdukset), `hollow_eyed_goblin` (reviiriä puolustava), `hollow_wraith` (5.12. aave); pesä n2 C:ssä (`ossuary`), 6 kulkijaa, 2 selväjärkistä N:ssä (`kill_counter: killed_lucid`), 3 puhujaa (Laskija O, Portaiden vartija ja Kuiskaaja P).
- Merkit `mark_root`, `mark_mid`, `mark_top`, `stone_bed`.

## 2. Mikä versiossa 1 ei toimi
1. **Ei näytä eikä tunnu tornilta:** pelaaja kulkee kumpuilevia luolaputkia; kerrokset erottuvat vain korkeudesta. Nousu ei ole kokemus.
2. **Huippu on rikki:** yläsalin pohjoinen tasanne (y noin 27) ei ole saavutettavissa; huipun sisältö on puristettu rampin pään tasanteelle (y noin 22).
3. **Hulluus on pelkkä huudahdus:** riivattu käyttäytyy kuin muut aggressiiviset; "arvaamaton" ei näy pelissä eikä anna pelaajalle tilaisuuksia.
4. **Pesä ristiriidassa:** `ossuary` vaatii yksineläjän, asukas on sosiaalinen (`test_dens`, `docs/core/kysymykset.md` 29).
5. **Kirotut ovat sävytetty goblin:** riittää, mutta erottuu heikosti pimeässä.
6. **Ei syytä tulla:** r5 on r3:n sivuhaara ilman palkintoa (r5:n aarrehuone poistettiin 6.12. keskeneräisessä työssä; TEHTAVAT.md:n esimerkki aarrehuoneesta oli juuri "r5:n toinen kerros").

## 3. Tavoite (pelikokemus)
- Pelaaja astuu korkeaan pystysuoraan luolaonteloon, jonka keskellä nousee luonnon kalliotorni (veden ja ajan kovertama kivipilari) lähes kattoon asti. Torni näkyy kokonaisuutena heti sisääntulosta (tavoite ja mittakaava yhdellä silmäyksellä).
- Nousu on alueen rakenne: jokainen kerros on selvästi oma tilansa, ja hulluus vähenee ylöspäin (juuri: riivatut laumat; keskikerrokset: puoliksi selväjärkiset; huippu: viimeinen selväjärkisten piiri).
- Hulluus on vaara ja tilaisuus: riivatut ovat arvaamattomia, mutta niiden kohtaukset avaavat hiiviskelyn, ohituksen ja yllyttämisen (näytös I kohta f, oveluus opportunismina).
- Huipulla tarinan palkinto (legenda, merkit ylös ja ulos) ja toisessa kerroksessa piilotettu kätkö (käyttäjän esimerkki oli aarrehuone; 6.12. luolan ainoa aarrehuone on kivikansan holvi, joten tässä kätkö).

## 4. Ratkaisu lyhyesti
1. **Luonnon kalliotorni luolaontelossa.** Torni on kallio, ei rakennelma: vesi on koverranut pilarin sisään kammioita, kuiluja ja ikkunamaisia aukkoja, ja ulkopinnalla on luonnon hyllyjä. Kirotut ovat vain **muokanneet** sitä karkeasti omilla voimillaan: pinotut kiviaskelmat jyrkissä kohdissa, kaivetut jalansijat, kivikasabarrikadit, luukasat, raapustukset, lohkotut makuuhyllyt. Ei puuta (luola vain kiveä, päätös 25.11.), ei kittejä eikä muurattuja rakenteita. Perustelu (sopii luontevasti): kallio on vanhempi kuin kirotut; he nousevat sen sisällä, koska ylempänä on suojaa alhaalla riehuvilta.
2. **Kaikki SDF-geometriana.** Alakehän ulkopuoliset kammiot (A–M) jäävät juureksi; versio 1:n keskikuilu, spiraalit, keskikehä ja yläsali korvataan yhdellä korkealla ontelolla (säde noin 24 m, korkeus noin 50 m) ja sen keskelle kalliopilarilla (säde noin 10–12 m), jonka sisään kerrokset kaiverretaan. Koska kerrokset ovat kiinteän kallion sisällä, rampit eivät enää syö lattioita (versio 1:n vika).
3. **Vapaaehtoinen sivupolku** r3:lta kuten nyt; kriittinen reitti ei kulje tornin kautta.
4. **Hulluus järjestelmänä** `Enemy`-tilakoneessa, data `monsters.json`/`survival.json` (luku 6).
5. **Versio 1:n tarina siirretään kerroksiin** (puhujat, merkit, vartijan koe ennallaan).

## 5. Rakenne
| Taso | Korkeus (arvio) | Tila | Asukkaat ja sisältö |
|---|---|---|---|
| Juuri | y 9 | A–M (nykyiset) + ontelon pohja tornin ympärillä | Riivatut laumoina, pesä tornin juurella (sosiaalinen pesätyyppi), `mark_root`. Pimeä; valo vain pesän tulesta. |
| Kerros 1 (pohja) | y 9–12 | juuren onkalo (R), matala tunneli ontelon pohjalta pilarin sisään | Riivattuja, kivikasabarrikadit, luukasat. **Toteutus T1 (6.12.):** nousu kiertää pilarin ulkopintaan kaiverrettua puoliavointa hyllyuraa (2 kierrosta, nousu 16 m/kierros), josta kerroskammiot avautuvat ovi-aukoin; ei sisäkuilua eikä romahtanutta kohtaa (ks. decisions.md 6.12. ilta). |
| Kerros 2 | y 15–19 (N) | sisäkammio + ikkuna-aukot ulkohyllylle | Puoliksi selväjärkiset (N:n `killed_lucid`), **piilotettu kätkö** luonnon onkalossa, pääsy ahtaasta ryömintäraosta (6.12. muutos: ei aarrehuonetta, koska käyttäjä valitsi luolaan yhden aarrehuoneen, kivikansan holvin; decisions.md 6.12.). Riivattuja yksittäin. |
| Kerros 3 | y 23–27 (O) | Laskuria seinä (O) | Laskija, `mark_mid`, **lepopaikka** (selväjärkisten alue: ensimmäinen turvallinen tallennus tornissa). |
| Kerros 4 | y 31–35 (Q) | portaat huipulle | Portaiden vartija ja koe (versio 1:n ehdot). |
| Huippu | y 39–45 (P) | pilarin laki ontelon katon alla (avoin hylly) | Kuiskaaja, `mark_top`, `stone_bed`; merkki osoittaa ylös ja ulos. Yksisuuntainen liuku tai pudotus syvään veteen ontelon pohjalle (ei paluukävelyä alas; uinti on jo olemassa). |

Tilat: N, O, P siirretään tornin kerroksiin; uusille kerroksille (1, 4) omat tilat. Kulkijoiden ja merkkien koordinaatit lasketaan tornin datasta, ei kovakoodata.

## 6. Hulluus järjestelmänä (yleinen, data ohjaa; vain kirotuille nyt)
- **Kohtaukset** (`monsters.json` `madness`: `{interval, chance, kinds}`), kesto ja painot datassa:
  - `frenzy`: ryntää satunnaiseen suuntaan ja lyö lähintä olentoa, **myös omaa lajiaan** (oma vahinko sallittu kohtauksen ajan).
  - `freeze`: pysähtyy mutisemaan 2–4 s; aistit heikkenevät (hiiviskelyn ikkuna, väijytysisku ×4 toimii).
  - `wail`: huutaa; lähellä olevat riivatut heräävät valppaiksi (ei vielä hyökkää). Tekstitys `Events.message` -> BandLabel harvoin (versio 1:n huudahdukset).
- **Yllyttäminen:** heitetty kivi tai pelaajan ohi juokseminen kohtauksessa olevan vierestä voi kääntää riivatun toiseen (kitka-ärsyke, olemassa oleva `Enemy`-ärsykejärjestelmä).
- **Väri:** riivattu, joka näkee pelaajan ensimmäistä kertaa, epäröi 1–2 s (tunnistaa värin; versio 1:n "Not my colour"). Kerran per yksilö, jotta ei muutu hyväksikäytettäväksi.
- **Selkeysaste kerroksittain:** `temper` (hostile/territorial/passive) ja kohtausten todennäköisyys pienenevät ylöspäin; data kulkijoissa.
- Testi: `tests/fast/test_madness.gd` (kohtauksen valinta siemenellä, oma vahinko vain frenzyssä, epäröinti kerran, freeze heikentää aisteja).

## 7. Tekninen toteutus
- **Kiven kaiverrus kallion sisään (uusi SDF-ominaisuus):** `core/cave_sdf.gd` täyttää nyt `solids`-kalliot ilmatilan **jälkeen** (`d = -smin(-d, sd)`), joten pilarin sisään ei voi kaivertaa käytäviä nykyisillä `tube`/`hall`-primitiiveillä. Lisätään myöhäinen kaiverrus (`bores`: putket ja salit, jotka vähennetään kallioista; sama muoto kuin `tubes`/`halls`, käsitellään solidien ja laattojen jälkeen). Testit `test_cave_mesh`, `test_cave_islands` (audit) vain tälle muutokselle.
- **Pilari:** yksi leveä pystykapseli (`solid`, pillar-sääntö sr.y >= 1,8 x leveys) tai pinottu kapselisarja, jonka kohina tekee pinnasta epäsäännöllisen; ulkohyllyt pieninä vaakasoikioina pilarin kylkeen (kalliouloke = oikea lattia), ikkuna-aukot lyhyinä bore-putkina ulkopintaan.
- **Kerrokset ja nousu:** kerrokset bore-saleina, nousut bore-putkina (kierre tai siksak pilarin sisällä), kaltevuus alle navigointiluokkien `slope`-rajan (`NAV_CLASSES`); jyrkimmät kohdat pinottuina kiviaskelmina (`stepping_stones`-tyyppiset matalat soikiot tai olemassa olevat 24 kytkemätöntä kivimallia `assets/props_meshy/`, ks. CLAUDE.md B:n tehtävät (2)). Kirottujen muokkaukset rekvisiittana (`props.json`: kivikasat, luut, raapustukset), ei uusia malleja.
- **Tilat:** `spaces.json`-tilat sidotaan SDF-saleihin (`H5` = `c.c.halls`); bore-salit lisätään samaan luetteloon tai tilalle annetaan kiinteä keskipiste ja säde (`hall_override`), jotta kerrokset ovat tiloja.
- **Geometria (`gen_regions.js` r5):** poista keskikuilu, spiraalit, keskikehä ja yläsali; lisää ontelo, pilari ja bore-kerrokset; säilytä sisääntulo, siirtymä `from_r3`, alakehän kammiot ja niiden `wind`-käytävät (satunnaislukujen kulutus säilytettävä, jotta r6 ei siirry; ks. r6:n `rnd()`-kommentti). Ajon jälkeen `bake_sites.gd`.
- **Pesä:** n2 sosiaaliseen pesätyyppiin (`sprawl` tai `adit`) tornin juurelle; `test_dens` vihreäksi.
- **Valo (perusteltu):** juuri pimeä; selväjärkisten kerroksissa pieniä hiilloksia kivisyvennyksissä (he pitävät tulta), ikkuna-aukoista ontelon heikko kajo, huipulla katon raosta valojuova (vihje "ylös ja ulos"). Kristallivalot pois tai enintään 1.
- **Ääni:** perheääni `voices.families.cursed` (mutina, nauru, kuiskaus; `tools/audio/synth_sfx.py` + pakettien käyttämättömät), ontelon kaiku tunnelmaan.
- **Malli (valinnainen, viimeisenä):** kirottujen erottuvuus pimeässä: sävy + hehkuvat silmät tai käyttäjältä uusi malli; ei ennen pelitestiä.

## 8. Vaiheet (kukin pelattava lopussa)
| # | Työ | Testit ja tarkistus |
|---|---|---|
| T0 | Myöhäinen kaiverrus (`bores`) SDF:ään + pieni koepilari testimaailmassa | `test_cave_mesh`, kuva koepilarista |
| T1 | Ontelo + kalliopilari (kerrokset, sisänousut, ulkohyllyt, ikkuna-aukot), tilat, navigointi | `test_cursed_tower` (päivitetty: jokainen kerros saavutettavissa), `room_reach r5`, kuvat jokaisesta kerroksesta pelaajan kulmasta (`space_shots`), proppitarkistus r5 |
| T2 | Asukkaat kerroksittain, pesä, versio 1:n tarina ja merkit kerroksiin, lepopaikka | `test_dens`, `test_dialogue`, `test_cursed_tower` |
| T3 | Hulluus-järjestelmä | `test_madness` (uusi), `fast` |
| T4 | Piilotettu kätkö kerrokseen 2 (ryömintärako; ei aarrehuonetta, ks. kerros 2), yksisuuntainen paluu huipulta | `test_cursed_tower`, kuvat |
| T5 | Valo, ääni, tunnelma | kuvat; ääniä ei voi kuunnella |
| T6 | Läpipeluumittari r3 -> r5 -> huippu (`debug/runs/playthrough_run.tscn` sivuhaara), fps (`debug/runs/fps_probe.tscn`), rakennusaika (`SLICE_LOG=1`), dokumentit (CLAUDE.md, status, decisions), koko sarja testikopiossa, vienti | `node tools/run_tests.js all` kerran |

## 9. Riskit
- Bore-kaiverrus voi tehdä ohuita seiniä tai irrallisia kalliosaaria (verkon reiät, `test_cave_islands`): pidä seinämäpaksuus vähintään 2 m, tarkista kuvista ulko- ja sisäpuolelta.
- Navigointi jyrkissä sisänousuissa ja pinotuissa askelmissa: mitataan T1:ssä ennen sisältöä (`room_reach`, `nav_probe2`).
- Rakennusaika ja verkon koko: korkea ontelo kasvattaa SDF-aluetta (`bounds ymax`); mittaus `SLICE_LOG=1`.
- Mittakaava: pilarin pitää näyttää tornilta eikä tavalliselta tukipilarilta (korkeus/leveys noin 4:1, juurelta näkyy laki); kuvat juurelta ja sisääntulosta.
- Keskeneräinen työpuu 6.12. (aarrehuoneiden poisto, `world/region.gd`, `gen_regions.js`): aloita vasta, kun se on commitoitu, ettei muutokset sekoitu.

## 10. Käyttäjän päätökset (6.12.2026)
1. Ei rakennettua kivitornia: kirotut eivät pystyisi rakentamaan sellaista. Torni on luonnon kalliota, jota kirotut ovat vain karkeasti muokanneet.
2. Alue pysyy vapaaehtoisena sivupolkuna.

