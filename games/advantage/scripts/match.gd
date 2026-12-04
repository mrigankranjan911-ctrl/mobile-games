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
signal timing_feedback(grade: String)
signal serve_speed(side: int, kmh: int)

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
var opponent: Dictionary = {}
var hst := {}            # your per-match tendencies (for your playing style)
var _pt_net := [false, false]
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
	var looks := [
		{"skin": Color(0.72, 0.52, 0.38), "hair": Color(0.07, 0.05, 0.04), "hair_style": "short", "shirt": Color(0.97, 0.97, 0.98),
			"shorts": Color(0.1, 0.16, 0.38), "shoes": Color(0.97, 0.97, 0.97), "trim": Color(0.95, 0.45, 0.1), "band": Color(0.95, 0.45, 0.1)},
		{"skin": Color(0.93, 0.77, 0.64), "hair": Color(0.5, 0.33, 0.16), "hair_style": "short", "shirt": Color(0.82, 0.16, 0.18),
			"shorts": Color(0.08, 0.08, 0.1), "shoes": Color(0.15, 0.15, 0.17), "trim": Color(0.15, 0.4, 0.85)},
	]
	for s in 2:
		var p := TennisPlayer.new()
		p.setup(s, looks[s], visual)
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
	_cam.fov = 55.0
	_cam.current = true
	add_child(_cam)


func setup(best_of: int, diff: int, surf: String, with_human: bool, opp: Dictionary = {}) -> void:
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
	if opp.is_empty():
		opp = Styles.OPPONENTS[rng.randi() % Styles.OPPONENTS.size()]
	opponent = opp
	names = ["You", opp["short"]]
	var cpu: Dictionary = TennisAI.LEVELS[diff]
	var sty: Dictionary = Styles.STYLES[opp["style"]]
	players[1].configure(cpu["skill"], cpu["power"] * sty["power"], cpu["speed"] * sty["speed"])
	players[1].serve_pow = sty["pow"]
	players[1].volley_mult = sty["volley"]
	ais[1] = TennisAI.new(players[1], self, cpu, opp["style"])
	hst = {"srv_pts": 0, "srv_won": 0, "ret_pts": 0, "ret_won": 0, "aces": 0, "sv_pts": 0, "net_pts": 0,
		"ret_winners": 0, "shots": 0, "angles": 0, "winners": 0, "errors": 0, "rally_sum": 0, "pts": 0, "fastest": 0}
	stats[0]["fastest"] = 0
	stats[1]["fastest"] = 0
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
func enable_press_bot(level: int, style := "baseliner", timing_override := -1.0) -> void:
	var lv: Dictionary = TennisAI.LEVELS[level].duplicate()
	if timing_override > 0.0:
		lv["timing"] = timing_override
		lv["serve_t"] = timing_override * 0.5
	ais[0] = TennisAI.new(players[0], self, lv, style)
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
			if ais[s] != null and not ais[s].press_mode:
				p.position = ais[s].return_spot(deuce, p.position)
		p.reset_swing()
	for a in ais:
		if a:
			a.on_point_start()
	if assist_ai:
		assist_ai.on_point_start()
	_pt_net = [false, false]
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
	p.serve_toss()
	sfx.emit("toss", 0.5, 1.0)


