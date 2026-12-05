# Suunnitelma: hullujen goblinien torni (r5, versio 2)

Tila: suunnitelma 6.12.2026 (käyttäjän pyyntö "make a plan on how to implement the mad goblin tower"), ei toteutettu. Pohja: versio 1 (`docs/suunnitelma_r5.md`, toteutettu 3.12.), tarina `docs/story.md`, heimosuunnitelma `docs/suunnitelma_heimot.md` kohta 8. Versio 1:n hyväksytyt tekstit, puhujat, merkit ja vartijan koe säilyvät; tämä suunnitelma vaihtaa paikan, rakenteen ja hulluuden pelillisyyden.

## 1. Lähtötilanne (versio 1)
- Geometria (`tools/gen_regions.js` r5): SDF-luola, jossa alakehä (y 9), puolikas keskikehä (y 19), yläsali (y 30), keskikuilu ja kaksi spiraaliramppia; 15 tilaa (A–M alakehällä ja sen ulkopuolella, N/O keskitasolla, P yläsali).
- Asukkaat: `cursed_goblin` (riivattu, huudahdukset), `hollow_eyed_goblin` (reviiriä puolustava), `hollow_wraith` (5.12. aave); pesä n2 C:ssä (`ossuary`), 6 kulkijaa, 2 selväjärkistä N:ssä (`kill_counter: killed_lucid`), 3 puhujaa (Laskija O, Portaiden vartija ja Kuiskaaja P).
- Merkit `mark_root`, `mark_mid`, `mark_top`, `stone_bed`.

## 2. Mikä versiossa 1 ei toimi
1. **Ei näytä eikä tunnu tornilta:** pelaaja kulkee kumpuilevia luolaputkia; kerrokset erottuvat vain korkeudesta. Nousu ei ole kokemus.
2. **Huippu on rikki:** yläsalin pohjoinen tasanne (y noin 27) ei ole saavutettavissa; huipun sisältö on puristettu rampin pään tasanteelle (y noin 22).
3. **Hulluus on pelkkä huudahdus:** riivattu käyttäytyy kuin muut aggressiiviset; "arvaamaton" ei näy pelissä eikä anna pelaajalle tilaisuuksia.
4. **Pesä ristiriidassa:** `ossuary` vaatii yksineläjän, asukas on sosiaalinen (`test_dens`, `docs/kysymykset.md` 29).
5. **Kirotut ovat sävytetty goblin:** riittää, mutta erottuu heikosti pimeässä.
6. **Ei syytä tulla:** r5 on r3:n sivuhaara ilman palkintoa (r5:n aarrehuone poistettiin 6.12. keskeneräisessä työssä; TEHTAVAT.md:n esimerkki aarrehuoneesta oli juuri "r5:n toinen kerros").

## 3. Tavoite (pelikokemus)
- Pelaaja astuu korkeaan pystysuoraan luolaonteloon, jonka keskellä seisoo sortuva kivitorni. Torni näkyy kokonaisuutena heti sisääntulosta (tavoite ja mittakaava yhdellä silmäyksellä).
- Nousu on alueen rakenne: jokainen kerros on selvästi oma tilansa, ja hulluus vähenee ylöspäin (juuri: riivatut laumat; keskikerrokset: puoliksi selväjärkiset; huippu: viimeinen selväjärkisten piiri).
- Hulluus on vaara ja tilaisuus: riivatut ovat arvaamattomia, mutta niiden kohtaukset avaavat hiiviskelyn, ohituksen ja yllyttämisen (näytös I kohta f, oveluus opportunismina).
- Huipulla tarinan palkinto (legenda, merkit ylös ja ulos) ja yksi luolan harvinaisista aarrehuoneista toisessa kerroksessa (käyttäjän oma esimerkki).

