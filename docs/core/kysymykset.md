# Open questions and assumptions (night work 26.11.)

Format: question, chosen default, how to change it.

1. **Saving.** The user said in the day session that the game "saves progress all the time" and that only resting should not save separately, but the night brief says "no saving, death starts over (decisions.md 25.11.)". Default chosen: follow the night brief and decisions.md (`GameState.saving_enabled = false`, no saving at all). An implementation of continuous saving (30 s timer, area change, main menu, quit, death deletes the save) was written and reverted; see git history of this session if wanted. Change: set `saving_enabled = true`, remove the two `lepo on tallennus` autosave calls in `Player`, add autosave to `Hud._to_main_menu/_quit_game`, `World._process` (30 s) and after area travel.

2. **Stone Bearer (golem_large) run-past.** Measured headless: guards react to a runner at 2.5 m lateral offset in most runs, but the Stone Bearer's result varies run to run (line of sight flickers on the uneven random flat spots), so it is not in `tests/slow/test_run_past.gd`. Default: same fix applies to the whole Stone Kin family (territory trigger grows with runner speed, instant reaction inside the zone, long lunge with prediction). Playtest: run past a guard at a few metres; adjust `survival.json` `territory.runner_mult` and `lunge.species.*`.

3. **A faction for humans (DONE 26.11.: `humans` / Villagers added with neutral relations and no species; dialogue effects use it).** Original question: The story needs one (villagers, adventurers), but `factions.json` requires a full relations matrix and species lists per faction (validated by `DataDB`). Default: no new faction yet; villager dialogue gives reputation to `hearth` only where it is about the tribe, otherwise nothing. Change: add a `humans` faction with `species: []`, relations to the four cave factions, and use `{"rep": "humans", ...}` effects in `data/dialogue.json`.
4. **Hood mechanic (DONE as a narrative switch: key J, condition source `flag`).** Story says a hood must be worn among humans. Original default: dialogue hints only. Change: a `hooded` toggle in `Player` and a condition source for it in `core/conditions.gd`.
5. **Forest route (RESOLVED 4.12.2026: part of the outdoor area, decisions.md).** Only the prototype and measurements exist (`docs/plans/tech/forest_proto.md`). Default: the forest becomes a separate area with its own terrain strip and a transition from the outdoor area (decisions.md 26.11.). Change: build `ForestRoute` from `debug/runs/forest_proto.gd`.
6. **r5 expansion.** Two chambers were added outside the lower ring (6 spaces); the upper floors still have no chambers (they need custom geometry). The treasure room got clues, a squeeze and a guard.

7. **Summit giant (outdoor).** Decision logged (decisions.md 26.11.). Not built: the mountain is a pile of ~33 m boulder props without a climbable route, and the player cannot climb it today. Default: wait until a climbing route (ledge path or steps up the back of the mountain) exists; the giant would be a static, idle large model placed at the summit with a short visibility range so it is only seen from the top, kept out of the `giants` array. Change: add a `summit` site kind in `data/regions.json` `outdoor.sites` and `Outdoor._site_summit`.
8. **Caravan consequences.** The caravan yields and never attacks, but the player cannot hurt it (it is not an `Enemy`), so there are no kill consequences yet (reputation with humans needs the humans faction, question 3).

9. **Balance after the weak start (bot measurement).** `tests/slow/test_sim.gd` (plain fighting bot, 40 rounds per archetype): with HP 16 / light 2 / heavy 5.5 and the first evolution at level 20 the bot needs about 56-59 min for its first evolution and only about half of the rounds evolve at all (before: 6-14 min, nearly all). The bot does not hide, sneak or use sleeping targets, so a human using surprise attacks should be faster, but this is unmeasured. Default: keep the weak start (user decision); the test window was widened to 6-90 min. Change: tune `balance.json` `progression` (xp curve, first evolution level) or `player` damage once the human playtest says how it feels.

10. **Prop audit r6 (outdoor) is red: 87 findings.** Ember camp tents and banners (sink/float on the uneven camp ground) and the mine-mouth fence/offering overlaps; they come from the 24-25.11 outdoor work and were never run through the audit. Default: left failing and reported (not hidden by a rule). Change: fix placement in `Outdoor._site_ember_camp` / `_site_mine`, or add reasoned rules to `data/prop_rules.json`.

