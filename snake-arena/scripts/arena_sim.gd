extends RefCounted
class_name SnakeArenaSim

## Single fixed-tick, order-independent, spatial-hash-accelerated arena simulation
## for Snake Arena Classic (4 modes: Endless, Timed 5:00, 3-Team Battle, Battle Royale).
## Classic modes use rectangular straight walls (authentic 4399 corner-trap gameplay);
## Battle Royale uses circular shrinking poison ring.

const WORLD_SIZE := 3200.0
const ARENA_CENTER := Vector2(1600.0, 1600.0)
const ARENA_RADIUS := 1460.0
const RECT_HALF_EXTENT := 1360.0
const CELL_SIZE := 96.0

const BASE_MASS := 32.0
const MIN_BOOST_MASS := 30.0
const CRUISE_SPEED := 192.0
const BOOST_SPEED := 352.0
const BOOST_MASS_COST_PER_SEC := 13.0
const BOOST_CRUMB_INTERVAL_MASS := 2.6

const AMBIENT_FOOD_TARGET := 320
const POWERUP_TARGET := 7
const TIMED_DURATION := 300.0
const TEAM_DURATION := 180.0
const TEAM_TARGET_SCORE := 2000
const RESPAWN_DELAY := 3.0
const SPAWN_SHIELD_DURATION := 3.0

const AI_NAMES := [
	"烈焰狂蛇", "蓝电游龙", "暗影刺客", "吞天巨蟒", "糖果小乖",
	"极速闪电", "翡翠蛇王", "黄金猎手", "星际行者", "冰霜魅影",
	"暴走大王", "贪吃阿呆", "深海霸主", "霓虹幻影", "赤色彗星",
	"铁甲狂龙", "青铜菜鸟", "彩虹甜心",
]

const FOOD_COLORS := [
	Color(0.16, 0.84, 0.56), Color(0.98, 0.34, 0.48), Color(0.20, 0.68, 0.98),
	Color(0.98, 0.74, 0.14), Color(0.68, 0.36, 0.98), Color(0.98, 0.48, 0.18),
]

const ROYALE_STAGES := [
	{"wait": 12.0, "shrink": 16.0, "target_r": 1040.0},
	{"wait": 10.0, "shrink": 16.0, "target_r": 660.0},
	{"wait": 8.0, "shrink": 15.0, "target_r": 320.0},
	{"wait": 6.0, "shrink": 14.0, "target_r": 95.0},
]

const DIFFICULTY_PROFILES := {
	"casual": {
		"label": "休闲",
		"spawn_shield": 4.5,
		"opening_grace": 24.0,
		"player_start_mass": 38.0,
		"giant_clearance": 440.0,
		"ai_clearance": 320.0,
		"giant_count": 3,
		"giant_mass_min": 145.0,
		"giant_mass_max": 190.0,
		"giant_can_hunt": false,
		"hunter_count": 1,
		"scan_mult": 0.72,
		"commit_sec": 0.65,
		"cutoff_range": 210.0,
		"cutoff_boost_range": 0.0,
		"coin_mult": 1.0,
	},
	"classic": {
		"label": "经典",
		"spawn_shield": 3.5,
		"opening_grace": 12.0,
		"player_start_mass": 32.0,
		"giant_clearance": 380.0,
		"ai_clearance": 280.0,
		"giant_count": 3,
		"giant_mass_min": 150.0,
		"giant_mass_max": 225.0,
		"giant_can_hunt": false,
		"hunter_count": 3,
		"scan_mult": 0.88,
		"commit_sec": 0.50,
		"cutoff_range": 265.0,
		"cutoff_boost_range": 185.0,
		"coin_mult": 1.15,
	},
	"hard": {
		"label": "高手",
		"spawn_shield": 2.5,
		"opening_grace": 4.0,
		"player_start_mass": 32.0,
		"giant_clearance": 260.0,
		"ai_clearance": 220.0,
		"giant_count": 4,
		"giant_mass_min": 180.0,
		"giant_mass_max": 270.0,
		"giant_can_hunt": true,
		"hunter_count": 6,
		"scan_mult": 1.15,
		"commit_sec": 0.30,
		"cutoff_range": 350.0,
		"cutoff_boost_range": 260.0,
		"coin_mult": 1.5,
	},
}

var mode: String = "endless" # endless | timed | team | royale
var difficulty: String = "classic" # casual | classic | hard
var demo_mode: bool = false
var match_over: bool = false
var match_won: bool = false
var match_result_title: String = ""
var match_result_reason: String = ""

var elapsed: float = 0.0
var time_left: float = 0.0
var tick_count: int = 0
var safe_radius: float = ARENA_RADIUS
var royale_stage_idx: int = 0
var royale_stage_timer: float = 0.0
var royale_shrinking: bool = false
var royale_stage_start_r: float = ARENA_RADIUS

var snakes: Array[Dictionary] = []
var foods: Array[Dictionary] = []
var events: Array[Dictionary] = []

var player_id: int = 1
var player_nickname: String = "蛇王玩家"
var player_skin_id: String = "emerald_dragon"
var player_respawn_timer: float = 0.0
var player_survival_time: float = 0.0 # Strictly alive duration (excludes respawn wait!)
var player_total_kills: int = 0
var player_best_len_this_match: int = 32
var player_coins_this_match: int = 0
var player_death_cause: String = ""
var player_final_rank: int = 1
var player_streak: int = 0
var player_streak_timer: float = 0.0
var last_killer_id: int = -1

var _next_snake_id: int = 1
var _next_food_id: int = 1
var _body_grid: Dictionary = {}
var _food_grid: Dictionary = {}
var _ai_respawn_queue: Array[Dictionary] = []
var _reverse_collision_order: bool = false

func is_rect_arena() -> bool:
	return mode != "royale"

func get_difficulty_profile() -> Dictionary:
	if DIFFICULTY_PROFILES.has(difficulty):
		return DIFFICULTY_PROFILES[difficulty]
	return DIFFICULTY_PROFILES["classic"]

