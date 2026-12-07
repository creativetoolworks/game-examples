extends Node2D

const UIThemeKit = preload("res://kits/polish/ui_theme.gd")
const FXKit = preload("res://kits/polish/fx_2d.gd")
const HudJuiceKit = preload("res://kits/ui/hud_juice.gd")
const TouchJoystickScript = preload("res://kits/ui/touch_joystick.gd")
const AudioKitScript = preload("res://kits/audio/sfx_pool.gd")
const UI_FONT: Font = preload("res://assets/fonts/ui_font.ttf")

const MODE_META := {
	"endless": {"label": "无尽模式", "desc": "经典矩形直墙 + 3 条预发育巨蛇！吃豆发育、墙角封杀、反杀巨蛇抢尸翻身！"},
	"timed": {"label": "限时 5 分钟", "desc": "4399 经典 5 分钟冲榜！死亡 3 秒复活，最后 10 秒心跳冲刺，按终场长度颁奖杯！"},
	"team": {"label": "3 队团战", "desc": "▲红 ●蓝 ◆黄 5v5v5 对抗！队友身体免伤，率先破 2000 分或 3 分钟结算评 MVP！"},
	"royale": {"label": "吃鸡缩圈", "desc": "16 蛇圆形竞技场绝地求生！四阶段毒圈收缩，淘汰全部对手大吉大利吃鸡！"},
}

var phase: String = "title" # title | shop | playing | paused | game_over | victory
var selected_mode: String = "endless"
var preview_skin_id: String = "emerald_dragon"
var run_count: int = 0
var match_new_record: bool = false

var sim := SnakeArenaSim.new()
var save_mgr := SnakeSaveManager.new()

var _steer_source: String = "heading" # "mouse" | "keyboard" | "touch" | "heading"
var _last_steer_dir := Vector2.RIGHT
var _last_mouse_vp := Vector2(512.0, 320.0)
var _mouse_boost_held := false
var _boost_btn_held := false
var _touch_steer_id: int = -1
var _touch_boost_id: int = -1
var _touch_boost_held: bool = false
var _touch_joystick: CreativeTouchJoystick
var _banner_timer := 0.0
var _shake_time := 0.0
var _shake_intensity := 0.0
var _camera_target_zoom := 1.0
var _last_displayed_len := 0
var _last_countdown_sec := -1
var _audio_kit: Node
var _bgm_lobby: AudioStream
var _bgm_arena: AudioStream

@onready var camera: Camera2D = $Camera2D
@onready var arena_floor: SnakeArenaFloor = $ArenaFloor
@onready var arena_view: SnakeArenaView = $ArenaView
@onready var fx_layer: Node2D = $FxLayer

@onready var hud_root: Control = $UI/HudRoot
@onready var danger_vignette: ColorRect = $UI/HudRoot/DangerVignette
@onready var top_bar: Control = $UI/HudRoot/TopBar
@onready var length_label: Label = $UI/HudRoot/TopBar/LengthLabel
@onready var kills_label: Label = $UI/HudRoot/TopBar/KillsLabel
@onready var mode_status_label: Label = $UI/HudRoot/TopBar/ModeStatusLabel
@onready var coins_label: Label = $UI/HudRoot/TopBar/CoinsLabel
@onready var mute_button: Button = $UI/HudRoot/TopBar/MuteButton
@onready var pause_button: Button = $UI/HudRoot/TopBar/PauseButton

@onready var leaderboard_panel: PanelContainer = $UI/HudRoot/LeaderboardPanel
@onready var leaderboard_text: Label = $UI/HudRoot/LeaderboardPanel/VBox/LeaderboardText
@onready var minimap: SnakeMinimap = $UI/HudRoot/Minimap
@onready var boost_button: Button = $UI/HudRoot/BoostButton
@onready var buff_label: Label = $UI/HudRoot/BuffLabel
@onready var banner_label: Label = $UI/HudRoot/BannerLabel
@onready var respawn_panel: PanelContainer = $UI/HudRoot/RespawnPanel
@onready var respawn_label: Label = $UI/HudRoot/RespawnPanel/RespawnLabel

@onready var title_panel: PanelContainer = $UI/HudRoot/TitlePanel
@onready var title_label: Label = $UI/HudRoot/TitlePanel/VBox/Title
@onready var subtitle_label: Label = $UI/HudRoot/TitlePanel/VBox/Subtitle
@onready var nick_label: Label = $UI/HudRoot/TitlePanel/VBox/ProfileRow/NickLabel
@onready var nickname_input: LineEdit = $UI/HudRoot/TitlePanel/VBox/ProfileRow/NicknameInput
@onready var difficulty_button: Button = $UI/HudRoot/TitlePanel/VBox/ProfileRow/DifficultyButton
@onready var theme_button: Button = $UI/HudRoot/TitlePanel/VBox/ProfileRow/ThemeButton
@onready var lang_button: Button = $UI/HudRoot/TitlePanel/VBox/ProfileRow/LangButton
@onready var mode_desc_label: Label = $UI/HudRoot/TitlePanel/VBox/ModeDescLabel
@onready var mode_best_label: Label = $UI/HudRoot/TitlePanel/VBox/ModeBestLabel
@onready var lobby_coins_label: Label = $UI/HudRoot/TitlePanel/VBox/LobbyCoinsLabel
@onready var mode_btn_endless: Button = $UI/HudRoot/TitlePanel/VBox/ModeRow/ModeEndlessBtn
@onready var mode_btn_timed: Button = $UI/HudRoot/TitlePanel/VBox/ModeRow/ModeTimedBtn
@onready var mode_btn_team: Button = $UI/HudRoot/TitlePanel/VBox/ModeRow/ModeTeamBtn
@onready var mode_btn_royale: Button = $UI/HudRoot/TitlePanel/VBox/ModeRow/ModeRoyaleBtn
@onready var start_button: Button = $UI/HudRoot/TitlePanel/VBox/ActionRow/StartButton
@onready var shop_button: Button = $UI/HudRoot/TitlePanel/VBox/ActionRow/ShopButton

