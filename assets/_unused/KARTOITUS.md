# Käyttämättömät assetit (assettienhallinta)

Tämä kansio (`assets/_unused/`, `.gdignore` pitää sen pois tuonnista ja viennistä) sisältää assetit, jotka on poistettu pelin käytöstä mutta jotka halutaan säilyttää. Jokaisesta käyttämättömästä assetista on tässä tiedostossa perustelu, miksi se ei ole käytössä.

Säännöt (ks. CLAUDE.md, Assettienhallinta):
- Kun asset poistetaan käytöstä, se siirretään tänne (`git mv`), siihen viittaavat datarivit tallennetaan kansioon (esim. `ape/poistetut_datarivit.json`) ja tämän tiedoston käsin kirjoitettuun osaan lisätään rivi (mikä, milloin, miksi, miten palautetaan).
- Kun asset otetaan takaisin käyttöön, se siirretään takaisin ja rivi poistetaan.
- `python tools/audit_assets.py --check` tarkistaa, että kaikki käyttämättömät assetit ovat tässä kartoituksessa; `--write` päivittää generoidun osan (alapuolella).

## Käsin kirjoitettu: tähän kansioon siirretyt assetit

### ape/ (apinan malli, siirretty 23.11.2026)
Käyttäjän päätös: apina "haudataan", koska se näyttää oudolta riippumatta animaatiosta (kolme versiota kokeiltu). Laji poistettiin pelistä (ekologia, ryhmittymä, aloitusalueen laiduntaja, äänet, asennot, mallit); poistetut datarivit ovat tiedostossa `ape/poistetut_datarivit.json`.

| Tiedosto | Mikä | Miksi ei käytössä |
|---|---|---|
| `ape/ape_monster.glb` (+ `_Image_0.jpg`) | Versio 3: lähdemalli (Trellis) uudelleenriggattuna omalla luurangolla ja omilla animaatioilla (`tools/rig_ape.py`), 22 k kolmiota | Liike näytti käyttäjästä oudolta (jalat, asento) useista säädöistä huolimatta; työ pysäytettiin. |
| `ape/ape_monster_static.glb` (+ `_Image_0.jpg`) | Versio 0: kevennetty staattinen malli (12 k kolmiota, ilman rigiä) | Korvattu rigatuilla versioilla; lähde riggaukseen. |
| `ape/ape_monster_rigged.scn` | Versio 2: UAL-luurankoon automaattiriggattu malli (`tools/bake_autorig.gd`) | Iskuasento vääntyi ja kaatuminen venytti mallin rikki (UAL-animaatioiden siirto sopimattomiin mittasuhteisiin). |
| `ape/ape_strength_2.scn` (+ `_a.jpg`, `_n.jpg`) | Versio 1: käyttäjän Meshy-malli (Ape_Strenght_2), Mixamo-riggi, jaettu animaatiokirjasto | Meshyn tekemät animaatiot ovat rikki; jaetun kirjaston klipit sortuivat hunnun mittasuhteilla (asento kasaan). |
| `ape/poistetut_datarivit.json` | Lajin kaikki datarivit (ekologia, mallit, ääni, asennot, ryhmittymän jäsenyys, aloitusalueen laiduntaja w8, generoinnin kirjaukset) | Poistettu pelin datasta; tallessa palautusta varten. |

Palautus: `git mv` tiedostot takaisin `assets/generated/` (versiot 0, 2, 3) ja `assets/generated/meshy/` (versio 1), lisää `poistetut_datarivit.json`:n rivit takaisin vastaaviin data-tiedostoihin, `--import`, aja testit. Lähdemalli (`assets/_source/generated/Ape_monster.glb`) ja riggaustyökalu (`tools/rig_ape.py`) ovat ennallaan.

<!-- GENEROITU: tools/audit_assets.py --write; älä muokkaa käsin tämän rivin alapuolella -->

## Pelissä käyttämättömät assetit, jotka ovat vielä `assets/`-kansiossa (automaattinen luettelo 2026-11-23)

Yhteensä 415 tiedostoa, 124 Mt. Perustelut tulevat säännöistä tiedostossa `tools/audit_assets.py` (`REASONS`); tarkenna sääntöä, jos perustelu on epätarkka.

### assets (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/Harpy.fbx` | 0.3 Mt | Käyttämätön FBX-malli: tekstuurit puuttuvat eikä lajia ole kytketty. |

