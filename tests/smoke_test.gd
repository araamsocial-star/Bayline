extends Node
## Headless smoke test: boots the real world scene and exercises every
## gameplay system. Run with:
##   godot --headless --path . res://tests/smoke_test.tscn
## Exits 0 on success, 1 on any failure.

var world: Node3D = null
var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("PASS: " + label)
	else:
		failures += 1
		printerr("FAIL: " + label)


func _ready() -> void:
	await _run()


func _fail(msg: String) -> void:
	printerr("SMOKE TEST ABORTED: " + msg)
	get_tree().quit(1)


func _run() -> void:
	print("=== BAYLINE SMOKE TEST ===")

	world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	var player: Player = world.get("player")
	if player == null:
		_fail("player did not spawn")
		return

	check(world.city != null, "city built")
	check(world.hud != null, "HUD created")
	check(world.vehicles.size() == 10, "10 vehicles incl. personal car (got %d)" % world.vehicles.size())
	check(world.vehicles[0].name == "PlayerCar", "personal car from garage spawned")
	check(absf(world.vehicles[0].perf_speed - CarCatalog.by_id(Game.selected_car).speed) < 0.001,
		"personal car uses garage selection (perf=%.2f)" % world.vehicles[0].perf_speed)
	check(world.peds.size() == 24, "24 pedestrians spawned (got %d)" % world.peds.size())
	check(player.is_on_floor() or player.velocity.y <= 0.0, "player settles on ground")

	# --- spawn point sanity: player must not be wedged inside a building
	var start_pos: Vector3 = player.global_position
	for i in 30:
		player.velocity = Vector3(3, 0, 0)
		await get_tree().physics_frame
	var moved: float = player.global_position.distance_to(start_pos)
	check(moved > 0.5, "player spawn not wedged in geometry (moved %.2fm)" % moved)

	# --- vehicle drive
	var v: Vehicle = world.vehicles[0]
	var v_start := v.global_position
	for i in 60:
		v._drive(1.0 / 60.0, 1.0, 0.0)
	check(v.global_position.distance_to(v_start) > 2.0,
		"vehicle accelerates forward (%.1fm in 1s)" % v.global_position.distance_to(v_start))
	check(absf(v.speed) > 1.0 and absf(v.speed) <= Vehicle.MAX_SPEED + 0.1,
		"vehicle speed clamped (speed=%.1f)" % v.speed)

	# --- enter / exit vehicle
	player.global_position = v.global_position + Vector3(2.5, 0.3, 0)
	player.enter_vehicle(v)
	check(player.in_vehicle == v, "player enters vehicle")
	check(not player.visible, "player hidden while driving")
	player.exit_vehicle()
	check(player.in_vehicle == null and player.visible, "player exits vehicle")

	# --- punch -> knockdown -> heat -> wanted
	var npc: NPC = world.peds[0]
	player.velocity = Vector3.ZERO
	player._model.rotation.y = 0.0
	npc.global_position = player.global_position + Vector3(0, 0.5, -1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Game.heat = 0.0
	Game.set_wanted(0)
	player._do_punch()
	await get_tree().physics_frame
	check(npc.state == NPC.State.DOWN, "punched NPC knocked down")
	check(Game.wanted_stars >= 1, "assault raises wanted (stars=%d)" % Game.wanted_stars)

	# --- heat ladder
	Game.add_heat(400.0)
	check(Game.wanted_stars == 5, "heat ladder caps at 5 stars")

	# --- police population follows stars
	Game.set_wanted(3)
	world._police_timer = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(world.police_units.size() == 3,
		"3-star wanted spawns 3 police units (got %d)" % world.police_units.size())
	for unit in world.police_units:
		unit.global_position = player.global_position + Vector3(40, 0.2, 0)

	# --- natural bust: police adjacent + player stopped -> busted flow
	Game.money = 1000
	var police: PoliceCar = world.police_units[0]
	police.global_position = player.global_position + Vector3(2.0, 0.2, 0)
	var bust_waited := 0.0
	while Game.wanted_stars > 0 and bust_waited < 8.0:
		await get_tree().create_timer(0.25).timeout
		bust_waited += 0.25
	check(Game.wanted_stars == 0, "police contact + stopped player -> busted")
	var clear_waited := 0.0
	while not world.police_units.is_empty() and clear_waited < 6.0:
		await get_tree().create_timer(0.25).timeout
		clear_waited += 0.25
	check(world.police_units.is_empty(), "police cleared after bust")
	check(Game.money == 900, "bust fine = 10%% of cash (money=%d)" % Game.money)

	# --- courier mission cycle
	Game.set_wanted(0)
	Game.money = 0
	world._courier_cooldown = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(world.courier_state == 1, "courier pickup appears")
	check(world.courier_marker != null, "courier marker spawned")

	player.global_position = world.courier_marker.global_position + Vector3(0, 0.5, 0)
	player.velocity = Vector3.ZERO
	for i in 20:
		await get_tree().physics_frame
		if world.courier_state == 2:
			break
	check(world.courier_state == 2, "pickup collected -> delivery state")

	if world.courier_state == 2 and world.courier_marker != null:
		player.global_position = world.courier_marker.global_position + Vector3(0, 0.5, 0)
		for i in 20:
			await get_tree().physics_frame
			if world.courier_state == 0:
				break
		check(Game.money > 0, "delivery pays out (money=%d)" % Game.money)
		check(Game.deliveries_done == 1, "delivery counted")

	# --- level system: level 1 full cycle on the live world
	Game.pending_level = 0
	var lm := LevelManager.new()
	lm.world = world
	lm.level_index = 0
	world.add_child(lm)
	await get_tree().process_frame
	check(world.get("level_active") as bool, "level 1 activates")
	var lm_guard := 0
	while (world.get("level_active") as bool) and lm_guard < 40:
		if world.courier_marker == null:
			await get_tree().process_frame
			lm_guard += 1
			continue
		player.global_position = world.courier_marker.global_position + Vector3(0, 0.5, 0)
		player.velocity = Vector3.ZERO
		for i in 20:
			await get_tree().physics_frame
			if not (world.get("level_active") as bool):
				break
		lm_guard += 1
	check(not (world.get("level_active") as bool), "level 1 completes on delivery")
	check(Game.levels_completed >= 1, "level completion recorded (%d)" % Game.levels_completed)
	check(Game.pending_level == 0, "level state resets to free roam")

	# --- addiction pass: streaks, daily bonus, close calls, rare drops
	check(world.traffic.size() == 12, "traffic array tracks 12 cars (got %d)" % world.traffic.size())
	Game.delivery_streak = 0
	check(absf(Game.streak_multiplier(1) - 1.0) < 0.001, "streak multiplier at x1 is 1.0")
	check(absf(Game.streak_multiplier(6) - 2.0) < 0.001, "streak multiplier at x6 is 2.0")
	check(absf(Game.streak_multiplier(99) - 3.0) < 0.001, "streak multiplier caps at 3.0")
	world.courier_reward = 200
	Game.delivery_streak = 3
	Game.money = 0
	world._complete_courier()
	check(Game.money == 320, "streak payout applies +20%%/streak bonus (x4 = 160%% of $200, money=%d)" % Game.money)
	check(Game.delivery_streak == 4, "streak increments on delivery")
	check(Game.best_streak >= 4, "best streak recorded (%d)" % Game.best_streak)
	world._fail_courier()
	check(Game.delivery_streak == 0, "failed delivery resets streak")

	Game.last_played_day = "2000-01-01"
	var daily := Game.claim_daily_bonus()
	check(daily == 100, "daily bonus claims (got %d)" % daily)
	check(Game.claim_daily_bonus() == 0, "daily bonus only once per day")
	check(not Game.daily_bonus_ready(), "daily bonus marked claimed")

	Game.money = 0
	world._trigger_close_call()
	check((world.get("_close_call_cooldown") as float) > 0.0, "close call sets cooldown")
	check(Game.money == 25, "close call pays $25 (money=%d)" % Game.money)

	world.spawn_cash(player.global_position + Vector3(3.0, 0.1, 0.0), 200, true)
	await get_tree().process_frame
	var rare_found := false
	for c in world.get_children():
		if c is CashPickup and c.rare:
			rare_found = true
	check(rare_found, "rare briefcase spawns")

	# --- NPC wandering (any standing pedestrian, so one pinned NPC cannot flake)
	Game.set_wanted(0)
	var standing: Array[NPC] = []
	for p in world.peds:
		if p.state != NPC.State.DOWN:
			standing.append(p)
	var ped_starts: Array[Vector3] = []
	for p in standing:
		ped_starts.append(p.global_position)
	for i in 90:
		await get_tree().physics_frame
	var ped_moved := 0.0
	for i in standing.size():
		ped_moved = maxf(ped_moved, standing[i].global_position.distance_to(ped_starts[i]))
	check(ped_moved > 0.5, "pedestrians wander (%.2fm in 1.5s)" % ped_moved)

	# --- traffic moves (best of all cars, so a single jammed car cannot flake)
	var all_traffic: Array[TrafficCar] = []
	for c in world.get_children():
		if c is TrafficCar:
			all_traffic.append(c)
	check(not all_traffic.is_empty(), "traffic cars found")
	var t_starts: Array[Vector3] = []
	for t in all_traffic:
		t_starts.append(t.global_position)
	for i in 420:
		await get_tree().physics_frame
	var t_moved := 0.0
	for i in all_traffic.size():
		t_moved = maxf(t_moved, all_traffic[i].global_position.distance_to(t_starts[i]))
	check(t_moved > 1.0, "traffic drives (%.1fm in 7s)" % t_moved)

	# --- day/night advances
	var tod_before: float = world.get("_time_of_day")
	world._update_day_night(150.0)
	check(absf(world.get("_time_of_day") - tod_before) > 0.001, "day/night cycle advances")

	# --- save / load roundtrip (economy + garage + levels)
	Game.money = 1234
	Game.owned_cars = ["taxi", "gt"]
	Game.selected_car = "gt"
	Game.levels_completed = 2
	Game.delivery_streak = 5
	Game.best_streak = 7
	Game.daily_streak = 2
	Game.last_played_day = "2026-01-02"
	Game.save_game(player.global_position)
	check(Game.has_save(), "save file written")
	Game.money = 0
	Game.owned_cars = ["taxi"]
	Game.selected_car = "taxi"
	Game.levels_completed = 0
	Game.delivery_streak = 0
	Game.best_streak = 0
	Game.daily_streak = 0
	Game.last_played_day = ""
	check(Game.load_game(), "save loads back")
	check(Game.money == 1234, "save/load roundtrip preserves money")
	check(Game.owned_cars.has("gt") and Game.selected_car == "gt", "garage ownership persists")
	check(Game.levels_completed == 2, "level progress persists")
	check(Game.delivery_streak == 5 and Game.best_streak == 7, "streak progress persists")
	check(Game.daily_streak == 2 and Game.last_played_day == "2026-01-02", "daily bonus state persists")
	check(CarCatalog.CARS.size() == 6, "car catalog has 6 cars")
	check(CarCatalog.by_id("gt").name == "Cheetah GT", "catalog lookup by id")

	var briefcases_before := 0
	for c in world.get_children():
		if c is CashPickup and c.get("rare"):
			briefcases_before += 1
	world.call("_spawn_debug_briefcase")
	await get_tree().process_frame
	var briefcases_after := 0
	for c in world.get_children():
		if c is CashPickup and c.get("rare"):
			briefcases_after += 1
	check(briefcases_after == briefcases_before + 1, "debug key spawns a briefcase")

	print("=== RESULT: %d/%d checks passed ===" % [checks - failures, checks])
	get_tree().quit(1 if failures > 0 else 0)
