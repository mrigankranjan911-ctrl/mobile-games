class_name BallSim
extends RefCounted
## Ball flight with gravity (raised for topspin), net collision and surface bounces.

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var g := 9.81
var active := false
var e := 0.75    # vertical restitution
var f := 0.80    # horizontal speed kept at a bounce


func clone() -> BallSim:
	var b := BallSim.new()
	b.pos = pos
	b.vel = vel
	b.g = g
	b.active = active
	b.e = e
	b.f = f
	return b


## Advances the ball and returns events: {"type": "net"|"bounce", "pos": Vector3, "impact": float}
func step(dt: float) -> Array:
	var ev: Array = []
	if not active:
		return ev
	var p0: Vector3 = pos
	vel.y -= g * dt
	pos += vel * dt
	if p0.z != 0.0 and signf(p0.z) != signf(pos.z):
		var t: float = p0.z / (p0.z - pos.z)
		var c: Vector3 = p0.lerp(pos, t)
		if absf(c.x) <= Court.NET_HALF and c.y - Court.BALL_R < Court.net_height(c.x):
			pos = Vector3(c.x, maxf(c.y, Court.BALL_R), signf(p0.z) * 0.06)
			vel = Vector3(vel.x * 0.2, minf(vel.y, 0.0) * 0.3, -vel.z * 0.06)
			g = 9.81
			ev.append({"type": "net", "pos": c, "impact": 0.0})
	if pos.y <= Court.BALL_R and vel.y < 0.0:
		var impact: float = -vel.y
		pos.y = Court.BALL_R
		vel.y = impact * e
		vel.x *= f
		vel.z *= f
		g = 9.81
		if vel.y < 0.5:
			vel.y = 0.0
		ev.append({"type": "bounce", "pos": pos, "impact": impact})
	return ev


## First bounce position from the current state (Vector3.INF if none within 4 s).
func predict_landing() -> Vector3:
	var b := clone()
	for i in 240:
		for ev in b.step(1.0 / 60.0):
			if ev["type"] == "bounce":
				return ev["pos"]
	return Vector3.INF
