extends RefCounted
class_name BoneEngine
## Pure, deterministic dice-crafting combat engine. No UI or DisplayServer dependency.

const D = preload("res://scripts/data.gd")

var gambler_id := "vesper"
var mode := "wager"
var run_seed := 0
var date_str := ""
var meta: Dictionary = {}

var act := 0
var step := 0
var turn := 1
var turns_total := 0
var encounters_cleared := 0
var bosses_defeated := 0
var max_hp := 70
var hp := 70
var block := 0
var fate := 0
var relics: Array = []
var bonus_crowns := 0

var enemy_id := "tallow_thug"
var enemy_hp := 40
var enemy_max_hp := 40
var enemy_block := 0
var enemy_strength := 0
var enemy_charging := false
var enemy_intent_idx := 0
var enemy_phase2 := false
var second_coin_used := false
var last_candle_used := false

var dice: Array = [1, 1, 1, 1, 1]
var held: Array = [false, false, false, false, false]
var rerolls_left := 2
var stance := "balance"
var phase := "idle"  # roll / resolve / reward / done
var rewards: Array = []
var last_result: Dictionary = {}
var log_lines: Array = []
var finished := false
var victory := false

var damage_dealt := 0
var hands_played := 0
var fates_triggered := 0
var max_relics := 0
var rng := RandomNumberGenerator.new()


func start_run(gid: String, run_mode: String, seed_value: int, meta_levels: Dictionary = {}, date_value: String = "") -> void:
	gambler_id = gid if D.GAMBLERS.has(gid) else "vesper"
	mode = run_mode
	date_str = date_value
	meta = meta_levels.duplicate(true)
	if seed_value == 0:
		rng.randomize()
		run_seed = int(rng.seed)
	else:
		run_seed = seed_value
	rng.seed = run_seed
	act = 0
	step = 0
	turn = 1
	turns_total = 0
	encounters_cleared = 0
	bosses_defeated = 0
	relics = []
	bonus_crowns = 0
	damage_dealt = 0
	hands_played = 0
	fates_triggered = 0
	max_relics = 0
	fate = 0
	block = 0
	enemy_strength = 0
	finished = false
	victory = false
	var g: Dictionary = D.gambler(gambler_id)
	max_hp = int(g["hp"]) + 2 * _pact_level("blood")
	hp = max_hp
	_begin_encounter()


func _pact_level(id: String) -> int:
	if mode == "daily":
		return 0
	return int(meta.get(id, 0))


func _begin_encounter() -> void:
	var a: Dictionary = D.act(act)
	if step >= D.STEPS_PER_ACT - 1:
		enemy_id = String(a["boss"])
	else:
		var pool: Array = a["enemies"]
		enemy_id = String(pool[rng.randi_range(0, pool.size() - 1)])
	var e: Dictionary = D.enemy(enemy_id)
	enemy_max_hp = int(e["hp"])
	enemy_hp = enemy_max_hp
	enemy_block = 0
	enemy_strength = 0
	enemy_charging = false
	enemy_intent_idx = 0
	enemy_phase2 = false
	second_coin_used = false
	block = _pact_level("iron") / 2 + (8 if relics.has("grave_lantern") else 0)
	fate = _pact_level("fate") / 3 + (2 if gambler_id == "vesper" else 0)
	turn = 1
	last_result = {}
	phase = "roll"
	_start_turn()


func _start_turn() -> void:
	rerolls_left = int(D.gambler(gambler_id)["rerolls"]) + (1 if relics.has("wax_seal") else 0)
	for i in range(D.RUN_DICE):
		held[i] = false
		dice[i] = rng.randi_range(1, 6)
	stance = "balance"
	phase = "roll"


func roll_dice() -> bool:
	if phase != "roll" or rerolls_left <= 0:
		return false
	for i in range(D.RUN_DICE):
		if not bool(held[i]):
			dice[i] = rng.randi_range(1, 6)
	rerolls_left -= 1
	return true


func toggle_hold(i: int) -> bool:
	if phase != "roll" or i < 0 or i >= D.RUN_DICE:
		return false
	held[i] = not bool(held[i])
	return true


func set_stance(s: String) -> void:
	if D.STANCES.has(s):
		stance = s


