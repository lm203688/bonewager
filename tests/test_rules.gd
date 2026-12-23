extends SceneTree
## Rule and content invariants for Bonewager: Crown of Dice.

const D = preload("res://scripts/data.gd")
const E = preload("res://scripts/engine.gd")

var checks := 0
var fails := 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _new(gid: String = "vesper", meta: Dictionary = {}, mode: String = "wager", seed_v: int = 4242) -> BoneEngine:
	var e = E.new()
	e.start_run(gid, mode, seed_v, meta)
	return e


func _initialize() -> void:
	_test_content()
	_test_hands()
	_test_stances()
	_test_fate()
	_test_relics()
	_test_auto()
	print("RULES_TESTS checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _test_content() -> void:
	_check(D.ACT_COUNT == 3 and D.STEPS_PER_ACT == 3, "3 acts x 3 fights")
	_check(D.GAMBLER_ORDER.size() == 3, "three gamblers")
	_check(D.RELIC_ORDER.size() == 12, "twelve relics")
	_check(D.PACTS_ORDER.size() == 6, "six pacts")
	_check(D.ENEMY_ORDER.size() == 15, "12 normal + 3 bosses")
	for id in D.RELIC_ORDER:
		_check(D.RELICS.has(id), "relic exists " + id)
		_check(String(D.relic(id)["desc"]).length() > 4, "relic desc " + id)
	for id in D.PACTS_ORDER:
		_check(D.pact(id).has("desc"), "pact desc " + id)
	for ai in range(D.ACT_ORDER.size()):
		var aid := String(D.ACT_ORDER[ai])
		var a: Dictionary = D.act(ai)
		_check(bool(D.enemy(String(a["boss"]))["boss"]), "boss flag " + aid)
		_check(a["enemies"].size() == 4, "four act enemies " + aid)
	for gid in D.GAMBLER_ORDER:
		_check(int(D.gambler(gid)["hp"]) >= 40, "gambler hp " + gid)
	_check(D.date_seed("2026-12-23") == D.date_seed("2026-12-23"), "daily seed deterministic")
	_check(D.date_seed("2026-12-23") != D.date_seed("2026-12-24"), "daily seed changes by date")
	for page in D.HELP_PAGES:
		_check(page["lines"].size() >= 2, "help page lines")


func _test_hands() -> void:
	var e = _new()
	var cases := [
		[[6, 6, 6, 6, 6], "five"],
		[[2, 2, 2, 2, 5], "four"],
		[[3, 3, 3, 5, 5], "full_house"],
		[[1, 2, 3, 4, 5], "straight"],
		[[2, 3, 4, 5, 6], "straight"],
		[[2, 2, 2, 5, 6], "three"],
		[[2, 2, 5, 5, 6], "two_pair"],
		[[2, 2, 4, 5, 6], "pair"],
		[[1, 2, 4, 5, 6], "high"],
		[[6, 6, 6, 5, 5], "full_house"],
	]
	for c in cases:
		var got := String(e.evaluate(c[0])["id"])
		_check(got == String(c[1]), "evaluate %s -> %s (got %s)" % [str(c[0]), String(c[1]), got])


func _test_stances() -> void:
	var e = _new()
	e.dice = [2, 2, 4, 5, 6]
	var bal: Dictionary = e.preview_hand("balance")
	_check(int(bal["damage"]) == 8 and int(bal["block"]) == 4, "vesper pair balance 8/4")
	var st: Dictionary = e.preview_hand("strike")
	_check(int(st["damage"]) == 12 and int(st["block"]) == 2, "vesper pair strike 12/2")
	var wd: Dictionary = e.preview_hand("ward")
	_check(int(wd["damage"]) == 4 and int(wd["block"]) == 6, "vesper pair ward 4/6")

	e.dice = [3, 3, 3, 5, 5]
	var fh: Dictionary = e.preview_hand("balance")
	_check(int(fh["damage"]) == 26 and int(fh["block"]) == 14 and int(fh["heal"]) == 2 and int(fh["fate"]) == 5, "vesper full house 26/14/2 + 5 fate")
	_check(int(e.preview_hand("ward")["block"]) == 21, "full house ward block 21")

	var m = _new("maddox")
	m.dice = [2, 2, 4, 5, 6]
	_check(int(m.preview_hand("strike")["damage"]) == 13, "maddox strike +6% ceil 13")
	_check(int(m.preview_hand("ward")["block"]) == 3, "maddox ward block x0.5")
	var l = _new("lumen")
	_check(int(l.preview_hand("ward")["block"]) == 6 and int(l.preview_hand("ward")["heal"]) == 1, "lumen ward 6 block + 1 heal")
	l.dice = [3, 3, 3, 5, 5]
	_check(int(l.preview_hand("ward")["heal"]) == 3, "lumen full house ward heals 3")

	var pe = _new("vesper", {"edge": 5})
	_check(int(pe.preview_hand("balance")["damage"]) == 9, "edge 5 -> +2.5% ceil pair 9")


func _test_fate() -> void:
	var e = _new("vesper")
	e.dice = [6, 6, 6, 6, 6]
	e.stance = "strike"
	e.enemy_hp = 999
	e.enemy_max_hp = 999
	e.enemy_block = 0
	e.hp = e.max_hp
	e.block = 999
	e.fate = 5
	_check(e.play_hand(), "play five of a kind")
	_check(e.fates_triggered == 1, "fate triggers at 10")
	_check(e.fate == 3, "fate wraps 5+8-10=3")
	_check(int(e.last_result["crown_damage"]) == 12, "act1 crownbreak 12")
	_check(int(e.last_result["enemy_damage"]) == 50 + 25 + 12, "five strike + crownbreak = 87")

	var b = _new("vesper")
	b.relics = ["black_candle"]
	b.dice = [6, 6, 6, 6, 6]
	b.stance = "strike"
	b.enemy_hp = 999
	b.enemy_max_hp = 999
	b.hp = b.max_hp
	b.block = 999
	b.fate = 10
	b.play_hand()
	_check(int(b.last_result["crown_damage"]) == 18, "black candle crownbreak 18")
	_check(b.act == 0, "act unchanged during fight")

	var c = _new("vesper")
	c.dice = [1, 2, 3, 4, 5]
	c.stance = "strike"
	c.enemy_hp = 999
	c.enemy_max_hp = 999
	c.hp = c.max_hp
	c.block = 999
	c.fate = 9
	c.play_hand()
	_check(c.fates_triggered == 1 and c.fate == 3, "vesper straight 9+4 -> 1 trigger, fate 3")


func _test_relics() -> void:
	var e = _new()
	e.relics = ["brass_knuckles"]
	e.dice = [2, 2, 4, 5, 6]
	_check(int(e.preview_hand("balance")["damage"]) == 12, "brass knuckles pair +4")
	e.relics = ["bone_saw"]
	e.dice = [2, 2, 2, 4, 5]
	_check(int(e.preview_hand("balance")["damage"]) == 22, "bone saw triple +4")
	e.relics = ["counterfeit_crown"]
	e.dice = [1, 2, 3, 4, 5]
	_check(int(e.preview_hand("balance")["block"]) == 15, "counterfeit crown straight +5 block")
	e.relics = ["gilded_spur"]
	e.stance = "strike"
	_check(int(e.preview_hand("strike")["damage"]) == 35, "gilded spur straight strike 20*1.5*1.15 = 34.5 -> 35")
	e.relics = ["skull_chip"]
	_check(int(e.preview_hand("balance")["fate"]) == 5, "skull chip +1 fate on Vesper straight (3+1+1)")
	e.relics = ["moth_heart"]
	e.dice = [3, 3, 3, 5, 5]
	_check(int(e.preview_hand("ward")["heal"]) == 5, "moth heart full house ward heal 2+3")
	e.relics = ["thorn_rosary"]
	_check(int(e.preview_hand("ward")["reflect"]) == 4, "thorn rosary reflect 4")
	e.relics = ["grave_lantern"]
	e._begin_encounter()
	_check(e.block >= 8, "grave lantern starts with 8 block")
	e.relics = ["wax_seal"]
	e._begin_encounter()
	_check(e.rerolls_left == 3, "wax seal +1 reroll")
	e.relics = ["second_coin"]
	e.enemy_id = "tallow_thug"
	e.enemy_intent_idx = 0
	e.enemy_strength = 50
	e.enemy_phase2 = false
	e.enemy_charging = false
	e.dice = [1, 2, 4, 5, 6]
	e.hp = 3
	e.block = 0
	e.play_hand()
	_check(e.second_coin_used and e.hp == 5, "second coin saves at 1 hp, then Last Candle heals 4")
	var log_has_coin := false
	for line in e.last_result["log"]:
		if String(line).contains("Second Coin"):
			log_has_coin = true
	_check(log_has_coin, "second coin logged")
	var w = _new()
	w.relics = ["old_ledger"]
	w.enemy_hp = 1
	w.enemy_block = 0
	w.dice = [1, 2, 4, 5, 6]
	w.stance = "strike"
	w.play_hand()
	_check(w.phase == "reward" and w.bonus_crowns == 2, "old ledger adds +2 bonus crowns on encounter win")
	var s = w.summary()
	_check(int(s["crowns"]) >= 2 + 6 * int(w.encounters_cleared), "summary counts ledger crowns")

func _test_auto() -> void:
	var meta := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	var a = _new()
	var s1: Dictionary = a.auto_run("vesper", 8102, meta)
	var b = _new()
	var s2: Dictionary = b.auto_run("vesper", 8102, meta)
	_check(int(s1["score"]) == int(s2["score"]) and int(s1["encounters_cleared"]) == int(s2["encounters_cleared"]), "auto run deterministic")
	_check(bool(s1["victory"]) and int(s1["encounters_cleared"]) == 9 and int(s1["bosses_defeated"]) == 3, "seed 8102 full win with 9 fights")
	_check(int(s1["act_reached"]) == 3 and int(s1["max_relics"]) >= 6, "full run summary reaches act 3 with relics")
	var d = _new("vesper", {"blood": 5, "iron": 5}, "daily", 77)
	_check(d.max_hp == int(D.gambler("vesper")["hp"]), "daily ignores pacts")
	_check(d.mode == "daily", "daily mode recorded")
	# finished run blocks actions
	_check(not a.play_hand(), "finished engine refuses play")
	_check(not a.roll_dice(), "finished engine refuses roll")
