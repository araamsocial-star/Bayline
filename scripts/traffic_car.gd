class_name TrafficCar
extends CharacterBody3D
## Ambient traffic: follows a straight lane across the city, pauses on
## collisions, turns around at the map edge.

const CRUISE_SPEED := 8.0

var direction := Vector3.FORWARD
var axis := 0
var line := 0.0
var _stop_timer := 0.0
var _blocked_time := 0.0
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

	CarModels.attach(self)

	rotation.y = atan2(-direction.x, -direction.z)


func _physics_process(delta: float) -> void:
	if _stop_timer > 0.0:
		_stop_timer -= delta
		velocity = Vector3(0, -1.0, 0)
		move_and_slide()
		_blocked_time += delta
		if _blocked_time > 6.0:
			_turn_around()
		return
	_blocked_time = 0.0

	velocity = direction * CRUISE_SPEED
	velocity.y = -1.0
	move_and_slide()

	if get_slide_collision_count() > 0:
		var col := get_slide_collision(0)
		var other := col.get_collider()
		if other is Vehicle:
			_stop_timer = randf_range(1.5, 3.5)

	if absf(global_position.x) > _half - 4.0 or absf(global_position.z) > _half - 4.0:
		_turn_around()


## Flips direction AND mirrors to the opposite lane, so a turned car never
## drives head-on into traffic it was just following.
func _turn_around() -> void:
	direction = -direction
	rotation.y = atan2(-direction.x, -direction.z)
	_blocked_time = 0.0
	_stop_timer = 0.0
	if axis == 0:
		global_position.x = 2.0 * line - global_position.x
	else:
		global_position.z = 2.0 * line - global_position.z
