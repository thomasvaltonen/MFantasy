# Suunnitelma: luola kokonaisuutena (sovitut linjat 27.11.2026)

Tila: **V1–V6 toteutettu 28.11.2026 (V4 vain aloitusalueella), pelitestaamatta.** Oletukset `docs/core/kysymykset.md` 12–28. Päätökset: `docs/core/decisions.md` (kolme merkintää 27.11.). Sisältää sisältönimiä: älä lainaa chatiin.

## Linjat
1. Yhtään aluetta ei lukita.
2. Ulos pääsee heti, mutta se on vaikeaa; peli ei ohjaa sinne. Ei uloskäynnin vartijaa, lähellä vain asuu vaarallinen olento omine tarpeineen.
3. Ei vaikeusportaita: lajit elävät siellä, missä niiden elinympäristö on.
4. Jättiläiseen voi törmätä heti alussa. Se ei välitä pienestä, ellei tämä mene liian lähelle tai ärsytä sitä: syö, kulkee tai nukkuu. Pelaaja näkee koon, tuntee tärinän ja ehtii perääntyä; iholle menevä kuolee.
5. Voitettavuus koon mukaan:

| Koko | Alussa | Myöhemmin |
|---|---|---|
| Pieni | voitettavissa varoen | helppo |
| Pelaajan kokoinen | vain oveluudella (yllätys, yksi kerrallaan) | reilu taistelu |
| Iso | kierretään | valmistautuneena, ympäristöä hyödyntäen |
| Jättiläinen | katsotaan kaukaa | loppupeli, silloinkin oveluudella |

6. Vaara kerrotaan ensisijaisesti ympäristöllä; tekstivihje kertoo, mitä goblin aistii, kerran.

Ei kuulu tähän: ison varhainen kaataminen erityismekaniikalla (avoin), alueiden korkeusjärjestys (hylätty), tunnusmerkit suunnistukseen (ei vielä käsitelty).

## Lähtötilanne koodissa (tarkistettu 27.11.)
- Jättiläiset (3: kaksi r3:ssa, yksi r5:ssä) ovat `dormant` ja heräävät `presence.wake_radius` 9 m:ssä. Herättyään ne ovat aggressiivisia (ei `temper`-kenttää), näkevät 30–40 m, niillä ei ole reviirirajaa ja kaksi niistä juoksee 5,5 m/s (pelaaja 4,6, vauva noin 3,9). Perääntyminen ei siis nyt onnistu.
- `_notice` ja `take_hit` kutsuvat `roar()`, joka hälyttää koko heimopesän.
- Aloitusalueella ja r2:ssa ei ole jättiläistä.
- Siirtymäehtoja on kolme: r2→r4 (`tier`), r3→r5 (`dark_sight`), r3→r6 (`large_killed`). `tests/slow/test_world_state.gd` vaatii vähintään kolme.
- `monsters.json` `size`: vain `large` ja `giant`; pieniä ja pelaajan kokoisia ei erotella.

## Vaiheet (jokaisen jälkeen peli on pelattava)

### V1. Jättiläisen käytös
- Data `monsters.json` jättiläisille: `temper: "indifferent"` ja `attention`-lohko: `notice_m` (kääntää päätään), `warn_m` (pysähtyy, ääni, tärähdys), `anger_m` (hyökkää), `anger_hold_s`, `give_up_m` / `leash_m`.
- `enemy.gd`: uusi temper `_can_notice_player`- ja `_update_alert`-poluissa. Hyökkäys vain: pelaaja `anger_m`:n sisällä yli `anger_hold_s`, osuma, heitetty kivi tai irtokivi osuu, ruokailun tai kätkön häirintä. Melu yksin ei riitä.
- Rauhoittuminen: pelaaja `give_up_m`:n päässä tai näköyhteys poikki → palaa puuhaansa. `anger_m` on pieni suhteessa runkoon, `warn_m` selvästi sitä suurempi.
- Puuhat nukkumisen lisäksi: syöminen ja lyhyt kulkureitti kotitilassa (data `giants[]`: `routine`). `dormant`-herätys 9 m:ssä korvataan tällä.
- Heimopesä: `roar()` vain suuttuessa, ei pelkästä huomaamisesta.
- Tärinä ja askeleet: nykyiset `_tick_steps` ja `presence`-vihjeet; varmista, että ne toimivat myös kulkiessa ja tuntuvat etäisyyden mukaan.
- Testit: uusi `tests/slow/test_giant_indifference.gd` (pelaaja `warn_m`:ssä ei laukaise; `anger_m`:ssä laukaisee viiveellä; perääntyminen lopettaa); `test_tribes.gd` päivitys.
- Pelitesti (käyttäjä, noin 10 min): tuntuuko iso olento välinpitämättömältä, ehtiikö pois, pelottaako.