func evaluate(values: Array) -> Dictionary:
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for v in values:
		var iv: int = clampi(int(v), 1, 6)
		counts[iv] += 1
	var maxc := 0
	var pairs := 0
	var has3 := false
	for f in range(1, 7):
		if counts[f] > maxc:
			maxc = counts[f]
		if counts[f] == 2:
			pairs += 1
		if counts[f] == 3:
			has3 = true
	var straight := false
	for start in [1, 2]:
		var ok := true
		for k in range(5):
			if counts[start + k] == 0:
				ok = false
				break
		if ok:
			straight = true
			break
	var id := "high"
	if maxc >= 5:
		id = "five"
	elif maxc == 4:
		id = "four"
	elif has3 and pairs >= 1:
		id = "full_house"
	elif straight:
		id = "straight"
	elif has3:
		id = "three"
	elif pairs >= 2:
		id = "two_pair"
	elif maxc == 2:
		id = "pair"
	var h: Dictionary = D.HANDS[id]
	return {"id": id, "name": String(h["name"]), "short": String(h["short"]), "color": String(h["color"])}


func _compute_hand(hand_id: String, st: String) -> Dictionary:
	var base: Dictionary = D.HANDS[hand_id]
	var dmg: float = float(base["dmg"])
	var blk: float = float(base["block"])
	var heal: int = int(base["heal"])
	var fate_gain: int = int(base["fate"])
	if relics.has("brass_knuckles") and (hand_id == "pair" or hand_id == "two_pair"):
		dmg += 4.0
	if relics.has("bone_saw") and (hand_id == "three" or hand_id == "full_house" or hand_id == "four"):
		dmg += 4.0
	if relics.has("counterfeit_crown") and (hand_id == "straight" or hand_id == "full_house"):
		blk += 5.0
	if relics.has("skull_chip"):
		fate_gain += 1
	if relics.has("moth_heart") and hand_id == "full_house":
		heal += 3
	if gambler_id == "vesper" and (hand_id == "straight" or hand_id == "full_house"):
		fate_gain += 1
	var sd: Dictionary = D.STANCES[st]
	var dmul: float = float(sd["dmg_mul"])
	var bmul: float = float(sd["block_mul"])
	dmul *= 1.0 + 0.005 * float(_pact_level("edge"))
	bmul *= 1.0 + 0.05 * 0.0
	if gambler_id == "maddox" and st == "strike":
		dmul *= 1.06
	if gambler_id == "maddox" and st == "ward":
		bmul *= 0.50
	if gambler_id == "lumen" and st == "ward":
		bmul *= 1.12
		heal += 1
	if relics.has("gilded_spur") and st == "strike":
		dmul *= 1.15
	dmg = ceil(dmg * dmul)
	blk = floor(blk * bmul)
	var reflect := 4 if (relics.has("thorn_rosary") and st == "ward") else 0
	return {
		"id": hand_id, "name": String(base["name"]), "short": String(base["short"]), "color": String(base["color"]),
		"damage": int(dmg), "block": int(blk), "heal": heal, "fate": fate_gain, "reflect": reflect,
	}


func preview_hand(for_stance: String = "") -> Dictionary:
	var st := for_stance if for_stance != "" else stance
	return _compute_hand(String(evaluate(dice)["id"]), st)


func current_intent() -> Dictionary:
	var e: Dictionary = D.enemy(enemy_id)
	var intents: Array = e["intents"]
	var it: Dictionary = intents[enemy_intent_idx % intents.size()]
	var t := String(it["t"])
	var v: int = int(it.get("v", 0))
	if t == "attack" or t == "drain":
		v += enemy_strength
		if enemy_charging:
			v = int(ceil(float(v) * 1.5))
		if enemy_phase2 and not bool(e["boss"]):
			v += 1
	var label := ""
	var icon := "attack"
	match t:
		"attack":
			label = "ATTACK %d" % v
			icon = "sword"
		"drain":
			label = "DRAIN %d" % v
			icon = "drain"
		"guard":
			label = "GUARD %d" % v
			icon = "shield"
		"charge":
			label = "GATHER POWER"
			icon = "charge"
		"buff":
			label = "CURSE +%d POWER" % v
			icon = "hex"
	return {"t": t, "value": v, "label": label, "icon": icon}


