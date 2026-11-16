# Assettien lähteet ja lisenssit

| Asset | Tekijä | Lisenssi | Sijainti |
|---|---|---|---|
| Modular Cave Kit 1.0 | Kenney (kenney.nl) | CC0 1.0 | `assets/Models/` |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 | `assets/Universal Animation Library[Standard]/` |
| Dungeon-assets.fbx + texture.png (rekvisiitat) | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/Dungeon-assets.fbx` |
| stone.OBJ + tex/ (kivi-PBR-tekstuurit) | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/tex/` |
| Goblin (riggattu malli) + ImphenziaPalette01 | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/Goblin.fbx`, `assets/_source/` |

Projekti ei ole kaupallinen, joten lisenssivaatimukset ovat löyhemmät. Goblinin lähde kannattaa silti kirjata tähän, jos se selviää.

Muunnetut Blender-mallit (`tools/blend_to_glb.py`, Blender 4.5): `assets/converted/` (golem, spider, demon_statue, knightStanding). Lähteet `assets/_source/`. Hämähäkin tekstuuri `assets/spider.png`. Esirenderöidyt 2D-kuvasarjat `assets/spider/` ja puut `assets/Textured Stylized Trees - May 2020/` eivät ole käytössä.

Laattasetti (`assets/Dirt_*.obj`, `Claimed_*.obj`, `Water_*.obj`, `Connect*`, `Stairs*`, `assets/textures/`): käyttäjän lisäämä, alkuperäinen polku viittaa OpenDungeons-tilesetteihin (`OD_Tilesets`); lähde/lisenssi kirjaamatta, ei-kaupallinen käyttö. MTL-tiedostojen absoluuttiset polut korjattu suhteellisiksi (`textures/...`). Käytössä: Dirt-seinälaatat, Dirt-/Claimed-lattia. Ei vielä käytössä: Water, Lava, Gold, Stairs, `Harpy.fbx`, `wyvern.glb`.

## Hirviökokoelma (Bestiary - Dungeon Monsters Kit, Standard)
- assets/monsters/imp.glb, puglin.glb: käyttäjän lisäämä paketti, lisenssi assets/monsters/License.txt. Käyttää samaa luurankoa kuin UAL, joten UAL-animaatiot ohjataan suoraan (EnemyModel, "ual": true).
