# Assettien lähteet ja lisenssit


> 5.12.2026: `assets/_source/` järjestettiin kolmeen kansioon (`used/` peliin tuotujen alkuperäiset, `could_use/` tuomattomat, `incoming/` uudet). Alla mainitut lähdepolut `assets/_source/X` ovat nyt `assets/_source/used/X` tai `assets/_source/could_use/X` (irralliset vanhat tiedostot `used/early_models/`).

**Linja (17.11.2026):** kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta jokaisen assetin lisenssi kirjataan tähän, jotta tiedetään, mitkä pitää vaihtaa ennen julkista tai kaupallista julkaisua (ilmainen Steam-julkaisu harkinnassa).

Luokitus: ✅ sallii kaupallisen käytön / ⚠️ vain ei-kaupallinen tai epäselvä / ❓ lähde tuntematon (lisenssiä ei voi vahvistaa; älä oleta). Luokitus perustuu pakettien mukana tuleviin lisenssitiedostoihin tai alla mainittuun lähteeseen, ei arvauksiin.

## Yhteenveto
Riviä (lisenssiluokka): ✅ 12 · ⚠️ 1 · ❓ 8. Ennen julkaisua on selvitettävä tai vaihdettava kaikki ⚠️ ja ❓ -rivit (ks. "Tarkistettavaa").

## Taulukko (lähteet, lisenssit ja käyttö)

Sarake "Käytössä" kertoo, ladataanko tiedosto pelin ajossa (koodi, data tai kohtaus viittaa siihen). Tarkempi erittely käyttämättömistä on alempana.

| Asset | Tekijä / lähde | Lisenssi | Luokka | Käytössä | Sijainti |
|---|---|---|---|---|---|
| Modular Cave Kit 1.0 (81 GLB-palaa, esikatselut, Overview.html) | Kenney (kenney.nl) | CC0 1.0 | ✅ | ei: tyyli sopii (matalapolygoninen, tasaiset värit), mutta ei tarvetta: luolat tehdään SDF-generaattorilla (ks. Tyyliluokitus) | `assets/Models/`, `assets/Previews/`, `Overview.html` |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 | ✅ | kyllä (osittain: vain `UAL1_Standard.glb`; muut tiedostot ei, ks. alla) | `assets/Universal Animation Library[Standard]/` |
| Bestiary – Dungeon Monsters Kit [Standard] | Quaternius | QAL v1.0 (kaupallinen käyttö sallittu) | ✅ | kyllä (osittain: `assets/monsters/`:iin kopioidut 2 mallia; alkuperäinen kit-kansio ei) | `assets/monsters/`, `assets/Bestiary - Dungeon Monsters Kit[Standard]/` |
| Medieval Village MegaKit [Standard] | Quaternius | CC0 1.0 | ✅ | kyllä (osittain: 20 palaa ja tekstuurit kopioitu kansioon `assets/village/`; alkuperäinen kansio ei, `.gdignore` pitää sen tuonnin ulkopuolella) | `assets/village/`, `assets/Medieval Village MegaKit[Standard]/` |
| Stylized Nature MegaKit [Standard] (68 mallia: `glTF/`, kasvillisuus kansioissa `FBX/`, `OBJ/`, `Blends/`; tekstuurit `textures/`) | Quaternius (lisenssi `assets/License_Standard.txt`) | CC0 1.0 | ✅ | kyllä (osittain: glTF-mallit puut, ruoho ja pienkasvillisuus ulkoalueella; muut ei) | `assets/glTF/`, `assets/textures/` |
| Rekvisiittakirjasto (`Blends/`, `FBX/`, `OBJ/`, `Icons/`, `License.txt`) | Quaternius | CC0 1.0 | ✅ | ei: tyyli sopii (tyylitelty), mutta ei tarvetta vielä: varusteet piirretään proseduraalisesti ja ikonit vektoreina (ks. Tyyliluokitus) | `assets/Blends/`, `FBX/`, `OBJ/`, `Icons/` |
| Rekvisiittamallit `assets/props/` (18 FBX-tiedostoa: luut, kallot, säkit, kristallit, panssari, käsine, riipus, kruunu, aarteet, liha) | Quaternius, kopioitu rekvisiittakirjaston `FBX/`-kansiosta | CC0 1.0 | ✅ | kyllä (pesät, maamerkit, esineet, arkkukasa; `data/props.json`) | `assets/props/` |
| Survival Kit 2.0 (Kenney, 80 mallia; GLB/FBX/OBJ, `Textures/colormap.png`) | Kenney (kenney.nl) | CC0 1.0 | ✅ | kyllä (osittain: `kenney_tent.glb`, `kenney_tent-canvas.glb`, `kenney_bedroll.glb` ja `Textures/colormap.png` kopioitu kansioon `assets/props/`; alkuperäinen kit kansiossa `assets/_source/kenney_survival-kit/`, `.gdignore` pitää sen tuonnin ulkopuolella) | `assets/props/`, `assets/_source/kenney_survival-kit/` |
| Character Pack: Skeletons 1.0 (KayKit; 4 hahmoa omine animaatioineen + 6 asetta, GLB/GLTF) | Kay Lousberg (kaylousberg.com) | CC0 1.0 | ✅ | ei (poistettu 3.12.2026 käyttäjän päätöksellä, `assets/_unused/kaykit_skeletons/`) | `assets/monsters/undead/` (lähde `assets/_library/kaykit/KayKit-Character-Pack-Skeletons-1.0`) |
| Meshy AI -luurangot (käyttäjän omat: Bonefoot Bandit, Frostbone Sentinel, Tiny Bone Knight; `assets/_source/Meshy_AI/New`) | käyttäjä (Meshy AI) | käyttäjän oma | ✅ | kyllä (r1:n epäkuolleet, `assets/generated/undead/skel_*`, kevennys `blender_process.py` + `bake_autorig.gd`) | `assets/generated/undead/` |
| Meshy AI -fantasiapedot ja -olennot (käyttäjän omat, 5.12.2026: Crystal Frost Wolf, Emerald Bonefang, Fire Bear, Fire Stag, Golden Winged Lion, Magma Gecko, Purple Crystal Dragon, Horned Boneguard, Lowpoly Skeleton Warrior, Death Knight, Ember Wraith; lähteet `assets/_source/used/Meshy_AI/Characters/`) | käyttäjä (Meshy AI) | käyttäjän oma | ✅ | kyllä (pedot ja lohikäärme vanhojen eläinten luurangoilla `tools/assets/rig_beast.py`; luurangot `blender_process.py` + `bake_autorig.gd`; aave `blender_process.py creature`) | `assets/generated/beasts/`, `assets/generated/undead/`, `assets/generated/ember_wraith.glb` |
| Meshy AI Crystal Wyrm Dragon (käyttäjän oma, 12.12.2026: r4:n The Delver; lähde `assets/_source/used/Meshy_AI/Characters/Meshy_AI_crystal_wyrm_dragon_20261101_texture.glb`) | käyttäjä (Meshy AI) | käyttäjän oma | ✅ | kyllä (oma selkärankaketju `tools/assets/rig_wyrm.py`, proseduraalinen asento `actors/enemies/wyrm_body.gd`) | `assets/generated/beasts/crystal_wyrm.glb` |
| Fantasy Weapons Bits 1.0 (KayKit; 31 asetta, GLTF) | Kay Lousberg (kaylousberg.com) | CC0 1.0 | ✅ | kyllä (osittain: `assets/weapons/*.gltf`, `weapons_bits_texture.png`; lähde `assets/_source/Kaykit_fantasy_weapons_owner/`) | `assets/weapons/` |
| UI Pack - Adventure ja Fantasy UI Borders (Kenney; `kenney_UI_kit2_owner`, `kenney_UI_kit_owner`) | Kenney (kenney.nl) | CC0 1.0 | ✅ | **poistettu 22.11.2026** (UI vaihdettu noir-tyyliin; tekstuurit nyt proseduraalisia, `tools/ui/compose_noir.py`); käytettiin 21.–22.11. | – |
| Survival Kit (Kenney; uudelleennimetty lähde `kenney_survival-kit_owner`) | Kenney (kenney.nl) | CC0 1.0 | ✅ | kyllä (osittain: 17 mallia `assets/props/kenney_*.glb`) | `assets/props/` |
| Modular Village (OBJ, tasavärit; 155 mallia) | Lähde ja lisenssi kirjaamatta (käyttäjän tarkistama) | – | ❓ | kyllä (osittain: 19 esinettä `assets/village_kit/`) | `assets/village_kit/` |
| Kalmistopaketti (`environment_kit_owner/CementeryPack`; luut, arkku, laatikko, lamppu) | Lähde ja lisenssi kirjaamatta (käyttäjän tarkistama) | – | ❓ | kyllä (osittain: 18 mallia `assets/cemetery/`, 5.12. lisätty hautakivet, haudat, pylväät, patsas ja toinen arkku r1:n hautakumpuun; muut paketit purettu kansioon `assets/_source/environment_kit_owner/x/`, ei käytössä) | `assets/cemetery/` |
| Hirviöaseet (24 vasaraa, FBX) | CraftPix (craftpix.net/file-licenses) | CraftPix-lisenssi | ⚠️ | kyllä (osittain: 12 mallia `assets/weapons/monster_hammer_*.fbx`) | `assets/weapons/` |
| Temppelikit (213 OBJ) ja ihmishahmopaketti (modulaarinen soturi) | Lähde ja lisenssi kirjaamatta (käyttäjän tarkistama) | – | ❓ | ei vielä käytössä | `assets/_source/` |
| Textured Stylized Trees – May 2020 (`Blends/`, `Textures/`, `Preview.jpg`) | Lähde ja lisenssi kirjaamatta | – | ❓ | ei: tyyli sopii, mutta Stylized Nature MegaKit korvaa sen ja lisenssi on epäselvä | `assets/Textured Stylized Trees - May 2020/` |
| Fontit Cinzel (`assets/fonts/Cinzel.ttf`) ja EB Garamond (ks. rivi alla) | Google Fonts (github.com/google/fonts) | SIL Open Font License 1.1 (OFL) | ✅ | kyllä (uusi UI, 22.11.); Alegreya Sans, IM Fell English, Crimson Pro ja Jost poistettu 22.11.2026 | `assets/fonts/` |
| Fontti EB Garamond (`assets/fonts/EBGaramond.ttf`, muuttuva paino; lisenssi `assets/fonts/OFL_EBGaramond.txt`) | The EB Garamond Project Authors (Google Fonts, github.com/google/fonts/tree/main/ofl/ebgaramond) | SIL Open Font License 1.1 (OFL) | ✅ | kyllä (uuden UI:n leipäteksti, 22.11.) | `assets/fonts/` |
| UI-tekstuurit (nahka, pergamentti, painikkeet) | Generoitu proseduraalisesti (`tools/gen_ui_theme.gd`), oma työ | – (ei kolmannen osapuolen sisältöä) | ✅ | kyllä | `assets/ui/` |
| Kivitekstuurit Rock030, Gravel021 | ambientCG | CC0 1.0 | ✅ | poistettu 23.11. (kaikki alueet käyttävät tyyliteltyä shaderia) | — |
| Kivitekstuuri dark_rock_02 | Poly Haven | CC0 1.0 | ✅ | poistettu 23.11. | — |
| Maasto: aerial_grass_rock (ruoho), coast_sand_01 (hiekka) | Poly Haven | CC0 1.0 | ✅ | poistettu 23.11. (ulkoalue käyttää tyyliteltyä shaderia, hiekka `sand_y`) | — |
| Kivitekstuurit Rock022, dry_river_pebbles | ambientCG, Poly Haven | CC0 1.0 | ✅ | poistettu 23.11. (ei käytössä) | — |
| Goblin (`New-goblin.glb`, riggattu `tools/assets/rig_goblin.py`:llä) | Käyttäjän lisäämä; lähde kirjaamatta, mahdollinen tekoälygenerointi ei tiedossa | – | ❓ | kyllä (`goblin.glb`); `goblin_Image_*.webp`, `monsters/New-goblin_*.webp` ja `_source/New-goblin.glb` ei: tuonnin jäänteitä ja lähdetiedosto | `assets/goblin/`, `assets/monsters/`, `assets/_source/` |
| `Dungeon-assets.fbx` + `texture.png` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | kyllä (osittain: kirjaston ~100 osasta ladataan vain osa) | `assets/Dungeon-assets.fbx`, `assets/texture.png` |
| `stone.OBJ` + `tex/` (kivi-PBR-tekstuurit) | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: tyyli ei sovi (realistinen PBR-kivi); korvattu tyylitellyllä shaderilla ja luolatekstuureilla (ks. Tyyliluokitus) | `assets/stone.OBJ`, `assets/tex/` |
| Muunnetut mallit: `dragon-2_79b.glb` + `dragon.png`, `spider.glb` + `spider.png` | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta | – | ❓ | kyllä | `assets/creatures/spider/base/` (spider), `assets/dragon.png` |
| Muunnetut mallit `wyvern.glb` + `wyvern.png`, `demon_statue.glb`, `knightStanding.glb` | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta | – | ❓ | kyllä (kytketty 17.11.2026) |
| Muut muunnetut mallit ja lähteet (`golem_clean.glb`, `_source/`) | Käyttäjän lisäämät; lähde kirjaamatta | – | ❓ | ei (ks. alla) | `assets/converted/`, `assets/_source/`, juuren `dragon*`, `wyvern.png` |
| Laattasetti (`Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` `.obj`/`.mtl`) | Käyttäjän lisäämä; polku viittaa OpenDungeons-tilesetteihin, lisenssiä ei varmistettu | – | ⚠️ | ei: tyyli ei sovi (valokuvamainen laattatekstuuri) eikä lisenssi ole selvä; korvattu SDF-generaattorilla (ks. Tyyliluokitus) | assets-juuri |
| `Harpy.fbx` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: ei riggiä/animaatioita pelin luurankoon eikä mallimääritystä datassa | `assets/Harpy.fbx` |

