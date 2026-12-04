class_name TennisAI
extends RefCounted
## Computer opponent: reads the ball (with a reaction delay and error), runs to a
## contact point, picks a shot. Also drives the test bot and the movement assist.

const LEVELS := [
	{"name": "Easy", "skill": 0.32, "power": 21.0, "speed": 4.9, "reaction": 0.30, "err": 0.95, "net": 0.05, "lob": 0.12, "timing": 0.12, "serve_t": 0.085},
	{"name": "Normal", "skill": 0.55, "power": 24.5, "speed": 5.5, "reaction": 0.21, "err": 0.55, "net": 0.15, "lob": 0.2, "timing": 0.1, "serve_t": 0.07},
	{"name": "Hard", "skill": 0.74, "power": 28.0, "speed": 6.1, "reaction": 0.15, "err": 0.3, "net": 0.25, "lob": 0.3, "timing": 0.085, "serve_t": 0.06},
]

var p: TennisPlayer
var m: Node      # TennisMatch
var side := 1
var reaction := 0.2
var err := 0.5
var skill := 0.55
var net_rush := 0.15
var lob_pref := 0.3
var press_mode := false   # test bot: plays through the human press() interface
var timing_sd := 0.07
var serve_sd := 0.065
var _press_at := 0.12
var _aim := Vector2.ZERO

var react_t := 0.0
var has_plan := false
var target := Vector3.ZERO
var contact_fwd := 0.55
var will_play := true
var strike_t := 0.05     # seconds after the toss apex when this player strikes
var kind := "hit"
var rng := RandomNumberGenerator.new()


func _init(player: TennisPlayer, match_node: Node, level: Dictionary) -> void:
	p = player
	m = match_node
	side = player.side
	reaction = level["reaction"]
	err = level["err"]
	skill = level["skill"]
	net_rush = level["net"]
	lob_pref = level["lob"]
	timing_sd = level.get("timing", 0.07)
	serve_sd = level.get("serve_t", 0.065)
	rng.randomize()
	target = home()


func home() -> Vector3:
	var zs: float = 1.0 if side == 0 else -1.0
	return Vector3(0.0, 0.0, zs * (Court.HALF_LEN + 0.9))


func on_point_start() -> void:
	has_plan = false
	react_t = 0.0
	will_play = true
	target = p.position
	# serve strike height: the bot (press mode) strikes on the way down near the top
	strike_t = 0.05 + rng.randfn(0.0, serve_sd)


func on_ball_hit(by: int, contact: Vector3, landing: Vector3) -> void:
	has_plan = false
	if by == side:
		var zs: float = 1.0 if side == 0 else -1.0
		var depth: float = absf(contact.z)
		if depth < 8.0 and rng.randf() < net_rush * 3.0:
			target = Vector3(contact.x * 0.4, 0.0, zs * 5.2)
		else:
			var lx: float = 0.0 if landing == Vector3.INF else landing.x
			target = Vector3(clampf(lx * 0.25, -1.5, 1.5), 0.0, zs * (Court.HALF_LEN + 0.8))
	else:
		react_t = reaction * rng.randf_range(0.8, 1.25)


func incoming() -> bool:
	return m.ball.active and m.last_hitter >= 0 and m.last_hitter != side


## Movement intent as a unit-ish vector in world (x, z).
func move_intent(dt: float) -> Vector2:
	if incoming() and not has_plan:
		react_t -= dt
		if react_t <= 0.0:
			_plan()
	var to: Vector3 = target - p.position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 0.06:
		return Vector2.ZERO
	return Vector2(to.x, to.z) / dist * clampf(dist / 0.5, 0.0, 1.0)


