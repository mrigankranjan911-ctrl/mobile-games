extends Node
## App shell: title screen (with a live demo rally behind it), HUD, tutorial,
## pause, settings, help and results.

const FORMATS := [1, 3, 5]
const FORMAT_NAMES := ["1 set", "Best of 3", "Best of 5"]
const HELP_TEXT := "[b]Advantage — match preview[/b]\n\nWin points by making the ball bounce twice on your opponent's side, or by forcing them into a mistake.\n\n[b]Run:[/b] drag on the left of the screen.\n[b]Aim:[/b] hold the stick toward where you want the ball to go (left or right; push up for a short angle). No stick = a safe ball through the middle.\n[b]HIT:[/b] tap as the ball reaches you. Timing decides if it lands: early goes into the net, late goes long. PERFECT timing adds pace. On a high ball near the net, HIT smashes.\n[b]Serve:[/b] tap HIT to toss, then tap again right at the top. Early = net, late = long. Aim with the stick.\n\n[b]Scoring:[/b] 15, 30, 40, game. Six games (by two) wins a set; tiebreak at 6–6. The yellow ring shows where the ball will bounce.\n\n[b]Opponents[/b] each have a playing style, and they learn yours during the match (watch for the blue messages). [b]⏩[/b] skips a game, a set or the rest of the match."

var game: TennisMatch
var layer: CanvasLayer
var ui_root: Control
var controls: TouchControls
var theme_ui: Theme
var top_inset := 0.0
var bottom_inset := 0.0

var title_ui: Control
var hud: Control
var board_rows: Array = []
var callout_lbl: Label
var tut_panel: PanelContainer
var tut_lbl: Label
var serve_lbl: Label
var timing_lbl: Label
var speed_lbl: Label
var intel_lbl: Label
var style_lbl: Label
var skip_panel: Control
var _speed_tw: Tween
var _intel_tw: Tween
var _timing_tw: Tween
var overlay: ColorRect
var pause_panel: Control
var settings_panel: Control
var help_panel: Control
var result_panel: Control
var result_title: Label
var result_body: Label
var record_lbl: Label
var fmt_btn: Button
var diff_btn: Button
var surf_btn: Button
var settings_return: Control

var in_match := false
var tut_step := -1
var tut_time := 0.0
var tut_hits := 0
var _callout_tw: Tween


func _ready() -> void:
	game = TennisMatch.new()
	game.name = "Match"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	game.init_nodes(true)
	game.callout.connect(_on_callout)
	game.score_changed.connect(_refresh_board)
	game.sfx.connect(func(n: String, v: float, p: float) -> void: Sfx.play(n, v, p))
	game.haptic.connect(_on_haptic)
	game.match_finished.connect(_on_match_finished)
	game.serve_turn.connect(_on_serve_turn)
	game.tutorial_event.connect(_on_tutorial_event)
	game.timing_feedback.connect(_on_timing)
	game.serve_speed.connect(_on_serve_speed)
	game.assist = Save.get_v("assist")
	_compute_insets()
	_build_ui()
	_show_title()


func _compute_insets() -> void:
	var ss: Vector2i = DisplayServer.screen_get_size()
	var sa: Rect2i = DisplayServer.get_display_safe_area()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if ss.y > 0 and sa.size.y > 0 and OS.has_feature("mobile"):
		var k: float = vp.y / float(ss.y)
		top_inset = sa.position.y * k
		bottom_inset = maxf(0.0, (ss.y - sa.end.y) * k)


# ---------------------------------------------------------------- UI building

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 30
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.12, 0.2, 0.28, 0.95)
	base.set_corner_radius_all(20)
	base.content_margin_left = 24
	base.content_margin_right = 24
	base.content_margin_top = 16
	base.content_margin_bottom = 16
	base.border_color = Color(1, 1, 1, 0.12)
	base.set_border_width_all(2)
	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.17, 0.28, 0.38, 0.97)
	var pressed := base.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.95, 0.6, 0.15, 1.0)
	th.set_stylebox("normal", "Button", base)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.04, 0.08, 0.12, 0.93)
	panel.set_corner_radius_all(28)
	panel.content_margin_left = 34
	panel.content_margin_right = 34
	panel.content_margin_top = 30
	panel.content_margin_bottom = 30
	panel.border_color = Color(1, 1, 1, 0.1)
	panel.set_border_width_all(2)
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_color("font_color", "Label", Color.WHITE)
	th.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.8))
	th.set_color("default_color", "RichTextLabel", Color.WHITE)
	th.set_font_size("normal_font_size", "RichTextLabel", 28)
	th.set_font_size("bold_font_size", "RichTextLabel", 28)
	return th