11. **Bot never reaches a second-tier form (balance finding).** With the weak start and the slowed progression (first evolution at level 20) `tests/slow/test_sim.gd` finds no second-tier form in 60 rounds per archetype; the first evolution takes about 56-59 min for half of the rounds (3 of 40 for the stone archetype). The test is marked pending for this, not hidden. The bot cannot sneak, hide or use sleeping targets, so a human should be faster; this needs a playtest. Change: tune `balance.json` `progression` / `player` damage, or teach `core/sim.gd` surprise attacks.

## Luola V1 (28.11.): jättiläisen käytös

12. Etäisyydet ja ajat (`data/monsters.json` `attention`) ovat arvauksia: huomaaminen 18-24 m, varoitus 11-15 m, suuttuminen 5,5-8 m ja 1,6 s, luovutus 20-22 m, näköyhteys poikki 5 s, enintään 24 m kodista. Muutos datassa.
13. "Kääntää päätään" on toteutettu koko ruumiin hitaana kääntymisenä, koska malleilla ei ole erillistä pään ohjausta.
14. "Kätkön häirintä": jättiläisen kätkö syntyy vasta sen kaaduttua, joten häirinnäksi lasketaan vain syöminen ruokailevan jättiläisen vierestä (`food_guard_m`).
15. Jättiläisten juoksunopeutta ei muutettu; suuttuneesta pääsee eroon näköyhteyden katkolla tai sen kotialueen rajalla, ei juoksemalla.
16. Päätös 26.11. "jättiläinen herää pesän häiriöstä" korvautuu 27.11. linjalla: kansan hälytys ei suututa jättiläistä.

## Luola V2 (28.11.): ensikohtaaminen

17. Siirretty jättiläinen on se, joka alun perin asui naapurialueella (hitain peruuttaa: `tools/gen_regions.js` r2.giants ja `tribes.json` r3 `web`). Alkuun sen naapurissa on heikkojen pesä samassa salissa; se jätettiin paikalleen, koska jättiläinen ei välitä niistä.
18. Siirtyneen jättiläisen kansa jäi kolmannelle alueelle omalla päämiehellään, jottei sen heimopesä tyhjene.
19. Yksi käsin sijoitettu kätkö siirrettiin kolmannella alueella tasaisemmalle kohdalle (kätkön ulkoasu vaihtui jättiläisen siirron myötä).

## Luola V3 (28.11.): lukot pois ja tie ulos

20. Mitattu reitti alusta ulos (`test_open_routes`): r1 124 m, r2 125 m, r3 96 m. Uloskäynnin "vaarallinen asukas" on olemassa oleva jättiläinen (siirretty 2 m kauemmas aukosta); uutta olentoa ei lisätty.
21. Perääntymistila on toteutettu niin, että kovalle alueelle saavutaan 5 m aukosta (tunnelissa), ei 14 m. Pienimpiä, heikkoja olentoja (rank enintään 2,5) ei lasketa uhaksi. Muutos: `gen_regions.js` `arrive`.
22. `evolutions.json` `large_killed`-ehdot tarkistettu: laskuri toimii ennallaan. Voiton ehto (kaikki jättiläiset) ennallaan.

## Luola V4 (28.11.): sijoittelu elinympäristön mukaan

23. Aloitusalueelle lisättiin yksi yksin elävä iso (suunnitelman "yksittäisiä isoja, heikkojen viereen"). Poistaminen: `spaces.json` r1 `w12` ja `gen_regions.js` r1 `caches` viimeinen kohta.
24. Varusteiden alueporrasta (`equipment_tier`) ei muutettu (avoin).

## Luola V5 (28.11.): kokoluokat

25. Tasapainolukuja ei muutettu (suunnitelma: luvut ehdotetaan mittauksen jälkeen). Ehdotukset ja mittaukset `docs/plans/combat/tasapaino_v5.md`.
26. Kokoluokka määrättiin ruumiin ja vaarallisuuden mukaan; yksi pieniruumiinen pesäpeto laskettiin pelaajan kokoiseksi. Muutos: `monsters.json` `size_class`.

## Luola V6 (28.11.): vaaran kertominen