### V2. Ensikohtaaminen alussa
- Vähintään yksi jättiläinen on kohdattavissa varhain, ilman käsikirjoitusta: kotitila, jota sivuaa luonteva kulkureitti ja josta näkee sen kaukaa ja korkealta tai suojasta. Sinne ja takaisin on perääntymisreitti, johon jättiläinen ei mahdu.
- **Avoin (kysy käyttäjältä):** aloitusalueelle vai naapurialueelle. Oletus: naapurialue; olemassa oleva jättiläinen siirretään, määrä ei muutu.
- Muutos `tools/gen_regions.js` + `spaces.json`; sen jälkeen `bake_sites`, proppitarkistus, kuvat pelaajan kuvakulmasta.

### V3. Lukot pois ja tie ulos
- Poista kolmen siirtymän `requires` (generaattori) ja päivitä `test_world_state.gd` (ei yhtään `requires`-ehtoa). Ehtotuki `transition.gd`:ssä saa jäädä.
- Mittaa reitti alusta ulos (matka, mitä sen varrella asuu). Uloskäynnin lähelle vaarallinen asukas omine rutiineineen (ruoka, lepo, kulku), jolloin sen poissa ollessa tai nukkuessa pääsee ohi. Ei seiso oviaukolla.
- Jokaisella kovalla alueella sisäänkäynnin lähellä perääntymistila (ahdas kohta tai paluu siirtymään ennen reagointietäisyyttä).
- Ulkoalue: tarkista, että heikko pelaaja selviää siirtymän ympäristössä ja että tarina- ja kyläsisältö ei oleta vahvaa muotoa.
- Voiton ehto (kaikki jättiläiset) säilyy; `large_killed`-viittaukset tarkistetaan.
- Testit: `test_world_state`, `test_world_flow`, `test_connectivity`.

### V4. Sijoittelu elinympäristön mukaan
- Kartoita lajit alueittain ja etsi vaikeuden mukaan tehdyt kasaumat (`ecology.json`, `spaces.json`, `equipment_tier`, testit `test_no_scaling`, `test_strong_creatures`).
- Perustele jokaisen lajin paikka vedellä, ruoalla, suojalla ja tilalla; siirrä vain perustellusti. Alkuun myös yksittäisiä isoja, heikkojen viereen, kierrettävästi (pieni leash, selvä perääntyminen).
- Aloitusalue ensin; muut vasta käyttäjän hyväksynnän jälkeen.
- Varusteiden alueporras (`equipment_tier`): **avoin**, ei päätetty.

### V5. Kokoluokat ja tasapaino
- `monsters.json`: lisää jokaiselle lajille `size_class` (`small` / `peer` / `large` / `giant`).
- Mittari (laajennus `debug/runs/bot_run.tscn`:ään tai oma skripti): voittotodennäköisyys ja kestettyjen osumien määrä muodoittain jokaista luokkaa vastaan, reilu taistelu ja yllätysisku erikseen.
- Tavoitteet taulukosta: alussa pieni voitettavissa muutaman virheen varalla; pelaajan kokoinen häviää reilussa, kaatuu yllätyksellä yksittäisenä; iso ei kaadu; myöhemmin portaittain. Luvut ehdotetaan mittauksen jälkeen, ei etukäteen.
- Testi: nopea testi, joka tarkistaa rajat datasta.

### V6. Vaaran kertominen
- Ympäristö ensin: jäljet, jäännökset, äänet ja mittakaava kovien olentojen reviirin rajalla (nykyiset proput ja äänet).
- `data/hints.json`: muutama aistivihje (uusi tila `ui/hints.gd`:ään, esim. `near:giant`), kerran per peli, ei käskyjä.

## Järjestys ja arvio
V1 → V2 → V3 → V4 → V5 → V6. V1 ennen V3:a, jotta avatut reitit eivät johda takaa-ajaviin jättiläisiin. V5 voi alkaa mittauksella milloin vain. Suurin työ: V4 ja V5; V1 keskikokoinen; V3 pieni paitsi uloskäynnin sijoittelu.
Testaus CLAUDE.md:n testisäännöillä (muutoksen testit; koko sarja vain ennen vientiä).