## 4. Ratkaisu lyhyesti
1. **Rakennettu torni luolaontelossa.** Kings Temple -kitin Modular Temple (`assets/_source/could_use/kings_temple_kit_owner/`, 213 osaa: kaarevat lattiat, tornin parvekkeet, siltarampit, isot pylväät, sortuneet lattiapalat, rauniot, liput, matot, maljakot, mekanismiosat) käytetään **yhtenä kokonaisuutena tässä yhdessä paikassa** (sääntö: kitit kokonaisuuksina, `docs/style.md`). Perustelu paikalle (sääntö "sopii luontevasti"): muinainen temppelitorni on vanhempi kuin kirotut; heitetyt hakeutuivat sen suojaan, ja hulluus näkyy sen pinnassa (raapustukset, luukasat, barrikadit, revityt liput). Kirottujen rakentajia ei nimetä (kirouksen alkuperä pysyy auki).
2. **SDF-luola vain ontelona ja juurena.** Alakehän ulkopuoliset kammiot (A–M) jäävät juureksi; keskikuilu, spiraalit, keskikehä ja yläsali korvataan yhdellä korkealla ontelolla (säde noin 24 m, korkeus noin 50 m), jonka pohjalla torni seisoo.
3. **Hulluus järjestelmänä** `Enemy`-tilakoneessa, data `monsters.json`/`survival.json` (luku 6).
4. **Versio 1:n tarina siirretään kerroksiin** (puhujat, merkit, vartijan koe ennallaan).

## 5. Rakenne
| Taso | Korkeus (arvio) | Tila | Asukkaat ja sisältö |
|---|---|---|---|
| Juuri | y 9 | A–M (nykyiset) + ontelon pohja tornin ympärillä | Riivatut laumoina, pesä tornin juurella (sosiaalinen pesätyyppi), `mark_root`. Pimeä; valo vain pesän tulesta. |
| Kerros 1 (pohja) | y 10–14 | tornin sisäpiha, sortunut ovi | Riivattuja, barrikadit, luukasat. Ensimmäinen ramppi ylös; yksi sortunut lattia pakottaa kiertämään ulkoparveketta. |
| Kerros 2 | y 18–20 | kaareva lattia + parvekekehä | Puoliksi selväjärkiset (N:n `killed_lucid`), **piilotettu aarrehuone** (rooms.json `security`: vartija + avausehto; pääsy vain sortuneen lattian alta ryömimällä tai mekanismilla). Riivattuja yksittäin. |
| Kerros 3 | y 26–28 | Laskuria seinä (O) | Laskija, `mark_mid`, **lepopaikka** (selväjärkisten alue: ensimmäinen turvallinen tallennus tornissa). |
| Kerros 4 | y 34–36 | portaat huipulle | Portaiden vartija ja koe (versio 1:n ehdot). |
| Huippu | y 42–44 | avoin parveke ontelon katon alla | Kuiskaaja, `mark_top`, `stone_bed`; merkki osoittaa ylös ja ulos. Yksisuuntainen pudotus/liuku takaisin juurelle (ei paluukävelyä alas). |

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
- **Kitin tuonti:** obj -> glb Blenderillä (`tools/blender_process.py`), **kitin oma mittakaava säilytetään** (ei 1 m normalisointia; modulaarinen ruudukko mitataan ensin). Tuodut `assets/props_meshy/temple_*.glb`; lähteet `could_use/` -> `used/`; CREDITS.md (lue kitin lisenssi; omistajan paketti, hyväksytty). Esikatselu `debug/tower_preview.tscn`.
- **Torni datana:** `data/tower.json` (kerrokset: korkeus, kaaren lohkot, sortuneet kohdat, rampit, parvekkeet, proppien paikat) ja kokoaja `world/mad_tower.gd` (malli `world/ruin_vault.gd`: osien lista, yksi solmu, tila WorldState-lipuissa). Toistuvat osat MultiMeshinä, törmäykset StaticBody-kerros 1, jolloin `Region._bake_navigation` jäsentää ne (PARSED_GEOMETRY_STATIC_COLLIDERS).
- **Rampit ja navigointi:** rampin kaltevuus alle luokkien `slope`-rajan (tarkista `NAV_CLASSES`); kerroksen reunoille kaiteet (kitin railing) myös törmäyksinä, ettei olento putoa. Tarkistus `debug/room_reach.tscn`, `debug/nav_probe2.tscn`.
- **Tilat rakennetussa paikassa:** `spaces.json`-tilat sidotaan nyt SDF-saleihin (`H5` = `c.c.halls`). Lisää tilalle mahdollisuus kiinteään keskipisteeseen ja säteeseen (`hall_override`), jotta tornin kerrokset ovat tiloja.
- **Geometria (`gen_regions.js` r5):** poista keskikuilu, spiraalit, keskikehä ja yläsali; lisää ontelo; säilytä sisääntulo, siirtymä `from_r3`, alakehän kammiot ja niiden `wind`-käytävät (satunnaislukujen kulutus säilytettävä, jotta r6 ei siirry; ks. r6:n `rnd()`-kommentti). Ajon jälkeen `bake_sites.gd`.
- **Pesä:** n2 sosiaaliseen pesätyyppiin (`sprawl` tai `adit`) tornin juurelle; `test_dens` vihreäksi.
- **Valo (perusteltu):** juuri pimeä; selväjärkisten kerroksissa hiilloksia (he pitävät tulta), huipulla ontelon katon raosta heikko kajo (vihje "ylös ja ulos"). Kristallivalot pois tai enintään 1.
- **Ääni:** perheääni `voices.families.cursed` (mutina, nauru, kuiskaus; `tools/synth_sfx.py` + pakettien käyttämättömät), ontelon kaiku tunnelmaan.
- **Malli (valinnainen, viimeisenä):** kirottujen erottuvuus pimeässä: sävy + hehkuvat silmät tai käyttäjältä uusi malli; ei ennen pelitestiä.

