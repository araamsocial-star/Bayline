extends Node
## Model integration check: boots the real world and verifies the CC0 packs
## are actually attached, animated and measurable. Exits 0 on success.

var _fails := 0
var _world: Node3D
var _frame := 0


func _ready() -> void:
	var ps: PackedScene = load("res://scenes/world.tscn")
	_world = ps.instantiate()
	add_child(_world)


func _process(_d: float) -> void:
	_frame += 1
	if _frame < 12:
		return
	set_process(false)
	_run_checks()
	get_tree().quit(1 if _fails > 0 else 0)


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		_fails += 1
		print("FAIL: ", label)


func _run_checks() -> void:
	var player: Player = _world.get("player")
	var model: Node3D = player.get("_model")
	var skels := model.find_children("*", "Skeleton3D", true, false)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	_check(skels.size() > 0, "player has skinned character model")
	_check(aps.size() > 0, "player has AnimationPlayer")
	var ap: AnimationPlayer = aps[0] if aps.size() > 0 else null
	_check(ap != null and ap.current_animation != "", "player animation playing (%s)" % (ap.current_animation if ap else "none"))

	var city := _world.get_node("City")
	var city_meshes := city.find_children("*", "MeshInstance3D", true, false)
	_check(city_meshes.size() > 300, "city has real building meshes (%d)" % city_meshes.size())
	var bad := 0
	for m in city_meshes:
		if m.mesh == null:
			bad += 1
	_check(bad == 0, "all city meshes loaded")

	var vehicles: Array = _world.get("vehicles")
	var with_model := 0
	for v in vehicles:
		if v.find_child("Visual", true, false) != null:
			with_model += 1
	_check(with_model == vehicles.size(), "vehicles use real car models (%d/%d)" % [with_model, vehicles.size()])

	var peds: Array = _world.get("peds")
	var ped_anims := 0
	for p in peds:
		if p.find_children("*", "AnimationPlayer", true, false).size() > 0:
			ped_anims += 1
	_check(ped_anims == peds.size(), "pedestrians animated (%d/%d)" % [ped_anims, peds.size()])

	var npc: NPC = peds[0]
	var height := CharacterModels.measure(npc.get("_model")).size.y
	_check(height > 1.0 and height < 2.2, "pedestrian normalized height %.2fm" % height)

	var glb_path := "res://assets/models/tripo/briefcase.glb"
	_check(ResourceLoader.exists(glb_path), "briefcase GLB imported")
	if ResourceLoader.exists(glb_path):
		var pickup := CashPickup.new()
		pickup.amount = 200
		pickup.rare = true
		pickup.position = Vector3(0, 0, 0)
		_world.add_child(pickup)
		var mi: MeshInstance3D = pickup.get("_mesh")
		var has_geo: bool = mi != null and mi.find_children("*", "MeshInstance3D", true, false).size() > 0
		_check(has_geo, "rare pickup uses GLB briefcase model")
		pickup.queue_free()
	else:
		_check(false, "rare pickup uses GLB briefcase model")

	print("RESULT: %d checks, %d failures" % [9, _fails])
