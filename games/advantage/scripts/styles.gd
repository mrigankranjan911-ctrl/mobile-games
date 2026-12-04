class_name Styles
extends RefCounted
## Playing styles. The computer's opponents each have one; yours is worked out
## from how you actually play, and it shifts as your play changes.
##
## Multipliers (1.0 = neutral):
##   pow: serve pace, srv_acc: serve timing spread (lower = more reliable),
##   cons: rally timing spread (lower = steadier), speed: court speed,
##   power: groundstroke pace, volley: volley sweet spot
## Tendencies (0..1):
##   first_aim: how close to the lines first serves go, sv: serve-and-volley,
##   approach: come in behind short balls, ret: attack the return,
##   aggr: go for the open court in rallies, lob: lob net-rushers, angle: short angles

const STYLES := {
	"big_server": {"name": "Big Server", "pow": 1.13, "srv_acc": 0.8, "cons": 1.1, "speed": 0.95, "power": 1.05, "volley": 1.0,
		"first_aim": 0.95, "sv": 0.15, "approach": 0.25, "ret": 0.3, "aggr": 0.6, "lob": 0.15, "angle": 0.1},
	"serve_volley": {"name": "Serve & Volleyer", "pow": 1.05, "srv_acc": 0.9, "cons": 1.05, "speed": 1.0, "power": 0.97, "volley": 1.3,
		"first_aim": 0.8, "sv": 0.85, "approach": 0.7, "ret": 0.45, "aggr": 0.55, "lob": 0.1, "angle": 0.25},
	"returner": {"name": "Aggressive Returner", "pow": 0.97, "srv_acc": 1.0, "cons": 1.0, "speed": 1.03, "power": 1.08, "volley": 0.95,
		"first_aim": 0.6, "sv": 0.05, "approach": 0.25, "ret": 0.95, "aggr": 0.6, "lob": 0.2, "angle": 0.2},
	"counterpuncher": {"name": "Counterpuncher", "pow": 0.93, "srv_acc": 0.9, "cons": 0.78, "speed": 1.1, "power": 0.95, "volley": 0.9,
		"first_aim": 0.5, "sv": 0.0, "approach": 0.05, "ret": 0.35, "aggr": 0.25, "lob": 0.5, "angle": 0.15},
	"baseliner": {"name": "Power Baseliner", "pow": 1.0, "srv_acc": 1.0, "cons": 0.92, "speed": 1.0, "power": 1.1, "volley": 0.95,
		"first_aim": 0.65, "sv": 0.0, "approach": 0.2, "ret": 0.5, "aggr": 0.55, "lob": 0.25, "angle": 0.15},
	"artist": {"name": "Artist", "pow": 0.98, "srv_acc": 0.95, "cons": 0.95, "speed": 1.0, "power": 0.95, "volley": 1.15,
		"first_aim": 0.75, "sv": 0.25, "approach": 0.45, "ret": 0.5, "aggr": 0.5, "lob": 0.35, "angle": 0.6},
}
const KEYS := ["big_server", "serve_volley", "returner", "counterpuncher", "baseliner", "artist"]

## Fictional opponents for exhibition matches (the career brings the parody tour).
const OPPONENTS := [
	{"name": "Viktor Hale", "short": "HALE", "style": "big_server"},
	{"name": "Marco Ferretti", "short": "FERRETTI", "style": "artist"},
	{"name": "Kenji Arai", "short": "ARAI", "style": "counterpuncher"},
	{"name": "Lucas Moreau", "short": "MOREAU", "style": "serve_volley"},
	{"name": "Dmitri Volkov", "short": "VOLKOV", "style": "baseliner"},
	{"name": "Sam Okafor", "short": "OKAFOR", "style": "returner"},
	{"name": "Diego Ruiz", "short": "RUIZ", "style": "counterpuncher"},
	{"name": "Felix Brandt", "short": "BRANDT", "style": "big_server"},
	{"name": "Theo Laurent", "short": "LAURENT", "style": "serve_volley"},
	{"name": "Arjun Mehra", "short": "MEHRA", "style": "baseliner"},
]


## Scores each style from one match (or a blended profile) of your play.
## f keys: ace_rate, sv_rate, net_rate, ret_win_rate, rally_avg, win_err, angle_rate
static func scores(f: Dictionary) -> Dictionary:
	return {
		"big_server": f.get("ace_rate", 0.0) * 5.0 + f.get("serve_win", 0.5) * 0.4,
		"serve_volley": f.get("sv_rate", 0.0) * 2.0 + f.get("net_rate", 0.0) * 0.6,
		"returner": f.get("ret_win_rate", 0.0) * 6.0 + f.get("return_win", 0.4) * 0.3,
		"counterpuncher": clampf((f.get("rally_avg", 6.0) - 6.0) / 6.0, 0.0, 1.0) * 0.8 + clampf(1.0 - f.get("win_err", 1.0), 0.0, 1.0) * 0.3,
		"baseliner": 0.35 + clampf(f.get("win_err", 1.0) - 1.0, 0.0, 1.0) * 0.4 - f.get("net_rate", 0.0) * 0.6,
		"artist": f.get("angle_rate", 0.0) * 4.0 + f.get("net_rate", 0.0) * 0.4,
	}


static func classify(f: Dictionary) -> String:
	var sc: Dictionary = scores(f)
	var best := "baseliner"
	for k in KEYS:
		if sc[k] > sc[best]:
			best = k
	return best


## Blends one match into the saved profile (recent matches count more).
static func blend(profile: Dictionary, f: Dictionary) -> Dictionary:
	var out: Dictionary = profile.duplicate()
	var n: int = int(out.get("matches", 0))
	var a: float = 1.0 if n == 0 else 0.35
	for k in f:
		out[k] = lerpf(float(out.get(k, f[k])), float(f[k]), a)
	out["matches"] = n + 1
	var feats := {}
	for k in f:
		feats[k] = out[k]
	var prev: String = out.get("style", "")
	out["style"] = classify(feats)
	out["changed"] = prev != "" and prev != out["style"]
	return out
