class_name TennisAI
extends RefCounted
## Computer opponent: reads the ball (with a reaction delay and error), runs to a
## contact point and picks a shot according to its playing style. It also scouts
## you during the match (serve direction, net rushing, favourite rally direction)
## and adjusts. The same class drives the test bot and the movement assist.

const LEVELS := [
	{"name": "Easy", "skill": 0.32, "power": 21.0, "speed": 4.9, "reaction": 0.30, "err": 0.95, "timing": 0.12, "serve_t": 0.085, "iq": 0.35},
	{"name": "Normal", "skill": 0.55, "power": 24.5, "speed": 5.5, "reaction": 0.21, "err": 0.55, "timing": 0.1, "serve_t": 0.07, "iq": 0.7},
	{"name": "Hard", "skill": 0.74, "power": 28.0, "speed": 6.1, "reaction": 0.15, "err": 0.3, "timing": 0.085, "serve_t": 0.06, "iq": 1.0},
]

var p: TennisPlayer
var m: Node      # TennisMatch
var side := 1
var reaction := 0.2
var err := 0.5
var skill := 0.55
var iq := 0.7
var st: Dictionary = Styles.STYLES["baseliner"]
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
var strike_t := 0.05
var kind := "hit"
var serving_in := false   # serve-and-volley run this point
var rng := RandomNumberGenerator.new()

# scouting memory about the opponent
var scout := {
	"srv_x": {"deuce": [], "ad": []},   # where their serves land (x)
	"srv_speed": [], "aces": 0,
	"net_pts": 0, "pts": 0,
	"cross": 0, "line": 0,
}
var announced := {}


func _init(player: TennisPlayer, match_node: Node, level: Dictionary, style_key: String = "baseliner") -> void:
	p = player
	m = match_node
	side = player.side
	st = Styles.STYLES.get(style_key, Styles.STYLES["baseliner"])
	reaction = level["reaction"]
	err = level["err"]
	skill = level["skill"]
	iq = level.get("iq", 0.7)
	timing_sd = level.get("timing", 0.07) * st["cons"]
	serve_sd = level.get("serve_t", 0.065) * st["srv_acc"]
	rng.randomize()
	target = home()


func home() -> Vector3:
	var zs: float = 1.0 if side == 0 else -1.0
	return Vector3(0.0, 0.0, zs * (Court.HALF_LEN + 0.9))


func on_point_start() -> void:
	has_plan = false
	react_t = 0.0
	will_play = true
	serving_in = false
	target = p.position
	strike_t = 0.05 + rng.randfn(0.0, serve_sd)


# ---------------------------------------------------------------- scouting

func _confidence(n: int) -> float:
	return clampf((n - 3) / 6.0, 0.0, 1.0) * iq


func observe_serve(deuce: bool, landing_x: float, speed: float) -> void:
	scout["srv_x"]["deuce" if deuce else "ad"].append(landing_x)
	scout["srv_speed"].append(speed)


func observe_point(opp_at_net: bool, opp_ace: bool) -> void:
	scout["pts"] += 1
	if opp_at_net:
		scout["net_pts"] += 1
	if opp_ace:
		scout["aces"] += 1


func observe_rally_shot(cross: bool) -> void:
	scout["cross" if cross else "line"] += 1


func net_share() -> float:
	return float(scout["net_pts"]) / maxf(1.0, scout["pts"])


## Where to stand to return: lean toward where their serves have gone, deeper vs. big serving.
func return_spot(deuce: bool, default_pos: Vector3) -> Vector3:
	var xs: Array = scout["srv_x"]["deuce" if deuce else "ad"]
	var pos := default_pos
	var c: float = _confidence(xs.size())
	if c > 0.0:
		var recent: Array = xs.slice(-8)
		var mean := 0.0
		for x in recent:
			mean += x
		mean /= recent.size()
		pos.x = lerpf(default_pos.x, mean * 1.05, 0.65 * c)
		_announce("serve_read", "%s is reading your serve" % m.names[side])
	var fast := 0
	for v in scout["srv_speed"].slice(-8):
		if v > 34.0:
			fast += 1
	if (fast >= 3 or scout["aces"] >= 2) and iq > 0.3:
		pos.z += signf(pos.z) * 1.3 * iq
		_announce("deep", "%s steps back to return" % m.names[side])
	return pos


func _announce(key: String, text: String) -> void:
	if announced.has(key) or m.demo or press_mode:
		return
	announced[key] = true
	m.callout.emit(text, "scout")


# ---------------------------------------------------------------- movement

