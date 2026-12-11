extends Node
## Osumatuntuma: kameran tärähdys ja (valinnainen) hitstop.
## Hitstop on oletuksena pois päältä (balance.json -> feel.hitstop), koska hidastus taistelussa ei tuntunut hyvältä.

signal shake(amount: float, duration: float)
signal denied(what: String)                    ## an action could not happen: "stamina", "mp" or "slot:<n>"
signal used(slot: int)                         ## a skill slot fired
signal flash(color: Color, alpha: float)       ## a full-screen flash for a big moment
signal title(text: String, sub: String)        ## a name card: arrival, a new form
signal punch(degrees: float)                  ## a short squeeze of the view on a weighty blow
signal incoming(toward: Vector3)               ## something is coming from this direction (an amber wash on that screen edge)
signal hurt(toward: Vector3, frac: float)      ## the player was hit from this direction for this share of max health

var _stopping := false


func hitstop_enabled() -> bool:
	return bool(DataDB.balance.get("feel", {}).get("hitstop", false))


func hitstop(duration: float, time_scale: float = 0.04) -> void:
	if not hitstop_enabled() or _stopping or duration <= 0.0:
		return
	_stopping = true
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_stopping = false


func reset() -> void:
	_stopping = false
	Engine.time_scale = 1.0
