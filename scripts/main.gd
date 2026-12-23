extends Control
## Bonewager: Crown of Dice — screens, input, flow and presentation.

const D = preload("res://scripts/data.gd")
const U = preload("res://scripts/ui_kit.gd")

var save: BoneSave
var engine: BoneEngine
var audio: BoneAudio
var screen := "title"
var selected_gambler := "vesper"
var mode := "wager"
var base_dir := ""

var buttons: Array = []
var stage_x := 0.0
var screen_oy := 0.0
var ui_time := 0.0
var toast_text := ""
var toast_t := 0.0
var banner_text := ""
var banner_color := "#ffc857"
var banner_t := 0.0

var daily_date := ""
var daily_yesterday := ""
var daily_status: Dictionary = {}

var help_page := 0
var help_return := "title"
var codex_tab := "relics"
var settings_reset_confirm := false
var settings_reset_t := 0.0

var pause_modal := false
var tutorial_active := false
var tutorial_step := 0
var result_summary: Dictionary = {}
var result_new: Dictionary = {}
var result_t := 0.0
var reward_t := 0.0
var run_elapsed := 0.0

var debug_seed := 0
var capture_mode := false
var save_path_override := ""
var _last_press_ms := -1
var _bg: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	capture_mode = OS.get_cmdline_user_args().has("--capture")
	_bg = ColorRect.new()
	_bg.color = U.C_DARK
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.z_index = -1
	add_child(_bg)
	audio = BoneAudio.new()
	audio.enabled = not capture_mode
	add_child(audio)
	if save_path_override != "":
		save = BoneSave.new(save_path_override)
	else:
		save = BoneSave.new()
	save.load_save()
	if save.gambler_unlocked(String(save.data.get("last_gambler", "vesper"))):
		selected_gambler = String(save.data.get("last_gambler", "vesper"))
	_apply_audio()
	refresh_daily()
	screen = "title"
	audio.set_track("menu")


func _apply_audio() -> void:
	if audio != null:
		audio.apply_settings(save.get_setting("music", true), save.get_setting("sfx", true))


func refresh_daily() -> void:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	daily_date = "%04d-%02d-%02d" % [int(now["year"]), int(now["month"]), int(now["day"])]
	var unix_now: int = int(Time.get_unix_time_from_datetime_dict(now))
	var y: Dictionary = Time.get_datetime_dict_from_unix_time(unix_now - 86400)
	daily_yesterday = "%04d-%02d-%02d" % [int(y["year"]), int(y["month"]), int(y["day"])]
	daily_status = save.daily_status(daily_date, daily_yesterday)


func _process(delta: float) -> void:
	ui_time += delta
	run_elapsed += delta
	if toast_t > 0.0:
		toast_t = max(0.0, toast_t - delta)
	if banner_t > 0.0:
		banner_t = max(0.0, banner_t - delta)
	if result_t >= 0.0:
		result_t += delta
	if reward_t >= 0.0:
		reward_t += delta
	if settings_reset_t > 0.0:
		settings_reset_t -= delta
		if settings_reset_t <= 0.0:
			settings_reset_confirm = false
	queue_redraw()


func toast(txt: String) -> void:
	toast_text = txt
	toast_t = 2.0


func banner(txt: String, color_hex: String = "#ffc857") -> void:
	banner_text = txt
	banner_color = color_hex
	banner_t = 1.6


func P(x: float, y: float) -> Vector2:
	return Vector2(stage_x + x, screen_oy + y)