@onready var shop_panel: PanelContainer = $UI/HudRoot/ShopPanel
@onready var shop_title_label: Label = $UI/HudRoot/ShopPanel/VBox/ShopTitle
@onready var shop_coins_label: Label = $UI/HudRoot/ShopPanel/VBox/ShopCoinsLabel
@onready var skin_preview: SnakeSkinPreview = $UI/HudRoot/ShopPanel/VBox/SkinPreview
@onready var skin_grid: GridContainer = $UI/HudRoot/ShopPanel/VBox/SkinGrid
@onready var skin_info_label: Label = $UI/HudRoot/ShopPanel/VBox/SkinInfoLabel
@onready var buy_equip_button: Button = $UI/HudRoot/ShopPanel/VBox/ShopFooter/BuyEquipButton
@onready var close_shop_button: Button = $UI/HudRoot/ShopPanel/VBox/ShopFooter/CloseShopButton

@onready var pause_panel: PanelContainer = $UI/HudRoot/PausePanel
@onready var pause_title_label: Label = $UI/HudRoot/PausePanel/VBox/PauseTitle
@onready var resume_button: Button = $UI/HudRoot/PausePanel/VBox/ResumeButton
@onready var pause_restart_button: Button = $UI/HudRoot/PausePanel/VBox/PauseRestartButton
@onready var pause_lobby_button: Button = $UI/HudRoot/PausePanel/VBox/PauseLobbyButton
@onready var lb_header_label: Label = $UI/HudRoot/LeaderboardPanel/VBox/Header

@onready var end_panel: PanelContainer = $UI/HudRoot/EndPanel
@onready var end_title_label: Label = $UI/HudRoot/EndPanel/VBox/EndTitle
@onready var end_reason_label: Label = $UI/HudRoot/EndPanel/VBox/EndReason
@onready var end_stats_label: Label = $UI/HudRoot/EndPanel/VBox/EndStats
@onready var restart_button: Button = $UI/HudRoot/EndPanel/VBox/EndButtons/RestartButton
@onready var end_lobby_button: Button = $UI/HudRoot/EndPanel/VBox/EndButtons/EndLobbyButton

var _skin_buttons: Dictionary = {}
var _js_lang_cb: Variant = null

