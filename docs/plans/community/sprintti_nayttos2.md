# Sprintti: näytös II, ensimmäinen yhteisöpolku läpi (suunnitelma 4.12.2026 klo 00)

Perusta: käyttäjän visio ja päätökset `docs/plans/community/suunnitelma_nayttos2.md` (Päätökset 1–4), decisions.md 3.12. Tämä tiedosto saa sisältää sisältötietoa (käyttäjä ei lue md-tiedostoja); chattiin ei sisältönimiä.

## Tavoite
Yksi pystyleikkaus käyttäjän järjestyksessä: **checkpoint ulos -> paikka -> leiri -> ensiasukkaat -> yksi palvelu -> yksi ekosysteemivaikutus -> ensimmäinen päätös vallan kasvaessa.** Yhteinen tekninen perusta (yksi `community`-tila, yksi datatiedosto), jonka päälle toinen polku tulee myöhemmin ilman uutta järjestelmäpakettia.

Rajat (päätökset): ei resurssilaskureita UI:ssa, ei ruudukkorakentamista, ei seuraajia (asukkaat kävelevät leiriin omasta syystään ja pysyvät siellä), ei "valitse johtaja" -hetkeä, ei jatkuvaa autosavea checkpointin nimissä.

## Nykytila, johon rakennetaan (luettu koodista 4.12.)
- **Kuolema** (`GameState._on_player_died` -> `_reset_slot`, `hud._restart_now` -> `restart_after_death`): pyyhkii tallenteen ja aloittaa uuden maailman (päätös 25.11.). **Tallennus** (26.11.): ajoittain 180 s välein turvallisena hetkenä (`World._tick_save`, `GameState.save_if_safe`) vain jatkamista varten; lepo ja evoluutio kutsuvat `autosave()`. `respawn_at_checkpoint()` on olemassa (lukee tallenteen) mutta käytössä vain testissä.
- **Ensimmäinen ulostulo**: `World._enter_region` -> `run.discovered["first_exit"]` -> `_first_exit_scene` (viestisarja, laskuri `left_cave`). Checkpointin luonteva koukku.
- **Asema kylässä**: `core/quests.gd` `standing/rank` (`quests.json` `ranks` 0/2/4/7). Maine `core/factions.gd` (−100…100). Ehtokieli: `rank`, `quest`, `flag`, `counter`, `stat`.
- **NPC:t**: `world/villager.gd` (kävely, koti, yö sisällä, pakeneminen), `world/dialogue_trigger.gd` (F-vuorovaikutus), `core/dialogue.gd` (`alt`, vaikutukset quest/give/heal/counter).
- **Ulkoalue**: `world/outdoor.gd` kohteet (`sites`: mine_mouth, ember_camp, view, scorched_trail), kulkijat `outdoor_life.json` patch r6 (rotat, sudet, kyy, hevonen, lehmä, lampaat, rosvot), pesä: wyvern. Vuorokausi `Outdoor.apply_hour`.
- **Ekosysteemi**: `core/ecosystem.gd` (`step_hour`, `resettle_hour` kulkijoille), `core/presence.gd` tapahtumat (`presence.json` `events`: ehto stat-lähteillä pressure/hunger/at_war/ruined, ankkuri).

## Käyttäjän päätökset 4.12.2026 klo 00 (alla alkuperäiset suositukset)
1. Ulos pääseminen siirtää checkpointin ulos; kertaluonteinen tapahtuma (lepo ulkona EI päivitä checkpointia). 2. Goblin-leiri ensin. 3. Pelaaja perustaa oman leirin. 4. Toteutus hyväksytty.

