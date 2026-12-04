class_name CityBuilder
extends Node3D
## Builds the city of Costa Verde: road grid, sidewalks, Kenney buildings and
## trees with collision, street lamps and lane markings. Lots are procedural
## so the whole world stays data-driven and cheap to iterate on.

const BLOCK := 48.0
const ROAD := 14.0
const GRID := 9
const CELL := BLOCK + ROAD

const PAVEMENT_SCENE := "res://assets/city/pavement.glb"
const BUILDING_SCENES: Array = [
	["res://assets/city/building-small-a.glb", 0.95, 1.0],
	["res://assets/city/building-small-b.glb", 1.6265, 1.0],
	["res://assets/city/building-small-c.glb", 1.75, 1.0],
	["res://assets/city/building-small-d.glb", 1.0, 1.05],
	["res://assets/city/building-garage.glb", 0.55, 1.0],
]
const TREE_SCENES: Array = [
	["res://assets/city/grass-trees.glb", 0.635921, 1.0],
	["res://assets/city/grass-trees-tall.glb", 0.759642, 1.071934],
]


static func city_size() -> float:
	return GRID * CELL + ROAD


static func world_min() -> float:
	return -city_size() * 0.5


static func road_center(i: int) -> float:
	return world_min() + ROAD * 0.5 + float(i) * CELL


static func block_center(i: int) -> float:
	return world_min() + ROAD + float(i) * CELL + BLOCK * 0.5


var _block_bodies: Node3D
var _pavement: PackedScene
var _buildings: Array[PackedScene] = []
var _trees: Array[PackedScene] = []


func _ready() -> void:
	_pavement = load(PAVEMENT_SCENE)
	for e in BUILDING_SCENES:
		_buildings.append(load(e[0]))
	for e in TREE_SCENES:
		_trees.append(load(e[0]))
	_block_bodies = Node3D.new()
	_block_bodies.name = "Colliders"
	add_child(_block_bodies)
	_build_ground()
	_build_blocks()
	_build_roads()
	_build_lamps()


func _build_ground() -> void:
	var size := city_size()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	mesh.material = _asphalt_material()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, 1.0, size)
	col.shape = box
	col.position = Vector3(0, -0.5, 0)
	body.add_child(col)
	add_child(body)


func _noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.frequency = 0.02
	n.fractal_octaves = 4
	return n


func _asphalt_material() -> StandardMaterial3D:
	var noise := _noise()
	var albedo_tex := NoiseTexture2D.new()
	albedo_tex.noise = noise
	albedo_tex.seamless = true
	albedo_tex.width = 256
	albedo_tex.height = 256
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.145, 0.145, 0.155))
	ramp.add_point(0.5, Color(0.175, 0.175, 0.185))
	ramp.set_color(1, Color(0.215, 0.215, 0.225))
	albedo_tex.color_ramp = ramp
	var bump_tex := NoiseTexture2D.new()
	bump_tex.noise = noise
	bump_tex.seamless = true
	bump_tex.width = 256
	bump_tex.height = 256
	bump_tex.as_normal_map = true
	bump_tex.bump_strength = 8.0
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo_tex
	mat.roughness = 0.9
	mat.normal_enabled = true
	mat.normal_texture = bump_tex
	mat.normal_scale = 0.35
	mat.uv1_scale = Vector3(90.0, 90.0, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _build_blocks() -> void:
	for bx in GRID:
		for bz in GRID:
			var cx := block_center(bx)
			var cz := block_center(bz)
			_add_sidewalk(cx, cz)
			_add_block_buildings(cx, cz)


func _add_sidewalk(cx: float, cz: float) -> void:
	var slab: Node3D = _pavement.instantiate()
	slab.scale = Vector3(BLOCK, 0.7, BLOCK)
	slab.position = Vector3(cx, 0.0, cz)
	add_child(slab)


func _add_block_buildings(cx: float, cz: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(cx), int(cz)))

	for qx in 2:
		for qz in 2:
			var ox := -BLOCK * 0.25 + qx * BLOCK * 0.5
			var oz := -BLOCK * 0.25 + qz * BLOCK * 0.5
			if rng.randf() < 0.12:
				_add_park(cx + ox, cz + oz, rng)
				continue
			var entry: Array = BUILDING_SCENES[rng.randi_range(0, BUILDING_SCENES.size() - 1)]
			var w := rng.randf_range(13.0, 20.0)
			var d := rng.randf_range(13.0, 20.0)
			var h := rng.randf_range(7.0, 34.0)
			if rng.randf() < 0.15:
				h = rng.randf_range(34.0, 52.0)
			var px := cx + ox + rng.randf_range(-1.5, 1.5)
			var pz := cz + oz + rng.randf_range(-1.5, 1.5)

			var inst: Node3D = _buildings[BUILDING_SCENES.find(entry)].instantiate()
			inst.position = Vector3(px, 0.0, pz)
			inst.rotation.y = deg_to_rad(90.0 * rng.randi_range(0, 3))
			inst.scale = Vector3(w, h / (entry[1] as float), d / (entry[2] as float))
			add_child(inst)

			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(w, h, d)
			col.shape = box
			col.position = Vector3(px, h * 0.5, pz)
			body.add_child(col)
	_block_bodies.add_child(body)


