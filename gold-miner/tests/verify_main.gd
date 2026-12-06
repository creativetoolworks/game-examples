extends RefCounted

func _aim_and_fire(h, main: Node, item_id: String, tol_deg: float = 3.5) -> bool:
	var target_deg: float = float(main.call("get_aim_angle_to", item_id))
	if absf(target_deg) > 90.0:
		return false
	h.set_time_scale(1.0)
	return await h.wait_until_and_press(
		func(): return main.claw_state == "swinging" and absf(main.claw_angle_deg - target_deg) <= tol_deg,
		"fire_hook",
		260,
		2
	)

func run(h) -> void:
	var main: Node = h.tree.current_scene
	await h.capture_frame("title")

	# 1. Verify title screen HUD & start button layout
	var title_ui: Dictionary = h.check_ui_bounds_and_overlaps(["money_label", "level_label", "time_label", "dynamite_button", "start_button"])
	await h.assert_true("title_hud_no_overlap", title_ui["ok"], str(title_ui["issues"]))

	# 2. Start Level 1 via real GUI click
	await h.assert_click_triggers(
		"start_level_1",
		"start_button",
		func(): return main.phase == "playing" and main.level == 1 and main.run_count == 1,
		30,
		main
	)
	await h.capture_frame("level1_start")
	await h.capture_collision_frame("level1_collisions")

	# 3. Grab MedGold1 ($250) and measure reel ticks
	var fired_med: bool = await _aim_and_fire(h, main, "MedGold1", 3.5)
	await h.assert_true("fired_at_med_gold", fired_med, "Claw aimed and fired at MedGold1")
	var grabbed_med: bool = await h.wait_until(func(): return main.claw_state == "retracting", 140)
	await h.assert_true("grabbed_med_gold", grabbed_med, "Claw grabbed MedGold1")
	var t0: int = h.tick
	h.set_time_scale(4.0)
	var banked_med: bool = await h.wait_until(func(): return main.claw_state == "swinging", 220)
	var med_reel_ticks: int = h.tick - t0
	h.set_time_scale(1.0)
	await h.assert_true("banked_med_gold", banked_med and main.money == 250, "Expected $250 after MedGold1", {
		"afterState": h.snapshot_state(main),
		"medReelTicks": med_reel_ticks,
	})

	# 4. Grab BigGold1 ($500) -> $750 (exceeds $650 goal) & verify heavier weight reels slower
	var fired_big: bool = await _aim_and_fire(h, main, "BigGold1", 3.5)
	await h.assert_true("fired_at_big_gold", fired_big, "Claw aimed and fired at BigGold1")
	var grabbed_big: bool = await h.wait_until(func(): return main.claw_state == "retracting", 160)
	await h.assert_true("grabbed_big_gold", grabbed_big, "Claw grabbed BigGold1")
	await h.capture_frame("reeling_big_gold")
	var t1: int = h.tick
	h.set_time_scale(4.0)
	var banked_big: bool = await h.wait_until(func(): return main.claw_state == "swinging", 320)
	var big_reel_ticks: int = h.tick - t1
	h.set_time_scale(1.0)
	await h.assert_true("banked_big_gold_reaches_goal", banked_big and main.money == 750, "Expected $750 after BigGold1", {
		"afterState": h.snapshot_state(main),
		"bigReelTicks": big_reel_ticks,
	})
	await h.assert_true("heavy_gold_reels_slower", big_reel_ticks > med_reel_ticks, "BigGold (%d ticks) should reel slower than MedGold (%d ticks)" % [big_reel_ticks, med_reel_ticks])

	# 5. Hit TNT1 -> verify blast destroys nearby Stone1 + capture burst animation!
	var items_before_tnt: int = int(h.snapshot_state(main)["items_remaining"])
	var fired_tnt: bool = await _aim_and_fire(h, main, "TNT1", 3.5)
	await h.assert_true("fired_at_tnt", fired_tnt, "Claw aimed and fired at TNT1")
	var exploded: bool = await h.wait_until(func(): return main.tnt_explosions == 1, 180)
	await h.capture_burst("tnt_blast", 2, 2)
	await h.wait_until(func(): return main.claw_state == "swinging", 140)
	var items_after_tnt: int = int(h.snapshot_state(main)["items_remaining"])
	var stone1_gone: bool = main.items_root.get_node_or_null("Stone1") == null
	var big_gold2_intact: bool = main.items_root.get_node_or_null("BigGold2") != null
	await h.assert_true("tnt_chain_destroys_nearby_stone", exploded and stone1_gone and big_gold2_intact and items_after_tnt <= items_before_tnt - 2, "Expected TNT to destroy nearby Stone1 while preserving outside-radius BigGold2", {
		"itemsBefore": items_before_tnt,
		"itemsAfter": items_after_tnt,
		"stone1Gone": stone1_gone,
		"bigGold2Intact": big_gold2_intact,
	})

	# 6. Fast-forward remaining Level 1 timer -> enter Inter-Level Shop
	h.set_time_scale(16.0)
	var reached_shop: bool = await h.wait_until(func(): return main.phase == "shop", 600)
	h.set_time_scale(1.0)
	await h.wait_frames(2)
	await h.assert_true("level1_clear_opens_shop", reached_shop, "Expected Level 1 with $750 >= $650 to open shop", {
		"afterState": h.snapshot_state(main),
	})
	await h.capture_frame("shop_open")

	# 7. Buy Strength Drink ($200) and Dynamite ($150) via real GUI clicks
	var shop_ui: Dictionary = h.check_ui_bounds_and_overlaps(["buy_strength_button", "buy_dynamite_button", "next_level_button"])
	await h.assert_true("shop_ui_no_overlap", shop_ui["ok"], str(shop_ui["issues"]))

	await h.assert_click_triggers(
		"shop_buy_strength",
		"buy_strength_button",
		func(): return main.strength_active and main.money == 550,
		20,
		main
	)
	await h.assert_click_triggers(
		"shop_buy_dynamite",
		"buy_dynamite_button",
		func(): return main.dynamite == 1 and main.money == 400,
		20,
		main
	)
	await h.capture_frame("shop_after_buy")

	# 8. Enter Level 2 via real GUI click
	await h.assert_click_triggers(
		"enter_level_2",
		"next_level_button",
		func(): return main.phase == "playing" and main.level == 2 and main.strength_active and main.dynamite == 1,
		30,
		main
	)
	await h.capture_frame("level2_start")

	# 9. Grab heavy Stone1 in Level 2 and blast it mid-reel with DynamiteButton!
	var fired_stone: bool = await _aim_and_fire(h, main, "Stone1", 3.5)
	await h.assert_true("fired_at_l2_stone", fired_stone, "Claw aimed and fired at Level 2 Stone1")
	var grabbed_stone: bool = await h.wait_until(func(): return main.claw_state == "retracting" and h.snapshot_state(main)["grabbed_type"] == "stone", 160)
	await h.assert_true("grabbed_l2_stone", grabbed_stone, "Claw grabbed Stone1")

	await h.assert_click_triggers(
		"use_dynamite_on_stone",
		"dynamite_button",
		func(): return main.dynamite == 0 and main.dynamite_uses == 1 and h.snapshot_state(main)["grabbed_type"] == "",
		25,
		main
	)
	await h.capture_burst("dynamite_blast", 2, 2)
	await h.wait_until(func(): return main.claw_state == "swinging", 120)

	# 10. Grab Diamond1 ($600) now that Stone1 is cleared ($400 -> $1000)
	var fired_dia: bool = await _aim_and_fire(h, main, "Diamond1", 3.5)
	await h.assert_true("fired_at_diamond1", fired_dia, "Claw aimed and fired at Diamond1")
	h.set_time_scale(4.0)
	var banked_dia: bool = await h.wait_until(func(): return main.money == 1000 and main.claw_state == "swinging", 220)
	h.set_time_scale(1.0)
	await h.assert_true("banked_diamond_600", banked_dia, "Expected $1000 after Diamond1 ($400 + $600)", {
		"afterState": h.snapshot_state(main),
	})

	# 11. Let Level 2 timer expire below $1650 goal -> verify game_over -> click RestartButton -> clean reset
	h.set_time_scale(16.0)
	var timed_out: bool = await h.wait_until(func(): return main.phase == "game_over", 650)
	h.set_time_scale(1.0)
	await h.wait_frames(2)
	await h.assert_true("level2_timeout_game_over", timed_out, "Expected timeout below $1650 goal to enter game_over")
	await h.capture_frame("game_over")

	await h.assert_click_triggers(
		"restart_after_game_over",
		"restart_button",
		func(): return main.phase == "playing" and main.level == 1 and main.money == 0 and main.dynamite == 0 and not main.strength_active and main.run_count == 2,
		30,
		main
	)
	await h.capture_frame("after_restart")
