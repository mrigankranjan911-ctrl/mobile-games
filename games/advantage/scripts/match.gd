class_name TennisMatch
extends Node3D
## One tennis match: serve, rally rules, hitting, scoring, camera and effects.
## Side 0 is the near player (bottom of the screen), side 1 the far player.

signal score_changed
signal callout(text: String, kind: String)
signal sfx(name: String, vol: float, pitch: float)
signal haptic(ms: int)
signal match_finished(winner: int)
signal serve_turn(human_serving: bool)
signal tutorial_event(id: String)

enum St { IDLE, SERVE_READY, TOSS, RALLY, POINT_OVER, MATCH_OVER }

const HUMAN_LEVEL := {"skill": 0.62, "power": 26.0, "speed": 6.2}

var st: int = St.IDLE
var score: MatchScore
var ball := BallSim.new()
var players: Array = []
var ais: Array = [null, null]
var assist_ai: TennisAI
var human_side := 0
var demo := false
var visual := true
var surface := "hard"
var difficulty := 1
var names: Array = ["You", "CPU"]
var assist := true

var joy := Vector2.ZERO
var last_hitter := -1
var bounces := 0
var is_serve := false
var serve_box_x := 1.0
var faults := 0
var pending := ""
var timer := 0.0
var rally_len := 0
var net_touched := false
var point_winner := -1
var stats: Array = []
var longest_rally := 0
var match_time := 0.0
var rng := RandomNumberGenerator.new()
var debug_shots: Array = []   # filled only when debug is on (tests)
var debug := false

# visuals
var _stadium: Node3D
var _ball_mi: MeshInstance3D
var _shadow_mi: MeshInstance3D
var _marker: MeshInstance3D
var _trail: Array = []
var _trail_pos: Array = []
var _cam: Camera3D
var _shake := 0.0
var _ball_squash := 0.0
var _marker_t := 0.0


func init_nodes(with_visuals: bool) -> void:
	visual = with_visuals
	rng.randomize()
	for s in 2:
		var p := TennisPlayer.new()
		if s == 0:
			p.setup(0, Color(0.95, 0.95, 0.97), Color(0.12, 0.2, 0.45), Color(0.72, 0.52, 0.38), Color(0.1, 0.08, 0.07), visual)
		else:
			p.setup(1, Color(0.85, 0.18, 0.18), Color(0.1, 0.1, 0.12), Color(0.93, 0.76, 0.62), Color(0.55, 0.38, 0.18), visual)
		add_child(p)
		players.append(p)
	if visual:
		_build_visuals()


func _build_visuals() -> void:
	_ball_mi = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.075
	sm.height = 0.15
	sm.radial_segments = 16
	sm.rings = 8
	_ball_mi.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.86, 1.0, 0.18)
	bm.emission_enabled = true
	bm.emission = Color(0.55, 0.7, 0.05)
	bm.emission_energy_multiplier = 0.6
	_ball_mi.material_override = bm
	add_child(_ball_mi)
	for i in 5:
		var tmi := MeshInstance3D.new()
		var tsm := SphereMesh.new()
		tsm.radius = 0.06 - i * 0.008
		tsm.height = tsm.radius * 2.0
		tsm.radial_segments = 8
		tsm.rings = 4
		tmi.mesh = tsm
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.albedo_color = Color(0.9, 1.0, 0.4, 0.35 - i * 0.06)
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmi.material_override = tm
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tmi)
		_trail.append(tmi)
	_ball_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_mi = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.08
	cyl.height = 0.002
	_shadow_mi.mesh = cyl
	var shm := StandardMaterial3D.new()
	shm.albedo_color = Color(0, 0, 0, 0.45)
	shm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mi.material_override = shm
	_shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_mi)
	_marker = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.22
	tor.outer_radius = 0.3
	_marker.mesh = tor
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.95, 0.3, 0.6)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker.material_override = mm
	_marker.scale = Vector3(1, 0.05, 1)
	_marker.visible = false
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marker)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.current = true
	add_child(_cam)


