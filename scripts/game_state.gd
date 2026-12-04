extends Node
## Global game state: economy, wanted level, touch input bus, save/load.

signal money_changed(amount: int)
signal wanted_changed(stars: int)

const SAVE_PATH := "user://bayline_save.json"
const SETTINGS_PATH := "user://bayline_settings.json"

var money: int = 500
var heat: float = 0.0
var wanted_stars: int = 0
var graphics_quality: String = "medium"
var total_earned: int = 0
var deliveries_done: int = 0

var owned_cars: Array = ["taxi"]
var selected_car: String = "taxi"
var levels_completed: int = 0
var pending_level: int = 0

var delivery_streak: int = 0
var best_streak: int = 0
var last_played_day: String = ""
var daily_streak: int = 0

var pending_spawn: Vector3 = Vector3.ZERO
var has_pending_spawn: bool = false

var touch_move: Vector2 = Vector2.ZERO
var touch_sprint: bool = false
var _touch_punch: bool = false
var _touch_enter: bool = false


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	if amount > 0:
		total_earned += amount
	money_changed.emit(money)


func add_heat(amount: float) -> void:
	heat = minf(heat + amount, 400.0)
	var stars := 0
	if heat >= 300.0:
		stars = 5
	elif heat >= 200.0:
		stars = 4
	elif heat >= 120.0:
		stars = 3
	elif heat >= 60.0:
		stars = 2
	elif heat >= 25.0:
		stars = 1
	if stars > wanted_stars:
		set_wanted(stars)


func set_wanted(stars: int) -> void:
	if stars == wanted_stars:
		return
	wanted_stars = stars
	if stars == 0:
		heat = 0.0
	wanted_changed.emit(stars)


func is_mobile() -> bool:
	return OS.has_feature("mobile")


func heat_for_stars(stars: int) -> float:
	match stars:
		1: return 25.0
		2: return 60.0
		3: return 120.0
		4: return 200.0
		5: return 300.0
	return 0.0


func streak_multiplier(streak: int) -> float:
	return 1.0 + 0.2 * minf(maxi(streak - 1, 0), 10.0)


func daily_bonus_ready() -> bool:
	return last_played_day != Time.get_date_string_from_system()


## Peeks at today's bonus without claiming it.
func peek_daily_bonus() -> int:
	if not daily_bonus_ready():
		return 0
	return 100 + 50 * mini(daily_streak, 4)


## Claims the daily bonus once per calendar day. Consecutive days grow it.
func claim_daily_bonus() -> int:
	if not daily_bonus_ready():
		return 0
	var yesterday := Time.get_unix_time_from_system() - 86400.0
	var yesterday_str := Time.get_date_string_from_unix_time(int(yesterday))
	if last_played_day == yesterday_str:
		daily_streak += 1
	else:
		daily_streak = 1
	last_played_day = Time.get_date_string_from_system()
	var bonus := 100 + 50 * mini(daily_streak - 1, 4)
	add_money(bonus)
	return bonus


func press_touch_punch() -> void:
	_touch_punch = true


func press_touch_enter() -> void:
	_touch_enter = true


func consume_touch_punch() -> bool:
	if _touch_punch:
		_touch_punch = false
		return true
	return false


func consume_touch_enter() -> bool:
	if _touch_enter:
		_touch_enter = false
		return true
	return false


func save_game(player_pos: Vector3) -> void:
	var data := {
		"money": money,
		"total_earned": total_earned,
		"deliveries_done": deliveries_done,
		"graphics_quality": graphics_quality,
		"owned_cars": owned_cars,
		"selected_car": selected_car,
		"levels_completed": levels_completed,
		"delivery_streak": delivery_streak,
		"best_streak": best_streak,
		"last_played_day": last_played_day,
		"daily_streak": daily_streak,
		"player_pos": [player_pos.x, player_pos.y, player_pos.z],
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	money = int(parsed.get("money", 500))
	total_earned = int(parsed.get("total_earned", 0))
	deliveries_done = int(parsed.get("deliveries_done", 0))
	graphics_quality = str(parsed.get("graphics_quality", "medium"))
	var owned: Variant = parsed.get("owned_cars", ["taxi"])
	if typeof(owned) == TYPE_ARRAY and (owned as Array).size() > 0:
		owned_cars = owned
	selected_car = str(parsed.get("selected_car", "taxi"))
	if not owned_cars.has(selected_car):
		selected_car = str(owned_cars[0])
	levels_completed = int(parsed.get("levels_completed", 0))
	delivery_streak = int(parsed.get("delivery_streak", 0))
	best_streak = int(parsed.get("best_streak", 0))
	last_played_day = str(parsed.get("last_played_day", ""))
	daily_streak = int(parsed.get("daily_streak", 0))
	var p: Variant = parsed.get("player_pos", [0.0, 0.0, 0.0])
	if typeof(p) == TYPE_ARRAY and (p as Array).size() == 3:
		pending_spawn = Vector3(float(p[0]), float(p[1]), float(p[2]))
		has_pending_spawn = true
	return true


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"graphics_quality": graphics_quality}))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		graphics_quality = str(parsed.get("graphics_quality", "medium"))
