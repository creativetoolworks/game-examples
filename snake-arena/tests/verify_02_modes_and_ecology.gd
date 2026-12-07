extends RefCounted

## Suite 2: Timed 5:00 mode (with 3s respawn + timer podium end),
## 3-Team Battle (friendly-fire immunity + team scores), and Battle Royale (shrinking zone + Chicken Dinner).

func run(h) -> void:
	var state_fn := func(): return h.snapshot_state()
	var main: Node = h.tree.current_scene

	await h.wait_ticks(4)

	# 1. TIMED 5:00 MODE
	await h.assert_click_triggers("select_timed_mode", "mode_timed_button", func(): return main.selected_mode == "timed", 20, state_fn)
	await h.assert_click_triggers("start_timed_mode", "start_button", func(): return main.phase == "playing" and main.selected_mode == "timed", 30, state_fn)
	await h.assert_true("timed_starts_at_5_min", main.sim.time_left > 290.0 and main.sim.time_left <= 300.0, "Expected 5:00 (300s) authentic 4399 Timed duration")

	# Verify player death on rectangular straight wall triggers 3s respawn countdown (and accurate survival time!)
	var p: Dictionary = main.sim.get_player()
	p["spawn_shield"] = 0.0
	p["head"] = SnakeArenaSim.ARENA_CENTER + Vector2(SnakeArenaSim.RECT_HALF_EXTENT - 2.0, 0.0)
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER + Vector2(SnakeArenaSim.RECT_HALF_EXTENT - 16.0, 0.0)
	p["heading"] = 0.0
	await h.wait_ticks(4)
	await h.capture_frame("timed_respawn_countdown")
	await h.assert_true("timed_death_starts_respawn", main.phase == "playing" and main.sim.player_respawn_timer > 0.0, "Expected Timed death to start 3s respawn")
	h.set_time_scale(4.0)
	var respawned: bool = await h.wait_until(func():
		var cur: Dictionary = main.sim.get_player()
		return not cur.is_empty() and bool(cur["alive"])
	, 260)
	h.set_time_scale(1.0)
	await h.assert_true("timed_player_respawned_with_shield", respawned and float(main.sim.get_player()["spawn_shield"]) > 0.5, "Expected respawned snake to receive spawn shield")
	await h.assert_true("survival_time_excludes_respawn_wait", main.sim.player_survival_time < main.sim.elapsed - 1.5, "Expected player_survival_time (%.2f) < elapsed (%.2f) after 3s respawn" % [main.sim.player_survival_time, main.sim.elapsed])

	# Fast-forward timer to end Timed match -> verify Gold Victory podium
	main.sim.get_player()["mass"] = 850.0
	main.sim.time_left = 0.08
	await h.wait_until(func(): return main.phase == "victory" or main.phase == "game_over", 30)
	await h.capture_frame("timed_victory_podium")
	await h.assert_eq("timed_top_length_wins_gold", main.phase, "victory")

	await h.assert_click_triggers("return_lobby_after_timed", "end_lobby_button", func(): return main.phase == "title", 25, state_fn)

	# 2. 3-TEAM BATTLE MODE (Red / Blue / Yellow, 5v5v5 = 15 snakes, friendly immunity!)
	await h.assert_click_triggers("select_team_mode", "mode_team_button", func(): return main.selected_mode == "team", 20, state_fn)
	await h.assert_click_triggers("start_team_mode", "start_button", func(): return main.phase == "playing" and main.selected_mode == "team", 30, state_fn)
	var team_counts := [0, 0, 0]
	for s in main.sim.snakes:
		var tid := int(s["team_id"])
		if tid >= 0 and tid < 3:
			team_counts[tid] += 1
	await h.assert_true("team_battle_5v5v5", team_counts[0] == 5 and team_counts[1] == 5 and team_counts[2] == 5, "Expected 5v5v5 team roster, got %s" % str(team_counts))
	await h.capture_frame("team_battle_active")

	# Authentic 4399 Team Battle rule: crossing a Red teammate's body NEVER kills player!
	p = main.sim.get_player()
	var mate: Dictionary = {}
	for s in main.sim.snakes:
		if not s["is_player"] and s["alive"] and int(s["team_id"]) == 0:
			mate = s
			break
	if not mate.is_empty():
		# Clear any nearby enemy away from our test spot so we test pure teammate crossing
		var m_segs: PackedVector2Array = mate["segments"]
		var m_pt: Vector2 = m_segs[mini(3, m_segs.size() - 1)]
		for s in main.sim.snakes:
			if int(s["team_id"]) != 0 and s["alive"] and (s["head"] as Vector2).distance_to(m_pt) < 160.0:
				s["head"] = SnakeArenaSim.ARENA_CENTER + Vector2(-900.0, -900.0)
				s["prev_head"] = s["head"]
		p["alive"] = true
		p["spawn_shield"] = 0.0
		p["buff_shield"] = 0.0
		mate["spawn_shield"] = 0.0
		p["prev_head"] = m_pt
		p["head"] = m_pt
	await h.wait_ticks(4)
	await h.assert_true("team_friendly_fire_immune", bool(main.sim.get_player()["alive"]), "Crossing an unshielded Red Squad teammate must NEVER kill player")

	# Verify authentic 4399 Team Battle 2000-point early victory trigger + MVP credit
	main.sim.get_player()["mass"] = 1950.0
	await h.wait_until(func(): return main.phase == "victory", 25)
	await h.assert_eq("team_2000_target_wins", main.phase, "victory")
	await h.assert_true("team_result_includes_mvp", main.sim.match_result_reason.contains("MVP"), "Expected Team Battle result to include MVP: %s" % main.sim.match_result_reason)
	# Verify non-player tie handling (Red=500, Blue=800, Yellow=800 -> co-winners, never solo Blue!)
	var tie_sim := SnakeArenaSim.new()
	tie_sim.start_match("team", "emerald_dragon", "蛇王玩家", false)
	for s in tie_sim.snakes:
		s["alive"] = true
		var tid := int(s["team_id"])
		s["mass"] = 100.0 if tid == 0 else 160.0 # Red=500, Blue=800, Yellow=800
	tie_sim._finish_timed_or_team_match(false)
	var tie_ok: bool = (tie_sim.match_result_title.contains("Blue") and tie_sim.match_result_title.contains("Yellow") and tie_sim.match_result_title.contains("Tied")) or (tie_sim.match_result_title.contains("蓝队") and tie_sim.match_result_title.contains("黄队") and tie_sim.match_result_title.contains("并列"))
	await h.assert_true("team_tie_names_both_co_winners", tie_ok, "Expected 500/800/800 tie to name both Blue & Yellow co-winners, got: %s" % tie_sim.match_result_title)
	await h.assert_click_triggers("lobby_from_team", "end_lobby_button", func(): return main.phase == "title", 25, state_fn)

	# 3. BATTLE ROYALE SHRINKING ZONE MODE (16 snakes circular arena -> Chicken Dinner!)
	await h.assert_click_triggers("select_royale_mode", "mode_royale_button", func(): return main.selected_mode == "royale", 20, state_fn)
	await h.assert_click_triggers("start_royale_mode", "start_button", func(): return main.phase == "playing" and main.selected_mode == "royale", 30, state_fn)
	await h.assert_true("royale_uses_circular_arena", not main.sim.is_rect_arena(), "Expected Royale mode to use circular shrinking arena")
	await h.assert_eq("royale_starts_16_snakes", main.sim.get_alive_count(), 16)

	# Place player safely near arena center before fast-forwarding shrink stage so player stays alive inside safe zone
	p = main.sim.get_player()
	p["head"] = SnakeArenaSim.ARENA_CENTER
	p["prev_head"] = SnakeArenaSim.ARENA_CENTER
	p["spawn_shield"] = 6.0
	p["buff_shield"] = 6.0
	main.sim.royale_stage_timer = 12.1
	h.set_time_scale(4.0)
	await h.wait_ticks(45)
	h.set_time_scale(1.0)
	await h.capture_frame("royale_shrinking_zone")
	await h.assert_true("royale_zone_shrunk", main.sim.safe_radius < SnakeArenaSim.ARENA_RADIUS - 15.0, "Expected Royale safe_radius to shrink")

	# Eliminate all remaining AI opponents -> verify last survivor wins Chicken Dinner!
	for s in main.sim.snakes:
		if not s["is_player"]:
			s["alive"] = false
	await h.wait_until(func(): return main.phase == "victory", 30)
	await h.capture_frame("royale_chicken_dinner")
	await h.assert_eq("royale_last_survivor_wins", main.phase, "victory")
	await h.assert_true("royale_win_recorded", int(main.save_mgr.records["royale_wins"]) >= 1, "Expected royale_wins >= 1 in save")
