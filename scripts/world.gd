extends Node3D
## World orchestrator: builds the environment and city, spawns actors, runs
## the wanted/heat loop, police population, courier hustle, day-night cycle
## and autosave.

const HUD_SCRIPT := preload("res://scripts/hud.gd")
var spawn_point := Vector3(CityBuilder.road_center(floori(CityBuilder.GRID * 0.5)), 0.3, CityBuilder.road_center(floori(CityBuilder.GRID * 0.5)))

var player: Player = null
var city: CityBuilder = null
var hud: CanvasLayer = null

var vehicles: Array[Vehicle] = []
var traffic: Array[TrafficCar] = []
var police_units: Array[PoliceCar] = []
var peds: Array[NPC] = []

var sun: DirectionalLight3D
var env: Environment
var _time_of_day := 0.32
var _police_timer := 0.0
var _bust_timer := 0.0
var _escape_timer := 0.0
var _autosave_timer := 0.0
var _busy := false

var courier_state := 0
var courier_marker: Node3D = null
var courier_time_left := 0.0
var courier_reward := 0
var _courier_cooldown := 6.0

var level_active := false
var level_manager: LevelManager = null

var _close_call_cooldown := 0.0

var _music: AudioStreamPlayer


func _ready() -> void:
	_build_environment()
	city = CityBuilder.new()
	city.name = "City"
	add_child(city)
	_spawn_player()
	_spawn_actors()
	_build_hud()
	_build_music()
	apply_quality()
	var bonus := Game.claim_daily_bonus()
	if bonus > 0:
		toast("DAILY BONUS +$%d (day %d)!" % [bonus, Game.daily_streak])
	if Game.pending_level > 0 and Game.pending_level <= LevelManager.LEVELS.size():
		level_manager = LevelManager.new()
		level_manager.world = self
		level_manager.level_index = Game.pending_level - 1
		add_child(level_manager)


func _build_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.directional_shadow_fade_start = 0.9
	sun.shadow_blur = 1.4
	add_child(sun)

	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.36, 0.68)
	sky_mat.sky_horizon_color = Color(0.78, 0.76, 0.72)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.1, 0.1, 0.12)
	sky_mat.ground_horizon_color = Color(0.6, 0.58, 0.55)
	sky_mat.sun_angle_max = 30.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.78, 0.82)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.2
	we.environment = env
	add_child(we)


func _spawn_player() -> void:
	player = Player.new()
	player.name = "Player"
	player.world = self
	add_child(player)
	if Game.has_pending_spawn:
		player.global_position = Game.pending_spawn
		Game.has_pending_spawn = false
	else:
		player.global_position = spawn_point


func _spawn_actors() -> void:
	var owned_car := Vehicle.new()
	owned_car.name = "PlayerCar"
	var car_def := CarCatalog.by_id(Game.selected_car)
	owned_car.perf_speed = car_def.speed
	owned_car.perf_accel = car_def.accel
	add_child(owned_car)
	var mid := CityBuilder.road_center(floori(CityBuilder.GRID * 0.5))
	owned_car.global_position = city.random_road_point(mid - 10.0, mid + 10.0, 5.5)
	owned_car.rotation.y = randf_range(0.0, TAU)
	vehicles.append(owned_car)

	for i in 9:
		var v := Vehicle.new()
		v.name = "Car%d" % i
		add_child(v)
		v.global_position = city.road_point_far_from(spawn_point, 20.0, 200.0, 5.5)
		vehicles.append(v)

	var used_lanes: Array[Vector3] = []
	for v in vehicles:
		used_lanes.append(v.global_position)
	for i in 12:
		var t := TrafficCar.new()
		t.name = "Traffic%d" % i
		add_child(t)
		traffic.append(t)
		var pos := Vector3.ZERO
		for _attempt in 10:
			var along := randf_range(CityBuilder.world_min() + 10.0, -CityBuilder.world_min() - 10.0)
			var line := CityBuilder.road_center(randi_range(0, CityBuilder.GRID))
			var axis := randi() % 2
			var lane := 3.2
			var dir := 1.0 if randf() < 0.5 else -1.0
			if axis == 0:
				t.direction = Vector3(0, 0, -dir)
				pos = Vector3(line + lane * dir, 0.2, along)
				t.axis = 0
				t.line = line
			else:
				t.direction = Vector3(-dir, 0, 0)
				pos = Vector3(along, 0.2, line - lane * dir)
				t.axis = 1
				t.line = line
			var clear := true
			for u in used_lanes:
				if u.distance_to(pos) < 14.0:
					clear = false
					break
			if clear:
				break
		used_lanes.append(pos)
		t.global_position = pos

	for i in 24:
		var npc := NPC.new()
		npc.name = "Ped%d" % i
		npc.city = city
		npc.world = self
		add_child(npc)
		npc.global_position = city.random_sidewalk_point()
		peds.append(npc)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	hud.name = "HUD"
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.set("world", self)