func _strike_serve(aim_x: float) -> void:
	var s: int = score.server
	var p: TennisPlayer = players[s]
	var ai: TennisAI = ais[s]
	var second: bool = faults == 1
	# timing against the top of the toss: the ideal strike is just after the apex
	var since_apex: float = -ball.vel.y / ball.g
	var err: float = 0.05 - since_apex          # positive = early (ball still rising)
	if ai != null and not ai.press_mode:
		err = ai.sample_serve_timing()
		aim_x = ai.serve_aim(second)
	# first serve: small sweet spot (pace and placement); second serve: much bigger
	# going for the lines shrinks the sweet spot: aces have to be earned
	var sweet: float = (0.01 + 0.045 * p.skill) * (2.4 if second else 1.0) * (1.0 - 0.45 * absf(clampf(aim_x, -1.0, 1.0)))
	var x: float = maxf(0.0, (absf(err) - sweet) / (0.06 if second else 0.035))
	var grade: String = _timing_grade(err, sweet)
	var opp_dir: float = -1.0 if s == 0 else 1.0
	serve_box_x = -signf(p.position.x)
	var tx: float = serve_box_x * 2.05 + clampf(aim_x, -1.0, 1.0) * (1.25 if second else 1.7)
	var tz: float = opp_dir * (Court.SERVICE - (1.3 if second else 0.65))
	var vmax: float = p.power * (1.05 if second else 1.36) * p.serve_pow
	var clr: float = 0.6 if second else 0.25
	var g: float = 13.0 if second else 9.81
	if grade == "PERFECT":
		vmax *= 1.05
	if x > 0.0:
		vmax *= 1.0 - 0.1 * minf(x, 1.0)
		if err > 0.0:
			clr -= x * 0.45
		else:
			tz += opp_dir * x * 1.3
			tx += signf(tx - serve_box_x * 2.05) * x * 0.7
	var resid: float = 0.1 + 0.18 * (1.0 - p.skill)
	tx += rng.randfn(0.0, resid)
	tz += rng.randfn(0.0, resid)
	ball.vel = Shot.solve(ball.pos, Vector3(tx, Court.BALL_R, tz), clr, vmax, g)
	ball.g = g
	last_hitter = s
	bounces = 0
	is_serve = true
	net_touched = false
	st = St.RALLY
	p.on_hit("serve", ball.pos)
	if not second:
		stats[s]["first"] += 1
	_after_contact(s, ball.pos, true)
	var spd: float = Vector2(ball.vel.x, ball.vel.z).length()
	var kmh: int = int(round(ball.vel.length() * 3.6))
	stats[s]["fastest"] = maxi(int(stats[s].get("fastest", 0)), kmh)
	if not demo:
		serve_speed.emit(s, kmh)
	var recv_ai: TennisAI = ais[1 - s]
	if recv_ai != null:
		var land: Vector3 = ball.predict_landing()
		if land != Vector3.INF:
			recv_ai.observe_serve(score.is_deuce_side(), land.x, spd)
	sfx.emit("hit", clampf(spd / 30.0, 0.5, 1.0) * (0.4 if demo else 1.0), rng.randf_range(0.95, 1.08))
	if s == human_side and not _bot_human():
		haptic.emit(25)
		timing_feedback.emit(grade)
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
		var tta: float = time_to_ideal(p)
		if p.start_swing(kind, _ball_on_forehand(p)):
			p.timing_err = tta - TennisPlayer.SWING_DELAY
			if not _bot_human():
				sfx.emit("swish", 0.35, rng.randf_range(0.9, 1.1))


## Seconds until the incoming ball reaches this player's ideal contact point (INF if it won't).
func time_to_ideal(p: TennisPlayer) -> float:
	if not ball.active or last_hitter == p.side or last_hitter < 0:
		return INF
	var b: BallSim = ball.clone()
	var t := 0.0
	var fwd0: float = (b.pos.z - p.position.z) * p.fwd_sign
	if fwd0 <= TennisPlayer.IDEAL_FWD:
		return (fwd0 - TennisPlayer.IDEAL_FWD) / maxf(4.0, -b.vel.z * p.fwd_sign)
	for i in 150:
		b.step(1.0 / 60.0)
		t += 1.0 / 60.0
		if (b.pos.z - p.position.z) * p.fwd_sign <= TennisPlayer.IDEAL_FWD:
			return t
	return INF


func _ball_on_forehand(p: TennisPlayer) -> bool:
	var target_x: float = ball.pos.x
	if ball.active and last_hitter != p.side:
		var b: BallSim = ball.clone()
		for i in 90:
			b.step(1.0 / 60.0)
			if (b.pos.z - p.position.z) * p.fwd_sign <= TennisPlayer.IDEAL_FWD:
				break
		target_x = b.pos.x
	var local_lat: float = (target_x - p.position.x) * (1.0 if p.side == 0 else -1.0)
	return local_lat >= -0.1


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
			if ais[srv2] != null and -ball.vel.y / ball.g >= ais[srv2].strike_t:
				if ais[srv2].press_mode:
					joy = Vector2(ais[srv2].serve_aim(faults == 1), 0.0)
					press("hit")
					joy = Vector2.ZERO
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
					# less help at the net: volleying should take real reactions
					intent = (intent + help * (0.25 if absf(players[s].position.z) < 6.5 else 0.5))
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
	if h >= 2.0 and h <= 3.3 and absf(lat) <= 1.1 and fwd >= -0.6 and fwd <= 1.2 and absf(p.position.z) < 9.0:
		return {"fwd": fwd, "lat": lat, "h": h, "smash": true}
	var reach_lat: float = 1.6 if (is_serve and bounces == 1) else 1.35
	if h >= 0.12 and h <= 2.25 and absf(lat) <= reach_lat and fwd >= -0.45 and fwd <= 1.5:
		return {"fwd": fwd, "lat": lat, "h": h, "smash": false}
	return {}