func setup(best_of: int, diff: int, surf: String, with_human: bool) -> void:
	surface = surf
	difficulty = diff
	demo = not with_human
	human_side = 0 if with_human else -1
	var sp: Dictionary = Court.SURFACES[surf]
	ball.e = sp["e"]
	ball.f = sp["f"]
	if visual:
		if _stadium:
			_stadium.queue_free()
		_stadium = CourtBuilder.build(surf)
		add_child(_stadium)
	score = MatchScore.new(best_of, rng.randi() % 2)
	stats = [_blank_stats(), _blank_stats()]
	longest_rally = 0
	match_time = 0.0
	faults = 0
	var cpu: Dictionary = TennisAI.LEVELS[diff]
	players[1].configure(cpu["skill"], cpu["power"], cpu["speed"])
	ais[1] = TennisAI.new(players[1], self, cpu)
	if with_human:
		players[0].configure(HUMAN_LEVEL["skill"], HUMAN_LEVEL["power"], HUMAN_LEVEL["speed"])
		ais[0] = null
		assist_ai = TennisAI.new(players[0], self, {"skill": 0.9, "reaction": 0.12, "err": 0.0, "net": 0.0, "lob": 0.0})
	else:
		var lv: Dictionary = TennisAI.LEVELS[1]
		players[0].configure(lv["skill"], lv["power"], lv["speed"])
		ais[0] = TennisAI.new(players[0], self, lv)
		assist_ai = null
	start_point()
	score_changed.emit()


## Test bot: the near player is controlled through the same button interface as a human.
func enable_press_bot(level: int) -> void:
	var lv: Dictionary = TennisAI.LEVELS[level]
	ais[0] = TennisAI.new(players[0], self, lv)
	ais[0].press_mode = true
	human_side = 0


func _blank_stats() -> Dictionary:
	return {"points": 0, "aces": 0, "doubles": 0, "winners": 0, "errors": 0, "first_in": 0, "first": 0}


# ---------------------------------------------------------------- serving

func start_point() -> void:
	st = St.SERVE_READY
	ball.active = false
	last_hitter = -1
	bounces = 0
	is_serve = false
	net_touched = false
	rally_len = 0
	point_winner = -1
	pending = ""
	var srv: int = score.server
	var deuce: bool = score.is_deuce_side()
	for s in 2:
		var p: TennisPlayer = players[s]
		var zs: float = 1.0 if s == 0 else -1.0
		var right: float = 1.0 if s == 0 else -1.0
		var sx: float = right if deuce else -right
		if s == srv:
			p.position = Vector3(sx * 0.9, 0, zs * (Court.HALF_LEN + 0.3))
		else:
			p.position = Vector3(sx * 2.4, 0, zs * (Court.HALF_LEN + 0.7))
		p.reset_swing()
	for a in ais:
		if a:
			a.on_point_start()
	if assist_ai:
		assist_ai.on_point_start()
	_hold_ball()
	timer = rng.randf_range(0.8, 1.2)
	serve_turn.emit(srv == human_side and not _bot_human())
	if _marker:
		_marker.visible = false
	if not demo:
		for s in 2:
			if score.match_point_for(s):
				callout.emit("MATCH POINT", "drama")
				return
		for s in 2:
			if score.set_point_for(s):
				callout.emit("SET POINT", "drama")
				return
		if not score.tiebreak and score.game_point_for(1 - srv):
			callout.emit("BREAK POINT", "drama")


func _bot_human() -> bool:
	return ais[0] != null and ais[0].press_mode


func _hold_ball() -> void:
	var p: TennisPlayer = players[score.server]
	ball.pos = p.position + Vector3(-0.3 * (1.0 if p.side == 0 else -1.0), 1.0, 0.0)
	ball.vel = Vector3.ZERO


