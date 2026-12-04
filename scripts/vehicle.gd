class_name Vehicle
extends CharacterBody3D
## Arcade vehicle: drivable by the player or AI (police override _drive
## inputs). Includes chase camera, engine audio and an NPC bumper detector.

const MAX_SPEED := 26.0
const MAX_REVERSE := 8.0
const ACCEL := 11.0
const BRAKE := 20.0
const FRICTION := 5.0
const TURN_SPEED := 1.9

var speed := 0.0
var driver: Player = null
var is_police := false
var perf_speed := 1.0
var perf_accel := 1.0

var _cam: Camera3D
var _visual: Node3D
var _engine_audio: AudioStreamPlayer3D
var _bumper: Area3D
var _crash_shake_cd := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_build_body()
	_build_camera()
	_build_bumper()

	_engine_audio = AudioStreamPlayer3D.new()
	_engine_audio.stream = load("res://assets/audio/engine.wav")
	_engine_audio.volume_db = -10.0
	_engine_audio.max_distance = 40.0
	add_child(_engine_audio)
	_engine_audio.finished.connect(_engine_audio.play)


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.1, 4.2)
	col.shape = box
	col.position = Vector3(0, 0.75, 0)
	add_child(col)

	_visual = CarModels.attach(self, is_police)


func visual_top() -> float:
	if _visual == null:
		return 1.5
	return CarModels.top_y(_visual)


func _build_camera() -> void:
	_cam = Camera3D.new()
	_cam.position = Vector3(0, 5.6, 9.2)
	_cam.rotation_degrees.x = -22.0
	_cam.far = 600.0
	add_child(_cam)
	_cam.current = false


func _build_bumper() -> void:
	_bumper = Area3D.new()
	_bumper.collision_layer = 0
	_bumper.collision_mask = 2 | 8
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.1, 1.2, 1.6)
	col.shape = box
	col.position = Vector3(0, 0.8, -2.7)
	_bumper.add_child(col)
	add_child(_bumper)


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if driver != null:
		throttle = _read_throttle()
		steer = _read_steer()
	_drive(delta, throttle, steer)
	_check_bumper()
	_update_engine_audio()
	_update_fov(delta)
	_crash_shake_cd = maxf(0.0, _crash_shake_cd - delta)


func _read_throttle() -> float:
	var t := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		t += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		t -= 1.0
	if Game.is_mobile():
		t = -Game.touch_move.y
	return clampf(t, -1.0, 1.0)


func _read_steer() -> float:
	var s := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		s -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		s += 1.0
	if Game.is_mobile():
		s = Game.touch_move.x
	return clampf(s, -1.0, 1.0)


func _drive(delta: float, throttle: float, steer: float) -> void:
	if throttle > 0.0:
		speed += ACCEL * perf_accel * throttle * delta
	elif throttle < 0.0:
		if speed > 0.5:
			speed -= BRAKE * delta
		else:
			speed = maxf(speed + ACCEL * throttle * 0.6 * delta, -MAX_REVERSE)
	else:
		speed = move_toward(speed, 0.0, FRICTION * delta)
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED * perf_speed)

	var turn := steer * TURN_SPEED * delta * clampf(absf(speed) / 8.0, 0.0, 1.0) * signf(speed)
	rotation.y -= turn

	velocity = -global_transform.basis.z * speed
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = -1.0
	move_and_slide()

	if get_slide_collision_count() > 0 and absf(speed) > 12.0:
		var col := get_slide_collision(0)
		var other := col.get_collider()
		if other != null and not (other is Player):
			speed *= 0.35
			if _crash_shake_cd <= 0.0:
				_crash_shake_cd = 0.6
				camera_shake(0.5)


func _check_bumper() -> void:
	if absf(speed) < 7.0:
		return
	for body in _bumper.get_overlapping_bodies():
		if body is NPC:
			body.on_run_over(absf(speed))


func _update_engine_audio() -> void:
	if _engine_audio == null:
		return
	if driver != null:
		if not _engine_audio.playing:
			_engine_audio.play()
		_engine_audio.pitch_scale = 0.7 + absf(speed) / MAX_SPEED * 0.9
	elif _engine_audio.playing:
		_engine_audio.stop()


func _update_fov(delta: float) -> void:
	if _cam == null or driver == null or not _cam.current:
		return
	var target := 75.0 + 13.0 * absf(speed) / (MAX_SPEED * perf_speed)
	_cam.fov = lerpf(_cam.fov, target, minf(3.0 * delta, 1.0))


func set_driver(p: Player) -> void:
	driver = p
	if _cam != null:
		_cam.current = p != null


func camera_shake(amount: float) -> void:
	if _cam == null:
		return
	var tw := create_tween()
	tw.tween_property(_cam, "position:z", 9.2 + amount, 0.08)
	tw.tween_property(_cam, "position:z", 9.2, 0.15)
