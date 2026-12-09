extends Node3D
## Developer entry point for the playable 2x2 terrain-streaming prototype.

const SPAWN := Vector2(32.0, 32.0)
const SEED := 7

var grid: OutdoorChunkGrid
var player: Player


func _ready() -> void:
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_run(SEED)
	grid = OutdoorChunkGrid.new()
	add_child(grid)
	grid.start(SEED, SPAWN)
	player = Player.new()
	player.immortal = true
	player.position = grid.ground(SPAWN) + Vector3.UP * 0.15
	add_child(player)
	grid.observer = player
	var hud := Hud.new()
	hud.player = player
	add_child(hud)


func _process(_delta: float) -> void:
	# Return to the prototype when walking beyond its finite terrain.
	if player != null and player.global_position.y < -8.0:
		player.global_position = grid.ground(SPAWN) + Vector3.UP * 0.15
		player.velocity = Vector3.ZERO