func _check_hits() -> void:
	for s in 2:
		if st != St.RALLY or not _can_hit(s):
			continue
		var p: TennisPlayer = players[s]
		var ai: TennisAI = ais[s]
		# visual anticipation: turn the shoulders as the ball approaches
		if p.anim_state == "idle" and (ai == null or ai.will_play):
			var approach: float = -ball.vel.z * p.fwd_sign
			var dist: float = (ball.pos.z - p.position.z) * p.fwd_sign
			if approach > 1.0 and dist / approach < 0.45:
				p.prepare(_ball_on_forehand(p), ai.kind if ai != null else "hit")
		# the test bot presses through the same interface as a human
		if s == human_side and ai != null and ai.press_mode and not p.window_open() and p.swing_t < 0.0:
			if ai.wants_press(time_to_ideal(p)):
				press(ai.kind)
		var info: Dictionary = _zone(p)
		if info.is_empty():
			continue
		if s == human_side:
			if p.window_open() and (p.swing_t >= TennisPlayer.SWING_DELAY or info["fwd"] <= TennisPlayer.IDEAL_FWD):
				_do_hit(s, p.swing_kind, info)
		elif ai != null:
			var k: String = ai.consider_hit(info)
			if k != "":
				p.start_swing(k, info["lat"] * (1.0 if s == 0 else -1.0) >= -0.1)
				_do_hit(s, k, info)


## Timing model: aim comes from the stick (or the AI's choice); timing decides whether it
## lands. Inside the sweet spot the ball goes where you aimed. Early drops it into the net,
## late sends it long (and wider). The sweet spot grows with skill, shrinks under pressure.
func _sweet_spot(p: TennisPlayer, info: Dictionary) -> float:
	var sw: float = 0.03 + 0.09 * p.skill
	if absf(info["lat"]) > 1.0:
		sw *= 0.75
	var spd_in: float = Vector2(ball.vel.x, ball.vel.z).length()
	if spd_in > 25.0:
		sw *= 0.85
	if info["h"] < 0.4:
		sw *= 0.85
	if Vector2(p.vel.x, p.vel.z).length() > p.max_speed * 0.7:
		sw *= 0.85
	if bounces == 0 and not info["smash"]:
		# volleys: less time, and a dipping ball at your feet is the hardest shot in tennis
		sw *= 0.8 * p.volley_mult
		if info["h"] < 0.6:
			sw *= 0.7
		if absf(p.position.z) > 4.5:
			sw *= 0.8
	if is_serve and bounces == 1:
		sw *= 0.9       # the return of a serve
	return sw


func _timing_grade(err: float, sweet: float) -> String:
	var a: float = absf(err)
	if a <= sweet * 0.4:
		return "PERFECT"
	if a <= sweet:
		return "GOOD"
	if a <= sweet + 0.06:
		return "EARLY" if err > 0.0 else "LATE"
	return "TOO EARLY" if err > 0.0 else "TOO LATE"


