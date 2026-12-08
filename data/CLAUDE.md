# data/CLAUDE.md – sisällön säännöt

Tämä tiedosto latautuu, kun työskentelet `data/`-kansiossa. Käyttäjä ei avaa tätä kansiota, joten tänne saa kirjata sisältöön liittyviä sijoitussääntöjä. Agentti keksii kaiken sisällön itse näiden reunaehtojen mukaan. Tavoite: pelaaja yllättyy, mutta jälkikäteen yllätys tuntuu reilulta.

**Spoilerisääntö:** älä kerro sisältöä käyttäjälle chatissa, commit-viesteissä, README:ssä, CLAUDE.md:ssä tai docs/core/decisions.md:ssä. Raportoi vain järjestelmätasolla ja lukumäärinä.

## Yleiset säännöt
- Kaikki sisältö on dataa; koodissa ei ole taitojen, evoluutioiden, vihollisten, esineiden, alueiden, hahmojen tai repliikkien nimiä. Tasapainoluvut ovat `balance.json`:ssa.
- Data validoidaan latauksessa (`autoload/data_db.gd`). Aja import ja testit jokaisen datamuutoksen jälkeen, ja bottiajo (`debug/bot_run.tscn`, `debug/eco_run.tscn`) tasapainomuutosten jälkeen.
- Ehtokieli (`core/conditions.gd`), esim. `{"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}`. Tuetut: `all`, `any`, `not`, lähteet `stat`/`skill`/`counter` ja vertailut (esim. `gte`). Sama kieli ohjaa evoluutioita, taitojen avautumista, lukittuja siirtymiä ja (tulevaisuudessa) dialogin ehtoja ja seurauksia.
- `lore.md` on agentin taustatarina ja ympäristökerronnan lähde (käyttäjä ei lue sitä). Pidä se johdonmukaisena maailman historian, ryhmittymien tavoitteiden ja ympäristökerronnan kanssa.

## Evoluutiopuu
- Lähtömuoto on heikko goblin. Puu on nyt 4 tasoa (0–3) ja 10 muotoa. Alkuperäinen tavoite oli 6–8 muotoa, ja ylitys on hyväksytty, kunnes toisin päätetään (ks. CLAUDE.md Avoimet tehtävät). Joka tasolla 2–4 vaihtoehtoa; vähintään yksi haara koko puussa on piilotettu ja vaatii epätavallisen pelityylin.
- Haarat edustavat selvästi eri arkkityyppejä (lihasvoima, oveluus ja varjot, taika, outo tai mutatoitunut ovat vain esimerkkejä). Älä tee yhtään haaraa ylivoimaisesti parhaaksi; peli on voitettava usealla reitillä.
- **Ulkoasu:** suunnittele evoluutiot saatavilla olevien assettien mukaan. Varhaiset muodot käyttävät samaa riggattua mallia, jonka kokoa, mittasuhteita, väriä, materiaalia ja kiinnitettyjä lisäosia muutetaan; myöhäiset muodot voivat vaihtaa mallia. Jokaisen muodon on näytettävä selvästi erilaiselta. Goblin-teemaa saa venyttää.
- Evoluution data viittaa ulkoasuresurssiin (malli, materiaali, lisäosat, skaala) ja antaa 1–2 lajitaitoa.

## Taidot
- Tavoite noin 30–40 taitoa, joista noin kolmasosa piilotettuja (nyt 38, 4 piilotettua). Jokaisella taidolla on selkeä vaikutus, jonka pelaaja tuntee heti.
- Toistolla avautuvien taitojen ehtojen on oltava sellaisia, että utelias pelaaja voi löytää ne vahingossa. Osa taidoista saa olla outoja tai "huonoja" (esim. vain vahinkoa ottamalla kehittyviä).
- Yhdistyvät taidot: `merge`-kenttä (ehtona esim. kahden taidon taso).