func _ready() -> void:
	save_mgr.load_save()
	SnakeI18n.set_lang(save_mgr.language)
	_init_web_lang_bridge()
	preview_skin_id = save_mgr.equipped_skin
	nickname_input.text = save_mgr.nickname

	# Apply crisp stylized theme (with instant Light/Dark arena theme support)
	_apply_theme_palette()

	# Polyphonic 8-channel priority audio kit + dual looping OGG BGMs + 3-stage boost
	_audio_kit = AudioKitScript.new()
	_audio_kit.name = "AudioKit"
	add_child(_audio_kit)
	_audio_kit.setup(8)
	_audio_kit.register_sfx_dir("res://assets/audio", [
		"eat_1", "eat_2", "eat_3", "eat_big",
		"boost_start", "boost_loop", "boost_end",
		"countdown_tick", "powerup", "kill", "death", "shop_buy", "victory",
	])
	_bgm_lobby = load("res://assets/audio/bgm_lobby.ogg")
	_bgm_arena = load("res://assets/audio/bgm_arena.ogg")
	_audio_kit.set_muted(save_mgr.muted)

	# Tag controls with stable test IDs for creative-harness
	start_button.set_meta("test_id", "start_button")
	shop_button.set_meta("test_id", "shop_button")
	difficulty_button.set_meta("test_id", "difficulty_button")
	theme_button.set_meta("test_id", "theme_button")
	lang_button.set_meta("test_id", "lang_button")
	nickname_input.set_meta("test_id", "nickname_input")
	mode_btn_endless.set_meta("test_id", "mode_endless_button")
	mode_btn_timed.set_meta("test_id", "mode_timed_button")
	mode_btn_team.set_meta("test_id", "mode_team_button")
	mode_btn_royale.set_meta("test_id", "mode_royale_button")
	buy_equip_button.set_meta("test_id", "buy_equip_button")
	close_shop_button.set_meta("test_id", "close_shop_button")
	mute_button.set_meta("test_id", "mute_button")
	pause_button.set_meta("test_id", "pause_button")
	boost_button.set_meta("test_id", "boost_button")
	resume_button.set_meta("test_id", "resume_button")
	pause_restart_button.set_meta("test_id", "pause_restart_button")
	pause_lobby_button.set_meta("test_id", "pause_lobby_button")
	restart_button.set_meta("test_id", "restart_button")
	end_lobby_button.set_meta("test_id", "end_lobby_button")
	length_label.set_meta("test_id", "length_label")
	kills_label.set_meta("test_id", "kills_label")
	mode_status_label.set_meta("test_id", "mode_status_label")
	coins_label.set_meta("test_id", "coins_label")
	leaderboard_panel.set_meta("test_id", "leaderboard_panel")
	minimap.set_meta("test_id", "minimap")

	# Populate 6 skin selection buttons
	for s in SnakeSkins.CATALOG:
		var sid := str(s["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.set_meta("test_id", "skin_btn_" + sid)
		btn.pressed.connect(_on_select_preview_skin.bind(sid))
		HudJuiceKit.attach_button_bounce(btn)
		skin_grid.add_child(btn)
		_skin_buttons[sid] = btn

	# Attach squash-and-stretch button juice
	for b in [
		start_button, shop_button, difficulty_button, theme_button, lang_button, mode_btn_endless, mode_btn_timed,
		mode_btn_team, mode_btn_royale, buy_equip_button, close_shop_button,
		mute_button, pause_button, boost_button, resume_button, pause_restart_button,
		pause_lobby_button, restart_button, end_lobby_button,
	]:
		HudJuiceKit.attach_button_bounce(b)

	# Connect UI signals
	nickname_input.text_changed.connect(_on_nickname_changed)
	difficulty_button.pressed.connect(_on_toggle_difficulty)
	theme_button.pressed.connect(_on_toggle_theme)
	lang_button.pressed.connect(_on_toggle_language)
	mode_btn_endless.pressed.connect(_on_select_mode.bind("endless"))
	mode_btn_timed.pressed.connect(_on_select_mode.bind("timed"))
	mode_btn_team.pressed.connect(_on_select_mode.bind("team"))
	mode_btn_royale.pressed.connect(_on_select_mode.bind("royale"))
	start_button.pressed.connect(_on_start_pressed)
	shop_button.pressed.connect(_on_open_shop)
	buy_equip_button.pressed.connect(_on_buy_or_equip)
	close_shop_button.pressed.connect(_on_close_shop)
	mute_button.pressed.connect(_on_toggle_mute)
	pause_button.pressed.connect(_on_toggle_pause)
	boost_button.button_down.connect(_on_boost_btn_down)
	boost_button.button_up.connect(_on_boost_btn_up)
	resume_button.pressed.connect(_on_toggle_pause)
	pause_restart_button.pressed.connect(_on_restart_pressed)
	pause_lobby_button.pressed.connect(_on_return_lobby)
	restart_button.pressed.connect(_on_restart_pressed)
	end_lobby_button.pressed.connect(_on_return_lobby)

	arena_floor.sim = sim
	arena_view.sim = sim
	minimap.sim = sim

	# Floating mobile/touch virtual joystick (mouse-transparent, appears on touch)
	_touch_joystick = TouchJoystickScript.new()
	_touch_joystick.name = "TouchJoystick"
	_touch_joystick.theme_mode = save_mgr.theme_mode
	hud_root.add_child(_touch_joystick)
	hud_root.move_child(_touch_joystick, 1)

	_enter_lobby()

func _apply_theme_palette() -> void:
	var is_light := (save_mgr.theme_mode == "light")
	arena_floor.theme_mode = save_mgr.theme_mode
	arena_view.theme_mode = save_mgr.theme_mode
	minimap.theme_mode = save_mgr.theme_mode
	skin_preview.theme_mode = save_mgr.theme_mode
	if _touch_joystick != null:
		_touch_joystick.theme_mode = save_mgr.theme_mode

	if is_light:
		RenderingServer.set_default_clear_color(Color(0.965, 0.953, 0.918, 1.0))
		hud_root.theme = UIThemeKit.build_theme({
			"panel_bg": Color(0.11, 0.16, 0.25, 0.92),
			"panel_border": Color(0.24, 0.78, 0.62, 1.0),
			"btn_bg": Color(0.15, 0.56, 0.80, 1.0),
			"btn_hover": Color(0.22, 0.68, 0.92, 1.0),
			"btn_pressed": Color(0.10, 0.42, 0.64, 1.0),
			"btn_disabled": Color(0.26, 0.30, 0.36, 0.78),
			"text": Color(0.98, 0.99, 1.0, 1.0),
			"outline": Color(0.05, 0.08, 0.14, 0.95),
		})
	else:
		RenderingServer.set_default_clear_color(Color(0.056, 0.080, 0.138, 1.0))
		hud_root.theme = UIThemeKit.build_theme({
			"panel_bg": Color(0.06, 0.09, 0.16, 0.93),
			"panel_border": Color(0.24, 0.78, 0.96, 0.95),
			"btn_bg": Color(0.12, 0.34, 0.56, 1.0),
			"btn_hover": Color(0.18, 0.48, 0.76, 1.0),
			"btn_pressed": Color(0.08, 0.22, 0.38, 1.0),
			"btn_disabled": Color(0.16, 0.19, 0.25, 0.78),
			"text": Color(0.95, 0.98, 1.0, 1.0),
			"outline": Color(0.02, 0.04, 0.08, 0.96),
		})

	if hud_root.theme != null and UI_FONT != null:
		hud_root.theme.default_font = UI_FONT
	($UI/HudRoot/TitlePanel/VBox/Title as Label).add_theme_color_override("font_color", Color(0.32, 0.98, 0.70, 1.0))
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	lobby_coins_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	shop_coins_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	banner_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.34, 1.0))
	var banner_pill := HudJuiceKit.make_panel_style(Color(0.08, 0.11, 0.18, 0.86), Color(1.0, 0.84, 0.24, 0.92), 14, 2)
	banner_pill.content_margin_left = 14.0
	banner_pill.content_margin_right = 14.0
	banner_pill.content_margin_top = 4.0
	banner_pill.content_margin_bottom = 4.0
	banner_label.add_theme_stylebox_override("normal", banner_pill)

	buff_label.add_theme_color_override("font_color", Color(0.56, 0.96, 1.0, 1.0))
	var buff_pill := HudJuiceKit.make_panel_style(Color(0.08, 0.12, 0.20, 0.84), Color(0.32, 0.84, 0.96, 0.88), 12, 2)
	buff_pill.content_margin_left = 12.0
	buff_pill.content_margin_right = 12.0
	buff_pill.content_margin_top = 3.0
	buff_pill.content_margin_bottom = 3.0
	buff_label.add_theme_stylebox_override("normal", buff_pill)
	# Prominent golden-green start CTA button
	start_button.add_theme_stylebox_override("normal", HudJuiceKit.make_panel_style(Color(0.10, 0.68, 0.44, 1.0), Color(0.55, 1.0, 0.76, 1.0), 10, 2))
	start_button.add_theme_stylebox_override("hover", HudJuiceKit.make_panel_style(Color(0.14, 0.80, 0.52, 1.0), Color(0.75, 1.0, 0.86, 1.0), 10, 2))