27. Isojen jäänteet vain aloitusalueella (uudet asiat ensin sinne, `danger_signs.large_areas`); jättiläisten jäänteet kaikilla alueilla, joilla jättiläinen asuu, koska aloitusalueella niitä ei ole.
28. Uusia ääniä ei lisätty: kaukaa kuuluvat vihjeet ovat olemassa (läsnäolon hengitys ja tärähdys) ja V1 lisäsi askeleet, murahdukset ja syömisäänet.

## Yötyö 4.12.2026
29. **Ratkaistu 6.12. (T2): pesätyyppi `sprawl`, `test_dens` vihreä.** Tornialueen (r5) pesä n2: asukaslaji on sosiaalinen, mutta pesätyyppi (`ossuary`) vaatii yksineläjää (`test_dens` kaatuu). Yötyö ei muuttanut sisältöä. Vaihtoehdot: pesätyypiksi sosiaalinen (`sprawl`/`adit`, vaatii `gen_regions.js` + `bake_sites.gd`) tai asukkaaksi yksineläjä. Turvallisin oletus: jätetty ennalleen, ei vaikuta kriittiseen reittiin.

## Yötyö 7.12.2026
30. Aloitusalueen pesätasapaino V6-tavoitteisiin nähden: n1:n ydin on murskaajamuodolle L14 ylivoimainen (tavoite: ei ylivoimainen) ja kuilupesä n3 raakalaismuodolle L10 suotuisa (tavoite: ei suotuisa). Oletus: ei muuteta ennen käyttäjän pelitestiä (n3:n vartija on käyttäjän 7.12. päätös); aamuraportissa spoileriton kysymys.
31. Ulos siirtymisen latausaika: ulkoalueen rakennus 9 s lämpimänä, 28–30 s kylmänä (kylä noin 6 s). Oletus: optimoidaan seuraavana yönä (Q13), ellei käyttäjä sano, ettei se häiritse.
32. Proseduraalinen liike muille ei-humanoideille, joiden lainattu animaatio näyttää huonolta (esim. lentävä olento ilman kuolemaa). Oletus: kyllä, aloitusalueen ja ulkoalueen olennoista alkaen.

## Kehitystyö 8.12.2026
33. **Päätettävä erikseen: työpuun aiemmat sisältömuutokset.** Valmiiksi muokkaamattomassa snapshotissa kätkön saalis ja hyväksytty heimolajisto läpäisevät korjatut regressiot. Työpuun luonnos lisää yhden satunnaisen varustepalkinnon sekä uuden lajivariantin ja muuttaa kahden ryhmän kokoonpanoa. Käyttäjä oli aiemmin karsinut samasta lajiryhmästä ylimääräisiä variantteja. Oletus: luonnos säilytetään työpuussa; sitä ei tarvita testikorjauksiin eikä sisällytetä vientiversioon ennen sisältöpäätöstä.


## Yötyö 9.–10.12.2026: ulkomaailma
34. **Rannikkokaupunki on avoin:** portit ovat auki, kaduilla kulkee asukkaita ja pelaajan ulkomuoto herättää epäilyä nykyisen kylän hälytysjärjestelmän mukaan. Oletus: jätetään avoimeksi. Vaihtoehto: porttivartijat estävät pääsyn, kunnes jokin ehto täyttyy.
35. **Luolan- ja kaivoksensuut ulkomaailmassa ovat umpinaisia** (ei sisätiloja). Oletus: jätetään näkyviksi lupauksiksi myöhemmälle näytökselle.
36. **Paikannimet** ruudun ilmoituksissa ja kartalla (`openworld.json` `areas`) ovat osin agentin keksimiä luonnoksen pohjalta. Oletus: pidetään.
37. **Mittakaava:** reittien pituudet 95–861 m, ensimmäinen silmukka metsätien kanssa noin 1 km. Oletus: ei muuteta ennen pelitestiä.
38. **Palkinnot:** uusi paikka ja merkinnän tutkiminen antavat havainnon kokemuksen (`discovery_xp_observation`), kätköjä 11 joista 3 näkyvää arkkua (arkku antaa myös taitopisteen). Oletus: pidetään; tasapainoa ei ole mitattu pelaajan etenemistä vasten.
39. **Ratkaistu 10.12.:** kävelyverkko kohtaamispaikkojen ympärillä (`world/open_nav.gd`).
40. **Ulkokohtaamisten vaikeus (arvio `core/encounter.gd`, ei pelitestattu):** juuri ulos päässeelle (1. evoluutio, taso 1) useimmat yksittäiset ovat haastavia, mutta pääreitin leiri, metsän petopari, suuret ja kaupungin porttivartijat ylivoimaisia; heikoimman muodon tasolla 15 lähes kaikki ylivoimaisia. Oletus: jätetään (ulkomaailmassa on vältettäviä vaaroja), paitsi pääreitin leiri muutettiin reviirikäytökseen. Muutos: `openworld.json` `encounters` (`temper`).