### assets/Icons (83 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/Icons/Arrow.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Arrow_Golden.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Axe_Double.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Axe_Double_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Axe_Small.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Axe_Small_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Backpack.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Bag.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book1_Closed.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book1_Open.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book2_Closed.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book2_Open.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book3_Closed.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book3_Open.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book4_Closed.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Book4_Open.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Bow_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Bow_Wooden.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Chalice.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Coin.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Coin_Skull.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Coin_Star.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crown.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crown2.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal1.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal1_Damaged.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal2_Damaged.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal3.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal3_Damaged.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal4.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Crystal5_Damaged.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Dagger.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Dagger_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Dart_Golden.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Gold_Ingots.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Hammer_Double_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Heart.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Heart_Broken.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Heart_Half.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Key1.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Key2.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Key3.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Key4.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Padlock.png` | 0.1 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Parchment.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion10_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion10_Filled.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion11_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion11_Filled.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion1_Empty.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion1_Filled_Blue.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion1_Filled_Red.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion2_Empty.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion3_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion3_Filled.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion4_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion4_Filled.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion5_Empty.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion5_Filled.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion6_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion6_Filled.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion7_Empty.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion7_Filled.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion8_Empty.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion8_Filled.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion9_Empty.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Potion9_Filled.png` | 0.6 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring1.png` | 0.3 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring2.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring3.png` | 0.6 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring4.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring5.png` | 0.5 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring6.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Ring7.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Skull.png` | 0.7 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Snowflake1.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Snowflake2.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Snowflake3.png` | 0.4 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Star.png` | 0.6 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Sword.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Sword_Big.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Sword_Big_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |
| `assets/Icons/Sword_Golden.png` | 0.2 Mt | Käyttäjän kuvakepaketin raakakuva. Vain osa on valittu esineiden kuvakkeiksi (`data/item_icons.json`); kansion `.gdignore` pitää loput poissa tuonnista ja viennistä. Varasto uusille esineille. |

### assets/Icons/Generated_Owner (4 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/Icons/Generated_Owner/Meshy_AI_Endurance and Defense Skill Icons.png` | 1.4 Mt | Meshy-kuvakearkki, josta taitoikonit on leikattu (`tools/slice_skill_icons.py`); lähde säilytetään uusintaleikkausta varten. |
| `assets/Icons/Generated_Owner/Meshy_AI_Senses and Stealth Skill Icons.png` | 1.5 Mt | Meshy-kuvakearkki, josta taitoikonit on leikattu (`tools/slice_skill_icons.py`); lähde säilytetään uusintaleikkausta varten. |
| `assets/Icons/Generated_Owner/Meshy_AI_Spores Magic and Movement Icons.png` | 1.3 Mt | Meshy-kuvakearkki, josta taitoikonit on leikattu (`tools/slice_skill_icons.py`); lähde säilytetään uusintaleikkausta varten. |
| `assets/Icons/Generated_Owner/Meshy_AI_Strikes and Strength Skill Icons.png` | 1.6 Mt | Meshy-kuvakearkki, josta taitoikonit on leikattu (`tools/slice_skill_icons.py`); lähde säilytetään uusintaleikkausta varten. |

### assets/Models/Textures (2 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/Models/Textures/variation-a.png` | 0.0 Mt | Ei viittausta koodissa tai datassa (automaattitarkistus). Tarkista ennen poistoa; jos tarpeeton, siirrä `assets/_unused/`-kansioon. |
| `assets/Models/Textures/variation-b.png` | 0.0 Mt | Ei viittausta koodissa tai datassa (automaattitarkistus). Tarkista ennen poistoa; jos tarpeeton, siirrä `assets/_unused/`-kansioon. |

### assets/Universal Animation Library[Standard]/Unreal-Godot (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard_RM.glb` | 7.6 Mt | Animaatiokirjaston muu tiedostomuoto/versio; käytössä on Godot-versio (`UAL1_Standard.glb`, `UAL2_Standard.glb`). |