func _toss() -> void:
	var p: TennisPlayer = players[score.server]
	ball.pos = p.position + Vector3(0.0, 1.5, 0.3 * p.fwd_sign)
	ball.vel = Vector3(0.0, 5.6, 0.0)
	ball.g = 9.81
	ball.active = true
	st = St.TOSS
	sfx.emit("toss", 0.5, 1.0)


func _strike_serve(aim_x: float) -> void:
	var s: int = score.server
	var p: TennisPlayer = players[s]
	var h: float = ball.pos.y
	var q: float = clampf(1.0 - absf(h - 2.9) / 1.0, 0.0, 1.0)
	var opp_dir: float = -1.0 if s == 0 else 1.0
	serve_box_x = -signf(p.position.x)
	var second: bool = faults == 1
	var tx: float = serve_box_x * 2.05 + clampf(aim_x, -1.0, 1.0) * 1.7
	var tz: float = opp_dir * (Court.SERVICE - 0.95)
	var sigma: float = (0.8 + 0.7 * (1.0 - p.skill)) * (1.6 - 0.6 * q)
	var vmax: float = p.power * 1.45 * (0.75 + 0.25 * q)
	var clr: float = 0.15 + 0.2 * (1.0 - q)
	var g: float = 9.81
	if second:
		sigma *= 0.6
		vmax = p.power * 1.05
		clr = 0.6
		g = 13.0
		tx = serve_box_x * 2.0 + clampf(aim_x, -1.0, 1.0) * 1.3
		tz = opp_dir * (Court.SERVICE - 1.4)
	tx += rng.randfn(0.0, sigma)
	tz += rng.randfn(0.0, sigma * 0.9)
	ball.vel = Shot.solve(ball.pos, Vector3(tx, Court.BALL_R, tz), clr, vmax, g)
	ball.g = g
	last_hitter = s
	bounces = 0
	is_serve = true
	net_touched = false
	st = St.RALLY
	p.start_swing("serve")
	p.on_hit("serve")
	if not second:
		stats[s]["first"] += 1
	_after_contact(s, ball.pos, true)
	var spd: float = Vector2(ball.vel.x, ball.vel.z).length()
	sfx.emit("hit", clampf(spd / 30.0, 0.5, 1.0), rng.randf_range(0.95, 1.08))
	if s == human_side and not _bot_human():
		haptic.emit(25)
		tutorial_event.emit("served")


# ---------------------------------------------------------------- input

func press(kind: String) -> void:
	if human_side < 0 or demo:
		return
	var p: TennisPlayer = players[human_side]
	if score.server == human_side:
		if st == St.SERVE_READY:
			_toss()
			return
		if st == St.TOSS:
			if ball.pos.y > 1.6:
				_strike_serve(joy.x)
			return
	if st == St.RALLY or st == St.SERVE_READY or st == St.TOSS:
		if p.start_swing(kind):
			if not _bot_human():
				sfx.emit("swish", 0.35, rng.randf_range(0.9, 1.1))


# ---------------------------------------------------------------- simulation

func _physics_process(dt: float) -> void:
	if st != St.IDLE:
		step(dt)


func step(dt: float) -> void:
	match_time += dt
	match st:
		St.SERVE_READY:
			_hold_ball()
			var srv: int = score.server
			if ais[srv] != null:
				timer -= dt
				if timer <= 0.0:
					if ais[srv].press_mode:
						press("hit")
					else:
						_toss()
		St.TOSS:
			ball.step(dt)
			var srv2: int = score.server
			if ais[srv2] != null and ball.vel.y < 0.0 and ball.pos.y <= ais[srv2].strike_h:
				if ais[srv2].press_mode:
					press("hit")
				else:
					var aim: float = rng.randf_range(-1.0, 1.0)
					_strike_serve(aim)
			elif ball.pos.y < 1.2 and ball.vel.y < 0.0:
				st = St.SERVE_READY
				ball.active = false
				timer = 0.5
		St.RALLY, St.POINT_OVER:
			_rally_step(dt)
		St.MATCH_OVER:
			ball.step(dt)
	_move_players(dt)
	for p in players:
		p.update_anim(dt)
	if visual:
		_update_visuals(dt)


