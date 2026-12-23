extends RefCounted
class_name BoneSave
## Local-only progress, settings and daily streak persistence.

const D = preload("res://scripts/data.gd")
const SAVE_VERSION := 1

var path := "user://bonewager_save.json"
var data: Dictionary = {}


func _init(override_path: String = "") -> void:
	if override_path != "":
		path = override_path
	data = _default_data()


func _default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"crowns": 0,
		"pacts": {},
		"unlocked_gamblers": ["vesper"],
		"achievements": {},
		"best": {"score": 0, "act_reached": 0, "victories": 0, "hands": 0},
		"best_by_gambler": {},
		"daily": {"last_date": "", "streak": 0, "best": 0, "best_date": "", "plays": 0},
		"totals": {"runs": 0, "victories": 0, "hands": 0, "fates": 0, "bosses": 0},
		"seen_help": false,
		"tutorial_done": false,
		"settings": {"music": true, "sfx": true, "reduce_motion": false, "high_contrast": false, "larger_text": false},
		"compendium": {"relics": [], "enemies": []},
	}


func load_save() -> void:
	if not FileAccess.file_exists(path):
		data = _default_data()
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		data = _default_data()
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		data = _default_data()
		return
	data = _merge_defaults(_default_data(), parsed)
	if int(data.get("version", 0)) < SAVE_VERSION:
		data["version"] = SAVE_VERSION


func _merge_defaults(base: Dictionary, loaded: Dictionary) -> Dictionary:
	## JSON turns every number into a float; normalize numeric leaves back to the default's type.
	for k in base.keys():
		var bt := typeof(base[k])
		if not loaded.has(k):
			loaded[k] = base[k]
			continue
		var lt := typeof(loaded[k])
		if bt == TYPE_DICTIONARY:
			if lt == TYPE_DICTIONARY:
				loaded[k] = _merge_defaults(base[k], loaded[k])
			else:
				loaded[k] = base[k]
		elif bt == TYPE_ARRAY:
			if lt != TYPE_ARRAY:
				loaded[k] = base[k]
		elif bt == TYPE_INT:
			if lt == TYPE_FLOAT or lt == TYPE_INT:
				loaded[k] = int(loaded[k])
			else:
				loaded[k] = base[k]
		elif bt == TYPE_FLOAT:
			if lt == TYPE_FLOAT or lt == TYPE_INT:
				loaded[k] = float(loaded[k])
			else:
				loaded[k] = base[k]
		elif lt != bt:
			loaded[k] = base[k]
	return loaded


func save() -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func get_setting(key: String, fallback: bool = false) -> bool:
	var s: Dictionary = data.get("settings", {})
	return bool(s.get(key, fallback))


func set_setting(key: String, val: bool) -> void:
	data["settings"][key] = val
	save()


func pact_level(id: String) -> int:
	return clampi(int(data.get("pacts", {}).get(id, 0)), 0, D.PACT_MAX)


func meta_dict() -> Dictionary:
	var out := {}
	for id in D.PACTS_ORDER:
		out[id] = pact_level(id)
	return out


func pact_cost(id: String) -> int:
	var lv := pact_level(id)
	if lv >= D.PACT_MAX:
		return -1
	return int(D.PACT_COSTS[lv])


func buy_pact(id: String) -> bool:
	if not D.PACTS.has(id):
		return false
	var cost := pact_cost(id)
	if cost < 0 or int(data.get("crowns", 0)) < cost:
		return false
	data["crowns"] = int(data["crowns"]) - cost
	data["pacts"][id] = pact_level(id) + 1
	save()
	return true


func gambler_unlocked(id: String) -> bool:
	var g: Dictionary = D.gambler(id)
	var req := String(g.get("unlock", ""))
	if req == "":
		return true
	if bool(data.get("achievements", {}).get(req, false)):
		return true
	if req == "reach_act2":
		return int(data.get("best", {}).get("act_reached", 0)) >= 2
	if req == "win_run":
		return int(data.get("best", {}).get("victories", 0)) >= 1
	return bool(data.get("unlocked_gamblers", []).has(id))


func unlock_requirement_text(id: String) -> String:
	var g: Dictionary = D.gambler(id)
	match String(g.get("unlock", "")):
		"reach_act2": return "Reach Act II"
		"win_run": return "Win a run"
		_: return ""


