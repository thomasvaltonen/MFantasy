# Assettien lähteet ja lisenssit

**Linja (17.11.2026):** kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta jokaisen assetin lisenssi kirjataan tähän, jotta tiedetään, mitkä pitää vaihtaa ennen julkista tai kaupallista julkaisua (ilmainen Steam-julkaisu harkinnassa).

Luokitus: ✅ sallii kaupallisen käytön / ⚠️ vain ei-kaupallinen tai epäselvä / ❓ lähde tuntematon (lisenssiä ei voi vahvistaa; älä oleta). Luokitus perustuu pakettien mukana tuleviin lisenssitiedostoihin tai alla mainittuun lähteeseen, ei arvauksiin.

## Yhteenveto
Riviä (lisenssiluokka): ✅ 12 · ⚠️ 1 · ❓ 8. Ennen julkaisua on selvitettävä tai vaihdettava kaikki ⚠️ ja ❓ -rivit (ks. "Tarkistettavaa").

## Taulukko (lähteet, lisenssit ja käyttö)

Sarake "Käytössä" kertoo, ladataanko tiedosto pelin ajossa (koodi, data tai kohtaus viittaa siihen). Tarkempi erittely käyttämättömistä on alempana.

| Asset | Tekijä / lähde | Lisenssi | Luokka | Käytössä | Sijainti |
|---|---|---|---|---|---|
| Modular Cave Kit 1.0 (81 GLB-palaa, esikatselut, Overview.html) | Kenney (kenney.nl) | CC0 1.0 | ✅ | ei: tyyli ei sovi, korvattu SDF-generaattorilla (luonnonmuotoiset luolat; modulaariset palat näyttivät rakennetuilta) | `assets/Models/`, `assets/Previews/`, `Overview.html` |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 | ✅ | kyllä (osittain: vain `UAL1_Standard.glb`; muut tiedostot ei, ks. alla) | `assets/Universal Animation Library[Standard]/` |
| Bestiary – Dungeon Monsters Kit [Standard] | Quaternius | QAL v1.0 (kaupallinen käyttö sallittu) | ✅ | kyllä (osittain: `assets/monsters/`:iin kopioidut 2 mallia; alkuperäinen kit-kansio ei) | `assets/monsters/`, `assets/Bestiary - Dungeon Monsters Kit[Standard]/` |
| Medieval Village MegaKit [Standard] | Quaternius | CC0 1.0 | ✅ | kyllä (osittain: 20 palaa ja tekstuurit kopioitu kansioon `assets/village/`; alkuperäinen kansio ei, `.gdignore` pitää sen tuonnin ulkopuolella) | `assets/village/`, `assets/Medieval Village MegaKit[Standard]/` |
| Stylized Nature MegaKit [Standard] (68 mallia: `glTF/`, kasvillisuus kansioissa `FBX/`, `OBJ/`, `Blends/`; tekstuurit `textures/`) | Quaternius (lisenssi `assets/License_Standard.txt`) | CC0 1.0 | ✅ | kyllä (osittain: glTF-mallit puut, ruoho ja pienkasvillisuus ulkoalueella; muut ei) | `assets/glTF/`, `assets/textures/` |
| Rekvisiittakirjasto (`Blends/`, `FBX/`, `OBJ/`, `Icons/`, `License.txt`) | Quaternius | CC0 1.0 | ✅ | ei: ei tarvetta (varusteet piirretään proseduraalisesti ja ikonit vektoreina; mallien käyttöä ei ole toteutettu) | `assets/Blends/`, `FBX/`, `OBJ/`, `Icons/` |
| Textured Stylized Trees – May 2020 (`Blends/`, `Textures/`, `Preview.jpg`) | Lähde ja lisenssi kirjaamatta | – | ❓ | ei: Stylized Nature MegaKit korvaa sen, lisenssi epäselvä | `assets/Textured Stylized Trees - May 2020/` |
| Fontit Cinzel, Alegreya Sans, IM Fell English, Crimson Pro, Jost (`assets/fonts/`) | Google Fonts (github.com/google/fonts) | SIL Open Font License 1.1 (OFL) | ✅ | kyllä (IM Fell English ja Crimson Pro käytössä; Cinzel, Alegreya Sans ja Jost vain `debug/ui_options/`-kuvissa) | `assets/fonts/` |
| UI-tekstuurit (nahka, pergamentti, painikkeet) | Generoitu proseduraalisesti (`tools/gen_ui_theme.gd`), oma työ | – (ei kolmannen osapuolen sisältöä) | ✅ | kyllä | `assets/ui/` |
| Kivitekstuurit Rock030, Gravel021 | ambientCG | CC0 1.0 | ✅ | kyllä | `assets/rock/` |
| Kivitekstuuri dark_rock_02 | Poly Haven | CC0 1.0 | ✅ | kyllä | `assets/rock/` |
| Maasto: aerial_grass_rock (ruoho), coast_sand_01 (hiekka) | Poly Haven | CC0 1.0 | ✅ | kyllä | `assets/rock/` |
| Kivitekstuurit Rock022, dry_river_pebbles | ambientCG, Poly Haven | CC0 1.0 | ✅ | ei: ei tarvetta (kolme tekstuuria riittää lattialle, seinälle ja katolle) | `assets/rock/` |
| Äänitehosteet (`*.ogg`, `*.wav`: isku, osuma, askel, kello, plop, arkku, kangas) | rubberduck "100 CC0 SFX" 1 ja 2, "RPG Sound Pack" (OpenGameArt) | CC0 1.0 | ✅ | kyllä (kaikki äänitiedostot käytössä) | `assets/audio/sfx/` |
| `dark-ambient.wav`, `dark-ambient-2.wav` | Käyttäjän lisäämä; lähde ja lisenssi tuntemattomat | – | ❓ | kyllä | `assets/audio/sfx/` |
| Goblin (`New-goblin.glb`, riggattu `tools/rig_goblin.py`:llä) | Käyttäjän lisäämä; lähde kirjaamatta, mahdollinen tekoälygenerointi ei tiedossa | – | ❓ | kyllä (`goblin.glb`); `goblin_Image_*.webp`, `monsters/New-goblin_*.webp` ja `_source/New-goblin.glb` ei: tuonnin jäänteitä ja lähdetiedosto | `assets/goblin/`, `assets/monsters/`, `assets/_source/` |
| `Dungeon-assets.fbx` + `texture.png` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | kyllä (osittain: kirjaston ~100 osasta ladataan vain osa) | `assets/Dungeon-assets.fbx`, `assets/texture.png` |
| `stone.OBJ` + `tex/` (kivi-PBR-tekstuurit) | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: korvattu ambientCG/Poly Haven -tekstuureilla (luolashaderi käyttää niitä) | `assets/stone.OBJ`, `assets/tex/` |
| Muunnetut mallit: `dragon-2_79b.glb` + `dragon.png`, `spider.glb` + `spider.png` | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta | – | ❓ | kyllä | `assets/converted/`, `assets/dragon.png`, `assets/spider.png` |
| Muunnetut mallit `wyvern.glb` + `wyvern.png`, `demon_statue.glb`, `knightStanding.glb` | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta | – | ❓ | kyllä (kytketty 17.11.2026) |
| Muut muunnetut mallit ja lähteet (`golem_clean.glb`, `_source/`) | Käyttäjän lisäämät; lähde kirjaamatta | – | ❓ | ei (ks. alla) | `assets/converted/`, `assets/_source/`, juuren `dragon*`, `wyvern.png` |
| Laattasetti (`Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` `.obj`/`.mtl`) | Käyttäjän lisäämä; polku viittaa OpenDungeons-tilesetteihin, lisenssiä ei varmistettu | – | ⚠️ | ei: korvattu SDF-generaattorilla (laatoista tehdyt luolat näyttivät rakennetuilta, ks. docs/decisions.md) | assets-juuri |
| `Harpy.fbx` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: ei riggiä/animaatioita pelin luurankoon eikä mallimääritystä datassa | `assets/Harpy.fbx` |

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
| `assets/rock/Rock022_*`, `dry_river_pebbles_*` | Ei vielä tarvetta: kolme tekstuuria riittää lattialle, seinälle ja katolle |
| `assets/Preview*.png`, `Preview*.jpg`, `Sample.png`, `License*.txt`, `View Documentation.url`, `Visit Patreon.url` | Esikatselu- ja dokumentaatiotiedostoja, ei pelisisältöä |
| `Dungeon-assets.fbx`: kirjaston muut kuin ladatut osat | Ei vielä tarvetta: kirjasto on kytketty vain osittain (`world/props.gd`) |

**Siivous 17.11.2026:** poistettu kaksoiskappaleet ja toisen moottorin viennit (Bestiary-kit-kansio, Kenney FBX/OBJ-versiot, Medieval-paketin FBX/OBJ, UAL Unity-kansio ja `_RM`-variantti, kasvillisuuden Unity-FBX:t, puupaketin FBX/OBJ, esikatselukuvat ja .url-tiedostot, 2D-kuvasarjat, `dragon-2_80.glb`). Poistetut tiedostot ovat git-historiassa. Dragon-lähdetiedostot siirrettiin kansioon `assets/_source/`. Goblinin WebP-tiedostot jäivät (tuonti vaatii ne). Koodista poistettiin kuollut viittaus puuttuvaan vesiääneen.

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