## Viholliset, ryhmittymät ja maailma
- Noin 10–15 lajia (rajana assettien saatavuus) ja 4–6 ryhmittymää. Jokaisella lajilla: kotipaikka, reviiri, ravinto, päivittäinen rutiini, suhde muihin lajeihin sekä `temper` (aggressiivinen / reviiriään puolustava / passiivinen) ja `social`-lippu (`ecology.json`, vain sosiaalisille lajeille toimivat lahjat ja uhkailu).
- Isot ja hitaat viholliset ovat knockback-immuuneja (`knockback_mult`).
- Jokaisella alueella on oma ekosysteemi: vähintään yksi saalistaja, yksi saalislaji ja yksi aluksi aivan liian vahva asia, jota pitää välttää. Jokaisella ryhmittymällä on tavoite, joka tuottaa toimintaa ilman pelaajaa, ja vähintään yksi ristiriita toisen kanssa, johon pelaaja voi puuttua.
- Pieniä salaisuuksia: piilotettuja reittejä, harvinaisia lajeja ja esineitä, jotka avaavat taitoja tai evoluutioehtoja.
- **Seuraajia (jäsenet seuraavat pelaajaa) ei toteuteta**, ellei käyttäjä nimenomaisesti pyydä.

- **Ryhmittymät ja reviirit (6.12.2026):** jokaisella luolan kulkijalla on alueella oman ryhmittymänsä koti (pesä, heimon kammio tai jättiläinen); kulkijan kotipaikka on enintään 2 tilan ja reitin pää enintään 3 tilan päässä kodista; samassa tilassa ei kulje kahden ryhmittymän kulkijoita. Yhden ryhmittymän alue on kokonaan sen reviiriä. Yksinäiset vartijat ja jättiläiset ovat poikkeuksia, samoin reviirien välissä elävät yksinäiset (`between: true` spaces.json:ssa: yksinäiset saaliit, eksyneet, raadonsyöjät; eivät tarvitse ryhmittymän kotia alueella mutta eivät asu vieraan ryhmittymän kodin vieressä; 6.12.2026, docs/plans/ecology/suunnitelma_ekosysteemi.md). Kohtaamisryhmät (partio, metsästyspari, raadonsyöjät) ja pesäluokat ovat `data/organization.json`:ssa. Rinnakkaiselo vain perustellusti (liitto, raja, yhteinen uhka) ja kirjataan dataan kommenttina. Testi: `tests/fast/test_faction_territories.gd`.
- **Johtaja ja seuraajat:** pesän johtaja (`leader`) ja heimon johtaja rohkaisevat lähellä olevia saman joukon jäseniä (eivät pakene), ja johtajan kaatuminen hajottaa lähellä olevat seuraajat hetkeksi pakoon (`ecology.json` awareness `leader_radius`, `leader_rout_s`); mielettömät (`fearless`) eivät reagoi.

## Alueet: gen_regions.js-työnkulku
- `node tools/gen_regions.js` ja sen jälkeen `tools\godot.cmd --headless --path . -s tools/bake_sites.gd` (leipoo lattiakorkeudet) kirjoittavat `data/regions.json`:iin jokaisen alueen luolan (`cave`: `halls`, `tubes`, `pits`, `solids`, `areas`, kohina, rajat), `spawn`-pisteen, valot, maamerkit ja siirtymäkoordinaatit. **Alueiden muoto muutetaan skriptiin, ei käsin JSONiin** (käsin tehdyt muutokset ylikirjoittuvat).
- `cave.areas` = asutusalueet (soikiot), joihin populaatio, esineet ja arkut sijoitetaan; ilman niitä käytetään `halls`-listaa. Jokaisella alueella on vähintään 3 asutusaluetta.
- Jokaisella alueella on oma, selvästi erilainen rakenne. Älä kopioi rakennetta alueelta toiselle.
- Siirtymä (`transitions`): `pos` = umpikujatunnelin pää, `inward` = suunta alueelle päin, `arrive` = saapumispisteen etäisyys sisäänpäin, `to`/`to_id` = kohde ja sen siirtymä, valinnainen `requires` (ehtokieli) ja `blocked` (viesti). `scene` (gen_regions.js `stub(..., scene, side)`): `slump`/`split`/`choke`/`overhang`/`ruin`; kallio muodostaa aukon (`cave.slabs`: kallistetut laatat, `cave.calm`: kohinan vaimennus), käytävä jatkuu ja kääntyy pimeyteen (`corner`, `deep`; pimeään käveleminen siirtää). Ilman `scene`a vanha kapeneva rako. `light`: `far` (päivänvalo mutkan takaa, vain ulos johtavalla). Laatat eivät saa ulottua aukon kohdalle. Ks. decisions.md 5.12. Tunnelin pää (stub) tulee generoimaan aina kammion seinästä.
- Muutoksen jälkeen aja `tests/test_region_layout.gd` ja `tests/test_world_state.gd`; ensimmäinen luolan generointi voi kestää kymmeniä sekunteja.