func _add_park(cx: float, cz: float, rng: RandomNumberGenerator) -> void:
	for i in 2:
		var entry: Array = TREE_SCENES[rng.randi_range(0, TREE_SCENES.size() - 1)]
		var s := rng.randf_range(4.0, 7.0)
		var inst: Node3D = _trees[TREE_SCENES.find(entry)].instantiate()
		inst.position = Vector3(cx + rng.randf_range(-8.0, 8.0), 0.0, cz + rng.randf_range(-8.0, 8.0))
		inst.rotation.y = deg_to_rad(90.0 * rng.randi_range(0, 3))
		inst.scale = Vector3(s / (entry[2] as float), s / (entry[1] as float), s)
		add_child(inst)


func _make_multimesh(transforms: Array[Transform3D], colors: Array[Color],
		emission := 0.0) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = emission
	mesh.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _build_roads() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var dash_basis := Basis().scaled(Vector3(0.35, 0.02, 4.0))
	var lat_basis := Basis().scaled(Vector3(4.0, 0.02, 0.35))
	var half := city_size() * 0.5 - 6.0
	for i in GRID + 1:
		var c := road_center(i)
		var t := world_min() + 2.0
		while t < half:
			transforms.append(Transform3D(dash_basis, Vector3(c, 0.03, t)))
			colors.append(Color(0.85, 0.85, 0.7))
			transforms.append(Transform3D(lat_basis, Vector3(t, 0.03, c)))
			colors.append(Color(0.85, 0.85, 0.7))
			t += 9.0
	_make_multimesh(transforms, colors, 0.0)


func _build_lamps() -> void:
	var pole_t: Array[Transform3D] = []
	var bulb_t: Array[Transform3D] = []
	for i in GRID + 1:
		for j in GRID + 1:
			var x := road_center(i)
			var z := road_center(j)
			pole_t.append(Transform3D(Basis().scaled(Vector3(0.18, 5.0, 0.18)), Vector3(x + 5.5, 2.5, z + 5.5)))
			bulb_t.append(Transform3D(Basis().scaled(Vector3(0.5, 0.4, 0.5)), Vector3(x + 5.5, 5.2, z + 5.5)))
	_make_colored_multimesh(pole_t, Color.WHITE, Color(0.2, 0.2, 0.22), 0.0)
	_make_colored_multimesh(bulb_t, Color.WHITE, Color(1.0, 0.9, 0.6), 2.5)


func _make_colored_multimesh(transforms: Array[Transform3D], tint: Color,
		base_color: Color, emission: float) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = base_color
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = base_color
		mat.emission_energy_multiplier = emission
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, tint)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func random_sidewalk_point() -> Vector3:
	var bx := randi_range(0, GRID - 1)
	var bz := randi_range(0, GRID - 1)
	var cx := block_center(bx)
	var cz := block_center(bz)
	var side := randi_range(0, 3)
	var t := randf_range(-BLOCK * 0.5 + 2.0, BLOCK * 0.5 - 2.0)
	var edge := BLOCK * 0.5 - 2.0
	match side:
		0:
			return Vector3(cx + t, 0.1, cz - edge)
		1:
			return Vector3(cx + t, 0.1, cz + edge)
		2:
			return Vector3(cx - edge, 0.1, cz + t)
		_:
			return Vector3(cx + edge, 0.1, cz + t)


func random_road_point(min_coord: float, max_coord: float, lane_offset := 3.2) -> Vector3:
	var along := randf_range(min_coord, max_coord)
	var line := road_center(randi_range(0, GRID))
	var lane := lane_offset * (1.0 if randf() < 0.5 else -1.0)
	if randf() < 0.5:
		return Vector3(line + lane, 0.2, along)
	return Vector3(along, 0.2, line + lane)


func road_point_far_from(target: Vector3, min_d: float, max_d: float, lane_offset := 3.2) -> Vector3:
	for _attempt in 24:
		var p := random_road_point(world_min() + 10.0, -world_min() - 10.0, lane_offset)
		var d := p.distance_to(target)
		if d >= min_d and d <= max_d:
			return p
	return random_road_point(world_min() + 10.0, -world_min() - 10.0, lane_offset)


func sidewalk_point_far_from(target: Vector3, min_d: float) -> Vector3:
	for _attempt in 24:
		var p := random_sidewalk_point()
		if p.distance_to(target) >= min_d:
			return p
	return random_sidewalk_point()