func _build_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://assets/audio/ambient.wav")
	_music.volume_db = -16.0
	add_child(_music)
	_music.finished.connect(_music.play)
	_music.play()


func toast(text: String) -> void:
	if hud != null:
		hud.call("show_toast", text)


func nearest_vehicle(pos: Vector3, max_dist: float) -> Vehicle:
	var best: Vehicle = null
	var best_d := max_dist
	for v in vehicles:
		var d: float = v.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = v
	return best


func spawn_cash(pos: Vector3, amount: int, rare := false) -> void:
	var cash := CashPickup.new()
	cash.amount = amount
	cash.rare = rare
	cash.world_ref = self
	add_child(cash)
	cash.global_position = pos


func on_npc_assaulted() -> void:
	Game.add_heat(28.0)
	if Game.wanted_stars >= 1:
		toast("The heat is rising...")
	_maybe_drop_briefcase()


func on_npc_run_over(impact_speed: float) -> void:
	Game.add_heat(35.0)
	_maybe_drop_briefcase()


func _maybe_drop_briefcase() -> void:
	if randf() < 0.12:
		var pos := player.global_position + Vector3(randf_range(-1.5, 1.5), 0.1, randf_range(-1.5, 1.5))
		spawn_cash(pos, int(randf_range(150, 400)), true)


func _trigger_close_call() -> void:
	_close_call_cooldown = 3.0
	Game.add_money(25)
	if hud != null:
		hud.call("popup", "CLOSE CALL +$25", Color(0.2, 0.9, 1.0))


func _update_close_calls(delta: float) -> void:
	if _close_call_cooldown > 0.0:
		_close_call_cooldown -= delta
		return
	if player == null or player.in_vehicle == null:
		return
	if absf(player.in_vehicle.speed) < 16.0:
		return
	var pos := player.in_vehicle.global_position
	for v in vehicles:
		if v == player.in_vehicle:
			continue
		if v.global_position.distance_to(pos) < 3.4:
			_trigger_close_call()
			return
	for t in traffic:
		if is_instance_valid(t) and t.global_position.distance_to(pos) < 3.4:
			_trigger_close_call()
			return


func apply_quality() -> void:
	var q := Game.graphics_quality
	var mobile := Game.is_mobile()

	sun.shadow_enabled = q != "low"
	env.glow_enabled = q != "low"
	env.ssao_enabled = q == "high" and not mobile
	env.fog_enabled = q != "low"
	env.ssr_enabled = q == "high" and not mobile
	env.volumetric_fog_enabled = q == "high" and not mobile
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.8, 0.8, 0.85)

	var msaa := Viewport.MSAA_DISABLED
	if q == "medium":
		msaa = Viewport.MSAA_2X
	elif q == "high":
		msaa = Viewport.MSAA_2X if mobile else Viewport.MSAA_4X
	get_viewport().msaa_3d = msaa

	var scale := 1.0
	if q == "low":
		scale = 0.7
	elif q == "medium":
		scale = 0.85
	if Game.is_mobile():
		scale = minf(scale, 0.85)
	get_viewport().scaling_3d_scale = scale


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_B:
			_spawn_debug_briefcase()