func start_match(new_mode: String, equipped_skin: String, nick: String = "", is_demo: bool = false, new_difficulty: String = "classic") -> void:
	mode = new_mode
	difficulty = new_difficulty if DIFFICULTY_PROFILES.has(new_difficulty) else "classic"
	var prof := get_difficulty_profile()
	demo_mode = is_demo
	player_skin_id = equipped_skin
	player_nickname = nick.strip_edges().substr(0, 12) if nick.strip_edges() != "" else SnakeI18n.t("default_nick")
	match_over = false
	match_won = false
	match_result_title = ""
	match_result_reason = ""
	elapsed = 0.0
	tick_count = 0
	safe_radius = ARENA_RADIUS
	royale_stage_idx = 0
	royale_stage_timer = 0.0
	royale_shrinking = false
	royale_stage_start_r = ARENA_RADIUS

	snakes.clear()
	foods.clear()
	events.clear()
	_ai_respawn_queue.clear()
	_next_snake_id = 1
	_next_food_id = 1

	var start_mass := float(prof["player_start_mass"])
	player_respawn_timer = 0.0
	player_survival_time = 0.0
	player_total_kills = 0
	player_best_len_this_match = int(start_mass)
	player_coins_this_match = 0
	player_death_cause = ""
	player_final_rank = 1
	player_streak = 0
	player_streak_timer = 0.0
	last_killer_id = -1

	match mode:
		"timed":
			time_left = TIMED_DURATION
		"team":
			time_left = TEAM_DURATION
		_:
			time_left = 0.0

	for _i in range(AMBIENT_FOOD_TARGET):
		_spawn_ambient_food()
	for _i in range(POWERUP_TARGET):
		_spawn_powerup()

	if not demo_mode:
		var p_team := 0 if mode == "team" else -1
		var p_pos := _pick_safe_spawn(float(prof["ai_clearance"]))
		var p := _create_snake(true, player_nickname, player_skin_id, p_pos, randf() * TAU, start_mass, p_team, "player")
		p["spawn_shield"] = float(prof["spawn_shield"])
		player_id = int(p["id"])
		snakes.append(p)
	else:
		player_id = -1

	var ai_count := 14 if mode == "team" else 15
	if demo_mode:
		ai_count = 14
	var skin_ids: Array[String] = []
	for s in SnakeSkins.CATALOG:
		skin_ids.append(str(s["id"]))

	var giant_slots := int(prof["giant_count"])
	var hunter_quota := int(prof["hunter_count"])
	var hunters_assigned := 0
	for i in range(ai_count):
		var team_id := -1
		if mode == "team":
			if i < 4:
				team_id = 0
			elif i < 9:
				team_id = 1
			else:
				team_id = 2
		var is_giant := (mode == "endless" or mode == "timed" or demo_mode) and i < giant_slots
		var clearance := float(prof["giant_clearance"]) if is_giant else float(prof["ai_clearance"])
		var pos := _pick_safe_spawn(clearance)
		var init_mass := BASE_MASS + randf_range(0.0, 36.0)
		# Authentic 4399 Endless & Timed ecology: pre-grown Giant Snakes spaced safely away from opening spawn!
		if is_giant:
			init_mass = randf_range(float(prof["giant_mass_min"]), float(prof["giant_mass_max"]))
		elif mode == "royale":
			init_mass = BASE_MASS + randf_range(0.0, 12.0)

		var pers := "forager" if (i % 2 == 0) else "scavenger"
		var allow_hunter := (not is_giant) or bool(prof["giant_can_hunt"])
		if allow_hunter and hunters_assigned < hunter_quota and (i >= giant_slots or bool(prof["giant_can_hunt"])):
			pers = "hunter"
			hunters_assigned += 1

		var sk: String = skin_ids[(i + 1) % skin_ids.size()]
		var ai := _create_snake(
			false,
			SnakeI18n.ai_name(i),
			sk,
			pos,
			randf() * TAU,
			init_mass,
			team_id,
			pers
		)
		snakes.append(ai)

func _pick_safe_spawn(min_clearance: float) -> Vector2:
	var best_pos := ARENA_CENTER
	var best_dist := -1.0
	for _attempt in range(36):
		var cand: Vector2
		if is_rect_arena():
			var lim := RECT_HALF_EXTENT - 220.0
			cand = ARENA_CENTER + Vector2(randf_range(-lim, lim), randf_range(-lim, lim))
		else:
			var max_r := maxf(180.0, safe_radius - 190.0)
			var ang := randf() * TAU
			var dist := sqrt(randf()) * max_r
			cand = ARENA_CENTER + Vector2(cos(ang), sin(ang)) * dist
		var nearest := 99999.0
		for s in snakes:
			if not s["alive"]:
				continue
			var d := cand.distance_to(s["head"])
			if d < nearest:
				nearest = d
			var segs: PackedVector2Array = s["segments"]
			if segs.size() >= 6:
				var mid_d := cand.distance_to(segs[segs.size() / 2])
				if mid_d < nearest:
					nearest = mid_d
		if nearest >= min_clearance:
			return cand
		if nearest > best_dist:
			best_dist = nearest
			best_pos = cand
	return best_pos

static func mass_to_radius(mass: float) -> float:
	return clampf(11.0 + 3.4 * log(1.0 + maxf(0.0, mass - BASE_MASS) / 36.0), 11.0, 28.0)

static func mass_to_segment_count(mass: float) -> int:
	return clampi(int(round(8.0 + mass * 0.28)), 10, 160)

static func radius_to_turn_rate(radius: float, boosting: bool = false) -> float:
	# Small snakes turn nimbly; boost grants +32% turn compensation so high-speed cutoffs stay razor sharp
	var base := clampf(6.8 - (radius - 11.0) * 0.16, 2.8, 6.8)
	return base * (1.32 if boosting else 1.0)

func _create_snake(
	is_player: bool,
	snake_name: String,
	skin_id: String,
	start_pos: Vector2,
	angle: float,
	init_mass: float,
	team_id: int,
	personality: String
) -> Dictionary:
	var sid := _next_snake_id
	_next_snake_id += 1
	var r := mass_to_radius(init_mass)
	var seg_count := mass_to_segment_count(init_mass)
	var spacing := r * 0.62
	var back := Vector2(-cos(angle), -sin(angle))

	var path := PackedVector2Array()
	var segs := PackedVector2Array()
	var total_path_len := float(seg_count) * spacing + 40.0
	var path_step := 4.5
	var path_pts := maxi(16, int(ceil(total_path_len / path_step)))
	path.resize(path_pts)
	for i in range(path_pts):
		path[i] = start_pos + back * (float(i) * path_step)
	segs.resize(seg_count)
	for i in range(seg_count):
		segs[i] = start_pos + back * (float(i) * spacing)

	return {
		"id": sid,
		"is_player": is_player,
		"name": snake_name,
		"skin_id": skin_id,
		"team_id": team_id,
		"personality": personality,
		"alive": true,
		"head": start_pos,
		"prev_head": start_pos,
		"heading": angle,
		"target_dir": Vector2(cos(angle), sin(angle)),
		"mass": init_mass,
		"radius": r,
		"boosting": false,
		"was_boosting": false,
		"boost_crumb_acc": 0.0,
		"boost_mass_spent": 0.0,
		"kills": 0,
		"spawn_shield": SPAWN_SHIELD_DURATION,
		"buff_magnet": 0.0,
		"buff_double": 0.0,
		"buff_shield": 0.0,
		"chomp_timer": 0.0,
		"blink_cooldown": randf_range(1.2, 4.0),
		"blinking": false,
		"in_poison": false,
		"path": path,
		"segments": segs,
		"ai_target": start_pos + Vector2(cos(angle), sin(angle)) * 220.0,
		"ai_want_boost": false,
		"ai_commit_timer": 0.0,
		"ai_wander_angle": angle,
	}

func _clamp_inside_arena(pos: Vector2, margin: float) -> Vector2:
	if is_rect_arena():
		var lim := RECT_HALF_EXTENT - margin
		return Vector2(
			clampf(pos.x, ARENA_CENTER.x - lim, ARENA_CENTER.x + lim),
			clampf(pos.y, ARENA_CENTER.y - lim, ARENA_CENTER.y + lim)
		)
	var rel := pos - ARENA_CENTER
	var max_r := ARENA_RADIUS - margin
	if rel.length() > max_r:
		return ARENA_CENTER + rel.normalized() * max_r
	return pos

