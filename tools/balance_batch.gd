extends SceneTree
const E = preload("res://scripts/engine.gd")

func _initialize() -> void:
	var full := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	var fresh := {}
	var partial := {"blood": 2, "iron": 2, "fate": 2, "mercy": 2, "fortune": 1, "edge": 2}
	for label in ["fresh", "partial", "full"]:
		var meta: Dictionary = fresh if label == "fresh" else (partial if label == "partial" else full)
		for gid in ["vesper", "maddox", "lumen"]:
			if (gid == "maddox" or gid == "lumen") and label == "fresh":
				pass
			var wins := 0
			var total_score := 0
			var act_counts := [0, 0, 0, 0]
			var death_times: Array = []
			var min_enc := 99
			var max_enc := 0
			for i in range(100):
				var e = E.new()
				var sum: Dictionary = e.auto_run(gid, 8000 + i, meta)
				if bool(sum["victory"]):
					wins += 1
				total_score += int(sum["score"])
				act_counts[clampi(int(sum["act_reached"]), 0, 3)] += 1
				min_enc = mini(min_enc, int(sum["encounters_cleared"]))
				max_enc = maxi(max_enc, int(sum["encounters_cleared"]))
			print("%s %s win=%d/100 (%.0f%%) avg_score=%d acts=%s enc=%d-%d" % [label, gid, wins, 100.0 * wins / 100.0, total_score / 100, str(act_counts), min_enc, max_enc])
	quit(0)