## Äänet (`assets/audio/sfx/`, `assets/audio/mood/`)

Nimeämissääntö: `<tunnus>_<n>_<lisenssi>.<pääte>`; samalla tunnuksella olevat tiedostot ovat saman äänen variaatioita, ja lisenssi on tiedostonimessä (`cc0`, `by` = nimeäminen vaaditaan, `nc` = ei-kaupallinen). Lisenssi merkitty ✅ (kaupallinen käyttö sallittu, `by`-äänien tekijät mainitaan `CREDITS_GAME.md`:ssä) tai ⚠️ (ei-kaupallinen: **vaihdetaan ennen julkaisua**). Tekijä tai lisenssi puuttui alkuperäisestä nimestä → merkitty CC0:ksi käyttäjän ohjeen mukaan (ei varmistettu lähteestä). Freesound-ID tiedostonimen alkuperäisestä muodosta.

| Tiedosto | Tekijä | Freesound-ID | Lisenssi | Luokka | Käyttö |
|---|---|---|---|---|---|
| `mood/dark_1_cc0.wav` | tuntematon (nimessä ei tekijää) | – | CC0 (oletus) | ✅ | aloitusnäyttö, alueet r1, r5 |
| `mood/dark_2_cc0.wav` | tuntematon | – | CC0 (oletus) | ✅ | intro, alueet r2, r4 |
| `mood/outdoor_1_cc0.wav` | tuotettu projektissa (`tools/audio/gen_outdoor_ambience.py`: suodatettu kohina, harvat synteettiset linnunviserrykset) | – | CC0 (oma tuotos) | ✅ | ulkoalue r6 (22.11.) |
| `ambience/abyss_cc0.wav`, `ambience/birchwood_cc0.wav`, `ambience/camp_cc0.wav`, `ambience/city_cc0.wav`, `ambience/coast_cc0.wav`, `ambience/crags_cc0.wav`, `ambience/deepwood_cc0.wav`, `ambience/fen_cc0.wav`, `ambience/fields_cc0.wav`, `ambience/hollows_cc0.wav`, `ambience/meadow_cc0.wav`, `ambience/mere_cc0.wav`, `ambience/mine_cc0.wav`, `ambience/moor_cc0.wav`, `ambience/night_city_cc0.wav`, `ambience/night_fen_cc0.wav`, `ambience/night_field_cc0.wav`, `ambience/night_water_cc0.wav`, `ambience/night_wind_cc0.wav`, `ambience/night_woods_cc0.wav`, `ambience/peaks_cc0.wav`, `ambience/pinewood_cc0.wav` | oma synteesi (`tools/audio/synth_ambience.py`) 11.12.2026 | – | CC0 1.0 (oma työ) | ✅ | ulkomaailman alueiden äänimaailmat (päivä ja yö) |
| `mood/cave_1_cc0.wav` | tuntematon | – | CC0 (oletus) | ✅ | alue r3 (11.12.: 9,5 s:n äänityksestä 73,5 s:n pehmeämpi silmukka, `tools/audio/extend_ambience.py`; alkuperäinen `assets/_source/used/ambience/`) |
| `sfx/voice_hiss_1_cc0.wav`, `sfx/voice_hiss_2_cc0.wav`, `sfx/voice_hiss_3_cc0.wav`, `sfx/voice_hiss_4_cc0.wav`, `sfx/voice_hiss_5_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`, suodatettu kohina) 3.12.2026 | – | CC0 1.0 (oma työ) | ✅ | liskojen ääntely |
| `sfx/voice_rattle_1_cc0.wav`, `sfx/voice_rattle_2_cc0.wav`, `sfx/voice_rattle_3_cc0.wav`, `sfx/voice_rattle_4_cc0.wav`, `sfx/voice_rattle_5_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`, naksahdusryppäät) 3.12.2026 | – | CC0 1.0 (oma työ) | ✅ | luurankojen kalina |
| `sfx/hit_flesh_1_cc0.wav`, `sfx/hit_flesh_2_cc0.wav`, `sfx/hit_flesh_3_cc0.wav`, `sfx/hit_shell_1_cc0.wav`, `sfx/hit_shell_2_cc0.wav`, `sfx/hit_shell_3_cc0.wav`, `sfx/hit_bone_1_cc0.wav`, `sfx/hit_bone_2_cc0.wav`, `sfx/hit_bone_3_cc0.wav`, `sfx/hit_stone_1_cc0.wav`, `sfx/hit_stone_2_cc0.wav`, `sfx/hit_stone_3_cc0.wav`, `sfx/hit_spirit_1_cc0.wav`, `sfx/hit_spirit_2_cc0.wav`, `sfx/hit_spirit_3_cc0.wav`, `sfx/hit_heavy_1_cc0.wav`, `sfx/hit_heavy_2_cc0.wav`, `sfx/cast_fire_1_cc0.wav`, `sfx/burst_fire_1_cc0.wav`, `sfx/burst_fire_2_cc0.wav`, `sfx/spit_venom_1_cc0.wav`, `sfx/spit_venom_2_cc0.wav`, `sfx/splash_venom_1_cc0.wav`, `sfx/splash_venom_2_cc0.wav`, `sfx/root_burst_1_cc0.wav`, `sfx/root_burst_2_cc0.wav`, `sfx/summon_rise_1_cc0.wav`, `sfx/blood_rush_1_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`) 10.12.2026 | – | CC0 1.0 (oma työ) | ✅ | osumaäänet materiaaleittain ja uusien taitojen äänet |
| `sfx/talk_1_cc0.wav`, `sfx/talk_2_cc0.wav`, `sfx/talk_3_cc0.wav`, `sfx/pickup_item_1_cc0.wav`, `sfx/pickup_item_2_cc0.wav`, `sfx/land_1_cc0.wav`, `sfx/land_2_cc0.wav`, `sfx/land_3_cc0.wav`, `sfx/denied_1_cc0.wav`, `sfx/skill_ready_1_cc0.wav`, `sfx/evolve_reveal_1_cc0.wav`, `sfx/area_arrive_1_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`) 10.12.2026 | – | CC0 1.0 (oma työ) | ✅ | palauteäänet: puhe, poiminta, laskeutuminen, estynyt toiminto, taito valmis, muodonmuutos, saapuminen |
| `sfx/voice_chitter_1_cc0.wav`, `sfx/voice_chitter_2_cc0.wav`, `sfx/voice_chitter_3_cc0.wav`, `sfx/voice_chitter_4_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`, naksutussarjat) 3.12.2026 | – | CC0 1.0 (oma työ) | ✅ | hämähäkkien naksutus |
| `sfx/wyrm_rumble_1_cc0.wav`, `sfx/wyrm_rumble_2_cc0.wav`, `sfx/wyrm_rumble_3_cc0.wav`, `sfx/wyrm_burst_1_cc0.wav`, `sfx/wyrm_burst_2_cc0.wav`, `sfx/wyrm_call_1_cc0.wav`, `sfx/wyrm_call_2_cc0.wav`, `sfx/wyrm_call_3_cc0.wav`, `sfx/wyrm_rattle_1_cc0.wav`, `sfx/wyrm_rattle_2_cc0.wav`, `sfx/wyrm_rattle_3_cc0.wav`, `sfx/slab_ring_1_cc0.wav`, `sfx/slab_ring_2_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`) 12.12.2026 | – | CC0 1.0 (oma työ) | ✅ | r4: The Delver (jyrinä maan alla, purkautuminen, karjunta, kristallikalina) ja pyhäkön kuuntelulaattojen kilahdus |
| `sfx/voice_chitter_5_cc0.wav`, `sfx/voice_chitter_6_cc0.wav`, `sfx/voice_chitter_7_cc0.wav` | RPG Sound Pack (OpenGameArt): NPC/beetle/bite-small*; tasoitettu `tools/audio/synth_sfx.py` | – | CC0 1.0 | ✅ | hämähäkkien naksutus |
| `sfx/voice_grind_1_cc0.wav`, `sfx/voice_grind_2_cc0.wav`, `sfx/voice_grind_3_cc0.wav`, `sfx/voice_grind_4_cc0.wav`, `sfx/voice_grind_5_cc0.wav` | oma synteesi (`tools/audio/synth_sfx.py`, matala hankauskohina, jyrinä, murtuvat naksahdukset) 7.12.2026 | – | CC0 1.0 (oma työ) | ✅ | kivikolossien perheääni |
| `sfx/voice_wraith_1_cc0.wav`, `sfx/voice_wraith_2_cc0.wav`, `sfx/voice_wraith_3_cc0.wav`, `sfx/voice_wraith_4_cc0.wav`, `sfx/voice_wraith_5_cc0.wav`, `sfx/voice_wraith_6_cc0.wav` | RPG Sound Pack (OpenGameArt): NPC/shade/shade3,5,7,9,11,13; tasoitettu `tools/audio/synth_sfx.py` | – | CC0 1.0 | ✅ | kaavullisten epäkuolleiden ääntely |
| `sfx/swing_light_1_cc0.wav`, `swing_light_2_cc0.wav` | rubberduck / RPG Sound Pack (OpenGameArt), tarkka tekijä tiedostokohtaisesti tuntematon | – | CC0 1.0 | ✅ | kevyt isku |
| `sfx/step_dirt_1_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_2_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_3_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_4_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_5_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_6_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_7_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_8_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_9_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_dirt_10_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (multa) |
| `sfx/step_stone_1_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_2_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_3_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_4_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_5_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_6_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_7_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_8_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_9_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_stone_10_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (kivi): muokattu multa-askelista (nopeutettu, esikorostettu) |
| `sfx/step_gravel_1_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_2_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_3_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_4_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_5_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_6_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_7_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_8_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_9_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/step_gravel_10_by.wav` | Fantasy Sound Library: Footsteps/Footstep_Dirt (Little Robot Sound Factory, littlerobotsoundfactory.com); muokattu `tools/audio/import_owner_sfx.py`-työkalun tapaan | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel (sora): muokattu multa-askelista (hidastettu, lisätty rapina) |
| `sfx/collapse_1_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | evoluution alku: hahmo kaatuu |
| `sfx/collapse_2_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | evoluution alku: hahmo kaatuu |
| `sfx/collapse_3_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | evoluution alku: hahmo kaatuu |
| `sfx/dissolve_1_cc0.wav` | RPG Sound Pack: NPC/slime ja inventory/bubble (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kotelo hajoaa |
| `sfx/dissolve_2_cc0.wav` | RPG Sound Pack: NPC/slime ja inventory/bubble (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kotelo hajoaa |
| `sfx/dissolve_3_cc0.wav` | RPG Sound Pack: NPC/slime ja inventory/bubble (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kotelo hajoaa |
| `sfx/dissolve_4_cc0.wav` | RPG Sound Pack: NPC/slime ja inventory/bubble (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kotelo hajoaa |
| `sfx/growl_low_2_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_low_3_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_low_4_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_low_5_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_low_6_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_low_7_cc0.wav` | RPG Sound Pack: NPC/gutteral beast (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_medium_2_cc0.wav` | RPG Sound Pack: NPC/ogre (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_medium_3_cc0.wav` | RPG Sound Pack: NPC/ogre (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_medium_4_cc0.wav` | RPG Sound Pack: NPC/ogre (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_medium_5_cc0.wav` | RPG Sound Pack: NPC/ogre (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/growl_medium_6_cc0.wav` | RPG Sound Pack: NPC/ogre (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollisen ääni (variaatio) |
| `sfx/notice_1_cc0.wav` | RPG Sound Pack: NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollinen huomaa pelaajan |
| `sfx/notice_2_cc0.wav` | RPG Sound Pack: NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollinen huomaa pelaajan |
| `sfx/notice_3_cc0.wav` | RPG Sound Pack: NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollinen huomaa pelaajan |
| `sfx/notice_4_cc0.wav` | RPG Sound Pack: NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollinen huomaa pelaajan |
| `sfx/notice_5_cc0.wav` | RPG Sound Pack: NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | vihollinen huomaa pelaajan |
| `sfx/pickup_coin_1_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kolikko (varalla) |
| `sfx/pickup_coin_2_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kolikko (varalla) |
| `sfx/pickup_coin_3_cc0.wav` | RPG Sound Pack: inventory (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | kolikko (varalla) |
| `sfx/roar_2_cc0.wav` | RPG Sound Pack: NPC/giant (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iso vihollinen (variaatio) |
| `sfx/roar_3_cc0.wav` | RPG Sound Pack: NPC/giant (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iso vihollinen (variaatio) |
| `sfx/roar_4_cc0.wav` | RPG Sound Pack: NPC/giant (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iso vihollinen (variaatio) |
| `sfx/roar_5_cc0.wav` | RPG Sound Pack: NPC/giant (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iso vihollinen (variaatio) |
| `sfx/roar_6_cc0.wav` | RPG Sound Pack: NPC/giant (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iso vihollinen (variaatio) |
| `sfx/step_water_1_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel vedessä (varalla) |
| `sfx/step_water_2_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel vedessä (varalla) |
| `sfx/step_water_3_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel vedessä (varalla) |
| `sfx/step_water_4_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | askel vedessä (varalla) |
| `sfx/telegraph_1_cc0.wav` | RPG Sound Pack: NPC/gutteral beast ja NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iskun ennakko (22.11.: vaihdettu uusiin lähteisiin; aiemmin kopioita swing-äänistä) |
| `sfx/telegraph_2_cc0.wav` | RPG Sound Pack: NPC/gutteral beast ja NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iskun ennakko (22.11.: vaihdettu uusiin lähteisiin; aiemmin kopioita swing-äänistä) |
| `sfx/telegraph_3_cc0.wav` | RPG Sound Pack: NPC/gutteral beast ja NPC/shade (OpenGameArt); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC0 1.0 | ✅ | iskun ennakko (22.11.: vaihdettu uusiin lähteisiin; aiemmin kopioita swing-äänistä) |
| `sfx/voice_goblin_1_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | goblinien ääni |
| `sfx/voice_goblin_2_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | goblinien ääni |
| `sfx/voice_goblin_3_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | goblinien ääni |
| `sfx/voice_goblin_4_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | goblinien ääni |
| `sfx/voice_goblin_5_by.wav` | Fantasy Sound Library (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu (`tools/audio/import_owner_sfx.py`) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | goblinien ääni |
| `sfx/voice_cursed_1_by.wav` | Johdettu goblinin äänestä `voice_goblin_1_by.wav` (Fantasy Sound Library, Little Robot Sound Factory): takaperin, hidastettu, kuiskauskerros (`tools/audio/synth_sfx.py` DERIVED) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | kirottujen perheääni |
| `sfx/voice_cursed_2_by.wav` | Johdettu goblinin äänestä `voice_goblin_2_by.wav` (Fantasy Sound Library, Little Robot Sound Factory): takaperin, hidastettu, kuiskauskerros (`tools/audio/synth_sfx.py` DERIVED) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | kirottujen perheääni |
| `sfx/voice_cursed_3_by.wav` | Johdettu goblinin äänestä `voice_goblin_3_by.wav` (Fantasy Sound Library, Little Robot Sound Factory): takaperin, hidastettu, kuiskauskerros (`tools/audio/synth_sfx.py` DERIVED) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | kirottujen perheääni |
| `sfx/voice_cursed_4_by.wav` | Johdettu goblinin äänestä `voice_goblin_4_by.wav` (Fantasy Sound Library, Little Robot Sound Factory): takaperin, hidastettu, kuiskauskerros (`tools/audio/synth_sfx.py` DERIVED) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | kirottujen perheääni |
| `sfx/voice_cursed_5_by.wav` | Johdettu goblinin äänestä `voice_goblin_5_by.wav` (Fantasy Sound Library, Little Robot Sound Factory): takaperin, hidastettu, kuiskauskerros (`tools/audio/synth_sfx.py` DERIVED) | – | CC BY 3.0 | ✅ (nimeäminen pelin tekijöissä) | kirottujen perheääni |
| `sfx/swing_heavy_1_cc0.wav` | sama | – | CC0 1.0 | ✅ | raskas isku |
| `sfx/hit_1_cc0.ogg`, `hit_2_cc0.ogg` | sama | – | CC0 1.0 | ✅ | osuma viholliseen |
| `sfx/hurt_1_cc0.ogg`, `hurt_2_cc0.ogg` | sama | – | CC0 1.0 | ✅ | pelaaja vahingoittuu |
| `sfx/eat_1_cc0.ogg`, `eat_2_cc0.ogg` | sama | – | CC0 1.0 | ✅ | syönti |
| `sfx/dodge_1_cc0.wav`, `dodge_2_cc0.wav` (dodge_2 palautettu 22.11.: oli ylikirjoitettu collapse_1:llä) | sama | – | CC0 1.0 | ✅ | väistö, pesän kahina |
| `sfx/evolve_1_cc0.ogg` | sama | – | CC0 1.0 | ✅ | evoluutio |
| `sfx/chest_open_2_cc0.ogg` | sama | – | CC0 1.0 | ✅ | arkun avaus |
| `sfx/chest_open_1_cc0.mp3` | steprock | 771164 | CC0 1.0 | ✅ | arkun avaus |
| `sfx/growl_medium_1_cc0.wav` | szegvari | 546400 | CC0 1.0 | ✅ | vihollisen havaintoääni (keskikokoinen) |
| `sfx/growl_low_1_by.wav` | djlprojects | tuntematon | CC BY 4.0 | ✅ (nimeäminen) | vihollisen havaintoääni (pieni) |
| `sfx/roar_1_cc0.wav` | jsilversound | 620563 | CC0 (oletus, lisenssi puuttui nimestä) | ✅ | iso vihollinen ja pomot |
| `sfx/paper_rustle_1_cc0.wav` | spaghetto87 | 731484 | CC0 1.0 | ✅ | Arvioinnin raportti |
| `sfx/parchment_unroll_1_cc0.wav` | vrymaa | 753282 | CC0 1.0 | ✅ | kartan avaus |
| `sfx/drip_1_by.wav` | lebaston100 | 240607 | CC BY 4.0 | ✅ (nimeäminen) | luolan pisarat, intro |
| `sfx/drip_2_by.wav` | lebaston100 | 240607 | CC BY 4.0 | ✅ (nimeäminen) | luolan pisarat, intro |
| `sfx/drip_3_by.wav` | lebaston100 | 240607 | CC BY 4.0 | ✅ (nimeäminen) | luolan pisarat, intro |
| `sfx/breath_heavy_1_by.wav` | ceberation | tuntematon | CC BY 3.0 (nimessä "Attribute-3") | ✅ (nimeäminen) | väsynyt hengitys, lepo, intro |
| `sfx/fire_loop_1_nc.wav` | boziav | tuntematon | CC BY-NC 4.0 | ⚠️ ei-kaupallinen: **vaihdettava ennen julkaisua** | leirin nuotio |

11.12.2026: `roar_1`, `growl_medium_1` ja `drip_1..3` on leikattu pitkistä lähdeäänityksistä yksittäisiksi tehosteiksi (`tools/audio/trim_long_sfx.py`, alkuperäiset `assets/_source/used/sfx/`).

Synteesillä tuotetut äänet (ei tiedostoja): kaatuminen, kuolema, tason nousu, taidon nousu, korostetun viestin kilahdus, pesän tunnelmaääni.

## Tyyliluokitus (docs/style.md, 17.11.2026)

Luokitus tyylioppaan vasten: **S** = sopii sellaisenaan, **U** = sopii uudelleenvärityksellä tai -teksturoinnilla, **E** = ei sovi. Arvio perustuu pakettien ominaisuuksiin (matalapolygoninen/käsinmaalattu vs. valokuvamainen) ja pelin kuvakaappauksiin; lopullinen silmämääräinen arvio vaatii käyttäjän testauksen. Aiemmin hylätyt "tyyli ei sovi" -paketit voivat nyt sopia, ja käytössä olevat realistiset assetit eivät välttämättä sovi. Testialue on aloitusalue (r1): vain sen tarvitsemat assetit on otettu käyttöön, muiden alueiden valinnat tehdään tyylin viennin yhteydessä.

| Paketti / malli | Luokka | Perustelu | Testialueella (r1) | Toimenpide |
|---|---|---|---|---|
| Universal Animation Library | S | animaatiot, ei visuaalista tyyliä | kyllä | – |
| Bestiary (imp, puglin) | S | tyylitelty, tasaiset värit | puglin (pomomalli) | tint, matta pinta (tehty) |
| Stylized Nature MegaKit | S | käsinmaalattu, tyylitelty | ei (ulkoalue r6) | – |
| Medieval Village MegaKit | S/U | tyylitelty; laastiseinien vaalea sävy on paletin vaaleinta laitaa | kyllä (aarrehuoneiden seinät, lattiat) | harkitse laastin tummennusta (avoin tehtävä) |
| Kenney Survival Kit | S | matalapolygoninen, tasaiset värit | ei (pesät) | teltta ja makuumatto käytössä (`assets/props/`), loput ei tarvetta |
| Kenney Modular Cave Kit | S | matalapolygoninen, tasaiset värit (aiemmin hylätty rakennetun näköisenä) | ei | ei tarvetta: luola SDF:llä; mahdollinen rauniokäyttö myöhemmin |
| Quaternius-rekvisiitat (Blends/FBX/OBJ/Icons) | S | tyylitelty | ei | mahdollinen huoneiden koristelu myöhemmin |
| Textured Stylized Trees | S | tyylitelty, mutta lisenssi epäselvä (❓) | ei | ei käytetä, ennen kuin lisenssi selviää |
| Dungeon-assets.fbx + texture.png | S | käsinmaalattu paletti | kyllä (arkku) | – |
| Goblin (New-goblin.glb) | U | rigattu hahmo, tekstuuri semirealistinen | kyllä | matta pinta ja tint tehty; **avoin tehtävä:** arvioi pelissä, riittääkö |
| Lohikäärme, wyvern (muunnetut) | S | matalapolygoninen | ei | – |
| Hämähäkki (spider.glb) | S | matalapolygoninen | kyllä (r1:n laji) | tint (tehty) |
| Patsaat (demon_statue, knightStanding) | U | harmaa matalapolygoninen | ei (r2, r3, r5) | sävytys paletin kiveen viennin yhteydessä |
| golem_clean.glb | U | oma luuranko; ei käytössä (käyttäjä ei pitänyt ulkonäöstä) | ei | – |
| Harpy.fbx | U | ei tekstuuria eikä animaatioita | ei | ei tarvetta |
| Kivitekstuurit (ambientCG, Poly Haven: Rock030, Gravel021, dark_rock_02, aerial_grass_rock, coast_sand_01, Rock022, dry_river_pebbles) | E | valokuvamaiset PBR-tekstuurit | ei (r1 käyttää shaderia) | käytössä väliaikaisesti r2–r6; poistetaan tyylin viennin yhteydessä |
| stone.OBJ + tex/ | E | valokuvamainen PBR-kivi | ei | poistettavissa (ei käytössä) |
| Laattasetti (Dirt_, Claimed_, Water_ ym.) | E | valokuvamainen, lisenssi epäselvä (⚠️) | ei | poistettavissa (ei käytössä) |
| UI-tekstuurit, fontit | S | oma proseduraalinen / OFL | kyllä | – |

Käytössä olevat mallit, joille uudelleenväritys ei ehkä riitä: ei vielä tiedossa; goblinin ja laastiseinien sopivuus arvioidaan pelissä (avoimet tehtävät, CLAUDE.md). Mitään mallia ei poisteta pelistä ilman korvaajaa.

## Käyttämättömät assetit ja tekninen syy

Päivitetty 17.11.2026 hakemalla viittauksia koodista, datasta ja kohtauksista (`res://assets/...`, `models.json`, `sfx.gd`, `props.gd`). Debug-kohtaukset (`debug/`) eivät lasketa käytöksi.

| Tiedosto / kansio | Tekninen syy |
|---|---|
| `assets/Models/` (Kenney-luolapalat), `Previews/`, `Overview.html`, `Visit Kenney.url` | Tyyli ei sovi: modulaariset laatikkopalat näyttävät rakennetuilta; luolat tehdään SDF-generaattorilla. Esikatselut ja dokumentit ovat oheismateriaalia |
| `Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` (.obj/.mtl, ~534 tiedostoa) | Korvattu SDF-generaattorilla; lisenssi epäselvä (⚠️) |
| `assets/Medieval Village MegaKit[Standard]/` (alkuperäinen kansio) | Käytetyt palat on kopioitu kansioon `assets/village/`; loput (~170 palaa) eivät ole käytössä (ei vielä tarvetta), `.gdignore` estää tuonnin |
| `assets/Textured Stylized Trees - May 2020/` | Korvattu Stylized Nature MegaKitillä, lisenssi epäselvä |
| Stylized Nature MegaKitin käyttämättömät mallit (`glTF/`, `FBX/`, `OBJ/`, `Blends/`) | Ei vielä tarvetta: ulkoalueella käytetään vain osaa puista, kasveista ja kivistä |
| `assets/Blends/`, `FBX/`, `OBJ/`, `Icons/` (Quaternius-rekvisiitat) | Ei vielä tarvetta: esineet ja varusteet piirretään proseduraalisesti (primitiivit, vektori-ikonit), valmiita malleja ei ole kytketty |
| `assets/_source/New-goblin.glb`, `Tileset_combined_binary.blend`, `*.blend` | Muunnosten lähdetiedostot (Blender), eivät lataudu pelissä; laattasetin lähde korvattu SDF:llä |
| `assets/converted/golem_clean.glb` | Korvattu käyttäjän pyynnöstä (ulkonäkö ei miellyttänyt). Mallissa on oma luuranko ja omat animaatiot, joten tekninen kytkentä olisi mahdollista |
| `assets/_source/dragon*.dae`, `dragon.obj/.mtl`, `dragon_black.png` | Alkuperäinen Collada/OBJ-lähde (siirretty `_source/`-kansioon 17.11.): korvattu GLB-muunnoksella; `dragon_black.png` on vaihtoehtoinen tekstuuri |
| `assets/Harpy.fbx` | Ei animaatioita (vain luuranko, 27 luuta), tekstuuri puuttuu (viittaa tiedostoon `femaleBody.png`, jota ei ole), ei muunnosta GLB:ksi; käyttöön tarvittaisiin omat animaatiot ja tekstuuri |
| `assets/stone.OBJ`, `assets/tex/` | Korvattu: luolashaderi käyttää ambientCG/Poly Haven -tekstuureja; lähde/lisenssi tuntematon |
| `assets/Preview*.png`, `Preview*.jpg`, `Sample.png`, `License*.txt`, `View Documentation.url`, `Visit Patreon.url` | Esikatselu- ja dokumentaatiotiedostoja, ei pelisisältöä |
| `Dungeon-assets.fbx`: kirjaston muut kuin ladatut osat | Ei vielä tarvetta: kirjasto on kytketty vain osittain (`world/props.gd`) |

**Siivous 17.11.2026:** poistettu kaksoiskappaleet ja toisen moottorin viennit (Bestiary-kit-kansio, Kenney FBX/OBJ-versiot, Medieval-paketin FBX/OBJ, UAL Unity-kansio ja `_RM`-variantti, kasvillisuuden Unity-FBX:t, puupaketin FBX/OBJ, esikatselukuvat ja .url-tiedostot, 2D-kuvasarjat, `dragon-2_80.glb`). Poistetut tiedostot ovat git-historiassa. Dragon-lähdetiedostot siirrettiin kansioon `assets/_source/`. Goblinin WebP-tiedostot jäivät (tuonti vaatii ne). Koodista poistettiin kuollut viittaus puuttuvaan vesiääneen.

## Tekoälyllä generoidut mallit
Tuonti: `python tools/import_generated.py` (kansio `assets/_source/generated/`, sivutiedosto `<nimi>.txt`; alkuperäiset `assets/_source/generated/`, käsitellyt `assets/generated/`, tila `data/generated.json`).

| Malli | Työkalu | Lisenssi / ehdot | Lähdekuva | Luokitus | Käyttö |
|---|---|---|---|---|---|
| Hydra (`Hydra-.glb` -> `generated/hydra.glb`) | TRELLIS.2 (image-to-3D) | Käyttäjän generoima; työkalun malli- ja tulosehdot varmistamatta, projekti ei-kaupallinen (ks. muisti) | käyttäjän oma, ei tallennettu | ⚠️ tarkista ennen julkaisua | proseduraalisesti riggattu, tyylioppaan mukainen matta materiaali |
| Spider Queen (`Spider Queen.glb` -> `assets/_source/used/spider_queen.glb`) | TRELLIS.2 (image-to-3D) | kuten yllä | käyttäjän oma, ei tallennettu | ⚠️ tarkista ennen julkaisua | proseduraalisesti riggattu, tyylioppaan mukainen matta materiaali; 11.12.2026: uusi luuranko kahdeksalla jalkaketjulla (`tools/assets/rig_spider.py` -> `creatures/spider/queen/spider_queen_rigged.glb`), käyttää hämähäkkien proseduraalista kävelyä (`SpiderGait`); alkuperäinen lähde `assets/_source/used/spider_queen.glb` |
| Orc (`Orc.glb` -> `generated/orc.glb`) | meshy AI + TRELLIS.2 | Käyttäjän generoima; työkalun malli- ja tulosehdot varmistamatta, projekti ei-kaupallinen (ks. muisti) | käyttäjän oma, ei tallennettu | ⚠️ tarkista ennen julkaisua | proseduraalisesti riggattu (selkärankaketju), tyylioppaan mukainen matta materiaali |
| Ape monster (`Ape_monster.glb` -> `generated/ape_monster.glb`) | meshy AI + TRELLIS.2 | kuten yllä | käyttäjän oma, ei tallennettu | ⚠️ tarkista ennen julkaisua | proseduraalisesti riggattu (selkärankaketju), tyylioppaan mukainen matta materiaali | Siirretty `assets/_unused/ape/` 23.11. (ei käytössä; ks. `assets/_unused/KARTOITUS.md`).

Entinen merkintä: tällä hetkellä ei tiedossa muuta tekoälyllä generoitua mallia. Jos malli generoidaan (esim. Hugging Facen image-to-3D-työkalut), kirjaa tähän erikseen: työkalu ja versio, mallin lisenssi ja käyttöehdot (sallivatko kaupallisen käytön ja tuloksen omistuksen), lähdekuva ja sen oikeudet. Jos ehtoja ei voi varmistaa, merkitse ⚠️ ja lisää "tarkista ennen julkaisua" CLAUDE.md:n avoimiin tehtäviin. Tyylisääntö: tekoälymalleja ja valmiita assetteja saa käyttää rinnakkain vain, jos yhtenäinen tyyli säilyy (materiaali, värimaailma, mittakaava).

## Tarkistettavaa (käyttäjälle)
- Goblin-mallin alkuperä: onko se tekoälygeneroitu tai ladattu jostain, ja millä lisenssillä? Tämä on tärkein, koska se on pelin pääasset.
- `Dungeon-assets.fbx`, `stone.OBJ`/`tex/`, golem, hämähäkki, patsaat, lohikäärme ja wyvern: mistä ne ovat ja millä lisenssillä?
- Käyttämättömät ❓/⚠️-assetit (laattasetti, kuvasarjat, Harpy, puut) voi poistaa repoista kokonaan, jos lisenssiä ei saa selvitettyä.

## Muuta
- Aloitusnäytössä ja introssa ei ole tippuvaa vettä (poistettu käyttäjän pyynnöstä). Äänet liitetään vain fyysisiin tapahtumiin (askel, isku, osuma, väistö, syöminen, arkku, evoluutio); järjestelmäviesteihin ei ole ääntä.
- Muunnostyökalut: `tools/assets/blend_to_glb.py` (Blender 4.5), `tools/assets/rig_goblin.py`, `tools/assets/export_for_mixamo.py`.

**Äänipaketit 21.11.2026 (`assets/audio/sfx/owner/`, käyttäjän tuoma):** RPG Sound Pack (CC0 1.0; License.txt) ja Fantasy Sound Library (CC BY 3.0, Little Robot Sound Factory; License.txt vaatii nimeämisen, www.littlerobotsoundfactory.com). Valitut äänet tuotu skriptillä `tools/audio/import_owner_sfx.py` (mono 16-bit, hiljaisuus leikattu, RMS tasattu -21 dBFS, huippu enintään -1,5 dBFS); olemassa olevista lyhyistä WAV-äänistä (väistö, iskut, sora-askeleet) tasattiin samoin, pitkiä ja ogg/mp3-ääniä ei ole mitattu eikä tasattu. Kansiossa `owner/` olevia ei käytetä sellaisenaan.


## UI-teema 21.–22.11.2026 (poistettu 22.11.): Kenney UI Pack - Adventure 1.1 ja Fantasy UI Borders 1.0 (CC0 1.0, ✅)
Käytetty 21.–22.11.2026 ennen noir-tyyliin vaihtoa; kaikki alla luetellut kootut kuvat, lähdepaketit (`assets/_source/kenney_UI_kit*_owner/`), vanha teema (`ui/rpg_theme.tres`), `tools/compose_ui.py`, `tools/gen_ui_theme.gd` ja fontit Alegreya Sans, IM Fell English, Crimson Pro ja Jost poistettiin 22.11.2026 (git-historiassa). Nykyinen UI: proseduraaliset tekstuurit ja Cinzel + EB Garamond.
Käytössä Double-resoluutio; vain ruskeat/pergamenttivariantit. Kootut kuvat `assets/ui/` (`tools/compose_ui.py`, lista `assets/ui/kenney_used.txt`), teema `ui/rpg_theme.tres` (`tools/gen_ui_theme.gd`).
- Adventure (`assets/_source/kenney_UI_kit2_owner/PNG/Double/`): button_brown.png, checkbox_brown_cross.png, checkbox_brown_empty.png, panel_brown.png, panel_brown_dark.png, progress_white.png, progress_white_small.png, round_brown.png, scrollbar_brown.png
- Fantasy UI Borders (`assets/_source/kenney_UI_kit_owner/PNG/Double/`): Border/panel-border-001.png, Border/panel-border-010.png, Border/panel-border-015.png, Divider, Panel/panel-001.png, Panel/panel-010.png, Panel/panel-015.png

## Siivous 22.11.2026 (assettien kaksoiskappaleet)
Jokaisen poiston kohdalla varmistettu: ei viittauksia polulla, nimellä, `.import`-uid:llä, sceneissä, datassa eikä ajon aikana koottuina poluina.
- **Poistettu repoista ja levyltä** (yhteensä 719 tiedostoa): `assets/textures/` (kaksoiskappaleita `glTF/`:n tekstuureista ja kuvasarjojen tekstuureja, ei käytössä), `assets/tex/` (kivi-PBR, ks. rivi `stone.OBJ`), `assets/Textured Stylized Trees - May 2020/` (lisenssi ❓), juuren laattasarjat `Claimed*`, `Dirt_*`, `Water_*`, `Connect*`, `Stairs2.*`, `Stairs_spiral_cyl.*` (lisenssi ⚠️, ~700 tiedostoa vähemmän tuotavaa), `assets/generated glb models/` (kaksoiskappale; GLB:t ja `.txt`-sivutiedostot ovat nyt vain `assets/_source/generated/`, `tools/import_generated.py` lukee sieltä).
- **Pois gitistä, levylle jäävät** (`.gitignore`, kuten `_library`): `assets/Medieval Village MegaKit[Standard]/` (käytetyt palat `assets/village/`), `assets/Blends/`, `assets/FBX/`, `assets/OBJ/` (vientimuotoja `glTF/`:n malleista; `.gdignore`).
- **Äänet:** `dodge_2_cc0.wav` palautettu alkuperäiseksi (collapse_1 oli ylikirjoittanut); `telegraph_1–3_cc0.wav` vaihdettu uusiin lähteisiin (RPG Sound Pack: NPC/gutteral beast mnstr8, mnstr6 ja NPC/shade shade1, CC0), koska ne olivat kopioita swing-äänistä.
- **Odottaa UI-vaihdon valmistumista:** Kenney-UI-paketit `assets/_source/kenney_UI_kit_owner/` ja `kenney_UI_kit2_owner/` (sama paketti kahdesti), `assets/ui/` Kenney-pohjat, `rpg_theme.tres`.

## UI-äänet (22.11.2026)
Käyttäjän paketit `assets/audio/sfx/owner/` (UI and system sounds: CC0; RPG Sound Pack: CC0; Fantasy Sound Library: CC BY 3.0, tekijät pelin tekijäluettelossa). Tuonti `tools/audio/import_ui_sfx.py` (AIFF-lukija `tools/audio/aiff_read.py`). Valinnat tehty äänen ominaisuuksista, ei kuuntelemalla.
| `sfx/ui_click_1_cc0.wav` | RPG Sound Pack: interface/interface4 (OpenGameArt); leikattu ja tasattu | – | CC0 1.0 | ✅ | painikkeen painallus (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_click_2_cc0.wav` | RPG Sound Pack: interface/interface5 (OpenGameArt); leikattu ja tasattu | – | CC0 1.0 | ✅ | painikkeen painallus (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_click_3_cc0.wav` | RPG Sound Pack: interface/interface3 (OpenGameArt); leikattu ja tasattu | – | CC0 1.0 | ✅ | painikkeen painallus (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_close_1_by.wav` | Fantasy Sound Library: Inventory_Open_00 käännettynä (Little Robot Sound Factory); alipäästö 4,5 kHz, tasattu | – | CC BY 3.0 | ✅ | ikkunan sulku (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_close_2_cc0.wav` | RPG Sound Pack: inventory/cloth käännettynä (OpenGameArt); alipäästö 4,5 kHz, tasattu | – | CC0 1.0 | ✅ | ikkunan sulku (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_error_1_cc0.wav` | UI and system sounds: Downer01 (OpenGameArt); leikattu 0,35 s, alipäästö 3 kHz, tasattu | – | CC0 1.0 | ✅ | ei mahdollista (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_error_2_cc0.wav` | RPG Sound Pack: interface/interface6 (OpenGameArt); tasattu | – | CC0 1.0 | ✅ | ei mahdollista (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_hover_1_cc0.wav` | RPG Sound Pack: interface/interface1 (OpenGameArt); leikattu 70 ms, alipäästö 4,5 kHz, tasattu | – | CC0 1.0 | ✅ | napin hover (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_hover_2_cc0.wav` | RPG Sound Pack: inventory/wood-small (OpenGameArt); leikattu 70 ms, alipäästö 3,5 kHz, tasattu | – | CC0 1.0 | ✅ | napin hover (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_open_1_by.wav` | Fantasy Sound Library: Inventory_Open_00 (Little Robot Sound Factory, littlerobotsoundfactory.com); leikattu ja tasattu | – | CC BY 3.0 | ✅ | ikkunan avaus (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_open_2_cc0.wav` | RPG Sound Pack: inventory/cloth (OpenGameArt); leikattu, alipäästö 5 kHz, tasattu | – | CC0 1.0 | ✅ | ikkunan avaus (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_reward_1_cc0.wav` | UI and system sounds: Upper01 (OpenGameArt); leikattu 1,3 s, tasattu | – | CC0 1.0 | ✅ | palkinto, uusi taito, tason nousu (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |
| `sfx/ui_reward_2_cc0.wav` | UI and system sounds: Rise05 (OpenGameArt); leikattu 1,2 s, tasattu | – | CC0 1.0 | ✅ | palkinto, uusi taito, tason nousu (UI-ääni, 22.11.; `tools/audio/import_ui_sfx.py`) |

## Uudet käyttäjän paketit 22.11.2026 (`assets/_source/*_owner`, ei vielä käytössä)
Käyttäjä on tarkistanut paketit sopiviksi (CLAUDE.md, avoin 000b); kartoitus ja käyttöönotto tekemättä.
| Paketti | Tekijä | Lisenssi | Tila | Git |
|---|---|---|---|---|
| `character_outfits_owner/` Modular Character Outfits - Fantasy [Standard] (299 Mt) | Quaternius | CC0 1.0 | ✅ ei käytössä (modulaariset hahmovarusteet; ihmismäinen, sopii ulkomaailman ihmisille) | paikallinen varasto (`.gitignore`) |
| `fantasy_races_owner/` Characters - Fantasy Races Kit [Standard] (99 Mt) | Quaternius | CC0 1.0 | ✅ ei käytössä (ilmainen osa 12 hahmosta) | paikallinen varasto |
| `universal_animation_2_owner/` Universal Animation Library 2 [Standard] (71 Mt) | Quaternius | CC0 1.0 | ✅ käytössä 22.11.: vain `UAL2_Standard.glb` kopioitu kansioon `assets/Universal Animation Library 2[Standard]/Unreal-Godot/` (lajien animaatiot, EnemyModel); loput paikallinen varasto | paikallinen varasto (käytetty tiedosto gitissä) |
| `forest_guardian_owner/` (FBX ja tekstuurit, 3,7 Mt) | tekijä kirjaamatta (lisenssitiedostoa ei ole; käyttäjän vahvistus) | CC0 1.0 | ✅ käytössä 4.12.2026: metsätien salin olento (`assets/generated/forest_guardian/`, muunnos `tools/assets/convert_forest_guardian.py`, aseet jätetty pois) | gitissä |
| `lava_elemental_owner/` (FBX ja tekstuuri, 3,9 Mt) | tekijä kirjaamatta (lisenssitiedostoa ei ole; käyttäjän vahvistus) | CC0 1.0 | ✅ käytössä (10.12.: `summons/lava_elemental.fbx`, `lava_texture.png`, riggaus `summons/fire_elemental_rigged.scn`) | gitissä |
| `ui/skill_icons/*.png` (49 ikonia, leikattu `Generated_Owner`-arkeista `tools/assets/slice_skill_icons.py`:llä) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä 22.11.: taitoikonit (kartoitus `data/skill_icons.json`) | gitissä |
| `ui/icon.png`, `ui/icon.ico` (pelin kuvake: ikkuna ja exe; rajattu ja skaalattu lähteestä `assets/_source/Meshy_AI/Icons/Gorbave Icon.png`, 3.12.2026) | tekoälygeneroitu (käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä | gitissä |
| `generated/meshy/*` (10 humanoidia ja 6 hämähäkkiä, lähteet `assets/meshy_work/` paikallisesti) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama; animaatiot Mixamo) | käyttäjän tuotos / Mixamo-ehdot | ✅ käytössä 22.11. | gitissä (käsitelty) |
| `generated/goblin_sturdy/goblin_brute_rigged.scn` + `brute_src_Image_0/1.jpg`, `brute_src_normal.png` (ensimmäisen evoluution Brute, 11.12.2026 uusi malli: käyttäjän riggattu "sturdier goblin", vain hahmo ja luuranko, mallin omat animaatiot pois, tekstuurit 1024 px; `tools/assets/bake_brute2.gd`; lähde `assets/_source/used/Meshy_AI_sturdier_goblin_20261211_animate.glb`) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä | gitissä |
| `ui/loading/load_1..6.png` (latausnäytöt, 1920x1080, lähteet `assets/_source/Meshy_AI/Loading_Screens/` paikallisesti) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä 23.11.: latausnäyttö (`ui/loading_screen.gd`) | gitissä (käsitelty) |
| `audio/intro/*.wav` (intron alkuosan äänet: rummut, laulu, kuiskaus, tuuli, vedenalainen, sydämenlyönti, kuplat, isku; generoitu `tools/audio/gen_intro_audio.py`:llä) | oma tuotos (syntetisoitu) | CC0 | ✅ käytössä 25.11.: intron alkuosa (`ui/intro_prologue.gd`) | gitissä |
| `outdoor_meshy/` Kekäleen leirin 7 mallia (2 asumustelttaa, pieni päällikön teltta, paviljonki, valtaistuin, lippu, nuotio; lähteet `assets/_source/Meshy_AI/` paikallisesti, kevennys 10 000 kolmioon, 512 px) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä 25.11.: leiri (`Outdoor._site_ember_camp`, intron alkuosa) | gitissä (käsitelty) |
| `props_meshy/dwarf_*.glb` (24 kiviesinettä ja rakennetta, kevennetty 4000 kolmioon, 512 px, mitta normalisoitu 1 m; lähteet `assets/_source/Meshy_AI/` paikallisesti) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä pelissä (holvi ja `world/city/`) | gitissä (käsitelty) |
| `props_meshy/necromancer_obelisk.glb`, `necromancer_cauldron.glb` (Necromancer obelisk, Necromancer cauldron; 7.12.2026, kevennys `blender_process.py` 14000 / 4000 kolmiota; lähteet `assets/_source/used/necro_*.glb`) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä r1:n epäkuolleiden pyhäkössä (`world/dens/den_barrow.gd`) | gitissä (käsitelty) |
| `props_meshy/dwarf_ruined_arch.glb`, `dwarf_ruined_floor.glb`, `dwarf_ruined_wall.glb` (kolme verkkoa: Broken, Band, Plain, leikattu Blenderissä samasta paneelista), `dwarf_stone_rubble.glb`, `dwarf_ruined_pillar.glb` (10.12.2026; kevennys 8000–14000 kolmioon, 1024 px; lähteet `assets/_source/used/Meshy_AI_dwarf_*`) | tekoälygeneroitu (Meshy AI, käyttäjän tuottama) | käyttäjän tuotos | ✅ käytössä pelissä (`world/city/`) | gitissä (käsitelty) |
| `city_lite/dwarf_*.glb` (10.12.2026: samojen kivimallien kevyet muodot ilman tekstuureja, `tools/assets/make_city_lite.py`) | johdettu yllä olevista Meshy-malleista | käyttäjän tuotos | ✅ käytössä pelissä (`world/city/dwarf_masonry.gd`) | gitissä |
| `assets/intro_meshy/*.glb` (intron vauva, kädet, kalliokielekkeet, luolan sisäänkäynti) | Meshy AI (käyttäjän generoimat, 25.11.2026) | käyttäjän omistama, tekoälymalli |

## Taito- ja esineikonit (26.11.2026)

| Tiedostot | Lähde | Lisenssi | Tila |
|---|---|---|---|
| `ui/skill_icons/<tunnus>.png` (48) ja `ui/item_icons/<tunnus>.png` (130), leikattu arkeista `assets/_source/Meshy_AI/Icons/` skriptillä `tools/assets/slice_icon_sheets.py` | tekoälygeneroitu (käyttäjän tuottama, Meshy_AI-kansio) | käyttäjän tuotos | ✅ |

## Golemit (26.11.2026)

- Viisi golem-mallia: käyttäjän Meshy AI -generoinnit (`assets/_source/Meshy_AI/Characters/*Golem`), käsitelty `tools/assets/prep_golems.gd` + `tools/assets/bake_autorig.gd`.
- Kuudes golem-malli (kivigolemi, 3.12.2026): käyttäjän Meshy AI -generointi (`assets/_source/Meshy_AI/Characters/Stone_Golem`), sama käsittely (`tools/assets/prep_golems.gd -- ... stone`). ✅ käyttäjän tuotos.

## Epäkuollut nekromantti (3.12.2026)

| Tiedostot | Lähde | Lisenssi | Tila |
|---|---|---|---|
| `assets/generated/necromancer/` (malli, sauva, tekstuurit 4096 -> 1024 px) | Feyloom: Skeleton Necromancer (Unity-paketti, käyttäjän toimittama `assets/_source/Meshy_AI/Characters/Undead_necromancer`), käsitelty `tools/assets/prep_necromancer.gd` | käyttäjän hankkima; lisenssiehdot kirjaamatta (ei-kaupallinen projekti) | ❓ |

- Intron kuvat (`assets/intro/panels/`) terävöitetty ja suurennettu 2x (PIL, 26.11.2026); alkuperäiset `assets/_source/intro_panels_orig/` ja git-historiassa.

- Intron 15 käytössä olevaa piirrosruutua (10.12.2026) · OpenAI ImageGen (sisäänrakennettu työkalu, tarkka mallitunnus ei näy). Hyväksytty vedos piirrostyylin mallina, alkuperäiset leveät ruudut sommittelun mallina. Ruutujen rajaus ja skaalaus Pillowilla alkuperäisiin kuvasuhteisiin.

## Intron lisäkuvat (27.11.2026)

| Tiedostot | Lähde | Lisenssi | Tila |
|---|---|---|---|
| `intro/panels/p15.png`–`p17.png` (alkuperäiset `_source/intro_panels_orig/`, suurennettu 2x ja terävöitetty) | tekoälygeneroitu (käyttäjän tuottama) | käyttäjän tuotos | ✅ |
| `player/skin_goblin_baby.png`, `player/skin_goblin_weak.png` (turkoosi sävytys `tools/assets/make_player_skin.py`) | johdettu vauvamallin (Meshy) ja goblin-mallin tekstuureista | sama kuin lähdemalleilla | ✅ |

## Kyläläiset (28.11.2026)
9 ihmishahmoa (`assets/generated/villagers/`): käyttäjän Meshy AI -mallit (lähde `assets/_source/Meshy_AI/Characters/Villagers/`), riggaus `tools/assets/bake_autorig.gd` UAL-luurankoon. ✅ (käyttäjän omat generoinnit).

## Huppu ja viitta (29.11.2026)
`assets/generated/hood/hood.glb`, `cloak.glb`: käyttäjän Meshy AI -mallit (lähde `assets/_source/Meshy_AI/Characters/Hood/`). ✅ (käyttäjän omat generoinnit).

## Eläinmallit (29.11.2026)
`assets/animals/*.fbx`: Quaternius (quaternius.com), CC0 1.0. Paketit: Animal Pack Vol.2 (susi), Easy Animated Enemy Pack (rotta, käärme), Farm Animals Animated (hevonen, lehmä, lammas). ✅

## Hiukkastekstuurit (8.12.2026)

- `vfx/fireball_loop.png`, `fire_burst.png`, `venom_loop.png`, `venom_splash.png`, `red_mist_loop.png`, `bloodlust_loop.png` (10.12.) · OpenAI ImageGen (sisäänrakennettu työkalu, tarkka mallitunnus ei näy), käyttäjä teki Codexilla; 4x4 ruudukko, 16 ruutua, pienennetty 1024 px:ään; alkuperäiset `_source/used/vfx/`.
- `vfx/roots.png` (10.12.) · OpenAI ImageGen (sisäänrakennettu työkalu, tarkka mallitunnus ei näy), käyttäjä teki Codexilla; kohdistus Pillowilla; 4x4 ruudukko, 16 ruutua, pienennetty 1024 px:ään; alkuperäinen `_source/used/vfx/`.
- `vfx/web_patch.png`, `ground_flame.png`, `dirt_burst.png`, `burrow_mound.png`, `drain_mote.png`, `crystal_shard.png`, `shard_burst.png`, `bone_stir.png`, `shadow_puff.png`, `hit_flesh/shell/bone/stone/spirit.png` (11.12.) · tekoäly (OpenAI Codex), käyttäjä teetti; Codex renderöi ruudut itse; 4x4 ruudukko, 16 ruutua, 1024 px; alkuperäiset ja kehotteet `_source/used/vfx/`.
- `vfx/fire_particle.png`, `vfx/impact_dust.png` ja `vfx/smoke_particle.png` · OpenAI ImageGen (sisäänrakennettu työkalu), Codex projektia varten. Neljä läpinäkyvää ruutua tekstuuria kohti, tuonti 1024 pikseliä ja mipmapit. Kunkin pohjana aiempi vastaava hiukkastekstuuri.
- Tulen generointikehote. Use case: stylized-concept. Production game texture atlas, square RGBA with actual transparency, perfect uniform 2 columns by 2 rows, exactly one isolated sprite centered in each equal square quadrant. Preserve at least 12% of each tile as fully transparent padding on all sides; nothing crosses a quadrant boundary. Invisible grid, no labels, no border, no scene, no shadows or floor. All four sprites have balanced scale, consistent rendering style, and distinct silhouettes. The attached image is a style and palette reference for one particle; the output is a new four-cell atlas. Match its hand-painted broad faceted planes suitable for a dark low-poly fantasy game. These are simultaneous variations, not an animation sequence. All cells are individual upright fires, each with a wide low amber base aligned around the lower quarter of its own tile and a small pale gold interior. Top left is a broad low fork leaning left; top right is a tall thin hook leaning right; bottom left is a compact double tongue with a low hot core; bottom right is a split angular lick with a dominant straight middle tip. Restrained burnt orange and amber, softly shaded wide facets. No outline, photographic noise, smoke, or embers.
- Pölyn generointikehote. Use case: stylized-concept. Production game texture atlas, square RGBA with actual transparency, perfect uniform 2 columns by 2 rows, exactly one isolated sprite centered in each equal square quadrant. Preserve at least 12% of each tile as fully transparent padding on all sides; nothing crosses a quadrant boundary. Invisible grid, no labels, no border, no scene, no shadows or floor. All four sprites have balanced scale, consistent rendering style, and distinct silhouettes. The attached image is a style and palette reference for one particle; the output is a new four-cell atlas. Match its hand-painted broad faceted planes suitable for a dark low-poly fantasy game. These are simultaneous variations, not an animation sequence. All cells are compact horizontal clouds of fine stone dust, centered in their own tile around the midpoint, about 72% tile width. Top left is a broad spreading bank; top right is an irregular twin billow trailing left; bottom left is a soft higher lobe breaking at its edges; bottom right is a flattened rug of small angular folds trailing right. Use subdued taupe and warm gray, softly fading transparent edges and base. No drawn rocks, gritty speckle, pointed explosions, or bright accents.
- Savun generointikehote. Use case: stylized-concept. Production game texture atlas, square RGBA with actual transparency, perfect uniform 2 columns by 2 rows, exactly one isolated sprite centered in each equal square quadrant. Preserve at least 12% of each tile as fully transparent padding on all sides; nothing crosses a quadrant boundary. Invisible grid, no labels, no border, no scene, no shadows or floor. All four sprites have balanced scale, consistent rendering style, and distinct silhouettes. The attached image is a style and palette reference for one particle; the output is a new four-cell atlas. Match its hand-painted broad faceted planes suitable for a dark low-poly fantasy game. These are simultaneous variations, not an animation sequence. All cells are translucent rising wisps of charcoal-gray smoke with warm gray faceted folds, about 72% of their own tile height. Top left is a short hook folding left; top right is a split wisp of two unequal curling arms; bottom left is a long narrow single plume leaning right; bottom right is a broader layered plume opening sideways. Soft opacity, soft transparent edges. No sparks, fire, white glow, outlines, grain, or dark background matte.

| `city_reliefs/*.png` (kääpiökaupungin seinäreliefit ja normaalikartat) | oma, generoitu `tools/assets/gen_reliefs.py` | CC0 | ✅ |

11.12.2026, kaksi Meshy AI -mallia (käyttäjän omat generoinnit, lähteet `assets/_source/used/`): `assets/generated/demons/ash_fiend_*` (Meshy "demon with body covered in lava scales", `tools/assets/blender_process.py` humanoid + `tools/assets/bake_autorig.gd` rigid, Ash Fiend) ja `assets/generated/beasts/magma_elder.glb` (Meshy "Emberback Drake", `tools/assets/rig_lizard.py -x`, tekstuuri 1024 px, Magma Gecko Elder). ✅ (käyttäjän omat generoinnit).
`assets/props_meshy/magma_pile.glb`: käyttäjän Meshy AI -malli "E19 Rocha Magma" (lähde `assets/_source/used/`, `tools/assets/blender_process.py` object 6000 kolmiota, 1024 px), gecko-kotien laavakasa. ✅ (käyttäjän oma generointi).
