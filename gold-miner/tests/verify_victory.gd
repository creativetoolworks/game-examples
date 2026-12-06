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

func _grab_and_bank(h, main: Node, item_id: String) -> bool:
	var fired: bool = await _aim_and_fire(h, main, item_id, 3.5)
	if not fired:
		return false
	var grabbed: bool = await h.wait_until(func(): return main.claw_state == "retracting", 180)
	if not grabbed:
		return false
	h.set_time_scale(4.0)
	var done: bool = await h.wait_until(func(): return main.claw_state == "swinging", 340)
	h.set_time_scale(1.0)
	return done

func run(h) -> void:
	var main: Node = h.tree.current_scene
	await h.assert_click_triggers("start_for_victory", "start_button", func(): return main.phase == "playing", 30, main)

	# Level 1: grab MedGold1 ($250) + BigGold1 ($500) = $750 >= $650
	await h.assert_true("l1_med_gold", await _grab_and_bank(h, main, "MedGold1") and main.money == 250)
	await h.assert_true("l1_big_gold", await _grab_and_bank(h, main, "BigGold1") and main.money == 750)

	# Advance to Shop -> buy Strength Drink ($200) & Dynamite ($150) -> $400 left -> Level 2
	h.set_time_scale(16.0)
	var in_shop: bool = await h.wait_until(func(): return main.phase == "shop", 600)
	h.set_time_scale(1.0)
	await h.assert_true("entered_shop", in_shop)
	await h.assert_click_triggers("buy_strength", "buy_strength_button", func(): return main.strength_active and main.money == 550, 20, main)
	await h.assert_click_triggers("buy_dynamite", "buy_dynamite_button", func(): return main.dynamite == 1 and main.money == 400, 20, main)
	await h.assert_click_triggers("enter_l2", "next_level_button", func(): return main.phase == "playing" and main.level == 2, 30, main)

	# Level 2: blow up Stone1 guarding Diamond1, then grab Diamond1 ($600), Diamond2 ($600), MedGold1 ($250) -> $1850 >= $1650!
	await h.assert_true("l2_fire_stone", await _aim_and_fire(h, main, "Stone1", 3.5))
	await h.assert_true("l2_grab_stone", await h.wait_until(func(): return main.claw_state == "retracting" and h.snapshot_state(main)["grabbed_type"] == "stone", 160))
	await h.assert_click_triggers("l2_blast_stone", "dynamite_button", func(): return main.dynamite == 0 and h.snapshot_state(main)["grabbed_type"] == "", 25, main)
	await h.wait_until(func(): return main.claw_state == "swinging", 120)

	await h.assert_true("l2_diamond1", await _grab_and_bank(h, main, "Diamond1") and main.money == 1000)
	await h.assert_true("l2_diamond2", await _grab_and_bank(h, main, "Diamond2") and main.money == 1600)
	await h.assert_true("l2_med_gold1", await _grab_and_bank(h, main, "MedGold1") and main.money == 1850)

	# Fast-forward Level 2 timer -> Victory!
	h.set_time_scale(16.0)
	var won: bool = await h.wait_until(func(): return main.phase == "victory", 650)
	h.set_time_scale(1.0)
	await h.wait_frames(2)
	await h.assert_true("reached_victory_screen", won and main.money == 1850, "Expected victory with $1850 >= $1650", {
		"afterState": h.snapshot_state(main),
	})
	await h.capture_frame("victory")

	# Restart from Victory screen -> clean Level 1 reset
	await h.assert_click_triggers(
		"restart_from_victory",
		"restart_button",
		func(): return main.phase == "playing" and main.level == 1 and main.money == 0 and not main.strength_active and main.run_count == 2,
		30,
		main
	)
