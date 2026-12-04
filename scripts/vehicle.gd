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

var _cam: Camera3D
var _engine_audio: AudioStreamPlayer3D
var _bumper: Area3D
var _body_mat: StandardMaterial3D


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
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(randf_range(0.2, 0.9), randf_range(0.2, 0.7), randf_range(0.25, 0.8))
	_body_mat.metallic = 0.4
	_body_mat.roughness = 0.35

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.1, 4.2)
	col.shape = box
	col.position = Vector3(0, 0.75, 0)
	add_child(col)

	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.0, 0.7, 4.2)
	chassis_mesh.material = _body_mat
	chassis.mesh = chassis_mesh
	chassis.position = Vector3(0, 0.65, 0)
	add_child(chassis)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7, 0.55, 2.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.1, 0.14, 0.2)
	glass.metallic = 0.8
	glass.roughness = 0.1
	cabin_mesh.material = glass
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.25, 0.2)
	add_child(cabin)

	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.34
	wheel_mesh.bottom_radius = 0.34
	wheel_mesh.height = 0.25
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.06, 0.06, 0.06)
	wheel_mesh.material = wheel_mat
	for wx in [-0.95, 0.95]:
		for wz in [-1.4, 1.4]:
			var wheel := MeshInstance3D.new()
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees = Vector3(0, 0, 90)
			wheel.position = Vector3(wx, 0.34, wz)
			add_child(wheel)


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
		speed += ACCEL * throttle * delta
	elif throttle < 0.0:
		if speed > 0.5:
			speed -= BRAKE * delta
		else:
			speed = maxf(speed + ACCEL * throttle * 0.6 * delta, -MAX_REVERSE)
	else:
		speed = move_toward(speed, 0.0, FRICTION * delta)
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)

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
