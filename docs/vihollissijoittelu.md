# Luolan vihollissijoittelun tarkistus (29.11.2026)

Mitattu ajamalla alueet r1-r5 (siemen 194454): syntypaikat ja kulkuet√§isyys navigointiverkkoa pitkin, vain eri lajien parit, enint√§√§n 18 m k√§vely√§. Asuinpaikan sopivuutta (pimeys, vesi, l√§mp√∂) ei tarkistettu.

## Juurisyyt
1. `Enemy._eco_scan` ohittaa kulkijat ja paikallaan vartioivat (ehto `nest_id == "" and roamer_id == ""`): sotivat ryhm√§t seisovat vierekk√§in reagoimatta.
2. r3: nelj√§ my√∂hemmin lis√§tty√§ kulkijaa on toisen lajin heimopes√§n kammioissa: w2 (W), w3 (N), we1 (I), we3 (V).
3. P√§√§llekk√§iset syntypaikat: r1 w3 + w5 (sama piste, sodassa); r2 w3 + w5 (sama piste); r4 w1 vartijagolemin kohdalla (0,3 m); r5 heimon j√§senet 0,7-3 m (sama heimo).

## Parit (lyhin et√§isyys lajiparia kohti)
```
== r1 {'ork': 1, 'test_enemy': 6, 'ember_goblin': 1, 'gloom_spider': 3, 'brood_warden': 1, 'golem_large': 1, 'skirmisher': 3, 'slag_spider': 1, 'rock_lizard': 2, 'crest_lizard': 1} roles {'nest': 8, 'sentinel': 2, 'wanderer': 10}
    1.8m test_enemy     (nest,aggr) | ember_goblin   (nest,terr) rel=same 100
    2.2m test_enemy     (wanderer,aggr) | slag_spider    (wanderer,aggr) rel=sota -80
   13.7m test_enemy     (nest,aggr) | rock_lizard    (wanderer,terr) rel=sota -60 rock_lizard EATS test_enemy
   16.6m brood_warden   (nest,aggr) | slag_spider    (wanderer,aggr) rel=same 100
  close pairs <=18m walk: 6  same faction: 4  war: 2  predator/prey: 1
== r2 {'ember_goblin': 10, 'widow_giant': 1, 'slag_spider': 2, 'earth_golem': 1, 'rock_lizard': 1} roles {'nest': 4, 'giant': 1, 'wanderer': 10}
    6.7m ember_goblin   (wanderer,terr) | earth_golem    (wanderer,terr) rel=kauppa 10
   12.0m ember_goblin   (nest,terr) | widow_giant    (giant,indi) rel=sota -80
   14.7m slag_spider    (wanderer,aggr) | ember_goblin   (wanderer,terr) rel=sota -80 slag_spider EATS ember_goblin
  close pairs <=18m walk: 4  same faction: 0  war: 3  predator/prey: 2
== r3 {'crystal_goblin': 9, 'gloom_spider': 3, 'hydra_giant': 1, 'stone_golem': 1, 'armored_lizard': 1, 'rock_lizard': 6, 'crest_lizard': 2, 'reaver_spider': 1, 'rock_spider': 2, 'cellar_spider': 4, 'glow_spider': 2, 'skirmisher': 2} roles {'nest': 6, 'giant': 1, 'sentinel': 18, 'wanderer': 9}
    1.3m crest_lizard   (sentinel,terr) | skirmisher     (wanderer,aggr) rel=v‰linpit‰m‰tˆn -20
    1.6m armored_lizard (sentinel,terr) | crystal_goblin (wanderer,terr) rel=sota -60
    2.5m reaver_spider  (sentinel,aggr) | crystal_goblin (wanderer,terr) rel=sota -80 reaver_spider EATS crystal_goblin
    3.1m gloom_spider   (nest,aggr) | rock_lizard    (wanderer,terr) rel=v‰linpit‰m‰tˆn -20
    3.4m cellar_spider  (sentinel,aggr) | crystal_goblin (wanderer,terr) rel=sota -80
    6.2m rock_lizard    (sentinel,terr) | crystal_goblin (wanderer,terr) rel=sota -60
    7.2m armored_lizard (sentinel,terr) | rock_lizard    (sentinel,terr) rel=same 100
   12.1m stone_golem    (sentinel,terr) | crest_lizard   (sentinel,terr) rel=v‰linpit‰m‰tˆn 0
   12.5m cellar_spider  (sentinel,aggr) | glow_spider    (sentinel,aggr) rel=same 100
   12.6m rock_spider    (sentinel,aggr) | cellar_spider  (sentinel,aggr) rel=same 100
   13.0m hydra_giant    (giant,indi) | armored_lizard (sentinel,terr) rel=same 100
   14.2m stone_golem    (sentinel,terr) | skirmisher     (wanderer,aggr) rel=v‰linpit‰m‰tˆn 0
   14.5m hydra_giant    (giant,indi) | crystal_goblin (wanderer,terr) rel=sota -60
   15.4m crest_lizard   (sentinel,terr) | rock_lizard    (sentinel,terr) rel=same 100
   15.4m rock_spider    (sentinel,aggr) | crystal_goblin (wanderer,terr) rel=sota -80
   15.5m stone_golem    (sentinel,terr) | rock_lizard    (sentinel,terr) rel=v‰linpit‰m‰tˆn 0
   18.0m glow_spider    (sentinel,aggr) | crystal_goblin (wanderer,terr) rel=sota -80
  close pairs <=18m walk: 38  same faction: 16  war: 13  predator/prey: 1
== r4 {'slag_spider': 4, 'stone_golem': 1, 'chief_golem': 1, 'young_golem': 5, 'earth_golem': 1, 'crystal_goblin': 3, 'skirmisher': 2, 'rock_lizard': 2} roles {'nest': 4, 'sentinel': 7, 'wanderer': 8}
    0.3m stone_golem    (sentinel,terr) | young_golem    (wanderer,terr) rel=v‰linpit‰m‰tˆn 0
    4.3m slag_spider    (nest,aggr) | young_golem    (wanderer,terr) rel=v‰linpit‰m‰tˆn 0
    4.4m slag_spider    (nest,aggr) | stone_golem    (sentinel,terr) rel=v‰linpit‰m‰tˆn 0
   16.3m crystal_goblin (wanderer,terr) | rock_lizard    (wanderer,terr) rel=sota -60
  close pairs <=18m walk: 10  same faction: 0  war: 1  predator/prey: 0
== r5 {'young_golem': 1, 'elder_spider': 1, 'gloom_spider': 4, 'shade_spider': 2, 'rock_spider': 2, 'reaver_spider': 1, 'skirmisher': 5, 'shadow_golem': 1} roles {'nest': 1, 'giant': 1, 'sentinel': 8, 'wanderer': 7}
    0.7m shade_spider   (sentinel,aggr) | rock_spider    (sentinel,aggr) rel=same 100
    0.8m shade_spider   (sentinel,aggr) | reaver_spider  (sentinel,aggr) rel=same 100
    2.4m gloom_spider   (sentinel,aggr) | rock_spider    (sentinel,aggr) rel=same 100
    2.4m gloom_spider   (sentinel,aggr) | reaver_spider  (sentinel,aggr) rel=same 100
    3.2m gloom_spider   (sentinel,aggr) | shade_spider   (sentinel,aggr) rel=same 100
    3.3m rock_spider    (sentinel,aggr) | reaver_spider  (sentinel,aggr) rel=same 100
    6.8m elder_spider   (giant,indi) | gloom_spider   (sentinel,aggr) rel=- 0
    8.0m elder_spider   (giant,indi) | rock_spider    (sentinel,aggr) rel=- 0
    9.3m elder_spider   (giant,indi) | reaver_spider  (sentinel,aggr) rel=- 0
    9.7m elder_spider   (giant,indi) | shade_spider   (sentinel,aggr) rel=- 0
  close pairs <=18m walk: 25  same faction: 20  war: 0  predator/prey: 0
```

## Korjattu 29.11.
Kohdat 1ñ3 toteutettu (kulkijat siirretty, `_eco_scan` laajennettu, testi `tests/slow/test_species_spacing.gd`). Vain paikallaan olevien keskin‰iset parit (pes‰, heimo) j‰tettiin ennalleen; ne voivat nyt tapella, jos ovat sodassa ja alle 8 m p‰‰ss‰.
