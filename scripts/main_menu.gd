extends Control
## Main menu: title, New Game / Continue, graphics quality, quit.

const QUALITIES := ["low", "medium", "high"]

var _music: AudioStreamPlayer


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

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-170.0, -190.0)
	box.custom_minimum_size = Vector2(340.0, 0.0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "BAYLINE"
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(1.0, 0.71, 0.33))
	title.add_theme_color_override("font_outline_color", Color(0.9, 0.2, 0.55))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Crime pays. Loyalty pays better."
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.85, 0.85, 0.9))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	box.add_child(_spacer(24))

	var new_game := Button.new()
	new_game.text = "New Game"
	new_game.pressed.connect(_on_new_game)
	box.add_child(new_game)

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

	var footer := Label.new()
	footer.text = "WASD move · E enter/exit car · SHIFT sprint · F/click punch · ESC pause\nOriginal game and IP - all assets procedural, no third-party content."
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


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, h)
	return c


func _on_new_game() -> void:
	Game.money = 500
	Game.heat = 0.0
	Game.wanted_stars = 0
	Game.total_earned = 0
	Game.deliveries_done = 0
	Game.has_pending_spawn = false
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _on_continue() -> void:
	if Game.load_game():
		get_tree().change_scene_to_file("res://scenes/world.tscn")