func _spawn_ambient_food() -> void:
	var pos: Vector2
	if is_rect_arena():
		var lim := RECT_HALF_EXTENT - 42.0
		pos = ARENA_CENTER + Vector2(randf_range(-lim, lim), randf_range(-lim, lim))
	else:
		var max_r := maxf(100.0, minf(ARENA_RADIUS - 40.0, safe_radius - 28.0))
		var ang := randf() * TAU
		var dist := sqrt(randf()) * max_r
		pos = ARENA_CENTER + Vector2(cos(ang), sin(ang)) * dist
	var big := randf() < 0.15
	foods.append({
		"id": _next_food_id,
		"kind": "ambient",
		"pos": pos,
		"value": 3.2 if big else 1.2,
		"radius": 7.8 if big else 5.2,
		"color": FOOD_COLORS[randi() % FOOD_COLORS.size()],
		"phase": randf() * TAU,
		"ttl": -1.0,
		"pull_snake_id": -1,
		"pull_t": 0.0,
		"pull_start": pos,
	})
	_next_food_id += 1

func _spawn_boost_crumb(pos: Vector2, col: Color) -> void:
	foods.append({
		"id": _next_food_id,
		"kind": "boost_crumb",
		"pos": _clamp_inside_arena(pos, 18.0),
		"value": 1.6,
		"radius": 5.8,
		"color": col,
		"phase": randf() * TAU,
		"ttl": 18.0,
		"pull_snake_id": -1,
		"pull_t": 0.0,
		"pull_start": pos,
	})
	_next_food_id += 1

func _spawn_corpse_loot(snake: Dictionary) -> void:
	var segs: PackedVector2Array = snake["segments"]
	if segs.is_empty():
		return
	var skin := SnakeSkins.get_skin(str(snake["skin_id"]))
	# Uncapped mass conservation: giant snakes burst into truly massive jackpot feasts!
	var budget := maxf(18.0, float(snake["mass"]) * 0.78)
	var orb_count := clampi(int(round(float(segs.size()) * 0.45)), 6, 64)
	var val_each := maxf(3.2, budget / float(orb_count))
	for i in range(orb_count):
		var s_idx := clampi(int(round(float(i) * float(segs.size() - 1) / float(maxi(1, orb_count - 1)))), 0, segs.size() - 1)
		var jitter := Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
		var pos := _clamp_inside_arena(segs[s_idx] + jitter, 24.0)
		var col := SnakeSkins.segment_color(skin, s_idx, int(snake["team_id"]), true, elapsed)
		foods.append({
			"id": _next_food_id,
			"kind": "corpse",
			"pos": pos,
			"value": val_each,
			"radius": clampf(8.5 + sqrt(val_each) * 1.45, 9.0, 16.5),
			"color": col,
			"phase": float(i) * 0.35, # Wave ripple shine along the corpse spine!
			"ttl": 28.0,
			"pull_snake_id": -1,
			"pull_t": 0.0,
			"pull_start": pos,
		})
		_next_food_id += 1
	events.append({
		"type": "corpse_burst",
		"points": segs,
		"color": skin["glow"] if int(snake["team_id"]) < 0 else SnakeSkins.get_team(int(snake["team_id"]))["glow"],
		"is_giant": float(snake["mass"]) >= 120.0,
	})

func _spawn_powerup() -> void:
	var kinds := ["magnet", "double", "shield"]
	var pkind: String = kinds[randi() % kinds.size()]
	var pos: Vector2
	if is_rect_arena():
		var lim := RECT_HALF_EXTENT - 140.0
		pos = ARENA_CENTER + Vector2(randf_range(-lim, lim), randf_range(-lim, lim))
	else:
		var max_r := maxf(120.0, minf(ARENA_RADIUS - 140.0, safe_radius - 90.0))
		var ang := randf() * TAU
		var dist := sqrt(randf()) * max_r
		pos = ARENA_CENTER + Vector2(cos(ang), sin(ang)) * dist
	var col := Color(0.92, 0.24, 0.80) if pkind == "magnet" else (Color(0.98, 0.72, 0.08) if pkind == "double" else Color(0.14, 0.76, 0.96))
	foods.append({
		"id": _next_food_id,
		"kind": "powerup",
		"power_type": pkind,
		"pos": pos,
		"value": 4.0,
		"radius": 15.5,
		"color": col,
		"phase": randf() * TAU,
		"ttl": 45.0,
		"pull_snake_id": -1,
		"pull_t": 0.0,
		"pull_start": pos,
	})
	_next_food_id += 1

func get_player() -> Dictionary:
	for s in snakes:
		if int(s["id"]) == player_id:
			return s
	return {}

func get_snake_by_id(sid: int) -> Dictionary:
	for s in snakes:
		if int(s["id"]) == sid:
			return s
	return {}

func step(delta: float, player_steer_dir: Vector2, player_want_boost: bool) -> void:
	events.clear()
	if match_over:
		return

	tick_count += 1
	elapsed += delta

	var p_pre := get_player()
	if not demo_mode and not p_pre.is_empty() and bool(p_pre["alive"]):
		player_survival_time += delta

	if player_streak_timer > 0.0:
		player_streak_timer = maxf(0.0, player_streak_timer - delta)
		if player_streak_timer <= 0.0:
			player_streak = 0

	if mode == "timed" or mode == "team":
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			_finish_timed_or_team_match(false)
			return
	elif mode == "royale":
		_update_royale_zone(delta)

	if not demo_mode and player_respawn_timer > 0.0:
		player_respawn_timer = maxf(0.0, player_respawn_timer - delta)
		if player_respawn_timer <= 0.0:
			_respawn_player()

	for i in range(_ai_respawn_queue.size() - 1, -1, -1):
		var q: Dictionary = _ai_respawn_queue[i]
		q["timer"] = float(q["timer"]) - delta
		if float(q["timer"]) <= 0.0:
			_ai_respawn_queue.remove_at(i)
			_spawn_replacement_ai(int(q["team_id"]), str(q["personality"]))

	_rebuild_food_grid()
	_rebuild_body_grid()

	for s in snakes:
		if not s["alive"]:
			continue
		s["spawn_shield"] = maxf(0.0, float(s["spawn_shield"]) - delta)
		s["buff_magnet"] = maxf(0.0, float(s["buff_magnet"]) - delta)
		s["buff_double"] = maxf(0.0, float(s["buff_double"]) - delta)
		s["buff_shield"] = maxf(0.0, float(s["buff_shield"]) - delta)
		s["chomp_timer"] = maxf(0.0, float(s["chomp_timer"]) - delta)

		# Natural periodic eye blink animation
		s["blink_cooldown"] = float(s["blink_cooldown"]) - delta
		if float(s["blink_cooldown"]) <= 0.0:
			if bool(s["blinking"]):
				s["blinking"] = false
				s["blink_cooldown"] = randf_range(2.6, 4.8)
			else:
				s["blinking"] = true
				s["blink_cooldown"] = 0.13

		var want_dir: Vector2
		var want_boost := false
		if s["is_player"]:
			if player_steer_dir.length_squared() > 0.001:
				want_dir = player_steer_dir.normalized()
			else:
				want_dir = Vector2(cos(float(s["heading"])), sin(float(s["heading"])))
			want_boost = player_want_boost
		else:
			var ai_cmd := _compute_ai_steering(s, delta)
			want_dir = ai_cmd["dir"]
			want_boost = bool(ai_cmd["boost"])

		s["target_dir"] = want_dir
		_move_snake(s, want_dir, want_boost, delta)

	_rebuild_body_grid()
	_update_foods_and_pickups(delta)
	_resolve_collisions_simultaneously(delta)
	_maintain_food_ecology()

	var p := get_player()
	if not p.is_empty() and p["alive"]:
		player_best_len_this_match = maxi(player_best_len_this_match, int(round(float(p["mass"]))))

	if mode == "team" and not demo_mode and not match_over:
		var ts := get_team_scores()
		if ts[0] >= TEAM_TARGET_SCORE or ts[1] >= TEAM_TARGET_SCORE or ts[2] >= TEAM_TARGET_SCORE:
			_finish_timed_or_team_match(true)
	elif mode == "royale" and not demo_mode:
		_check_royale_end()

