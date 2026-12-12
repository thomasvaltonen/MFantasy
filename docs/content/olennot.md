# Läsnäolo, taistelun hinta ja kommunikointi

Siirretty data/CLAUDE.md:stä sellaisenaan 12.12.2026 (siivous). Nämä ovat sisällön sääntöjä: lue tämä ennen kuin muutat seuraavia: `presence.json`, `survival.json`, lajin `communicates`-lippu.

## Läsnäolon syy (data/presence.json)
- Jokaisella viholliselle on syy ja ankkuri; ketään ei lisätä maailmaan ilman niitä. Uusi syy: rivi `reasons` (ankkurityyppi, käytös, Arvioinnin teksti). Uusi pesän ulkopuolinen tapahtuma: rivi `events` (ehto ehtokielellä, `stat`-lähteet pressure, hunger, at_war, ruined; viive ja kesto tunteina) ja syy, jonka ankkuri on olemassa maailmassa (muuten tapahtumaa ei synny). Pidä Arvioinnin tekstit lyhyinä ja järjestelmätasoisina.
- Tarkista bottiajojen syyjakauma (`debug/runs/bot_run.tscn`, `debug/runs/eco_run.tscn`) ja `tests/test_presence.gd` jokaisen muutoksen jälkeen.

## Taistelun hinta ja välttely (data/survival.json)
- Kaikki taistelun hinnan, levon, takaa-ajon sitkeyden ja lajien etujen luvut ovat `survival.json`:issa. Uudelle lajille: sitkeys (`chase.species_tenacity`), mahdollinen etu (`species_advantages`; edut ovat harvinaisia, ja jokaisella edulla on oltava vastakeino ja ennakkovaroitus vähintään 0,8 s). Jokaiselle läsnäolon syylle on oltava rivi `chase.reasons`.
- Ennakkovaroitus (`telegraph_time`) on vähintään 0,55 s tavallisille ja 0,5 s jättiläisille, ja iskun ponnahdus ei saa ylittää pelaajan juoksunopeutta kertaa ennakkovaroitus (`tests/test_survival.gd`). Aluesuunnittelussa jokaisella luolalla on oltava matalia ahtaita käytäviä (säde enintään 1,9 m) ja suojaa antavia seiniä.

## Kommunikointi
- Vain harvat älykkäät, sosiaaliset lajit saavat `communicates: true` (`ecology.json`); kaikki muut ovat käytöstä (hyökkää, väistää, pakenee, jättää rauhaan). Älä lisää dialogia lajille ilman selvää syytä kommunikoida; pomot ja pedot eivät puhu. Lipun saava laji tarvitsee ryhmittymän.
