# Tyyliopas (visuaaliset säännöt)

Päätös 17.11.2026: tyylitelty ja yhtenäinen. Tavoite on, että luola, rakennelmat, pesät, esineet, hahmot ja ulkomaailma näyttävät kuuluvan samaan maailmaan. Tunnelma on pimeä ja synkkä, ja se tehdään valaistuksella, ei realistisilla tekstuureilla. Tämä tiedosto sisältää vain visuaaliset säännöt, ei pelisisältöä.

## Väripaletti
Paletti pohjautuu nykyisiin tyyliteltyihin paketteihin (hahmot, kasvillisuus, kylärakennukset), koska ne ovat valtaosa assetteista. Albedo-arvot ovat kohtuullisen vaaleita, koska pimeys syntyy valaistuksesta (heikko oma valo, harvat valonlähteet), ei tummista väreistä; liian tumma albedo tekee luolasta lukukelvottoman.

| Käyttö | Sävy | RGB (0–1) |
|---|---|---|
| Kivi, lattia (lämmin harmaanruskea) | pohja | 0.46, 0.39, 0.33 |
| Kivi, seinä (hieman kylmempi) | pohja | 0.38, 0.35, 0.36 |
| Kivi, katto (tumma, kylmä) | pohja | 0.22, 0.22, 0.28 |
| Kivi, vaalea laikku / reunavalo | korostus | 0.70, 0.62, 0.52 |
| Puu | pohja | 0.30, 0.20, 0.12 |
| Metalli (himmeä, tumma) | pohja | 0.26, 0.27, 0.30 |
| Kasvillisuus, ruoho | pohja | 0.32, 0.45, 0.18 |
| Hiekka | pohja | 0.62, 0.52, 0.34 |
| Nahka, kangas | pohja | 0.36, 0.26, 0.17 |
| Lämmin valo (tuli, soihtu) | korostus | 1.00, 0.60, 0.25 |
| Kylmä hehku (harvoin: kristallit, sienet) | korostus | 0.45, 0.70, 1.00 |
| Vaara (veri, varoitus) | korostus | 0.70, 0.12, 0.08 |
| Aarre (kulta) | korostus | 0.95, 0.78, 0.38 |

Alueen oma geologia näkyy sävyn, kuvion mittakaavan ja muotojen erona (`theme.geology`: kolme kiven sävyä ja kuvion koko), ei eri tekstuurikirjastona.

## Materiaalikieli
- Tasaiset pinnat ja pehmeät väriliukumat. Ei fotorealistisia tekstuureja eikä kuvapohjaisia kivikuvioita.
- Pintojen yksityiskohta tulee proseduraalisesta, käsinmaalatun näköisestä kuviosta: leveät pehmeät laikut, harvat tummat halkeamat, kevyt kerroksellisuus. Kuvio on matalakontrastinen ja luettava etäältä.
- Kaltevuus ratkaisee materiaalin: lattia (lämmin, hieman vaaleampi), seinä (kylmempi, vaakaraidoin), katto (tumma, kylmä).
- Roughness korkea (0,85–1,0), metallisuus 0, paitsi metalliesineissä.
- Ristiriitaiset assetit väritetään tai teksturoidaan uudelleen palettiin (tint, kylläisyys, roughness) tai jätetään pois.

## Muotokieli
- Selkeät, hieman liioitellut muodot ja luettavat siluetit: isot muodot ensin, pieni kohina vain pintaan.
- Luolan kohina on pehmeää ja matalataajuista (vähän rakeisuutta). Mittakaava ja vertikaalisuus säilyvät.
- Rakennelmat ovat osa luolan muotoa: sortuneita seiniä, kallion läpi kulkevia pylväitä, raunioita. Ei siististi laatikoiksi kaiverrettuja tiloja.