41. **Aloitusalueen vaikeus:** lokin mukaan noin 9–11 kuolemaa pelitunnissa. Oletus: ei muutosta ennen vastausta.
42. **Rauniopatsas ja arkku aloitusalueella** (F8 30.11.): poistetaanko vai rakennetaanko ympärille huone? Oletus: pidetään 7.12. päätöksen mukaan.

## Kääpiökaupunki 10.12.2026
43. **Sukukalleus:** RATKAISTU 11.12.: ei näy ensikäynnillä; pelaaja näkee vihjeen ja kertoo sen myöhemmin kääpiölle, joka tietää jotain.
44. **Muiden alueiden golemit** eivät ole vartiotilassa. Oletus: vain r4.
45. **Putoaminen veteen tai kuiluun** palauttaa kuiville ilman vahinkoa. Oletus: pidetään.

## Ulkomaailman alueet 11.12.2026
46. **Gate Captain** seisoo nyt tien varressa noin 30 m ennen porttivartijoita, jotta isokin muoto voi puhua hänelle. Kaupunkiin sisään pääsy on ennallaan (huppu ja pieni koko). Oletus: pidetään.
47. **Ennen tapaamista tehty teko lasketaan** (esim. kolme lamppua sytytetty ennen Lamp Tenderiä: tehtävän voi heti luovuttaa). Oletus: pidetään.
48. **Puhujat eivät nosta kylän hälytystä** eivätkä pakene, vaikka pelaaja on paljain päin. Muut asukkaat ja vartijat reagoivat kuten ennen. Oletus: pidetään.
49. **Alueäänet ovat syntetisoituja** (`tools/audio/synth_ambience.py`, 22 silmukkaa). En voi kuunnella niitä. Oletus: pidetään, kunnes olet kuunnellut; nauhoitetut korvaavat yksitellen.
50. **Pelin tallennetut äänenvoimakkuudet** (Volume, Effects, Ambience) ovat tällä koneella 0 (`settings.json`, kirjoitettu 11.12. klo 08.09). Oletus: oma valintasi, ei muutettu.

## r4: Delver ja perijän koetukset, r5: kuiskaus 12.12.2026
51. **Korkea istuin poistettu** (käyttäjä hylkäsi), tilalla The Delver (Crystal Wyrm) ja kolme koetusta. Tarinamerkki `city_command` ei ole enää käytössä. Oletus: pidetään uusi.
52. **Delverin vaikeus ja oikeudenmukaisuus:** 2600 hp, purku 46 vahinkoa, kuolemaan johtavia osumia on mahdollista saada, jos seisoo avoimella lattialla ja liikkuu. Tasapaino on arvaus (en voi pelata). Oletus: pidetään, säädä `monsters.json` `crystal_wyrm` ja `wyrm`-lohko pelitestin jälkeen.
53. **Syvyyssinetti vs. Delverin tappaminen:** perijä voi sulkea syvyyden pyörällä holvissa (150 XP) tai tappaa Delverin (8000 XP). Oletus: molemmat sallittu.
54. **Kuiskaus (r5):** haamut eivät koskaan vahingoita; nousuvauhti arvattu (kuiskaukset noin 30 s, haamut noin 60 s). Oletus: pidetään, säädä `survival.json` `whisper`.
55. **Proppitarkistus r6:** jäljellä 109 löydöstä (yksi siemen), pieniä; r6 ei ole vielä lähtötasossa. Oletus: ei lisätä lähtötasoon ennen katselmusta.
