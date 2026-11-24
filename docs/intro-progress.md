# Intron edistymisloki (haara intro-cinematic)

Lue tämä ennen jokaista kierrosta. Otoslista: `docs/intro-shotlist.md`. Kuvat: `debug/prologue/` (ei gitissä), parhaat `docs/intro-shots/`.

## Työkalut
- Kuvat: `godot --path . --resolution 1280x720 debug/prologue_shots.tscn -- debug/prologue/<etuliite> 1.5,6,9,...` (ajat sekunteina; hiljainen), sitten `python debug/prologue_montage.py <etuliite>` (kontaktiarkit).
  Aja komento aina `timeout 280`:llä: jos koodivirhe estää käynnistymisen, työkalu jää roikkumaan.
- Koko intro ikkunallisena ja ääniä myöten: `debug/play_intro.tscn` (käsin), mittaus `debug/intro_run.tscn -- full 3` (kesto, virheet).
- Äänet: `python tools/gen_intro_audio.py` (kirjoittaa `assets/audio/intro/`), sitten `--import`.

## Rakenne
- `ui/intro_prologue.gd`: 70 s, kaikki ajan funktio `_update(t)`; otokset `SHOTS`; äänet `_build_cues()`; ruututeksti `data/intro.json` (vain "Kirottu").
- `ui/intro.gd`: alkuosan jälkeen herätys jatkuu hetkestä `SEAM_T` (32 s, ~14 s) valkoisesta häivytyksestä; kokonaiskesto ~85 s.
- Leiri: `Outdoor._site_ember_camp` (`FlatOutdoor` intron tasaiselle näyttämölle).

## Kierrokset