### Alkuperäiset kysymykset
1. **Ensimmäinen polku: goblin-leiri** (suositus). Perustelu: kekäleen jäänne on jo liittolainen (tarina), shamaani ja metsästäjät istuvat valmiisiin järjestelmiin, ei hupun salailua leirissä. Ihmiskylä toiseksi samalle perustalle.
2. **Oma paikka, jäänteet ensiasukkaiksi** (suositus; agentin huomio 3). Vanha leiri jää paikalleen liittolaisena; pelaaja perustaa oman leirin valitsemaansa paikkaan, ja jäänteestä tulee 1–2 ensiasukasta, kun leiri on pystyssä ja liitto solmittu.
3. **Kuolema checkpointin jälkeen** (ristiriita 25.11. päätöksen kanssa, joka pyyhkii kaiken kuollessa). Suositus: ennen ulostuloa kuolema aloittaa alusta kuten nyt; ulos saapuminen kirjoittaa erillisen checkpoint-tallenteen, ja sen jälkeen kuolema palauttaa siihen. Lepo ulkona (ja myöhemmin omassa leirissä) päivittää checkpointin ("lepo on tallennus"); ajoittainen tallennus jatkamista varten säilyy ennallaan.
4. **Lupa toteuttaa** (päätöksissä: ei toteutusta ennen erillistä pyyntöä). Tämä sprintti korvaa yön aiemman aikataulun kohdat 02–07 (kylän reaktiot ja viimeistely siirtyvät).

## Vaiheet ja aikataulu (00:15–08:00)

### V0 00:15–00:35 Edellisen erän vienti
- `fast`, import, vienti, push (da4f878a: sijoittelukorjaukset). Ei uutta koodia.

### V1 00:35–01:35 Ulkomaailman checkpoint
- `core/save.gd`: toinen tallennepaikka `checkpoint` (sama formaatti kuin `Save.serialize`; tiedosto `user://<maailma>/checkpoint.json`). `WorldState` ei muutu, maailma kirjoitetaan checkpointin mukana omaan tiedostoonsa (`world_checkpoint.json`), jotta jatkamistallenne ja checkpoint eivät sotke toisiaan.
- `GameState.write_checkpoint(reason)`: kirjoittaa molemmat ja lähettää viestin (järjestelmäviesti, nimetty tapahtuma). Kutsu vain kerran: `World._enter_region` ensimmäisellä ulostulolla (`first_exit`), heti kun pelaaja on maassa (käyttäjä 4.12.: kertaluonteinen, lepo ei päivitä).
- `GameState._on_player_died`: jos checkpoint on olemassa -> ei `_reset_slot`; kuolinpaneelin painike "Palaa lepopaikkaan" -> `respawn_from_checkpoint()` (lataa checkpointin ja kopioi sen jatkamistallenteeksi). Muuten nykyinen alusta aloitus.
- Kuolinpaneelin teksti kertoo kumpi tapahtuu (BandLabel/teeman pohja, UI-sääntö).
- Testit: `tests/slow/test_checkpoint.gd` (uusi: ulostulo kirjoittaa checkpointin, kuolema ulkona palauttaa ulos samaan tasoon ja muotoon, kuolema luolassa ennen ulostuloa aloittaa alusta, lepo ulkona päivittää), `test_death_restart.gd` päivitys.
- decisions.md: 25.11. sääntö tarkennetaan (ennen ulostuloa ennallaan).

### V2 01:35–02:20 Yhteisön tila ja valta (yhteinen perusta)
- `data/community.json` (uusi): `sites` (ehdokaspaikat), `stages` (leirin kasvuvaiheet ja rekvisiitta), `influence.ranks` (esim. 0 mukana, 3 luotettu, 6 ääni, 10 johtaja; nimet sisältödataa), `residents`, `services`, `effects`, `decisions`. Validointi `DataDB`:ssä.
- `core/community.gd` (uusi, staattinen kuten `Quests`): tila `WorldState.flags["community"] = {site, stage, path, influence, residents: {}, decisions: {}, pressure}`; `influence(world)`, `rank(world)`, `add_influence(world, n, why)`, `set_site`, `advance_stage`.
- Ehtokieli (`core/conditions.gd`): lähde `{"community": "influence"|"stage"|"has_site"|"resident:<id>"|"decision:<id>", ...}`.
- Dialogivaikutukset (`core/dialogue.gd`): `{"community": "found", "site": id}`, `{"influence": n}`, `{"resident": id, "action": "invite"}`, `{"decide": id, "option": k}`.
- Tehtäväpalkinto `influence` (`quests.json`), kuten `standing`.
- Näkyvyys: Tab -> Tasks -sivulle yksi rivi "asema leirissä" sanana (ei numeroa; vrt. kylän asema). Portaan nousu keskellä ruutua (HUD:n ilmoitusjono).
- Testi `tests/fast/test_community.gd`: tila, portaat, ehtolähde, vaikutukset.

