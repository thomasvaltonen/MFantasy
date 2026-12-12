# UI-äänet

Tilanne 22.11.2026: kaikki kuusi UI-ääntä on tuotu käyttäjän paketeista (`tools/audio/import_ui_sfx.py`, CREDITS.md-osio "UI-äänet"), joten `ui_hover`, `ui_click`, `ui_open`, `ui_close`, `ui_error` ja `ui_reward` soivat. Valinnat on tehty äänen ominaisuuksien perusteella (kesto, taajuus, verhokäyrä), ei kuuntelemalla: **arvioi korvalla** ja vaihda tarvittaessa lähde `SETS`-taulukossa ja aja skripti uudelleen. Tasot: `data/audio.json` (`gain_db`).

| Tunnus | Milloin | Lähde ja käsittely |
|---|---|---|
| `ui_hover` (2) | hiiri painikkeen päälle | RPG interface1 ja inventory/wood-small, 70 ms, pehmennetty alipäästöllä, hiljaisin (-10 dB) |
| `ui_click` (3) | painikkeen painallus | RPG interface4, interface5, interface3 |
| `ui_open` (2) | ikkunan avaus | Fantasy Sound Library Inventory_Open_00 (CC BY), RPG cloth (alipäästö) |
| `ui_close` (2) | ikkunan sulku | samat äänet käännettyinä, lyhyempinä ja pehmennettyinä |
| `ui_error` (2) | ei mahdollista (disabloitu painike) | UI and system sounds Downer01 (pehmennetty, 0,35 s), RPG interface6 (matala, tylppä) |
| `ui_reward` (2) | palkinto, uusi taito, tason nousu | UI and system sounds Upper01 ja Rise05, 1,2–1,3 s |

Käyttämättä jäi UI and system sounds: Alarm (6 s), Coin01, FX01, FX02, Rise01–04, 06, 07; Fantasy Sound Library: Menu_Select_00, Jingle_Achievement/Lose/Win, Pickup_Gold, Spell, Trap; RPG interface2 sekä inventory-äänet (coin, bottle, metal ym.). Mahdollisia: Jingle_Lose kuolemaruutuun, Jingle_Achievement evoluutioon, Coin01 poiminnalle.

Sävy: hillitty, lämmin ja matala; puuta, nahkaa, pergamenttia ja himmeää metallia; ei kirkkaita tai sähköisiä ääniä.