func _plan() -> void:
	has_plan = true
	will_play = true
	var b: BallSim = m.ball.clone()
	var bcount: int = m.bounces
	var near_net: bool = absf(p.position.z) < 6.0
	var landing := Vector3.INF
	var best := Vector3.INF
	var rising := Vector3.INF
	var dt := 1.0 / 60.0
	for i in 260:
		for ev in b.step(dt):
			if ev["type"] == "net":
				will_play = false
				return
			if ev["type"] == "bounce":
				bcount += 1
				if landing == Vector3.INF:
					landing = ev["pos"]
		if bcount >= 2:
			break
		var mine: bool = (b.pos.z > 0.0) == (side == 0)
		if not mine:
			continue
		var depth: float = absf(b.pos.z)
		if bcount == 0 and near_net and not m.is_serve and b.pos.y < 2.6:
			if depth >= absf(p.position.z) - 0.4:
				best = b.pos
				break
		if bcount == 1:
			if rising == Vector3.INF and b.pos.y >= 0.35 and b.pos.y <= 1.9:
				rising = b.pos
			if b.vel.y < 0.0 and b.pos.y < 1.4:
				best = b.pos
				break
			if depth > Court.HALF_LEN + 3.5:
				break
	if best == Vector3.INF or absf(best.z) > Court.HALF_LEN + 3.5:
		best = rising
	if best == Vector3.INF:
		best = b.pos
	# let balls go that are heading out (good players judge it better)
	if landing != Vector3.INF and m.bounces == 0:
		var out: bool
		if m.is_serve:
			out = not Court.in_service_box(landing.x, landing.z, m.serve_box_x, 1.0 if side == 0 else -1.0)
		else:
			out = not Court.in_singles(landing.x, landing.z)
		var margin: float = maxf(absf(landing.x) - Court.HALF_W, absf(landing.z) - Court.HALF_LEN)
		if out and (margin > 0.6 or rng.randf() < 0.3 + 0.6 * skill):
			will_play = false
	contact_fwd = clampf(rng.randfn(0.6, 0.25), 0.15, 1.3)
	_press_at = 0.12 + rng.randfn(0.0, timing_sd)
	_aim = Vector2(0.0 if rng.randf() < 0.3 else rng.randf_range(-1.0, 1.0), 0.0)
	var lat: float = 0.55 if rng.randf() < 0.6 else -0.55
	var e: float = rng.randfn(0.0, err * 0.55)
	target = Vector3(best.x - lat + e, 0.0, best.z - p.fwd_sign * contact_fwd)
	var opp: TennisPlayer = m.players[1 - side]
	kind = "lob" if absf(opp.position.z) < 6.0 and rng.randf() < lob_pref else "hit"
	if not will_play:
		target = p.position


## Direct-hit AI: returns the shot kind to play now, or "".
func consider_hit(info: Dictionary) -> String:
	if not will_play or not has_plan:
		return ""
	if info["smash"]:
		return "hit"
	if info["fwd"] <= contact_fwd + 0.12 or info["fwd"] < 0.0:
		return kind
	return ""


## Press-mode bot: presses when the ball is its (noisy) swing time away.
func wants_press(tta: float) -> bool:
	if not will_play or not has_plan or tta == INF:
		return false
	return tta <= _press_at


func bot_aim() -> Vector2:
	return _aim


func sample_timing() -> float:
	return rng.randfn(0.0, timing_sd)


func sample_serve_timing() -> float:
	return rng.randfn(0.0, serve_sd)


## Chooses where to aim: attack the open court when comfortable, play safe under pressure.
func shot_target(shot_kind: String, volley: bool, pressure: float, depth: float) -> Vector2:
	var opp: TennisPlayer = m.players[1 - side]
	var opp_dir: float = -1.0 if side == 0 else 1.0
	var aggression: float = clampf(0.25 + 0.5 * skill - 0.5 * pressure + (0.35 if depth < 9.0 else 0.0), 0.05, 0.95)
	var away: float = -signf(opp.position.x) if absf(opp.position.x) > 0.6 else (1.0 if rng.randf() < 0.5 else -1.0)
	var tx: float
	if rng.randf() < aggression:
		tx = away * rng.randf_range(2.5, 3.5)
	else:
		tx = rng.randf_range(-1.6, 1.6)
	var tz: float = opp_dir * rng.randf_range(8.6, 10.4)
	if volley:
		tz = opp_dir * rng.randf_range(5.0, 8.5)
	if shot_kind == "lob":
		tz = opp_dir * rng.randf_range(9.0, 10.6)
	return Vector2(tx, tz)
