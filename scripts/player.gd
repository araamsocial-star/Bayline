class_name Player
extends CharacterBody3D
## Third-person on-foot controller: walk / sprint / jump, camera orbit,
## punch (rises heat), enter & exit nearby vehicles.

const WALK_SPEED := 4.2
const SPRINT_SPEED := 7.6
const ACCEL := 14.0
const JUMP_SPEED := 4.6
const GRAVITY := 14.0
const PUNCH_COOLDOWN := 0.55

var world: Node3D = null
var in_vehicle: Vehicle = null

var cam_yaw := 0.0
var cam_pitch := -14.0
var punch_cooldown := 0.0
var _anim_time := 0.0

var _pivot: Node3D
var _camera: Camera3D
var _model: Node3D
var _arm: MeshInstance3D
var _punch_audio: AudioStreamPlayer


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	col.shape = cap
	col.position = Vector3(0, 0.85, 0)
	add_child(col)

	_model = Node3D.new()
	add_child(_model)
	_build_body()

	_pivot = Node3D.new()
	_pivot.position = Vector3(0, 1.55, 0)
	add_child(_pivot)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 0.7, 4.4)
	_camera.rotation_degrees.x = cam_pitch
	_camera.far = 600.0
	_pivot.add_child(_camera)
	_camera.current = true

	_punch_audio = AudioStreamPlayer.new()
	_punch_audio.stream = load("res://assets/audio/punch.wav")
	_punch_audio.volume_db = -4.0
	add_child(_punch_audio)


func _build_body() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.87, 0.68, 0.55)
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color(0.16, 0.45, 0.55)
	var pants := StandardMaterial3D.new()
	pants.albedo_color = Color(0.2, 0.2, 0.25)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.26
	torso_mesh.height = 1.0
	torso_mesh.material = shirt
	torso.mesh = torso_mesh
	torso.position = Vector3(0, 1.05, 0)
	_model.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.17
	head_mesh.height = 0.34
	head_mesh.material = skin
	head.mesh = head_mesh
	head.position = Vector3(0, 1.78, 0)
	_model.add_child(head)

	var legs := MeshInstance3D.new()
	var legs_mesh := CapsuleMesh.new()
	legs_mesh.radius = 0.2
	legs_mesh.height = 0.85
	legs_mesh.material = pants
	legs.mesh = legs_mesh
	legs.position = Vector3(0, 0.42, 0)
	_model.add_child(legs)

	_arm = MeshInstance3D.new()
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.09
	arm_mesh.height = 0.75
	arm_mesh.material = shirt
	_arm.mesh = arm_mesh
	_arm.position = Vector3(0.34, 1.15, 0)
	_model.add_child(_arm)


func _unhandled_input(event: InputEvent) -> void:
	if Game.is_mobile():
		return
	if event is InputEventMouseMotion:
		cam_yaw -= event.relative.x * 0.0032
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.0032, -60.0, 28.0)


func _move_input() -> Vector2:
	if Game.is_mobile():
		return Game.touch_move
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	return v.limit_length(1.0)


func _wants_sprint() -> bool:
	return Input.is_physical_key_pressed(KEY_SHIFT) or Game.touch_sprint


func _wants_punch() -> bool:
	return Input.is_physical_key_pressed(KEY_F) \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
		or Game.consume_touch_punch()


func _wants_interact() -> bool:
	return Input.is_physical_key_pressed(KEY_E) or Game.consume_touch_enter()


func _physics_process(delta: float) -> void:
	punch_cooldown = maxf(0.0, punch_cooldown - delta)

	if in_vehicle != null:
		global_position = in_vehicle.global_position
		_update_camera(delta, true)
		if _wants_interact() and in_vehicle.speed < 6.0:
			exit_vehicle()
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP_SPEED

	var input := _move_input()
	var fwd := -_pivot.global_transform.basis.z
	var right := _pivot.global_transform.basis.x
	var dir := right * input.x - fwd * input.y
	if dir.length() > 1.0:
		dir = dir.normalized()
	var sprinting := _wants_sprint() and input != Vector2.ZERO
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta * speed * 0.5)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta * speed * 0.5)
	move_and_slide()

	if velocity.length() > 0.6:
		var heading := atan2(-velocity.x, -velocity.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, heading, 10.0 * delta)
		_anim_time += delta * velocity.length() * 1.6
		_model.position.y = absf(sin(_anim_time)) * 0.06
		if _arm != null:
			_arm.rotation.x = sin(_anim_time) * 0.7
	else:
		_model.position.y = 0.0
		if _arm != null:
			_arm.rotation.x = 0.0

	if _wants_punch() and punch_cooldown <= 0.0:
		_do_punch()

	if _wants_interact() and world != null:
		var v: Vehicle = world.nearest_vehicle(global_position, 3.6)
		if v != null:
			enter_vehicle(v)

	_update_camera(delta, false)


func _update_camera(delta: float, following_vehicle: bool) -> void:
	if Game.is_mobile():
		var target_yaw := 0.0
		if following_vehicle and in_vehicle != null:
			target_yaw = in_vehicle.rotation.y
		else:
			target_yaw = _model.rotation.y
		cam_yaw = lerp_angle(cam_yaw, target_yaw, 3.0 * delta)
		cam_pitch = lerpf(cam_pitch, -16.0, 2.0 * delta)
	_pivot.rotation.y = cam_yaw
	_camera.rotation.x = deg_to_rad(cam_pitch)


func _do_punch() -> void:
	punch_cooldown = PUNCH_COOLDOWN
	if _arm != null:
		var tw := create_tween()
		tw.tween_property(_arm, "rotation:x", -2.2, 0.09)
		tw.tween_property(_arm, "rotation:x", 0.0, 0.22)
	if _punch_audio != null:
		_punch_audio.play()

	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 1.1
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	var forward := -_model.global_transform.basis.z
	params.transform = Transform3D(Basis(), global_position + Vector3(0, 0.9, 0) + forward * 0.9)
	params.collision_mask = 8
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var hits := space.intersect_shape(params, 8)
	for hit in hits:
		var body: Object = hit.get("collider")
		if body != null and body.has_method("on_punched"):
			body.call("on_punched")
			if world != null and world.has_method("on_npc_assaulted"):
				world.call("on_npc_assaulted")
			break


func heading() -> float:
	return _model.rotation.y


func enter_vehicle(v: Vehicle) -> void:
	if in_vehicle != null:
		return
	in_vehicle = v
	v.set_driver(self)
	visible = false
	collision_layer = 0
	_camera.current = false
	cam_yaw = v.rotation.y


func exit_vehicle() -> void:
	if in_vehicle == null:
		return
	var v := in_vehicle
	in_vehicle = null
	v.set_driver(null)
	var side := v.global_transform.basis.x
	global_position = v.global_position + side * 2.4 + Vector3(0, 0.4, 0)
	visible = true
	collision_layer = 2
	velocity = Vector3.ZERO
	_camera.current = true
