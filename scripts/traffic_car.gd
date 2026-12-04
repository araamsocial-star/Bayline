class_name TrafficCar
extends CharacterBody3D
## Ambient traffic: follows a straight lane across the city, pauses on
## collisions, turns around at the map edge.

const CRUISE_SPEED := 8.0

var direction := Vector3.FORWARD
var _stop_timer := 0.0
var _half := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4
	_half = CityBuilder.city_size() * 0.5

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.1, 4.2)
	col.shape = box
	col.position = Vector3(0, 0.75, 0)
	add_child(col)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.0, 0.7, 4.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(randf_range(0.15, 0.9), randf_range(0.15, 0.85), randf_range(0.2, 0.9))
	body_mesh.material = mat
	body.mesh = body_mesh
	body.position = Vector3(0, 0.65, 0)
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7, 0.55, 2.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.1, 0.14, 0.2)
	cabin_mesh.material = glass
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.25, 0.2)
	add_child(cabin)

	rotation.y = atan2(-direction.x, -direction.z)


func _physics_process(delta: float) -> void:
	if _stop_timer > 0.0:
		_stop_timer -= delta
		velocity = Vector3(0, -1.0, 0)
		move_and_slide()
		return

	velocity = direction * CRUISE_SPEED
	velocity.y = -1.0
	move_and_slide()

	if get_slide_collision_count() > 0:
		var col := get_slide_collision(0)
		var other := col.get_collider()
		if other is Vehicle:
			_stop_timer = randf_range(1.5, 3.5)

	if absf(global_position.x) > _half - 4.0 or absf(global_position.z) > _half - 4.0:
		direction = -direction
		rotation.y = atan2(-direction.x, -direction.z)