func _update_royale_zone(delta: float) -> void:
	if royale_stage_idx >= ROYALE_STAGES.size():
		return
	var st: Dictionary = ROYALE_STAGES[royale_stage_idx]
	royale_stage_timer += delta
	if not royale_shrinking:
		if royale_stage_timer >= float(st["wait"]):
			royale_shrinking = true
			royale_stage_timer = 0.0
			royale_stage_start_r = safe_radius
			events.append({"type": "zone_shrink", "stage": royale_stage_idx + 1})
	else:
		var t := clampf(royale_stage_timer / float(st["shrink"]), 0.0, 1.0)
		safe_radius = lerpf(royale_stage_start_r, float(st["target_r"]), t)
		if t >= 1.0:
			royale_shrinking = false
			royale_stage_timer = 0.0
			royale_stage_idx += 1

func _move_snake(s: Dictionary, want_dir: Vector2, want_boost: bool, delta: float) -> void:
	var r := mass_to_radius(float(s["mass"]))
	s["radius"] = r
	var can_boost := want_boost and float(s["mass"]) > MIN_BOOST_MASS
	s["was_boosting"] = s["boosting"]
	s["boosting"] = can_boost
	if s["is_player"]:
		if can_boost and not bool(s["was_boosting"]):
			events.append({"type": "boost_start"})
		elif not can_boost and bool(s["was_boosting"]):
			events.append({"type": "boost_end"})

	var cur_h := float(s["heading"])
	var want_h := atan2(want_dir.y, want_dir.x)
	var diff := wrapf(want_h - cur_h, -PI, PI)
	var max_turn := radius_to_turn_rate(r, can_boost) * delta
	cur_h = wrapf(cur_h + clampf(diff, -max_turn, max_turn), -PI, PI)
	s["heading"] = cur_h

	var speed := BOOST_SPEED if can_boost else CRUISE_SPEED
	s["prev_head"] = s["head"]
	var new_head: Vector2 = (s["head"] as Vector2) + Vector2(cos(cur_h), sin(cur_h)) * (speed * delta)
	s["head"] = new_head

	if can_boost:
		var prev_mass := float(s["mass"])
		var new_mass := maxf(MIN_BOOST_MASS, prev_mass - BOOST_MASS_COST_PER_SEC * delta)
		var actual_cost := maxf(0.0, prev_mass - new_mass)
		s["mass"] = new_mass
		s["boost_mass_spent"] = float(s["boost_mass_spent"]) + actual_cost
		s["boost_crumb_acc"] = float(s["boost_crumb_acc"]) + actual_cost
		if float(s["boost_crumb_acc"]) >= BOOST_CRUMB_INTERVAL_MASS:
			s["boost_crumb_acc"] = float(s["boost_crumb_acc"]) - BOOST_CRUMB_INTERVAL_MASS
			var segs: PackedVector2Array = s["segments"]
			if segs.size() > 0:
				var skin := SnakeSkins.get_skin(str(s["skin_id"]))
				var crumb_col: Color = SnakeSkins.get_team(int(s["team_id"]))["glow"] if int(s["team_id"]) >= 0 else skin["glow"]
				_spawn_boost_crumb(segs[segs.size() - 1], crumb_col)

	var path: PackedVector2Array = s["path"]
	var seg_count := mass_to_segment_count(float(s["mass"]))
	var spacing := r * 0.62
	var needed_path_len := float(seg_count + 2) * spacing + 24.0

	if path.size() == 0 or new_head.distance_to(path[0]) >= 3.0:
		var new_path := PackedVector2Array()
		new_path.resize(path.size() + 1)
		new_path[0] = new_head
		var acc_len := 0.0
		var keep := 1
		var prev_p := new_head
		for i in range(path.size()):
			var pt := path[i]
			acc_len += prev_p.distance_to(pt)
			new_path[keep] = pt
			keep += 1
			prev_p = pt
			if acc_len >= needed_path_len:
				break
		new_path.resize(keep)
		path = new_path
		s["path"] = path
	else:
		path[0] = new_head
		s["path"] = path

	var segs_out := PackedVector2Array()
	segs_out.resize(seg_count)
	segs_out[0] = new_head
	var p_idx := 0
	var p_dist := 0.0
	for seg_i in range(1, seg_count):
		var target_d := float(seg_i) * spacing
		while p_idx < path.size() - 1:
			var seg_len := path[p_idx].distance_to(path[p_idx + 1])
			if p_dist + seg_len >= target_d and seg_len > 0.001:
				var t := (target_d - p_dist) / seg_len
				segs_out[seg_i] = path[p_idx].lerp(path[p_idx + 1], t)
				break
			p_dist += seg_len
			p_idx += 1
		if p_idx >= path.size() - 1:
			segs_out[seg_i] = path[path.size() - 1]
	s["segments"] = segs_out

func _cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL_SIZE)), int(floor(pos.y / CELL_SIZE)))

func _rebuild_food_grid() -> void:
	_food_grid.clear()
	for i in range(foods.size()):
		var c := _cell_of(foods[i]["pos"])
		if not _food_grid.has(c):
			_food_grid[c] = []
		(_food_grid[c] as Array).append(i)

func _rebuild_body_grid() -> void:
	_body_grid.clear()
	for s_idx in range(snakes.size()):
		var s := snakes[s_idx]
		if not s["alive"]:
			continue
		var segs: PackedVector2Array = s["segments"]
		var base_r := float(s["radius"])
		var denom := float(maxi(1, segs.size() - 1))
		for i in range(0, segs.size() - 1):
			var a := segs[i]
			var b := segs[i + 1]
			var t := float(i) / denom
			var taper := 1.0 - maxf(0.0, (t - 0.72) / 0.28) * 0.56
			var r := base_r * taper
			var min_x := int(floor((minf(a.x, b.x) - r) / CELL_SIZE))
			var max_x := int(floor((maxf(a.x, b.x) + r) / CELL_SIZE))
			var min_y := int(floor((minf(a.y, b.y) - r) / CELL_SIZE))
			var max_y := int(floor((maxf(a.y, b.y) + r) / CELL_SIZE))
			var entry := {"s_idx": s_idx, "seg_i": i, "a": a, "b": b, "r": r}
			for cy in range(min_y, max_y + 1):
				for cx in range(min_x, max_x + 1):
					var key := Vector2i(cx, cy)
					if not _body_grid.has(key):
						_body_grid[key] = []
					(_body_grid[key] as Array).append(entry)

