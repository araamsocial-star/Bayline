class_name CarModels
## Helpers for the Quaternius realistic car FBX pack. The models are already
## at real-world scale (roughly 2m wide, 4m long) and their front axle sits
## at +Z, while Bayline vehicles drive toward -Z, hence the 180-degree flip.

const POLICE: Array[String] = [
	"res://assets/models/cars/Cop.fbx",
	"res://assets/models/cars/Cop_SUV.fbx",
]
const CIVILIAN: Array[String] = [
	"res://assets/models/cars/Taxi.fbx",
	"res://assets/models/cars/SUV.fbx",
	"res://assets/models/cars/NormalCar1.fbx",
	"res://assets/models/cars/NormalCar2.fbx",
	"res://assets/models/cars/SportsCar.fbx",
	"res://assets/models/cars/SportsCar2.fbx",
]


static func attach(parent: Node3D, police := false, model_path := "") -> Node3D:
	var pool := POLICE if police else CIVILIAN
	var chosen := model_path if model_path != "" else pool[randi() % pool.size()]
	var scene: PackedScene = load(chosen)
	var visual := Node3D.new()
	visual.name = "Visual"
	visual.rotation.y = PI
	visual.add_child(scene.instantiate())
	parent.add_child(visual)
	return visual


static func top_y(visual: Node3D) -> float:
	var aabb := CharacterModels.measure(visual)
	return aabb.position.y + aabb.size.y
