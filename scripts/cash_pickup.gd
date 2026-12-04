class_name CashPickup
extends Node3D
## Spinning cash stack. Collected on player contact.

var amount := 25
var world_ref: Node3D = null
var _area: Area3D
var _mesh: MeshInstance3D
var _audio: AudioStreamPlayer3D
var _collected := false
var _time := 0.0


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.25, 0.3)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.75, 0.3)
	mat.emission_enabled = true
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
	shape.radius = 1.4
	col.shape = shape
	col.position = Vector3(0, 0.5, 0)
	_area.add_child(col)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)

	_audio = AudioStreamPlayer3D.new()
	_audio.stream = load("res://assets/audio/cash.wav")
	_audio.volume_db = -4.0
	add_child(_audio)


func _process(delta: float) -> void:
	_time += delta
	_mesh.rotation.y += delta * 2.4
	_mesh.position.y = 0.5 + sin(_time * 3.0) * 0.1


func _on_body_entered(body: Node3D) -> void:
	if _collected or not (body is Player):
		return
	_collected = true
	Game.add_money(amount)
	if world_ref != null and world_ref.has_method("toast"):
		world_ref.call("toast", "+ $%d" % amount)
	_mesh.visible = false
	_area.monitoring = false
	_audio.play()
	await _audio.finished
	queue_free()
