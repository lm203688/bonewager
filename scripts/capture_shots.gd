extends SceneTree
## Deterministic screenshot driver for Bonewager: Crown of Dice.
## Run under xvfb at 360x640: BONE_SHOT_DIR=... godot --path . --resolution 360x640 --script scripts/capture_shots.gd -- --capture

const D = preload("res://scripts/data.gd")

var main: Control
var out_dir := ""
var shot_count := 0
var pose_checks := 0
var pose_fails := 0
var save_path := "/tmp/bonewager_capture_save.json"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _pose_check(cond: bool, label: String) -> void:
	pose_checks += 1
	if not cond:
		pose_fails += 1
		print("POSE_FAIL: ", label)


func _shot(filename: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())


func _seed_fixture() -> void:
	var sv = main.save
	sv.data["crowns"] = 286
	sv.data["pacts"] = {"blood": 2, "iron": 2, "fate": 2, "mercy": 1, "fortune": 1, "edge": 1}
	sv.data["unlocked_gamblers"] = ["vesper", "maddox", "lumen"]
	sv.data["achievements"] = {"first_blood": true, "crownbreaker": true, "fate_spinner": true, "relic_hunter": false}
	sv.data["best"] = {"score": 2684, "act_reached": 3, "victories": 2, "hands": 214}
	sv.data["best_by_gambler"] = {
		"vesper": {"score": 2684, "victory": true},
		"maddox": {"score": 2390, "victory": false},
		"lumen": {"score": 2512, "victory": true},
	}
	sv.data["daily"] = {"last_date": main.daily_date, "streak": 4, "best": 2610, "best_date": main.daily_date, "plays": 7}
	sv.data["totals"] = {"runs": 12, "victories": 2, "hands": 214, "fates": 9, "bosses": 14}
	sv.data["tutorial_done"] = true
	sv.data["settings"] = {"music": true, "sfx": true, "reduce_motion": false, "high_contrast": false, "larger_text": false}
	sv.data["compendium"] = {
		"relics": ["brass_knuckles", "grave_lantern", "wax_seal", "skull_chip", "thorn_rosary", "gilded_spur", "bone_saw", "moth_heart"],
		"enemies": ["tallow_knight", "gilded_widow", "unlit_regent"],
	}
	sv.save()
	main.refresh_daily()


func _full_meta() -> Dictionary:
	return {"blood": 2, "iron": 2, "fate": 2, "mercy": 1, "fortune": 1, "edge": 1}


func _start(gid: String, seed_v: int, meta: Dictionary = {}) -> void:
	main.debug_seed = seed_v
	main._start_run(gid, "wager")
	main.engine.meta = meta.duplicate(true)
	main.engine._begin_encounter()


func _advance_until(act_target: int, step_target: int, max_turns: int = 120) -> bool:
	var e = main.engine
	var guard := 0
	while not e.finished and guard < max_turns:
		guard += 1
		if e.act == act_target and e.step == step_target and e.phase == "roll":
			return true
		if e.phase == "roll":
			e.auto_play_turn()
		elif e.phase == "resolve":
			e.next_turn()
		elif e.phase == "reward":
			e.choose_reward(e.auto_choose_reward())
	return false


func _pose_combat(gid: String, seed_v: int, act_t: int, step_t: int, hp_frac: float = -1.0, rolls: int = 0, stance_t: String = "", meta: Dictionary = {}) -> bool:
	var target := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	var m: Dictionary = meta if not meta.is_empty() else target
	var s := seed_v
	var ok := false
	for attempt in range(16):
		_start(gid, s + attempt * 37, m)
		if _advance_until(act_t, step_t, 140):
			ok = true
			break
	if not ok:
		return false
	var e = main.engine
	e.auto_lock_heuristic()
	for r in range(rolls):
		if e.rerolls_left > 0:
			e.roll_dice()
	if stance_t != "":
		e.stance = stance_t
	if hp_frac >= 0.0:
		e.hp = clampi(int(round(e.max_hp * hp_frac)), 1, e.max_hp)
	main.screen = "run"
	main.pause_modal = false
	main.banner_t = -1.0
	main.buttons.clear()
	main.queue_redraw()
	return true


func _pose_resolve(gid: String, seed_v: int, act_t: int, step_t: int, hp_frac: float = 0.7) -> bool:
	if not _pose_combat(gid, seed_v, act_t, step_t, hp_frac, 1, "strike"):
		return false
	var e = main.engine
	e.set_stance(e.auto_choose_stance())
	e.play_hand()
	if e.phase == "reward":
		main.screen = "reward"
		main.reward_t = 0.0
	elif e.finished:
		return false
	else:
		main.screen = "run"
		main.banner("", "#ffc857")
		main.banner_t = 0.0
	main.queue_redraw()
	return true


