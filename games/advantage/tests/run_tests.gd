extends SceneTree
## Headless tests: scoring rules, then full simulated matches.
## godot --headless -s tests/run_tests.gd

var fails := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _initialize() -> void:
	test_scoring()
	test_shot_solver()
	test_skip_and_style()
	sim_matches()
	print("TESTS DONE, failures: ", fails)
	quit(1 if fails > 0 else 0)


func win_points(sc: MatchScore, s: int, n: int) -> void:
	for i in n:
		sc.point_won(s)


func test_scoring() -> void:
	var sc := MatchScore.new(3, 0)
	win_points(sc, 0, 3)
	win_points(sc, 1, 3)
	check(sc.call_text(["A", "B"]) == "Deuce", "deuce call: " + sc.call_text(["A", "B"]))
	sc.point_won(1)
	check(sc.point_label(1) == "AD", "advantage label")
	sc.point_won(0)
	sc.point_won(0)
	sc.point_won(0)
	check(sc.games[0] == 1 and sc.server == 1, "game won after deuce, serve passes")
	# take it to 6-6
	sc = MatchScore.new(3, 0)
	for g in 12:
		win_points(sc, g % 2, 4)
	check(sc.tiebreak, "tiebreak at 6-6")
	var tb_server: int = sc.server
	sc.point_won(0)
	check(sc.server != tb_server, "tiebreak: serve changes after first point")
	win_points(sc, 0, 6)
	check(sc.sets[0] == 1 and sc.history[0][0] == 7 and sc.history[0][1] == 6, "set 7-6 recorded")
	check(sc.server == 1 - tb_server, "after tiebreak the other player serves")
	win_points(sc, 0, 24)
	check(sc.winner == 0 and sc.sets[0] == 2, "best of 3 ends at 2 sets")
	var five := MatchScore.new(5, 1)
	win_points(five, 1, 24 * 2)
	check(five.winner == -1 and five.sets[1] == 2, "best of 5 continues after 2 sets")
	win_points(five, 1, 24)
	check(five.winner == 1, "best of 5 ends at 3 sets")


func test_skip_and_style() -> void:
	var m := TennisMatch.new()
	root.add_child(m)
	m.init_nodes(false)
	m.setup(3, 1, "hard", true)
	var g0: int = m.score.games[0] + m.score.games[1]
	m.skip("game")
	check(m.score.games[0] + m.score.games[1] == g0 + 1, "skip game adds one game")
	m.skip("set")
	check(m.score.history.size() == 1, "skip set finishes the set")
	m.skip("match")
	check(m.score.winner >= 0 and m.st == TennisMatch.St.MATCH_OVER, "simulate rest of match")
	var f := {"ace_rate": 0.3, "sv_rate": 0.1, "net_rate": 0.1, "ret_win_rate": 0.02, "rally_avg": 4.0, "win_err": 1.2, "angle_rate": 0.05, "serve_win": 0.75, "return_win": 0.3}
	check(Styles.classify(f) == "big_server", "classify a big server: " + Styles.classify(f))
	f = {"ace_rate": 0.05, "sv_rate": 0.7, "net_rate": 0.5, "ret_win_rate": 0.02, "rally_avg": 3.5, "win_err": 1.0, "angle_rate": 0.1}
	check(Styles.classify(f) == "serve_volley", "classify serve & volley: " + Styles.classify(f))
	f = {"ace_rate": 0.02, "sv_rate": 0.0, "net_rate": 0.02, "ret_win_rate": 0.01, "rally_avg": 11.0, "win_err": 0.4, "angle_rate": 0.05}
	check(Styles.classify(f) == "counterpuncher", "classify counterpuncher: " + Styles.classify(f))
	var prof: Dictionary = Styles.blend({}, f)
	check(prof["style"] == "counterpuncher" and prof["matches"] == 1, "profile blend")
	m.queue_free()


func test_shot_solver() -> void:
	var p0 := Vector3(1.0, 1.0, 11.0)
	var tgt := Vector3(-2.0, Court.BALL_R, -9.5)
	var v: Vector3 = Shot.solve(p0, tgt, 0.8, 26.0, 14.0)
	var b := BallSim.new()
	b.pos = p0
	b.vel = v
	b.g = 14.0
	b.active = true
	var land: Vector3 = b.predict_landing()
	check(land.distance_to(tgt) < 0.35, "solver lands on target (got %s)" % land)


func sim_matches() -> void:
	for diff in 3:
		var agg := {"points": 0, "rally": 0, "reasons": {}, "human_pts": 0, "matches_won": 0, "time": 0.0, "faults": 0, "first": 0, "first_in": 0}
		var n_matches := 2
		for k in n_matches:
			var m := TennisMatch.new()
			root.add_child(m)
			m.init_nodes(false)
			m.setup(3, diff, Court.SURFACE_KEYS[k % 3], true)
			m.enable_press_bot(1)
			m.ais[0].on_point_start()
			var rallies: Array = []
			var reasons: Dictionary = agg["reasons"]
			m.callout.connect(func(t: String, kind: String) -> void:
				if kind == "good" or kind == "bad":
					reasons[t] = reasons.get(t, 0) + 1)
			var steps := 0
			var prev_st: int = m.st
			while m.st != TennisMatch.St.MATCH_OVER and steps < 60 * 60 * 120:
				m.step(1.0 / 60.0)
				if prev_st != TennisMatch.St.POINT_OVER and m.st == TennisMatch.St.POINT_OVER and m.pending == "point":
					rallies.append(m.rally_len)
				prev_st = m.st
				steps += 1
			check(m.st == TennisMatch.St.MATCH_OVER, "match finishes (diff %d)" % diff)
			agg["points"] += rallies.size()
			for r in rallies:
				agg["rally"] += r
			agg["human_pts"] += m.stats[0]["points"]
			agg["matches_won"] += 1 if m.score.winner == 0 else 0
			agg["time"] += m.match_time
			agg["first"] += m.stats[0]["first"] + m.stats[1]["first"]
			agg["first_in"] += m.stats[0]["first_in"] + m.stats[1]["first_in"]
			print("  diff %d match %d: %s  winner=%d  time=%.1f min" % [diff, k, m.score.sets_text(0), m.score.winner, m.match_time / 60.0])
			m.queue_free()
		var pts: int = maxi(1, agg["points"])
		print("DIFF %s: bot point share %.0f%%, matches won %d/%d, avg rally %.2f shots, avg match %.1f min, 1st serve in %.0f%%" % [
			TennisAI.LEVELS[diff]["name"], 100.0 * agg["human_pts"] / pts, agg["matches_won"], n_matches,
			float(agg["rally"]) / pts, agg["time"] / 60.0 / n_matches, 100.0 * agg["first_in"] / maxf(1, agg["first"])])
		print("   point endings: ", agg["reasons"])