func play_hand() -> bool:
	if phase != "roll":
		return false
	var hand: Dictionary = evaluate(dice)
	var calc: Dictionary = _compute_hand(String(hand["id"]), stance)
	var hname := String(calc["name"])
	var dmg: int = int(calc["damage"])
	var blk_gain: int = int(calc["block"])
	var heal: int = int(calc["heal"])
	var fate_gain: int = int(calc["fate"])
	var reflect: int = int(calc["reflect"])
	var fate_before := fate
	var triggered := 0
	var crown_damage := 0
	fate += fate_gain
	while fate >= D.FATE_MAX:
		fate -= D.FATE_MAX
		triggered += 1
		crown_damage += 12 + 2 * act + (6 if relics.has("black_candle") else 0)
	if triggered > 0:
		fates_triggered += triggered
		fate_gain += 0
	heal = min(heal, max_hp - hp)
	hp += heal
	block += blk_gain
	var total_dmg := dmg + crown_damage
	var enemy_block_before := enemy_block
	var enemy_hp_before := enemy_hp
	var absorbed: int = mini(enemy_block, total_dmg)
	enemy_block -= absorbed
	enemy_hp = max(0, enemy_hp - (total_dmg - absorbed))
	var hp_lost := enemy_hp_before - enemy_hp
	damage_dealt += hp_lost
	if reflect > 0 and enemy_hp > 0:
		var r_abs: int = mini(enemy_block, reflect)
		enemy_block -= r_abs
		var r_loss: int = mini(enemy_hp, reflect - r_abs)
		enemy_hp -= r_loss
		damage_dealt += r_loss
	hands_played += 1
	last_result = {
		"hand": String(calc["name"]), "hand_id": String(hand["id"]), "hand_short": String(calc["short"]), "hand_color": String(calc["color"]),
		"stance": stance, "raw_damage": total_dmg, "hand_damage": dmg, "crown_damage": crown_damage,
		"block_gain": blk_gain, "heal": heal, "fate_gain": fate_gain, "fate_before": fate_before, "fate_after": fate,
		"fate_triggered": triggered, "reflect": reflect, "enemy_hp_before": enemy_hp_before, "enemy_block_before": enemy_block_before,
		"enemy_damage": hp_lost, "enemy_dead": false, "player_dead": false, "enemy_intent": {}, "incoming": 0,
		"blocked": 0, "player_damage": 0, "enemy_healed": 0, "battle_heal": 0, "log": [],
	}
	if triggered > 0:
		last_result["log"].append("Crownbreak! +%d damage" % crown_damage)
	if enemy_hp <= 0:
		last_result["enemy_dead"] = true
		_win_encounter()
		return true
	_enemy_act()
	if hp > 0 and hp * 4 <= max_hp and not last_candle_used:
		last_candle_used = true
		var saved: int = mini(4, max_hp - hp)
		hp += saved
		last_result["heal"] = int(last_result.get("heal", 0)) + saved
		last_result["last_candle"] = saved
		last_result["log"].append("Last Candle: +%d HP" % saved)
	if hp <= 0:
		last_result["player_dead"] = true
		_finish_run(false)
		return true
	phase = "resolve"
	return true


func _enemy_act() -> void:
	var intent: Dictionary = current_intent()
	var t := String(intent["t"])
	var v := int(intent["value"])
	last_result["enemy_intent"] = intent
	match t:
		"attack", "drain":
			if enemy_charging:
				enemy_charging = false
			var blocked: int = mini(block, v)
			block -= blocked
			var taken: int = v - blocked
			last_result["incoming"] = v
			last_result["blocked"] = blocked
			if taken > 0:
				hp -= taken
				if hp <= 0 and relics.has("second_coin") and not second_coin_used:
					hp = 1
					second_coin_used = true
					taken -= 1
					last_result["log"].append("Second Coin saves you at 1 HP")
				last_result["player_damage"] = max(0, taken)
				if taken > 0:
					last_result["log"].append("%s hits for %d" % [String(intent["label"]), v])
			else:
				last_result["player_damage"] = 0
				last_result["log"].append("Block absorbs %s" % String(intent["label"]))
			if t == "drain":
				var eh: int = mini(enemy_max_hp - enemy_hp, int(ceil(float(v) * 0.6)))
				enemy_hp += eh
				last_result["enemy_healed"] = eh
		"guard":
			enemy_block += v
			last_result["log"].append("Enemy gains %d Block" % v)
		"buff":
			enemy_strength += v
			last_result["log"].append("Enemy gains +%d Power" % v)
		"charge":
			enemy_charging = true
			last_result["log"].append("Enemy gathers power")
	enemy_intent_idx += 1
	var e: Dictionary = D.enemy(enemy_id)
	if bool(e["boss"]) and not enemy_phase2 and enemy_hp <= enemy_max_hp / 2 and enemy_hp > 0:
		enemy_phase2 = true
		enemy_strength += 2
		last_result["log"].append("The boss enters a second phase (+2 Power)")