### assets/audio/sfx/owner/Fantasy Sound Library (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/Fantasy Sound Library/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/Fantasy Sound Library/Mp3 (28 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Ambience_Cave_00.mp3` | 1.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Dragon_Growl_00.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Dragon_Growl_01.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Goblin_00.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Goblin_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Goblin_02.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Goblin_03.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Goblin_04.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Inventory_Open_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Inventory_Open_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Jingle_Achievement_00.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Jingle_Lose_00.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Jingle_Win_00.mp3` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Menu_Select_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Pickup_Gold_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Pickup_Gold_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Pickup_Gold_02.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Pickup_Gold_03.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Pickup_Gold_04.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Spell_00.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Spell_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Spell_02.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Spell_03.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Spell_04.mp3` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Trap_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Trap_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Trap_02.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps (18 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_02.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_03.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_04.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_05.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_06.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_07.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_08.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Dirt_09.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_00.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_01.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_02.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_03.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_04.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_05.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_06.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Mp3/Footsteps/Footstep_Water_07.mp3` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/Fantasy Sound Library/Wav (27 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Ambience_Cave_00.wav` | 14.7 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Dragon_Growl_00.wav` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Dragon_Growl_01.wav` | 0.6 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Goblin_00.wav` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Goblin_01.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Goblin_02.wav` | 0.4 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Goblin_03.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Goblin_04.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Inventory_Open_01.wav` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Jingle_Achievement_00.wav` | 1.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Jingle_Lose_00.wav` | 1.7 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Jingle_Win_00.wav` | 2.9 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Menu_Select_00.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Pickup_Gold_00.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Pickup_Gold_01.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Pickup_Gold_02.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Pickup_Gold_03.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Pickup_Gold_04.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Spell_00.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Spell_01.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Spell_02.wav` | 0.9 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Spell_03.wav` | 1.6 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Spell_04.wav` | 0.9 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Trap_00.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Trap_01.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Trap_02.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps (18 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_00.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_01.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_02.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_03.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_04.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_05.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_06.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_07.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_08.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Dirt_09.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_00.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_01.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_02.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_03.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_04.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_05.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_06.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/Fantasy Sound Library/Wav/Footsteps/Footstep_Water_07.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/beetle (4 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/beetle/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/beetle/bite-small.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/beetle/bite-small2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/beetle/bite-small3.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/giant (6 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/giant1.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/giant2.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/giant3.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/giant4.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/giant/giant5.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast (14 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr1.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr10.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr11.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr12.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr13.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr14.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr15.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr3.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr4.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr5.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr7.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/gutteral beast/mnstr9.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/misc (2 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/misc/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/misc/wolfman.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre (6 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/ogre1.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/ogre2.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/ogre3.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/ogre4.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/ogre/ogre5.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/shade (15 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade10.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade11.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade12.wav` | 0.4 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade13.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade14.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade15.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade2.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade3.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade4.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade5.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade6.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade7.wav` | 0.4 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade8.wav` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/shade/shade9.wav` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/NPC/slime (11 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime1.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime10.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime3.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime4.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime5.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime6.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime7.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime8.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/NPC/slime/slime9.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/battle (10 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/battle/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/magic1.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/spell.wav` | 0.9 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/swing2.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/swing3.wav` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/sword-unsheathe.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/sword-unsheathe2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/sword-unsheathe3.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/sword-unsheathe4.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/battle/sword-unsheathe5.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/interface (2 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/interface/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/interface/interface2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/inventory (9 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/beads.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/bubble.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/bubble2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/chainmail2.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/metal-ringing.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/metal-small1.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/metal-small2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/inventory/metal-small3.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/misc (8 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/misc/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/burp.wav` | 0.3 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random1.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random2.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random3.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random4.wav` | 0.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random5.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/RPG Sound Pack/misc/random6.wav` | 0.1 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/RPG Sound Pack/world (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/RPG Sound Pack/world/.DS_Store` | 0.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/audio/sfx/owner/UI and system sounds (10 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/audio/sfx/owner/UI and system sounds/Alarm.aif` | 2.0 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Coin01.aif` | 0.7 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/FX01.aif` | 0.6 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/FX02.aif` | 1.2 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise01.aif` | 0.5 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise02.aif` | 0.4 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise03.aif` | 0.4 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise04.aif` | 0.9 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise06.aif` | 0.7 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |
| `assets/audio/sfx/owner/UI and system sounds/Rise07.aif` | 0.7 Mt | Käyttäjän äänipaketin alkuperäistiedosto. Peliin on tuotu tasattu versio tuontiskriptillä (`tools/import_owner_sfx.py`) tai tiedostoa ei ole valittu; tunnusta ei ole kytketty tapahtumaan (`data/audio.json`). Varasto uusille äänille. |

### assets/cemetery (6 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/cemetery/bones_1_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/cemetery/bones_2_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/cemetery/bones_group_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/cemetery/coffin_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/cemetery/crate_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/cemetery/lamp_001_ColorPalette2.png` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |

### assets/converted (1 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/converted/golem_clean.glb` | 0.9 Mt | Vanha malli- tai tekstuuriversio: korvattu tuodulla ja käsitellyllä mallilla. |

### assets/glTF (3 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/glTF/Leaf_Pine.png` | 0.1 Mt | Luonnonpaketin tekstuuri, joka ei kuulu käytössä oleviin malleihin (ulkoalueen puut ovat nykyään Meshy-malleja). |
| `assets/glTF/Leaves_GiantPine_C.png` | 0.1 Mt | Luonnonpaketin tekstuuri, joka ei kuulu käytössä oleviin malleihin (ulkoalueen puut ovat nykyään Meshy-malleja). |
| `assets/glTF/Rocks_Desert_Diffuse.png` | 2.1 Mt | Luonnonpaketin tekstuuri, joka ei kuulu käytössä oleviin malleihin (ulkoalueen puut ovat nykyään Meshy-malleja). |