func _move_players(dt: float) -> void:
	for s in 2:
		var p: TennisPlayer = players[s]
		if st != St.RALLY and st != St.POINT_OVER:
			p.vel = Vector3.ZERO
			continue
		var intent := Vector2.ZERO
		if ais[s] != null:
			intent = ais[s].move_intent(dt)
		elif s == human_side:
			intent = joy
			if assist and assist_ai and st == St.RALLY:
				var help: Vector2 = assist_ai.move_intent(dt)
				if assist_ai.incoming():
					intent = (intent + help * 0.5)
					if intent.length() > 1.0:
						intent = intent.normalized()
		if st == St.POINT_OVER:
			intent *= 0.4
		p.move_dir(intent, dt)


func _rally_step(dt: float) -> void:
	for ev in ball.step(dt):
		_on_ball_event(ev)
	if ball.active and (absf(ball.pos.z) > 30.0 or absf(ball.pos.x) > 22.0):
		ball.active = false
		if st == St.RALLY:
			if bounces >= 1:
				_end_point(last_hitter, "ACE" if is_serve else "WINNER")
			elif is_serve:
				_fault("FAULT")
			else:
				_end_point(1 - last_hitter, "OUT")
	if st == St.RALLY:
		_check_hits()
		# safety: a ball that dies without a decision (e.g. rolled to a stop)
		if ball.active and ball.vel.length() < 0.2 and ball.pos.y <= Court.BALL_R + 0.01:
			_end_point(1 - last_hitter if bounces == 0 else last_hitter, "ERROR")
	if st == St.POINT_OVER:
		timer -= dt
		if timer <= 0.0:
			_after_point()


func _can_hit(s: int) -> bool:
	if not ball.active or last_hitter < 0 or last_hitter == s or net_touched:
		return false
	if (ball.pos.z > 0.0) != (s == 0):
		return false
	if bounces > 1:
		return false
	if is_serve and bounces == 0:
		return false
	return true


func _zone(p: TennisPlayer) -> Dictionary:
	var rel: Vector3 = ball.pos - p.position
	var fwd: float = rel.z * p.fwd_sign
	var lat: float = rel.x
	var h: float = ball.pos.y
	if ball.vel.z * p.fwd_sign > 0.5:
		return {}
	if h >= 1.9 and h <= 3.4 and absf(lat) <= 1.3 and fwd >= -0.9 and fwd <= 1.4 and absf(p.position.z) < 9.0:
		return {"fwd": fwd, "lat": lat, "h": h, "smash": true}
	if h >= 0.06 and h <= 2.3 and absf(lat) <= 1.6 and fwd >= -0.7 and fwd <= 1.9:
		return {"fwd": fwd, "lat": lat, "h": h, "smash": false}
	return {}


func _check_hits() -> void:
	for s in 2:
		if st != St.RALLY or not _can_hit(s):
			continue
		var p: TennisPlayer = players[s]
		var info: Dictionary = _zone(p)
		if info.is_empty():
			continue
		var ai: TennisAI = ais[s]
		if s == human_side:
			if ai != null and ai.press_mode and not p.window_open() and ai.wants_press(info):
				press(ai.kind if not info["smash"] else "hit")
			if p.window_open():
				_do_hit(s, p.swing_kind, info)
		elif ai != null:
			var k: String = ai.consider_hit(info)
			if k != "":
				p.start_swing(k)
				_do_hit(s, k, info)