func next_turn() -> bool:
	if phase != "resolve":
		return false
	turn += 1
	turns_total += 1
	block = 0
	_start_turn()
	return true


func _win_encounter() -> void:
	encounters_cleared += 1
	if step >= D.STEPS_PER_ACT - 1:
		bosses_defeated += 1
	if relics.has("old_ledger"):
		bonus_crowns += 2
	var heal_amt := 3 + _pact_level("mercy") / 2
	heal_amt = min(heal_amt, max_hp - hp)
	hp += heal_amt
	last_result["battle_heal"] = heal_amt
	if step >= D.STEPS_PER_ACT - 1 and act >= D.ACT_COUNT - 1:
		last_result["log"].append("The Hollow Crown breaks")
		_finish_run(true)
		return
	_build_rewards()
	phase = "reward"


func _build_rewards() -> void:
	var pool: Array = []
	for rid in D.RELIC_ORDER:
		if not relics.has(rid):
			pool.append(rid)
	# Deterministic shuffle of the available relic pool.
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	rewards = []
	for i in range(min(3, pool.size())):
		var rid := String(pool[i])
		var r: Dictionary = D.relic(rid)
		rewards.append({"type": "relic", "id": rid, "name": String(r["name"]), "desc": String(r["desc"]), "palette": String(r["palette"]), "icon": String(r["icon"])})
	if rewards.size() < 3:
		rewards.append({"type": "heal", "id": "broth", "name": "Warm Broth", "desc": "Heal 15 HP.", "palette": "#f3e6cc", "icon": "heart"})
	if rewards.size() < 3:
		rewards.append({"type": "maxhp", "id": "ironwill", "name": "Iron Will", "desc": "+6 max HP and heal 6.", "palette": "#ff5d73", "icon": "shield"})
	if rewards.size() < 3:
		rewards.append({"type": "crowns", "id": "purse", "name": "Deep Purse", "desc": "Gain 10 extra Crowns.", "palette": "#ffc857", "icon": "coin"})


func choose_reward(index: int) -> bool:
	if phase != "reward" or index < 0 or index >= rewards.size():
		return false
	var r: Dictionary = rewards[index]
	match String(r["type"]):
		"relic":
			relics.append(String(r["id"]))
			max_relics = max(max_relics, relics.size())
		"heal":
			hp = min(max_hp, hp + 15)
		"maxhp":
			max_hp += 6
			hp = min(max_hp, hp + 6)
		"crowns":
			bonus_crowns += 10
	if step >= D.STEPS_PER_ACT - 1:
		act += 1
		step = 0
	else:
		step += 1
	_begin_encounter()
	return true


func _finish_run(won: bool) -> void:
	finished = true
	victory = won
	phase = "done"
	if not last_result.is_empty():
		last_result["enemy_dead"] = true if won else bool(last_result.get("enemy_dead", false))


func summary() -> Dictionary:
	var score: int = damage_dealt + 60 * bosses_defeated + (100 if victory else 0) + maxi(0, hp) * 2 + 8 * fates_triggered + 5 * encounters_cleared
	var base_crowns: int = 6 * encounters_cleared + bonus_crowns + (25 if victory else 0) + int(score / 400)
	if encounters_cleared > 0:
		base_crowns += 1
	var fortune_mul := 1.0 + 0.10 * float(_pact_level("fortune"))
	var crowns := int(round(float(base_crowns) * fortune_mul))
	return {
		"gambler": gambler_id, "mode": mode, "seed": run_seed, "date": date_str, "victory": victory,
		"act": act, "act_reached": min(act + 1, D.ACT_COUNT), "step": step, "encounters_cleared": encounters_cleared,
		"bosses_defeated": bosses_defeated, "damage_dealt": damage_dealt, "hands_played": hands_played,
		"fates_triggered": fates_triggered, "turns": turns_total, "hp": hp, "max_hp": max_hp,
		"score": score, "crowns": crowns, "relics": relics.duplicate(), "max_relics": max_relics,
	}


# ---------------------------------------------------------------------------
# Deterministic bots for balance batches and smoke tests
# ---------------------------------------------------------------------------

