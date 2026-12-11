class_name Equipment
extends RefCounted
## Varusteet: yhdeksän paikkaa (pää, vartalo, kädet, amuletti, kaksi sormusta, vyö, saappaat, ase), reppu ja varusteiden vaikutukset (tilastomuokkaajat ja taitotasot). Ei solmuriippuvuuksia.

signal changed

var defs: Dictionary          # equipment.json "items"
var cfg: Dictionary           # koko equipment.json
var skill_defs: Dictionary
var worn: Dictionary = {}     # paikka -> item_id
var bag: Array = []           # ei-puetut item_id:t


func _init(p_cfg: Dictionary, p_skill_defs: Dictionary) -> void:
	cfg = p_cfg
	defs = p_cfg["items"]
	skill_defs = p_skill_defs


func has_def(id: String) -> bool:
	return defs.has(id)


func slot_of(id: String) -> String:
	return str(defs[id]["slot"])


## Paikka, johon varuste puetaan: sormus menee ensimmäiseen vapaaseen sormuspaikkaan (ei vapaata: ensimmäisen tilalle), muut oman tyyppinsä paikkaan.
func target_slot(id: String) -> String:
	var t := slot_of(id)
	if t != "ring":
		return t
	if not worn.has("ring1"):
		return "ring1"
	if not worn.has("ring2"):
		return "ring2"
	return "ring1"


func add_item(id: String) -> bool:
	if not defs.has(id):
		return false
	bag.append(id)
	changed.emit()
	return true


## Pukee varusteen: paikan edellinen varuste menee reppuun. Palauttaa false, jos esinettä ei ole repussa.
func equip(id: String) -> bool:
	var idx := bag.find(id)
	if idx < 0:
		return false
	var slot := target_slot(id)
	bag.remove_at(idx)
	if worn.has(slot):
		bag.append(worn[slot])
	worn[slot] = id
	changed.emit()
	return true


func unequip(slot: String) -> bool:
	if not worn.has(slot):
		return false
	bag.append(worn[slot])
	worn.erase(slot)
	changed.emit()
	return true


func all_ids() -> Array:
	var out: Array = bag.duplicate()
	for s in worn:
		out.append(worn[s])
	return out


## Puettujen varusteiden yhteisvaikutus yhdelle muokkaimelle (sama avaimisto kuin taitojen effects).
func modifier(key: String, skills: SkillSet = null) -> float:
	var total := 0.0
	for s in worn:
		var d: Dictionary = defs[worn[s]]
		total += float(d.get("effects", {}).get(key, 0.0))
		# varusteen antamat taitotasot: taidon vaikutus * varusteen antama taso
		for sid in d.get("skill_levels", {}):
			var eff: Dictionary = skill_defs.get(sid, {}).get("effects", {})
			if eff.has(key):
				total += float(eff[key]) * float(d["skill_levels"][sid])
	return total


## Ihmisluettava kuvaus vaikutuksista.
func describe(id: String) -> String:
	var texts: Array = []
	for p in describe_parts(id):
		texts.append(p["text"])
	return "  ·  ".join(texts)


## Vaikutuksen suuruus tekstinä; nollasta poikkeava arvo ei koskaan pyöristy nollaksi.
static func amount_text(a: float, is_pct: bool) -> String:
	if is_pct:
		return "%d %%" % maxi(1, int(round(a * 100.0))) if a > 0.0 else "0 %"
	if a > 0.0 and a < 0.095:
		return "%.2f" % maxf(a, 0.01)
	if a < 1.0 and a > 0.0 and not is_equal_approx(a, 1.0):
		return "%.1f" % a
	return "%d" % int(round(a))


## Esineen vaikutukset osina: {text: näkyvä teksti, help: selitys (hiiren vihje)}.
func describe_parts(id: String) -> Array:
	var d: Dictionary = defs[id]
	var labels: Dictionary = cfg["labels"]
	var helps: Dictionary = cfg.get("label_help", {})
	var pct: Array = cfg["pct"]
	var parts: Array = []
	for k in d["effects"]:
		var v := float(d["effects"][k])
		var sign_s := "+" if v > 0.0 else "−"
		var shown := amount_text(absf(v), k in pct)
		parts.append({"text": "%s %s%s" % [labels.get(k, k), sign_s, shown], "help": str(helps.get(k, ""))})
	for sid in d.get("skill_levels", {}):
		parts.append({"text": "Skill: %s +%d" % [str(skill_defs[sid]["name"]), int(d["skill_levels"][sid])], "help": str(helps.get("skill", ""))})
	return parts


func serialize() -> Dictionary:
	return {"worn": worn.duplicate(), "bag": bag.duplicate()}


func restore(d: Dictionary) -> void:
	worn.clear()
	bag.clear()
	var moved: Array = []   # worn in a slot the item no longer belongs to (the clubs were once hand items)
	for s in d.get("worn", {}):
		var id := str(d["worn"][s])
		if not defs.has(id):
			continue
		if str(s).rstrip("12") == slot_of(id):
			worn[str(s)] = id
		else:
			moved.append(id)
	for id in d.get("bag", []):
		if defs.has(str(id)):
			bag.append(str(id))
	for id in moved:
		if worn.has(target_slot(id)):
			bag.append(id)
		else:
			worn[target_slot(id)] = id
	changed.emit()
