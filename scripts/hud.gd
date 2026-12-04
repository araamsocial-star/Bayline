extends CanvasLayer
## In-game HUD: money + wanted stars, objective hints, toasts, minimap,
## busted overlay, pause menu, and mobile touch controls (joystick + 3
## action buttons).

const STAR_FILLED := "★"
const STAR_EMPTY := "☆"

var world: Node3D = null

var _root: Control
var _money_label: Label
var _money_shown: float = 0.0
var _stars_label: Label
var _streak_label: Label
var _hint_label: Label
var _toast_label: Label
var _toast_timer := 0.0
var _minimap: Control
var _bust_fill: ColorRect
var _busted_panel: Control
var _pause_panel: Control

var _joystick_base: Control
var _joystick_knob: Control
var _joy_touch_index := -1
var _joy_center := Vector2.ZERO
const JOY_RADIUS := 110.0

var _btn_sprint: Control
var _btn_enter: Control
var _btn_punch: Control
var _btn_touch := -1


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_status()
	_build_hints()
	_build_minimap()
	_build_bust_warning()
	_build_busted_panel()
	_build_pause_panel()
	if Game.is_mobile():
		_build_touch_controls()
	_money_shown = float(Game.money)
	Game.money_changed.connect(_on_money_changed)


func _make_label(size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_status() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-260.0, 16.0)
	box.custom_minimum_size = Vector2(244.0, 0.0)
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)

	_money_label = _make_label(30, Color(0.45, 0.9, 0.5))
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_money_label)

	_stars_label = _make_label(26, Color(1.0, 0.85, 0.2))
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_stars_label)

	_streak_label = _make_label(16, Color(1.0, 0.6, 0.2))
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak_label.visible = false
	box.add_child(_streak_label)


func _on_money_changed(_amount: int) -> void:
	_money_label.pivot_offset = _money_label.size * 0.5
	var tw := create_tween()
	_money_label.scale = Vector2.ONE * 1.25
	tw.tween_property(_money_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_hints() -> void:
	_hint_label = _make_label(18, Color(1, 1, 1, 0.85))
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint_label.position = Vector2(16.0, -36.0)
	_root.add_child(_hint_label)

	_toast_label = _make_label(24, Color(1.0, 0.95, 0.6))
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-200.0, 90.0)
	_toast_label.custom_minimum_size = Vector2(400.0, 0.0)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0
	_root.add_child(_toast_label)


func _build_minimap() -> void:
	_minimap = Control.new()
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap.position = Vector2(18.0, -220.0)
	_minimap.custom_minimum_size = Vector2(190.0, 190.0)
	_minimap.size = Vector2(190.0, 190.0)
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.draw.connect(_draw_minimap)
	_root.add_child(_minimap)


func _build_bust_warning() -> void:
	_bust_fill = ColorRect.new()
	_bust_fill.color = Color(0.8, 0.1, 0.1, 0.0)
	_bust_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bust_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bust_fill)


func _build_busted_panel() -> void:
	_busted_panel = Control.new()
	_busted_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_busted_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busted_panel.visible = false
	_root.add_child(_busted_panel)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busted_panel.add_child(dim)

	var label := _make_label(72, Color(0.95, 0.25, 0.2))
	label.text = "BUSTED"
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-150.0, -80.0)
	_busted_panel.add_child(label)

	var sub := _make_label(26, Color(1, 1, 1, 0.9))
	sub.name = "Sub"
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.position = Vector2(-150.0, 10.0)
	_busted_panel.add_child(sub)


func _build_pause_panel() -> void:
	_pause_panel = Control.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.visible = false
	_root.add_child(_pause_panel)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-120.0, -140.0)
	box.custom_minimum_size = Vector2(240.0, 0.0)
	box.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(box)

	var title := _make_label(40)
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var resume := Button.new()
	resume.text = "Resume"
	resume.pressed.connect(_on_resume)
	box.add_child(resume)

	var save := Button.new()
	save.text = "Save & Main Menu"
	save.pressed.connect(_on_save_and_menu)
	box.add_child(save)

	if not Game.is_mobile():
		var quit := Button.new()
		quit.text = "Quit Game"
		quit.pressed.connect(_on_quit)
		box.add_child(quit)


