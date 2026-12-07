extends RefCounted

## Suite 3: Skin Workshop live preview, insufficient-funds guard, skin purchase & equip,
## Mute toggle persistence across real scene reload, and corrupt-save recovery.

func run(h) -> void:
	var state_fn := func(): return h.snapshot_state()
	var main: Node = h.tree.current_scene

	await h.wait_ticks(6)
	await h.assert_click_triggers("open_skin_workshop", "shop_button", func(): return main.phase == "shop", 25, state_fn)
	await h.wait_ticks(4)
	await h.capture_frame("shop_initial")

	# 1. Insufficient funds guard: Magma Viper ($120) cannot be bought with $0
	await h.assert_click_triggers("select_magma_viper", "skin_btn_magma_viper", func(): return main.preview_skin_id == "magma_viper", 20, state_fn)
	await h.assert_true("buy_disabled_when_poor", main.buy_equip_button.disabled, "Buy button must be disabled when coins < price")

	# 2. Earn coins, buy Magma Viper, verify live preview + coins deducted + equipped
	main.save_mgr.coins = 300
	main.save_mgr.save()
	main._sync_ui()
	await h.assert_click_triggers("buy_magma_viper", "buy_equip_button", func(): return main.save_mgr.equipped_skin == "magma_viper", 25, state_fn)
	await h.wait_ticks(4)
	await h.capture_frame("shop_magma_purchased")
	await h.assert_eq("coins_deducted_120", main.save_mgr.coins, 180)
	await h.assert_eq("unlocked_skins_now_2", main.save_mgr.unlocked_skins.size(), 2)

	# 3. Return to lobby, verify EN default, switch language -> ZH, custom nickname, difficulty -> Casual, Dark Neon theme, start game, toggle Mute, then RELOAD scene!
	await h.assert_click_triggers("close_shop_to_lobby", "close_shop_button", func(): return main.phase == "title", 25, state_fn)
	await h.assert_eq("default_language_is_en", main.save_mgr.language, "en")
	await h.assert_eq("default_theme_is_4399_light", main.save_mgr.theme_mode, "light")
	await h.assert_eq("default_difficulty_is_classic", main.save_mgr.difficulty, "classic")
	await h.assert_click_triggers("switch_language_to_zh", "lang_button", func(): return main.save_mgr.language == "zh", 20, state_fn)
	main.nickname_input.text = "贪吃战神"
	main.nickname_input.text_changed.emit("贪吃战神")
	await h.assert_click_triggers("switch_difficulty_to_casual", "difficulty_button", func(): return main.save_mgr.difficulty == "casual", 20, state_fn)
	await h.assert_click_triggers("toggle_dark_neon_theme", "theme_button", func(): return main.save_mgr.theme_mode == "dark", 20, state_fn)
	await h.wait_ticks(4)
	await h.capture_frame("lobby_dark_theme")

	await h.assert_click_triggers("start_with_magma_skin", "start_button", func(): return main.phase == "playing", 30, state_fn)
	await h.assert_eq("player_uses_magma_skin", str(main.sim.get_player()["skin_id"]), "magma_viper")
	await h.assert_eq("player_uses_custom_nickname", str(main.sim.get_player()["name"]), "贪吃战神")
	await h.assert_true("casual_grants_longer_spawn_shield", float(main.sim.get_player()["spawn_shield"]) > 4.0, "Expected Casual difficulty to grant 4.5s spawn shield")
	await h.assert_click_triggers("toggle_mute_on", "mute_button", func(): return main.save_mgr.muted == true, 20, state_fn)
	await h.capture_frame("playing_magma_dark_theme")

	# 4. Reload entire scene -> verify save persisted coins, skin, mute, theme, difficulty, language, and nickname cleanly!
	var reloaded: bool = await h.reload_current_scene(6)
	await h.assert_true("scene_reloaded_cleanly", reloaded, "Expected scene reload to succeed")
	main = h.tree.current_scene
	await h.assert_eq("save_persisted_coins", main.save_mgr.coins, 180)
	await h.assert_eq("save_persisted_skin", main.save_mgr.equipped_skin, "magma_viper")
	await h.assert_eq("save_persisted_mute", main.save_mgr.muted, true)
	await h.assert_eq("save_persisted_theme", main.save_mgr.theme_mode, "dark")
	await h.assert_eq("save_persisted_difficulty", main.save_mgr.difficulty, "casual")
	await h.assert_eq("save_persisted_language", main.save_mgr.language, "zh")
	await h.assert_eq("save_persisted_nickname", main.save_mgr.nickname, "贪吃战神")
	await h.assert_true("atomic_save_no_leftover_tmp", main.save_mgr.last_save_ok and not FileAccess.file_exists(SnakeSaveManager.SAVE_TMP), "Expected atomic save to succeed with no leftover .tmp")

	# 5. Corrupt save resilience: write invalid JSON -> reload -> recovers gracefully to defaults!
	var f := FileAccess.open(SnakeSaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{corrupt_json_not_valid!!!")
	f.close()
	await h.reload_current_scene(6)
	main = h.tree.current_scene
	await h.assert_true("corrupt_save_recovered", main.save_mgr.recovered_from_corrupt, "Expected corrupt save recovery flag")
	await h.assert_eq("corrupt_save_defaults_skin", main.save_mgr.equipped_skin, "emerald_dragon")
	await h.assert_eq("corrupt_save_defaults_light_theme", main.save_mgr.theme_mode, "light")
	await h.assert_eq("corrupt_save_defaults_en_lang", main.save_mgr.language, "en")
