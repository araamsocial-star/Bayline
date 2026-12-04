class_name LevelManager
extends Node
## Story missions ("levels") run inside the live world. Types:
##   deliveries  - N package pickups + dropoffs against the clock
##   checkpoints - race through N road markers
##   escape      - get given W stars, then lose the cops
##   survive     - hold W stars for S seconds without being busted, then escape
## Completing level i unlocks i+1 (persisted via Game.levels_completed).

const LEVELS: Array[Dictionary] = [
	{"name": "First Delivery", "brief": "Grab the package and deliver it.", "kind": "deliveries", "count": 1, "time": 100.0, "reward": 200},
	{"name": "Rush Hour", "brief": "Deliver 3 packages before the clock runs out.", "kind": "deliveries", "count": 3, "time": 220.0, "reward": 500},
	{"name": "Costa Sprint", "brief": "Hit all 6 checkpoints - a car helps.", "kind": "checkpoints", "count": 6, "time": 150.0, "reward": 1200},
	{"name": "Escape Artist", "brief": "The heat is on. Lose the cops.", "kind": "escape", "stars": 2, "time": 150.0, "reward": 800},
	{"name": "Most Wanted", "brief": "Survive 60s at 3 stars, then escape.", "kind": "survive", "stars": 3, "survive": 60.0, "time": 240.0, "reward": 2000},
]

const MARKER_PICKUP := Color(1.0, 0.85, 0.2)
const MARKER_DROP := Color(0.2, 0.9, 1.0)
const MARKER_CHECKPOINT := Color(0.5, 1.0, 0.4)

var world: Node3D = null
var level_index := 0

var _def: Dictionary = {}
var _time_left := 0.0
var _done_count := 0
var _survive_left := 0.0
var _phase := 0
var _finished := false


func _ready() -> void:
	name = "LevelManager"
	world.set("level_manager", self)
	_def = LEVELS[level_index]
	_time_left = _def.time
	if _def.kind == "escape" or _def.kind == "survive":
		_phase = 1
		_survive_left = _def.get("survive", 0.0)
		Game.set_wanted(_def.stars)
		Game.heat = maxf(Game.heat, Game.heat_for_stars(_def.stars))
	world.set("level_active", true)
	_next_objective()
	world.call("toast", "LEVEL %d: %s" % [level_index + 1, _def.name])
	world.call("toast", _def.brief)


func _process(delta: float) -> void:
	if _finished:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_end(false, "Out of time")
		return
	if _def.kind == "survive" and _phase == 1:
		if Game.wanted_stars <= 0:
			Game.set_wanted(_def.stars)
			Game.heat = Game.heat_for_stars(_def.stars)
		_survive_left -= delta
		if _survive_left <= 0.0:
			_phase = 2
			world.call("toast", "Now lose them!")
	if _def.kind == "escape" and Game.wanted_stars == 0:
		_end(true, "Clean getaway")
	elif _def.kind == "survive" and _phase == 2 and Game.wanted_stars == 0:
		_end(true, "Clean getaway")


func objective_text() -> String:
	var t := "%s - %.0fs" % [_def.name, maxf(0.0, _time_left)]
	match _def.kind:
		"deliveries":
			return "%s | Package %d/%d" % [t, _done_count + 1, _def.count]
		"checkpoints":
			return "%s | Checkpoint %d/%d" % [t, _done_count + 1, _def.count]
		"escape":
			return "%s | Lose the cops" % t
		"survive":
			if _phase == 1:
				return "%s | Survive %.0fs more" % [t, maxf(0.0, _survive_left)]
			return "%s | Escape the cops!" % t
	return t


## Called by the world when the player enters the active marker.
func on_marker_reached() -> void:
	if _finished:
		return
	match _def.kind:
		"deliveries":
			_done_count += 1
			if _done_count >= _def.count:
				_end(true, "All packages delivered")
			else:
				_next_objective()
				world.call("toast", "Package %d of %d" % [_done_count + 1, _def.count])
		"checkpoints":
			_done_count += 1
			if _done_count >= _def.count:
				_end(true, "Checkpoint race won")
			else:
				_next_objective()


func _next_objective() -> void:
	var color := MARKER_DROP
	var pos := Vector3.ZERO
	var city: CityBuilder = world.get("city")
	match _def.kind:
		"deliveries":
			color = MARKER_PICKUP if _done_count % 2 == 0 else MARKER_DROP
			pos = city.sidewalk_point_far_from(world.player.global_position, 60.0)
		"checkpoints":
			color = MARKER_CHECKPOINT
			pos = city.road_point_far_from(world.player.global_position, 60.0, 160.0)
	world.call("_spawn_marker", pos, color)


func _end(success: bool, reason: String) -> void:
	_finished = true
	world.set("level_active", false)
	world.set("level_manager", null)
	world.call("_clear_marker")
	if success:
		var reward := int(_def.reward)
		Game.add_money(reward)
		Game.levels_completed = maxi(Game.levels_completed, level_index + 1)
		Game.pending_level = 0
		Game.save_game(world.player.global_position)
		world.call("toast", "LEVEL COMPLETE! +$%d (%s)" % [reward, reason])
		if level_index + 1 < LEVELS.size():
			world.call("toast", "Unlocked: %s" % LEVELS[level_index + 1].name)
	else:
		Game.pending_level = 0
		if _def.kind == "escape" or _def.kind == "survive":
			Game.set_wanted(0)
		world.call("toast", "LEVEL FAILED - %s" % reason)
	world.call("toast", "Back to free roam")
	queue_free()