func _pose_reward(gid: String, seed_v: int) -> bool:
	var target := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	for attempt in range(16):
		_start(gid, seed_v + attempt * 41, target)
		var e = main.engine
		var guard := 0
		while not e.finished and guard < 160:
			guard += 1
			if e.phase == "reward":
				break
			if e.phase == "roll":
				e.auto_play_turn()
			elif e.phase == "resolve":
				e.next_turn()
			elif e.phase == "reward":
				break
		if e.phase == "reward":
			main.screen = "reward"
			main.reward_t = 0.0
			main.buttons.clear()
			main.queue_redraw()
			return true
	return false


func _pose_result(win: bool) -> bool:
	var target := {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 5, "edge": 5}
	for attempt in range(40):
		var e = preload("res://scripts/engine.gd").new()
		var sum: Dictionary = e.auto_run("vesper", 8100 + attempt * 7, target)
		if bool(sum["victory"]) == win:
			main.result_summary = sum
			main.result_new = {"gamblers": [], "achievements": [] if win else ["first_blood"]}
			if win:
				main.result_new["achievements"] = ["crownbreaker"]
			main.result_t = 0.0
			main.screen = "result"
			main.buttons.clear()
			main.queue_redraw()
			return true
	return false


func _run() -> void:
	out_dir = OS.get_environment("BONE_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var scene: PackedScene = load("res://scenes/Bonewager.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(4)
	_seed_fixture()

	main.selected_gambler = "vesper"
	main._goto("title")
	await _shot("01_title.png")

	main._goto("prepare")
	await _shot("02_prepare.png")

	var ok3 := _pose_combat("vesper", 8100, 0, 0, 0.82, 1, "strike")
	_pose_check(ok3 and main.engine.phase == "roll" and main.engine.act == 0 and main.engine.stance == "strike", "03 early combat in Act I roll phase")
	_pose_check(main.engine.enemy_id in D.act(0)["enemies"], "03 early combat uses Act I normal pool")
	await _shot("03_combat_early.png")

	var ok4 := _pose_combat("lumen", 8104, 1, 1, 0.7, 1, "ward")
	_pose_check(ok4 and main.engine.phase == "roll" and main.engine.act == 1 and main.engine.stance == "ward" and main.engine.gambler_id == "lumen", "04 Act II Lumen WARD roll phase")
	await _shot("04_combat_act2.png")

	var ok5 := _pose_combat("maddox", 8110, 2, 2, 0.48, 1, "strike")
	_pose_check(ok5 and main.engine.phase == "roll" and main.engine.act == 2 and main.engine.step == 2 and main.engine.enemy_id == "unlit_regent", "05 Act III final boss Unlit Regent")
	_pose_check(bool(D.enemy(main.engine.enemy_id)["boss"]) and main.engine.gambler_id == "maddox", "05 boss flag and Maddox")
	await _shot("05_combat_boss.png")

	var ok6 := _pose_resolve("vesper", 8102, 1, 0, 0.68)
	_pose_check(ok6 and main.engine.phase == "resolve" and main.screen == "run", "06 resolve panel with enemy still alive")
	_pose_check(not main.engine.last_result.is_empty() and int(main.engine.last_result.get("raw_damage", 0)) > 0, "06 resolve has recorded hand result")
	await _shot("06_resolve.png")

	var ok7 := _pose_reward("vesper", 8106)
	_pose_check(ok7 and main.engine.phase == "reward" and main.screen == "reward" and main.engine.rewards.size() == 3, "07 reward screen with three offers")
	await _shot("07_reward.png")

	main.selected_gambler = "vesper"
	main._goto("vault")
	await _shot("08_vault.png")

	main.codex_tab = "relics"
	main._goto("codex")
	await _shot("09_codex_relics.png")

	main.codex_tab = "bestiary"
	main._goto("codex")
	await _shot("10_codex_bestiary.png")

	main.codex_tab = "gamblers"
	main._goto("codex")
	await _shot("11_codex_gamblers.png")

	main._goto("daily")
	await _shot("12_daily.png")

	main.help_return = "title"
	main.help_page = 0
	main._goto("help")
	await _shot("13_help.png")

	main.help_page = 2
	main._goto("help")
	await _shot("14_help_fate.png")

	main._goto("settings")
	await _shot("15_settings.png")

	var ok16 := _pose_result(true)
	_pose_check(ok16 and bool(main.result_summary.get("victory", false)) and main.screen == "result", "16 victory result state")
	await _shot("16_victory.png")

	var ok17 := _pose_result(false)
	_pose_check(ok17 and not bool(main.result_summary.get("victory", true)) and main.screen == "result", "17 defeat result state")
	await _shot("17_defeat.png")

	_pose_combat("vesper", 8100, 0, 0, 0.82, 1, "strike")
	main.pause_modal = true
	main.queue_redraw()
	await _shot("18_pause.png")

	print("POSE_CHECKS checks=%d fails=%d" % [pose_checks, pose_fails])
	print("CAPTURE_DONE shots=", shot_count)
	quit(1 if pose_fails > 0 else 0)