func _label(text: String, size_px: int, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, cb: Callable, big: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 96 if big else 80)
	if big:
		b.add_theme_font_size_override("font_size", 40)
		var sb := (theme_ui.get_stylebox("normal", "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.bg_color = Color(0.93, 0.5, 0.1)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
	b.pressed.connect(func() -> void:
		Sfx.play("click", 0.6)
		cb.call())
	return b


func _centered_panel(min_w: float = 560.0) -> Array:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(min_w, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	pc.add_child(vb)
	wrap.add_child(pc)
	wrap.visible = false
	ui_root.add_child(wrap)
	return [wrap, vb]


func _build_ui() -> void:
	theme_ui = _make_theme()
	layer = CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_ui
	layer.add_child(root)
	ui_root = root
	_build_hud(root)
	controls = TouchControls.new()
	controls.bottom_inset = bottom_inset
	controls.button.connect(_on_button)
	root.add_child(controls)
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.45)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	root.add_child(overlay)
	_build_title(root)
	_build_pause()
	_build_skip()
	_build_settings()
	_build_help()
	_build_result()


func _build_title(root: Control) -> void:
	title_ui = Control.new()
	title_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_ui)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 70 + top_inset
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := _label("ADVANTAGE", 92)
	t.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3))
	t.add_theme_constant_override("outline_size", 14)
	top.add_child(t)
	var st := _label("a tennis life · match preview", 30)
	st.add_theme_constant_override("outline_size", 8)
	top.add_child(st)
	title_ui.add_child(top)
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_bottom = -40 - bottom_inset
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	bottom.add_child(vb)
	vb.add_child(_button("PLAY", _start_match, true))
	fmt_btn = _button("", func() -> void: _cycle("format", 3))
	diff_btn = _button("", func() -> void: _cycle("difficulty", 3))
	surf_btn = _button("", func() -> void: _cycle("surface", 3))
	vb.add_child(fmt_btn)
	vb.add_child(diff_btn)
	vb.add_child(surf_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var sb := _button("Settings", func() -> void: _open_settings(title_ui))
	var hb := _button("Help ?", func() -> void: _open_help())
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sb)
	row.add_child(hb)
	vb.add_child(row)
	style_lbl = _label("", 26)
	style_lbl.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	vb.add_child(style_lbl)
	record_lbl = _label("", 26)
	vb.add_child(record_lbl)
	title_ui.add_child(bottom)