### assets/monsters (8 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/monsters/imp_T_Imp_BaseColor_1.png` | 1.3 Mt | Ei viittausta koodissa tai datassa (automaattitarkistus). Tarkista ennen poistoa; jos tarpeeton, siirrä `assets/_unused/`-kansioon. |
| `assets/monsters/imp_T_Imp_Emissive.png` | 0.0 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |
| `assets/monsters/imp_T_Imp_Normal.png` | 4.3 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |
| `assets/monsters/imp_T_Imp_ORM.png` | 2.7 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |
| `assets/monsters/puglin_T_Puglin_BaseColor_1.png` | 1.1 Mt | Ei viittausta koodissa tai datassa (automaattitarkistus). Tarkista ennen poistoa; jos tarpeeton, siirrä `assets/_unused/`-kansioon. |
| `assets/monsters/puglin_T_Puglin_Emissive.png` | 0.0 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |
| `assets/monsters/puglin_T_Puglin_Normal.png` | 3.7 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |
| `assets/monsters/puglin_T_Puglin_ORM.png` | 2.7 Mt | Mallin lisätekstuuri (normaali-, ORM- tai emissiivinen kartta), jota käytössä oleva materiaali ei käytä (tyylioppaan mukaan mattapinta ilman kuvakarttoja). |

### assets/props (11 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/props/kenney_barrel-open.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_barrel.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_bedroll.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_box-large.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_box.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_bucket.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_resource-planks.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_resource-wood.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_tent-canvas.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_tent.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/props/kenney_workbench.glb` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |

### assets/props_meshy (72 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/props_meshy/dwarf_broken_stone_pillar.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_broken_stone_pillar_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_broken_stone_pillar_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_cobblestone_floor_tile.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_cobblestone_floor_tile_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_cobblestone_floor_tile_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_fallen_ruins.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_fallen_ruins_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_fallen_ruins_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_guardian_statue.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_guardian_statue_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_guardian_statue_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_open_stone_chest.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_open_stone_chest_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_open_stone_chest_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_altar.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_altar_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_altar_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_arch.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_arch_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_arch_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_barrel.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_barrel_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_barrel_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bench.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bench_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bench_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bowl.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bowl_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_bowl_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_brazier.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_brazier_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_brazier_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_chest.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_chest_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_chest_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_door_frame.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_door_frame_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_door_frame_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_fire_pit.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_fire_pit_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_fire_pit_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_jar.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_jar_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_jar_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pedestal.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pedestal_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pedestal_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pillar.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pillar_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_pillar_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_sarcophagus.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_sarcophagus_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_sarcophagus_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_staircase.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_staircase_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_staircase_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_table.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_table_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_table_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_torch_bracket.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_torch_bracket_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_torch_bracket_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_urn.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_urn_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_urn_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_wall.glb` | 0.2 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_wall_Image_0.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_wall_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_workbench_anvil.glb` | 0.3 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_workbench_anvil_Image_0.jpg` | 0.1 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |
| `assets/props_meshy/dwarf_stone_workbench_anvil_Image_2.jpg` | 0.0 Mt | Kivipaketti (Meshy), tuotu 23.11. Ei vielä sijoitettu: odottaa luolien kivityylin vientiä ja `props.json`-rooleja (aloitusalueen laajennus, vaihe 3-4). |

### assets/ui/skill_icons (11 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/ui/skill_icons/endurance_00.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/senses_05.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/senses_06.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/senses_07.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/senses_14.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/spores_04.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/spores_06.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/spores_07.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/spores_08.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/strikes_01.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |
| `assets/ui/skill_icons/strikes_05.png` | 0.1 Mt | Varakuva: ei kartoitettu millekään taidolle (`data/skill_icons.json`); käyttäjän Meshy-arkeista leikattu ylijäämä. |

### assets/village_kit (20 tiedostoa)

| Tiedosto | Koko | Perustelu |
|---|---|---|
| `assets/village_kit/Materials_Modular_Village.mtl` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Barrel_1.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Barrel_1_Open.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Barrel_2.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Boat_1.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Broom.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Cart_1.obj` | 0.2 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Cart_1_Barrels.obj` | 0.5 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Cart_1_Hay.obj` | 0.4 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Crate_1.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Crate_1_Open.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Hay_1.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Ladder_1.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Lamp_Street.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Well_1.obj` | 0.2 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Prop_Well_Dirt.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Stone_Curb_1.obj` | 0.1 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Stone_Pillar.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Stone_Wall_1.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
| `assets/village_kit/Wood_Post_Large.obj` | 0.0 Mt | Esinepaketin (Kenney/KayKit/muu) esine, jota ei ole sijoitettu mihinkään; paketin loput esineet ovat käytössä. |
