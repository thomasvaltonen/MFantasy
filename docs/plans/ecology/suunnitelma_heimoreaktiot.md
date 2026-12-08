# Suunnitelma: heimopesät reagoivat kuolemiin (28.11.2026, odottaa hyväksyntää)

## Pohja (olemassa)
`data/tribes.json` (4 heimopesää: r3 g1 ja web, r4 stone, r5 g1), `Region._spawn_tribes` (tunnukset `sentinels_dead`), `Enemy.roar`/`alarmed`,
`core/awareness.gd` (`on_event`), ruumis = `Pickup.source` (`CORPSE_TIME` 150 s, ei tallennu), raahaus (`Player._try_carry`), heitto (`ThrownStone` -> "noise"),
`Ecosystem.resettle_hour`, `GiantLife` (välinpitämätön jättiläinen).

## Rakenne
- `core/tribe_mind.gd`: puhdas logiikka (testattava ilman maailmaa), yksi per heimo: vaihe CALM/SUSPECT/ALARM/WARY/WEAK/RECOVER, valppaus 0..1 (laskee
  pelitunneissa), tapahtumat (ruumis löytyi >> katoaminen, raskas kaatuminen, ääni, tekijä nähty), käskyt (partiot, rengas, linnoittautuminen, jäljitys,
  saattaja, kierron tahti).
- `Region`: omistaa TribeMindit, jakaa käskyt, tallentaa `st["tribes"][gid]` = vaihe, valppaus, kaatuneet + hetket, ruumiit (paikka, löydetty), jälkitila, viestin tila.
- `Enemy`: `duty` (vartiopaikka/partio/pari/saattaja) käskyjen mukaan; ruumiin näkeminen (`_eco_scan`:n yhteydessä, näköyhteys); valpas kuulee ja näkee herkemmin.
- Pesä ei tiedä tekijää: kohde on "epäilyttävä paikka". Pelaaja paljastuu vain todistajalle tai tavoitettuna.
- Jättiläispäinen heimo: hälytetty jättiläinen lakkaa olemasta välinpitämätön pesänsä asioissa (etsii, ei tiedä pelaajasta).

## Kolme valintaa pesää kohti (tribes.json `notice`, `react`, `weak`, `recover`)
- notice: rounds | gathering | tremor | messenger
- react: ring | patrols | fortify | hunt
- weak: unguarded_sleep | forages | distracted (+ yhdistelmät)
- recover: recruit | seek | move
Ehdotus (ei kerrota käyttäjälle): r4 stone tremor/ring/unguarded_sleep/seek; r3 g1 gathering/patrols/forages/recruit; r3 web messenger/fortify/distracted/move;
r5 g1 rounds/hunt/unguarded_sleep+forages/recruit.

## Vaiheet (jokaisen jälkeen pelattava, commit)
1. Muisti, huomaaminen, valppaus, tallennus; näkyvät ja kuuluvat merkit epäilystä. Nopeat logiikkatestit.
2. Reaktiot ja valpas jälkitila (rengas, partiot parina, linnoittautuminen, jäljitys, kiven harhautus). Testi per reaktio.
3. Heikko hetki ja toipuminen.
4. Datan viritys neljään pesään, vihje (`hints.json`), kehittäjäkäynnistin pesän viereen.

## Oletukset
- Heimon ruumiit säilyvät, kunnes löydetään tai peli etenee pitkälle (nyt 150 s), ja tallentuvat.
- Syyllisyyden lavastaminen ei kuulu tähän.
