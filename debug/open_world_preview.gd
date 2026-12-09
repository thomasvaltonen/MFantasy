extends Node3D
## Developer entry point for the playable 2x2 terrain-streaming prototype.

const SPAWN := Vector2(32.0, 32.0)
const SEED := 7
const STATE_PATH := "user://open_world_preview.json"

var grid: OutdoorChunkGrid
var player: Player
var _world: WorldState


func _ready() -> void:
	GameState.world = null
	_world = WorldState.read(STATE_PATH)
	if _world == null:
		_world = WorldState.create(SEED, "")
	GameState.new_run(_world.world_seed)
	GameState.run.discovered[Instinct.DONE_KEY] = true
	grid = OutdoorChunkGrid.new()
	add_child(grid)
	grid.state_recorded.connect(_save_preview)
	grid.start(_world.world_seed, SPAWN, _world)
	player = Player.new()
	player.immortal = true
	player.position = grid.ground(SPAWN) + Vector3.UP * 0.15
	add_child(player)
	grid.observer = player
	var hud := Hud.new()
	hud.player = player
	add_child(hud)


func _save_preview() -> void:
	if not _world.write(STATE_PATH):
		Events.message.emit("Could not save the preview.", "warn")


func _process(_delta: float) -> void:
	# Return to the prototype when walking beyond its finite terrain.
	if player != null and player.global_position.y < -8.0:
		player.global_position = grid.ground(SPAWN) + Vector3.UP * 0.15
		player.velocity = Vector3.ZERO
