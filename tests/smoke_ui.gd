extends SceneTree
## End-to-end UI flow smoke test for Bonewager: Crown of Dice.
## Run under xvfb at 360x640: xvfb-run -a godot --path . --resolution 360x640 --script tests/smoke_ui.gd

var main: Control
var checks := 0
var fails := 0
var save_path := "/tmp/bonewager_smoke_save.json"


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _has_button(id: String) -> bool:
	for b in main.buttons:
		if String(b["id"]) == id:
			return true
	return false


func _press(id: String) -> void:
	_check(_has_button(id), "button present: " + id)
	main._handle_button(id)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var scene: PackedScene = load("res://scenes/Bonewager.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	main.capture_mode = true
	root.add_child(main)
	await _frames(4)
	_check(main.screen == "title", "boots to title")
	_check(main.save != null and main.audio != null, "save and audio wired")
	_has_button("title_begin")
	main.queue_redraw()
	await _frames(2)
	_check(_has_button("title_begin") and _has_button("title_daily") and _has_button("title_vault") and _has_button("title_codex") and _has_button("title_help") and _has_button("title_settings"), "title buttons exist")

	# Prepare / locked gambler handling
	_press("title_begin")
	await _frames(1)
	_check(main.screen == "prepare", "title_begin -> prepare")
	_check(_has_button("gambler:maddox") and _has_button("prepare_start") and _has_button("back_title"), "prepare buttons")
	_press("gambler:maddox")
	_check(main.selected_gambler == "vesper" and main.toast_t > 0, "locked gambler stays vesper with toast")
	# Seed meta for a deterministic full run through real buttons.
	main.save.data["pacts"] = {"blood": 5, "iron": 5, "fate": 5, "mercy": 5, "fortune": 0, "edge": 5}
	main.save.data["crowns"] = 300
	main.debug_seed = 8102
	_press("prepare_start")
	await _frames(1)
	_check(main.screen == "run" and main.engine != null, "prepare_start -> run")
	_check(main.tutorial_active and main.engine.phase == "roll", "first run shows tutorial")
	_has_button("pause_open")
	main.queue_redraw()
	await _frames(2)
	_check(_has_button("die:0") and _has_button("roll") and _has_button("play") and _has_button("stance:strike") and _has_button("stance:ward"), "battle buttons exist")

	# Manual first turn interactions
	main.engine.dice = [2, 2, 4, 5, 6]
	main.engine.held = [false, false, false, false, false]
	var rr0: int = main.engine.rerolls_left
	_press("die:0")
	_check(main.engine.held[0], "die tap holds die")
	_press("die:0")
	_check(not main.engine.held[0], "second tap releases hold")
	main.engine.dice = [2, 2, 4, 5, 6]
	_press("stance:ward")
	_check(main.engine.stance == "ward", "stance button sets ward")
	_press("roll")
	_check(main.engine.rerolls_left == rr0 - 1 and main.tutorial_step == 1, "roll spends reroll and advances tutorial")
	_press("play")
	await _frames(1)
	_check(not main.tutorial_active and bool(main.save.data["tutorial_done"]), "first play completes tutorial")
	_check(main.screen == "run" or main.screen == "reward" or main.screen == "result", "play transitions")

	var saw_reward := false
	var saw_result := false
	var guard := 0
	while not saw_result and guard < 400:
		guard += 1
		if main.screen == "reward":
			saw_reward = true
			_check(_has_button("reward:0") and _has_button("reward:1") and _has_button("reward:2"), "reward buttons exist")
			var before_relics: int = main.engine.relics.size()
			_press("reward:0")
			await _frames(1)
			_check(main.screen == "run" and main.engine.relics.size() == before_relics + 1, "reward claimed and run resumes")
			continue
		if main.screen == "result":
			saw_result = true
			break
		if main.engine == null:
			break
		if main.engine.phase == "roll":
			main.engine.auto_lock_heuristic()
			if main.engine.rerolls_left > 0:
				_press("roll")
			else:
				_press("play")
		elif main.engine.phase == "resolve":
			_press("next_turn")
		else:
			break
		await _frames(1)
	_check(saw_reward, "run reached at least one reward")
	_check(saw_result and main.screen == "result", "run reaches result screen")
	_check(main.result_summary.has("score") and int(main.result_summary.get("hands_played", 0)) >= 3, "result summary populated")
	main.queue_redraw()
	await _frames(2)
	_check(_has_button("result_again") and _has_button("result_vault") and _has_button("result_title"), "result buttons exist")
	_check(int(main.save.data["crowns"]) == 300 + int(main.result_summary.get("crowns", 0)), "result banked crowns")

	# Result -> Vault -> buy -> back
	_press("result_vault")
	await _frames(2)
	_check(main.screen == "vault" and _has_button("vault_buy:fortune"), "result_vault -> vault with buyable pact")
	_check(not _has_button("vault_buy:blood"), "maxed pact has no buy button")
	_press("vault_back")
	await _frames(1)
	_check(main.screen == "title", "vault_back -> title")

	# Codex tabs
	_press("title_codex")
	await _frames(2)
	_check(main.screen == "codex" and main.codex_tab == "relics", "title_codex -> relics")
	_check(_has_button("codex_tab:bestiary") and _has_button("codex_back"), "codex buttons")
	_press("codex_tab:bestiary")
	await _frames(2)
	_check(main.codex_tab == "bestiary", "codex bestiary tab")
	_press("codex_tab:gamblers")
	await _frames(2)
	_check(main.codex_tab == "gamblers", "codex gamblers tab")
	_press("codex_back")
	await _frames(1)
	_check(main.screen == "title", "codex_back -> title")

	# Help pages
	_press("title_help")
	await _frames(1)
	_check(main.screen == "help" and main.help_page == 0, "title_help -> help page 0")
	_press("help_next")
	await _frames(1)
	_check(main.help_page == 1, "help_next -> page 1")
	_press("help_prev")
	await _frames(1)
	_check(main.help_page == 0, "help_prev -> page 0")
	_press("help_back")
	await _frames(1)
	_check(main.screen == "title", "help_back -> title")

	# Daily
	_press("title_daily")
	await _frames(2)
	_check(main.screen == "daily" and _has_button("daily_start") and _has_button("daily_back"), "title_daily -> daily")
	main.debug_seed = 55
	_press("daily_start")
	await _frames(1)
	_check(main.screen == "run" and main.engine.mode == "daily" and main.engine.max_hp == 74, "daily run uses base Vesper and ignores pacts")
	_press("pause_open")
	await _frames(1)
	_check(main.pause_modal, "pause modal opens")
	_check(_has_button("pause_resume") and _has_button("pause_abandon") and _has_button("pause_help") and _has_button("pause_title"), "pause modal buttons")
	_press("pause_help")
	await _frames(1)
	_check(main.screen == "help" and not main.pause_modal and main.help_return == "run", "pause_help -> help with run return")
	_press("help_back")
	await _frames(1)
	_check(main.screen == "run" and main.engine != null, "help_back returns to run")
	_press("pause_open")
	await _frames(1)
	_press("pause_resume")
	_check(not main.pause_modal, "pause_resume closes modal")
	_press("pause_open")
	await _frames(1)
	_press("pause_abandon")
	await _frames(1)
	_check(main.screen == "title" and main.engine == null, "pause_abandon -> title")

	# Settings toggles and double-tap reset
	_press("title_settings")
	await _frames(2)
	_check(main.screen == "settings" and _has_button("settings_toggle:music") and _has_button("settings_reset"), "settings screen")
	_press("settings_toggle:music")
	_check(not main.save.get_setting("music", true) and not main.save.get_setting("sfx", true), "sound toggle flips music and sfx")
	_press("settings_toggle:high_contrast")
	_check(main.save.get_setting("high_contrast", false), "high contrast toggle on")
	_press("settings_reset")
	_check(main.settings_reset_confirm, "first reset tap arms confirmation")
	_press("settings_reset")
	_check(int(main.save.data["crowns"]) == 0 and main.save.pact_level("blood") == 0, "second reset tap clears progress")
	_check(not main.save.get_setting("music", true) and main.save.get_setting("high_contrast", false), "reset keeps settings")
	_press("settings_back")
	await _frames(1)
	_check(main.screen == "title", "settings_back -> title")

	# Real pointer click path
	main.queue_redraw()
	await _frames(2)
	var found := false
	for b in main.buttons:
		if String(b["id"]) == "title_daily":
			main._on_press((b["rect"] as Rect2).get_center())
			found = true
			break
	_check(found, "pointer hit test finds daily button")
	await _frames(1)
	_check(main.screen == "daily", "pointer tap navigates to daily")

	print("SMOKE_UI checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
