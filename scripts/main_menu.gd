extends Control
## Main menu: title, Free Roam / Missions (level select) / Garage (buy and
## select cars) / Continue, graphics quality, quit.

const QUALITIES := ["low", "medium", "high"]

var _music: AudioStreamPlayer
var _main_panel: VBoxContainer
var _missions_panel: VBoxContainer
var _garage_panel: VBoxContainer
var _panels: Array[Control] = []


func _ready() -> void:
	Game.load_settings()

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.06, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var skyline := ColorRect.new()
	skyline.color = Color(0.07, 0.1, 0.18)
	skyline.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	skyline.offset_top = -220.0
	add_child(skyline)

	var neon := ColorRect.new()
	neon.color = Color(0.9, 0.2, 0.55, 0.6)
	neon.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	neon.offset_top = -224.0
	neon.offset_bottom = -220.0
	add_child(neon)

	var title := Label.new()
	title.text = "BAYLINE"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.71, 0.33))
	title.add_theme_color_override("font_outline_color", Color(0.9, 0.2, 0.55))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-170.0, 40.0)
	title.custom_minimum_size = Vector2(340.0, 0.0)
	add_child(title)

	_main_panel = _build_main_panel()
	add_child(_main_panel)
	_missions_panel = _build_missions_panel()
	add_child(_missions_panel)
	_garage_panel = _build_garage_panel()
	add_child(_garage_panel)
	_panels = [_main_panel, _missions_panel, _garage_panel]
	_switch(_main_panel)

	var footer := Label.new()
	footer.text = "WASD move - E enter/exit car - SHIFT sprint - F/click punch - ESC pause\nCar & city models: Kenney / Quaternius (CC0) - see ASSETS.md."
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -52.0
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(footer)

	_music = AudioStreamPlayer.new()
	_music.stream = load("res://assets/audio/ambient.wav")
	_music.volume_db = -14.0
	add_child(_music)
	_music.finished.connect(_music.play)
	_music.play()


func _build_main_panel() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-170.0, -140.0)
	box.custom_minimum_size = Vector2(340.0, 0.0)
	box.add_theme_constant_override("separation", 14)

	box.add_child(_spacer(40))

	var free_roam := Button.new()
	free_roam.text = "Free Roam"
	free_roam.pressed.connect(func() -> void: _start_world(0))
	box.add_child(free_roam)

	var missions := Button.new()
	missions.text = "Missions"
	missions.pressed.connect(func() -> void: _switch(_missions_panel))
	box.add_child(missions)

	var garage := Button.new()
	garage.text = "Garage"
	garage.pressed.connect(func() -> void:
		_refresh_garage()
		_switch(_garage_panel))
	box.add_child(garage)

	var cont := Button.new()
	cont.text = "Continue"
	cont.disabled = not Game.has_save()
	cont.pressed.connect(_on_continue)
	box.add_child(cont)

	var quality := Button.new()
	quality.text = "Graphics: %s" % Game.graphics_quality.to_upper()
	quality.pressed.connect(func() -> void:
		var idx := QUALITIES.find(Game.graphics_quality)
		Game.graphics_quality = QUALITIES[(idx + 1) % QUALITIES.size()]
		Game.save_settings()
		quality.text = "Graphics: %s" % Game.graphics_quality.to_upper())
	box.add_child(quality)

	if not Game.is_mobile():
		var quit := Button.new()
		quit.text = "Quit"
		quit.pressed.connect(func() -> void: get_tree().quit())
		box.add_child(quit)
	return box


func _build_missions_panel() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-190.0, -240.0)
	box.custom_minimum_size = Vector2(380.0, 0.0)
	box.add_theme_constant_override("separation", 10)

	var header := Label.new()
	header.text = "MISSIONS - %d / %d complete" % [Game.levels_completed, LevelManager.LEVELS.size()]
	header.add_theme_font_size_override("font_size", 22)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(header)
	box.add_child(_spacer(8))

	for i in LevelManager.LEVELS.size():
		var def: Dictionary = LevelManager.LEVELS[i]
		var unlocked: bool = i <= Game.levels_completed
		var done: bool = i < Game.levels_completed
		var btn := Button.new()
		var state := "DONE" if done else ("LOCKED" if not unlocked else "$%d" % int(def.reward))
		btn.text = "%d. %s  [%s]" % [i + 1, def.name, state]
		btn.disabled = not unlocked
		var idx := i
		btn.pressed.connect(func() -> void: _start_world(idx + 1))
		box.add_child(btn)

	var info := Label.new()
	info.text = "Complete a mission to unlock the next. Rewards stack with free roam."
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(360.0, 0.0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: _switch(_main_panel))
	box.add_child(back)
	return box


func _build_garage_panel() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-190.0, -250.0)
	box.custom_minimum_size = Vector2(380.0, 0.0)
	box.add_theme_constant_override("separation", 8)
	return box


func _refresh_garage() -> void:
	for c in _garage_panel.get_children():
		c.queue_free()

	var header := Label.new()
	header.text = "GARAGE - $ %d" % Game.money
	header.add_theme_font_size_override("font_size", 22)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_panel.add_child(header)

	for def in CarCatalog.CARS:
		var owned: bool = Game.owned_cars.has(def.id)
		var selected: bool = Game.selected_car == def.id
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var info := Label.new()
		var speed_kmh := int(Vehicle.MAX_SPEED * def.speed * 3.6)
		info.text = "%s\n%d km/h  -  %s" % [def.name, speed_kmh, "OWNED" if owned else "$%d" % int(def.price)]
		info.add_theme_font_size_override("font_size", 14)
		info.custom_minimum_size = Vector2(220.0, 0.0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)

		if selected:
			var sel := Label.new()
			sel.text = "SELECTED"
			sel.add_theme_font_size_override("font_size", 14)
			sel.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
			row.add_child(sel)
		else:
			var action := Button.new()
			var car_id: String = def.id
			if owned:
				action.text = "Select"
				action.pressed.connect(_select_car.bind(car_id))
			else:
				action.text = "Buy"
				action.disabled = Game.money < int(def.price)
				action.pressed.connect(_buy_car.bind(car_id, int(def.price)))
			row.add_child(action)
		_garage_panel.add_child(row)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: _switch(_main_panel))
	_garage_panel.add_child(back)


func _select_car(car_id: String) -> void:
	Game.selected_car = car_id
	Game.save_game(Game.pending_spawn)
	_refresh_garage()


func _buy_car(car_id: String, price: int) -> void:
	if Game.money < price:
		return
	Game.add_money(-price)
	Game.owned_cars.append(car_id)
	Game.selected_car = car_id
	Game.save_game(Game.pending_spawn)
	_refresh_garage()


func _switch(panel: Control) -> void:
	for p in _panels:
		p.visible = p == panel


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, h)
	return c


func _start_world(level: int) -> void:
	Game.pending_level = level
	Game.heat = 0.0
	Game.wanted_stars = 0
	Game.has_pending_spawn = false
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_new_game() -> void:
	Game.money = 500
	Game.heat = 0.0
	Game.wanted_stars = 0
	Game.total_earned = 0
	Game.deliveries_done = 0
	Game.levels_completed = 0
	Game.owned_cars = ["taxi"]
	Game.selected_car = "taxi"
	_start_world(0)


func _on_continue() -> void:
	if Game.load_game():
		get_tree().change_scene_to_file("res://scenes/world.tscn")
