extends SceneTree
## Save, progression, daily boundary and meta tests.

const D = preload("res://scripts/data.gd")

var checks := 0
var fails := 0
var path := "/tmp/bonewager_test_state.json"


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _summary(over: Dictionary = {}) -> Dictionary:
	var base := {
		"gambler": "vesper", "mode": "wager", "seed": 1, "date": "", "victory": false,
		"act": 0, "act_reached": 1, "step": 0, "encounters_cleared": 2, "bosses_defeated": 0,
		"damage_dealt": 200, "hands_played": 8, "fates_triggered": 1, "turns": 8, "hp": 0,
		"max_hp": 70, "score": 420, "crowns": 20, "relics": ["wax_seal"], "max_relics": 1,
	}
	for k in over.keys():
		base[k] = over[k]
	return base


func _initialize() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var sv = BoneSave.new(path)
	sv.load_save()
	_check(int(sv.data["crowns"]) == 0 and sv.pact_level("blood") == 0, "fresh defaults")
	_check(not sv.buy_pact("blood"), "cannot buy without crowns")
	sv.data["crowns"] = 1200
	_check(sv.buy_pact("blood") and int(sv.data["crowns"]) == 1180 and sv.pact_level("blood") == 1, "first pact 20")
	_check(sv.pact_cost("blood") == 70, "second tier 70")
	for i in range(4):
		_check(sv.buy_pact("blood"), "buy blood tier %d" % (i + 2))
	_check(sv.pact_level("blood") == D.PACT_MAX, "pact capped at 5")
	_check(sv.pact_cost("blood") == -1 and not sv.buy_pact("blood"), "max pact cannot buy")
	_check(int(sv.data["crowns"]) == 1200 - 850, "spent 850 total")

	var n1: Dictionary = sv.apply_summary(_summary({"act_reached": 1, "score": 420, "crowns": 20}))
	_check(int(sv.data["crowns"]) == 350 + 20, "crowns banked")
	_check(n1["achievements"].is_empty(), "no boss no first_blood")
	_check(sv.data["compendium"]["relics"].has("wax_seal"), "compendium remembers relic")
	var n2: Dictionary = sv.apply_summary(_summary({"act_reached": 3, "victory": true, "bosses_defeated": 3, "score": 1800, "crowns": 80, "max_relics": 6, "gambler": "vesper"}))
	_check(n2["achievements"].has("first_blood") and n2["achievements"].has("crownbreaker") and n2["achievements"].has("relic_hunter"), "achievements granted")
	_check(n2["gamblers"].has("maddox") and n2["gamblers"].has("lumen"), "both gamblers unlocked")
	_check(sv.gambler_unlocked("maddox") and sv.gambler_unlocked("lumen"), "unlock checks")
	_check(int(sv.data["best"]["score"]) == 1800 and int(sv.data["best"]["victories"]) == 1, "best updated")
	_check(int(sv.data["totals"]["victories"]) == 1 and int(sv.data["totals"]["bosses"]) == 3, "totals updated")

	# Daily streak boundaries across year change.
	var d1: Dictionary = sv.apply_summary(_summary({"mode": "daily", "date": "2025-12-31", "score": 900}))
	_check(int(sv.data["daily"]["streak"]) == 1, "first daily streak 1")
	var st = sv.daily_status("2026-01-01", "2025-12-31")
	_check(not bool(st["played_today"]) and int(st["streak"]) == 1, "yesterday keeps streak alive before play")
	sv.apply_summary(_summary({"mode": "daily", "date": "2026-01-01", "score": 1200}))
	_check(int(sv.data["daily"]["streak"]) == 2, "year boundary counts yesterday")
	sv.apply_summary(_summary({"mode": "daily", "date": "2026-01-01", "score": 1500}))
	_check(int(sv.data["daily"]["streak"]) == 2 and int(sv.data["daily"]["best"]) == 1500 and int(sv.data["daily"]["plays"]) == 3, "same-day replay keeps streak, raises best")
	var st2 = sv.daily_status("2026-01-03", "2026-01-02")
	_check(int(st2["streak"]) == 0 and not bool(st2["played_today"]), "missed day resets displayed streak")
	_check(int(sv.data["daily"]["streak"]) == 2, "stored streak retained until next play")

	# Persistence round-trip.
	var sv2 = BoneSave.new(path)
	sv2.load_save()
	_check(sv2.pact_level("blood") == 5 and int(sv2.data["daily"]["streak"]) == 2 and sv2.data["achievements"].has("crownbreaker"), "round-trip persistence")
	_check(sv2.get_setting("music", false), "default music on")
	sv2.set_setting("music", false)
	sv2.set_setting("high_contrast", true)
	_check(sv2.next_pact_goal().contains("Crowns") or sv2.next_pact_goal().contains("Vault"), "next goal copy")

	sv2.reset_progress()
	_check(int(sv2.data["crowns"]) == 0 and sv2.pact_level("blood") == 0 and not sv2.data["achievements"].has("crownbreaker"), "reset clears progress")
	_check(not sv2.get_setting("music", true) and sv2.get_setting("high_contrast", false), "reset keeps settings")

	# Corrupt save falls back without crashing.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{not valid json")
	f.close()
	var sv3 = BoneSave.new(path)
	sv3.load_save()
	_check(int(sv3.data["crowns"]) == 0 and sv3.data["unlocked_gamblers"] == ["vesper"], "corrupt save falls back")
	print("STATE_TESTS checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