func _enter_lobby() -> void:
	phase = "title"
	_clear_active_inputs()
	_audio_kit.stop_loop_sfx()
	if _bgm_lobby != null:
		_audio_kit.play_bgm(_bgm_lobby, -15.0)
	_banner_timer = 0.0
	sim.start_match("endless", save_mgr.equipped_skin, save_mgr.nickname, true, save_mgr.difficulty)
	camera.position = SnakeArenaSim.ARENA_CENTER
	camera.zoom = Vector2(0.84, 0.84)
	arena_floor.update_floor(0.0)
	_sync_ui()

func _start_match(new_mode: String) -> void:
	selected_mode = new_mode
	run_count += 1
	match_new_record = false
	phase = "playing"
	_clear_active_inputs()
	_steer_source = "heading"
	_banner_timer = 0.0
	_shake_time = 0.0
	_shake_intensity = 0.0
	_last_displayed_len = int(SnakeArenaSim.BASE_MASS)
	_last_countdown_sec = -1
	camera.offset = Vector2.ZERO
	_audio_kit.stop_loop_sfx()
	if _bgm_arena != null:
		_audio_kit.play_bgm(_bgm_arena, -14.0)
	for fx_child in fx_layer.get_children():
		fx_child.queue_free()
	arena_view.clear_fx()
	sim.start_match(selected_mode, save_mgr.equipped_skin, save_mgr.nickname, false, save_mgr.difficulty)
	var p := sim.get_player()
	if not p.is_empty():
		camera.position = p["head"]
		var h := float(p["heading"])
		_last_steer_dir = Vector2(cos(h), sin(h))
	camera.zoom = Vector2(1.0, 1.0)
	arena_floor.update_floor(0.0)
	_sync_ui()

func _clear_active_inputs() -> void:
	_mouse_boost_held = false
	_boost_btn_held = false
	_touch_steer_id = -1
	_touch_boost_id = -1
	_touch_boost_held = false
	if _touch_joystick != null:
		_touch_joystick.hide_stick()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_active_inputs()
		if _audio_kit != null:
			_audio_kit.stop_loop_sfx()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_mouse_boost_held = false
			_boost_btn_held = false
		return

	# True dual-thumb multi-touch support for mobile browsers (iOS Safari / Android Chrome)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed:
			if st.index == _touch_boost_id:
				_touch_boost_id = -1
				_touch_boost_held = false
				get_viewport().set_input_as_handled()
			elif st.index == _touch_steer_id:
				_touch_steer_id = -1
				if _touch_joystick != null:
					_touch_joystick.hide_stick()
				get_viewport().set_input_as_handled()
			return

		if phase != "playing":
			return

		# Finger on bottom-right Boost button (+18px thumb-friendly hit area) -> independent boost finger!
		if boost_button.visible and boost_button.get_global_rect().grow(18.0).has_point(st.position):
			if _touch_boost_id == -1:
				_touch_boost_id = st.index
				_touch_boost_held = true
				get_viewport().set_input_as_handled()
			return

		# Let TopBar buttons (Mute / Pause) receive normal GUI taps
		if top_bar.visible and top_bar.get_global_rect().has_point(st.position):
			return

		# Otherwise claim steering finger and spawn floating virtual joystick right under the thumb!
		if _touch_steer_id == -1:
			_touch_steer_id = st.index
			_steer_source = "touch"
			if _touch_joystick != null:
				_touch_joystick.show_at(st.position)
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if phase == "playing" and sd.index == _touch_steer_id and _touch_joystick != null:
			var drag_dir := _touch_joystick.update_drag(sd.position)
			if drag_dir.length_squared() > 0.01:
				_steer_source = "touch"
				_last_steer_dir = drag_dir
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if phase == "playing" or phase == "paused":
			_on_toggle_pause()
			return
	if phase != "playing":
		return
	# Ignore touch-emulated mouse events so mobile steering NEVER triggers accidental mouse-click boost!
	if event.device == InputEvent.DEVICE_ID_EMULATION or _touch_steer_id != -1 or _touch_boost_id != -1:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_last_mouse_vp) > 10.0:
			_steer_source = "mouse"
		_last_mouse_vp = mm.position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_last_mouse_vp = mb.position
			_mouse_boost_held = mb.pressed
			if mb.pressed:
				_steer_source = "mouse"

func _get_player_input() -> Dictionary:
	var kb := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if kb.length_squared() > 0.05:
		_steer_source = "keyboard"
		_last_steer_dir = kb.normalized()

	var steer := _last_steer_dir
	if _steer_source == "mouse":
		var vp_center := get_viewport_rect().size * 0.5
		var rel := _last_mouse_vp - vp_center
		if rel.length() > 18.0:
			steer = rel.normalized()
			_last_steer_dir = steer
	# When keyboard or touch joystick is released, cleanly maintain _last_steer_dir!

	var want_boost := _mouse_boost_held or _boost_btn_held or _touch_boost_held or Input.is_action_pressed("boost")
	return {"dir": steer, "boost": want_boost}