## Avainesineet ja arkut
- Avainesine on loot-rivi `{"kind": "key", "id": ...}`. Kartta (`id: "map"`) on aloitusalueen käsin sijoitetussa kätkössä (`caches`-rivi, jossa `map: true`; skripti `gen_regions.js`). Löytö asettaa `WorldState.flags["map"]`.
- Arkut ovat säiliöitä (`contents`) ja ne sijoitetaan **vain aarrehuoneisiin** (`treasure_rooms`), ei satunnaisesti. Pesien ja vartijoiden aarteet (kätkö) kuuluvat pesään. Irtoesineet (ruoka, mineraalit) vain tasaisille paikoille (`RegionGen.is_flat`).

## Aarrehuoneet (`treasure_rooms`) ja pesät (`nests`)
- 6.12.2026: luolassa on yksi aarrehuone, kivikansan holvi r4:n rauniosalin takana (`treasure_rooms` tyyli `vault`, `origin`; rakennus ja mekanismit `world/ruin_vault.gd`, tila `WorldState.flags` `vault_r4_*`). `ROOM_PLAN` on tyhjä; vanha rakentaja (`TreasureRoom`, tyylit `brick`/`cave`) säilyy käyttämättömänä. Uutta aarrehuonetta ei lisätä ilman käyttäjää (käyttäjän valinta: yksi holvi).
- `NEST_PLAN`: pesän paikka on salin lattialla (tai ulkoalueen tasaisella maalla), alustan säde 5,5 m; `route` on ruokapaikka (toisen salin keskipiste). Lajin pesätyyli (`nest_style`: camp, web, bones, stones, roost) on `ecology.json`:ssa.
- Pesillä ja huoneilla on oltava tilaa: aja `tests/test_region_layout.gd` ja `tests/test_connectivity.gd` muutosten jälkeen.

## Valaistus ja havainto
- Havainto: `balance.json` -> `world.detection` (`dark_mult`, `lit_mult`, `light_ref`, `sneak_own_light_mult`). Uudet valonlähteet (OmniLight3D) lisätään ryhmään `light_sources`, jotta ne vaikuttavat pelaajan valotasoon.
- Kristalleja (`lights` + `crystal: true`) vain harkittuihin korostuksiin (nyt 2 aluetta). Muu valo: pesien tulet, aarrehuoneiden soihdut, maamerkit. Pelaajan oma valo: `balance.json` -> `world.player_light`.

## Tarina ja dialogi (suunniteltu, ei vielä toteutettu)
- Agentti kirjoittaa juonen, hahmot ja repliikit itse. Juonen runko kirjataan `lore.md`:hen tai omaan tiedostoonsa `data/`-kansioon; repliikit tiedostoon `data/dialogue.json`.
- Jokaisella avainhahmolla on tavoite, joka liittyy hänen ryhmittymänsä tavoitteeseen, ja vähintään yksi valinta, jolla on pysyvä seuraus (maine, suhteet, `WorldState`-liput, mahdollisesti evoluutioehdot). Valinnat 2–3 vaihtoehtoa.
- Juonen paljastukset ovat johdonmukaisia ympäristökerronnan kanssa, ja ympäristö vihjaa niistä etukäteen.
- Repliikit ovat lyhyitä ja sävyltään järjestelmäviestien muodollista tyyliä. Pelaaja on hirviö: hahmojen suhtautuminen riippuu siitä, miltä hän näyttää ja mitä hän on tehnyt. Dialogi reagoi myös sukupolvihistoriaan.
- Pääjuoni ei saa estää vapaata tutkimista eikä sukupolvi-kuolemaa.