func R(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(stage_x + x, screen_oy + y, w, h)


func _btn(id: String, rect: Rect2, label: String, style: String = "ghost", fs: int = 12) -> void:
	buttons.append({"id": id, "rect": rect, "label": label, "style": style, "fs": fs})


func _draw() -> void:
	buttons.clear()
	stage_x = maxf(0.0, (size.x - 360.0) * 0.5)
	screen_oy = maxf(0.0, (size.y - 640.0) * 0.5)
	var accent := U.C_GOLD
	match screen:
		"run":
			accent = Color(String(D.act(engine.act)["color"])) if engine != null else U.C_GOLD
		"daily":
			accent = U.C_TEAL
		"vault":
			accent = U.C_GOLD
		"codex":
			accent = U.C_VIOLET
		"prepare":
			accent = Color(String(D.gambler(selected_gambler)["palette"]))
		"result":
			accent = U.C_GOLD if bool(result_summary.get("victory", false)) else U.C_GARNET
	U.draw_backdrop(self, size, ui_time, accent, screen == "result" and not bool(result_summary.get("victory", false)))
	# decorative stage rails
	draw_line(P(0.5, -8), P(0.5, 648), U.col(accent, 0.16), 1.0)
	draw_line(P(359.5, -8), P(359.5, 648), U.col(accent, 0.16), 1.0)
	if save.get_setting("high_contrast", false):
		draw_rect(Rect2(0, 0, size.x, size.y), U.col("#000000", 0.12))
	match screen:
		"title": _draw_title()
		"prepare": _draw_prepare()
		"run": _draw_run()
		"reward": _draw_reward()
		"result": _draw_result()
		"vault": _draw_vault()
		"codex": _draw_codex()
		"daily": _draw_daily()
		"help": _draw_help()
		"settings": _draw_settings()
	if pause_modal:
		_draw_pause_modal()
	if toast_t > 0.0:
		_draw_toast()


func _draw_toast() -> void:
	var a: float = clampf(toast_t / 0.25, 0.0, 1.0)
	var w := 280.0
	var lines: Array = U.wrap_lines("semibold", toast_text, 11, w - 28)
	var h: float = 20.0 + lines.size() * 15.0
	var rect := R(180.0 - w * 0.5, 548.0 - h, w, h)
	U.panel(self, rect, U.col("#171022", 0.96 * a), 10, U.col("#ffc857", 0.55 * a), 1, true)
	var yy := rect.position.y + 10.0
	for line in lines:
		U.text(self, "semibold", Vector2(rect.position.x, yy), String(line), 11, U.col(U.C_IVORY, a), HORIZONTAL_ALIGNMENT_CENTER, w)
		yy += 15.0


func _emblem(center: Vector2, s: float, accent: Color = U.C_GOLD) -> void:
	U.glow(self, center, 86.0 * s, accent, 0.22, 6)
	draw_arc(center, 63.0 * s, 0, TAU, 52, U.col(accent, 0.28), maxf(1.0, 1.2 * s), true)
	draw_arc(center, 57.0 * s, -0.5, 1.1, 24, U.col(accent, 0.6), maxf(1.0, 1.6 * s), true)
	draw_arc(center, 55.0 * s, PI - 0.5, PI + 1.1, 24, U.col(accent, 0.42), maxf(1.0, 1.4 * s), true)
	for k in range(12):
		var a: float = float(k) / 12.0 * TAU + 0.13
		U.diamond(self, center + Vector2.from_angle(a) * 63.0 * s, 2.3 * s, U.col(accent, 0.8 if k % 3 == 0 else 0.35))
	# crowned die
	var dr := Rect2(center + Vector2(-34, -26) * s, Vector2(68, 68) * s)
	U.die(self, dr, 5, true, false)
	U.crown(self, center + Vector2(0, -44) * s, 0.9 * s, accent, true)
	# flanking coins
	U.coin(self, center + Vector2(-55, 30) * s, 0.72 * s, U.C_GOLD)
	U.coin(self, center + Vector2(56, 26) * s, 0.56 * s, U.C_TEAL)


func _draw_title() -> void:
	_emblem(P(180, 88), 1.0, U.C_GOLD)
	U.text_shadow(self, "bold", P(40, 156), "BONEWAGER", 34, U.C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 280)
	U.text(self, "bold", P(40, 194), "C R O W N   O F   D I C E", 10, U.C_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 280)
	U.text(self, "regular", P(40, 214), "Roll bones. Break fate.", 11, U.col("#d8c9ae"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	# record chip
	var best: Dictionary = save.data["best"]
	var rec := "BEST %d  ·  %d WINS  ·  %d CROWNS" % [int(best.get("score", 0)), int(best.get("victories", 0)), int(save.data.get("crowns", 0))]
	U.pill(self, R(36, 236, 288, 22), U.col("#1a1428", 0.9), U.col(U.C_GOLD, 0.36), 1)
	U.text(self, "semibold", P(36, 240), rec, 9, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 288)
	var y := 270.0
	var defs := [
		["title_begin", "BEGIN WAGER", "primary"],
		["title_daily", "DAILY WAGER  ·  STREAK %d" % int(daily_status.get("streak", 0)), "goldline"],
		["title_vault", "THE VAULT", "teal"],
		["title_codex", "CODEX", "ghost"],
		["title_help", "HOW TO PLAY", "ghost"],
		["title_settings", "SETTINGS", "ghost"],
	]
	for d in defs:
		var r := R(40, y, 280, 38)
		U.draw_button(self, r, String(d[1]), String(d[2]), false, 13)
		_btn(String(d[0]), r, String(d[1]), String(d[2]), 13)
		y += 44.0
	# achievements
	var achs: Array = D.ACHIEVEMENTS.keys()
	var ax := 64.0
	for aid in achs:
		var got: bool = bool(save.data["achievements"].get(aid, false))
		var ac := U.C_GOLD if got else U.col("#5d566c")
		draw_circle(P(ax, 548), 13.0, U.col("#140f21", 0.9))
		draw_arc(P(ax, 548), 13.0, 0, TAU, 24, U.col(ac, 0.8), 1.2, true)
		match String(aid):
			"first_blood": U.stance_icon(self, P(ax, 548), 10.0, "sword", ac)
			"crownbreaker": U.crown(self, P(ax, 549), 0.26, ac, false)
			"fate_spinner": U.star(self, P(ax, 548), 7.5, 5, 0.45, ac)
			"relic_hunter": U.diamond(self, P(ax, 548), 6.0, ac)
		ax += 77.0
	U.text(self, "regular", P(40, 574), "Paid once  ·  Offline  ·  No ads  ·  No IAP", 9, U.col("#8f8598"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	U.text(self, "regular", P(40, 606), "v%s  ·  iPhone & iPad" % D.VERSION, 8, U.col("#6f677d"), HORIZONTAL_ALIGNMENT_CENTER, 280)


func _draw_prepare() -> void:
	U.header(self, stage_x, screen_oy + 16, "CHOOSE YOUR GAMBLER", "Every hand is a weapon. Pick who holds the dice.", U.C_GOLD)
	var y := 96.0
	for gid in D.GAMBLER_ORDER:
		var g: Dictionary = D.gambler(gid)
		var unlocked: bool = save.gambler_unlocked(gid)
		var sel: bool = gid == selected_gambler
		var pc := Color(String(g["palette"]))
		var rect := R(14, y, 332, 112)
		U.panel(self, rect, U.col("#1a1329", 0.95), 12, U.col(pc, 0.85 if sel else 0.28), 2 if sel else 1, sel)
		U.gambler_portrait(self, P(60, y + 54), 0.72, String(gid), not unlocked, ui_time)
		U.text(self, "bold", P(106, y + 10), String(g["name"]), 16, U.C_IVORY if unlocked else U.C_MUTED)
		U.text(self, "semibold", P(106, y + 32), String(g["epithet"]), 10, U.col(pc, 0.95 if unlocked else 0.5))
		U.para(self, "regular", P(106, y + 50), String(g["trait"]), 10, U.col("#d8c9ae" if unlocked else "#7d7689"), 226, 13, HORIZONTAL_ALIGNMENT_LEFT, 2)
		if unlocked:
			var stats := "%d HP  ·  %d REROLLS" % [int(g["hp"]), int(g["rerolls"])]
			U.pill(self, R(106, y + 82, 146, 18), U.col(pc, 0.14), U.col(pc, 0.45), 1)
			U.text(self, "bold", P(106, y + 84), stats, 8, U.col(pc, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 146)
		else:
			U.pill(self, R(106, y + 82, 168, 18), U.col("#2b2438"), U.col("#8d8b98", 0.5), 1)
			U.text(self, "semibold", P(106, y + 84), "LOCKED  ·  " + save.unlock_requirement_text(gid).to_upper(), 8, U.col("#cfc5d8"), HORIZONTAL_ALIGNMENT_CENTER, 168)
		if sel:
			U.pill(self, R(292, y + 10, 44, 18), U.col("#ffc857"), U.col("#fff2c4"), 1)
			U.text(self, "bold", P(292, y + 12), "PICKED", 7, U.col("#211509"), HORIZONTAL_ALIGNMENT_CENTER, 44)
		_btn("gambler:" + String(gid), rect, "", "ghost", 10)
		y += 122.0
	var note := "Pacts from the Vault apply to standard Wagers. Daily Wager uses Vesper only, with no Pacts."
	U.para(self, "regular", P(24, 476), note, 9, U.col("#9e93ac"), 312, 13, HORIZONTAL_ALIGNMENT_CENTER, 2)
	var start_r := R(36, 530, 288, 46)
	U.draw_button(self, start_r, "START THE WAGER" if mode != "daily" else "START DAILY WAGER", "primary", false, 14)
	_btn("prepare_start", start_r, "START", "primary", 14)
	var back_r := R(96, 586, 168, 32)
	U.draw_button(self, back_r, "BACK", "ghost", false, 11)
	_btn("back_title", back_r, "BACK", "ghost", 11)


func _draw_run() -> void:
	if engine == null:
		return
	var e: BoneEngine = engine
	var act_def: Dictionary = D.act(e.act)
	var enemy_def: Dictionary = D.enemy(e.enemy_id)
	var ec := Color(String(enemy_def["palette"]))
	var is_boss: bool = bool(enemy_def["boss"])
	# top bar
	U.text(self, "bold", P(14, 8), "%s  ·  FIGHT %d/%d" % [String(act_def["name"]), e.step + 1, D.STEPS_PER_ACT], 10, U.col("#ffe4a3"))
	U.text(self, "semibold", P(170, 9), "TURN %d" % e.turn, 9, U.col("#b8acc6"), HORIZONTAL_ALIGNMENT_RIGHT, 142)
	var pause_r := R(318, 6, 32, 26)
	U.panel(self, pause_r, U.col("#161022", 0.9), 7, U.col("#8d7ca8", 0.5), 1)
	draw_line(P(330, 14), P(330, 24), U.C_IVORY, 2.2)
	draw_line(P(337, 14), P(337, 24), U.C_IVORY, 2.2)
	_btn("pause_open", pause_r, "", "ghost", 9)
	# enemy card
	U.panel(self, R(12, 32, 336, 152), U.col("#171123", 0.95), 14, U.col(ec, 0.45), 1, true)
	U.enemy_portrait(self, P(76, 108), 1.22 if not is_boss else 1.32, e.enemy_id, ui_time)
	U.text(self, "bold", P(126, 40), String(enemy_def["name"]).to_upper(), 15, U.C_IVORY)
	if is_boss:
		U.pill(self, R(126, 62, 46, 16), U.col(ec, 0.22), U.col(ec, 0.8), 1)
		U.text(self, "bold", P(126, 64), "BOSS", 8, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 46)
		U.text(self, "regular", P(180, 66), String(act_def["title"]), 9, U.col("#b9aacb"))
	else:
		U.text(self, "regular", P(126, 65), String(act_def["title"]).to_upper(), 9, U.col("#a99bbd"))
	U.hp_bar(self, R(126, 84, 208, 16), float(e.enemy_hp), float(e.enemy_max_hp), ec, "%d / %d" % [e.enemy_hp, e.enemy_max_hp])
	var intent: Dictionary = e.current_intent()
	var ic := U.C_GARNET if (String(intent["t"]) == "attack" or String(intent["t"]) == "drain") else (U.C_TEAL if String(intent["t"]) == "guard" else U.C_VIOLET)
	U.pill(self, R(126, 106, 160, 26), U.col(ic, 0.14), U.col(ic, 0.62), 1)
	U.intent_icon(self, P(142, 119), 9.0, String(intent["icon"]), ic)
	U.text(self, "bold", P(156, 110), String(intent["label"]), 11, U.col("#fff1dc"))
	if e.enemy_block > 0:
		U.pill(self, R(294, 106, 40, 26), U.col("#16323a"), U.col(U.C_TEAL, 0.75), 1)
		U.text(self, "bold", P(294, 110), "BLK %d" % e.enemy_block, 9, U.col("#d9fffb"), HORIZONTAL_ALIGNMENT_CENTER, 40)
	if e.enemy_strength > 0 or e.enemy_phase2:
		U.text(self, "semibold", P(126, 136), "POWER +%d%s" % [e.enemy_strength, "  ·  PHASE II" if e.enemy_phase2 else ""], 9, U.col("#ffb7c2"))
	# player HUD
	U.panel(self, R(12, 190, 336, 56), U.col("#171123", 0.95), 12, U.col("#655583", 0.5), 1)
	var g: Dictionary = D.gambler(e.gambler_id)
	var gpc := Color(String(g["palette"]))
	U.gambler_portrait(self, P(40, 218), 0.46, e.gambler_id, false, ui_time)
	U.text(self, "bold", P(72, 194), String(g["name"]), 11, U.C_IVORY)
	U.hp_bar(self, R(72, 209, 158, 15), float(e.hp), float(e.max_hp), U.C_GARNET, "%d / %d" % [e.hp, e.max_hp])
	U.pill(self, R(238, 207, 48, 23), U.col("#123033"), U.col(U.C_TEAL, 0.7), 1)
	U.text(self, "bold", P(238, 211), "BLK %d" % e.block, 11, U.col("#d9fffb"), HORIZONTAL_ALIGNMENT_CENTER, 48)
	# Fate bar 10 pips
	U.text(self, "semibold", P(72, 228), "FATE", 9, U.col("#d8c9ae"))
	for k in range(D.FATE_MAX):
		var fill: bool = k < e.fate
		var px := 110.0 + float(k) * 12.6
		U.diamond(self, P(px, 236), 4.0, U.C_VIOLET if fill else U.col("#3b3150"))
		if fill:
			U.diamond(self, P(px - 0.8, 235.2), 1.4, U.col("#fff2fd"))
	U.text(self, "bold", P(238, 228), "%d/10" % e.fate, 10, U.col("#d7b5ff"), HORIZONTAL_ALIGNMENT_RIGHT, 50)
	# relics mini row label in dice panel
	# dice panel
	U.panel(self, R(12, 252, 336, 126), U.col("#171123", 0.96), 14, U.col("#5b4b7a", 0.55), 1, true)
	if e.phase == "resolve":
		_draw_resolve_panel(e)
	else:
		U.text(self, "semibold", P(24, 257), "YOUR ROLL", 11, U.col("#bfb2d0"))
		U.text(self, "semibold", P(200, 257), "REROLLS: %d" % e.rerolls_left, 11, U.C_TEAL if e.rerolls_left > 0 else U.col("#8a8098"), HORIZONTAL_ALIGNMENT_RIGHT, 136)
		var die_w := 50.0
		var gap := 7.0
		var total := 5 * die_w + 4 * gap
		var x0 := 12.0 + (336.0 - total) * 0.5
		for i in range(D.RUN_DICE):
			var dr := R(x0 + float(i) * (die_w + gap), 278, die_w, die_w)
			U.die(self, dr, int(e.dice[i]), bool(e.held[i]))
			_btn("die:%d" % i, dr, "", "ghost", 9)
		var hand: Dictionary = e.evaluate(e.dice)
		var hc := Color(String(hand["color"]))
		var prev: Dictionary = e.preview_hand()
		var line := "%s  ·  %d DMG  ·  %d BLOCK" % [String(hand["name"]), int(prev["damage"]), int(prev["block"])]
		if int(prev["heal"]) > 0:
			line += "  ·  +%d HP" % int(prev["heal"])
		U.pill(self, R(46, 342, 268, 26), U.col(hc, 0.13), U.col(hc, 0.5), 1)
		U.text(self, "bold", P(46, 347), line, 11, U.col("#fff1dc"), HORIZONTAL_ALIGNMENT_CENTER, 268)
	# stance row
	if e.phase == "roll" or e.phase == "resolve":
		for si in range(D.STANCE_ORDER.size()):
			var sid := String(D.STANCE_ORDER[si])
			var sd: Dictionary = D.STANCES[sid]
			var sel := sid == e.stance and e.phase == "roll"
			var sc := Color(String(sd["color"]))
			var sr := R(12.0 + float(si) * 114.0, 386, 108, 62)
			U.panel(self, sr, U.col("#1a1329", 0.96), 10, U.col(sc, 0.86 if sel else 0.3), 2 if sel else 1, sel)
			U.stance_icon(self, P(sr.position.x - stage_x + 28, 417 - screen_oy), 13.0, String(sd["glyph"]), sc)
			U.text(self, "bold", P(sr.position.x - stage_x + 46, 394), String(sd["name"]), 11, U.C_IVORY)
			var pv: Dictionary = e.preview_hand(sid)
			U.text(self, "bold", P(sr.position.x - stage_x + 46, 412), "%d DMG" % int(pv["damage"]), 10, U.col("#ffb7c2"))
			U.text(self, "bold", P(sr.position.x - stage_x + 46, 426), "%d BLK" % int(pv["block"]), 10, U.col("#b7f2ed"))
			_btn("stance:" + sid, sr, "", "ghost", 9)
	if e.phase == "roll":
		var roll_r := R(24, 458, 148, 46)
		var roll_ok: bool = e.rerolls_left > 0
		U.draw_button(self, roll_r, ("ROLL  (%d)" % e.rerolls_left) if roll_ok else "NO REROLLS", "teal" if roll_ok else "ghost", false, 13)
		if roll_ok:
			_btn("roll", roll_r, "ROLL", "teal", 13)
		var play_r := R(188, 458, 148, 46)
		U.draw_button(self, play_r, "PLAY HAND", "primary", false, 13)
		_btn("play", play_r, "PLAY", "primary", 13)
		var hint := _hint_line(e)
		U.text(self, "regular", P(22, 506), hint, 10, U.col("#a99bbd"), HORIZONTAL_ALIGNMENT_CENTER, 316)
	elif e.phase == "resolve":
		var next_r := R(24, 458, 312, 46)
		U.draw_button(self, next_r, "NEXT TURN", "primary", false, 14)
		_btn("next_turn", next_r, "NEXT TURN", "primary", 14)
	# relics row
	U.text(self, "semibold", P(14, 527), "RELICS %d/12" % e.relics.size(), 9, U.col("#a99bbd"))
	if e.relics.is_empty():
		U.text(self, "regular", P(104, 527), "Win a fight to claim one.", 9, U.col("#7d748c"))
	else:
		for i in range(min(e.relics.size(), 7)):
			var rid := String(e.relics[i])
			var rd: Dictionary = D.relic(rid)
			U.relic_icon(self, P(88.0 + float(i) * 31.0, 550), 12.0, rid, Color(String(rd["palette"])))
	# tutorial overlay
	if tutorial_active and e.phase == "roll" and not pause_modal:
		var tip := ""
		if tutorial_step == 0:
			tip = "1/2  ·  Tap a die to HOLD it, then tap ROLL to reroll."
		else:
			tip = "2/2  ·  Read the enemy intent, pick a STANCE, then PLAY HAND."
		var tr := R(18, 584, 324, 36)
		U.panel(self, tr, U.col("#2b1e14", 0.98), 10, U.col("#ffc857", 0.85), 1, true)
		U.text(self, "bold", P(24, 594), tip, 10, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 312)
		# highlight ring
		if tutorial_step == 0:
			draw_arc(P(180, 330), 146.0, PI * 0.05, PI * 0.95, 24, U.col("#ffc857", 0.55 + 0.25 * sin(ui_time * 4.0)), 2.0, true)
		else:
			draw_arc(P(180, 417), 168.0, 0.15, PI - 0.15, 24, U.col("#ffc857", 0.55 + 0.25 * sin(ui_time * 4.0)), 2.0, true)
	elif not tutorial_active and e.phase == "roll":
		U.text(self, "regular", P(14, 591), String(D.TIPS[(int(ui_time) / 6) % D.TIPS.size()]), 9, U.col("#7f758f"), HORIZONTAL_ALIGNMENT_CENTER, 332)


func _hint_line(e: BoneEngine) -> String:
	var intent: Dictionary = e.current_intent()
	var t := String(intent["t"])
	if t == "attack" or t == "drain":
		var inc := int(intent["value"])
		var pv: Dictionary = e.preview_hand(e.stance)
		if int(pv["block"]) >= inc:
			return "Incoming %d · %s fully blocks." % [inc, String(D.STANCES[e.stance]["name"])]
		return "Incoming %d · %s leaves %d through." % [inc, String(D.STANCES[e.stance]["name"]), inc - int(pv["block"])]
	if t == "guard":
		return "Enemy guards %d · big hands break it." % int(intent["value"])
	if t == "charge":
		return "Enemy gathers power · next hit +50%."
	return "Enemy gains Power · strike now."


func _draw_resolve_panel(e: BoneEngine) -> void:
	var lr: Dictionary = e.last_result
	if lr.is_empty():
		return
	var hc := U.col(String(lr.get("hand_color", "#ffc857")), 0.45)
	U.text(self, "semibold", P(24, 260), "HAND RESOLVED", 9, U.col("#bfb2d0"))
	U.text_shadow(self, "bold", P(40, 274), String(lr.get("hand", "")), 24, Color(String(lr.get("hand_color", "#ffc857"))), HORIZONTAL_ALIGNMENT_CENTER, 280)
	var line := "%d DAMAGE  ·  +%d BLOCK" % [int(lr.get("raw_damage", 0)), int(lr.get("block_gain", 0))]
	if int(lr.get("heal", 0)) > 0:
		line += "  ·  +%d HP" % int(lr.get("heal", 0))
	U.text(self, "bold", P(24, 310), line, 11, U.col("#fff1dc"), HORIZONTAL_ALIGNMENT_CENTER, 312)
	var sub := ""
	if int(lr.get("fate_triggered", 0)) > 0:
		sub = "CROWNBREAK!  +%d BONUS DAMAGE" % int(lr.get("crown_damage", 0))
	elif int(lr.get("heal", 0)) > 0:
		sub = "Warm wax knits %d HP." % int(lr.get("heal", 0))
	else:
		var ei: Dictionary = lr.get("enemy_intent", {})
		if not ei.is_empty():
			if int(lr.get("player_damage", 0)) > 0:
				sub = "Enemy answers: %s  ·  you take %d" % [String(ei.get("label", "")), int(lr.get("player_damage", 0))]
			elif int(lr.get("blocked", 0)) > 0:
				sub = "Enemy: %s  ·  fully blocked" % String(ei.get("label", ""))
			else:
				sub = "Enemy: %s" % String(ei.get("label", ""))
	if sub != "":
		U.text(self, "semibold", P(24, 330), sub, 9, U.col("#ffd166") if int(lr.get("fate_triggered", 0)) > 0 else U.col("#c8bad9"), HORIZONTAL_ALIGNMENT_CENTER, 312)
	var ehp := "Enemy HP %d/%d" % [e.enemy_hp, e.enemy_max_hp]
	if e.enemy_block > 0:
		ehp += "  ·  BLOCK %d" % e.enemy_block
	U.text(self, "regular", P(24, 348), ehp, 8, U.col("#9f93b3"), HORIZONTAL_ALIGNMENT_CENTER, 312)


func _draw_reward() -> void:
	if engine == null:
		return
	var a: Dictionary = D.act(engine.act)
	U.header(self, stage_x, screen_oy + 16, "CLAIM A RELIC", "%s CLEARED  ·  CHOOSE ONE" % String(a["title"]), Color(String(a["color"])))
	U.gambler_portrait(self, P(42, 102), 0.46, engine.gambler_id, false, ui_time)
	U.hp_bar(self, R(76, 92, 160, 14), float(engine.hp), float(engine.max_hp), U.C_GARNET, "%d / %d HP" % [engine.hp, engine.max_hp])
	U.text(self, "semibold", P(242, 96), "%d CROWNS BANKED" % int(save.data.get("crowns", 0)), 8, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_RIGHT, 96)
	var y := 132.0
	for i in range(engine.rewards.size()):
		var r: Dictionary = engine.rewards[i]
		var pc := Color(String(r.get("palette", "#ffc857")))
		var rect := R(14, y, 332, 100)
		var pulse: float = 0.35 + 0.2 * sin(ui_time * 3.0 + float(i))
		U.panel(self, rect, U.col("#1a1329", 0.97), 13, U.col(pc, 0.42 + 0.1 * pulse), 1, true)
		U.relic_icon(self, P(56, y + 50), 29.0, String(r.get("icon", "crown")), pc)
		U.text(self, "bold", P(102, y + 12), String(r["name"]).to_upper(), 13, U.C_IVORY)
		var tag := "RELIC" if String(r["type"]) == "relic" else "BOON"
		U.pill(self, R(282, y + 12, 48, 16), U.col(pc, 0.18), U.col(pc, 0.55), 1)
		U.text(self, "bold", P(282, y + 14), tag, 7, U.col(pc, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 48)
		U.para(self, "regular", P(102, y + 36), String(r["desc"]), 10, U.col("#d4c6e0"), 220, 14, HORIZONTAL_ALIGNMENT_LEFT, 3)
		U.text(self, "semibold", P(102, y + 80), "TAP TO TAKE", 8, U.col(pc, 0.9))
		_btn("reward:%d" % i, rect, "", "ghost", 10)
		y += 110.0
	U.text(self, "regular", P(30, 474), "One relic joins you for the rest of this wager.", 9, U.col("#9e93ac"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	# current relics
	U.text(self, "semibold", P(14, 506), "HELD RELICS  %d" % engine.relics.size(), 8, U.col("#a99bbd"))
	if engine.relics.is_empty():
		U.text(self, "regular", P(104, 506), "Your first relic.", 8, U.col("#7d748c"))
	else:
		for i in range(min(engine.relics.size(), 8)):
			var rid := String(engine.relics[i])
			var rd: Dictionary = D.relic(rid)
			U.relic_icon(self, P(86.0 + float(i) * 31.0, 540), 14.0, rid, Color(String(rd["palette"])))
	U.text(self, "regular", P(30, 590), "Every relic is a rule-breaker. Build around the hands you roll.", 8, U.col("#7f758f"), HORIZONTAL_ALIGNMENT_CENTER, 300)


func _draw_result() -> void:
	var sum: Dictionary = result_summary
	var won: bool = bool(sum.get("victory", false))
	var accent := U.C_GOLD if won else U.C_GARNET
	# emblem
	if won:
		U.crown(self, P(180, 58), 1.0, U.C_GOLD, true)
	else:
		U.glow(self, P(180, 58), 48, U.C_GARNET, 0.2, 5)
		U.die(self, R(150, 34, 60, 60), 1, false, true)
		U.crown(self, P(180, 42), 0.7, U.col("#7a3e49"), false)
		draw_line(P(138, 74), P(222, 74), U.col(U.C_GARNET, 0.8), 2.0)
	U.text_shadow(self, "bold", P(40, 102), "VICTORY" if won else "DEFEAT", 30, accent, HORIZONTAL_ALIGNMENT_CENTER, 280)
	var sub := ""
	if String(sum.get("mode", "wager")) == "daily":
		sub = "DAILY WAGER  ·  %s  ·  STREAK %d" % [String(sum.get("date", "")), int(daily_status.get("streak", 0))]
	else:
		sub = "%s  ·  REACHED ACT %s" % [String(D.gambler(String(sum.get("gambler", "vesper")))["name"]), _roman(int(sum.get("act_reached", 1)))]
	U.text(self, "semibold", P(30, 140), sub, 9, U.col("#ffd98e") if won else U.col("#ffb1bd"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	# score
	U.panel(self, R(100, 160, 160, 54), U.col("#1a1329", 0.96), 12, U.col(accent, 0.55), 1, true)
	U.text(self, "semibold", P(100, 166), "SCORE", 8, U.col("#a99bbd"), HORIZONTAL_ALIGNMENT_CENTER, 160)
	U.text_shadow(self, "bold", P(100, 180), _num(int(sum.get("score", 0))), 24, U.C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 160)
	# stats panel
	U.panel(self, R(14, 224, 332, 124), U.col("#171123", 0.95), 12, U.col("#5d4e7a", 0.5), 1)
	var rows := [
		["ENCOUNTERS CLEARED", "%d / 9" % int(sum.get("encounters_cleared", 0))],
		["BOSSES BROKEN", "%d / 3" % int(sum.get("bosses_defeated", 0))],
		["HANDS PLAYED", str(int(sum.get("hands_played", 0)))],
		["DAMAGE DEALT", str(int(sum.get("damage_dealt", 0)))],
		["CROWNBREAKS", str(int(sum.get("fates_triggered", 0)))],
		["HP REMAINING", "%d / %d" % [int(sum.get("hp", 0)), int(sum.get("max_hp", 0))]],
	]
	for i in range(rows.size()):
		var colx: float = 24.0 + float(i % 2) * 158.0
		var rowy: float = 234.0 + float(i / 2) * 35.0
		U.text(self, "semibold", P(colx, rowy), String(rows[i][0]), 8, U.col("#a99bbd"))
		U.text(self, "bold", P(colx, rowy + 12), String(rows[i][1]), 14, U.C_IVORY)
	# crowns earned
	var cr := R(40, 356, 280, 38)
	U.panel(self, cr, U.col("#22190f", 0.96), 10, U.col(U.C_GOLD, 0.6), 1)
	U.coin(self, P(62, 375), 0.95, U.C_GOLD)
	U.text(self, "bold", P(84, 366), "+%d CROWNS EARNED" % int(sum.get("crowns", 0)), 11, U.col("#ffe4a3"))
	U.text(self, "semibold", P(208, 367), "BANK %d" % int(save.data.get("crowns", 0)), 9, U.col("#d8c9ae"), HORIZONTAL_ALIGNMENT_RIGHT, 100)
	# relic row
	var rel: Array = sum.get("relics", [])
	U.text(self, "semibold", P(16, 402), "RELICS HELD  %d" % rel.size(), 8, U.col("#a99bbd"))
	if rel.is_empty():
		U.text(self, "regular", P(122, 402), "None this wager.", 8, U.col("#7d748c"))
	else:
		for i in range(min(rel.size(), 8)):
			var rid := String(rel[i])
			var rd: Dictionary = D.relic(rid)
			U.relic_icon(self, P(88.0 + float(i) * 30.0, 424), 12.5, rid, Color(String(rd["palette"])))
	# new unlocks line
	var unlock_line := _new_unlock_line()
	if unlock_line != "":
		U.text(self, "semibold", P(20, 444), unlock_line, 9, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	U.text(self, "semibold", P(20, 462), save.next_pact_goal(), 9, U.col("#c8bad9"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	# buttons
	var again_label := "RETRY DAILY" if String(sum.get("mode", "wager")) == "daily" else "WAGER AGAIN"
	var again_r := R(40, 488, 280, 46)
	U.draw_button(self, again_r, again_label, "primary", false, 14)
	_btn("result_again", again_r, again_label, "primary", 14)
	var vault_r := R(40, 542, 136, 36)
	U.draw_button(self, vault_r, "THE VAULT", "teal", false, 11)
	_btn("result_vault", vault_r, "THE VAULT", "teal", 11)
	var title_r := R(184, 542, 136, 36)
	U.draw_button(self, title_r, "TITLE", "ghost", false, 11)
	_btn("result_title", title_r, "TITLE", "ghost", 11)
	U.text(self, "regular", P(30, 596), "Every wager earns Crowns for permanent Pacts.", 8, U.col("#7f758f"), HORIZONTAL_ALIGNMENT_CENTER, 300)


func _num(n: int) -> String:
	var raw := str(maxi(0, n))
	var out := ""
	var count := 0
	for i in range(raw.length() - 1, -1, -1):
		out = raw[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out


func _roman(n: int) -> String:
	return ["I", "II", "III", "IV"][clampi(n - 1, 0, 3)]


func _new_unlock_line() -> String:
	var parts: Array = []
	for gid in result_new.get("gamblers", []):
		parts.append("%s unlocked" % String(D.gambler(String(gid))["name"]))
	for aid in result_new.get("achievements", []):
		parts.append("Achievement: %s" % String(D.ACHIEVEMENTS[aid]["name"]))
	if parts.is_empty():
		return ""
	return "  ·  ".join(parts)


func _draw_vault() -> void:
	U.header(self, stage_x, screen_oy + 16, "THE VAULT", "Permanent Pacts. Every wager feeds the next.", U.C_GOLD)
	U.pill(self, R(226, 24, 120, 26), U.col("#2a1f13", 0.96), U.col(U.C_GOLD, 0.6), 1)
	U.coin(self, P(244, 37), 0.7, U.C_GOLD)
	U.text(self, "bold", P(258, 31), "%d CROWNS" % int(save.data.get("crowns", 0)), 10, U.col("#ffe4a3"))
	var y := 86.0
	for id in D.PACTS_ORDER:
		var p: Dictionary = D.pact(id)
		var pc := Color(String(p["palette"]))
		var lv := save.pact_level(id)
		var cost := save.pact_cost(id)
		U.panel(self, R(12, y, 336, 70), U.col("#171123", 0.96), 11, U.col(pc, 0.35), 1)
		U.relic_icon(self, P(40, y + 35), 20.0, String(p["icon"]), pc)
		U.text(self, "bold", P(70, y + 8), String(p["name"]), 11, U.C_IVORY)
		U.text(self, "regular", P(70, y + 24), String(p["desc"]), 8, U.col("#b8acc6"))
		for k in range(D.PACT_MAX):
			var filled: bool = k < lv
			U.diamond(self, P(76.0 + float(k) * 15.0, y + 51), 4.0, pc if filled else U.col("#3b3150"))
		if cost < 0:
			U.pill(self, R(268, y + 21, 66, 28), U.col(pc, 0.18), U.col(pc, 0.55), 1)
			U.text(self, "bold", P(268, y + 30), "MAX", 9, U.col(pc), HORIZONTAL_ALIGNMENT_CENTER, 66)
		else:
			var can: bool = int(save.data.get("crowns", 0)) >= cost
			var br := R(256, y + 19, 82, 32)
			U.draw_button(self, br, "%d CROWNS" % cost, "goldline" if can else "ghost", false, 8)
			_btn("vault_buy:" + String(id), br, "", "goldline" if can else "ghost", 8)
		y += 76.0
	U.text(self, "regular", P(30, 548), "Pacts apply to standard Wagers only. Daily Wager is always bare.", 8, U.col("#8f8598"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	var back_r := R(112, 580, 136, 34)
	U.draw_button(self, back_r, "BACK", "ghost", false, 11)
	_btn("vault_back", back_r, "BACK", "ghost", 11)


func _draw_codex() -> void:
	U.header(self, stage_x, screen_oy + 16, "CODEX", "Everything the crown remembers.", U.C_VIOLET)
	var tabs := [["relics", "RELICS"], ["bestiary", "BESTIARY"], ["gamblers", "GAMBLERS"]]
	for i in range(3):
		var tid := String(tabs[i][0])
		var sel: bool = codex_tab == tid
		var r := R(16.0 + float(i) * 112.0, 74, 104, 28)
		U.panel(self, r, U.col("#2a2042") if sel else U.col("#171123"), 8, U.col(U.C_VIOLET, 0.85 if sel else 0.35), 1)
		U.text(self, "bold", P(r.position.x - stage_x, 81), String(tabs[i][1]), 9, U.C_IVORY if sel else U.col("#a99bbd"), HORIZONTAL_ALIGNMENT_CENTER, 104)
		_btn("codex_tab:" + tid, r, "", "ghost", 9)
	if codex_tab == "relics":
		for i in range(D.RELIC_ORDER.size()):
			var rid := String(D.RELIC_ORDER[i])
			var r: Dictionary = D.relic(rid)
			var pc := Color(String(r["palette"]))
			var col_i := i % 2
			var row_i := i / 2
			var rect := R(14.0 + float(col_i) * 168.0, 112.0 + float(row_i) * 70.0, 160, 64)
			var seen: bool = save.data["compendium"]["relics"].has(rid)
			U.panel(self, rect, U.col("#171123", 0.95), 10, U.col(pc, 0.35 if seen else 0.15), 1)
			U.relic_icon(self, P(rect.position.x - stage_x + 26, 112.0 + float(row_i) * 70.0 + 27), 16.0, String(r["icon"]), pc if seen else U.col("#6f687a"))
			U.text(self, "bold", P(rect.position.x - stage_x + 48, rect.position.y - screen_oy + 8), String(r["name"]), 9, U.C_IVORY if seen else U.col("#a99bbd"))
			U.para(self, "regular", P(rect.position.x - stage_x + 48, rect.position.y - screen_oy + 22), String(r["desc"]), 8, U.col("#b8acc6"), 106, 10, HORIZONTAL_ALIGNMENT_LEFT, 3)
			if not seen:
				U.text(self, "semibold", P(rect.position.x - stage_x + 48, rect.position.y - screen_oy + 52), "UNSEEN", 7, U.col("#8a7f9c"))
	elif codex_tab == "bestiary":
		for i in range(D.ENEMY_ORDER.size()):
			var eid := String(D.ENEMY_ORDER[i])
			var e: Dictionary = D.enemy(eid)
			var pc2 := Color(String(e["palette"]))
			var col2 := i % 3
			var row2 := i / 3
			var rect2 := R(14.0 + float(col2) * 112.0, 112.0 + float(row2) * 88.0, 104, 82)
			var seen2: bool = bool(save.data["achievements"].get("first_blood", false)) or int(save.data["best"].get("act_reached", 0)) > int(e["act"])
			U.panel(self, rect2, U.col("#171123", 0.95), 9, U.col(pc2, 0.34 if seen2 else 0.18), 1)
			U.enemy_portrait(self, P(rect2.position.x - stage_x + 52, 112.0 + float(row2) * 88.0 + 28), 0.5, eid, ui_time)
			U.text(self, "bold", P(rect2.position.x - stage_x, rect2.position.y - screen_oy + 56), String(e["name"]), 8, U.C_IVORY if seen2 else U.col("#9186a3"), HORIZONTAL_ALIGNMENT_CENTER, 104)
			var tag := ("BOSS  ·  " if bool(e["boss"]) else "") + "ACT " + _roman(int(e["act"]) + 1)
			U.text(self, "semibold", P(rect2.position.x - stage_x, rect2.position.y - screen_oy + 68), tag, 7, U.col(pc2, 0.85 if seen2 else 0.45), HORIZONTAL_ALIGNMENT_CENTER, 104)
	else:
		var y2 := 112.0
		for gid in D.GAMBLER_ORDER:
			var g: Dictionary = D.gambler(gid)
			var pc3 := Color(String(g["palette"]))
			var unlocked: bool = save.gambler_unlocked(gid)
			U.panel(self, R(14, y2, 332, 124), U.col("#171123", 0.96), 11, U.col(pc3, 0.36), 1)
			U.gambler_portrait(self, P(58, y2 + 62), 0.7, String(gid), not unlocked, ui_time)
			U.text(self, "bold", P(104, y2 + 10), String(g["name"]), 14, U.C_IVORY if unlocked else U.C_MUTED)
			U.text(self, "semibold", P(104, y2 + 30), String(g["epithet"]), 9, U.col(pc3, 0.9 if unlocked else 0.45))
			U.para(self, "regular", P(104, y2 + 44), String(g["desc"]), 9, U.col("#c5b8d3"), 228, 12, HORIZONTAL_ALIGNMENT_LEFT, 2)
			U.para(self, "semibold", P(104, y2 + 76), String(g["trait"]), 8, U.col("#ffe4a3") if unlocked else U.col("#8f8598"), 228, 10, HORIZONTAL_ALIGNMENT_LEFT, 2)
			var st := "%d HP  ·  %d REROLLS" % [int(g["hp"]), int(g["rerolls"])]
			U.text(self, "bold", P(104, y2 + 100), st, 8, U.col(pc3) if unlocked else U.col("#7d7689"))
			if not unlocked:
				U.text(self, "semibold", P(230, y2 + 100), save.unlock_requirement_text(gid).to_upper(), 8, U.col("#ffb1bd"), HORIZONTAL_ALIGNMENT_RIGHT, 104)
			y2 += 134.0
	var back_r := R(112, 590, 136, 34)
	U.draw_button(self, back_r, "BACK", "ghost", false, 11)
	_btn("codex_back", back_r, "BACK", "ghost", 11)


func _draw_daily() -> void:
	U.header(self, stage_x, screen_oy + 16, "DAILY WAGER", String(daily_date), U.C_TEAL)
	var st: Dictionary = daily_status
	U.panel(self, R(20, 100, 320, 332), U.col("#151c24", 0.96), 16, U.col(U.C_TEAL, 0.42), 1, true)
	# calendar / crown
	U.glow(self, P(180, 168), 62, U.C_TEAL, 0.15, 5)
	U.crown(self, P(180, 164), 1.1, U.C_TEAL, true)
	U.text(self, "bold", P(40, 208), "%s" % daily_date, 22, U.C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 280)
	U.text(self, "semibold", P(40, 238), "SAME DICE FOR EVERY GAMBLER", 9, U.col("#8fe8ff"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	U.para(self, "regular", P(42, 262), "One seeded wager drawn from today's date. Vesper only. No Pacts, no advantage, no network — just your nerve against the same crown.", 10, U.col("#c5d6df"), 276, 14, HORIZONTAL_ALIGNMENT_CENTER, 4)
	# stats row
	var stats := [["STREAK", str(int(st.get("streak", 0))), "days"], ["DAILY BEST", _num(int(st.get("best", 0))), "score"], ["PLAYED", str(int(st.get("plays", 0))), "wagers"]]
	for i in range(3):
		var sx := 46.0 + float(i) * 94.0
		U.panel(self, R(sx, 330, 84, 68), U.col("#0f1820", 0.9), 9, U.col(U.C_TEAL, 0.3), 1)
		U.text(self, "semibold", P(sx, 336), String(stats[i][0]), 8, U.col("#9db8c2"), HORIZONTAL_ALIGNMENT_CENTER, 84)
		U.text(self, "bold", P(sx, 350), String(stats[i][1]), 17, U.C_IVORY if i < 2 else U.col("#d7e6ea"), HORIZONTAL_ALIGNMENT_CENTER, 84)
		U.text(self, "regular", P(sx, 374), String(stats[i][2]), 7, U.col("#8fa7b2"), HORIZONTAL_ALIGNMENT_CENTER, 84)
	# streak caveat
	if bool(st.get("played_today", false)):
		U.text(self, "semibold", P(40, 410), "Today's wager is already banked. Another run will not break or extend the streak.", 8, U.col("#8fe8ff"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	else:
		U.text(self, "semibold", P(40, 410), "Finish today's wager to keep the streak alive.", 9, U.col("#8fe8ff"), HORIZONTAL_ALIGNMENT_CENTER, 280)
	var start_r := R(36, 470, 288, 48)
	U.draw_button(self, start_r, "PLAY TODAY'S WAGER" if not bool(st.get("played_today", false)) else "PLAY AGAIN FOR SCORE", "primary", false, 14)
	_btn("daily_start", start_r, "PLAY DAILY", "primary", 14)
	U.text(self, "regular", P(30, 532), "Daily runs still earn Crowns for the Vault.", 9, U.col("#9e93ac"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	var back_r := R(112, 580, 136, 34)
	U.draw_button(self, back_r, "BACK", "ghost", false, 11)
	_btn("daily_back", back_r, "BACK", "ghost", 11)


func _draw_help() -> void:
	U.header(self, stage_x, screen_oy + 16, "HOW TO PLAY", "Four small rules. One dangerous crown.", U.C_GOLD)
	var page: Dictionary = D.HELP_PAGES[help_page]
	U.text(self, "bold", P(24, 86), String(page["title"]), 18, U.C_IVORY)
	# illustration panel
	U.panel(self, R(20, 120, 320, 112), U.col("#171123", 0.94), 12, U.col(U.C_GOLD, 0.32), 1)
	if help_page == 0:
		for i in range(5):
			var x := 44.0 + float(i) * 56.0
			U.die(self, R(x, 148, 44, 44), [2, 5, 5, 1, 5][i], i == 1 or i == 2 or i == 4)
		U.text(self, "semibold", P(20, 202), "Tap dice to HOLD  ·  Tap ROLL to reroll the rest", 9, U.col("#ffd98e"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	elif help_page == 1:
		var sts := ["strike", "balance", "ward"]
		for i in range(3):
			var sd: Dictionary = D.STANCES[sts[i]]
			var c := Color(String(sd["color"]))
			U.stance_icon(self, P(86.0 + float(i) * 94.0, 162), 20.0, String(sd["glyph"]), c)
			U.text(self, "bold", P(30.0 + float(i) * 94.0, 190), String(sd["name"]), 9, c, HORIZONTAL_ALIGNMENT_CENTER, 112)
		U.text(self, "semibold", P(20, 210), "STRIKE x1.5 DMG  ·  HOLD  ·  WARD x1.5 BLOCK", 8, U.col("#c8bad9"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	elif help_page == 2:
		for k in range(10):
			U.diamond(self, P(74.0 + float(k) * 23.5, 156), 8.0, U.C_VIOLET if k >= 3 else U.col("#3b3150"))
		U.crown(self, P(180, 188), 0.55, U.C_GOLD, true)
		U.text(self, "semibold", P(20, 208), "10 Fate  →  CROWNBREAK: 12 + 2 per Act", 9, U.col("#ffe4a3"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	else:
		for i in range(3):
			var cx := 84.0 + float(i) * 96.0
			draw_circle(P(cx, 162), 22.0, U.col(["#d8c9b0", "#ffc857", "#c084fc"][i], 0.24))
			draw_arc(P(cx, 162), 22.0, 0, TAU, 24, U.col(["#d8c9b0", "#ffc857", "#c084fc"][i], 0.85), 1.8, true)
			U.text(self, "bold", P(cx - 22, 156), _roman(i + 1), 14, U.C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 44)
			if i < 2:
				draw_line(P(cx + 26, 162), P(cx + 68, 162), U.col("#8d7ca8", 0.6), 1.5)
		U.text(self, "semibold", P(20, 202), "2 fights + 1 boss in every Act  ·  break all three", 9, U.col("#c8bad9"), HORIZONTAL_ALIGNMENT_CENTER, 320)
	# lines
	var yy := 252.0
	for line in page["lines"]:
		var lines: Array = U.wrap_lines("regular", String(line), 11 if not save.get_setting("larger_text", false) else 12, 304)
		for l in lines:
			U.text(self, "regular", P(28, yy), String(l), 11 if not save.get_setting("larger_text", false) else 12, U.col("#d4c8df"))
			yy += 15 if not save.get_setting("larger_text", false) else 17
		yy += 9.0
	# page dots
	for i in range(D.HELP_PAGES.size()):
		draw_circle(P(152.0 + float(i) * 18.0, 524), 4.0, U.C_GOLD if i == help_page else U.col("#453a58"))
	var prev_r := R(28, 548, 88, 36)
	U.draw_button(self, prev_r, "PREV", "ghost", false, 10)
	_btn("help_prev", prev_r, "PREV", "ghost", 10)
	var next_r := R(244, 548, 88, 36)
	U.draw_button(self, next_r, "NEXT" if help_page < D.HELP_PAGES.size() - 1 else "DONE", "primary", false, 10)
	_btn("help_next", next_r, "NEXT", "primary", 10)
	var back_r := R(112, 596, 136, 30)
	U.draw_button(self, back_r, "BACK", "ghost", false, 10)
	_btn("help_back", back_r, "BACK", "ghost", 10)


func _draw_settings() -> void:
	U.header(self, stage_x, screen_oy + 16, "SETTINGS", "All changes save on this device.", U.C_TEAL)
	var rows := [
		["music", "SOUND", "Chimes, dice and low candlelit loops."],
		["reduce_motion", "REDUCE MOTION", "Calms particles and pulsing highlights."],
		["high_contrast", "HIGH CONTRAST", "Stronger panel edges and darker backdrop."],
		["larger_text", "LARGER TEXT", "Bigger help and codex reading text."],
	]
	var y := 98.0
	for row in rows:
		var key := String(row[0])
		var on := save.get_setting(key, key == "music")
		U.panel(self, R(16, y, 328, 50), U.col("#171123", 0.95), 10, U.col("#5b4b7a", 0.5), 1)
		U.text(self, "bold", P(28, y + 8), String(row[1]), 11, U.C_IVORY)
		U.text(self, "regular", P(28, y + 25), String(row[2]), 8, U.col("#a99bbd"))
		var tr := R(268, y + 13, 62, 24)
		U.pill(self, tr, U.col(U.C_TEAL, 0.75) if on else U.col("#2b2438"), U.col(U.C_TEAL if on else "#72648f", 0.8), 1)
		var kx := 312.0 if on else 284.0
		draw_circle(P(kx, y + 25), 8.5, U.col("#fff1dc") if on else U.col("#9e93ac"))
		U.text(self, "bold", P(268, y + 17), "ON" if on else "OFF", 7, U.col("#102326") if on else U.col("#b8acc6"), HORIZONTAL_ALIGNMENT_CENTER, 52 if on else 26)
		_btn("settings_toggle:" + key, R(16, y, 328, 50), "", "ghost", 10)
		y += 58.0
	var reset_r := R(60, 390, 240, 38)
	U.draw_button(self, reset_r, "TAP AGAIN TO ERASE PROGRESS" if settings_reset_confirm else "RESET ALL PROGRESS", "danger" if settings_reset_confirm else "ghost", false, 10)
	_btn("settings_reset", reset_r, "", "ghost", 10)
	U.para(self, "regular", P(30, 446), "Bonewager stores only a local save file. No account, no analytics, no network, no ads, no purchases. Deleting progress keeps your settings.", 9, U.col("#8f8598"), 300, 13, HORIZONTAL_ALIGNMENT_CENTER, 4)
	var back_r := R(112, 580, 136, 34)
	U.draw_button(self, back_r, "BACK", "ghost", false, 11)
	_btn("settings_back", back_r, "BACK", "ghost", 11)


func _draw_pause_modal() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), U.col("#05030a", 0.74))
	U.panel(self, R(30, 152, 300, 330), U.col("#1b1429", 0.99), 16, U.col(U.C_GOLD, 0.55), 1, true)
	U.crown(self, P(180, 190), 0.62, U.C_GOLD, true)
	U.text(self, "bold", P(50, 218), "WAGER PAUSED", 18, U.C_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 260)
	U.text(self, "regular", P(50, 244), "No timer. The crown can wait.", 9, U.col("#b8acc6"), HORIZONTAL_ALIGNMENT_CENTER, 260)
	var defs := [
		["pause_resume", "RESUME", "primary", 278],
		["pause_help", "HOW TO PLAY", "ghost", 328],
		["pause_abandon", "ABANDON RUN", "danger", 378],
		["pause_title", "QUIT TO TITLE", "ghost", 432],
	]
	for d in defs:
		var r := R(62, float(d[3]), 236, 38)
		U.draw_button(self, r, String(d[1]), String(d[2]), false, 11)
		_btn(String(d[0]), r, String(d[1]), String(d[2]), 11)


# ---------------------------------------------------------------------------
# Input and flow
# ---------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_on_press(st.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_on_press(mb.position)
			accept_event()


func _on_press(pos: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < 45:
		return
	_last_press_ms = now
	for i in range(buttons.size() - 1, -1, -1):
		var b: Dictionary = buttons[i]
		var rect: Rect2 = b["rect"]
		if rect.has_point(pos):
			_handle_button(String(b["id"]))
			return


func _handle_button(id: String) -> void:
	if pause_modal and not id.begins_with("pause_"):
		return
	if id.begins_with("gambler:"):
		var gid := id.substr(8)
		if save.gambler_unlocked(gid):
			selected_gambler = gid
			save.data["last_gambler"] = gid
			save.save()
			audio.play("select")
		else:
			toast("%s  ·  %s" % [String(D.gambler(gid)["name"]), save.unlock_requirement_text(gid)])
			audio.play("deny")
		return
	if id.begins_with("die:"):
		var di := int(id.substr(4))
		if engine != null and engine.phase == "roll":
			engine.toggle_hold(di)
			audio.play("click", 0.95 + 0.05 * float(di))
		return
	if id.begins_with("stance:"):
		var sid := id.substr(7)
		if engine != null and engine.phase == "roll":
			engine.set_stance(sid)
			audio.play("select")
		return
	if id.begins_with("reward:"):
		var ri := int(id.substr(7))
		if engine != null and engine.phase == "reward" and engine.choose_reward(ri):
			audio.play("buy")
			reward_t = 0.0
			screen = "run"
			audio.set_track("run")
		return
	if id.begins_with("vault_buy:"):
		var pid := id.substr(10)
		var cost := save.pact_cost(pid)
		if cost < 0:
			toast("That Pact is already mastered.")
			audio.play("deny")
		elif save.buy_pact(pid):
			audio.play("buy")
			toast("%s raised to level %d." % [String(D.pact(pid)["name"]), save.pact_level(pid)])
		else:
			audio.play("deny")
			toast("Need %d more Crowns." % max(0, cost - int(save.data.get("crowns", 0))))
		return
	if id.begins_with("codex_tab:"):
		codex_tab = id.substr(10)
		audio.play("click")
		return
	if id.begins_with("settings_toggle:"):
		var key := id.substr(16)
		var cur := save.get_setting(key, key == "music")
		save.set_setting(key, not cur)
		if key == "music":
			save.data["settings"]["sfx"] = not cur
		save.save()
		if key == "music":
			_apply_audio()
		audio.play("select" if not cur else "click")
		return
	match id:
		"title_begin":
			mode = "wager"
			_goto("prepare")
		"title_daily":
			_goto("daily")
		"title_vault":
			_goto("vault")
		"title_codex":
			codex_tab = "relics"
			_goto("codex")
		"title_help":
			help_return = "title"
			help_page = 0
			_goto("help")
		"title_settings":
			settings_reset_confirm = false
			_goto("settings")
		"prepare_start":
			_start_run(selected_gambler, "wager")
		"back_title", "vault_back", "codex_back", "daily_back", "settings_back":
			audio.play("click")
			_goto("title")
		"pause_open":
			pause_modal = true
			audio.play("click")
		"pause_resume":
			pause_modal = false
			audio.play("click")
		"pause_help":
			pause_modal = false
			help_return = "run"
			help_page = 0
			_goto("help")
		"pause_abandon":
			pause_modal = false
			engine = null
			audio.play("deny")
			_goto("title")
		"pause_title":
			pause_modal = false
			engine = null
			audio.play("click")
			_goto("title")
		"roll":
			if engine != null and engine.roll_dice():
				audio.play("shoot", 0.85 + 0.1 * float(engine.rerolls_left))
				if tutorial_active and tutorial_step == 0:
					tutorial_step = 1
		"play":
			if engine != null and engine.phase == "roll":
				engine.play_hand()
				if tutorial_active:
					tutorial_active = false
					save.data["tutorial_done"] = true
					save.save()
				if engine.phase == "reward":
					reward_t = 0.0
					screen = "reward"
					audio.play("chest")
				elif engine.finished:
					_finish_current_run()
				else:
					var lr: Dictionary = engine.last_result
					if int(lr.get("fate_triggered", 0)) > 0:
						audio.play("awaken")
					elif int(lr.get("player_damage", 0)) > 0:
						audio.play("hurt")
					elif int(lr.get("heal", 0)) > 0:
						audio.play("heal")
					else:
						audio.play("hit")
					banner(String(lr.get("hand", "")), String(lr.get("hand_color", "#ffc857")))
		"next_turn":
			if engine != null and engine.next_turn():
				audio.play("click")
		"result_again":
			if String(result_summary.get("mode", "wager")) == "daily":
				_start_run("vesper", "daily")
			else:
				_start_run(selected_gambler, "wager")
		"result_vault":
			audio.play("click")
			_goto("vault")
		"result_title":
			audio.play("click")
			_goto("title")
		"daily_start":
			_start_run("vesper", "daily")
		"help_next":
			help_page = (help_page + 1) % D.HELP_PAGES.size()
			audio.play("click")
		"help_prev":
			help_page = (help_page - 1 + D.HELP_PAGES.size()) % D.HELP_PAGES.size()
			audio.play("click")
		"help_back":
			audio.play("click")
			if help_return == "run":
				_goto("run")
			else:
				_goto("title")
		"settings_reset":
			if settings_reset_confirm:
				save.reset_progress()
				selected_gambler = "vesper"
				settings_reset_confirm = false
				refresh_daily()
				_apply_audio()
				toast("Progress erased. Settings kept.")
				audio.play("deny")
			else:
				settings_reset_confirm = true
				settings_reset_t = 3.0
				audio.play("click")
		_:
			pass


func _goto(target: String) -> void:
	screen = target
	pause_modal = false
	if target == "title" or target == "daily":
		refresh_daily()
	if target == "run":
		audio.set_track("run")
	elif target != "help":
		audio.set_track("menu")
	queue_redraw()


func _start_run(gid: String, run_mode: String) -> void:
	mode = run_mode
	selected_gambler = gid if save.gambler_unlocked(gid) else "vesper"
	engine = BoneEngine.new()
	var seed_value := debug_seed
	if seed_value == 0:
		if run_mode == "daily":
			seed_value = D.date_seed(daily_date)
		else:
			seed_value = 0
	var meta_levels: Dictionary = save.meta_dict() if run_mode != "daily" else {}
	engine.start_run(selected_gambler, run_mode, seed_value, meta_levels, daily_date if run_mode == "daily" else "")
	tutorial_active = run_mode == "wager" and not bool(save.data.get("tutorial_done", false))
	tutorial_step = 0
	pause_modal = false
	result_t = -1.0
	reward_t = -1.0
	screen = "run"
	audio.set_track("run")
	audio.play("boss" if (engine.step == D.STEPS_PER_ACT - 1 and bool(D.enemy(engine.enemy_id)["boss"])) else "select")
	queue_redraw()


func _finish_current_run() -> void:
	if engine == null:
		return
	result_summary = engine.summary()
	result_new = save.apply_summary(result_summary)
	result_t = 0.0
	debug_seed = 0
	screen = "result"
	audio.set_track("end")
	audio.play("victory" if bool(result_summary.get("victory", false)) else "defeat")
	refresh_daily()
	queue_redraw()