## 8. Vaiheet (kukin pelattava lopussa)
| # | Työ | Testit ja tarkistus |
|---|---|---|
| T0 | Kitin tuonti, mittaus, esikatselu, CREDITS | kuvat esikatselusta; `audit_assets.py --check` |
| T1 | Ontelo + torni (kerrokset, rampit, parvekkeet, sortumat), tilat, navigointi | `test_cursed_tower` (päivitetty: jokainen kerros saavutettavissa), `room_reach r5`, kuvat jokaisesta kerroksesta pelaajan kulmasta (`space_shots`), proppitarkistus r5 |
| T2 | Asukkaat kerroksittain, pesä, versio 1:n tarina ja merkit kerroksiin, lepopaikka | `test_dens`, `test_dialogue`, `test_cursed_tower` |
| T3 | Hulluus-järjestelmä | `test_madness` (uusi), `fast` |
| T4 | Aarrehuone kerrokseen 2 (lukitus/vartija), yksisuuntainen paluu huipulta | `test_cursed_tower`, kuvat |
| T5 | Valo, ääni, tunnelma | kuvat; ääniä ei voi kuunnella |
| T6 | Läpipeluumittari r3 -> r5 -> huippu (`debug/playthrough_run.tscn` sivuhaara), fps (`debug/fps_probe.tscn`), rakennusaika (`SLICE_LOG=1`), dokumentit (CLAUDE.md, status, decisions), koko sarja testikopiossa, vienti | `node tools/run_tests.js all` kerran |

## 9. Riskit
- Kitin osien törmäys ja navigointiverkko (kaarevat lattiat, rampit): mitataan T1:ssä ennen sisältöä.
- Suorituskyky: noin 150–250 osaa; MultiMesh + piirtoraja, mittaus T6.
- Kahden muinaisen kitin tyylit (r4:n kivikansan kitti ja tämä): vertailukuvat T0:ssa; tarvittaessa yhteinen sävytys (`TINT`).
- Keskeneräinen työpuu 6.12. (aarrehuoneiden poisto, `world/region.gd`, `gen_regions.js`): aloita vasta, kun se on commitoitu, ettei muutokset sekoitu.

## 10. Kysymykset käyttäjälle (spoilerittomat)
1. Rakennettu kivitorni ison luolaontelon sisällä (suositus) vai luonnon kalliosta muotoutunut torni?
2. Pysyykö alue vapaaehtoisena sivupolkuna (suositus) vai tuleeko siitä pakollinen osa reittiä?
Oletukset, jos vastausta ei tule: 1 = rakennettu, 2 = vapaaehtoinen.
