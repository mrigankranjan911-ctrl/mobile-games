class_name MatchScore
extends RefCounted
## Real tennis scoring: deuce/advantage, 6-game sets won by two, tiebreak at 6-6
## (including the final set), best of 1, 3 or 5 sets.

const PT := ["0", "15", "30", "40"]

var best_of := 3
var sets: Array = [0, 0]
var games: Array = [0, 0]
var points: Array = [0, 0]
var history: Array = []     # finished sets: [games0, games1, tiebreak_loser_points or -1]
var tiebreak := false
var server := 0
var tb_first_server := 0
var winner := -1


func _init(bo: int = 3, first_server: int = 0) -> void:
	best_of = bo
	server = first_server


func sets_to_win() -> int:
	return int((best_of + 1) / 2.0)


func is_deuce_side() -> bool:
	return (points[0] + points[1]) % 2 == 0


func point_won(s: int) -> Dictionary:
	var res := {"game": false, "set": false, "match": false, "tiebreak_start": false, "break": false}
	if winner >= 0:
		return res
	var o: int = 1 - s
	points[s] += 1
	if tiebreak:
		if points[s] >= 7 and points[s] - points[o] >= 2:
			var lp: int = points[o]
			games[s] += 1
			res["game"] = true
			_end_set(s, res, lp)
			server = 1 - tb_first_server
		elif (points[0] + points[1]) % 2 == 1:
			server = 1 - server
	elif points[s] >= 4 and points[s] - points[o] >= 2:
		res["break"] = s != server
		games[s] += 1
		res["game"] = true
		points = [0, 0]
		server = 1 - server
		if games[s] >= 6 and games[s] - games[o] >= 2:
			_end_set(s, res, -1)
		elif games[0] == 6 and games[1] == 6:
			tiebreak = true
			tb_first_server = server
			res["tiebreak_start"] = true
	return res


func _end_set(s: int, res: Dictionary, tb_loser_pts: int) -> void:
	history.append([games[0], games[1], tb_loser_pts])
	sets[s] += 1
	games = [0, 0]
	points = [0, 0]
	tiebreak = false
	res["set"] = true
	if sets[s] >= sets_to_win():
		winner = s
		res["match"] = true


## One point from winning the current game.
func game_point_for(s: int) -> bool:
	var o: int = 1 - s
	if tiebreak:
		return points[s] + 1 >= 7 and points[s] + 1 - points[o] >= 2
	return points[s] + 1 >= 4 and points[s] + 1 - points[o] >= 2


func set_point_for(s: int) -> bool:
	if not game_point_for(s):
		return false
	var o: int = 1 - s
	if tiebreak:
		return true
	return games[s] + 1 >= 6 and games[s] + 1 - games[o] >= 2


func match_point_for(s: int) -> bool:
	return set_point_for(s) and sets[s] + 1 >= sets_to_win()


## Scoreboard text for one row.
func point_label(s: int) -> String:
	var o: int = 1 - s
	if tiebreak:
		return str(points[s])
	if points[s] >= 3 and points[o] >= 3:
		if points[s] > points[o]:
			return "AD"
		return "40"
	return PT[mini(points[s], 3)]


## Umpire call after a point (server's score first).
func call_text(names: Array) -> String:
	var a: int = points[server]
	var b: int = points[1 - server]
	if tiebreak:
		return "%d–%d" % [a, b]
	if a >= 3 and b >= 3:
		if a == b:
			return "Deuce"
		var lead: int = server if a > b else 1 - server
		return "Advantage " + str(names[lead])
	if a == b:
		return "Love all" if a == 0 else PT[a] + " all"
	var sa: String = "Love" if a == 0 else PT[a]
	var sb: String = "Love" if b == 0 else PT[b]
	return sa + "–" + sb


func sets_text(perspective: int) -> String:
	var parts: Array = []
	for h in history:
		var a: int = h[perspective]
		var b: int = h[1 - perspective]
		var t: String = "%d–%d" % [a, b]
		if h[2] >= 0:
			t += "(%d)" % h[2]
		parts.append(t)
	return "  ".join(parts)