### V3 02:20–03:50 Paikka ja leiri
- **Ehdokaspaikat (3)** r6:lla tasaisissa kohdissa (`debug/probes/slope_probe.gd` hakee; ei kylän, kaivoksen pihan, jäänteen leirin eikä wyvernin pesän päälle): esim. puron/notkon suoja, metsänreuna lähellä riistaa, kumpareen laki näkyvyydellä. Jokaisella luonne datassa: riistan läheisyys (ekosysteemivaikutuksen voimakkuus), näkyvyys (petojen löytämisaika), etäisyys kylään (myöhempää konfliktia varten).
- Paikka tunnistetaan maailmasta, ei merkistä: vanha nuotiokehä tai kivikehä (`Outdoor._sites` uusi tyyppi `camp_site`, tutkittava teksti `props.json`). F kehän kohdalla -> lyhyt dialogi ("tähän?") -> `community found`. Valinnan voi tehdä vain kerran tässä versiossa.
- **Leirin vaiheet** (rekvisiitta `Outdoor`-rakennuksessa tilan mukaan, ei ajonaikaista sijoittelua ilman `Placement`ia): vaihe 0 nuotio ja makuualusta (lepopaikka, checkpoint), vaihe 1 asukkaiden saavuttua teltta(t) ja kuivausteline, vaihe 2 palvelun avauduttua työpiste. Leirirekvisiitta olemassa olevista paketeista (pesien leirirekvisiitta, ember_camp-kohteen osat). Jokaisen osan ympärille siirtymävyöhyke (`Seams.scatter`), `grounded`-meta.
- Vaiheen vaihto: alue rakennetaan uudelleen seuraavalla saapumisella tai heti (`Outdoor.rebuild_camp()` kevyesti vain leirin solmulle).
- Nuotio on valonlähde (`light_sources`), joten leiri näkyy pimeässä; tämä on myös petojen houkutin (V6).
- Testit: `test_outdoor.gd` lisäys (leiri rakentuu, vaiheet), proppitarkistus r6 (audit), yhteystesti ehdokaspaikoille. Kuvatarkistus `debug/shots/outdoor_top.tscn` päivällä ja yöllä.

### V4 03:50–05:00 Ensiasukkaat (goblin-polku)
- Ehto: leiri perustettu + `ember_food` lunastettu. Jäänteen tiedustelija tarjoaa kahta asukasta (dialogi: "heitä on liikaa yhdelle nuotiolle"). Tämä on ensimmäinen kohta, jossa polku kiinnittyy (`path = "goblin"` asetetaan ensimmäisen asukkaan mukana; ihmispolku samaan kenttään myöhemmin).
- Toinen asukas tulee maailmasta: eksynyt kekäleen goblin kulkijana itäisellä rinteellä susien ahdistamana (kohtaaminen: kulkija `outdoor_life.json`, susipari lähellä); pelastettu goblin puhuu ja kävelee leiriin itse (villager-käytös, kohde = leiri, ei pelaajan perässä).
- Asukkaat: `world/villager.gd` laajennetaan niin, että koti voi olla leirin piste (`home` = leirin teltta tai nuotio), ja yöllä he istuvat nuotiolla (ei sisätiloja). Mallit: kekäleen goblinien mallit eri sävyillä.
- Dialogit (`dialogue.json`): asukkaiden tervehdys `alt`-teksteillä aseman ja vuorokauden mukaan; pelaaja on aluksi "yksi meistä", ei käskijä.
- Vaihe 1 aktivoituu, kun ensimmäinen asukas saapuu.
- Testi `tests/slow/test_camp_residents.gd`: asukas syntyy, kävelee leiriin, ei seuraa pelaajaa (etäisyys pelaajaan kasvaa, kun pelaaja liikkuu poispäin).

### V5 05:00–05:45 Yksi palvelu
- **Käsityöläinen** (ensimmäinen asukas): tekee varusteen saaliista. Dialogivalinta "tee minulle ..." vaatii pussista olennon osia (`deliver`-tyyppinen kulutus, olemassa olevat esineet: liha, mineraali, hehkusieni; uusi esine vain jos välttämätön), antaa varusteen (`gear` tier). Taso kasvaa vallan mukana (rank luotettu -> parempi tier), vaihe 2 rekvisiitta.
- Ei valuuttaa eikä laskuria UI:ssa; hinta kerrotaan repliikissä.
- Testi `test_dialogue.gd` / `test_community.gd`: palvelu kuluttaa ja antaa.

