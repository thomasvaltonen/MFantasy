# Assettien lähteet ja lisenssit

| Asset | Tekijä | Lisenssi | Sijainti |
|---|---|---|---|
| Modular Cave Kit 1.0 | Kenney (kenney.nl) | CC0 1.0 | `assets/Models/` |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 | `assets/Universal Animation Library[Standard]/` |
| Dungeon-assets.fbx + texture.png (rekvisiitat) | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/Dungeon-assets.fbx` |
| stone.OBJ + tex/ (kivi-PBR-tekstuurit) | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/tex/` |
| Goblin (uusi): käyttäjän lisäämä New-goblin.glb, riggattu Blenderillä (tools/rig_goblin.py) | Käyttäjän lisäämä, lähde kirjaamatta | Ei-kaupallinen käyttö | `assets/goblin/goblin.glb`, lähde `assets/_source/New-goblin.glb` |

Projekti ei ole kaupallinen, joten lisenssivaatimukset ovat löyhemmät. Goblinin lähde kannattaa silti kirjata tähän, jos se selviää.

Muunnetut Blender-mallit (`tools/blend_to_glb.py`, Blender 4.5): `assets/converted/` (golem, spider, demon_statue, knightStanding). Lähteet `assets/_source/`. Hämähäkin tekstuuri `assets/spider.png`. Esirenderöidyt 2D-kuvasarjat `assets/spider/` ja puut `assets/Textured Stylized Trees - May 2020/` eivät ole käytössä.

Laattasetti (`assets/Dirt_*.obj`, `Claimed_*.obj`, `Water_*.obj`, `Connect*`, `Stairs*`, `assets/textures/`): käyttäjän lisäämä, alkuperäinen polku viittaa OpenDungeons-tilesetteihin (`OD_Tilesets`); lähde/lisenssi kirjaamatta, ei-kaupallinen käyttö. MTL-tiedostojen absoluuttiset polut korjattu suhteellisiksi (`textures/...`). Käytössä: Dirt-seinälaatat, Dirt-/Claimed-lattia. Ei vielä käytössä: Water, Lava, Gold, Stairs, `Harpy.fbx`, `wyvern.glb`.

## Hirviökokoelma (Bestiary - Dungeon Monsters Kit, Standard)
- assets/monsters/imp.glb, puglin.glb: käyttäjän lisäämä paketti, lisenssi assets/monsters/License.txt. Käyttää samaa luurankoa kuin UAL, joten UAL-animaatiot ohjataan suoraan (EnemyModel, "ual": true).

## Kivitekstuurit (luolageometria)
- assets/rock/Rock030, Rock022, Gravel021: ambientCG (https://ambientcg.com), lisenssi CC0 1.0.

## Äänitehosteet
- assets/audio/sfx/*.ogg: rubberduck, "100 CC0 SFX" (https://opengameart.org/content/100-cc0-sfx) ja "100 CC0 SFX #2" (https://opengameart.org/content/100-cc0-sfx-2), lisenssi CC0 1.0. Käytössä: hit_01-04, gong_02, plop_01-02, wooded_box_open, footstep_01-02.
- assets/audio/sfx/*.wav: "RPG Sound Pack" (https://opengameart.org/content/rpg-sound-pack), lisenssi CC0 1.0. Käytössä: battle/swing, swing2, swing3; inventory/cloth, cloth-heavy.
- Aloitusnäytössä ja introssa ei ole ääntä (tippuva vesi poistettu käyttäjän pyynnöstä). Äänet liitetään vain fyysisiin tapahtumiin (askel, isku, osuma, väistö, syöminen, arkku, evoluutio). Järjestelmäviesteihin ei ole ääntä.

## Lisätekstuurit
- assets/rock/dark_rock_02_*, dry_river_pebbles_*: Poly Haven (https://polyhaven.com), lisenssi CC0 1.0. Haettu API:n kautta (dl.polyhaven.org).

- assets/audio/sfx/dark-ambient.wav, dark-ambient-2.wav: käyttäjän lisäämät tunnelmaäänet (lähde ja lisenssi tuntemattomat, ei-kaupallinen käyttö). Käytössä aloitusnäytössä, introssa ja alueiden taustalla hiljaa (Tunnelma-liukusäädin).
