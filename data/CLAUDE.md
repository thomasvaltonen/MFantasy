# data/CLAUDE.md – sisällön säännöt

Tämä tiedosto latautuu, kun työskentelet `data/`-kansiossa. Tänne kirjataan sisältöön liittyvät sijoitussäännöt. Agentti keksii kaiken sisällön itse näiden reunaehtojen mukaan. Tavoite pelissä: yllätys tuntuu jälkikäteen reilulta.

**Avoimuus (käyttäjä 10.12.2026):** käyttäjä haluaa täyden tiedon; kerro uusi ja muuttuva sisältö hänelle nimeltä (ks. CLAUDE.md kohta 1).

## Yleiset säännöt
- Kaikki sisältö on dataa; koodissa ei ole taitojen, evoluutioiden, vihollisten, esineiden, alueiden, hahmojen tai repliikkien nimiä. Tasapainoluvut ovat `balance.json`:ssa.
- Data validoidaan latauksessa (`autoload/data_db.gd`). Aja import ja testit jokaisen datamuutoksen jälkeen, ja bottiajo (`debug/runs/bot_run.tscn`, `debug/runs/eco_run.tscn`) tasapainomuutosten jälkeen.
- Ehtokieli (`core/conditions.gd`), esim. `{"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}`. Tuetut: `all`, `any`, `not`, lähteet `stat`/`skill`/`counter` ja vertailut (esim. `gte`). Sama kieli ohjaa evoluutioita, taitojen avautumista, lukittuja siirtymiä ja (tulevaisuudessa) dialogin ehtoja ja seurauksia.
- `lore.md` on agentin taustatarina ja ympäristökerronnan lähde (käyttäjä ei lue sitä). Pidä se johdonmukaisena maailman historian, ryhmittymien tavoitteiden ja ympäristökerronnan kanssa.

## Aihekohtaiset säännöt (lue ennen muutosta)

Yksityiskohtaiset sijoitus- ja suunnittelusäännöt ovat kansiossa `docs/content/`. Lue aiheen tiedosto ennen kuin muutat sen dataa; säännöt ovat yhtä sitovia kuin tämän tiedoston.

- **Evoluutiot, taidot ja tasapainotus** (`docs/content/eteneminen.md`): `evolutions.json`, `skills.json`, `balance.json`, evoluutioiden ulkoasu.
- **Maailma: lajit, ryhmittymät, alueet, tilat, valo ja ulkoalue** (`docs/content/maailma.md`): `ecology.json`, `factions.json`, `organization.json`, `regions.json`/`tools/gen_regions.js`, `spaces.json`, valot, `outdoor`, avainesineet ja arkut.
- **Pesät, aarrehuoneet ja harvinaisuus** (`docs/content/pesat.md`): pesät (`nests`, `nest_style`), `treasure_rooms`, pesien johtajat, vahvojen lajien harvinaisuus.
- **Tyyli, saumat ja sijoittelu** (`docs/content/rakentaminen.md`): rakennelmat, maamerkit, `rooms.json`, `cave.look`, minkä tahansa kohteen sijoittelu lattialle.
- **Läsnäolo, taistelun hinta ja kommunikointi** (`docs/content/olennot.md`): `presence.json`, `survival.json`, lajin `communicates`-lippu.
- **Tarina, dialogi ja äänet** (`docs/content/tarina_ja_aanet.md`): `dialogue.json`, `lore.md`:n juoni, uudet äänet ja `audio.json`.

## Nimet (22.11.2026)
- Lajeilla ja olennoilla ei ole roolinimiä eikä pelimäisiä nimiä (tyyppiä "vartija", "ensimmäinen ...", "päällikkö" pelkkänä asemana). Nimen pitää kuulostaa siltä, mitä olento on maailmassa (laji, ruumiinrakenne, tunnusomainen piirre). Tarkista nimi tällä säännöllä jokaisen uuden lajin ja jokaisen nimenmuutoksen yhteydessä.