func _spawn_debug_briefcase() -> void:
	if player == null:
		return
	var forward := Vector3.FORWARD
	var model: Node3D = player.get("_model")
	if model != null:
		forward = -model.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	spawn_cash(player.global_position + forward.normalized() * 2.5 + Vector3(0, 0.1, 0), 250, true)
	toast("Briefcase spawned")


func _process(delta: float) -> void:
	_update_day_night(delta)
	_update_wanted(delta)
	_update_police_population(delta)
	_update_courier(delta)
	_update_close_calls(delta)
	_update_hints()

	_autosave_timer += delta
	if _autosave_timer >= 30.0:
		_autosave_timer = 0.0
		Game.save_game(player.global_position)


func _update_day_night(delta: float) -> void:
	_time_of_day = fmod(_time_of_day + delta / 300.0, 1.0)
	var angle := sin(_time_of_day * TAU)
	if angle > 0.0:
		sun.rotation_degrees = Vector3(lerpf(-6.0, -66.0, angle), -32.0, 0.0)
		sun.light_energy = lerpf(0.25, 1.15, angle)
		sun.light_color = Color(1.0, lerpf(0.75, 0.97, angle), lerpf(0.6, 0.92, angle))
	else:
		sun.rotation_degrees = Vector3(-38.0, 148.0, 0.0)
		sun.light_energy = 0.18
		sun.light_color = Color(0.55, 0.65, 0.95)


func _update_wanted(delta: float) -> void:
	if Game.wanted_stars <= 0:
		_bust_timer = 0.0
		_escape_timer = 0.0
		return

	var nearest := _nearest_police_distance()
	if nearest > 70.0:
		_escape_timer += delta
		if _escape_timer >= 12.0:
			_escape_timer = 0.0
			Game.set_wanted(Game.wanted_stars - 1)
			if Game.wanted_stars > 0:
				toast("Losing them... %d star%s left" % [Game.wanted_stars, "" if Game.wanted_stars == 1 else "s"])
	else:
		_escape_timer = 0.0

	var player_speed := 0.0
	if player.in_vehicle != null:
		player_speed = absf(player.in_vehicle.speed)
	else:
		player_speed = player.velocity.length()

	if nearest < 6.5 and player_speed < 2.5:
		_bust_timer += delta
		if hud != null:
			hud.call("show_bust_warning", _bust_timer / 2.0)
		if _bust_timer >= 2.0 and not _busy:
			_do_busted()
	else:
		_bust_timer = 0.0
		if hud != null:
			hud.call("show_bust_warning", 0.0)


func _nearest_police_distance() -> float:
	var best := INF
	for p in police_units:
		best = minf(best, p.global_position.distance_to(player.global_position))
	return best


func _update_police_population(delta: float) -> void:
	_police_timer -= delta
	if _police_timer > 0.0:
		return
	_police_timer = 2.5

	if Game.wanted_stars <= 0:
		for p in police_units:
			p.stop_siren()
			p.queue_free()
		police_units.clear()
		return

	var want := mini(Game.wanted_stars, 4)
	while police_units.size() < want:
		var spawn_pos := city.road_point_far_from(player.global_position, 70.0, 150.0)
		var unit := PoliceCar.new()
		add_child(unit)
		unit.global_position = spawn_pos
		unit.target = player
		police_units.append(unit)