func _do_hit(s: int, kind: String, info: Dictionary) -> void:
	var p: TennisPlayer = players[s]
	var opp_dir: float = -1.0 if s == 0 else 1.0
	var h: float = info["h"]
	var volley: bool = bounces == 0
	var smash: bool = info["smash"] and kind == "hit"
	var ai: TennisAI = ais[s]
	var direct_ai: bool = ai != null and not ai.press_mode
	var sweet: float = _sweet_spot(p, info)
	# timing error in seconds: positive = early (swung before the ball arrived)
	var err: float = clampf(p.timing_err, -0.4, 0.4)
	if direct_ai:
		err = ai.sample_timing()
	var x: float = maxf(0.0, (absf(err) - sweet) / 0.07)
	var grade: String = _timing_grade(err, sweet)
	# aim
	var tx: float
	var tz: float
	var clr: float
	var vmax: float
	var g: float = 14.0
	var aim := Vector2.ZERO
	var ai_clr := -1.0
	var ai_g := -1.0
	if direct_ai:
		var t: Dictionary = ai.shot_target(kind, volley, 0.0, absf(ball.pos.z), is_serve)
		tx = t["tx"]
		tz = t["tz"]
		ai_clr = t.get("clr", -1.0)
		ai_g = t.get("g", -1.0)
	else:
		aim = joy if ai == null else ai.bot_aim()
		if absf(aim.x) > 0.2:
			tx = clampf(aim.x, -1.0, 1.0) * 3.5
		else:
			tx = -signf(ball.pos.x if absf(ball.pos.x) > 0.3 else 1.0) * 1.2
		tz = opp_dir * (9.9 - maxf(0.0, -aim.y) * 3.5)
	if smash:
		tz = opp_dir * 8.0
		vmax = p.power * 1.45
		clr = 0.15
		g = 9.81
	elif kind == "lob":
		tx = clampf(tx, -2.8, 2.8)
		tz = opp_dir * clampf(absf(tz), 9.0, 10.4)
		vmax = 16.0
		clr = 4.2 + rng.randf() * 1.0
		g = 9.81
	else:
		vmax = p.power * (0.85 if volley else 1.0)
		clr = 0.35 if volley else clampf(0.8 - (p.power - 20.0) * 0.03, 0.5, 0.8)
		if h < 0.45:
			clr += 0.25
		if direct_ai and absf(ball.pos.z) < 9.0 and not volley:
			vmax *= 1.1
	if ai_clr > 0.0:
		clr = ai_clr
	if ai_g > 0.0:
		g = ai_g
	if volley and not direct_ai:
		vmax = p.power * 0.8
	if grade == "PERFECT":
		vmax *= 1.08
	elif x > 0.0:
		vmax *= 1.0 - 0.1 * minf(x, 1.0)
	# timing consequences
	if x > 0.0:
		if err > 0.0:
			if kind == "lob":
				tz -= opp_dir * x * 3.0
			else:
				clr -= x * 0.6
		else:
			tz += opp_dir * x * 1.9
			tx += signf(tx) * x * 0.8
	var resid: float = 0.12 + 0.2 * (1.0 - p.skill)
	tx += rng.randfn(0.0, resid)
	tz += rng.randfn(0.0, resid)
	clr += rng.randfn(0.0, 0.05)
	if s == human_side and not hst.is_empty():
		hst["shots"] += 1
		if absf(tx) > 2.8 and absf(tz) < 8.0:
			hst["angles"] += 1
		var opp_ai: TennisAI = ais[1 - s]
		if opp_ai != null and not volley and absf(ball.pos.x) > 1.0:
			opp_ai.observe_rally_shot(signf(tx) != signf(ball.pos.x))
	if volley:
		_pt_net[s] = true
	ball.vel = Shot.solve(ball.pos, Vector3(tx, Court.BALL_R, tz), clr, vmax * 1.3, g)
	ball.g = g
	if debug:
		debug_shots.append({"side": s, "kind": kind, "err": err, "sweet": sweet, "grade": grade, "res": "?", "spd": Vector2(ball.vel.x, ball.vel.z).length()})
	last_hitter = s
	bounces = 0
	is_serve = false
	net_touched = false
	rally_len += 1
	p.on_hit("smash" if smash else kind, ball.pos)
	_after_contact(s, ball.pos, false)
	var spd: float = Vector2(ball.vel.x, ball.vel.z).length()
	var quiet: bool = demo
	sfx.emit("smash" if smash else "hit", clampf(spd / 28.0, 0.35, 1.0) * (0.4 if quiet else 1.0), rng.randf_range(0.92, 1.1))
	if smash:
		_shake = 0.35
	if s == human_side and not _bot_human():
		haptic.emit(40 if smash else (25 if grade == "PERFECT" else 15))
		timing_feedback.emit(grade)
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
	_track_point(w, reason)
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