func _do_hit(s: int, kind: String, info: Dictionary) -> void:
	var p: TennisPlayer = players[s]
	var opp_dir: float = -1.0 if s == 0 else 1.0
	var fwd: float = info["fwd"]
	var h: float = info["h"]
	var volley: bool = bounces == 0
	var smash: bool = info["smash"] and kind == "hit"
	var ai: TennisAI = ais[s]
	var direct_ai: bool = ai != null and not ai.press_mode
	var e: float = clampf((fwd - 0.55) / 1.1, -1.0, 1.0)
	var xs: float = signf(ball.pos.x)
	if absf(ball.pos.x) < 0.7:
		xs = signf(info["lat"]) if info["lat"] != 0.0 else 1.0
	var cross: float = -xs
	# pressure: pace of the incoming ball, being stretched, bad timing, hitting on the run, awkward height
	var spd_in: float = Vector2(ball.vel.x, ball.vel.z).length()
	var press: float = 0.7 * clampf((spd_in - 12.0) / 16.0, 0.0, 1.0)
	press += 0.8 * clampf((absf(info["lat"]) - 0.95) / 0.65, 0.0, 1.0)
	press += 0.5 * clampf(absf(fwd - 0.55) - 0.45, 0.0, 1.0)
	press += 0.4 * clampf(Vector2(p.vel.x, p.vel.z).length() / p.max_speed - 0.4, 0.0, 1.0)
	if h < 0.45:
		press += 0.4
	elif h > 1.8 and not info["smash"]:
		press += 0.25
	var base: float = 0.45 + 0.85 * (1.0 - p.skill)
	var tx: float
	var tz: float
	var clr: float
	var vmax: float
	var g: float
	var mag: float = 3.4
	if smash:
		mag = 3.0
		tz = opp_dir * 8.0
		vmax = p.power * 1.45
		clr = 0.1
		g = 9.81
		press *= 0.5
	elif kind == "lob":
		mag = 2.2
		tz = opp_dir * 10.0
		vmax = 16.0
		clr = 4.0 + rng.randf() * 1.3
		g = 9.81
	else:
		tz = opp_dir * (7.2 if volley else 9.9)
		vmax = p.power * (1.0 + 0.12 * e) * (0.85 if volley else 1.0)
		clr = clampf(0.85 - (p.power - 20.0) * 0.035, 0.45, 0.9) + 0.15 * absf(e)
		if volley:
			clr = 0.35
		g = 14.0
		if h < 0.45:
			clr += 0.3
		elif h > 1.5 and not volley:
			vmax *= 1.08
	if e >= 0.0:
		tx = cross * mag * e
	else:
		tx = -cross * mag * (-e)
	var risk: float = absf(e)
	if direct_ai:
		var t: Vector2 = ai.shot_target(kind, volley, press, absf(ball.pos.z))
		tx = t.x
		if not smash:
			tz = t.y
		risk = clampf(absf(tx) / 3.4, 0.0, 1.0)
		if absf(ball.pos.z) < 9.0 and not volley and kind == "hit":
			vmax *= 1.1
	elif s == human_side and ai == null:
		tx += joy.x * 1.3
	var sigma: float = base * (1.0 + 0.5 * risk) * (1.0 + press)
	if kind == "lob":
		sigma *= 1.1
	vmax *= 1.0 - 0.25 * clampf(press, 0.0, 1.0)
	tx += rng.randfn(0.0, sigma)
	tz += rng.randfn(0.0, sigma)
	clr += rng.randfn(0.0, sigma * 0.4) - 0.05 * press
	# clearance decides the trajectory; power only caps the pace
	ball.vel = Shot.solve(ball.pos, Vector3(tx, Court.BALL_R, tz), clr, vmax * 1.3, g)
	ball.g = g
	if debug:
		debug_shots.append({"side": s, "kind": kind, "press": press, "sigma": sigma, "risk": risk, "res": "?", "spd": Vector2(ball.vel.x, ball.vel.z).length()})
	last_hitter = s
	bounces = 0
	is_serve = false
	net_touched = false
	rally_len += 1
	p.on_hit("smash" if smash else kind)
	_after_contact(s, ball.pos, false)
	var spd: float = Vector2(ball.vel.x, ball.vel.z).length()
	var quiet: bool = demo
	sfx.emit("smash" if smash else "hit", clampf(spd / 28.0, 0.35, 1.0) * (0.4 if quiet else 1.0), rng.randf_range(0.92, 1.1))
	if smash:
		_shake = 0.35
	if s == human_side and not _bot_human():
		haptic.emit(40 if smash else 18)
		tutorial_event.emit("hit")
		if kind == "lob":
			tutorial_event.emit("lob")


