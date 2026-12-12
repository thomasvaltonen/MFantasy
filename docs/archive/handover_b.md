# Luovutus B -> A (23.11.2026)

B lopetti; A jatkaa kaikilla alueilla. Tämä tiedosto on B:n luovutuslista (voi poistaa, kun asiat on hoidettu).

## Koodi ja haarat
- Kaikki B:n työ on haarassa `agent-b2` (worktree `../mfantasy-b2`), viimeinen commit 5bd364f. Main (2479de7) on sen esivanhempi, joten `git merge --ff-only agent-b2` onnistuu. Haara `agent-b` (`../mfantasy-b`) on vanhalla commitilla ce62a99 eikä sisällä uutta työtä; sen voi poistaa.
- Testitilanne: koko sarja ajettu commitille 79f356e (fast 123/124, audit 13/13, slow 232/234; epäonnistuneet `test_rarity` aikakatkaisu kuormassa sekä slow-ryhmän `test_room_security` ja `test_ecology` ("yöllä päivälaji lepää"), jotka läpäisivät yksinään). Commitit 6838c40, ce1c861 ja 5bd364f (latausnäyttö, aloitusruutu, mallituonti) testattu vain fast-ryhmällä (123/124, `test_rarity` sama kuormakatkaisu). Koko sarja ennen vientiä ajamatta.
- `build/gorbave.exe` ei ole päivitetty 23.11. klo 02:04 jälkeen. Vientiä ei tehty eikä mitään pushattu.
- Testikopio `../mfantasy-b-test` on 5bd364f:ssä ilman muutoksia (vain untracked .uid-tiedostoja); A poistaa. Testilukko `.git/mfantasy-test.lock` on jäänyt kaatuneen prosessin (37676) jäljiltä ja vapautuu automaattisesti.

## Ei gitissä olevat lähteet (B:n worktreessä `../mfantasy-b`, ei commitoitu)
- `assets/_source/Meshy_AI/` (58 kohdetta, ~1,5 Gt): käyttäjän Meshy-lähteet. Käsitellyt versiot ovat jo gitissä: `assets/props_meshy/` (24 kivimallia, kevennetty, EI vielä käytössä: sijoittelu ja mittakaava `props.json`/alueissa), `assets/ui/loading/` (6 latausnäyttökuvaa, käytössä), `assets/generated/meshy/`. Lähteet säilytetään paikallisina (`.gitignore` agent-b2:ssa kattaa kansion). Alakansio `Loading_Screens/` on jo käytetty.
- `assets/Icons/Generated_Owner/` (4 taitoikoniarkkia): jo leikattu (`tools/assets/slice_skill_icons.py`), käytössä; säilytä varalla.
- `assets/_source/Ape_monster_meshy_AI_&_trellis_2.glb` ja `Orc_meshy_AI_&_trellis_2.glb`: jo tuotu (`assets/generated/`), säilytä lähteinä.
- Seurantatiedostot (`.uid`) ja `debug/output/ui_ref/`, `debug/output/ui_shots/` -kuvat ovat paikallisia viitekuvia; eivät kuulu gittiin.
- Käyttäjä aikoo tuoda lisää ulkoalueen assetteja (puut, kylän esineet, maaston koristeet) samaan kansioon: tuonti `blender_process.py` (`object`-tyyppi: 4000 kolmiota, 512 px, 1 m) kuten kivimalleille (skripti `/tmp/bp/run.sh`-tyyliin: Blender `-b --python tools/assets/blender_process.py -- <glb> <ulos> object <raportti.json>`), kirjaus `assets/CREDITS.md`.

## Avoimet B:n tehtävät (luovutetaan)
| Tehtävä | Tila | Tarkistamatta pelissä |
|---|---|---|
| Latausnäyttö (`ui/loading_screen.gd`, kytkentä `world/world.gd`) | tehty, commitoitu | ajoitus, näkyykö oikeassa latauksessa, häipyminen |
| Aloitusruudun tausta (pelin luola kameralennolla, vinjetti) | tehty, commitoitu; kirjattu TEHTAVAT.md "Työn alla" | tummuus/luettavuus, vastaako vanhaa ilmettä; siirrä Tehty-kohtaan käyttäjän hyväksynnän jälkeen |
| 24 kivimallia (`assets/props_meshy/`) | tuotu | ei kytketty; kokoluokat 1 m normalisoitu, skaalaus ja sijoittelu puuttuvat |
| Pelaajan muotojen (evoluutio) kytkentä Meshy-malleihin (`player.gd`) | tekemättä | muoto -> malli -kartoitus |
| `lizard_1` kevennys, `Reptile_base.glb` tuomatta | tekemättä | — |
| Iskuajoitukset (`strike_at`, `attack_len`) kolmelle lajille: arvauksia | tehty arvauksilla (`models.json`) | tuntuma pelissä |
| HUD:n häivytys intron jälkeen | tekemättä | — |
| Valikkotekstien koko 720p | tekemättä | — |
| Omat avainkehysanimaatiot (rinnanpaukutus, karjaisu) | tekemättä | — |
| Esineikonien tyylivalinta | odottaa käyttäjää | — |

## Pelissä tarkistamatta (viimeiset muutokset)
- Intron ja pelin sauma (sama kuva intron lopussa ja pelin alussa; mitattu 1,4 % ero), Mixamo-animaatiot kaikilla kaksijalkaisilla, apinan retarget, pelaajan ja harvinaisten yksilöiden näkyvän valon poisto (pimeys on OK -linja), latausnäyttö, aloitusruudun tausta.

## F8-bugiraportit (`%APPDATA%\Godot\app_userdata\gorbave\bugreports\*\report.json`)
- Tilat: Odottaa vahvistusta 29, Avoin 14, Korjattu tarkistettu 10, tila tyhjä 30. "Korjattu, tarkistamatta pelissä": 0.
- Viennin 23.11. 02:04 jälkeen tehdyt korjaukset (intron sauma, apinan malli, animaatiot, valot) eivät ole raporteissa merkittyinä; merkitse (`debug/bugs/bug_mark.tscn`) viennin jälkeen "Odottaa vahvistusta", jos vastaavia raportteja löytyy.

## Muuta
- CLAUDE.md:n säännöt kahdesta agentista (A/B, omat worktreet, integrointilukko) kannattaa yksinkertaistaa, kun B on poistettu.
- Muistissa: käyttäjä haluaa pimeyden pelissä (ei valoja hahmoille), spoilerisuodatus vain chatissa, projekti ei-kaupallinen.
