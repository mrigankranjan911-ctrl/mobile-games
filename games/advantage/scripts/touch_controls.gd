class_name TouchControls
extends Control
## Multi-touch controls: a floating joystick on the left, HIT and LOB on the right.
## Keyboard for desktop testing: WASD/arrows, J or Space = HIT, K = LOB.

signal button(kind: String)

var active := false
var stick := Vector2.ZERO
var bottom_inset := 0.0

var _joy_idx := -1
var _joy_center := Vector2.ZERO
var _joy_knob := Vector2.ZERO
var _flash := {"hit": 0.0, "lob": 0.0}
const JOY_R := 95.0
const HIT_R := 92.0
const LOB_R := 68.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _rest_center() -> Vector2:
	return Vector2(165.0, size.y - 200.0 - bottom_inset)


func hit_pos() -> Vector2:
	return Vector2(size.x - 140.0, size.y - 250.0 - bottom_inset)


func lob_pos() -> Vector2:
	return Vector2(size.x - 310.0, size.y - 150.0 - bottom_inset)


func reset() -> void:
	_joy_idx = -1
	stick = Vector2.ZERO
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not active or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var ev: InputEventScreenTouch = make_input_local(event)
		var p: Vector2 = ev.position
		if ev.pressed:
			if p.distance_to(hit_pos()) < HIT_R * 1.3:
				_press("hit")
			elif p.distance_to(lob_pos()) < LOB_R * 1.35:
				_press("lob")
			elif p.x < size.x * 0.55 and p.y > size.y * 0.5 and _joy_idx < 0:
				_joy_idx = ev.index
				_joy_center = p
				_joy_knob = p
				stick = Vector2.ZERO
		elif ev.index == _joy_idx:
			reset()
		queue_redraw()
	elif event is InputEventScreenDrag:
		var dv: InputEventScreenDrag = make_input_local(event)
		if dv.index == _joy_idx:
			var d: Vector2 = dv.position - _joy_center
			if d.length() > JOY_R:
				_joy_center += d - d.normalized() * JOY_R   # the base follows the thumb
				d = d.normalized() * JOY_R
			_joy_knob = _joy_center + d
			var v: Vector2 = d / JOY_R
			stick = v if v.length() > 0.15 else Vector2.ZERO
			queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_J, KEY_SPACE:
				_press("hit")
			KEY_K:
				_press("lob")


func _press(kind: String) -> void:
	_flash[kind] = 1.0
	button.emit(kind)


func keyboard_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	return v.normalized() if v != Vector2.ZERO else v


func _process(dt: float) -> void:
	var redraw := false
	for k in _flash:
		if _flash[k] > 0.0:
			_flash[k] = maxf(0.0, _flash[k] - dt * 5.0)
			redraw = true
	if redraw:
		queue_redraw()


func _draw() -> void:
	if not active:
		return
	var font: Font = ThemeDB.fallback_font
	var c: Vector2 = _joy_center if _joy_idx >= 0 else _rest_center()
	var knob: Vector2 = _joy_knob if _joy_idx >= 0 else c
	draw_circle(c, JOY_R, Color(1, 1, 1, 0.10))
	draw_arc(c, JOY_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(knob, 42.0, Color(1, 1, 1, 0.55 if _joy_idx >= 0 else 0.3))
	_draw_button(hit_pos(), HIT_R, "HIT", Color(0.95, 0.55, 0.12), _flash["hit"], font)
	_draw_button(lob_pos(), LOB_R, "LOB", Color(0.25, 0.6, 0.95), _flash["lob"], font)


func _draw_button(pos: Vector2, r: float, label: String, col: Color, flash: float, font: Font) -> void:
	var rr: float = r * (1.0 - flash * 0.08)
	draw_circle(pos + Vector2(0, 6), rr, Color(0, 0, 0, 0.25))
	draw_circle(pos, rr, Color(col.r, col.g, col.b, 0.78 + flash * 0.2))
	draw_arc(pos, rr, 0, TAU, 48, Color(1, 1, 1, 0.7), 3.0, true)
	var fs: int = 34 if r > 80.0 else 28
	draw_string(font, pos + Vector2(-r, fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE)
