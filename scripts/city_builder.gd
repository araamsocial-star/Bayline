class_name CityBuilder
extends Node3D
## Builds the city of Costa Verde: road grid, sidewalks, buildings with
## collision, neon signs, street lamps and lane markings. Everything is
## procedural so the whole world stays data-driven and cheap to iterate on.

const BLOCK := 48.0
const ROAD := 14.0
const GRID := 9
const CELL := BLOCK + ROAD

const BUILDING_COLORS: Array[Color] = [
	Color(0.72, 0.66, 0.60), Color(0.60, 0.64, 0.70), Color(0.78, 0.72, 0.64),
	Color(0.55, 0.58, 0.62), Color(0.70, 0.62, 0.66), Color(0.64, 0.70, 0.66),
	Color(0.45, 0.52, 0.60), Color(0.76, 0.68, 0.58),
]
const NEON_COLORS: Array[Color] = [
	Color(1.0, 0.2, 0.6), Color(0.2, 1.0, 0.9), Color(1.0, 0.6, 0.1),
	Color(0.5, 0.4, 1.0), Color(0.3, 1.0, 0.3),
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


func _ready() -> void:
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.13, 0.15)
	mat.roughness = 0.95
	mesh.material = mat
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


func _build_blocks() -> void:
	var building_t: Array[Transform3D] = []
	var building_c: Array[Color] = []
	var neon_t: Array[Transform3D] = []
	var neon_c: Array[Color] = []

	for bx in GRID:
		for bz in GRID:
			var cx := block_center(bx)
			var cz := block_center(bz)
			_add_sidewalk(cx, cz)
			_add_block_buildings(cx, cz, building_t, building_c, neon_t, neon_c)

	_make_multimesh(building_t, building_c, 0.0)
	if neon_t.size() > 0:
		_make_multimesh(neon_t, neon_c, 3.0)


func _add_sidewalk(cx: float, cz: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(BLOCK, 0.04, BLOCK)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.42, 0.44)
	mat.roughness = 1.0
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(cx, 0.02, cz)
	add_child(mi)


func _add_block_buildings(cx: float, cz: float, building_t: Array[Transform3D],
		building_c: Array[Color], neon_t: Array[Transform3D], neon_c: Array[Color]) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(cx), int(cz)))

	for qx in 2:
		for qz in 2:
			if rng.randf() < 0.12:
				continue
			var w := rng.randf_range(13.0, 20.0)
			var d := rng.randf_range(13.0, 20.0)
			var h := rng.randf_range(7.0, 34.0)
			if rng.randf() < 0.15:
				h = rng.randf_range(34.0, 52.0)
			var ox := -BLOCK * 0.25 + qx * BLOCK * 0.5 + rng.randf_range(-1.5, 1.5)
			var oz := -BLOCK * 0.25 + qz * BLOCK * 0.5 + rng.randf_range(-1.5, 1.5)
			var px := cx + ox
			var pz := cz + oz

			var basis := Basis().scaled(Vector3(w, h, d))
			building_t.append(Transform3D(basis, Vector3(px, h * 0.5, pz)))
			building_c.append(BUILDING_COLORS[rng.randi_range(0, BUILDING_COLORS.size() - 1)])

			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(w, h, d)
			col.shape = box
			col.position = Vector3(px, h * 0.5, pz)
			body.add_child(col)

			if rng.randf() < 0.55:
				var sign_y := rng.randf_range(4.0, minf(h - 2.0, 14.0))
				var side := rng.randi_range(0, 3)
				var size: Vector3
				var off: Vector3
				if side < 2:
					size = Vector3(minf(w * 0.6, 7.0), 1.4, 0.3)
					off = Vector3(0, sign_y, (d * 0.5 + 0.3) if side == 0 else -(d * 0.5 + 0.3))
				else:
					size = Vector3(0.3, 1.4, minf(d * 0.6, 7.0))
					off = Vector3((w * 0.5 + 0.3) if side == 2 else -(w * 0.5 + 0.3), sign_y, 0)
				neon_t.append(Transform3D(Basis().scaled(size), Vector3(px, sign_y, pz) + off))
				neon_c.append(NEON_COLORS[rng.randi_range(0, NEON_COLORS.size() - 1)])
	_block_bodies.add_child(body)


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


func random_road_point(min_coord: float, max_coord: float) -> Vector3:
	var along := randf_range(min_coord, max_coord)
	var line := road_center(randi_range(0, GRID))
	var lane := 3.2 * (1.0 if randf() < 0.5 else -1.0)
	if randf() < 0.5:
		return Vector3(line + lane, 0.2, along)
	return Vector3(along, 0.2, line + lane)


func road_point_far_from(target: Vector3, min_d: float, max_d: float) -> Vector3:
	for _attempt in 24:
		var p := random_road_point(world_min() + 10.0, -world_min() - 10.0)
		var d := p.distance_to(target)
		if d >= min_d and d <= max_d:
			return p
	return random_road_point(world_min() + 10.0, -world_min() - 10.0)


func sidewalk_point_far_from(target: Vector3, min_d: float) -> Vector3:
	for _attempt in 24:
		var p := random_sidewalk_point()
		if p.distance_to(target) >= min_d:
			return p
	return random_sidewalk_point()