func _on_resume() -> void:
	get_tree().paused = false
	_pause_panel.visible = false


func _on_save_and_menu() -> void:
	if world != null:
		Game.save_game(world.player.global_position)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_quit() -> void:
	get_tree().quit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_pause_panel.visible = not _pause_panel.visible
			get_tree().paused = _pause_panel.visible

	if Game.is_mobile():
		_handle_touch(event)


func _handle_touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if _joy_touch_index == -1 and _in_joystick_zone(pos):
				_joy_touch_index = event.index
				_joy_center = pos
				_update_joystick(pos)
			elif _btn_touch == -1:
				var btn := _button_at(pos)
				if btn != "":
					_btn_touch = event.index
					_press_button(btn)
		else:
			if event.index == _joy_touch_index:
				_joy_touch_index = -1
				Game.touch_move = Vector2.ZERO
				_joystick_knob.position = _joystick_base.position + Vector2(JOY_RADIUS - 30.0, JOY_RADIUS - 30.0)
			elif event.index == _btn_touch:
				_btn_touch = -1
				_release_button()
	elif event is InputEventScreenDrag:
		if event.index == _joy_touch_index:
			_update_joystick(event.position)


func _in_joystick_zone(pos: Vector2) -> bool:
	return pos.y > get_viewport().get_visible_rect().size.y * 0.4 and pos.x < get_viewport().get_visible_rect().size.x * 0.45


func _update_joystick(pos: Vector2) -> void:
	var offset := pos - _joy_center
	if offset.length() > JOY_RADIUS:
		offset = offset.normalized() * JOY_RADIUS
	Game.touch_move = offset / JOY_RADIUS
	_joystick_knob.position = _joystick_base.position + Vector2(JOY_RADIUS - 30.0, JOY_RADIUS - 30.0) + offset


func _button_rects() -> Dictionary:
	var vp := get_viewport().get_visible_rect().size
	return {
		"sprint": Rect2(vp.x - 110.0, vp.y - 300.0, 92.0, 92.0),
		"enter": Rect2(vp.x - 210.0, vp.y - 190.0, 92.0, 92.0),
		"punch": Rect2(vp.x - 110.0, vp.y - 190.0, 92.0, 92.0),
	}


func _button_at(pos: Vector2) -> String:
	for key in _button_rects():
		if (_button_rects()[key] as Rect2).has_point(pos):
			return key
	return ""


func _press_button(key: String) -> void:
	match key:
		"sprint":
			Game.touch_sprint = true
		"enter":
			Game.press_touch_enter()
		"punch":
			Game.press_touch_punch()


func _release_button() -> void:
	Game.touch_sprint = false