func auto_lock_heuristic() -> void:
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for v in dice:
		counts[int(v)] += 1
	var best_face := 0
	var best_count := 0
	for f in range(1, 7):
		if counts[f] > best_count:
			best_count = counts[f]
			best_face = f
	for i in range(D.RUN_DICE):
		held[i] = false
	if best_count >= 2:
		for i in range(D.RUN_DICE):
			if int(dice[i]) == best_face:
				held[i] = true
		return
	# No pair: keep the longest consecutive run (at least 3) if present.
	var keep_vals := {}
	for start in [1, 2]:
		var present := 0
		for k in range(5):
			if counts[start + k] > 0:
				present += 1
		if present >= 3:
			for k in range(5):
				if counts[start + k] > 0:
					keep_vals[start + k] = true
			break
	if keep_vals.size() >= 3:
		for i in range(D.RUN_DICE):
			if keep_vals.has(int(dice[i])):
				held[i] = true
	else:
		var hi := 0
		for i in range(D.RUN_DICE):
			if int(dice[i]) > hi:
				hi = int(dice[i])
		for i in range(D.RUN_DICE):
			if int(dice[i]) == hi:
				held[i] = true


func auto_choose_stance() -> String:
	var intent: Dictionary = current_intent()
	var incoming := int(intent["value"]) if (String(intent["t"]) == "attack" or String(intent["t"]) == "drain") else 0
	var best := "balance"
	var best_score := -99999.0
	var lethal_found := false
	for st in D.STANCE_ORDER:
		var p: Dictionary = _compute_hand(String(evaluate(dice)["id"]), st)
		var dmg := int(p["damage"])
		var blk := int(p["block"])
		var heal := int(p["heal"])
		var lethal := dmg >= enemy_hp + enemy_block
		var sc := float(dmg) * 1.0 + float(min(blk, incoming)) * 1.25 + float(heal) * 1.4
		if incoming > blk:
			var unblocked := incoming - blk
			if unblocked >= hp:
				sc -= 400.0
			else:
				sc -= float(unblocked) * 1.4
		if lethal:
			sc += 80.0 + float(dmg) * 0.2
			lethal_found = true
		if lethal_found and not lethal:
			continue
		if sc > best_score:
			best_score = sc
			best = st
	return best


func auto_play_turn() -> void:
	if phase != "roll":
		return
	var guard := 0
	while phase == "roll" and rerolls_left > 0 and guard < 12:
		auto_lock_heuristic()
		roll_dice()
		guard += 1
	if phase == "roll":
		set_stance(auto_choose_stance())
		play_hand()


func auto_choose_reward() -> int:
	# Prefer survival and consistency, then relic variety.
	var best_i := 0
	var best_v := -1.0
	for i in range(rewards.size()):
		var r: Dictionary = rewards[i]
		var v := 5.0
		if String(r["type"]) == "relic":
			var weight := 6.0
			match String(r["id"]):
				"second_coin": weight = 12.0
				"grave_lantern": weight = 9.0
				"wax_seal": weight = 10.0
				"skull_chip": weight = 9.0
				"gilded_spur": weight = 9.0
				"brass_knuckles": weight = 8.0
				"moth_heart": weight = 8.0
				"black_candle": weight = 7.0
				"counterfeit_crown": weight = 7.0
				"bone_saw": weight = 8.0
				"thorn_rosary": weight = 7.0
				"old_ledger": weight = 6.0
			v = weight
			if hp < max_hp * 0.5 and (String(r["id"]) == "grave_lantern" or String(r["id"]) == "moth_heart"):
				v += 3.0
		elif String(r["type"]) == "heal":
			v = 9.0 if hp < max_hp * 0.45 else 2.0
		elif String(r["type"]) == "maxhp":
			v = 7.0
		elif String(r["type"]) == "crowns":
			v = 1.0
		if v > best_v:
			best_v = v
			best_i = i
	return best_i


func auto_run(gid: String, run_seed_value: int, meta_levels: Dictionary = {}) -> Dictionary:
	start_run(gid, "wager", run_seed_value, meta_levels)
	var guard := 0
	while not finished and guard < 2000:
		guard += 1
		if phase == "roll":
			auto_play_turn()
		elif phase == "resolve":
			next_turn()
		elif phase == "reward":
			choose_reward(auto_choose_reward())
		else:
			break
	return summary()
