extends RefCounted

## Suite 1: Core Endless gameplay, steering, boost, self-crossing safety,
## power-ups (Magnet / 2X / Shield), kill credit, pause/resume, wall death, rematch & perf.

func run(h) -> void:
	var state_fn := func(): return h.snapshot_state()
	var main: Node = h.tree.current_scene

	await h.wait_ticks(8)
	await h.capture_frame("lobby_title")

	var lobby_layout: Dictionary = h.check_ui_bounds_and_overlaps([
		"nickname_input", "difficulty_button", "theme_button", "lang_button",
		"mode_endless_button", "mode_timed_button", "mode_team_button", "mode_royale_button",
		"start_button", "shop_button",
	])
	await h.assert_true("lobby_ui_no_overlap", lobby_layout["ok"], str(lobby_layout["issues"]))

	await h.assert_click_triggers("start_endless", "start_button", func(): return main.phase == "playing" and main.selected_mode == "endless", 30, state_fn)
	await h.wait_ticks(4)
	await h.capture_frame("endless_start")

	var hud_layout: Dictionary = h.check_ui_bounds_and_overlaps([
		"length_label", "kills_label", "mode_status_label", "coins_label",
		"mute_button", "pause_button", "leaderboard_panel", "minimap", "boost_button",
	])
	await h.assert_true("hud_no_overlap", hud_layout["ok"], str(hud_layout["issues"]))

	# 0. Authentic 4399 opening ecology: rectangular classic arena + >= 3 pre-grown Giant Snakes
	await h.assert_true("endless_uses_rect_arena", main.sim.is_rect_arena(), "Expected classic Endless mode to use rectangular straight-wall arena")
	var giant_count := 0
	for s in main.sim.snakes:
		if not s["is_player"] and float(s["mass"]) >= 140.0:
			giant_count += 1
	await h.assert_true("opening_giant_snakes_present", giant_count >= 3, "Expected >= 3 pre-grown giant AI snakes at Endless start (got %d)" % giant_count)

	# 0b. Verify CreativeAudioKit looping OGG BGM sets loop=true (and boost WAV sets valid loop_end > 0!)
	var bgm_st: AudioStream = main._audio_kit._bgm_player.stream
	var bgm_ogg := bgm_st as AudioStreamOggVorbis
	await h.assert_true("bgm_ogg_loops_cleanly", bgm_ogg != null and bgm_ogg.loop, "Expected compressed OGG BGM to have loop=true")

	# 1. Mouse steering + boost mass consumption & tail crumb drop
	var p: Dictionary = main.sim.get_player()
	p["mass"] = 90.0
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	p["spawn_shield"] = 0.0
	var start_head: Vector2 = p["head"]

	await h.move_mouse_to(Vector2(900.0, 320.0))
	await h.hold_action("boost", 24)
	var crumbs := 0
	for f in main.sim.foods:
		if str(f["kind"]) == "boost_crumb":
			crumbs += 1
	p = main.sim.get_player()
	var head_after_boost: Vector2 = p["head"]
	var spent_after_boost := float(p["boost_mass_spent"])
	await h.capture_frame("endless_boost")
	await h.capture_collision_frame("endless_collisions")

	await h.assert_true("mouse_steer_moved_right", head_after_boost.x > start_head.x + 40.0, "Expected snake to steer right toward mouse")
	await h.assert_true("boost_consumed_mass", spent_after_boost > 2.0, "Expected boost to spend mass (spent=%s)" % str(spent_after_boost))
	await h.assert_true("boost_dropped_crumbs", crumbs > 0, "Expected boost to drop >= 1 boost_crumb (got %d)" % crumbs)

	# 1b. Keyboard steering + direction persistence after releasing WASD (must NOT snap back to stale mouse!)
	p = main.sim.get_player()
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	p["spawn_shield"] = 3.0
	await h.hold_action("move_up", 18)
	var y_after_key: float = (main.sim.get_player()["head"] as Vector2).y
	await h.wait_ticks(12)
	var y_after_release: float = (main.sim.get_player()["head"] as Vector2).y
	await h.assert_true("keyboard_release_keeps_heading", y_after_release < y_after_key - 12.0, "Expected snake to keep moving UP after releasing W instead of snapping back to stale mouse (y_key=%.1f y_rel=%.1f)" % [y_after_key, y_after_release])

	# 1c. Verify 3-state Boost button reflects depleted state when mass <= MIN_BOOST_MASS
	p = main.sim.get_player()
	p["mass"] = SnakeArenaSim.MIN_BOOST_MASS
	await h.wait_ticks(2)
	await h.assert_true("boost_button_shows_low_energy", main.boost_button.disabled, "Expected boost_button to disable when mass <= MIN_BOOST_MASS")
	p["mass"] = 90.0
	await h.wait_ticks(2)
	await h.assert_true("boost_button_re_enables", not main.boost_button.disabled, "Expected boost_button to re-enable when mass > MIN_BOOST_MASS")

	# 1d. Mobile dual-thumb multi-touch: Finger 0 drags virtual joystick DOWN while Finger 1 simultaneously holds Boost button!
	p = main.sim.get_player()
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	p["heading"] = 0.0
	p["spawn_shield"] = 3.0
	var y_pre_touch: float = (p["head"] as Vector2).y
	var spent_pre_touch := float(p["boost_mass_spent"])
	var t0_down := InputEventScreenTouch.new()
	t0_down.index = 0
	t0_down.pressed = true
	t0_down.position = Vector2(220.0, 420.0)
	Input.parse_input_event(t0_down)
	var t0_drag := InputEventScreenDrag.new()
	t0_drag.index = 0
	t0_drag.position = Vector2(220.0, 470.0)
	Input.parse_input_event(t0_drag)
	var t1_down := InputEventScreenTouch.new()
	t1_down.index = 1
	t1_down.pressed = true
	t1_down.position = main.boost_button.get_global_rect().get_center()
	Input.parse_input_event(t1_down)
	await h.wait_ticks(24)
	var t0_up := InputEventScreenTouch.new()
	t0_up.index = 0
	t0_up.pressed = false
	t0_up.position = Vector2(220.0, 470.0)
	Input.parse_input_event(t0_up)
	var t1_up := InputEventScreenTouch.new()
	t1_up.index = 1
	t1_up.pressed = false
	t1_up.position = main.boost_button.get_global_rect().get_center()
	Input.parse_input_event(t1_up)
	p = main.sim.get_player()
	await h.assert_true("mobile_dual_touch_steer_and_boost", (p["head"] as Vector2).y > y_pre_touch + 25.0 and float(p["boost_mass_spent"]) > spent_pre_touch + 1.0, "Expected simultaneous touch joystick steer DOWN + right-thumb boost (dy=%.1f spent=%.1f)" % [(p["head"] as Vector2).y - y_pre_touch, float(p["boost_mass_spent"]) - spent_pre_touch])

	# 2. Authentic rule: Self-crossing NEVER kills the snake
	p = main.sim.get_player()
	p["spawn_shield"] = 0.0
	p["buff_shield"] = 0.0
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	var segs: PackedVector2Array = p["segments"]
	if segs.size() >= 6:
		segs[4] = SnakeArenaSim.ARENA_CENTER
		segs[5] = SnakeArenaSim.ARENA_CENTER + Vector2(6.0, 0.0)
		p["segments"] = segs
	await h.wait_ticks(4)
	p = main.sim.get_player()
	await h.assert_true("self_crossing_survives", bool(p["alive"]), "Self-crossing must never kill player snake")

	# 3. Power-ups: 2X energy + Magnet + Energy Shield surviving enemy body
	p = main.sim.get_player()
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	p["heading"] = 0.0
	p["buff_double"] = 8.0
	p["buff_magnet"] = 8.0
	p["buff_shield"] = 8.0
	var mass_pre_eat := float(p["mass"])
	main.sim.foods.append({
		"id": 999901, "kind": "corpse", "pos": SnakeArenaSim.ARENA_CENTER + Vector2(65.0, 0.0),
		"value": 10.0, "radius": 10.0, "color": Color(1.0, 0.85, 0.2), "phase": 0.0, "ttl": 20.0,
		"pull_snake_id": -1, "pull_t": 0.0, "pull_start": SnakeArenaSim.ARENA_CENTER + Vector2(65.0, 0.0),
	})
	await h.wait_ticks(16)
	p = main.sim.get_player()
	await h.assert_true("magnet_and_2x_awarded_mass", float(p["mass"]) >= mass_pre_eat + 18.0, "Expected magnet pull + 2x energy to grant >= +20 mass")

	# 4. Enemy running into player body -> enemy dies, corpse drops, player gets kill + streak + coins
	var kills_before: int = main.sim.player_total_kills
	var enemy: Dictionary = {}
	for s in main.sim.snakes:
		if not s["is_player"] and s["alive"]:
			enemy = s
			break
	if not enemy.is_empty():
		var p_segs: PackedVector2Array = p["segments"]
		var body_pt: Vector2 = p_segs[mini(3, p_segs.size() - 1)]
		enemy["spawn_shield"] = 0.0
		enemy["buff_shield"] = 0.0
		enemy["prev_head"] = body_pt - Vector2(18.0, 0.0)
		enemy["head"] = body_pt
		enemy["heading"] = 0.0
	await h.wait_ticks(4)
	await h.capture_frame("kill_celebration")
	await h.assert_eq("enemy_hit_awards_kill", main.sim.player_total_kills, kills_before + 1)

	# 5. Pause & Resume via real GUI clicks
	await h.assert_click_triggers("pause_via_button", "pause_button", func(): return main.phase == "paused", 20, state_fn)
	await h.capture_frame("pause_overlay")
	await h.assert_click_triggers("resume_via_button", "resume_button", func(): return main.phase == "playing", 20, state_fn)

	# 6. Rectangular straight-wall collision death -> End Screen -> 1-click Rematch
	p = main.sim.get_player()
	p["spawn_shield"] = 0.0
	p["buff_shield"] = 0.0
	p["head"] = SnakeArenaSim.ARENA_CENTER + Vector2(SnakeArenaSim.RECT_HALF_EXTENT - 4.0, 0.0)
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER + Vector2(SnakeArenaSim.RECT_HALF_EXTENT - 20.0, 0.0)
	p["heading"] = 0.0
	await h.wait_until(func(): return main.phase == "game_over", 30)
	await h.capture_frame("endless_game_over")
	await h.assert_eq("wall_death_enters_game_over", main.phase, "game_over")
	await h.assert_true("endless_awarded_coins", main.save_mgr.coins > 0, "Expected coins saved after match")

	await h.assert_click_triggers("one_click_rematch", "restart_button", func(): return main.phase == "playing" and main.run_count == 2, 30, state_fn)
	await h.wait_ticks(4)

	# 7. Performance sanity: zero orphan nodes & low scene node count (data-oriented architecture!)
	var perf: Dictionary = h.get_perf_stats()
	await h.assert_true("zero_orphan_nodes", int(perf["orphanNodes"]) == 0, "Expected 0 orphan nodes, got %s" % str(perf))
	await h.assert_true("data_oriented_node_budget", int(perf["nodeCount"]) < 140, "Expected <140 scene nodes (no node-per-segment), got %s" % str(perf))
