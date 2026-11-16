# Assettien lähteet ja lisenssit

**Linja (17.11.2026):** kaikki vapaasti käytettävät ja ei-kaupalliset lisenssit kelpaavat, mutta jokaisen assetin lisenssi kirjataan tähän, jotta tiedetään, mitkä pitää vaihtaa ennen julkista tai kaupallista julkaisua (ilmainen Steam-julkaisu harkinnassa).

Luokitus: ✅ sallii kaupallisen käytön / ⚠️ vain ei-kaupallinen tai epäselvä / ❓ lähde tuntematon (lisenssiä ei voi vahvistaa; älä oleta). Luokitus perustuu pakettien mukana tuleviin lisenssitiedostoihin tai alla mainittuun lähteeseen, ei arvauksiin.

## Yhteenveto
Riviä (lisenssiluokka): ✅ 9 · ⚠️ 1 · ❓ 8. Ennen julkaisua on selvitettävä tai vaihdettava kaikki ⚠️ ja ❓ -rivit (ks. "Tarkistettavaa").

## Taulukko (lähteet, lisenssit ja käyttö)

Sarake "Käytössä" kertoo, ladataanko tiedosto pelin ajossa (koodi, data tai kohtaus viittaa siihen). Tarkempi erittely käyttämättömistä on alempana.

| Asset | Tekijä / lähde | Lisenssi | Luokka | Käytössä | Sijainti |
|---|---|---|---|---|---|
| Modular Cave Kit 1.0 (81 GLB-palaa, esikatselut, Overview.html) | Kenney (kenney.nl) | CC0 1.0 | ✅ | ei: tyyli ei sovi, korvattu SDF-generaattorilla (luonnonmuotoiset luolat; modulaariset palat näyttivät rakennetuilta) | `assets/Models/`, `assets/Previews/`, `Overview.html` |
| Universal Animation Library [Standard] | Quaternius | CC0 1.0 | ✅ | kyllä (osittain: vain `UAL1_Standard.glb`; muut tiedostot ei, ks. alla) | `assets/Universal Animation Library[Standard]/` |
| Bestiary – Dungeon Monsters Kit [Standard] | Quaternius | QAL v1.0 (kaupallinen käyttö sallittu) | ✅ | kyllä (osittain: `assets/monsters/`:iin kopioidut 2 mallia; alkuperäinen kit-kansio ei) | `assets/monsters/`, `assets/Bestiary - Dungeon Monsters Kit[Standard]/` |
| Medieval Village MegaKit [Standard] (937 tiedostoa) | Quaternius | CC0 1.0 | ✅ | ei: tyyli ei sovi (ulkorakennukset; peli sijoittuu luoliin); kansiossa `.gdignore`, joten Godot ei edes tuo sitä | `assets/Medieval Village MegaKit[Standard]/` |
| Rekvisiittakirjasto (`Blends/`, `FBX/`, `OBJ/`, `Icons/`, `License.txt`) | Quaternius | CC0 1.0 | ✅ | ei: ei tarvetta (varusteet piirretään proseduraalisesti ja ikonit vektoreina; mallien käyttöä ei ole toteutettu) | `assets/Blends/`, `FBX/`, `OBJ/`, `Icons/` |
| Textured Stylized Trees – May 2020 (+ `glTF/`, `FBX (Unity)/`, `textures/`, `License_Standard.txt`) | Lähde ja lisenssi kirjaamatta | – | ❓ | ei: tyyli/ympäristö ei sovi (ulkokasvillisuus; luolissa ei ole tarvetta) ja lisenssi epäselvä | `assets/Textured Stylized Trees - May 2020/`, `assets/glTF/`, `assets/FBX (Unity)/`, `assets/textures/` |
| Kivitekstuurit Rock030, Gravel021 | ambientCG | CC0 1.0 | ✅ | kyllä | `assets/rock/` |
| Kivitekstuuri dark_rock_02 | Poly Haven | CC0 1.0 | ✅ | kyllä | `assets/rock/` |
| Kivitekstuurit Rock022, dry_river_pebbles | ambientCG, Poly Haven | CC0 1.0 | ✅ | ei: ei tarvetta (kolme tekstuuria riittää lattialle, seinälle ja katolle) | `assets/rock/` |
| Äänitehosteet (`*.ogg`, `*.wav`: isku, osuma, askel, kello, plop, arkku, kangas) | rubberduck "100 CC0 SFX" 1 ja 2, "RPG Sound Pack" (OpenGameArt) | CC0 1.0 | ✅ | kyllä (kaikki äänitiedostot käytössä) | `assets/audio/sfx/` |
| `dark-ambient.wav`, `dark-ambient-2.wav` | Käyttäjän lisäämä; lähde ja lisenssi tuntemattomat | – | ❓ | kyllä | `assets/audio/sfx/` |
| Goblin (`New-goblin.glb`, riggattu `tools/rig_goblin.py`:llä) | Käyttäjän lisäämä; lähde kirjaamatta, mahdollinen tekoälygenerointi ei tiedossa | – | ❓ | kyllä (`goblin.glb`); `goblin_Image_*.webp`, `monsters/New-goblin_*.webp` ja `_source/New-goblin.glb` ei: tuonnin jäänteitä ja lähdetiedosto | `assets/goblin/`, `assets/monsters/`, `assets/_source/` |
| `Dungeon-assets.fbx` + `texture.png` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | kyllä (osittain: kirjaston ~100 osasta ladataan vain osa) | `assets/Dungeon-assets.fbx`, `assets/texture.png` |
| `stone.OBJ` + `tex/` (kivi-PBR-tekstuurit) | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: korvattu ambientCG/Poly Haven -tekstuureilla (luolashaderi käyttää niitä) | `assets/stone.OBJ`, `assets/tex/` |
| Muunnetut mallit: `dragon-2_79b.glb` + `dragon.png`, `spider.glb` + `spider.png` | Käyttäjän lisäämät `.blend`-lähteet; lähde kirjaamatta | – | ❓ | kyllä | `assets/converted/`, `assets/dragon.png`, `assets/spider.png` |
| Muut muunnetut mallit ja lähteet (ks. alla) | Käyttäjän lisäämät; lähde kirjaamatta | – | ❓ | ei (ks. alla) | `assets/converted/`, `assets/_source/`, juuren `dragon*`, `wyvern.png` |
| Laattasetti (`Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` `.obj`/`.mtl`) | Käyttäjän lisäämä; polku viittaa OpenDungeons-tilesetteihin, lisenssiä ei varmistettu | – | ⚠️ | ei: korvattu SDF-generaattorilla (laatoista tehdyt luolat näyttivät rakennetuilta, ks. docs/decisions.md) | assets-juuri |
| `Harpy.fbx` | Käyttäjän lisäämä; lähde kirjaamatta | – | ❓ | ei: ei riggiä/animaatioita pelin luurankoon eikä mallimääritystä datassa | `assets/Harpy.fbx` |