func _do_busted() -> void:
	_busy = true
	var fine := int(Game.money * 0.1)
	Game.add_money(-fine)
	Game.set_wanted(0)
	Game.delivery_streak = 0
	if hud != null:
		hud.call("show_busted", fine)
	await get_tree().create_timer(3.0).timeout
	if player.in_vehicle != null:
		player.exit_vehicle()
	player.global_position = spawn_point
	player.velocity = Vector3.ZERO
	for p in police_units:
		p.queue_free()
	police_units.clear()
	_busy = false


func _update_courier(delta: float) -> void:
	if level_active:
		return
	match courier_state:
		0:
			_courier_cooldown -= delta
			if _courier_cooldown <= 0.0:
				_start_courier_pickup()
		1:
			pass
		2:
			courier_time_left -= delta
			if courier_time_left <= 0.0:
				_fail_courier()
				toast("Delivery failed - too slow")


func _start_courier_pickup() -> void:
	courier_state = 1
	_spawn_marker(city.sidewalk_point_far_from(player.global_position, 90.0), Color(1.0, 0.85, 0.2))
	toast("Courier hustle: grab the package (yellow marker)")


func _start_courier_delivery() -> void:
	courier_state = 2
	courier_reward = 150 + Game.deliveries_done * 25
	courier_time_left = 80.0
	_spawn_marker(city.sidewalk_point_far_from(player.global_position, 120.0), Color(0.2, 0.9, 1.0))
	toast("Deliver it! Reward: $%d" % courier_reward)


func _complete_courier() -> void:
	Game.delivery_streak += 1
	Game.best_streak = maxi(Game.best_streak, Game.delivery_streak)
	var mult := Game.streak_multiplier(Game.delivery_streak)
	var payout := int(courier_reward * mult)
	Game.add_money(payout)
	Game.deliveries_done += 1
	_clear_marker()
	courier_state = 0
	_courier_cooldown = randf_range(12.0, 25.0)
	if Game.delivery_streak >= 2:
		toast("STREAK x%d - +%d%% bonus" % [Game.delivery_streak, int((mult - 1.0) * 100.0)])
	else:
		toast("Delivered! + $%d" % payout)


func _fail_courier() -> void:
	Game.delivery_streak = 0
	_clear_marker()
	courier_state = 0
	_courier_cooldown = randf_range(15.0, 30.0)


func _spawn_marker(pos: Vector3, color: Color) -> void:
	_clear_marker()
	courier_marker = Node3D.new()
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.2
	cyl.bottom_radius = 2.2
	cyl.height = 3.0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.4
	cyl.material = mat
	mesh.mesh = cyl
	mesh.position = Vector3(0, 1.5, 0)
	courier_marker.add_child(mesh)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.6
	shape.height = 4.0
	col.shape = shape
	col.position = Vector3(0, 2.0, 0)
	area.add_child(col)
	courier_marker.add_child(area)
	area.body_entered.connect(_on_marker_entered)

	add_child(courier_marker)
	courier_marker.global_position = Vector3(pos.x, 0.0, pos.z)


func _clear_marker() -> void:
	if courier_marker != null:
		courier_marker.queue_free()
		courier_marker = null


func _on_marker_entered(body: Node3D) -> void:
	if not (body is Player):
		return
	if level_active and level_manager != null:
		level_manager.call("on_marker_reached")
		return
	if courier_state == 1:
		_start_courier_delivery()
	elif courier_state == 2:
		_complete_courier()


func _update_hints() -> void:
	if hud == null:
		return
	if level_active and level_manager != null:
		hud.call("set_hint", level_manager.call("objective_text"))
		return
	var hint := ""
	if player.in_vehicle != null:
		hint = "E / ENTER - get out"
	else:
		var v := nearest_vehicle(player.global_position, 3.6)
		if v != null:
			hint = "E / ENTER - drive"
	if courier_state == 1:
		hint = "Follow the yellow marker - grab the package"
	elif courier_state == 2:
		hint = "Deliver the package! %.0fs left" % courier_time_left
	hud.call("set_hint", hint)
