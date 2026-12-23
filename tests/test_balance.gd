extends SceneTree
## Balance gate batch: 80 seeds x 3 gamblers x fresh/full meta.
const E = preload("res://scripts/engine.gd")

var fails := 0
var checks := 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _batch(gid: String, meta: Dictionary, n: int, seed0: int) -> Dictionary:
	var wins := 0
	var act1_boss := 0
	var crowns_sum := 0
	var score_sum := 0
	var turns_sum := 0
	var turns_min := 9999
	var turns_max := 0
	for i in range(n):
		var e = E.new()
		var s: Dictionary = e.auto_run(gid, seed0 + i, meta)
		if bool(s["victory"]):
			wins += 1
		if int(s["act_reached"]) >= 2:
			act1_boss += 1
		crowns_sum += int(s["crowns"])
		score_sum += int(s["score"])
		var t := int(s["turns"])
		turns_sum += t
		turns_min = mini(turns_min, t)
		turns_max = maxi(turns_max, t)
	return {"wins": wins, "n": n, "rate": float(wins) / float(n), "act1_boss": act1_boss, "crowns": crowns_sum, "score": score_sum, "turns_avg": float(turns_sum) / float(n), "turns_min": turns_min, "turns_max": turns_max}


func _initialize() -> void:
	var full := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	var n := 80
	var fresh_total := 0
	var full_total := 0
	var fresh_boss := 0
	for gid in ["vesper", "maddox", "lumen"]:
		var f: Dictionary = _batch(gid, {}, n, 20000 + (0 if gid == "vesper" else (1000 if gid == "maddox" else 2000)))
		var m: Dictionary = _batch(gid, full, n, 20000 + (0 if gid == "vesper" else (1000 if gid == "maddox" else 2000)))
		fresh_total += int(f["wins"])
		full_total += int(m["wins"])
		fresh_boss += int(f["act1_boss"])
		print("BALANCE %s fresh %.1f%% (boss1 %.0f%%) score=%d turns=%.1f [%d-%d] | full %.1f%% score=%d turns=%.1f" % [gid, float(f["rate"]) * 100.0, 100.0 * float(f["act1_boss"]) / float(n), int(f["score"]) / n, float(f["turns_avg"]), int(f["turns_min"]), int(f["turns_max"]), float(m["rate"]) * 100.0, int(m["score"]) / n, float(m["turns_avg"])])
		_check(float(f["rate"]) >= 0.20 and float(f["rate"]) <= 0.50, "%s fresh win rate inside 20-50%% band (got %.0f%%)" % [gid, float(f["rate"]) * 100.0])
		_check(float(m["rate"]) >= 0.45 and float(m["rate"]) <= 0.85, "%s full-meta win rate inside 45-85%% band (got %.0f%%)" % [gid, float(m["rate"]) * 100.0])
		_check(100.0 * float(f["act1_boss"]) / float(n) >= 75.0, "%s fresh Act I boss clear >=75%%" % gid)
	var fresh_avg := float(fresh_total) / float(n * 3)
	var full_avg := float(full_total) / float(n * 3)
	print("BALANCE aggregate fresh=%.1f%% full=%.1f%% first_boss=%.1f%%" % [fresh_avg * 100.0, full_avg * 100.0, 100.0 * float(fresh_boss) / float(n * 3)])
	_check(fresh_avg >= 0.25 and fresh_avg <= 0.45, "aggregate fresh win rate 25-45%% (got %.1f%%)" % [fresh_avg * 100.0])
	_check(full_avg >= 0.55 and full_avg <= 0.75, "aggregate full-meta win rate 55-75%% (got %.1f%%)" % [full_avg * 100.0])
	# First Pact costs 20 Crowns and should be reachable within two fresh runs on average.
	var c1 := 0
	var c2 := 0
	for i in range(10):
		var e1 = E.new()
		c1 += int(e1.auto_run("vesper", 9500 + i, {})["crowns"])
		var e2 = E.new()
		c2 += int(e2.auto_run("vesper", 9600 + i, {})["crowns"])
	var avg_two := float(c1 + c2) / 10.0
	print("BALANCE first_pact: avg crowns over 2 fresh runs=%.1f (cost 20)" % avg_two)
	_check(avg_two >= 20.0, "first Pact affordable within two fresh runs on average")
	print("BALANCE_TESTS checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