func _update_foods_and_pickups(delta: float) -> void:
	var snake_by_id: Dictionary = {}
	for s in snakes:
		if s["alive"]:
			snake_by_id[int(s["id"])] = s

	var remove_indices: Array[int] = []

	for f_idx in range(foods.size()):
		var f := foods[f_idx]
		if float(f["ttl"]) > 0.0:
			f["ttl"] = float(f["ttl"]) - delta
			if float(f["ttl"]) <= 0.0:
				remove_indices.append(f_idx)
				continue

		var pull_sid := int(f["pull_snake_id"])
		if pull_sid != -1:
			if not snake_by_id.has(pull_sid):
				f["pull_snake_id"] = -1
				f["pull_t"] = 0.0
			else:
				var target_s: Dictionary = snake_by_id[pull_sid]
				f["pull_t"] = minf(1.0, float(f["pull_t"]) + delta * 5.8)
				var t := float(f["pull_t"])
				var start_p: Vector2 = f["pull_start"]
				var end_p: Vector2 = target_s["head"]
				var mid := (start_p + end_p) * 0.5
				var perp := (end_p - start_p).orthogonal().normalized() * (22.0 * (1.0 - t))
				var ctrl := mid + perp
				var u := 1.0 - t
				f["pos"] = u * u * start_p + 2.0 * u * t * ctrl + t * t * end_p
				if t >= 0.96 or (f["pos"] as Vector2).distance_to(end_p) <= float(target_s["radius"]) + 6.0:
					_award_food_to_snake(target_s, f)
					remove_indices.append(f_idx)
				continue

	var claimed_set: Dictionary = {}
	for idx in remove_indices:
		claimed_set[idx] = true

	# Pass A: Direct contact wins first (closest snake wins, stable ID tie-break)
	var direct_winners: Dictionary = {}
	for s in snakes:
		if not s["alive"]:
			continue
		var head: Vector2 = s["head"]
		var r := float(s["radius"])
		var direct_r := r + 10.0
		var cell_span := int(ceil((direct_r + 18.0) / CELL_SIZE))
		var hc := _cell_of(head)
		var sid := int(s["id"])
		for cy in range(hc.y - cell_span, hc.y + cell_span + 1):
			for cx in range(hc.x - cell_span, hc.x + cell_span + 1):
				var key := Vector2i(cx, cy)
				if not _food_grid.has(key):
					continue
				for f_idx_raw in _food_grid[key]:
					var f_idx := int(f_idx_raw)
					if claimed_set.has(f_idx):
						continue
					var f := foods[f_idx]
					if int(f["pull_snake_id"]) != -1:
						continue
					var max_d := direct_r + float(f["radius"])
					var d2 := head.distance_squared_to(f["pos"])
					if d2 <= max_d * max_d:
						if not direct_winners.has(f_idx):
							direct_winners[f_idx] = {"snake": s, "dist_sq": d2, "sid": sid}
						else:
							var prev: Dictionary = direct_winners[f_idx]
							if d2 < float(prev["dist_sq"]) - 0.01 or (absf(d2 - float(prev["dist_sq"])) <= 0.01 and sid < int(prev["sid"])):
								direct_winners[f_idx] = {"snake": s, "dist_sq": d2, "sid": sid}

	for f_idx_raw in direct_winners.keys():
		var f_idx := int(f_idx_raw)
		claimed_set[f_idx] = true
		remove_indices.append(f_idx)
		_award_food_to_snake(direct_winners[f_idx]["snake"], foods[f_idx])

	# Pass B: Magnet suction claims for remaining unclaimed pellets
	var magnet_winners: Dictionary = {}
	for s in snakes:
		if not s["alive"]:
			continue
		var head: Vector2 = s["head"]
		var r := float(s["radius"])
		var has_magnet := float(s["buff_magnet"]) > 0.0
		var pull_r := (r + 145.0) if has_magnet else (r + 30.0)
		var cell_span := int(ceil(pull_r / CELL_SIZE))
		var hc := _cell_of(head)
		var sid := int(s["id"])
		for cy in range(hc.y - cell_span, hc.y + cell_span + 1):
			for cx in range(hc.x - cell_span, hc.x + cell_span + 1):
				var key := Vector2i(cx, cy)
				if not _food_grid.has(key):
					continue
				for f_idx_raw in _food_grid[key]:
					var f_idx := int(f_idx_raw)
					if claimed_set.has(f_idx):
						continue
					var f := foods[f_idx]
					if int(f["pull_snake_id"]) != -1 or str(f["kind"]) == "powerup":
						continue
					var max_d := pull_r + float(f["radius"])
					var d2 := head.distance_squared_to(f["pos"])
					if d2 <= max_d * max_d:
						if not magnet_winners.has(f_idx):
							magnet_winners[f_idx] = {"sid": sid, "dist_sq": d2}
						else:
							var prev: Dictionary = magnet_winners[f_idx]
							if d2 < float(prev["dist_sq"]) - 0.01 or (absf(d2 - float(prev["dist_sq"])) <= 0.01 and sid < int(prev["sid"])):
								magnet_winners[f_idx] = {"sid": sid, "dist_sq": d2}

	for f_idx_raw in magnet_winners.keys():
		var f_idx := int(f_idx_raw)
		var f := foods[f_idx]
		f["pull_snake_id"] = int(magnet_winners[f_idx]["sid"])
		f["pull_t"] = 0.0
		f["pull_start"] = f["pos"]

	if not remove_indices.is_empty():
		remove_indices.sort()
		var last_removed := -1
		for i in range(remove_indices.size() - 1, -1, -1):
			var idx := remove_indices[i]
			if idx != last_removed and idx >= 0 and idx < foods.size():
				foods.remove_at(idx)
				last_removed = idx

func _award_food_to_snake(s: Dictionary, f: Dictionary) -> void:
	var mult := 2.0 if float(s["buff_double"]) > 0.0 else 1.0
	var gain := float(f["value"]) * mult
	s["mass"] = float(s["mass"]) + gain
	s["chomp_timer"] = 0.22
	var kind := str(f["kind"])
	if kind == "powerup":
		var pt := str(f.get("power_type", "magnet"))
		match pt:
			"magnet":
				s["buff_magnet"] = 9.0
			"double":
				s["buff_double"] = 10.0
			"shield":
				s["buff_shield"] = 8.0
		if s["is_player"]:
			events.append({"type": "powerup", "power_type": pt, "pos": f["pos"]})
	elif s["is_player"]:
		if kind == "corpse":
			events.append({"type": "eat_big", "pos": f["pos"], "gain": gain, "color": f["color"]})
		else:
			events.append({"type": "eat", "pos": f["pos"], "gain": gain, "color": f["color"]})