### V6 05:45–06:45 Yksi ekosysteemivaikutus
- **Metsästyspaine:** metsästäjäasukas verottaa riistaa leirin ympäriltä. `Community.pressure` kasvaa pelitunnissa (`World._process` tuntisilmukka -> `Community.step_hour`), kun metsästäjä asuu leirissä; laskee hitaasti, jos metsästys lopetetaan (V7-päätös).
- Vaikutus näkyy maailmassa: `Ecosystem.resettle_hour` jättää saaliskulkijat (rotat, lampaat, hevonen; merkintä `prey: true` kulkijamäärittelyyn) syntymättä leirin säteellä paineen mukaan; leirin lähellä hiljenee.
- **Houkutin:** kun paine ylittää kynnyksen ja on yö, `presence.json`-tapahtuma (uusi stat-lähde `camp_pressure`, ankkuri leiri) tuo susilauman leirin laitaan. Asukkaat pakenevat nuotiolle (villager `flee_home`), pelaaja voi puolustaa -> valtaa (+2). Ei tuhoa leiriä tässä versiossa (seuraus: asukas loukkaantuu / kiinni jäänyt saalis menetetään; tarkennetaan toteutuksessa).
- Asukkaiden repliikit reagoivat paineeseen (`alt`: "riista on kaikonnut").
- Testi `tests/fast/test_community.gd` (paine ja syntymättä jättäminen), `test_presence.gd` uusi tapahtuma.

### V7 06:45–07:15 Ensimmäinen päätös (valta kasvaa)
- Kun valta saavuttaa "ääni"-portaan (esim. puolustettu yöhyökkäys + palvelu käytetty + asukkaat kotiutuneet), asukkaat kysyvät pelaajalta: miten riistan kanssa (a) metsästetään kauempaa (paine laskee, palvelu hitaampi), (b) rakennetaan ansat ja pidetään kanta (houkutin heikkenee, valtaa +), (c) jatketaan, ja lauma ajetaan pois (taistelutehtävä susien pesää vastaan). Pysyvä `decision`-lippu, asukkaiden repliikit muistavat sen.
- Ensimmäinen leikattava kohta, jos aikaa ei ole.

### V8 07:15–08:00 Koko sarja, dokumentit, vienti
- 07:15 commit -> `../MFantasy-TEST` checkout -> import -> `node tools/run_tests.js all` (noin 30 min). Sillä välin: CLAUDE.md Nykytila ja Avoimet, decisions.md (checkpoint, yhteisön perusta, leiri, asukkaat, palvelu, ekosysteemivaikutus, päätös), `docs/plans/community/suunnitelma_nayttos2.md` tila, TEHTAVAT Tehty-rivit ilman spoilereita.
- Testatun commitin vienti (`build/gorbave.exe` + Gorbave.exe), push, loppuraportti sprintin muodossa.

## Leikkausjärjestys (jos aikataulu venyy)
1. V7 (päätös) -> seuraavaan sprinttiin.
2. V6:n houkutin (yöhyökkäys) -> pelkkä metsästyspaine ja repliikit jäävät.
3. V4:n maailmasta pelastettava asukas -> molemmat asukkaat jäänteestä.
Checkpointia (V1) ja perustaa (V2) ei leikata: ne ovat käyttäjän toteutusjärjestyksen ensimmäiset.

## Pelitestattavaa sprintin jälkeen (agentti ei näe)
Kuolema ulkona ja paluu, paikan löytäminen ilman merkkejä, leirin tunnelma yöllä, asukkaiden kävely ja repliikit, metsästyspaineen huomattavuus, yöhyökkäyksen vaikeus ja kuuluvuus.

## Seuraava sprintti (ei tässä)
Ihmispolku samalle perustalle (asukkaat kylästä, hupun salailu -> avoimuus vallan myötä), polun valintahetki ensiasukkaiden jälkeen, toinen ekosysteemivaikutus (raivaus/viljely), ryhmittymien kitka ja kolmas osapuoli, poliittinen suunta.