## Tasapainotus
- Edistymistä on hidastettu (24.11.2026, käyttäjän linja): ensimmäiseen evoluutioon tarvitaan taso 20 ja noin 2000 XP (`balance.json` `progression`: `xp_base` 23, `xp_growth` 1,15), tasokohtainen statikasvu on 9/19 vanhasta (`stat_level_scale`, taso 20 = vanha taso 10) ja taitopisteitä tulee yksi per taso (`skill_points_num`/`skill_points_den` = 1/1). Evoluutioiden tasokatot ovat 20, 24, 32 ja 40. Ensimmäisen evoluution ajoitus on siis selvästi pidempi kuin aiempi 8–12 min; säädä käyrää `xp_base`/`xp_growth`-arvoilla.
- Kaikki säädöt `balance.json`:iin; tarkista bottiajolla, ettei muutos rikkonut muuta.

## Ulkoalue (`outdoor`)
- Alueen `outdoor`-kenttä (generoi `tools/gen_regions.js`) aktivoi ulkoympäristön: `trees`, `grass`, `sand_y` (alle tämän lattia on hiekkaa), `sun_energy` ja `village` (`center`, `radius`, `houses`). Luolan `cave.outdoor` ja `cave.ground_flat` (tasaiset vyöhykkeet) ohjaavat materiaalia ja maastoa.
- Kylän asukkaiksi sopivat alueen sosiaaliset lajit (`social`) ja ryhmittymän hahmot; lisää asutusalue (`cave.areas`) kylän kohdalle, jotta pesät sijoittuvat sinne. Kylän dialogi kuuluu dialogijärjestelmään.
- Käytä vain assettejä, jotka on kirjattu `assets/CREDITS.md`:hen ja `assets/CREDITS_GAME.md`:hen.

## Harvinaisuus
- **Johtajasääntö (26.11.2026, käyttäjän linja):** pesällä ei ole erillistä johtajaa (`leader`); vartija on johtaja. Erillinen johtaja on poikkeus, jonka saa tehdä vain perustellusta syystä (iso pesä tai muu hyvä syy) ja joka asetetaan erikseen `spaces.json`:iin (nyt: r1:n kuilupesä). Generaattori poistaa johtajan, ellei se ole datassa.
- Vahvat ja erikoiset lajit (ekologian `rank` >= 3,5) ovat yksittäisiä kohtaamisia: pesän `cap` ja `start` enintään 1. Pesän johtaja (`leader`) on paikalla vain todennäköisyydellä `leader_chance` (enintään 0,5; aikaisilla alueilla selvästi pienempi), joten kohtaaminen vaihtelee pelikerroittain.
- Tavalliset lajit (rank <= 3) ovat yleisiä (pesän `cap` 4–6). Uusi vahva laji kirjataan samoilla säännöillä; `tests/test_rarity.gd` tarkistaa ne.

