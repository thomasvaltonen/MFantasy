# UI-assettitarpeet (tekemättä)

Koodi toimii ilman näitä (korvaavat tekstit käytössä); lisää kun ehdit.

| Tarve | Missä | Tila nyt | Tyyli |
|---|---|---|---|
| TEHTY 22.11. (Meshy-ikonit, `data/skill_icons.json`): Taitoikonit (yksi per aktiivinen taito: kiihko, tömäys, syöksyisku, itiöpurske ym.), 48x48 px, läpinäkyvä tausta | HUD:n taitoruudut (`ui/hud.gd` `_update_hotbar`) | taidon nimi himmeänä ruudun alalaidassa | yksinkertainen kirkas symboli tummalla pohjalla; vain taidon luonteen väri (ks. mittapuu `docs/plans/ui/reference/ui_v3b_tausta.html`: pieni hehku ruudun taustassa, symboli vaalea), ei useita värejä |
| Sama ikonisarja esine- ja varustekuvakkeille hahmovalikossa (myöhemmin) | `ui/item_icon.gd` | proseduraalinen vektoriikoni | sama tyyli |