func _build_touch_controls() -> void:
	_joystick_base = Control.new()
	var base_circle := ColorRect.new()
	base_circle.color = Color(1, 1, 1, 0.12)
	base_circle.size = Vector2(JOY_RADIUS * 2.0, JOY_RADIUS * 2.0)
	base_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_base.add_child(base_circle)
	_joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick_base.position = Vector2(30.0, -JOY_RADIUS * 2.0 - 40.0)
	_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_joystick_base)

	_joystick_knob = Control.new()
	var knob := ColorRect.new()
	knob.color = Color(1, 1, 1, 0.35)
	knob.size = Vector2(60.0, 60.0)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_knob.add_child(knob)
	_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_knob.position = _joystick_base.position + Vector2(JOY_RADIUS - 30.0, JOY_RADIUS - 30.0)
	_root.add_child(_joystick_knob)

	var labels := {"sprint": "RUN", "enter": "CAR", "punch": "HIT"}
	for key in _button_rects():
		var rect: Rect2 = _button_rects()[key]
		var btn := ColorRect.new()
		btn.color = Color(1, 1, 1, 0.16)
		btn.position = rect.position
		btn.size = rect.size
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(btn)
		var l := _make_label(22)
		l.text = labels[key]
		l.position = rect.position + Vector2(0.0, rect.size.y * 0.5 - 16.0)
		l.custom_minimum_size = Vector2(rect.size.x, 0.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(l)


func set_hint(text: String) -> void:
	_hint_label.text = text


func show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	_toast_timer = 2.6


func popup(text: String, color: Color) -> void:
	var l := _make_label(24, color)
	l.text = text
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.position = Vector2(-280.0, 64.0)
	l.custom_minimum_size = Vector2(264.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", 24.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


func show_bust_warning(progress: float) -> void:
	_bust_fill.color.a = clampf(progress, 0.0, 1.0) * 0.35


func show_busted(fine: int) -> void:
	_busted_panel.visible = true
	var sub: Label = _busted_panel.get_node("Sub")
	sub.text = "Fine: - $%d" % fine
	var tw := create_tween()
	_busted_panel.modulate.a = 0.0
	tw.tween_property(_busted_panel, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.2)
	tw.tween_property(_busted_panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: _busted_panel.visible = false)


func _process(delta: float) -> void:
	if absf(_money_shown - float(Game.money)) < 1.0:
		_money_shown = float(Game.money)
	else:
		_money_shown = lerpf(_money_shown, float(Game.money), minf(8.0 * delta, 1.0))
	_money_label.text = "$ %d" % int(round(_money_shown))
	var filled := STAR_FILLED.repeat(Game.wanted_stars)
	var empty := STAR_EMPTY.repeat(maxi(0, 5 - Game.wanted_stars))
	_stars_label.text = filled + empty

	if Game.delivery_streak >= 2:
		var mult := Game.streak_multiplier(Game.delivery_streak)
		_streak_label.text = "STREAK x%d  +%d%%" % [Game.delivery_streak, int((mult - 1.0) * 100.0)]
		_streak_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2) if Game.delivery_streak < 5 else Color(1.0, 0.35, 0.2))
		_streak_label.visible = true
	else:
		_streak_label.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.5:
			_toast_label.modulate.a = maxf(0.0, _toast_timer * 2.0)

	if world != null:
		_minimap.queue_redraw()


func _draw_minimap() -> void:
	if world == null or world.player == null:
		return
	var center := Vector2(95.0, 95.0)
	var radius := 92.0
	var scale := radius / (CityBuilder.city_size() * 0.5)
	var player: Player = world.player

	_minimap.draw_circle(center, radius, Color(0.08, 0.09, 0.12, 0.75))
	_minimap.draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 2.0)

	for i in CityBuilder.GRID + 1:
		var c: float = CityBuilder.road_center(i)
		var top := center + Vector2((c - player.global_position.x) * scale, (CityBuilder.world_min() - player.global_position.z) * scale)
		var bottom := center + Vector2((c - player.global_position.x) * scale, (-CityBuilder.world_min() - player.global_position.z) * scale)
		_minimap.draw_line(top, bottom, Color(1, 1, 1, 0.18), 2.0)
		var c1 := center + Vector2((CityBuilder.world_min() - player.global_position.x) * scale, (c - player.global_position.z) * scale)
		var c2 := center + Vector2((-CityBuilder.world_min() - player.global_position.x) * scale, (c - player.global_position.z) * scale)
		_minimap.draw_line(c1, c2, Color(1, 1, 1, 0.18), 2.0)

	for unit in world.police_units:
		var rel: Vector3 = (unit.global_position - player.global_position) * scale
		var pos := center + Vector2(rel.x, rel.z)
		pos = center + (pos - center).limit_length(radius - 6.0)
		_minimap.draw_circle(pos, 4.0, Color(1.0, 0.2, 0.2))

	if world.courier_marker != null:
		var mrel: Vector3 = (world.courier_marker.global_position - player.global_position) * scale
		var mpos := center + Vector2(mrel.x, mrel.z)
		mpos = center + (mpos - center).limit_length(radius - 6.0)
		_minimap.draw_circle(mpos, 5.0, Color(1.0, 0.85, 0.2))

	var heading := player.heading()
	var dir2 := Vector2(-sin(heading), -cos(heading))
	_minimap.draw_circle(center, 5.0, Color(0.3, 1.0, 0.5))
	_minimap.draw_line(center, center + dir2 * 12.0, Color(0.3, 1.0, 0.5), 2.5)
