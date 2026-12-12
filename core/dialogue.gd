class_name Dialogue
extends RefCounted
## Dialogue runner (data/dialogue.json). A dialogue is a graph of nodes; each node has the speaker's text and choices. Choices can carry a condition
## ("when", the same condition language as skills and evolutions) and effects ("do"), and lead to another node ("goto") or end the talk (no goto).
## Effects: {"counter": name, "add": n} (also used as flags: a counter >= 1), {"rep": faction, "delta": n}, {"give": item, "count": n},
## {"take": item, "count": n} (barter: removes from the pouch), {"gear": tier} (a random piece of gear), {"message": text},
## {"quest": id, "action": "accept"|"claim"}, {"heal": 1} (a safe night: full health), {"supplies": source} (daily ally gift taken). A node may have its own "do" effects, run when the node is entered,
## and "alt" texts [{"when": condition, "text": ...}]: the first that holds replaces the node text (reactions to form, hood, deeds, standing).

const EFFECT_KEYS := ["counter", "rep", "give", "take", "gear", "message", "quest", "heal", "supplies", "community", "story", "provoke", "rite"]

var id := ""
var def: Dictionary = {}
var node_id := "start"
var ended := false
var _ctx_fn: Callable


## `ctx_fn` returns the condition context (run.ctx()); a Callable keeps the runner testable without a running game.
func _init(p_id: String, ctx_fn: Callable = Callable()) -> void:
	id = p_id
	def = (DataDB.dialogue.get("dialogues", {}) as Dictionary).get(p_id, {})
	_ctx_fn = ctx_fn if ctx_fn.is_valid() else func() -> Dictionary: return GameState.run.ctx() if GameState.run != null else {}
	ended = def.is_empty()
	if not ended:
		_enter("start")


static func exists(p_id: String) -> bool:
	return (DataDB.dialogue.get("dialogues", {}) as Dictionary).has(p_id)


func speaker() -> String:
	return str(def.get("speaker", ""))


func _node() -> Dictionary:
	return (def.get("nodes", {}) as Dictionary).get(node_id, {})


## Solmun teksti. `alt`: [{"when": ehto, "text": ...}] — ensimmäinen täyttyvä vaihtoehto korvaa tekstin (hahmo reagoi muotoon, huppuun, tekoihin ja asemaan).
func text() -> String:
	var n := _node()
	# Topic exhaustion: if a "done" counter is set, show the closure line.
	if n.has("done_counter"):
		var ctx: Dictionary = _ctx_fn.call()
		if float(ctx.get("counters", {}).get(str(n["done_counter"]), 0.0)) >= 1.0 and n.has("done_text"):
			return str(n["done_text"])
	if n.has("openers"):
		var pool: Array = n["openers"]
		var ctx: Dictionary = _ctx_fn.call()
		var avail: Array = []
		for o in pool:
			var od: Dictionary = o
			if Conditions.evaluate(od.get("when", {}), ctx):
				avail.append(od)
		if not avail.is_empty():
			var day := int(GameState.world.game_hours / 24.0) if GameState.world != null else 0
			var pick: Dictionary = avail[day % avail.size()]
			if pick.has("alt"):
				for a in pick["alt"]:
					if Conditions.evaluate((a as Dictionary).get("when", {}), ctx):
						return str(a["text"])
			return str(pick.get("text", ""))
	if n.has("alt"):
		var ctx: Dictionary = _ctx_fn.call()
		for a in n["alt"]:
			if Conditions.evaluate((a as Dictionary).get("when", {}), ctx):
				return str(a["text"])
	return str(n.get("text", ""))


func _enter(nid: String) -> void:
	node_id = nid
	for e in _node().get("do", []):
		apply_effect(e)
	if GameState.run != null:
		GameState.run.add_counter("dlg_%s_%s" % [id, nid], 1.0)


## Visible choices: [{"text": String, "index": int}] where index is the position in the node's own list.
func choices() -> Array:
	var out: Array = []
	if ended:
		return out
	var ch: Array = _node().get("choices", [])
	var ctx: Dictionary = _ctx_fn.call()
	for i in ch.size():
		var c: Dictionary = ch[i]
		if not Conditions.evaluate(c.get("when", {}), ctx):
			continue
		# `once`: hidden after this very choice has been picked (its own counter, so two choices to the same node, or a choice without goto, work)
		if bool(c.get("once", false)) and float(ctx.get("counters", {}).get(_once_key(i), 0.0)) >= 1.0:
			continue
		out.append({"text": str(c["text"]), "index": i})
	return out


## Pick the n-th visible choice (0-based). Applies its effects, then moves on or ends the talk.
func choose(visible_index: int) -> void:
	var vis := choices()
	if ended or visible_index < 0 or visible_index >= vis.size():
		return
	var ci := int(vis[visible_index]["index"])
	var c: Dictionary = (_node().get("choices", []) as Array)[ci]
	if bool(c.get("once", false)):
		Events.counter.emit(_once_key(ci), 1.0)
	for e in c.get("do", []):
		apply_effect(e)
	if c.has("exhaust") and GameState.run != null:
		GameState.run.add_counter(str(c["exhaust"]), 1.0)
	var go := str(c.get("goto", ""))
	if go == "":
		ended = true
	else:
		_enter(go)   # a node without choices is shown until the player closes it


func _once_key(choice_index: int) -> String:
	return "dlg_%s_%s_once%d" % [id, node_id, choice_index]