func _after_contact(s: int, contact: Vector3, serve: bool) -> void:
	var landing: Vector3 = ball.predict_landing()
	for a in ais:
		if a:
			a.on_ball_hit(s, contact, landing)
	if assist_ai:
		assist_ai.on_ball_hit(s, contact, landing)
	if visual:
		_spawn_spark(contact)
		if s != human_side and human_side >= 0 and landing != Vector3.INF:
			_marker.position = Vector3(landing.x, 0.015, landing.z)
			_marker.visible = true
			_marker_t = 0.0
		else:
			_marker.visible = false


func _on_ball_event(ev: Dictionary) -> void:
	var t: String = ev["type"]
	var pos: Vector3 = ev["pos"]
	if t == "net":
		if debug and not debug_shots.is_empty() and debug_shots[-1]["res"] == "?" and not is_serve:
			debug_shots[-1]["res"] = "net"
		net_touched = true
		sfx.emit("net", 0.8, 1.0)
		if st == St.RALLY:
			if is_serve:
				_fault("NET")
			else:
				_end_point(1 - last_hitter, "NET")
		return
	var impact: float = ev["impact"]
	if impact > 1.0:
		sfx.emit("bounce", clampf(impact / 8.0, 0.2, 0.9) * (0.4 if demo else 1.0), rng.randf_range(0.9, 1.1))
		if visual:
			_ball_squash = 1.0
			_spawn_dust(pos)
	if visual and _marker.visible and bounces == 0:
		_marker.visible = false
	if st != St.RALLY:
		return
	var bside: int = 0 if pos.z > 0.0 else 1
	if bounces == 0:
		if bside == last_hitter:
			_end_point(1 - last_hitter, "NET" if net_touched else "ERROR")
			return
		if is_serve:
			var rz: float = -1.0 if last_hitter == 0 else 1.0
			if not Court.in_service_box(pos.x, pos.z, serve_box_x, rz):
				_fault("FAULT")
				return
			if faults == 0:
				stats[last_hitter]["first_in"] += 1
		elif not Court.in_singles(pos.x, pos.z):
			if debug and not debug_shots.is_empty():
				debug_shots[-1]["res"] = "wide" if absf(pos.x) > Court.HALF_W else "long"
			_end_point(1 - last_hitter, "OUT")
			return
		if debug and not debug_shots.is_empty() and not is_serve:
			debug_shots[-1]["res"] = "in"
		bounces = 1
	elif bounces == 1:
		bounces = 2
		_end_point(last_hitter, "ACE" if is_serve else "WINNER")


func _fault(reason: String) -> void:
	st = St.POINT_OVER
	if faults == 0:
		faults = 1
		pending = "fault"
		timer = 1.1
		if not demo:
			callout.emit("FAULT" if reason != "NET" else "NET — FAULT", "fault")
	else:
		faults = 0
		stats[score.server]["doubles"] += 1
		_end_point(1 - score.server, "DOUBLE FAULT")


func _end_point(w: int, reason: String) -> void:
	st = St.POINT_OVER
	pending = "point"
	point_winner = w
	faults = 0
	timer = 1.6
	longest_rally = maxi(longest_rally, rally_len)
	stats[w]["points"] += 1
	match reason:
		"ACE":
			stats[w]["aces"] += 1
		"WINNER":
			stats[w]["winners"] += 1
		"OUT", "NET", "ERROR":
			stats[1 - w]["errors"] += 1
	if demo:
		return
	var txt: String = reason
	match reason:
		"ACE":
			txt = "ACE!"
		"WINNER":
			txt = "WINNER!"
		"ERROR":
			txt = "MISSED"
	callout.emit(txt, "good" if w == human_side else "bad")
	var vol: float = clampf(0.4 + rally_len * 0.08, 0.4, 1.0)
	sfx.emit("applause", vol, 1.0)
	if w == human_side:
		haptic.emit(30)