func _build_hud(root: Control) -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var board := PanelContainer.new()
	var sbx := StyleBoxFlat.new()
	sbx.bg_color = Color(0.03, 0.07, 0.12, 0.85)
	sbx.set_corner_radius_all(14)
	sbx.content_margin_left = 16
	sbx.content_margin_right = 16
	sbx.content_margin_top = 8
	sbx.content_margin_bottom = 8
	board.add_theme_stylebox_override("panel", sbx)
	board.position = Vector2(20, 20 + top_inset)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 18)
	board.add_child(grid)
	for s in 2:
		var row: Array = []
		for c in 5:
			var l := _label("", 30, HORIZONTAL_ALIGNMENT_LEFT if c < 2 else HORIZONTAL_ALIGNMENT_CENTER)
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			if c == 4:
				l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3))
				l.custom_minimum_size = Vector2(52, 0)
			grid.add_child(l)
			row.append(l)
		board_rows.append(row)
	hud.add_child(board)
	var pause_btn := _button("II", _pause)
	pause_btn.custom_minimum_size = Vector2(84, 84)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.position = Vector2(-104, 20 + top_inset)
	hud.add_child(pause_btn)
	var help_btn := _button("?", func() -> void:
		_pause()
		_open_help())
	help_btn.custom_minimum_size = Vector2(84, 84)
	help_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_btn.position = Vector2(-200, 20 + top_inset)
	hud.add_child(help_btn)
	var skip_btn := _button("⏩", _open_skip)
	skip_btn.custom_minimum_size = Vector2(84, 84)
	skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_btn.position = Vector2(-296, 20 + top_inset)
	hud.add_child(skip_btn)
	speed_lbl = _label("", 34, HORIZONTAL_ALIGNMENT_RIGHT)
	speed_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	speed_lbl.position = Vector2(-420, 116 + top_inset)
	speed_lbl.custom_minimum_size = Vector2(400, 0)
	speed_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	speed_lbl.add_theme_constant_override("outline_size", 10)
	speed_lbl.modulate.a = 0.0
	hud.add_child(speed_lbl)
	intel_lbl = _label("", 28)
	intel_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	intel_lbl.offset_top = 300 + top_inset
	intel_lbl.offset_bottom = 350 + top_inset
	intel_lbl.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	intel_lbl.add_theme_constant_override("outline_size", 10)
	intel_lbl.modulate.a = 0.0
	hud.add_child(intel_lbl)
	callout_lbl = _label("", 66)
	callout_lbl.set_anchors_preset(Control.PRESET_CENTER)
	callout_lbl.anchor_top = 0.3
	callout_lbl.anchor_bottom = 0.3
	callout_lbl.offset_left = -360
	callout_lbl.offset_right = 360
	callout_lbl.add_theme_constant_override("outline_size", 14)
	callout_lbl.pivot_offset = Vector2(360, 40)
	callout_lbl.modulate.a = 0.0
	hud.add_child(callout_lbl)
	tut_panel = PanelContainer.new()
	tut_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tut_panel.offset_top = 150 + top_inset
	tut_panel.offset_left = 30
	tut_panel.offset_right = -30
	tut_lbl = _label("", 30)
	tut_panel.add_child(tut_lbl)
	tut_panel.visible = false
	hud.add_child(tut_panel)
	timing_lbl = _label("", 40)
	timing_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	timing_lbl.offset_top = -480 - bottom_inset
	timing_lbl.offset_bottom = -420 - bottom_inset
	timing_lbl.add_theme_constant_override("outline_size", 12)
	timing_lbl.modulate.a = 0.0
	hud.add_child(timing_lbl)
	serve_lbl = _label("Your serve — tap HIT to toss", 30)
	serve_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	serve_lbl.offset_top = -420 - bottom_inset
	serve_lbl.offset_bottom = -370 - bottom_inset
	serve_lbl.add_theme_constant_override("outline_size", 10)
	serve_lbl.visible = false
	hud.add_child(serve_lbl)
	hud.visible = false


func _build_skip() -> void:
	var p: Array = _centered_panel()
	skip_panel = p[0]
	var vb: VBoxContainer = p[1]
	vb.add_child(_label("Skip ahead", 52))
	vb.add_child(_label("Points are simulated from how both of you have played so far.", 26))
	vb.add_child(_button("Skip this game", func() -> void: _do_skip("game"), true))
	vb.add_child(_button("Skip this set", func() -> void: _do_skip("set")))
	vb.add_child(_button("Simulate the rest of the match", func() -> void: _do_skip("match")))
	vb.add_child(_button("Keep playing", _resume))


func _open_skip() -> void:
	if not in_match or get_tree().paused:
		return
	get_tree().paused = true
	overlay.visible = true
	skip_panel.visible = true
	controls.reset()


func _do_skip(unit: String) -> void:
	_close_all()
	var msg: String = game.skip(unit)
	if msg != "match" and msg != "":
		_on_callout(msg, "big")


func _build_pause() -> void:
	var p: Array = _centered_panel()
	pause_panel = p[0]
	var vb: VBoxContainer = p[1]
	vb.add_child(_label("Paused", 52))
	vb.add_child(_button("Resume", _resume, true))
	vb.add_child(_button("Restart match", func() -> void:
		_close_all()
		_start_match()))
	vb.add_child(_button("Skip ahead…", func() -> void:
		pause_panel.visible = false
		skip_panel.visible = true))
	vb.add_child(_button("Settings", func() -> void: _open_settings(pause_panel)))
	vb.add_child(_button("Help", _open_help))
	vb.add_child(_button("Quit to title", _show_title))