static func _dist_seg_to_seg_sq(p1: Vector2, q1: Vector2, p2: Vector2, q2: Vector2) -> float:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 0.00001 and e <= 0.00001:
		return p1.distance_squared_to(p2)
	if a <= 0.00001:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.00001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			if denom > 0.00001:
				s = clampf((b * f - c * e) / denom, 0.0, 1.0)
			else:
				s = 0.0
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	var c1 := p1 + d1 * s
	var c2 := p2 + d2 * t
	return c1.distance_squared_to(c2)

func _hit_arena_wall(head: Vector2, r: float) -> bool:
	if is_rect_arena():
		var lim := RECT_HALF_EXTENT - r * 0.72
		return absf(head.x - ARENA_CENTER.x) >= lim or absf(head.y - ARENA_CENTER.y) >= lim
	return head.distance_to(ARENA_CENTER) + r * 0.72 >= ARENA_RADIUS

func _resolve_collisions_simultaneously(delta: float) -> void:
	var deaths: Dictionary = {}

	var indices := range(snakes.size())
	if _reverse_collision_order:
		indices = range(snakes.size() - 1, -1, -1)

	for s_idx in indices:
		var s := snakes[s_idx]
		if not s["alive"]:
			continue
		var head: Vector2 = s["head"]
		var prev_head: Vector2 = s["prev_head"]
		var r := float(s["radius"])
		var spawn_prot := float(s["spawn_shield"]) > 0.0
		var buff_prot := float(s["buff_shield"]) > 0.0

		if _hit_arena_wall(head, r):
			deaths[s_idx] = {"killer_idx": -1, "cause": SnakeI18n.t("cause_wall")}
			continue

		if mode == "royale":
			var outside := head.distance_to(ARENA_CENTER) > safe_radius
			s["in_poison"] = outside
			if outside:
				s["mass"] = float(s["mass"]) - 22.0 * delta
				if float(s["mass"]) < BASE_MASS * 0.65:
					deaths[s_idx] = {"killer_idx": -1, "cause": SnakeI18n.t("cause_poison")}
					continue
		else:
			s["in_poison"] = false

		if spawn_prot or buff_prot:
			continue

		var min_x := int(floor((minf(prev_head.x, head.x) - r - 30.0) / CELL_SIZE))
		var max_x := int(floor((maxf(prev_head.x, head.x) + r + 30.0) / CELL_SIZE))
		var min_y := int(floor((minf(prev_head.y, head.y) - r - 30.0) / CELL_SIZE))
		var max_y := int(floor((maxf(prev_head.y, head.y) + r + 30.0) / CELL_SIZE))

		var hit_killer := -1
		var hit_is_head := false
		var best_hit_d2 := 99999999.0

		for cy in range(min_y, max_y + 1):
			for cx in range(min_x, max_x + 1):
				var key := Vector2i(cx, cy)
				if not _body_grid.has(key):
					continue
				for entry in _body_grid[key]:
					var other_idx := int(entry["s_idx"])
					if other_idx == s_idx:
						continue
					var other := snakes[other_idx]
					if not other["alive"]:
						continue
					if mode == "team" and int(s["team_id"]) >= 0 and int(s["team_id"]) == int(other["team_id"]):
						continue
					if float(other["spawn_shield"]) > 0.0:
						continue
					var hit_r := (r + float(entry["r"])) * 0.78
					var d2 := _dist_seg_to_seg_sq(prev_head, head, entry["a"], entry["b"])
					if d2 <= hit_r * hit_r and d2 < best_hit_d2:
						best_hit_d2 = d2
						hit_killer = other_idx
						hit_is_head = (int(entry["seg_i"]) == 0)

		if hit_killer != -1:
			var k_name := str(snakes[hit_killer]["name"])
			var cause_txt := SnakeI18n.tf("cause_head", [k_name]) if hit_is_head else SnakeI18n.tf("cause_body", [k_name])
			deaths[s_idx] = {"killer_idx": hit_killer, "cause": cause_txt}

	var dead_keys := deaths.keys()
	dead_keys.sort()
	var player_died_this_tick := false

	for dead_idx_raw in dead_keys:
		var dead_idx := int(dead_idx_raw)
		var info: Dictionary = deaths[dead_idx]
		var victim := snakes[dead_idx]
		if not victim["alive"]:
			continue
		victim["alive"] = false
		_spawn_corpse_loot(victim)

		var killer_idx := int(info["killer_idx"])
		if killer_idx >= 0 and killer_idx < snakes.size() and killer_idx != dead_idx:
			var killer := snakes[killer_idx]
			killer["kills"] = int(killer["kills"]) + 1
			if killer["is_player"]:
				player_total_kills += 1
				player_streak += 1
				player_streak_timer = 7.5
				var giant_bonus := 25 if float(victim["mass"]) >= 120.0 else 0
				var kill_coin := 15 + mini(player_streak - 1, 4) * 5 + giant_bonus
				player_coins_this_match += kill_coin
				events.append({
					"type": "kill",
					"victim_name": victim["name"],
					"streak": player_streak,
					"coins": kill_coin,
					"is_giant": float(victim["mass"]) >= 120.0,
					"pos": victim["head"],
				})

		if victim["is_player"]:
			player_died_this_tick = true
			player_death_cause = str(info["cause"])
			last_killer_id = int(snakes[killer_idx]["id"]) if (killer_idx >= 0 and killer_idx < snakes.size()) else -1
			events.append({"type": "player_death", "cause": player_death_cause, "pos": victim["head"]})
		else:
			if mode != "royale":
				_ai_respawn_queue.append({
					"timer": RESPAWN_DELAY if (mode == "timed" or mode == "team") else 2.2,
					"team_id": int(victim["team_id"]),
					"personality": str(victim["personality"]),
				})

	if player_died_this_tick:
		if mode == "timed" or mode == "team":
			player_respawn_timer = RESPAWN_DELAY
		else:
			_finish_player_eliminated()

func _respawn_player() -> void:
	var p := get_player()
	if p.is_empty():
		return
	var prof := get_difficulty_profile()
	var p_team := 0 if mode == "team" else -1
	var pos := _pick_safe_spawn(float(prof["ai_clearance"]))
	var fresh := _create_snake(true, player_nickname, player_skin_id, pos, randf() * TAU, float(prof["player_start_mass"]), p_team, "player")
	fresh["spawn_shield"] = float(prof["spawn_shield"])
	fresh["id"] = player_id
	fresh["kills"] = player_total_kills
	for i in range(snakes.size()):
		if int(snakes[i]["id"]) == player_id:
			snakes[i] = fresh
			break
	last_killer_id = -1
	events.append({"type": "player_respawn", "pos": pos})

