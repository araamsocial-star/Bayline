extends Node
## Menu regression check: every panel must be in the tree with its buttons,
## and garage build/buy/select logic must work. Exits 0 on success.

var _fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		_fails += 1
		print("FAIL: ", label)


func _ready() -> void:
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	var boxes := menu.find_children("*", "VBoxContainer", true, false)
	check(boxes.size() == 3, "menu has 3 panels (got %d)" % boxes.size())

	var buttons := menu.find_children("*", "Button", true, false)
	check(buttons.size() >= 12, "menu has buttons (got %d)" % buttons.size())

	var any_visible := false
	for b in boxes:
		if (b as Control).visible:
			any_visible = true
	check(any_visible, "main panel visible on start")

	menu.call("_refresh_garage")
	var rows := (menu.find_children("*", "VBoxContainer", true, false)[2] as Container).get_child_count()
	check(rows >= 8, "garage panel builds rows (got %d)" % rows)

	var money_before: int = Game.money
	Game.money = 10000
	menu.call("_buy_car", "gt", 5000)
	check(Game.owned_cars.has("gt") and Game.selected_car == "gt", "buy car works")
	check(Game.money == 5000, "buy deducts price")
	menu.call("_select_car", "taxi")
	check(Game.selected_car == "taxi", "select car works")
	Game.money = money_before

	var missions_box: Container = menu.find_children("*", "VBoxContainer", true, false)[1]

	# --- admin cheat: typing a-d-m-i-n unlocks every level
	Game.levels_completed = 0
	menu.call("_fill_missions_panel")
	var locked_found := false
	for c in missions_box.get_children():
		if c is Button and (c as Button).disabled:
			locked_found = true
	check(locked_found, "some missions locked before cheat")
	for k in [KEY_A, KEY_D, KEY_M, KEY_I, KEY_N]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.pressed = true
		menu.call("_input", ev)
	check(Game.levels_completed == LevelManager.LEVELS.size(), "typed 'admin' unlocks all levels (got %d)" % Game.levels_completed)
	var none_locked := true
	for c in missions_box.get_children():
		if c is Button and not (c as Button).text.begins_with("Back") and (c as Button).disabled:
			none_locked = false
	check(none_locked, "missions panel refreshed: no locked buttons")

	# --- partial typing must not trigger
	Game.levels_completed = 2
	for k in [KEY_A, KEY_D, KEY_M]:
		var ev2 := InputEventKey.new()
		ev2.keycode = k
		ev2.pressed = true
		menu.call("_input", ev2)
	check(Game.levels_completed == 2, "partial code does not unlock")

	print("RESULT: %s" % ("OK" if _fails == 0 else "%d FAILURES" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