func _physics_process(delta: float) -> void:
	if phase == "paused":
		return

	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - delta)

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		if _shake_time <= 0.0:
			camera.offset = Vector2.ZERO
			_shake_intensity = 0.0
		else:
			camera.offset = Vector2(randf_range(-_shake_intensity, _shake_intensity), randf_range(-_shake_intensity, _shake_intensity))

	if phase == "title" or phase == "shop":
		sim.step(delta, Vector2.ZERO, false)
		camera.position = camera.position.lerp(SnakeArenaSim.ARENA_CENTER + Vector2(cos(sim.elapsed * 0.22), sin(sim.elapsed * 0.17)) * 300.0, minf(1.0, delta * 2.0))
		camera.zoom = camera.zoom.lerp(Vector2(0.82, 0.82), minf(1.0, delta * 2.5))
		arena_floor.update_floor(delta)
		arena_view.update_visuals(delta)
		return

	if phase != "playing":
		arena_view.update_visuals(delta)
		return

	var inp := _get_player_input()
	sim.step(delta, inp["dir"], bool(inp["boost"]))
	_process_sim_events()

	# Final-10s heartbeat countdown tick in Timed & Team modes
	if (selected_mode == "timed" or selected_mode == "team") and sim.time_left > 0.0 and sim.time_left <= 10.0:
		var sec_now := int(ceil(sim.time_left))
		if sec_now != _last_countdown_sec:
			_last_countdown_sec = sec_now
			_audio_kit.play_sfx("countdown_tick", 1.0 + float(10 - sec_now) * 0.04, -3.0, 7)
			HudJuiceKit.pop_control(mode_status_label, 1.24, 0.22)

	# Smooth camera follow (follows killer during Timed/Team 3s respawn!)
	var p := sim.get_player()
	if not p.is_empty() and p["alive"]:
		var head: Vector2 = p["head"]
		var r := float(p["radius"])
		camera.position = camera.position.lerp(head, minf(1.0, delta * 9.5))
		_camera_target_zoom = clampf(1.06 - (r - 11.0) * 0.022, 0.64, 1.06)
		var z := lerpf(camera.zoom.x, _camera_target_zoom, minf(1.0, delta * 2.6))
		camera.zoom = Vector2(z, z)
	else:
		var killer := sim.get_snake_by_id(sim.last_killer_id)
		var cam_goal := (killer["head"] as Vector2) if (not killer.is_empty() and killer["alive"]) else SnakeArenaSim.ARENA_CENTER
		camera.position = camera.position.lerp(cam_goal, minf(1.0, delta * 4.5))

	arena_floor.update_floor(delta)
	arena_view.update_visuals(delta)
	minimap.queue_redraw()
	_sync_ui()

func _process_sim_events() -> void:
	for ev in sim.events:
		var t := str(ev.get("type", ""))
		match t:
			"eat":
				_audio_kit.play_variant_combo_sfx(["eat_1", "eat_2", "eat_3"], 600, 0.048, 1.60, -7.0)
				arena_view.add_ring(ev["pos"], ev.get("color", Color(0.3, 0.95, 0.6)), 20.0)
			"eat_big":
				_audio_kit.play_sfx("eat_big", randf_range(0.95, 1.15), -4.0, 2)
				arena_view.add_ring(ev["pos"], ev.get("color", Color(1.0, 0.86, 0.26)), 38.0)
				FXKit.spawn_burst(fx_layer, ev["pos"], Color(1.0, 0.94, 0.45), Color(1.0, 0.56, 0.14, 0.0), 8, 45.0, 125.0, 0.34, 4.2, 0.0)
			"boost_start":
				_audio_kit.play_sfx("boost_start", 1.0, -6.0, 1)
				_audio_kit.start_loop_sfx("boost_loop", -11.0)
			"boost_end":
				_audio_kit.stop_loop_sfx()
				_audio_kit.play_sfx("boost_end", 1.0, -8.0, 1)
			"powerup":
				_audio_kit.play_sfx("powerup", 1.0, -2.0, 6)
				var pt := str(ev["power_type"])
				var txt := SnakeI18n.t("pu_magnet") if pt == "magnet" else (SnakeI18n.t("pu_double") if pt == "double" else SnakeI18n.t("pu_shield"))
				var col := Color(0.92, 0.26, 0.82) if pt == "magnet" else (Color(0.98, 0.74, 0.10) if pt == "double" else Color(0.14, 0.80, 0.98))
				arena_view.add_popup(txt, ev["pos"], col)
				arena_view.add_ring(ev["pos"], col, 52.0)
				FXKit.spawn_burst(fx_layer, ev["pos"], col, Color(col.r, col.g, col.b, 0.0), 18, 70.0, 195.0, 0.48, 5.5, 0.0)
			"corpse_burst":
				# Cascading chain explosion along the entire fallen snake spine!
				var pts: PackedVector2Array = ev["points"]
				var col: Color = ev["color"]
				var bursts := 9 if bool(ev["is_giant"]) else 4
				FXKit.spawn_chain_burst(fx_layer, pts, col, Color(1.0, 0.72, 0.18, 0.0), bursts, 9, 5.8)
			"kill":
				_audio_kit.duck_bgm(8.5, 0.65)
				_audio_kit.play_sfx("kill", 1.0, -1.0, 8)
				_trigger_shake(0.28, 7.5 if bool(ev.get("is_giant", false)) else 5.5)
				var st := int(ev["streak"])
				var extra := SnakeI18n.t("banner_giant") if bool(ev.get("is_giant", false)) else ""
				if st >= 2:
					extra += SnakeI18n.tf("banner_streak", [st])
				banner_label.text = SnakeI18n.tf("banner_kill", [str(ev["victim_name"]), extra, int(ev["coins"])])
				_banner_timer = 2.8
				HudJuiceKit.animate_banner_in(banner_label)
				var pop_key := "popup_giant_kill" if bool(ev.get("is_giant", false)) else "popup_kill"
				arena_view.add_popup(SnakeI18n.tf(pop_key, [int(ev["coins"])]), ev["pos"], Color(1.0, 0.86, 0.18))
			"player_death":
				_audio_kit.stop_loop_sfx()
				_audio_kit.duck_bgm(9.0, 0.8)
				_audio_kit.play_sfx("death", 1.0, -1.0, 10)
				_trigger_shake(0.38, 9.0)
				FXKit.spawn_burst(fx_layer, ev["pos"], Color(1.0, 0.36, 0.24), Color(0.3, 0.05, 0.08, 0.0), 30, 90.0, 280.0, 0.65, 7.0, 0.0)
			"zone_shrink":
				banner_label.text = SnakeI18n.t("banner_zone")
				_banner_timer = 2.8
				HudJuiceKit.animate_banner_in(banner_label)
			"match_end":
				_audio_kit.stop_loop_sfx()
				var won := bool(ev["won"])
				var earned := int(ev["coins"])
				if won:
					_audio_kit.duck_bgm(9.0, 1.0)
					_audio_kit.play_sfx("victory", 1.0, -1.0, 10)
					HudJuiceKit.apply_victory_style(end_panel)
				else:
					HudJuiceKit.apply_defeat_style(end_panel)
				match_new_record = save_mgr.record_match(selected_mode, sim.player_best_len_this_match, sim.player_total_kills, won, earned)
				phase = "victory" if won else "game_over"
				_clear_active_inputs()
				_sync_ui()

