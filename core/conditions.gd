class_name Conditions
extends RefCounted
## Pieni JSON-ehtokieli. Esim. {"all": [{"stat": "speed", "gte": 40}, {"counter": "kills_while_hidden", "gte": 15}]}
## ctx = {"counters": {}, "skills": {id: taso}, "stats": {nimi: arvo}}

const OPS := ["gte", "gt", "lte", "lt", "eq"]
const SOURCES := ["counter", "skill", "stat", "flag", "pouch", "quest", "rank", "supplies", "community", "story", "time"]


static func evaluate(cond: Dictionary, ctx: Dictionary) -> bool:
	if cond.is_empty():
		return true
	if cond.has("all"):
		for c in cond["all"]:
			if not evaluate(c, ctx):
				return false
		return true
	if cond.has("any"):
		for c in cond["any"]:
			if evaluate(c, ctx):
				return true
		return false
	if cond.has("not"):
		return not evaluate(cond["not"], ctx)
	if cond.has("form"):
		return str(ctx.get("form", "")) == str(cond["form"])
	var value := _value(cond, ctx)
	for op in OPS:
		if cond.has(op):
			var rhs: float = cond[op]
			match op:
				"gte": return value >= rhs
				"gt": return value > rhs
				"lte": return value <= rhs
				"lt": return value < rhs
				"eq": return is_equal_approx(value, rhs)
	return false


static func _value(cond: Dictionary, ctx: Dictionary) -> float:
	if cond.has("counter"):
		return float(ctx.get("counters", {}).get(cond["counter"], 0.0))
	if cond.has("skill"):
		return float(ctx.get("skills", {}).get(cond["skill"], 0))
	if cond.has("stat"):
		return float(ctx.get("stats", {}).get(cond["stat"], 0.0))
	if cond.has("pouch"):
		return float(ctx.get("pouch", {}).get(cond["pouch"], 0))
	if cond.has("quest"):
		return float(ctx.get("quests", {}).get(cond["quest"], 0))   # Quests state codes
	if cond.has("rank"):
		return float(ctx.get("rank", 0))
	if cond.has("community"):
		return float(ctx.get("community", {}).get(cond["community"], 0.0))
	if cond.has("supplies"):
		return 1.0 if bool(ctx.get("supplies", {}).get(cond["supplies"], false)) else 0.0
	if cond.has("time"):
		return float(ctx.get("time", {}).get(cond["time"], 0.0))   # "hour" (0-24) tai "night" (1 yöllä, Ecology.is_night)
	if cond.has("story"):
		return float(ctx.get("story", {}).get(cond["story"], 0.0))   # saved world story marks (WorldState.flags.story)
	if cond.has("flag"):
		return 1.0 if bool(ctx.get("flags", {}).get(cond["flag"], false)) else 0.0   # on/off switches such as "hooded"
	return 0.0


## Palauttaa virheilmoitukset (tyhjä = kunnossa).
static func validate(cond: Variant, where: String) -> Array[String]:
	var errs: Array[String] = []
	if not (cond is Dictionary):
		errs.append("%s: ehto ei ole objekti" % where)
		return errs
	var d: Dictionary = cond
	if d.is_empty():
		return errs
	for k in ["all", "any"]:
		if d.has(k):
			if not (d[k] is Array):
				errs.append("%s: '%s' vaatii listan" % [where, k])
			else:
				for c in d[k]:
					errs.append_array(validate(c, where + "." + k))
			return errs
	if d.has("not"):
		return validate(d["not"], where + ".not")
	if d.has("form"):
		return errs
	var has_source := false
	for s in SOURCES:
		if d.has(s):
			has_source = true
	var has_op := false
	for o in OPS:
		if d.has(o):
			has_op = true
	if not has_source or not has_op:
		errs.append("%s: lehtiehto tarvitsee lähteen (%s) ja vertailun (%s)" % [where, ", ".join(SOURCES), ", ".join(OPS)])
	return errs