## Pesien suunnittelusäännöt (pesä on kohtaaminen, ei koriste)
- **Jokainen pesätyyppi on kohtaus, joka sopii lajin käytökseen.** Pesän tyyli (`ecology.json` -> `species.<laji>.nest_style`) määrää, miten laji puolustaa kotiaan (`ecology.json` -> `nest_styles`): `ambush` (väijytys: asukkaat piilossa kunnes pelaaja astuu laukaisualueelle), `sleep` (nukkuvat: huomaavat huonosti, hiipimällä pääsee pitkälle), `dormant` (liikkumattomat vartijat, jotka heräävät lähestyttäessä), `alarm` (ensimmäisen huomio hälyttää koko pesän). Uusi laji saa tyylin, joka vastaa sen luonnetta; älä kopioi samaa kohtausta kahdelle lajille.
- **Pesä on oma tila.** Pesä sijaitsee omassa kammiossaan tai huoneessaan (ei avoimessa salissa), tasaisella alustalla (`cave.platforms`) tai omassa huoneessa; aja `gen_regions.js` ja `bake_sites.gd`. Pelaaja tietää astuvansa jonkun kotiin: tilan täyttää lajikohtainen rakennelma ja jäänteet.
- **Ympäristökerronta:** tilasta näkee, kuka siellä asuu ja mitä se tekee (varastot, saaliin jäänteet, kääreet, munat, jäljet). Lisää jokaiselle tyylille `_remains()`-osia (`world/nest.gd`) ja pidä ne lattiassa kiinni (testi `test_nest_parts_sit_on_the_floor_for_every_style`).
- **Reilut yllätykset:** jokaisella väijytyksellä ja heräämisellä on varoitusvihje ennen laukeamista (`warn_radius` > `trigger_radius`; ääni, pöly, tärinä, valon välke), jotta tarkkaavainen pelaaja huomaa sen. Älä lisää yllätystä ilman vihjettä. Vihjeet toistuvat noin 3 s välein varoitusalueella.
- **Reagointi:** hiipimällä pääsee pidemmälle (nukkujat ja valo/ääni), tuhottu pesä pysyy tuhottuna (ei väijytä, ei varoita), ja pelaajan kehittyessä heikommat lajit pakenevat (ekologian `rank`).
- **Harvinaisuus:** vahvat lajit yksittäisinä (ks. Harvinaisuus). Tarkista ekosysteemi bottiajolla (`debug/eco_run.tscn`) jokaisen pesämuutoksen jälkeen.

## Tyyli ja saumat (docs/core/style.md)
- **Siirtymävyöhyke on yleissääntö:** jokaisen rakennelman, pesän, maamerkin ja ison esineen ympärille sijoitetaan irtokiviä, soraa, roskaa, sammalta tai lajille ominaista materiaalia (`world/seams.gd`: `scatter`, `contact_shadow`), ja kosketuskohta tummuu. Uusi rakennelma ilman siirtymävyöhykettä ei ole valmis.
- Rakennetut osat saavat olla osittain kallion sisässä (huoneen perällä sortunut kiviröykkiö, pylväät jatkuvat kattoon). Aarrehuoneet ovat suljettuja palakokoonpanoja pyöristetyn SDF-tyhjän tilan sisällä (`cave.rooms`, reunus 2 m); huoneen sisään ei saa jäädä luolan pintaa (ei kallioröykkiöitä sisällä), ja uusi variaatio lisätään palojen yhdistelmänä `data/rooms.json`:iin.
- Alueen ulkoasu: `cave.look` (väripaletti ja kuvion mittakaava) ottaa käyttöön tyylitellyn luolashaderin (`world/cave_stylized.gdshader`). Aloitusalue on valmis; muille alueille tyyli viedään vasta hyväksynnän jälkeen. Pehmeämpi kohina: `cave.noise` (`amp_small` pieni).
- Jokaisen rakennelmatyypin alkuperä (kuka rakensi ja milloin) kirjataan `lore.md`:hen; saman alkuperän rakennelmat näyttävät samalta ja sijaitsevat samantyyppisissä paikoissa.

## Sijoittelu
- Uusi sijoitettava kohde (esine, pesän osa, rakennelma, maamerkki) merkitään `set_meta("grounded", true)`, jotta sijoittelutesti tarkistaa sen. Käytä `Placement.settle_node` tai `Placement.heights/rest_y/fits` ja korkeusvihjeellistä lattiakyselyä (`floor_near`); älä käytä yhden pisteen korkeutta tai raycastia, älä myöskään ajonaikaisessa sijoittelussa (pudotukset, kasat). Esineet eivät sijoitu pesäalustan reunalle (7,5 m pesästä), koska pinnan meshaus pyöristää jyrkän reunan.