func _track_point(w: int, reason: String) -> void:
	var srv: int = score.server
	stats[srv]["srv_pts"] = int(stats[srv].get("srv_pts", 0)) + 1
	if w == srv:
		stats[srv]["srv_won"] = int(stats[srv].get("srv_won", 0)) + 1
	var opp_ai: TennisAI = ais[1]
	if opp_ai != null and human_side == 0:
		opp_ai.observe_point(_pt_net[0], reason == "ACE" and w == 0)
	if hst.is_empty() or human_side < 0:
		return
	var h: int = human_side
	hst["pts"] += 1
	hst["rally_sum"] += rally_len
	if _pt_net[h]:
		hst["net_pts"] += 1
	if srv == h:
		hst["srv_pts"] += 1
		if w == h:
			hst["srv_won"] += 1
		if reason == "ACE" and w == h:
			hst["aces"] += 1
		if _pt_net[h]:
			hst["sv_pts"] += 1
	else:
		hst["ret_pts"] += 1
		if w == h:
			hst["ret_won"] += 1
			if reason == "WINNER" and rally_len <= 1:
				hst["ret_winners"] += 1
	if w == h and (reason == "WINNER" or reason == "ACE"):
		hst["winners"] += 1
	if w != h and reason in ["OUT", "NET", "ERROR", "DOUBLE FAULT"]:
		hst["errors"] += 1


## Your playing tendencies in this match, for the style profile.
func style_features() -> Dictionary:
	var f := {}
	var sp: float = maxf(1.0, hst.get("srv_pts", 0))
	var rp: float = maxf(1.0, hst.get("ret_pts", 0))
	var pts: float = maxf(1.0, hst.get("pts", 0))
	f["ace_rate"] = hst.get("aces", 0) / sp
	f["serve_win"] = hst.get("srv_won", 0) / sp
	f["sv_rate"] = hst.get("sv_pts", 0) / sp
	f["net_rate"] = hst.get("net_pts", 0) / pts
	f["ret_win_rate"] = hst.get("ret_winners", 0) / rp
	f["return_win"] = hst.get("ret_won", 0) / rp
	f["rally_avg"] = hst.get("rally_sum", 0) / pts
	f["win_err"] = hst.get("winners", 0) / maxf(1.0, hst.get("errors", 0))
	f["angle_rate"] = hst.get("angles", 0) / maxf(1.0, hst.get("shots", 0))
	return f


## Simulates points until the current game / set / match ends, using how each player
## has actually been doing on serve in this match (blended with a prior).
func skip(unit: String) -> String:
	if st == St.MATCH_OVER or score == null:
		return ""
	ball.active = false
	var prior := [0.62, 0.55 + 0.06 * difficulty]   # chance the server wins a point
	var names_won := [0, 0]
	var guard := 0
	while guard < 2000:
		guard += 1
		var srv: int = score.server
		var sp: float = float(stats[srv].get("srv_pts", 0))
		var sw: float = float(stats[srv].get("srv_won", 0))
		var p_srv: float = clampf((sw + prior[srv] * 10.0) / (sp + 10.0), 0.3, 0.85)
		var w: int = srv if rng.randf() < p_srv else 1 - srv
		stats[srv]["srv_pts"] = int(stats[srv].get("srv_pts", 0)) + 1
		if w == srv:
			stats[srv]["srv_won"] = int(stats[srv].get("srv_won", 0)) + 1
		stats[w]["points"] += 1
		var res: Dictionary = score.point_won(w)
		if res["game"]:
			names_won[w] += 1
		if res["match"]:
			break
		if unit == "game" and res["game"]:
			break
		if unit == "set" and res["set"]:
			break
	score_changed.emit()
	faults = 0
	if score.winner >= 0:
		st = St.MATCH_OVER
		match_finished.emit(score.winner)
		return "match"
	start_point()
	if unit == "game":
		return "Game: " + ("you" if names_won[0] > 0 else str(names[1]))
	return "Games won: you %d, %s %d" % [names_won[0], names[1], names_won[1]]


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
	var want := Vector3(px * 0.35, 10.2, 22.5 + maxf(pz - Court.HALF_LEN, 0.0) * 0.6)
	_cam.position = _cam.position.lerp(want, clampf(dt * 3.0, 0.0, 1.0)) if _cam.position != Vector3.ZERO else want
	_shake = move_toward(_shake, 0.0, dt * 1.2)
	var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * _shake * 0.3
	_cam.look_at_from_position(_cam.position + off, Vector3(px * 0.25, 0.0, 3.4), Vector3.UP)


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