func apply_summary(summary: Dictionary) -> Dictionary:
	## Adds rewards and returns newly earned unlocks/achievements for result UI.
	var newly: Dictionary = {"gamblers": [], "achievements": []}
	data["crowns"] = int(data.get("crowns", 0)) + int(summary.get("crowns", 0))
	var t: Dictionary = data["totals"]
	t["runs"] = int(t.get("runs", 0)) + 1
	t["hands"] = int(t.get("hands", 0)) + int(summary.get("hands_played", 0))
	t["fates"] = int(t.get("fates", 0)) + int(summary.get("fates_triggered", 0))
	t["bosses"] = int(t.get("bosses", 0)) + int(summary.get("bosses_defeated", 0))
	if bool(summary.get("victory", false)):
		t["victories"] = int(t.get("victories", 0)) + 1
	var best: Dictionary = data["best"]
	if int(summary.get("score", 0)) > int(best.get("score", 0)):
		best["score"] = int(summary.get("score", 0))
	best["act_reached"] = max(int(best.get("act_reached", 0)), int(summary.get("act_reached", 1)))
	best["hands"] = int(t.get("hands", 0))
	if bool(summary.get("victory", false)):
		best["victories"] = int(best.get("victories", 0)) + 1
	var gid := String(summary.get("gambler", "vesper"))
	var bg: Dictionary = data["best_by_gambler"].get(gid, {"score": 0, "victory": false})
	bg["score"] = max(int(bg.get("score", 0)), int(summary.get("score", 0)))
	bg["victory"] = bool(bg.get("victory", false)) or bool(summary.get("victory", false))
	data["best_by_gambler"][gid] = bg
	if String(summary.get("mode", "wager")) == "daily":
		var d: Dictionary = data["daily"]
		var dstr := String(summary.get("date", ""))
		var prev := String(d.get("last_date", ""))
		if prev != dstr:
			if _is_yesterday(prev, dstr):
				d["streak"] = int(d.get("streak", 0)) + 1
			else:
				d["streak"] = 1
			d["last_date"] = dstr
		elif int(d.get("streak", 0)) == 0:
			d["streak"] = 1
		d["plays"] = int(d.get("plays", 0)) + 1
		if int(summary.get("score", 0)) > int(d.get("best", 0)):
			d["best"] = int(summary.get("score", 0))
			d["best_date"] = dstr
	else:
		if int(summary.get("bosses_defeated", 0)) >= 1:
			_grant_ach("first_blood", newly)
		if bool(summary.get("victory", false)):
			_grant_ach("crownbreaker", newly)
		if int(t.get("fates", 0)) >= 10:
			_grant_ach("fate_spinner", newly)
		if int(summary.get("max_relics", 0)) >= 6:
			_grant_ach("relic_hunter", newly)
	# Compendium remembers every relic seen and enemy defeated.
	for rid in summary.get("relics", []):
		if not data["compendium"]["relics"].has(rid):
			data["compendium"]["relics"].append(rid)
	# Unlock check after achievements update.
	for gid2 in D.GAMBLER_ORDER:
		if gambler_unlocked(gid2) and not data["unlocked_gamblers"].has(gid2):
			data["unlocked_gamblers"].append(gid2)
			newly["gamblers"].append(gid2)
	save()
	return newly


func _grant_ach(id: String, newly: Dictionary) -> void:
	if not bool(data["achievements"].get(id, false)):
		data["achievements"][id] = true
		newly["achievements"].append(id)


func _is_yesterday(prev: String, today: String) -> bool:
	if prev == "":
		return false
	var pd = _parse_date(prev)
	var td = _parse_date(today)
	if pd.is_empty() or td.is_empty():
		return false
	var pu: int = int(Time.get_unix_time_from_datetime_dict(pd))
	var tu: int = int(Time.get_unix_time_from_datetime_dict(td))
	return tu - pu == 86400


func _parse_date(s: String) -> Dictionary:
	var parts := s.split("-")
	if parts.size() != 3:
		return {}
	return {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 0, "minute": 0, "second": 0}


func daily_status(today: String, yesterday: String) -> Dictionary:
	var d: Dictionary = data["daily"]
	var last := String(d.get("last_date", ""))
	var played := last == today
	var streak := int(d.get("streak", 0))
	if not played and last != yesterday:
		streak = 0
	return {"played_today": played, "streak": streak, "best": int(d.get("best", 0)), "best_date": String(d.get("best_date", "")), "plays": int(d.get("plays", 0))}


func next_pact_goal() -> String:
	var best_id := ""
	var best_cost: int = 999999
	for id in D.PACTS_ORDER:
		var c := pact_cost(id)
		if c >= 0 and c < best_cost:
			best_cost = c
			best_id = id
	if best_id == "":
		return "All Pacts mastered — chase a higher score."
	var need: int = maxi(0, best_cost - int(data.get("crowns", 0)))
	if need == 0:
		return "%s is ready in the Vault." % String(D.pact(best_id)["name"])
	return "%d Crowns to %s." % [need, String(D.pact(best_id)["name"])]


func reset_progress() -> void:
	var keep_settings: Dictionary = data.get("settings", {}).duplicate(true)
	data = _default_data()
	data["settings"] = keep_settings
	save()