func on_ball_hit(by: int, contact: Vector3, landing: Vector3) -> void:
	has_plan = false
	var zs: float = 1.0 if side == 0 else -1.0
	if by == side:
		var depth: float = absf(contact.z)
		var go_in := false
		if m.is_serve and rng.randf() < st["sv"]:
			go_in = true
			serving_in = true
		elif depth < 8.5 and rng.randf() < st["approach"]:
			go_in = true
		if go_in:
			var lx0: float = 0.0 if landing == Vector3.INF else landing.x
			target = Vector3(clampf(lx0 * 0.45, -2.0, 2.0), 0.0, zs * 4.6)
		else:
			var lx: float = 0.0 if landing == Vector3.INF else landing.x
			# cover where this opponent likes to hit from that side
			var tot: int = scout["cross"] + scout["line"]
			var shift := 0.0
			if tot >= 6:
				var cross_share: float = float(scout["cross"]) / tot
				shift = -signf(lx) * (cross_share - 0.5) * 2.0 * 0.9 * iq
				if absf(cross_share - 0.5) > 0.2:
					_announce("pattern", "%s is covering your favourite shot" % m.names[side])
			target = Vector3(clampf(lx * 0.25 + shift, -1.8, 1.8), 0.0, zs * (Court.HALF_LEN + 0.8))
	else:
		var r: float = reaction
		if m.is_serve:
			r *= 0.6      # returners are braced for the serve
		react_t = r * rng.randf_range(0.8, 1.2)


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
	# shot choice: lob a net-rusher, more often once we've seen them do it
	var opp: TennisPlayer = m.players[1 - side]
	kind = "hit"
	if absf(opp.position.z) < 6.5 and best.y < 1.8:
		var lob_p: float = st["lob"] + 0.3 * net_share() * iq
		if net_share() > 0.3:
			_announce("net", "%s is waiting for your net rush" % m.names[side])
		if rng.randf() < lob_p:
			kind = "lob"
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


## Serve aim (stick-style, -1..1) for this style; first serves go closer to the lines.
func serve_aim(second: bool) -> float:
	var reach: float = st["first_aim"] if not second else 0.45
	var a: float = rng.randf_range(0.45, 1.0) * reach
	return a if rng.randf() < 0.5 else -a


## Chooses a target. Returns {"tx", "tz"} plus optional "clr" and "g" (dipping passes, angles).
func shot_target(shot_kind: String, volley: bool, pressure: float, depth: float, returning: bool) -> Dictionary:
	var opp: TennisPlayer = m.players[1 - side]
	var opp_dir: float = -1.0 if side == 0 else 1.0
	var away: float = -signf(opp.position.x) if absf(opp.position.x) > 0.6 else (1.0 if rng.randf() < 0.5 else -1.0)
	var out := {}
	if shot_kind == "lob":
		out["tx"] = rng.randf_range(-2.4, 2.4)
		out["tz"] = opp_dir * rng.randf_range(9.2, 10.6)
		return out
	# opponent at the net: dipping pass, at their feet or into the open court
	if absf(opp.position.z) < 6.5 and not volley:
		if rng.randf() < 0.45:
			out["tx"] = clampf(opp.position.x + rng.randf_range(-0.4, 0.4), -3.5, 3.5)
			out["tz"] = opp_dir * rng.randf_range(4.0, 6.0)
		else:
			out["tx"] = away * rng.randf_range(2.8, 3.6)
			out["tz"] = opp_dir * rng.randf_range(6.5, 9.0)
		out["clr"] = 0.3
		out["g"] = 17.0
		return out
	var aggression: float = st["aggr"] * (0.6 + 0.6 * skill) - 0.5 * pressure + (0.35 if depth < 9.0 else 0.0)
	if returning:
		aggression = st["ret"] * (0.7 + 0.5 * skill) - 0.3 * pressure
	aggression = clampf(aggression, 0.05, 0.95)
	if rng.randf() < aggression:
		out["tx"] = away * rng.randf_range(2.5, 3.5)
	else:
		out["tx"] = rng.randf_range(-1.6, 1.6)
	out["tz"] = opp_dir * rng.randf_range(8.6, 10.4)
	if rng.randf() < st["angle"] * 0.5 and not returning:
		out["tx"] = away * rng.randf_range(3.0, 3.7)
		out["tz"] = opp_dir * rng.randf_range(5.0, 7.0)
		out["g"] = 16.0
	if volley:
		out["tz"] = opp_dir * rng.randf_range(5.0, 8.5)
		out["tx"] = away * rng.randf_range(1.5, 3.5)
	return out
