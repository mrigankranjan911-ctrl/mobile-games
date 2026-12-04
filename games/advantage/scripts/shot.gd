class_name Shot
extends RefCounted
## Solves the launch velocity for a shot: from p0, land at target, clear the net by
## `clearance` metres, no faster than `vmax` m/s horizontally, under gravity g.


static func solve(p0: Vector3, target: Vector3, clearance: float, vmax: float, g: float) -> Vector3:
	var d := Vector2(target.x - p0.x, target.z - p0.z)
	var dist: float = maxf(d.length(), 0.5)
	var T: float = dist / vmax
	if signf(p0.z) != signf(target.z) and absf(p0.z - target.z) > 0.01:
		var f: float = absf(p0.z) / absf(p0.z - target.z)
		var x_net: float = p0.x + d.x * f
		# height at the net = y0 + f*(yL - y0) + g*T^2*f*(1-f)/2
		var need: float = Court.net_height(x_net) + clearance - (p0.y + f * (target.y - p0.y))
		if need > 0.0 and f > 0.02 and f < 0.98:
			T = maxf(T, sqrt(2.0 * need / (g * f * (1.0 - f))))
	var vy: float = (target.y - p0.y + 0.5 * g * T * T) / T
	return Vector3(d.x / T, vy, d.y / T)
