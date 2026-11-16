# Assettien lähteet ja lisenssit

**Linja (17.11.2026):** kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta jokaisen assetin lisenssi kirjataan tähän, jotta tiedetään, mitkä pitää vaihtaa ennen julkista tai kaupallista julkaisua (ilmainen Steam-julkaisu harkinnassa).

Luokitus: ✅ sallii kaupallisen käytön / ⚠️ vain ei-kaupallinen tai epäselvä / ❓ lähde tuntematon (lisenssiä ei voi vahvistaa; älä oleta). Luokitus perustuu pakettien mukana tuleviin lisenssitiedostoihin tai alla mainittuun lähteeseen, ei arvauksiin.

## Yhteenveto
Riviä: ✅ 9 · ⚠️ 1 · ❓ 8. Ennen julkaisua on selvitettävä tai vaihdettava kaikki ⚠️ ja ❓ -rivit (ks. "Tarkistettavaa").

## Taulukko

| Asset | Tekijä / lähde | Lisenssi | Luokka | Sijainti ja käyttö |
|---|---|---|---|---|
| Modular Cave Kit 1.0 | Kenney (kenney.nl) | CC0 1.0 | ✅ | `assets/Models/` (ei enää käytössä luolissa) |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 (`License.txt`) | ✅ | `assets/Universal Animation Library[Standard]/`; pelaajan ja osan vihollisten animaatiot |
| Bestiary – Dungeon Monsters Kit [Standard] | Quaternius | Quaternius Asset License (QAL) v1.0: kaupallinen käyttö sallittu, ei krediittivelvoitetta, ei uudelleenjakoa assetteina | ✅ | `assets/Bestiary - Dungeon Monsters Kit[Standard]/`, `assets/monsters/` (imp, puglin), lisenssi `assets/monsters/License.txt`; käytössä |
| Medieval Village MegaKit [Standard] | Quaternius | CC0 1.0 (`License_Standard.txt`) | ✅ | `assets/Medieval Village MegaKit[Standard]/`; ei käytössä |
| Rekvisiitta-/esinekirjasto (`Blends/`, `FBX/`, `OBJ/`, `glTF/`, `Icons/`, `Previews/`) | Quaternius ("LowPoly Models by @Quaternius") | CC0 1.0 (`assets/License.txt`) | ✅ | `assets/Blends` ym.; osa käytössä rekvisiittoina |
| Textured Stylized Trees – May 2020 | Lähde ja lisenssi kirjaamatta | – | ❓ | `assets/Textured Stylized Trees - May 2020/`; ei käytössä |
| Kivitekstuurit Rock030, Rock022, Gravel021 | ambientCG (ambientcg.com) | CC0 1.0 | ✅ | `assets/rock/` (luolageometria) |
| Kivitekstuurit dark_rock_02, dry_river_pebbles | Poly Haven (polyhaven.com) | CC0 1.0 | ✅ | `assets/rock/` (haettu API:n kautta) |
| Äänitehosteet `*.ogg` | rubberduck, "100 CC0 SFX" ja "100 CC0 SFX #2" (OpenGameArt) | CC0 1.0 | ✅ | `assets/audio/sfx/` (hit, footstep, gong, plop, wooded_box_open ym.) |
| Äänitehosteet `*.wav` (swing, cloth) | "RPG Sound Pack" (OpenGameArt) | CC0 1.0 | ✅ | `assets/audio/sfx/` |
| `dark-ambient.wav`, `dark-ambient-2.wav` | Käyttäjän lisäämä; lähde ja lisenssi tuntemattomat | – | ❓ | `assets/audio/sfx/`; tunnelma aloitusnäytössä, introssa ja alueilla |
| Goblin (`New-goblin.glb`, riggattu `tools/rig_goblin.py`:llä) | Käyttäjän lisäämä; lähde kirjaamatta, **mahdollinen tekoälygenerointi ei tiedossa** | – | ❓ | `assets/goblin/goblin.glb`, lähde `assets/_source/New-goblin.glb`, `mixamo_export/` (ei gitissä) |
| `Dungeon-assets.fbx` + `texture.png` (rekvisiitat) | Käyttäjän lisäämä; lähde kirjaamatta (käsitelty ei-kaupallisena) | – | ❓ | `assets/Dungeon-assets.fbx`; huoneiden rekvisiitat |
| `stone.OBJ` + `tex/` (kivi-PBR-tekstuurit) | Käyttäjän lisäämä; lähde kirjaamatta (käsitelty ei-kaupallisena) | – | ❓ | `assets/tex/` |
| Muunnetut Blender-mallit: golem, hämähäkki, demonipatsas, ritaripatsas, lohikäärme (2 versiota), wyvern | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta (käsitelty ei-kaupallisena) | – | ❓ | `assets/converted/` (`tools/blend_to_glb.py`), lähteet `assets/_source/`; lohikäärmeen `dragon*.dae/obj/png` juuressa |
| Hämähäkin tekstuuri `spider.png` ja esirenderöidyt kuvasarjat `assets/spider/` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | `assets/spider.png`; kuvasarjat eivät ole käytössä |
| `Harpy.fbx` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | `assets/Harpy.fbx`; ei käytössä |
| Laattasetti (`Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` `.obj`, `assets/textures/`) | Käyttäjän lisäämä; alkuperäinen polku viittaa OpenDungeons-tilesetteihin (`OD_Tilesets`); lisenssiä ei ole varmistettu | OpenDungeons-tilesetit ovat tyypillisesti vapaita lisenssejä, **ei varmistettu** | ⚠️ | juuressa ja `assets/textures/`; **ei käytössä** (luolat siirtyivät SDF-generaattoriin) |

## Tekoälyllä generoidut mallit
Tällä hetkellä ei tiedossa vahvistettua tekoälyllä generoitua mallia. Jos malli generoidaan (esim. Hugging Facen image-to-3D-työkalut), kirjaa tähän erikseen: työkalu ja versio, mallin lisenssi ja käyttöehdot (sallivatko kaupallisen käytön ja tuloksen omistuksen), lähdekuva ja sen oikeudet. Jos ehtoja ei voi varmistaa, merkitse ⚠️ ja lisää "tarkista ennen julkaisua" CLAUDE.md:n avoimiin tehtäviin. Tyylisääntö: tekoälymalleja ja valmiita assetteja saa käyttää rinnakkain vain, jos yhtenäinen tyyli säilyy (materiaali, värimaailma, mittakaava).

## Tarkistettavaa (käyttäjälle)
- Goblin-mallin alkuperä: onko se tekoälygeneroitu tai ladattu jostain, ja millä lisenssillä? Tämä on tärkein, koska se on pelin pääasset.
- `Dungeon-assets.fbx`, `stone.OBJ`/`tex/`, golem, hämähäkki, patsaat, lohikäärme ja wyvern: mistä ne ovat ja millä lisenssillä?
- `dark-ambient.wav` ja `dark-ambient-2.wav`: lähde ja lisenssi.
- Käyttämättömät ❓/⚠️-assetit (laattasetti, kuvasarjat, Harpy, puut) voi poistaa repoista kokonaan, jos lisenssiä ei saa selvitettyä.

## Muuta
- Aloitusnäytössä ja introssa ei ole tippuvaa vettä (poistettu käyttäjän pyynnöstä). Äänet liitetään vain fyysisiin tapahtumiin (askel, isku, osuma, väistö, syöminen, arkku, evoluutio); järjestelmäviesteihin ei ole ääntä.
- Muunnostyökalut: `tools/blend_to_glb.py` (Blender 4.5), `tools/rig_goblin.py`, `tools/export_for_mixamo.py`.