func _trigger_shake(duration: float, intensity: float) -> void:
	_shake_time = maxf(_shake_time, duration)
	_shake_intensity = maxf(_shake_intensity, intensity)

func _format_time(sec: float) -> String:
	var s := maxi(0, int(ceil(sec)))
	return "%02d:%02d" % [s / 60, s % 60]

func _sync_ui() -> void:
	var in_match := (phase == "playing" or phase == "paused")
	top_bar.visible = in_match
	leaderboard_panel.visible = in_match
	minimap.visible = in_match
	boost_button.visible = in_match
	title_panel.visible = (phase == "title")
	shop_panel.visible = (phase == "shop")
	pause_panel.visible = (phase == "paused")
	end_panel.visible = (phase == "game_over" or phase == "victory")
	banner_label.visible = in_match and _banner_timer > 0.0

	mute_button.text = SnakeI18n.t("sound_off") if save_mgr.muted else SnakeI18n.t("sound_on")
	pause_button.text = SnakeI18n.t("pause_btn")
	lb_header_label.text = SnakeI18n.t("lb_header")
	theme_button.text = SnakeI18n.t("theme_light") if save_mgr.theme_mode == "light" else SnakeI18n.t("theme_dark")
	lang_button.text = SnakeI18n.t("lang_btn")
	var diff_label := SnakeI18n.diff_name(save_mgr.difficulty)
	difficulty_button.text = SnakeI18n.tf("diff_btn", [diff_label])
	difficulty_button.modulate = Color(0.58, 1.0, 0.72) if save_mgr.difficulty == "casual" else (Color(1.0, 0.70, 0.56) if save_mgr.difficulty == "hard" else Color(0.95, 0.98, 1.0))

	title_label.text = SnakeI18n.t("title")
	subtitle_label.text = SnakeI18n.t("subtitle")
	nick_label.text = SnakeI18n.t("nick_label")
	nickname_input.placeholder_text = SnakeI18n.t("nick_placeholder")
	mode_btn_endless.text = SnakeI18n.t("mode_endless")
	mode_btn_timed.text = SnakeI18n.t("mode_timed")
	mode_btn_team.text = SnakeI18n.t("mode_team")
	mode_btn_royale.text = SnakeI18n.t("mode_royale")
	start_button.text = SnakeI18n.t("start_btn")
	shop_button.text = SnakeI18n.t("shop_btn")
	shop_title_label.text = SnakeI18n.t("shop_title")
	close_shop_button.text = SnakeI18n.t("btn_back_lobby")
	pause_title_label.text = SnakeI18n.t("pause_title")
	resume_button.text = SnakeI18n.t("resume_btn")
	pause_restart_button.text = SnakeI18n.t("restart_btn")
	pause_lobby_button.text = SnakeI18n.t("btn_back_lobby")
	restart_button.text = SnakeI18n.t("rematch_btn")
	end_lobby_button.text = SnakeI18n.t("btn_back_lobby")

	if phase == "title":
		mode_desc_label.text = SnakeI18n.t("desc_" + selected_mode)
		mode_best_label.text = save_mgr.get_mode_best_text(selected_mode)
		lobby_coins_label.text = SnakeI18n.tf("lobby_coins", [save_mgr.coins, SnakeI18n.skin_display_name(SnakeSkins.get_skin(save_mgr.equipped_skin))])
		mode_btn_endless.modulate = Color(1.0, 0.96, 0.50) if selected_mode == "endless" else Color(0.84, 0.88, 0.94)
		mode_btn_timed.modulate = Color(1.0, 0.96, 0.50) if selected_mode == "timed" else Color(0.84, 0.88, 0.94)
		mode_btn_team.modulate = Color(1.0, 0.96, 0.50) if selected_mode == "team" else Color(0.84, 0.88, 0.94)
		mode_btn_royale.modulate = Color(1.0, 0.96, 0.50) if selected_mode == "royale" else Color(0.84, 0.88, 0.94)

	if phase == "shop":
		shop_coins_label.text = SnakeI18n.tf("shop_coins", [save_mgr.coins])
		skin_preview.skin_id = preview_skin_id
		for s in SnakeSkins.CATALOG:
			var sid := str(s["id"])
			var btn: Button = _skin_buttons[sid]
			var owned := save_mgr.has_skin(sid)
			var equipped := (save_mgr.equipped_skin == sid)
			var suffix := SnakeI18n.t("tag_equipped") if equipped else (SnakeI18n.t("tag_owned") if owned else (" $%d" % int(s["price"])))
			btn.text = SnakeI18n.skin_display_name(s) + suffix
			btn.modulate = Color(1.0, 0.96, 0.50) if sid == preview_skin_id else Color(0.88, 0.92, 0.98)

		var cur_skin := SnakeSkins.get_skin(preview_skin_id)
		var price := int(cur_skin["price"])
		var is_owned := save_mgr.has_skin(preview_skin_id)
		var is_eq := (save_mgr.equipped_skin == preview_skin_id)
		var status_txt := SnakeI18n.t("skin_unlocked") if is_owned else SnakeI18n.tf("skin_price", [price])
		skin_info_label.text = "%s — %s" % [SnakeI18n.skin_display_name(cur_skin), status_txt]
		if is_eq:
			buy_equip_button.text = SnakeI18n.t("btn_equipped")
			buy_equip_button.disabled = true
		elif is_owned:
			buy_equip_button.text = SnakeI18n.t("btn_equip")
			buy_equip_button.disabled = false
		else:
			buy_equip_button.text = SnakeI18n.tf("btn_buy", [price])
			buy_equip_button.disabled = (save_mgr.coins < price)

	if in_match:
		var p := sim.get_player()
		var p_alive := (not p.is_empty() and bool(p["alive"]))
		var cur_len := int(round(float(p["mass"]))) if p_alive else 0
		length_label.text = SnakeI18n.tf("len_fmt", [cur_len])
		if cur_len > _last_displayed_len + 3:
			HudJuiceKit.pop_control(length_label, 1.16, 0.16)
		_last_displayed_len = cur_len
		kills_label.text = SnakeI18n.tf("kills_fmt", [sim.player_total_kills])
		coins_label.text = SnakeI18n.tf("coins_fmt", [save_mgr.coins + sim.player_coins_this_match])

		# Authentic Lightning Boost Button 3-state feedback
		var can_boost := p_alive and float(p["mass"]) > SnakeArenaSim.MIN_BOOST_MASS
		var is_boosting := p_alive and bool(p["boosting"])
		if is_boosting:
			boost_button.text = SnakeI18n.t("boost_active")
			boost_button.modulate = Color(1.0, 0.92, 0.35, 1.0)
			boost_button.disabled = false
		elif can_boost:
			boost_button.text = SnakeI18n.t("boost_ready")
			boost_button.modulate = Color(1.0, 1.0, 1.0, 0.96)
			boost_button.disabled = false
		else:
			boost_button.text = SnakeI18n.t("boost_low")
			boost_button.modulate = Color(0.62, 0.66, 0.72, 0.72)
			boost_button.disabled = true

		var urgent := (selected_mode == "timed" or selected_mode == "team") and sim.time_left > 0.0 and sim.time_left <= 10.0
		mode_status_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36) if urgent else Color(0.98, 0.99, 1.0))
		match selected_mode:
			"endless":
				mode_status_label.text = SnakeI18n.tf("status_endless", [diff_label, sim.get_alive_count()])
			"timed":
				mode_status_label.text = SnakeI18n.tf("status_timed", [diff_label, _format_time(sim.time_left)])
			"team":
				var ts := sim.get_team_scores()
				mode_status_label.text = SnakeI18n.tf("status_team", [ts[0], ts[1], ts[2], _format_time(sim.time_left)])
			"royale":
				mode_status_label.text = SnakeI18n.tf("status_royale", [diff_label, sim.get_alive_count()])

		var lb := sim.get_leaderboard()
		var lines: Array[String] = []
		var player_shown := false
		for i in range(mini(5, lb.size())):
			var e := lb[i]
			var star := "★ " if e["is_player"] else ""
			if e["is_player"]:
				player_shown = true
			lines.append("%d. %s%s  %d" % [i + 1, star, str(e["name"]), int(e["mass"])])
		if not player_shown and p_alive:
			var prank := sim._compute_player_rank()
			lines.append("—\n%d. ★ %s  %d" % [prank, save_mgr.nickname, cur_len])
		leaderboard_text.text = "\n".join(lines)

		var buffs: Array[String] = []
		if p_alive:
			if float(p["spawn_shield"]) > 0.0:
				buffs.append(SnakeI18n.tf("buff_spawn", [float(p["spawn_shield"])]))
			if float(p["buff_magnet"]) > 0.0:
				buffs.append(SnakeI18n.tf("buff_magnet", [float(p["buff_magnet"])]))
			if float(p["buff_double"]) > 0.0:
				buffs.append(SnakeI18n.tf("buff_double", [float(p["buff_double"])]))
			if float(p["buff_shield"]) > 0.0:
				buffs.append(SnakeI18n.tf("buff_shield", [float(p["buff_shield"])]))
		buff_label.text = "  |  ".join(buffs)
		buff_label.visible = not buffs.is_empty()

		var danger_alpha := 0.0
		if p_alive:
			var head: Vector2 = p["head"]
			if bool(p["in_poison"]):
				danger_alpha = 0.34 + 0.14 * sin(sim.elapsed * 8.0)
			elif sim.is_rect_arena():
				var dx := absf(head.x - SnakeArenaSim.ARENA_CENTER.x)
				var dy := absf(head.y - SnakeArenaSim.ARENA_CENTER.y)
				var edge_d := SnakeArenaSim.RECT_HALF_EXTENT - maxf(dx, dy)
				if edge_d < 130.0:
					danger_alpha = clampf((130.0 - edge_d) / 130.0 * 0.28, 0.0, 0.28)
			else:
				var dist_c := head.distance_to(SnakeArenaSim.ARENA_CENTER)
				if dist_c > SnakeArenaSim.ARENA_RADIUS - 140.0:
					danger_alpha = clampf((dist_c - (SnakeArenaSim.ARENA_RADIUS - 140.0)) / 140.0 * 0.28, 0.0, 0.28)
		danger_vignette.color = Color(0.95, 0.14, 0.18, danger_alpha)

		respawn_panel.visible = (sim.player_respawn_timer > 0.0)
		if respawn_panel.visible:
			respawn_label.text = SnakeI18n.tf("respawn_fmt", [sim.player_death_cause, sim.player_respawn_timer])
	else:
		danger_vignette.color = Color(0.95, 0.14, 0.18, 0.0)
		respawn_panel.visible = false
		buff_label.visible = false

	if phase == "game_over" or phase == "victory":
		var badge := "★ " if phase == "victory" else "◆ "
		end_title_label.text = badge + sim.match_result_title
		end_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24) if phase == "victory" else Color(1.0, 0.45, 0.42))
		end_reason_label.text = sim.match_result_reason
		var rec_tag := SnakeI18n.t("end_new_record") if match_new_record else ""
		end_stats_label.text = SnakeI18n.tf("end_stats", [
			sim.player_final_rank,
			save_mgr.nickname,
			sim.player_best_len_this_match,
			rec_tag,
			sim.player_total_kills,
			_format_time(sim.player_survival_time),
			_format_time(sim.elapsed),
			sim.player_coins_this_match,
			save_mgr.coins,
		])