func _spawn_replacement_ai(team_id: int, personality: String) -> void:
	var skin_ids: Array[String] = []
	for sk in SnakeSkins.CATALOG:
		skin_ids.append(str(sk["id"]))
	var pos := _pick_safe_spawn(200.0)
	var init_mass := BASE_MASS + randf_range(0.0, 32.0)
	var ai := _create_snake(
		false,
		SnakeI18n.ai_name(randi()),
		skin_ids[randi() % skin_ids.size()],
		pos,
		randf() * TAU,
		init_mass,
		team_id,
		personality
	)
	for i in range(snakes.size()):
		if not snakes[i]["is_player"] and not snakes[i]["alive"]:
			snakes[i] = ai
			return
	snakes.append(ai)

func _maintain_food_ecology() -> void:
	var ambient_count := 0
	var powerup_count := 0
	for f in foods:
		var k := str(f["kind"])
		if k == "ambient":
			ambient_count += 1
		elif k == "powerup":
			powerup_count += 1
	var to_add := mini(6, AMBIENT_FOOD_TARGET - ambient_count)
	for _i in range(maxi(0, to_add)):
		_spawn_ambient_food()
	if powerup_count < POWERUP_TARGET and tick_count % 30 == 0:
		_spawn_powerup()

func _compute_ai_steering(s: Dictionary, delta: float) -> Dictionary:
	var head: Vector2 = s["head"]
	var heading := float(s["heading"])
	var fwd := Vector2(cos(heading), sin(heading))
	var r := float(s["radius"])
	var sid := int(s["id"])
	var personality := str(s["personality"])

	# 1. Every-tick rectangular or circular boundary & poison-ring avoidance
	if is_rect_arena():
		var lim := RECT_HALF_EXTENT - 155.0
		var wall_push := Vector2.ZERO
		if head.x - ARENA_CENTER.x > lim:
			wall_push.x -= 1.0
		elif head.x - ARENA_CENTER.x < -lim:
			wall_push.x += 1.0
		if head.y - ARENA_CENTER.y > lim:
			wall_push.y -= 1.0
		elif head.y - ARENA_CENTER.y < -lim:
			wall_push.y += 1.0
		if wall_push.length_squared() > 0.01:
			return {"dir": wall_push.normalized(), "boost": false}
	else:
		var to_center := ARENA_CENTER - head
		var dist_c := to_center.length()
		var boundary_limit := minf(ARENA_RADIUS - 150.0, safe_radius - 110.0)
		if dist_c > boundary_limit and dist_c > 1.0:
			return {"dir": to_center.normalized(), "boost": dist_c > safe_radius - 20.0}

	# 2. Every-tick multi-ray local obstacle avoidance (scaled cleanly by difficulty!)
	var prof := get_difficulty_profile()
	var danger_vec := Vector2.ZERO
	var threat_near := false
	var scan_r := (118.0 + r * 2.5) * float(prof["scan_mult"])
	var hc := _cell_of(head)
	var span := int(ceil(scan_r / CELL_SIZE))
	for cy in range(hc.y - span, hc.y + span + 1):
		for cx in range(hc.x - span, hc.x + span + 1):
			var key := Vector2i(cx, cy)
			if not _body_grid.has(key):
				continue
			for entry in _body_grid[key]:
				var o_idx := int(entry["s_idx"])
				var other := snakes[o_idx]
				if int(other["id"]) == sid or not other["alive"]:
					continue
				if mode == "team" and int(s["team_id"]) >= 0 and int(s["team_id"]) == int(other["team_id"]):
					continue
				var seg_mid: Vector2 = (entry["a"] + entry["b"]) * 0.5
				var rel := seg_mid - head
				var d := rel.length()
				if d < 0.01 or d > scan_r:
					continue
				var ahead := rel.normalized().dot(fwd)
				if ahead > -0.15:
					var weight := pow(1.0 - d / scan_r, 2.0) * (1.2 + ahead)
					danger_vec -= rel.normalized() * weight
					if d < (64.0 + r + float(entry["r"])) * float(prof["scan_mult"]):
						threat_near = true

	if threat_near and danger_vec.length_squared() > 0.01:
		return {"dir": danger_vec.normalized(), "boost": false}

	# 3. Staggered high-level target selection (Opening grace protects newborn player from instant ambushes!)
	s["ai_commit_timer"] = maxf(0.0, float(s["ai_commit_timer"]) - delta)
	if (tick_count + sid) % 6 == 0 or float(s["ai_commit_timer"]) <= 0.0:
		var best_target: Vector2 = s["ai_target"]
		var best_score := -1.0
		var want_boost := false
		var cutoff_r := float(prof["cutoff_range"])
		var cutoff_boost_r := float(prof["cutoff_boost_range"])
		var grace_sec := float(prof["opening_grace"])

		if personality == "hunter" and float(s["mass"]) > MIN_BOOST_MASS + 16.0:
			for other in snakes:
				if int(other["id"]) == sid or not other["alive"]:
					continue
				if mode == "team" and int(s["team_id"]) >= 0 and int(s["team_id"]) == int(other["team_id"]):
					continue
				if bool(other["is_player"]):
					if elapsed < grace_sec or float(other["spawn_shield"]) > 0.0:
						continue
					if difficulty != "hard" and float(other["mass"]) < 48.0:
						continue
				var d := head.distance_to(other["head"])
				if d > 85.0 and d < cutoff_r:
					var o_fwd := Vector2(cos(float(other["heading"])), sin(float(other["heading"])))
					var lead := 120.0 if float(s["mass"]) > float(other["mass"]) * 1.4 else 92.0
					var intercept := _clamp_inside_arena((other["head"] as Vector2) + o_fwd * lead, 140.0)
					best_target = intercept
					best_score = 920.0
					want_boost = cutoff_boost_r > 0.0 and d < cutoff_boost_r and float(s["mass"]) > MIN_BOOST_MASS + 24.0
					break

		if best_score < 500.0:
			var food_span := 4
			for cy in range(hc.y - food_span, hc.y + food_span + 1):
				for cx in range(hc.x - food_span, hc.x + food_span + 1):
					var key := Vector2i(cx, cy)
					if not _food_grid.has(key):
						continue
					for f_idx_raw in _food_grid[key]:
						var f := foods[int(f_idx_raw)]
						var d := head.distance_to(f["pos"])
						if d < 12.0:
							continue
						var k := str(f["kind"])
						var prio := float(f["value"])
						if k == "corpse":
							prio *= 4.6 if personality == "scavenger" else 2.8
						elif k == "powerup":
							prio *= 5.0
						var sc := prio / (d + 35.0)
						if sc > best_score:
							best_score = sc
							best_target = f["pos"]
							want_boost = (difficulty != "casual" and k == "corpse" and personality == "scavenger" and d < 220.0 and float(s["mass"]) > MIN_BOOST_MASS + 14.0)

		if best_score < 0.0:
			s["ai_wander_angle"] = float(s["ai_wander_angle"]) + randf_range(-0.9, 0.9)
			best_target = head + Vector2(cos(float(s["ai_wander_angle"])), sin(float(s["ai_wander_angle"]))) * 220.0
			want_boost = false

		s["ai_target"] = best_target
		s["ai_want_boost"] = want_boost
		s["ai_commit_timer"] = float(prof["commit_sec"])

	var desired := ((s["ai_target"] as Vector2) - head)
	var dir := desired.normalized() if desired.length_squared() > 4.0 else fwd
	if danger_vec.length_squared() > 0.02:
		dir = (dir + danger_vec.normalized() * 0.85).normalized()
	return {"dir": dir, "boost": bool(s["ai_want_boost"])}