## Käyttämättömät assetit ja tekninen syy

Päivitetty 17.11.2026 hakemalla viittauksia koodista, datasta ja kohtauksista (`res://assets/...`, `models.json`, `sfx.gd`, `props.gd`). Debug-kohtaukset (`debug/`) eivät lasketa käytöksi.

| Tiedosto / kansio | Tekninen syy |
|---|---|
| `assets/Models/` (Kenney-luolapalat), `Previews/`, `Overview.html`, `Visit Kenney.url` | Tyyli ei sovi: modulaariset laatikkopalat näyttävät rakennetuilta; luolat tehdään SDF-generaattorilla. Esikatselut ja dokumentit ovat oheismateriaalia |
| `Dirt_*`, `Claimed_*`, `Water_*`, `Connect*`, `Stairs*` (.obj/.mtl, ~534 tiedostoa) | Korvattu SDF-generaattorilla; lisenssi epäselvä (⚠️) |
| `assets/Medieval Village MegaKit[Standard]/` | Tyyli ei sovi (ulkorakennukset); `.gdignore`-tiedosto estää tuonnin |
| `assets/Textured Stylized Trees - May 2020/`, `glTF/`, `FBX (Unity)/`, `textures/` | Tyyli/ympäristö ei sovi (kasvillisuus), lisenssi epäselvä; `glTF/` ja `FBX (Unity)/` ovat pakettien erillisiä vientimuotoja |
| `assets/Blends/`, `FBX/`, `OBJ/`, `Icons/` (Quaternius-rekvisiitat) | Ei vielä tarvetta: esineet ja varusteet piirretään proseduraalisesti (primitiivit, vektori-ikonit), valmiita malleja ei ole kytketty |
| `assets/Universal Animation Library[Standard]/`: `UAL1_Standard_RM.glb`, `Unity/`, `Unreal-Godot`-kansion muut tiedostot, `Godot_Setup.png`, `Unity_Setup.png`, `README.txt` | `_RM` on juuriliikevariantti, peli ohjaa liikkeen itse; Unity-vienti väärä moottori; muut ovat ohjetiedostoja |
| `assets/Bestiary - Dungeon Monsters Kit[Standard]/` | Kaksoiskappale: käytetyt GLB-mallit on kopioitu kansioon `assets/monsters/`; kit-kansion FBX (Unity), GLB ja tekstuurivariantit 2–3 eivät ole käytössä |
| `assets/monsters/New-goblin_0.webp`, `New-goblin_1.webp`, `assets/goblin/goblin_Image_0.webp`, `goblin_Image_1.webp` | Tuonnin jäänteitä: tekstuurit on upotettu GLB:hen PNG:nä (WebP aiheutti virheen), erilliset tiedostot eivät ole käytössä |
| `assets/_source/New-goblin.glb`, `Tileset_combined_binary.blend`, `*.blend` | Muunnosten lähdetiedostot (Blender), eivät lataudu pelissä; laattasetin lähde korvattu SDF:llä |
| `assets/converted/golem_clean.glb` | Korvattu: golem-vihollinen käyttää UAL-yhteensopivaa luurankomallia; tämä malli ei jaa luurankoa, joten UAL-animaatiot eivät toimi (ei omia animaatioita) |
| `assets/converted/wyvern.glb`, `wyvern.png` | Ei vielä tarvetta: muunnos valmis, mutta mallia ei ole kytketty `models.json`:iin |
| `assets/converted/dragon-2_80.glb` | Toinen versio samasta mallista; `dragon-2_79b.glb` valittu käyttöön |
| `dragon.dae`, `dragon_attack.dae`, `dragon_die.dae`, `dragon_idle.dae`, `dragon_walk.dae`, `dragon.obj`, `dragon.mtl`, `dragon_black.png` | Alkuperäinen Collada/OBJ-lähde: korvattu GLB-muunnoksella (sidottu verkko ja animaatiot upotettu); `dragon_black.png` on vaihtoehtoinen tekstuuri |
| `assets/converted/demon_statue.glb`, `knightStanding.glb` | Sisustusrekvisiitta, jota ei ole kytketty (SDF-luolien sisustus tehdään muilla keinoilla), ei riggiä eikä animaatioita |
| `assets/spider/` (esirenderöidyt kuvasarjat ATTACK/IDLE/WALK) | Vanhentunut 2D-muoto; 3D-malli `spider.glb` on käytössä |
| `assets/Harpy.fbx` | Ei riggiä/animaatioita pelin luurankoon eikä muunnosta GLB:ksi, ei mallimääritystä datassa |
| `assets/stone.OBJ`, `assets/tex/` | Korvattu: luolashaderi käyttää ambientCG/Poly Haven -tekstuureja; lähde/lisenssi tuntematon |
| `assets/rock/Rock022_*`, `dry_river_pebbles_*` | Ei vielä tarvetta: kolme tekstuuria riittää lattialle, seinälle ja katolle |
| `assets/Preview*.png`, `Preview*.jpg`, `Sample.png`, `License*.txt`, `View Documentation.url`, `Visit Patreon.url` | Esikatselu- ja dokumentaatiotiedostoja, ei pelisisältöä |
| `Dungeon-assets.fbx`: kirjaston muut kuin ladatut osat | Ei vielä tarvetta: kirjasto on kytketty vain osittain (`world/props.gd`) |

**Huom.:** koodissa on viittaus tiedostoon `assets/audio/sfx/loop_water_01.ogg`, jota ei ole repossa (poistettu käyttäjän pyynnöstä). Koodi käyttää silloin synteettistä varaäänta, joten viittaus on vaaraton mutta jäänne.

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