func _on_nickname_changed(new_text: String) -> void:
	save_mgr.set_nickname(new_text)

func _on_toggle_difficulty() -> void:
	# 1-click from classic -> casual for players wanting a gentler opening; then hard -> classic
	var next_d := "casual" if save_mgr.difficulty == "classic" else ("hard" if save_mgr.difficulty == "casual" else "classic")
	save_mgr.set_difficulty(next_d)
	_sync_ui()

func _init_web_lang_bridge() -> void:
	if not OS.has_feature("web"):
		return
	var url_lang := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('lang') || ''", true))
	if url_lang == "en" or url_lang == "zh":
		save_mgr.language = url_lang
		SnakeI18n.set_lang(url_lang)
	_js_lang_cb = JavaScriptBridge.create_callback(_on_web_set_lang)
	var win := JavaScriptBridge.get_interface("window")
	if win != null:
		win.__snakeSetLang = _js_lang_cb
		JavaScriptBridge.eval("window.addEventListener('message', function(e){ if(e && e.data && e.data.type === 'setLang' && window.__snakeSetLang){ window.__snakeSetLang(e.data.lang); } });", true)

func _on_web_set_lang(args: Array) -> void:
	if args.size() > 0:
		var req := str(args[0])
		if req == "en" or req == "zh":
			save_mgr.set_language(req)
			_sync_ui()