func _after_point() -> void:
	if pending == "fault":
		start_point()
		return
	var w: int = point_winner
	var res: Dictionary = score.point_won(w)
	score_changed.emit()
	if res["match"]:
		st = St.MATCH_OVER
		if demo:
			setup(score.best_of, difficulty, surface, false)
			return
		sfx.emit("applause", 1.0, 0.9)
		match_finished.emit(w)
		return
	if not demo:
		if res["set"]:
			callout.emit("SET — " + str(names[w]).to_upper(), "big")
		elif res["game"]:
			callout.emit(("BREAK! " if res["break"] else "") + "GAME — " + str(names[w]).to_upper(), "big")
		else:
			callout.emit(score.call_text(names), "call")
		if res["tiebreak_start"]:
			callout.emit("TIEBREAK", "drama")
	start_point()


# ---------------------------------------------------------------- visuals

func _update_visuals(dt: float) -> void:
	_ball_mi.visible = ball.active or st == St.SERVE_READY
	_ball_mi.position = ball.pos
	_ball_squash = move_toward(_ball_squash, 0.0, dt * 8.0)
	_ball_mi.scale = Vector3(1.0 + _ball_squash * 0.35, 1.0 - _ball_squash * 0.4, 1.0 + _ball_squash * 0.35)
	_shadow_mi.visible = _ball_mi.visible
	_shadow_mi.position = Vector3(ball.pos.x, 0.014, ball.pos.z)
	var sh: float = clampf(1.0 - ball.pos.y / 6.0, 0.35, 1.0)
	_shadow_mi.scale = Vector3(sh, 1, sh)
	_trail_pos.push_front(ball.pos)
	if _trail_pos.size() > 12:
		_trail_pos.pop_back()
	var moving: bool = ball.active and ball.vel.length() > 8.0
	for i in _trail.size():
		var idx: int = (i + 1) * 2
		var tmi: MeshInstance3D = _trail[i]
		tmi.visible = moving and idx < _trail_pos.size()
		if tmi.visible:
			tmi.position = _trail_pos[idx]
	if _marker.visible:
		_marker_t += dt
		var k: float = 1.0 + 0.12 * sin(_marker_t * 12.0)
		_marker.scale = Vector3(k, 0.05, k)
	# camera: broadcast view from behind the near baseline, gently following the player
	var px: float = 0.0
	var pz: float = Court.HALF_LEN
	if human_side >= 0:
		px = players[human_side].position.x
		pz = players[human_side].position.z
	var want := Vector3(px * 0.3, 10.8, 24.5 + maxf(pz - Court.HALF_LEN, 0.0) * 0.6)
	_cam.position = _cam.position.lerp(want, clampf(dt * 3.0, 0.0, 1.0)) if _cam.position != Vector3.ZERO else want
	_shake = move_toward(_shake, 0.0, dt * 1.2)
	var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * _shake * 0.3
	_cam.look_at_from_position(_cam.position + off, Vector3(px * 0.2, 0.0, 1.2), Vector3.UP)


func _spawn_dust(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var qm := SphereMesh.new()
	qm.radius = 0.04
	qm.height = 0.08
	qm.radial_segments = 6
	qm.rings = 3
	var mat := StandardMaterial3D.new()
	var dc: Color = Court.SURFACES[surface]["dust"]
	mat.albedo_color = Color(dc.r, dc.g, dc.b, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	p.mesh = qm
	p.position = Vector3(pos.x, 0.03, pos.z)
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _spawn_spark(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 12
	p.lifetime = 0.25
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3.ZERO
	var qm := SphereMesh.new()
	qm.radius = 0.03
	qm.height = 0.06
	qm.radial_segments = 6
	qm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 0.7)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	p.mesh = qm
	p.position = pos
	add_child(p)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)
