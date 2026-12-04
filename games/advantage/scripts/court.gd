class_name Court
extends RefCounted
## Real court dimensions in metres. Near side (the human) is +z, far side is -z.

const HALF_LEN := 11.885
const HALF_W := 4.115          # singles sideline
const HALF_W_DBL := 5.485      # doubles sideline (drawn only)
const SERVICE := 6.40          # service line distance from the net
const NET_CENTER := 0.914
const NET_POST := 1.07
const NET_HALF := 6.4          # net reaches the posts
const BALL_R := 0.033

const SURFACES := {
	"hard": {"name": "Hard", "e": 0.75, "f": 0.80,
		"court": Color(0.13, 0.28, 0.52), "out": Color(0.12, 0.30, 0.22), "dust": Color(0.75, 0.8, 0.85)},
	"clay": {"name": "Clay", "e": 0.80, "f": 0.68,
		"court": Color(0.75, 0.38, 0.21), "out": Color(0.70, 0.35, 0.20), "dust": Color(0.86, 0.52, 0.32)},
	"grass": {"name": "Grass", "e": 0.64, "f": 0.88,
		"court": Color(0.30, 0.54, 0.22), "out": Color(0.26, 0.48, 0.19), "dust": Color(0.62, 0.78, 0.45)},
}
const SURFACE_KEYS := ["hard", "clay", "grass"]


static func net_height(x: float) -> float:
	var t: float = clampf(absf(x) / NET_HALF, 0.0, 1.0)
	return NET_CENTER + (NET_POST - NET_CENTER) * t


static func in_singles(x: float, z: float) -> bool:
	return absf(x) <= HALF_W + BALL_R and absf(z) <= HALF_LEN + BALL_R


## box_x: sign of x for the target box. side_z: sign of z for the receiver's half.
static func in_service_box(x: float, z: float, box_x: float, side_z: float) -> bool:
	if z * side_z < -BALL_R:
		return false
	if absf(z) > SERVICE + BALL_R:
		return false
	if x * box_x < -BALL_R:
		return false
	return absf(x) <= HALF_W + BALL_R