func _on_toggle_language() -> void:
	var next_l := "zh" if save_mgr.language == "en" else "en"
	# Swap default nickname gracefully if user hasn't customized it
	if save_mgr.nickname == "SnakeKing" or save_mgr.nickname == "蛇王玩家":
		save_mgr.nickname = "蛇王玩家" if next_l == "zh" else "SnakeKing"
		nickname_input.text = save_mgr.nickname
	save_mgr.set_language(next_l)
	if phase == "title":
		sim.start_match("endless", save_mgr.equipped_skin, save_mgr.nickname, true, save_mgr.difficulty)
	_sync_ui()

func _on_toggle_theme() -> void:
	save_mgr.set_theme_mode("dark" if save_mgr.theme_mode == "light" else "light")
	_apply_theme_palette()
	_sync_ui()

func _on_select_mode(m: String) -> void:
	selected_mode = m
	_sync_ui()

func _on_start_pressed() -> void:
	_start_match(selected_mode)

func _on_open_shop() -> void:
	preview_skin_id = save_mgr.equipped_skin
	phase = "shop"
	_sync_ui()

func _on_close_shop() -> void:
	phase = "title"
	_sync_ui()

func _on_select_preview_skin(sid: String) -> void:
	preview_skin_id = sid
	_sync_ui()

func _on_buy_or_equip() -> void:
	var skin := SnakeSkins.get_skin(preview_skin_id)
	if save_mgr.has_skin(preview_skin_id):
		if save_mgr.equip_skin(preview_skin_id):
			_audio_kit.play_sfx("shop_buy", 1.15, -4.0, 5)
	else:
		if save_mgr.buy_skin(preview_skin_id, int(skin["price"])):
			_audio_kit.play_sfx("shop_buy", 1.0, -2.0, 6)
	_sync_ui()

func _on_toggle_mute() -> void:
	save_mgr.muted = not save_mgr.muted
	_audio_kit.set_muted(save_mgr.muted)
	save_mgr.save()
	_sync_ui()

func _on_boost_btn_down() -> void:
	if phase == "playing":
		_boost_btn_held = true

func _on_boost_btn_up() -> void:
	_boost_btn_held = false

func _on_toggle_pause() -> void:
	if phase == "playing":
		phase = "paused"
		_clear_active_inputs()
		_audio_kit.stop_loop_sfx()
	elif phase == "paused":
		phase = "playing"
	_sync_ui()

func _on_restart_pressed() -> void:
	_start_match(selected_mode)

func _on_return_lobby() -> void:
	_enter_lobby()

func get_harness_state() -> Dictionary:
	var p := sim.get_player()
	return {
		"phase": phase,
		"mode": selected_mode,
		"difficulty": save_mgr.difficulty,
		"language": save_mgr.language,
		"theme_mode": save_mgr.theme_mode,
		"nickname": save_mgr.nickname,
		"run_count": run_count,
		"elapsed": snapped(sim.elapsed, 0.1),
		"survival_time": snapped(sim.player_survival_time, 0.1),
		"time_left": snapped(sim.time_left, 0.1),
		"safe_radius": snapped(sim.safe_radius, 0.1),
		"alive_count": sim.get_alive_count(),
		"player_alive": bool(p.get("alive", false)) if not p.is_empty() else false,
		"player_mass": snapped(float(p.get("mass", 0.0)), 0.1) if not p.is_empty() else 0.0,
		"player_head": [snapped(float((p["head"] as Vector2).x), 0.1), snapped(float((p["head"] as Vector2).y), 0.1)] if not p.is_empty() else [0.0, 0.0],
		"player_heading": snapped(float(p.get("heading", 0.0)), 0.01) if not p.is_empty() else 0.0,
		"player_boosting": bool(p.get("boosting", false)) if not p.is_empty() else false,
		"player_kills": sim.player_total_kills,
		"player_respawn_timer": snapped(sim.player_respawn_timer, 0.1),
		"coins": save_mgr.coins,
		"equipped_skin": save_mgr.equipped_skin,
		"unlocked_skins_count": save_mgr.unlocked_skins.size(),
		"muted": save_mgr.muted,
		"food_count": sim.foods.size(),
		"team_scores": sim.get_team_scores(),
	}
