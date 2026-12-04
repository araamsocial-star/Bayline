class_name NPC
extends CharacterBody3D
## Pedestrian: wanders sidewalks, flees when heat is up, gets knocked down
## by punches or speeding cars, sometimes drops cash.

enum State { WANDER, FLEE, DOWN }

const WALK_SPEED := 1.7
const RUN_SPEED := 5.2
const GRAVITY := 14.0

var state: int = State.WANDER
var target := Vector3.ZERO
var city: CityBuilder = null
var world: Node3D = null
var _down_timer := 0.0
var _model: Node3D
var _anims: Dictionary = {}
var _current_anim := ""
var _retarget_time := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	col.shape = cap
	col.position = Vector3(0, 0.8, 0)
	add_child(col)

	_model = Node3D.new()
	add_child(_model)
	var char_node := CharacterModels.create(CharacterModels.random_path(), randf_range(1.62, 1.82))
	_model.add_child(char_node)
	_anims = CharacterModels.find_anims(char_node)
	_play_anim("walk")

	if city != null:
		target = city.random_sidewalk_point()


func _play_anim(key: String) -> void:
	if _anims.is_empty():
		return
	var anim_name: String = _anims.get(key, "")
	if anim_name == "" or anim_name == _current_anim:
		return
	(_anims.player as AnimationPlayer).play(anim_name)
	_current_anim = anim_name


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	match state:
		State.WANDER:
			_wander(delta)
		State.FLEE:
			_flee(delta)
		State.DOWN:
			velocity.x = 0.0
			velocity.z = 0.0
			_down_timer -= delta
			if _down_timer <= 0.0:
				_get_up()

	move_and_slide()

	if velocity.length() > 0.4:
		var heading := atan2(-velocity.x, -velocity.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, heading, 8.0 * delta)
		if state == State.FLEE:
			_play_anim("run")
		else:
			_play_anim("walk")
	elif state != State.DOWN:
		_play_anim("idle")


func _wander(delta: float) -> void:
	_retarget_time -= delta
	if _retarget_time <= 0.0 or global_position.distance_to(target) < 1.5:
		if city != null:
			target = city.random_sidewalk_point()
		_retarget_time = randf_range(6.0, 14.0)
	_steer_toward(target, WALK_SPEED, delta)
	_maybe_flee()


func _flee(delta: float) -> void:
	_retarget_time -= delta
	if _retarget_time <= 0.0 or global_position.distance_to(target) < 1.5:
		var away := (global_position - _player_pos()).normalized()
		if away.length() < 0.1:
			away = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		target = global_position + away * 40.0 + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
		if city != null:
			var lo := city.world_min() + 4.0
			var hi := -city.world_min() - 4.0
			target.x = clampf(target.x, lo, hi)
			target.z = clampf(target.z, lo, hi)
		_retarget_time = 4.0
	_steer_toward(target, RUN_SPEED, delta)
	_maybe_flee()


func _maybe_flee() -> void:
	if Game.wanted_stars <= 0:
		if state == State.FLEE:
			state = State.WANDER
		return
	if world != null:
		var player: Player = world.get("player")
		if player != null and global_position.distance_to(player.global_position) < 22.0:
			if state != State.FLEE:
				state = State.FLEE
				_retarget_time = 0.0


func _player_pos() -> Vector3:
	if world != null:
		var player: Player = world.get("player")
		if player != null:
			return player.global_position
	return global_position


func _steer_toward(dest: Vector3, speed: float, delta: float) -> void:
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length() < 0.5:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed


func on_punched() -> void:
	if state == State.DOWN:
		return
	_knock_down(6.0, 0.5)


func on_run_over(impact_speed: float) -> void:
	if state == State.DOWN:
		return
	_knock_down(8.0, 0.75)
	if world != null and world.has_method("on_npc_run_over"):
		world.call("on_npc_run_over", impact_speed)


func _knock_down(duration: float, cash_chance: float) -> void:
	state = State.DOWN
	_down_timer = duration
	_model.rotation.x = deg_to_rad(-80.0)
	_model.position.y = -0.2
	velocity = Vector3.ZERO
	if not _anims.is_empty():
		(_anims.player as AnimationPlayer).pause()
	if randf() < cash_chance and world != null and world.has_method("spawn_cash"):
		var amount := int(randf_range(15.0, 60.0))
		world.call("spawn_cash", global_position + Vector3(0, 0.5, 0), amount)


func _get_up() -> void:
	state = State.WANDER
	_model.rotation.x = 0.0
	_model.position.y = 0.0
	_retarget_time = 0.0
	_current_anim = ""
	_play_anim("walk")