## Saumat
- Jokaisen rakennelman, pesän, maamerkin ja ison esineen ympärille sijoitetaan siirtymävyöhyke: irtokiviä, soraa, roskaa, sammalta tai lajille ominaista materiaalia. Kosketuskohta tummuu (kosketusvarjo).
- Rakennetut osat saavat olla osittain kallion sisässä. Mikään ei saa näyttää asetetulta luolan päälle.
- Saman alkuperän rakennelmat näyttävät samalta ja sijaitsevat samantyyppisissä paikoissa (alkuperä kirjataan `data/lore.md`:hen).

## Valaistus
- Pimeä oletus. Lämpimät valonlähteet (tulet, soihdut) ovat pääasia; kylmiä hehkuja harvoin.
- Sumu antaa syvyyttä (kylmä, tumma sävy alueen paletista), ja kosketusvarjot (SSAO) pitävät esineet kiinni maassa.
- Valon pitää kertoa jotain: pesien tulet, aarrehuoneiden soihdut, harvat korostukset.

## Käyttöliittymä (noir, 22.11.2026)
Mittapuu: `docs/plans/ui/reference/ui_v3b_tausta.html`, variaatio B. Synkkä ja hillitty PC-roolipelin tuntu; ei mobiilipelin napteja. Toteutus: `ui/noir.gd` (paletti, fontit, koot), `tools/ui/compose_noir.py` (tekstuurit) ja `tools/ui/gen_ui_theme_noir.gd` (teema `ui/theme_noir.tres`). Pysyvät periaatteet:
- **Ei nappeja valikoissa.** Valikot ovat tekstirivejä (Cinzel, versaali, väljä välistys). Valittu tai fokusoitu rivi: vaalea teksti, vaakasuuntainen hiillosliukuma ja ohut viiva ylä- ja alapuolella. Hiiri ja ohjain näyttävät valinnan samalla tavalla (hiiren päälle meno siirtää fokuksen).
- **Terävät, viistetyt kulmat**, ei pyöristyksiä. Kehys vain päänäkymillä: 1 px pronssiviiva (#5a4630), tumma sisus (#120e0a -> #0a0806), ylhäällä keskellä ohut hiillosviiva. Viisteet: paneeli 12 px, kortti 10 px (vain yläkulmat), taitoruutu 6 px.
- **Väri vain merkityksellä.** Hiillosoranssi (#c8682e) vain valinnassa, fokuksessa ja tasoluvussa; tumma korostus #7a3a16. Napeissa ja valikkoriveillä ei erivärejä. Teksti #cfc2a6, himmeä #7a6d59, himmein #4f4536.
- **Hillitty informaatio.** Ohuet palkit (noin 9 px, 1 px kehys, tumma ura), pieni teksti, hehkuja vain valinnassa. Palkin tunniste vasemmalla omassa värissään (HP #c9594a, MP #5a9a96, XP #c89a4a), arvo oikealla ("92 / 100").
- **Tekstien erottaminen:** kahta tekstiä ei koskaan erotella pelkällä pallo-, piste- tai viivamerkillä ("ABC · BCS"). Jokaisella tekstillä on oma tilansa: omat tekstikentät riveinä tai sarakkeina (nimi vasemmalla, lisätieto oikealla), rivittyvä rivi tekstejä isolla välillä (`UiStyle.parts_row`) tai painikkeessa vasen ja oikea teksti erikseen (`UiStyle.split_button`). Pelkkä koristerivi (viiva ja salmiakki) otsikon alla ei ole tekstierotin.
- **Fontit:** Cinzel (otsikot, valikkorivit, tunnisteet) ja EB Garamond (leipäteksti, tasalevyiset numerot); koot `Noir.F_*`.
- **Valintaruudut** (esim. tason nousu): kortit ylhäältä kehystettyjä ja alas häivyteviä; valitun kortin kehys hiillosvärillä.
- **Valikkojen tausta** (aloitus, tauko, kuolema): lähes musta, hyvin hento laikukas kohina (matala taajuus) ja lämmin kajo alakulmasta; pehmeä yksityiskohta, ei saa erottua häiritsevästi.
- Ohjaimen fokus säilytetään kaikissa näkymissä; avautumisanimaatiot lyhyitä (0,18 s) ja hillittyjä.
Tila 22.11.: kaikki näkymät (HUD, tauko, aloitus, asetukset, Tekijät, hahmovalikko, evoluutio, loot, kartta, kuolema, ilmoitukset, F8, intron tekstit) käyttävät tätä; Kenney-pohjainen teema poistettu.

### Tekstin alkukirjain (F8 22.11.)
Mikään omana tietonaan näkyvä teksti (tunniste, tila, ajankohta, välilehti, rivin nimi) ei saa alkaa pienellä alkukirjaimella: "Taitopisteet 4", "Yö", "Katto (kokemus kertyy)". Pieni alkukirjain sallitaan vain lauseen keskellä. Koskee kaikkea UI:ta, myös koodista muodostettuja tekstejä (`"Taso %d"`, ajankohta, tila). Tunnisteiden (HP, Nälkä) pitää mahtua omalle paikalleen: leveys mitoitetaan pisimmän tunnisteen mukaan.

## Luolan rakennettu ympäristö: vain kivi (22.11.2026, käyttäjän linja)
- Luolassa rakennuksissa ja rakennetussa rekvisiitassa käytetään vain kivitiiltä ja mukulakiveä: dwarf castle -tyyli (massiivinen, kulmikas, veistetty kivi, kaiverrukset, raskaat kaaret ja pylväät). Ei puuta. Koskee luolaa; ulkomaailman kylä ei kuulu tähän.
- Toteutus 23.11.: aarrehuoneet ovat kivitiiltä (`rooms.json`: vain `brick`- ja `cave`-tyylit), leirirekvisiitasta poistettu puiset mallit (tynnyrit, laatikot, ämpäri, lankut, puutavara, työpöytä): `camp_goods` = pullot ja kiviaines, `camp_work` = alasin ja tulisija.
- Poikkeukset perusteluineen: nahkasuoja/olkipatja ovat olentojen omia tekeleitä, eivät rakennettua (`branch`/`pole`: ks. kivikitti kokonaisuutena alla). Aseet ja työkalut (`weapon`, `camp_tool`) ovat metallia, puukahvat sallittu.

## Luolan rakennettu ympäristö: vain kivi (25.11.2026)
Luolassa rakennetaan vain kivitiilestä ja mukulakivestä (dwarf castle -tyyli: massiivinen, veistetty kivi, raskaat kaaret ja pylväät). Ei puisia rakenteita tai rekvisiittaa luolassa; ulkomaailman kylä ei kuulu tähän. Rekvisiittaroolit `branch`, `pole` ja `camp_work` käyttävät kivimalleja (`data/props.json`).

**Kivikitti kokonaisuutena (5.12.2026, käyttäjän linja).** Kääpiökivikitti (`assets/props_meshy/dwarf_*.glb`, 24 mallia) käytetään vain kokonaisuuksina, ei yksittäisinä rekvisiittoina ympäri peliä: raunioportti (`world/transition.gd` `RUIN_GATE`, siirtymä r2 <-> r4 molemmin puolin), kivikansan sali portin takana r4:ssä (`world/landmark.gd` `HALL_PARTS`, maamerkki `dwarf_hall`) r1:n pieni rauniosali (`RUIN_PARTS`, kitin ennakkovihje) ja kivikansan holvi salin takana (6.12.2026, luolan ainoa aarrehuone, `world/ruin_vault.gd`; kiviarkku kuuluu holviin). Yleiset roolit eivät käytä kittiä: `branch` = luukasat, `pole` = pystyyn nostettu kivi, `camp_goods` = säkit, pussit ja kallo, `camp_work` = litteä kivi, arkut = alkuperäiset metallivanteiset arkut (kannettava säiliö, ei rakennettu; holvin arkku on kitin kiviarkku), `sarcophagus` = hautausmaan arkku. Ulkoalueen pystykivet ja istuinkivet ovat venytettyjä luonnonkiviä (`outdoor_assets.json` `stretch`). Uusi kittisarja otetaan käyttöön samalla periaatteella: yksi paikka, jossa sarja muodostaa kokonaisuuden.