func _build_settings() -> void:
	var p: Array = _centered_panel()
	settings_panel = p[0]
	var vb: VBoxContainer = p[1]
	vb.add_child(_label("Settings", 52))
	for item in [["music", "Music"], ["sfx", "Sound effects & crowd"], ["vibration", "Vibration"], ["assist", "Movement assist"]]:
		var cb := CheckButton.new()
		cb.text = item[1]
		cb.button_pressed = Save.get_v(item[0])
		cb.add_theme_font_size_override("font_size", 32)
		cb.custom_minimum_size = Vector2(0, 76)
		var key: String = item[0]
		cb.toggled.connect(func(on: bool) -> void:
			Save.set_v(key, on)
			Sfx.play("click", 0.6)
			Sfx.refresh_music()
			game.assist = Save.get_v("assist"))
		vb.add_child(cb)
	vb.add_child(_button("Back", func() -> void:
		settings_panel.visible = false
		if settings_return:
			settings_return.visible = true))


func _build_help() -> void:
	var p: Array = _centered_panel(620.0)
	help_panel = p[0]
	var vb: VBoxContainer = p[1]
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.custom_minimum_size = Vector2(560, 0)
	rt.text = HELP_TEXT
	vb.add_child(rt)
	vb.add_child(_button("Got it", func() -> void:
		help_panel.visible = false
		if in_match and get_tree().paused:
			pause_panel.visible = true))


func _build_result() -> void:
	var p: Array = _centered_panel()
	result_panel = p[0]
	var vb: VBoxContainer = p[1]
	result_title = _label("", 60)
	vb.add_child(result_title)
	result_body = _label("", 28)
	vb.add_child(result_body)
	vb.add_child(_button("Rematch", func() -> void:
		_close_all()
		_start_match(), true))
	vb.add_child(_button("Menu", _show_title))


# ---------------------------------------------------------------- flow

func _cycle(key: String, n: int) -> void:
	Save.set_v(key, (int(Save.get_v(key)) + 1) % n)
	_refresh_title()
	if key == "surface":
		game.setup(3, 1, Court.SURFACE_KEYS[int(Save.get_v("surface"))], false)


func _style_name() -> String:
	var prof: Dictionary = Save.get_v("profile") if Save.get_v("profile") is Dictionary else {}
	if prof.is_empty() or not prof.has("style"):
		return ""
	return str(Styles.STYLES[prof["style"]]["name"])


func _refresh_title() -> void:
	var sn: String = _style_name()
	var prof: Dictionary = Save.get_v("profile") if Save.get_v("profile") is Dictionary else {}
	style_lbl.text = "" if sn == "" else ("Your style: " + sn + ("" if int(prof.get("matches", 0)) >= 3 else " (still forming)"))
	fmt_btn.text = "Match: " + FORMAT_NAMES[int(Save.get_v("format"))]
	diff_btn.text = "Opponent: " + str(TennisAI.LEVELS[int(Save.get_v("difficulty"))]["name"])
	surf_btn.text = "Court: " + str(Court.SURFACES[Court.SURFACE_KEYS[int(Save.get_v("surface"))]]["name"])
	record_lbl.text = "Record: %d won, %d lost" % [int(Save.get_v("wins")), int(Save.get_v("losses"))]


func _close_all() -> void:
	for pnl in [pause_panel, settings_panel, help_panel, result_panel, skip_panel]:
		pnl.visible = false
	overlay.visible = false
	get_tree().paused = false


func _show_title() -> void:
	_close_all()
	in_match = false
	hud.visible = false
	controls.active = false
	controls.queue_redraw()
	title_ui.visible = true
	_refresh_title()
	game.setup(3, 1, Court.SURFACE_KEYS[int(Save.get_v("surface"))], false)
	Sfx.music("menu")


func _start_match() -> void:
	_close_all()
	title_ui.visible = false
	hud.visible = true
	controls.active = true
	controls.reset()
	in_match = true
	var fmt: int = FORMATS[int(Save.get_v("format"))]
	game.setup(fmt, int(Save.get_v("difficulty")), Court.SURFACE_KEYS[int(Save.get_v("surface"))], true)
	var opp: Dictionary = game.opponent
	_intel("vs %s — %s" % [opp["name"], Styles.STYLES[opp["style"]]["name"]], 3.5)
	Sfx.music("crowd")
	callout_lbl.modulate.a = 0.0
	tut_step = -1
	tut_panel.visible = false
	if not Save.get_v("tutorial_done"):
		_tut_set(0)
	_refresh_board()