func get_leaderboard() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for s in snakes:
		if not s["alive"]:
			continue
		list.append({
			"id": int(s["id"]),
			"name": str(s["name"]),
			"mass": int(round(float(s["mass"]))),
			"kills": int(s["kills"]),
			"is_player": bool(s["is_player"]),
			"team_id": int(s["team_id"]),
		})
	list.sort_custom(func(a, b):
		if int(a["mass"]) != int(b["mass"]):
			return int(a["mass"]) > int(b["mass"])
		return int(a["id"]) < int(b["id"])
	)
	return list

func get_team_scores() -> Array[int]:
	var totals: Array[int] = [0, 0, 0]
	for s in snakes:
		var tid := int(s["team_id"])
		if s["alive"] and tid >= 0 and tid < 3:
			totals[tid] += int(round(float(s["mass"])))
	return totals

func get_team_mvp(team_id: int) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1
	for s in snakes:
		if int(s["team_id"]) != team_id:
			continue
		var contrib := int(round(float(s["mass"]))) + int(s["kills"]) * 40
		if contrib > best_score:
			best_score = contrib
			best = {"name": str(s["name"]), "mass": int(round(float(s["mass"]))), "kills": int(s["kills"])}
	return best

func get_alive_count() -> int:
	var n := 0
	for s in snakes:
		if s["alive"]:
			n += 1
	return n

func get_leader_snake_id() -> int:
	var lb := get_leaderboard()
	if lb.is_empty():
		return -1
	return int(lb[0]["id"])

func _compute_player_rank() -> int:
	var lb := get_leaderboard()
	for i in range(lb.size()):
		if int(lb[i]["id"]) == player_id:
			return i + 1
	return lb.size() + 1

func _apply_diff_coin_mult(base_coins: int) -> int:
	return maxi(1, int(round(float(base_coins) * float(get_difficulty_profile()["coin_mult"]))))

func _finish_player_eliminated() -> void:
	if match_over:
		return
	match_over = true
	var alive_left := get_alive_count()
	if mode == "royale" and alive_left == 0:
		match_won = false
		player_final_rank = 1
		var trade_coins := 55 + int(floor(float(player_best_len_this_match) * 0.25))
		player_coins_this_match = _apply_diff_coin_mult(player_coins_this_match + trade_coins)
		match_result_title = SnakeI18n.t("res_trade_title")
		match_result_reason = player_death_cause if player_death_cause != "" else SnakeI18n.t("res_trade_reason")
		events.append({"type": "match_end", "won": false, "coins": player_coins_this_match})
		return

	match_won = false
	player_final_rank = alive_left + 1
	var len_coins := int(floor(float(player_best_len_this_match) * 0.25))
	player_coins_this_match = _apply_diff_coin_mult(player_coins_this_match + maxi(10, len_coins))
	match_result_title = SnakeI18n.t("res_elim_endless") if mode == "endless" else SnakeI18n.tf("res_elim_rank", [player_final_rank])
	match_result_reason = player_death_cause if player_death_cause != "" else SnakeI18n.t("cause_generic")
	events.append({"type": "match_end", "won": false, "coins": player_coins_this_match})

func _check_royale_end() -> void:
	if match_over:
		return
	var p := get_player()
	var alive := get_alive_count()
	if not p.is_empty() and p["alive"] and alive <= 1:
		match_over = true
		match_won = true
		player_final_rank = 1
		player_coins_this_match = _apply_diff_coin_mult(player_coins_this_match + 120 + int(floor(float(player_best_len_this_match) * 0.35)))
		match_result_title = SnakeI18n.t("res_royale_win")
		match_result_reason = SnakeI18n.t("res_royale_reason")
		events.append({"type": "match_end", "won": true, "coins": player_coins_this_match})

func _finish_timed_or_team_match(target_reached: bool = false) -> void:
	if match_over:
		return
	match_over = true
	if mode == "timed":
		var p := get_player()
		var live_len := int(round(float(p["mass"]))) if (not p.is_empty() and p["alive"]) else 0
		player_final_rank = _compute_player_rank()
		match_won = (player_final_rank == 1)
		var podium_bonus := 100 if player_final_rank == 1 else (60 if player_final_rank == 2 else (35 if player_final_rank == 3 else 15))
		player_coins_this_match = _apply_diff_coin_mult(player_coins_this_match + podium_bonus + int(floor(float(player_best_len_this_match) * 0.25)))
		match_result_title = SnakeI18n.t("res_timed_win") if match_won else SnakeI18n.tf("res_timed_rank", [player_final_rank])
		match_result_reason = SnakeI18n.tf("res_timed_reason", [live_len, player_best_len_this_match])
	else:
		var scores := get_team_scores()
		var max_score := maxi(scores[0], maxi(scores[1], scores[2]))
		var leaders: Array[int] = []
		for tid in range(3):
			if scores[tid] == max_score:
				leaders.append(tid)
		var better_teams := 0
		for tid in [1, 2]:
			if scores[tid] > scores[0]:
				better_teams += 1
		player_final_rank = better_teams + 1
		var is_tie := leaders.size() > 1 and leaders.has(0)
		match_won = (leaders.size() == 1 and leaders[0] == 0)
		var bonus := 95 if match_won else (55 if is_tie else (35 if player_final_rank == 2 else 20))
		player_coins_this_match = _apply_diff_coin_mult(player_coins_this_match + bonus + int(floor(float(player_best_len_this_match) * 0.22)))
		var prefix := SnakeI18n.tf("res_team_prefix", [TEAM_TARGET_SCORE]) if target_reached else ""
		var best_mvp: Dictionary = {}
		for lid in leaders:
			var cand := get_team_mvp(lid)
			if not cand.is_empty() and (best_mvp.is_empty() or int(cand["mass"]) > int(best_mvp["mass"])):
				best_mvp = cand
		var mvp_str := (" | MVP: %s (%d)" % [str(best_mvp["name"]), int(best_mvp["mass"])]) if not best_mvp.is_empty() else ""
		if match_won:
			match_result_title = SnakeI18n.tf("res_team_win", [prefix])
		elif is_tie:
			match_result_title = SnakeI18n.t("res_team_tie")
		elif leaders.size() > 1:
			var leader_names: PackedStringArray = PackedStringArray()
			for lid in leaders:
				leader_names.append(SnakeI18n.team_name(lid))
			match_result_title = SnakeI18n.tf("res_team_cowin", [prefix, SnakeI18n.t("team_join").join(leader_names)])
		else:
			var win_name := SnakeI18n.team_name(leaders[0])
			match_result_title = SnakeI18n.tf("res_team_other_win", [prefix, win_name])
		match_result_reason = SnakeI18n.tf("res_team_reason", [scores[0], scores[1], scores[2], mvp_str])
	events.append({"type": "match_end", "won": match_won, "coins": player_coins_this_match})
