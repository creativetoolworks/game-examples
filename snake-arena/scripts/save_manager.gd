extends RefCounted
class_name SnakeSaveManager

## Atomic persistent profile storage in `user://snake_arena_save.json`
## with strict type validation, rollback on write error, and corrupt-save recovery.

const SAVE_PATH := "user://snake_arena_save.json"
const SAVE_TMP := "user://snake_arena_save.json.tmp"

var nickname: String = "SnakeKing"
var theme_mode: String = "light" # "light" (classic bright) | "dark" (neon obsidian)
var difficulty: String = "classic" # "casual" | "classic" | "hard"
var language: String = "en" # "en" (default) | "zh"
var coins: int = 0
var unlocked_skins: Array[String] = ["emerald_dragon"]
var equipped_skin: String = "emerald_dragon"
var muted: bool = false
var records: Dictionary = {
	"endless_best_len": 0,
	"endless_best_kills": 0,
	"timed_best_len": 0,
	"timed_wins": 0,
	"team_wins": 0,
	"royale_wins": 0,
	"total_kills": 0,
	"total_games": 0,
}
var recovered_from_corrupt := false

func load_save() -> void:
	recovered_from_corrupt = false
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()

	var parser := JSON.new()
	var parse_err := parser.parse(text)
	if parse_err != OK or typeof(parser.data) != TYPE_DICTIONARY:
		recovered_from_corrupt = true
		reset_defaults()
		save()
		return

	var d: Dictionary = parser.data
	var coins_raw = d.get("coins", 0)
	var unlocked_raw = d.get("unlocked_skins", ["emerald_dragon"])
	var records_raw = d.get("records", {})
	var valid_types: bool = (
		(typeof(coins_raw) == TYPE_INT or typeof(coins_raw) == TYPE_FLOAT) and
		typeof(unlocked_raw) == TYPE_ARRAY and
		typeof(records_raw) == TYPE_DICTIONARY
	)
	if not valid_types:
		recovered_from_corrupt = true
		reset_defaults()
		save()
		return

	var nick := str(d.get("nickname", "SnakeKing")).strip_edges()
	nickname = nick.substr(0, 12) if nick != "" else "SnakeKing"
	var tm := str(d.get("theme_mode", "light"))
	theme_mode = tm if (tm == "light" or tm == "dark") else "light"
	var diff := str(d.get("difficulty", "classic"))
	difficulty = diff if (diff == "casual" or diff == "classic" or diff == "hard") else "classic"
	var lg := str(d.get("language", "en"))
	language = lg if (lg == "en" or lg == "zh") else "en"
	coins = maxi(0, int(coins_raw))
	muted = bool(d.get("muted", false))

	var catalog_ids := {}
	for sk in SnakeSkins.CATALOG:
		catalog_ids[str(sk["id"])] = true

	unlocked_skins = ["emerald_dragon"]
	for item in (unlocked_raw as Array):
		var sid := str(item)
		if catalog_ids.has(sid) and not unlocked_skins.has(sid):
			unlocked_skins.append(sid)

	var eq := str(d.get("equipped_skin", "emerald_dragon"))
	equipped_skin = eq if unlocked_skins.has(eq) else "emerald_dragon"

	for k in records.keys():
		var rv = (records_raw as Dictionary).get(k, records[k])
		if typeof(rv) == TYPE_INT or typeof(rv) == TYPE_FLOAT:
			records[k] = maxi(0, int(rv))
		else:
			records[k] = 0

func reset_defaults() -> void:
	nickname = "SnakeKing"
	theme_mode = "light"
	difficulty = "classic"
	language = "en"
	coins = 0
	unlocked_skins = ["emerald_dragon"]
	equipped_skin = "emerald_dragon"
	muted = false
	for k in records.keys():
		records[k] = 0

var last_save_ok: bool = true

func save() -> bool:
	var payload := {
		"version": 2,
		"nickname": nickname,
		"theme_mode": theme_mode,
		"difficulty": difficulty,
		"language": language,
		"coins": coins,
		"unlocked_skins": unlocked_skins,
		"equipped_skin": equipped_skin,
		"muted": muted,
		"records": records,
	}
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		last_save_ok = false
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.flush()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP)
	var abs_dst := ProjectSettings.globalize_path(SAVE_PATH)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Never truncate the existing valid save on atomic rename failure
		DirAccess.remove_absolute(abs_tmp)
		last_save_ok = false
		return false
	last_save_ok = true
	return true

func set_nickname(new_nick: String) -> void:
	var clean := new_nick.strip_edges().substr(0, 12)
	nickname = clean if clean != "" else SnakeI18n.t("default_nick")
	save()

func set_theme_mode(new_mode: String) -> void:
	if new_mode == "light" or new_mode == "dark":
		theme_mode = new_mode
		save()

func set_difficulty(new_diff: String) -> void:
	if new_diff == "casual" or new_diff == "classic" or new_diff == "hard":
		difficulty = new_diff
		save()

func set_language(new_lang: String) -> void:
	if new_lang == "en" or new_lang == "zh":
		language = new_lang
		SnakeI18n.set_lang(language)
		save()

func has_skin(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)

func buy_skin(skin_id: String, price: int) -> bool:
	if has_skin(skin_id) or coins < price:
		return false
	var prev_coins := coins
	var prev_eq := equipped_skin
	coins -= price
	unlocked_skins.append(skin_id)
	equipped_skin = skin_id
	if not save():
		coins = prev_coins
		unlocked_skins.erase(skin_id)
		equipped_skin = prev_eq
		return false
	return true

func equip_skin(skin_id: String) -> bool:
	if not has_skin(skin_id):
		return false
	var prev_eq := equipped_skin
	equipped_skin = skin_id
	if not save():
		equipped_skin = prev_eq
		return false
	return true

func record_match(mode: String, length_val: int, kills_val: int, won: bool, coins_earned: int) -> bool:
	var prev_coins := coins
	var prev_records := records.duplicate(true)
	var is_new_record := false
	coins += maxi(0, coins_earned)
	records["total_games"] = int(records["total_games"]) + 1
	records["total_kills"] = int(records["total_kills"]) + maxi(0, kills_val)

	match mode:
		"endless":
			if length_val > int(records["endless_best_len"]):
				records["endless_best_len"] = length_val
				is_new_record = true
			if kills_val > int(records["endless_best_kills"]):
				records["endless_best_kills"] = kills_val
		"timed":
			if length_val > int(records["timed_best_len"]):
				records["timed_best_len"] = length_val
				is_new_record = true
			if won:
				records["timed_wins"] = int(records["timed_wins"]) + 1
		"team":
			if won:
				records["team_wins"] = int(records["team_wins"]) + 1
		"royale":
			if won:
				records["royale_wins"] = int(records["royale_wins"]) + 1
	if not save():
		coins = prev_coins
		records = prev_records
		return false
	return is_new_record

func get_mode_best_text(mode: String) -> String:
	match mode:
		"endless":
			return SnakeI18n.tf("best_endless", [int(records["endless_best_len"]), int(records["endless_best_kills"])])
		"timed":
			return SnakeI18n.tf("best_timed", [int(records["timed_best_len"]), int(records["timed_wins"])])
		"team":
			return SnakeI18n.tf("best_team", [int(records["team_wins"]), int(records["total_kills"])])
		"royale":
			return SnakeI18n.tf("best_royale", [int(records["royale_wins"]), int(records["total_games"])])
	return ""