func _pause() -> void:
	if not in_match or get_tree().paused:
		return
	get_tree().paused = true
	overlay.visible = true
	pause_panel.visible = true
	controls.reset()


func _resume() -> void:
	_close_all()


func _open_settings(from: Control) -> void:
	settings_return = from
	from.visible = false
	settings_panel.visible = true
	overlay.visible = in_match


func _open_help() -> void:
	pause_panel.visible = false
	help_panel.visible = true
	overlay.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if in_match and not result_panel.visible:
			_pause()


func _process(dt: float) -> void:
	if in_match and not get_tree().paused:
		var kb: Vector2 = controls.keyboard_vector()
		game.joy = kb if kb != Vector2.ZERO else controls.stick
		_tut_tick(dt)


func _on_button(kind: String) -> void:
	game.press(kind)


func _on_haptic(ms: int) -> void:
	if Save.get_v("vibration") and in_match:
		Input.vibrate_handheld(ms)


func _on_serve_turn(human: bool) -> void:
	serve_lbl.visible = human and in_match


func _refresh_board() -> void:
	if game.score == null or board_rows.is_empty():
		return
	var sc: MatchScore = game.score
	for s in 2:
		var row: Array = board_rows[s]
		row[0].text = "●" if sc.server == s else " "
		row[0].add_theme_color_override("font_color", Color(0.85, 1.0, 0.25))
		row[1].text = str(game.names[s])
		var prev: Array = []
		for h in sc.history:
			prev.append(str(h[s]))
		row[2].text = " ".join(prev)
		row[3].text = str(sc.games[s])
		row[4].text = sc.point_label(s)


