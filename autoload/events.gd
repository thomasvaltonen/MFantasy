extends Node
## Tapahtumaväylä. Osaamis- ja evoluutiojärjestelmät kuuntelevat näitä.

signal attacked(heavy: bool)
signal sneak_attack
signal dodged
signal avoided_hit
signal ate
signal took_damage(type: String, amount: float)
signal dealt_damage(amount: float)
signal player_died(cause: String)
signal enemy_killed(enemy: Node)
## Mikä tahansa vihollisen kuolema (myös saalistajan tappama): pesäkirjanpito.
signal enemy_died(enemy: Node)
signal nest_destroyed(region_id: String, nest_id: String)
## Aarrearkku tai aarre avattiin: HUD näyttää sisällön omassa ruudussaan.
signal loot_opened(box: Node)
signal evolved(form_id: String)
signal evolution_phase(phase: String)   # "show", "end" tai "interrupted" (HUD piilottaa paneelit)
## A talkable figure was used (DialogueTrigger): the HUD opens the dialogue panel.
signal dialogue_requested(dialogue_id: String, speaker: String)
signal safe_rest   ## sleeping safely among allies: full health
signal run_won
signal appraised(type_id: String)
## Jatkuva toiminta sekunteina, esim. ("sneak", 0.016)
signal activity(kind: String, seconds: float)
## Yleinen laskuri: uuden toistolla avautuvan taidon ei tarvitse vaatia koodia.
signal counter(name: String, amount: float)
## Järjestelmäviesti ruudulle. kind: info | skill | highlight | levelup | warn
signal message(text: String, kind: String)
signal sound_caption(text: String, duration: float)
signal notice_text_size_changed
## Vihollinen sai osuman (HUD:n kohdekehys).
signal enemy_hit(enemy: Node)
## Arvioinnin tulos: ensimmäinen rivi on otsikko.
signal appraisal_report(lines: Array)
signal community_changed   # oma yhteisö muuttui (paikka, vaihe, asukas, päätös): leiri rakentuu uudelleen
signal rest_visitor_requested(pos: Vector3, source: Dictionary, close: bool)   # lepääjän luo saapuu vieras (lähde ja läsnäolon syy mukana)