## Läsnäolon syy (data/presence.json)
- Jokaisella viholliselle on syy ja ankkuri; ketään ei lisätä maailmaan ilman niitä. Uusi syy: rivi `reasons` (ankkurityyppi, käytös, Arvioinnin teksti). Uusi pesän ulkopuolinen tapahtuma: rivi `events` (ehto ehtokielellä, `stat`-lähteet pressure, hunger, at_war, ruined; viive ja kesto tunteina) ja syy, jonka ankkuri on olemassa maailmassa (muuten tapahtumaa ei synny). Pidä Arvioinnin tekstit lyhyinä ja järjestelmätasoisina.
- Tarkista bottiajojen syyjakauma (`debug/bot_run.tscn`, `debug/eco_run.tscn`) ja `tests/test_presence.gd` jokaisen muutoksen jälkeen.

## Taistelun hinta ja välttely (data/survival.json)
- Kaikki taistelun hinnan, levon, takaa-ajon sitkeyden ja lajien etujen luvut ovat `survival.json`:issa. Uudelle lajille: sitkeys (`chase.species_tenacity`), mahdollinen etu (`species_advantages`; edut ovat harvinaisia, ja jokaisella edulla on oltava vastakeino ja ennakkovaroitus vähintään 0,8 s). Jokaiselle läsnäolon syylle on oltava rivi `chase.reasons`.
- Ennakkovaroitus (`telegraph_time`) on vähintään 0,55 s tavallisille ja 0,5 s jättiläisille, ja iskun ponnahdus ei saa ylittää pelaajan juoksunopeutta kertaa ennakkovaroitus (`tests/test_survival.gd`). Aluesuunnittelussa jokaisella luolalla on oltava matalia ahtaita käytäviä (säde enintään 1,9 m) ja suojaa antavia seiniä.

## Kommunikointi
- Vain harvat älykkäät, sosiaaliset lajit saavat `communicates: true` (`ecology.json`); kaikki muut ovat käytöstä (hyökkää, väistää, pakenee, jättää rauhaan). Älä lisää dialogia lajille ilman selvää syytä kommunikoida; pomot ja pedot eivät puhu. Lipun saava laji tarvitsee ryhmittymän.

## Äänet
- Uusi ääni: nimeä `<tunnus>_<n>_<lisenssi>.<pääte>`, lisää rivi CREDITS.md:hen (tekijä, ID, lisenssi, ✅/⚠️) ja tarvittaessa tapahtumakytkentä `data/audio.json`:iin. Toistuvalle äänelle vähintään 2 variaatiota.

## Tilat (data/spaces.json)
- Uusi tila täyttää kaikki 8 kerrosta ja saa yhden lauseen kuvauksen; pääpiirre on geometriaa (ei pelkkiä propseja) ja eri kuin muilla alueen tiloilla; sisäänkäynniltä pääpiirteen on näytävä (`tests/test_spaces.gd`); naapuritilat eroavat koon tai sävyn mukaan. Kun generaattoriin lisätään satunnaisuutta, palauta `seed` blokin lopussa, jottei muiden alueiden luolat muutu.

## Pesien sijoittelu (aloitusalue)
- Uusi pesä: lisää `spaces.json` -> `nests` (tila, laji, tyyppi, tila-ase, reitin kohde) ja lajille `habitat` (`ecology.json`); paikan on täytettävä lajin tarpeet (`tests/test_nests_r1.gd`). Pesä ei koskaan ole salin keskellä. Hylätty pesä ei sisällä asukkaita.

## Nimet (22.11.2026)
- Lajeilla ja olennoilla ei ole roolinimiä eikä pelimäisiä nimiä (tyyppiä "vartija", "ensimmäinen ...", "päällikkö" pelkkänä asemana). Nimen pitää kuulostaa siltä, mitä olento on maailmassa (laji, ruumiinrakenne, tunnusomainen piirre). Tarkista nimi tällä säännöllä jokaisen uuden lajin ja jokaisen nimenmuutoksen yhteydessä.
