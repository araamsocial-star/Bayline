class_name PoliceCar
extends Vehicle
## AI patrol car: chases the player while wanted, siren and flashing light
## bar. Busting is resolved by the world when a unit stays close to a
## stopped player.

var target: Node3D = null
var _siren: AudioStreamPlayer3D
var _light_red: MeshInstance3D
var _light_blue: MeshInstance3D
var _flash_time := 0.0


func _ready() -> void:
	is_police = true
	super._ready()
	_body_mat.albedo_color = Color(0.9, 0.92, 0.95)
	_build_light_bar()

	_siren = AudioStreamPlayer3D.new()
	_siren.stream = load("res://assets/audio/siren.wav")
	_siren.volume_db = -6.0
	_siren.max_distance = 80.0
	add_child(_siren)
	_siren.finished.connect(_siren.play)
	_siren.play()


func _build_light_bar() -> void:
	var bar := StandardMaterial3D.new()
	bar.albedo_color = Color(0.1, 0.1, 0.12)
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(1.2, 0.12, 0.4)
	base_mesh.material = bar
	base.mesh = base_mesh
	base.position = Vector3(0, 1.6, 0.2)
	add_child(base)

	_light_red = _make_lamp(Color(1.0, 0.1, 0.1), Vector3(-0.35, 1.72, 0.2))
	_light_blue = _make_lamp(Color(0.15, 0.3, 1.0), Vector3(0.35, 1.72, 0.2))


func _make_lamp(color: Color, pos: Vector3) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.4, 0.16, 0.35)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if target != null:
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		var dist := to_target.length()
		var forward := -global_transform.basis.z
		var dir := to_target.normalized()
		var cross := forward.cross(dir).y
		steer = clampf(-cross * 2.2, -1.0, 1.0)
		if dist < 5.0:
			throttle = 0.0
		elif forward.dot(dir) < -0.35 and speed < 3.0:
			throttle = -0.7
			steer = -steer
		else:
			throttle = 1.0
	_drive(delta, throttle, steer)

	_flash_time += delta
	var flip := fmod(_flash_time, 0.5) < 0.25
	if _light_red != null:
		_light_red.visible = flip
	if _light_blue != null:
		_light_blue.visible = not flip


func _update_engine_audio() -> void:
	pass


func stop_siren() -> void:
	if _siren != null and _siren.playing:
		_siren.stop()
