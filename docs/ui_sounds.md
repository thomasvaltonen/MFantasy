# UI-äänet (tarvittavat, tekemättä)

Koodi kutsuu näitä tunnuksia (`Sfx.play`), ja puuttuva ääni ohitetaan hiljaa. Tiedostot nimetään `assets/audio/sfx/<tunnus>_<n>_<lisenssi>.wav` (ks. CLAUDE.md, Äänet). Paikkaääniä ei ole käytössä.
Yleistunnelma: hillitty, lämmin ja matala; puuta, nahkaa, pergamenttia ja himmeää metallia; ei kirkkaita tai sähköisiä ääniä. Kaikki lyhyitä ja hiljaisia (-24...-18 dBFS huippu), 2–3 pientä variaatiota hoveriin ja klikkiin.

| Tunnus | Milloin | Tunnelma ja kesto |
|---|---|---|
| `ui_hover` | hiiri painikkeen päälle | erittäin pehmeä, lyhyt (40–70 ms) nahan/puun napautus tai paperin kahahdus; ei saa väsyttää, kun hiirellä pyyhkäisee monen napin yli |
| `ui_click` | painikkeen painallus | täyteläisempi puinen tai nahkainen "tuk" (80–120 ms), vähän matalampi kuin hover |
| `ui_open` | ikkuna/valikko/kartta/loot aukeaa | pehmeä pergamentin tai nahkaläpän avautuminen, nouseva (150–250 ms) |
| `ui_close` | ikkuna sulkeutuu | sama ääni laskevana ja hiukan lyhyempänä (120–180 ms) |
| `ui_error` | ei mahdollista (disabloitu painike, ei riitä pisteitä) | matala, tylppä, kaksiosainen "tump" ilman särkyneen tuntua (120–180 ms) |
| `ui_reward` | palkinto, uusi taito, tason nousu | lämmin kaksi- tai kolmisävelinen nouseva kilahdus (puinen marimba tai himmeä kello), 400–700 ms, hännässä pieni kaiku |
