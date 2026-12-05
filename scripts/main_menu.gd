extends Control
## Main menu: title, Free Roam / Missions (level select) / Garage (buy and
## select cars) / Continue, graphics quality, quit.

const QUALITIES := ["low", "medium", "high"]

var _music: AudioStreamPlayer
var _click_audio: AudioStreamPlayer
var _title: Label
var _main_panel: VBoxContainer
var _missions_panel: VBoxContainer
var _garage_panel: VBoxContainer
var _panels: Array[Control] = []
var _code_buffer := ""
var _header_taps := 0


func _ready() -> void:
	Game.load_settings()
	_apply_theme()

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.06, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var keyart_path := "res://assets/menu/keyart.jpg"
	if ResourceLoader.exists(keyart_path):
		var art := TextureRect.new()
		art.texture = load(keyart_path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.modulate = Color(0.6, 0.6, 0.66)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)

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
	_title = title
	_start_title_pulse()

	var peek := Game.peek_daily_bonus()
	if peek > 0:
		var badge := Label.new()
		badge.text = "DAILY BONUS READY: +$%d - claim it in Free Roam" % peek
		badge.add_theme_font_size_override("font_size", 16)
		badge.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		badge.add_theme_constant_override("outline_size", 6)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
		badge.position = Vector2(-200.0, 118.0)
		badge.custom_minimum_size = Vector2(400.0, 0.0)
		add_child(badge)

	_main_panel = _build_main_panel()
	add_child(_main_panel)
	_missions_panel = _build_missions_panel()
	add_child(_missions_panel)
	_fill_missions_panel()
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

	_click_audio = AudioStreamPlayer.new()
	_click_audio.stream = load("res://assets/audio/click.wav")
	_click_audio.volume_db = -8.0
	add_child(_click_audio)
	_wire_button_sounds()


func _apply_theme() -> void:
	var th := Theme.new()
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.13, 0.22)
	normal.border_color = Color(1.0, 0.55, 0.2)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(10.0)
	var hover := (normal.duplicate() as StyleBoxFlat)
	hover.bg_color = Color(0.15, 0.21, 0.34)
	hover.border_color = Color(1.0, 0.71, 0.33)
	var pressed := (normal.duplicate() as StyleBoxFlat)
	pressed.bg_color = Color(0.05, 0.08, 0.14)
	var disabled := (normal.duplicate() as StyleBoxFlat)
	disabled.bg_color = Color(0.07, 0.09, 0.14)
	disabled.border_color = Color(0.35, 0.38, 0.45)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_font_size("font_size", "Button", 20)
	th.set_color("font_color", "Button", Color(0.95, 0.95, 0.97))
	th.set_color("font_hover_color", "Button", Color(1, 1, 1))
	th.set_color("font_pressed_color", "Button", Color(1.0, 0.85, 0.6))
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	theme = th


func _start_title_pulse() -> void:
	await get_tree().process_frame
	if _title == null:
		return
	_title.pivot_offset = _title.size * 0.5
	var tw := create_tween().set_loops()
	tw.tween_property(_title, "scale", Vector2.ONE * 1.04, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_title, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_click() -> void:
	if _click_audio != null:
		_click_audio.play()


func _find_buttons(node: Node) -> Array[Button]:
	var out: Array[Button] = []
	if node is Button:
		out.append(node)
	for child in node.get_children():
		out.append_array(_find_buttons(child))
	return out


func _wire_button_sounds() -> void:
	for btn in _find_buttons(self):
		if not btn.pressed.is_connected(_play_click):
			btn.pressed.connect(_play_click)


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
	return box


func _fill_missions_panel() -> void:
	for c in _missions_panel.get_children():
		_missions_panel.remove_child(c)
		c.queue_free()

	var header := Label.new()
	header.text = "MISSIONS - %d / %d complete" % [Game.levels_completed, LevelManager.LEVELS.size()]
	header.add_theme_font_size_override("font_size", 22)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.gui_input.connect(_on_missions_header_input)
	_missions_panel.add_child(header)
	_missions_panel.add_child(_spacer(8))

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
		_missions_panel.add_child(btn)

	var info := Label.new()
	info.text = "Complete a mission to unlock the next. Rewards stack with free roam."
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(360.0, 0.0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_missions_panel.add_child(info)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: _switch(_main_panel))
	_missions_panel.add_child(back)
	_wire_button_sounds()


func _on_missions_header_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_header_taps += 1
		if _header_taps >= 5:
			_header_taps = 0
			_unlock_all()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var idx := int(event.keycode) - int(KEY_A)
		if idx >= 0 and idx < 26:
			_code_buffer += char(97 + idx)
			if _code_buffer.length() > 16:
				_code_buffer = _code_buffer.substr(_code_buffer.length() - 16)
			if _code_buffer.ends_with("admin"):
				_code_buffer = ""
				_unlock_all()


func _unlock_all() -> void:
	Game.levels_completed = LevelManager.LEVELS.size()
	if Game.has_pending_spawn:
		Game.save_game(Game.pending_spawn)
	_fill_missions_panel()
	_play_click()
	_flash_code_message()


func _flash_code_message() -> void:
	var l := Label.new()
	l.text = "ALL MISSIONS UNLOCKED"
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(-200.0, 150.0)
	l.custom_minimum_size = Vector2(400.0, 0.0)
	l.modulate.a = 0.0
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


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

	var next_def := {}
	for def in CarCatalog.CARS:
		if not Game.owned_cars.has(def.id):
			next_def = def
			break
	if not next_def.is_empty():
		var price := int(next_def.price)
		var goal := Label.new()
		goal.text = "Next unlock: %s - $%d / $%d" % [next_def.name, mini(Game.money, price), price]
		goal.add_theme_font_size_override("font_size", 13)
		goal.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
		goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_garage_panel.add_child(goal)
		var prog := ProgressBar.new()
		prog.min_value = 0
		prog.max_value = price
		prog.value = mini(Game.money, price)
		prog.show_percentage = false
		prog.custom_minimum_size = Vector2(380.0, 12.0)
		_garage_panel.add_child(prog)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: _switch(_main_panel))
	_garage_panel.add_child(back)
	_wire_button_sounds()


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
	Game.delivery_streak = 0
	Game.best_streak = 0
	Game.last_played_day = ""
	Game.daily_streak = 0
	_start_world(0)


func _on_continue() -> void:
	if Game.load_game():
		get_tree().change_scene_to_file("res://scenes/world.tscn")