func _on_callout(text: String, kind: String) -> void:
	if not in_match:
		return
	if text == "" or text == "Love all":
		return
	if kind == "scout":
		_intel(text, 2.8)
		return
	if kind != "call" and kind != "fault":
		serve_lbl.visible = false
	callout_lbl.text = text
	var col := Color.WHITE
	var fs := 66
	match kind:
		"good":
			col = Color(0.5, 1.0, 0.5)
		"bad":
			col = Color(1.0, 0.5, 0.45)
		"big", "drama":
			col = Color(1.0, 0.86, 0.3)
			fs = 72
		"call", "fault":
			fs = 54
	callout_lbl.add_theme_color_override("font_color", col)
	callout_lbl.add_theme_font_size_override("font_size", fs)
	if _callout_tw:
		_callout_tw.kill()
	callout_lbl.modulate.a = 1.0
	callout_lbl.scale = Vector2(0.6, 0.6)
	_callout_tw = create_tween()
	_callout_tw.tween_property(callout_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_callout_tw.tween_interval(0.9)
	_callout_tw.tween_property(callout_lbl, "modulate:a", 0.0, 0.35)


func _intel(text: String, hold: float) -> void:
	intel_lbl.text = text
	if _intel_tw:
		_intel_tw.kill()
	intel_lbl.modulate.a = 1.0
	_intel_tw = create_tween()
	_intel_tw.tween_interval(hold)
	_intel_tw.tween_property(intel_lbl, "modulate:a", 0.0, 0.5)


func _on_serve_speed(side: int, kmh: int) -> void:
	if not in_match:
		return
	speed_lbl.text = "%s  %d km/h" % ["YOU" if side == game.human_side else str(game.names[side]), kmh]
	var c := Color(1.0, 1.0, 1.0)
	if kmh >= 150:
		c = Color(1.0, 0.55, 0.3)
	elif kmh >= 135:
		c = Color(1.0, 0.86, 0.3)
	speed_lbl.add_theme_color_override("font_color", c)
	if _speed_tw:
		_speed_tw.kill()
	speed_lbl.modulate.a = 1.0
	_speed_tw = create_tween()
	_speed_tw.tween_interval(2.2)
	_speed_tw.tween_property(speed_lbl, "modulate:a", 0.0, 0.4)


func _on_timing(grade: String) -> void:
	if not in_match:
		return
	var col := Color.WHITE
	match grade:
		"PERFECT":
			col = Color(0.45, 1.0, 0.45)
		"GOOD":
			col = Color(0.85, 1.0, 0.6)
		"EARLY", "LATE":
			col = Color(1.0, 0.8, 0.35)
		_:
			col = Color(1.0, 0.45, 0.4)
	timing_lbl.text = grade
	timing_lbl.add_theme_color_override("font_color", col)
	if _timing_tw:
		_timing_tw.kill()
	timing_lbl.modulate.a = 1.0
	_timing_tw = create_tween()
	_timing_tw.tween_interval(0.6)
	_timing_tw.tween_property(timing_lbl, "modulate:a", 0.0, 0.3)


func _on_match_finished(w: int) -> void:
	var won: bool = w == game.human_side
	Save.set_v("wins" if won else "losses", int(Save.get_v("wins" if won else "losses")) + 1)
	Sfx.play("win" if won else "lose", 0.9)
	_on_haptic(120 if won else 60)
	controls.active = false
	controls.queue_redraw()
	serve_lbl.visible = false
	result_title.text = "You won!" if won else "You lost"
	result_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3) if won else Color(1.0, 0.6, 0.55))
	var a: Dictionary = game.stats[0]
	var b: Dictionary = game.stats[1]
	var fs0: String = "%d%%" % int(100.0 * a["first_in"] / maxf(1.0, a["first"]))
	var fs1: String = "%d%%" % int(100.0 * b["first_in"] / maxf(1.0, b["first"]))
	# your playing style: this match blended into your profile
	var prof: Dictionary = Save.get_v("profile") if Save.get_v("profile") is Dictionary else {}
	if game.stats[0]["points"] + game.stats[1]["points"] >= 12:
		prof = Styles.blend(prof, game.style_features())
		Save.set_v("profile", prof)
	var style_line := ""
	if prof.has("style"):
		style_line = "\n\nYour style: %s%s" % [Styles.STYLES[prof["style"]]["name"], "  (changed!)" if prof.get("changed", false) else ""]
	result_body.text = "%s  vs %s\n\n            You   %s\nPoints     %3d   %3d\nAces       %3d   %3d\nWinners    %3d   %3d\nErrors     %3d   %3d\nDouble f.  %3d   %3d\n1st serve  %s   %s\nFastest    %3d   %3d km/h\n\nLongest rally: %d shots%s" % [
		game.score.sets_text(0), game.opponent["name"], str(game.names[1]).left(5), a["points"], b["points"], a["aces"], b["aces"], a["winners"], b["winners"],
		a["errors"], b["errors"], a["doubles"], b["doubles"], fs0, fs1, int(a.get("fastest", 0)), int(b.get("fastest", 0)), game.longest_rally, style_line]
	result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	await get_tree().create_timer(1.2).timeout
	if in_match:
		overlay.visible = true
		result_panel.visible = true


# ---------------------------------------------------------------- tutorial (first match only)

const TUT := [
	"Drag on the left side to run",
	"Your serve: tap HIT to toss, then tap again at the top",
	"Tap HIT as the ball reaches you.\nEarly = net, late = long",
	"Hold the stick left or right as you hit to aim",
]


func _tut_set(i: int) -> void:
	tut_step = i
	tut_time = 0.0
	if i < 0 or i >= TUT.size():
		tut_step = -1
		tut_panel.visible = false
		Save.set_v("tutorial_done", true)
		return
	tut_lbl.text = TUT[i]
	tut_panel.visible = true


func _tut_tick(dt: float) -> void:
	if tut_step < 0:
		return
	tut_time += dt
	match tut_step:
		0:
			if (game.joy.length() > 0.5 and tut_time > 1.0) or tut_time > 6.0:
				_tut_set(1 if game.score.server == game.human_side else 2)
		1:
			if game.score.server != game.human_side and tut_time > 1.0:
				_tut_set(2)
		2:
			if tut_hits >= 2 or tut_time > 25.0:
				_tut_set(3)
		3:
			if tut_time > 6.0:
				_tut_set(-1)


func _on_tutorial_event(id: String) -> void:
	match id:
		"served":
			if tut_step == 1:
				_tut_set(2)
		"hit":
			tut_hits += 1

