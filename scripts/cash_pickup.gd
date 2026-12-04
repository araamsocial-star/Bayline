class_name CashPickup
extends Node3D
## Spinning cash stack. Collected on player contact. Rare variant is a gold
## briefcase with a bigger pickup radius and a louder, higher-pitched chime.

var amount := 25
var rare := false
var world_ref: Node3D = null
var _area: Area3D
var _mesh: MeshInstance3D
var _audio: AudioStreamPlayer3D
var _collected := false
var _time := 0.0


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	if rare:
		box.size = Vector3(0.75, 0.5, 0.4)
		mat.albedo_color = Color(1.0, 0.82, 0.25)
		mat.emission = Color(1.0, 0.7, 0.1)
		mat.emission_energy_multiplier = 2.4
		mat.metallic = 0.6
		mat.roughness = 0.25
	else:
		box.size = Vector3(0.45, 0.25, 0.3)
		mat.albedo_color = Color(0.2, 0.75, 0.3)
		mat.emission = Color(0.1, 0.6, 0.15)
		mat.emission_energy_multiplier = 1.2
	box.material = mat
	_mesh.mesh = box
	_mesh.position = Vector3(0, 0.5, 0)
	add_child(_mesh)

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.8 if rare else 1.4
	col.shape = shape
	col.position = Vector3(0, 0.5, 0)
	_area.add_child(col)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)

	_audio = AudioStreamPlayer3D.new()
	_audio.stream = load("res://assets/audio/cash.wav")
	_audio.volume_db = -2.0 if rare else -4.0
	add_child(_audio)


func _process(delta: float) -> void:
	_time += delta
	var spin := 4.5 if rare else 2.4
	_mesh.rotation.y += delta * spin
	var base_y := 0.75 if rare else 0.5
	var bob := 0.18 if rare else 0.1
	_mesh.position.y = base_y + sin(_time * 3.0) * bob
	var pulse := 1.0 + sin(_time * 6.0) * (0.12 if rare else 0.0)
	_mesh.scale = Vector3.ONE * pulse


func _on_body_entered(body: Node3D) -> void:
	if _collected or not (body is Player):
		return
	_collected = true
	Game.add_money(amount)
	if world_ref != null and world_ref.has_method("toast"):
		if rare:
			world_ref.call("toast", "BRIEFCASE! + $%d" % amount)
		else:
			world_ref.call("toast", "+ $%d" % amount)
	if world_ref != null and world_ref.get("hud") != null:
		var hud: Node = world_ref.get("hud")
		if rare:
			hud.call("popup", "BRIEFCASE +$%d" % amount, Color(1.0, 0.8, 0.2))
		else:
			hud.call("popup", "+$%d" % amount, Color(0.45, 0.9, 0.5))
	_audio.pitch_scale = randf_range(1.1, 1.25) if rare else randf_range(0.9, 1.1)
	_mesh.visible = false
	_area.monitoring = false
	_audio.play()
	await _audio.finished
	queue_free()