func apply_effect(e: Dictionary) -> void:
	if e.has("counter"):
		Events.counter.emit(str(e["counter"]), float(e.get("add", 1.0)))
	if e.has("rep"):
		Factions.change(GameState.world, str(e["rep"]), float(e.get("delta", 0.0)))
	if e.has("give") and GameState.run != null:
		var item := str(e["give"])
		GameState.run.pouch[item] = int(GameState.run.pouch.get(item, 0)) + int(e.get("count", 1))
	if e.has("take") and GameState.run != null:
		var paid := str(e["take"])
		GameState.run.pouch[paid] = maxi(0, int(GameState.run.pouch.get(paid, 0)) - int(e.get("count", 1)))
	if e.has("gear") and GameState.run != null:
		var piece := RegionGen.pick_equipment(GameState.rng, int(e["gear"]))
		GameState.run.equipment.add_item(piece)
		Events.message.emit("[You received: %s]" % str(DataDB.equipment["items"][piece]["name"]), "info")
	if e.has("quest"):
		if str(e.get("action", "accept")) == "claim":
			Quests.claim(GameState.world, GameState.run, str(e["quest"]))
		else:
			Quests.accept(GameState.world, str(e["quest"]))
	if e.has("heal"):
		Events.safe_rest.emit()
	if e.has("supplies"):
		Quests.take_supplies(GameState.world, str(e["supplies"]))
	if e.has("community"):
		Community.apply(GameState.world, e)
	if e.has("story"):
		Quests.set_story(GameState.world, str(e["story"]), float(e.get("set", 1.0)))
	if e.has("provoke"):   # wanderers whose id starts with the given prefix turn on the player (a talk that ends in a fight)
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			for n in tree.get_nodes_in_group("enemies"):
				var foe := n as Enemy
				if foe != null and foe.wander_id.begins_with(str(e["provoke"])):
					foe.set_meta("temper", "aggressive")
					foe.provoked = true
	if e.has("rite"):   # shamaanin riitti: lepo ja vihje seuraavasta muodosta (sen ehdon kuvaus, ei ehtoa itseään)
		Events.safe_rest.emit()
		Events.message.emit(rite_hint(GameState.run), "highlight")
	if e.has("message"):
		Events.message.emit(str(e["message"]), "info")


## Smoke reading: one form the current one can grow into (its hint text); hidden branches read vaguer. Day-seeded, so asking twice gives the same answer.
static func rite_hint(run: RunState) -> String:
	if run == null:
		return "[The smoke says nothing.]"
	var next: Array = []
	for fid in DataDB.forms:
		if str(run.form_id) in (DataDB.forms[fid].get("from", []) as Array):
			next.append(fid)
	if next.is_empty():
		return "[The shaman watches the smoke for a long time. \"Nothing in you is waiting to grow. Only to be used.\"]"
	next.sort()
	var day := int(GameState.world.game_hours / 24.0) if GameState.world != null else 0
	var f: Dictionary = DataDB.forms[next[day % next.size()]]
	if bool(f.get("hidden", false)):
		return "[The smoke curls the wrong way. \"There is a path in you I cannot read. You will find it by doing what no one does.\"]"
	return "[The shaman reads the smoke: \"%s\"]" % str(f.get("hint", "Grow."))


## Data check used by DataDB: every goto exists, every condition and effect is valid, every dialogue has a start node.
static func validate_all(data: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var dl: Dictionary = data.get("dialogues", {})
	for did in dl:
		var d: Dictionary = dl[did]
		var nodes: Dictionary = d.get("nodes", {})
		if not nodes.has("start"):
			errs.append("dialogue %s: no start node" % did)
		for nid in nodes:
			var n: Dictionary = nodes[nid]
			if str(n.get("text", "")) == "":
				errs.append("dialogue %s.%s: empty text" % [did, nid])
			for e in n.get("do", []):
				errs.append_array(_check_effect(e, "%s.%s" % [did, nid]))
			for ai in (n.get("alt", []) as Array).size():
				var alt: Dictionary = (n["alt"] as Array)[ai]
				if str(alt.get("text", "")) == "":
					errs.append("dialogue %s.%s.alt%d: empty text" % [did, nid, ai])
				errs.append_array(Conditions.validate(alt.get("when", {}), "%s.%s.alt%d" % [did, nid, ai]))
			for i in (n.get("choices", []) as Array).size():
				var c: Dictionary = (n["choices"] as Array)[i]
				var where := "%s.%s.choice%d" % [did, nid, i]
				if str(c.get("text", "")) == "":
					errs.append("dialogue %s: empty choice text" % where)
				if c.has("goto") and str(c["goto"]) != "" and not nodes.has(str(c["goto"])):
					errs.append("dialogue %s: goto %s does not exist" % [where, str(c["goto"])])
				errs.append_array(Conditions.validate(c.get("when", {}), where))
				for e in c.get("do", []):
					errs.append_array(_check_effect(e, where))
	return errs


static func _check_effect(e: Variant, where: String) -> Array[String]:
	var errs: Array[String] = []
	if not (e is Dictionary):
		errs.append("%s: effect is not an object" % where)
		return errs
	var known := false
	for k in EFFECT_KEYS:
		if (e as Dictionary).has(k):
			known = true
	if not known:
		errs.append("%s: unknown effect %s" % [where, str(e)])
	if (e as Dictionary).has("community") and not (str(e["community"]) in Community.ACTIONS):
		errs.append("%s: unknown community action %s" % [where, str(e["community"])])
	return errs
