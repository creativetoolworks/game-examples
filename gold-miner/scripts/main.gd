extends Node2D

const MineItemScript = preload("res://scripts/mine_item.gd")
const UIThemeKit = preload("res://polish/ui_theme.gd")
const FXKit = preload("res://polish/fx_2d.gd")

const PIVOT := Vector2(400.0, 130.0)
const MINER_BASE_Y := 142.0
const BASE_ROPE_LEN := 28.0
const MAX_SWING_DEG := 72.0
const SWING_SPEED_DEG := 88.0
const EXTEND_SPEED := 420.0
const RETRACT_EMPTY_SPEED := 540.0
const RETRACT_BASE_SPEED := 360.0
const TNT_BLAST_RADIUS := 115.0
const LEVEL_DURATION := 60.0

const SHOP_STRENGTH_PRICE := 200
const SHOP_DYNAMITE_PRICE := 150

const ITEM_DEFS := {
	"gold_big": {"value": 500, "weight": 4.0, "radius": 26.0, "tex": "res://assets/sprites/gold_big.png"},
	"gold_med": {"value": 250, "weight": 2.4, "radius": 18.0, "tex": "res://assets/sprites/gold_med.png"},
	"gold_small": {"value": 100, "weight": 1.3, "radius": 13.0, "tex": "res://assets/sprites/gold_small.png"},
	"stone": {"value": 20, "weight": 4.8, "radius": 22.0, "tex": "res://assets/sprites/stone.png"},
	"diamond": {"value": 600, "weight": 1.0, "radius": 13.0, "tex": "res://assets/sprites/diamond.png"},
	"tnt": {"value": 1, "weight": 1.0, "radius": 19.0, "tex": "res://assets/sprites/tnt.png"},
}

const LEVELS := [
	{
		"level": 1,
		"goal": 650,
		"items": [
			{"id": "BigGold1", "type": "gold_big", "pos": Vector2(170, 355)},
			{"id": "MedGold1", "type": "gold_med", "pos": Vector2(400, 270)},
			{"id": "SmallGold1", "type": "gold_small", "pos": Vector2(315, 315)},
			{"id": "SmallGold2", "type": "gold_small", "pos": Vector2(475, 225)},
			{"id": "Stone1", "type": "stone", "pos": Vector2(565, 315)},
			{"id": "TNT1", "type": "tnt", "pos": Vector2(625, 270)},
			{"id": "BigGold2", "type": "gold_big", "pos": Vector2(645, 405)},
			{"id": "Stone2", "type": "stone", "pos": Vector2(145, 240)},
		],
	},
	{
		"level": 2,
		"goal": 1650,
		"items": [
			{"id": "Stone1", "type": "stone", "pos": Vector2(400, 290)},
			{"id": "Diamond1", "type": "diamond", "pos": Vector2(400, 405)},
			{"id": "Diamond2", "type": "diamond", "pos": Vector2(205, 380)},
			{"id": "MedGold1", "type": "gold_med", "pos": Vector2(255, 225)},
			{"id": "BigGold1", "type": "gold_big", "pos": Vector2(575, 390)},
			{"id": "TNT1", "type": "tnt", "pos": Vector2(535, 245)},
			{"id": "Stone2", "type": "stone", "pos": Vector2(585, 270)},
			{"id": "SmallGold1", "type": "gold_small", "pos": Vector2(685, 250)},
		],
	},
]

var phase := "title" # title | playing | shop | victory | game_over
var level := 1
var money := 0
var goal := 650
var time_left := LEVEL_DURATION
var dynamite := 0
var strength_active := false
var run_count := 0
var tnt_explosions := 0
var dynamite_uses := 0

var claw_state := "swinging" # swinging | extending | retracting
var claw_angle_deg := 0.0
var _swing_dir := 1.0
var claw_length := BASE_ROPE_LEN
var _grabbed_item: Area2D = null
var _miner_bob_time := 0.0
var _idle_time := 0.0
var _shake_time := 0.0
var _shake_intensity := 0.0

var _popups: Array = [] # {text, pos, color, ttl}
var _blasts: Array = [] # {pos, radius, max_radius, ttl}
var _tex_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}

@onready var camera: Camera2D = $Camera2D
@onready var miner_sprite: Sprite2D = $Surface/Miner
@onready var claw_area: Area2D = $Claw
@onready var claw_sprite: Sprite2D = $Claw/Sprite
@onready var items_root: Node2D = $Items
@onready var fx_layer: Node2D = $FxLayer
@onready var draw_layer: Node2D = $RopeAndFx
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

@onready var hud_root: Control = $UI/HudRoot
@onready var money_label: Label = $UI/HudRoot/TopBar/MoneyLabel
@onready var level_label: Label = $UI/HudRoot/TopBar/LevelLabel
@onready var time_label: Label = $UI/HudRoot/TopBar/TimeLabel
@onready var dynamite_btn: Button = $UI/HudRoot/TopBar/DynamiteButton
@onready var strength_badge: Label = $UI/HudRoot/TopBar/StrengthBadge

@onready var title_panel: PanelContainer = $UI/HudRoot/TitlePanel
@onready var start_button: Button = $UI/HudRoot/TitlePanel/VBox/StartButton

@onready var shop_panel: PanelContainer = $UI/HudRoot/ShopPanel
@onready var shop_money_label: Label = $UI/HudRoot/ShopPanel/VBox/ShopMoneyLabel
@onready var shop_status_label: Label = $UI/HudRoot/ShopPanel/VBox/ShopStatusLabel
@onready var buy_strength_btn: Button = $UI/HudRoot/ShopPanel/VBox/ItemsRow/StrengthCard/BuyStrengthButton
@onready var buy_dynamite_btn: Button = $UI/HudRoot/ShopPanel/VBox/ItemsRow/DynamiteCard/BuyDynamiteButton
@onready var next_level_btn: Button = $UI/HudRoot/ShopPanel/VBox/NextLevelButton

@onready var end_panel: PanelContainer = $UI/HudRoot/EndPanel
@onready var end_title: Label = $UI/HudRoot/EndPanel/VBox/EndTitle
@onready var end_summary: Label = $UI/HudRoot/EndPanel/VBox/EndSummary
@onready var restart_button: Button = $UI/HudRoot/EndPanel/VBox/RestartButton

var _tex_claw_open: Texture2D
var _tex_claw_closed: Texture2D

func _ready() -> void:
	hud_root.theme = UIThemeKit.build_theme({
		"panel_bg": Color(0.22, 0.12, 0.05, 0.94),
		"panel_border": Color(0.90, 0.68, 0.24, 1.0),
		"btn_bg": Color(0.76, 0.44, 0.10, 1.0),
		"btn_hover": Color(0.92, 0.58, 0.16, 1.0),
		"btn_pressed": Color(0.54, 0.30, 0.06, 1.0),
		"text": Color(1.0, 0.96, 0.85, 1.0),
		"outline": Color(0.14, 0.07, 0.02, 0.95),
	})
	money_label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.38, 1.0))
	strength_badge.add_theme_color_override("font_color", Color(0.52, 0.96, 0.62, 1.0))
	($UI/HudRoot/TitlePanel/VBox/Title as Label).add_theme_color_override("font_color", Color(1.0, 0.86, 0.30, 1.0))
	($UI/HudRoot/ShopPanel/VBox/ShopTitle as Label).add_theme_color_override("font_color", Color(1.0, 0.86, 0.30, 1.0))
	shop_money_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
	end_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32, 1.0))

	_tex_claw_open = load("res://assets/sprites/claw_open.png")
	_tex_claw_closed = load("res://assets/sprites/claw_closed.png")
	for k in ITEM_DEFS.keys():
		_tex_cache[k] = load(ITEM_DEFS[k]["tex"])

	for sfx_name in ["launch", "grab", "cash", "boom", "shop_buy"]:
		var st = load("res://assets/audio/%s.wav" % sfx_name)
		if st != null:
			_sfx_cache[sfx_name] = st

	# Tag controls with stable test IDs for creative-harness
	start_button.set_meta("test_id", "start_button")
	restart_button.set_meta("test_id", "restart_button")
	buy_strength_btn.set_meta("test_id", "buy_strength_button")
	buy_dynamite_btn.set_meta("test_id", "buy_dynamite_button")
	next_level_btn.set_meta("test_id", "next_level_button")
	dynamite_btn.set_meta("test_id", "dynamite_button")
	money_label.set_meta("test_id", "money_label")
	level_label.set_meta("test_id", "level_label")
	time_label.set_meta("test_id", "time_label")

	start_button.pressed.connect(_on_start_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	buy_strength_btn.pressed.connect(_on_buy_strength)
	buy_dynamite_btn.pressed.connect(_on_buy_dynamite)
	next_level_btn.pressed.connect(_on_next_level_pressed)
	dynamite_btn.pressed.connect(_try_use_dynamite)

	claw_area.area_entered.connect(_on_claw_area_entered)
	draw_layer.draw.connect(_on_draw_layer)

	_load_level(1)
	phase = "title"
	_update_claw_transform()
	_sync_ui()

func _play_sfx(sfx_name: String) -> void:
	if _sfx_cache.has(sfx_name) and sfx_player != null:
		sfx_player.stream = _sfx_cache[sfx_name]
		sfx_player.play()

func _unhandled_input(event: InputEvent) -> void:
	if phase != "playing":
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and mb.position.y > 142.0:
			_launch_claw()

func _launch_claw() -> void:
	if claw_state != "swinging":
		return
	claw_state = "extending"
	_play_sfx("launch")

func _try_use_dynamite() -> void:
	if phase != "playing" or claw_state != "retracting" or _grabbed_item == null or dynamite <= 0:
		return
	dynamite -= 1
	dynamite_uses += 1
	var boom_pos := claw_area.position
	_spawn_blast(boom_pos, 72.0)
	_trigger_shake(0.32, 7.0)
	FXKit.spawn_burst(fx_layer, boom_pos, Color(1.0, 0.85, 0.25, 1.0), Color(0.95, 0.28, 0.08, 0.0), 22, 85.0, 230.0, 0.55, 6.5, 180.0)
	FXKit.spawn_burst(fx_layer, boom_pos, Color(0.35, 0.30, 0.28, 0.85), Color(0.18, 0.16, 0.15, 0.0), 12, 35.0, 110.0, 0.70, 9.0, -40.0)
	_spawn_popup("BOOM!", boom_pos, Color(1.0, 0.58, 0.2, 1.0))
	_play_sfx("boom")
	if is_instance_valid(_grabbed_item):
		_grabbed_item.queue_free()
	_grabbed_item = null
	claw_sprite.texture = _tex_claw_open
	_sync_ui()

func _physics_process(delta: float) -> void:
	_update_fx(delta)

	if phase != "playing":
		draw_layer.queue_redraw()
		return

	if claw_state == "swinging" and Input.is_action_pressed("fire_hook"):
		_launch_claw()
	elif claw_state == "retracting" and Input.is_action_pressed("use_dynamite"):
		_try_use_dynamite()

	time_left = maxf(0.0, time_left - delta)

	match claw_state:
		"swinging":
			claw_angle_deg += _swing_dir * SWING_SPEED_DEG * delta
			if claw_angle_deg >= MAX_SWING_DEG:
				claw_angle_deg = MAX_SWING_DEG
				_swing_dir = -1.0
			elif claw_angle_deg <= -MAX_SWING_DEG:
				claw_angle_deg = -MAX_SWING_DEG
				_swing_dir = 1.0
			_idle_time += delta * 2.6
			miner_sprite.position.y = MINER_BASE_Y + sin(_idle_time) * 1.2
		"extending":
			claw_length += EXTEND_SPEED * delta
			_update_claw_transform()
			var p := claw_area.position
			if p.x <= 18.0 or p.x >= 782.0 or p.y >= 464.0:
				claw_state = "retracting"
		"retracting":
			var speed := RETRACT_EMPTY_SPEED
			if _grabbed_item != null and is_instance_valid(_grabbed_item):
				var wt: float = maxf(0.8, float(_grabbed_item.weight))
				speed = RETRACT_BASE_SPEED / wt
				if strength_active:
					speed *= 1.8
				_miner_bob_time += delta * 14.0
				miner_sprite.position.y = MINER_BASE_Y + sin(_miner_bob_time) * 3.0
			claw_length = maxf(BASE_ROPE_LEN, claw_length - speed * delta)
			_update_claw_transform()
			if _grabbed_item != null and is_instance_valid(_grabbed_item):
				var dir := _claw_direction()
				_grabbed_item.position = claw_area.position + dir * (float(_grabbed_item.radius) * 0.72)
			if claw_length <= BASE_ROPE_LEN + 0.5:
				_finish_retract()

	_update_claw_transform()

	# Check level end: timer expired OR no valuable items remain once goal is met
	if time_left <= 0.0:
		_finish_level()
	elif money >= goal and claw_state == "swinging" and _count_valuable_items() == 0:
		_finish_level()

	_sync_ui()
	draw_layer.queue_redraw()

func _claw_direction() -> Vector2:
	var rad := deg_to_rad(claw_angle_deg)
	return Vector2(sin(rad), cos(rad))

func _update_claw_transform() -> void:
	var dir := _claw_direction()
	claw_area.position = PIVOT + dir * claw_length
	claw_area.rotation = -deg_to_rad(claw_angle_deg)

func _on_claw_area_entered(area: Area2D) -> void:
	if phase != "playing" or claw_state != "extending" or _grabbed_item != null:
		return
	if area.get_parent() != items_root:
		return
	if area.collected:
		return

	if area.item_type == "tnt":
		_detonate_tnt(area)
		return

	area.collected = true
	area.disable_collision()
	_grabbed_item = area
	claw_state = "retracting"
	claw_sprite.texture = _tex_claw_closed
	FXKit.spawn_burst(fx_layer, area.position, Color(1.0, 0.94, 0.62, 1.0), Color(1.0, 0.72, 0.20, 0.0), 12, 55.0, 145.0, 0.38, 4.5, 160.0)
	_play_sfx("grab")
	_sync_ui()

func _detonate_tnt(tnt_area: Area2D) -> void:
	var center := tnt_area.position
	tnt_explosions += 1
	_spawn_blast(center, TNT_BLAST_RADIUS)
	_trigger_shake(0.42, 10.0)
	FXKit.spawn_burst(fx_layer, center, Color(1.0, 0.90, 0.30, 1.0), Color(0.95, 0.22, 0.05, 0.0), 28, 100.0, 290.0, 0.60, 7.5, 160.0)
	FXKit.spawn_burst(fx_layer, center, Color(0.32, 0.26, 0.24, 0.85), Color(0.14, 0.12, 0.11, 0.0), 16, 40.0, 130.0, 0.78, 10.5, -50.0)
	_spawn_popup("TNT BLAST!", center, Color(1.0, 0.42, 0.18, 1.0))
	_play_sfx("boom")

	for child in items_root.get_children():
		if child == tnt_area:
			continue
		if is_instance_valid(child) and child.position.distance_to(center) <= TNT_BLAST_RADIUS:
			child.collected = true
			child.queue_free()

	tnt_area.collected = true
	tnt_area.queue_free()
	claw_state = "retracting"
	claw_sprite.texture = _tex_claw_open
	_sync_ui()

func _finish_retract() -> void:
	claw_length = BASE_ROPE_LEN
	claw_state = "swinging"
	claw_sprite.texture = _tex_claw_open
	miner_sprite.position.y = MINER_BASE_Y

	if _grabbed_item != null and is_instance_valid(_grabbed_item):
		var earned: int = int(_grabbed_item.value)
		money += earned
		_spawn_popup("+$%d" % earned, PIVOT + Vector2(0, -24), Color(1.0, 0.92, 0.28, 1.0))
		FXKit.spawn_burst(fx_layer, PIVOT + Vector2(0, -10), Color(1.0, 0.96, 0.45, 1.0), Color(1.0, 0.68, 0.12, 0.0), 18, 70.0, 195.0, 0.52, 5.5, 220.0)
		FXKit.pop_scale(miner_sprite, 1.14, 0.22)
		_play_sfx("cash")
		_grabbed_item.queue_free()
	_grabbed_item = null
	_sync_ui()

func _finish_level() -> void:
	if _grabbed_item != null and is_instance_valid(_grabbed_item):
		_grabbed_item.queue_free()
		_grabbed_item = null
	claw_state = "swinging"
	claw_length = BASE_ROPE_LEN
	claw_sprite.texture = _tex_claw_open
	_update_claw_transform()
	draw_layer.queue_redraw()

	if money >= goal:
		if level < LEVELS.size():
			phase = "shop"
			strength_active = false
			shop_status_label.text = "Level %d cleared! Spend gold before Level %d." % [level, level + 1]
		else:
			phase = "victory"
	else:
		phase = "game_over"
	_sync_ui()

func _load_level(level_num: int) -> void:
	for child in items_root.get_children():
		items_root.remove_child(child)
		child.queue_free()
	_grabbed_item = null
	_popups.clear()
	_blasts.clear()
	_shake_time = 0.0
	_shake_intensity = 0.0
	if camera != null:
		camera.offset = Vector2.ZERO
	miner_sprite.position.y = MINER_BASE_Y

	level = clampi(level_num, 1, LEVELS.size())
	var cfg: Dictionary = LEVELS[level - 1]
	goal = int(cfg["goal"])
	time_left = LEVEL_DURATION
	claw_state = "swinging"
	claw_angle_deg = -45.0
	_swing_dir = 1.0
	claw_length = BASE_ROPE_LEN
	claw_sprite.texture = _tex_claw_open

	for item_cfg in cfg["items"]:
		var kind: String = str(item_cfg["type"])
		var def: Dictionary = ITEM_DEFS[kind]
		var node: Area2D = MineItemScript.new()
		node.setup(
			str(item_cfg["id"]),
			kind,
			item_cfg["pos"],
			_tex_cache[kind],
			int(def["value"]),
			float(def["weight"]),
			float(def["radius"])
		)
		items_root.add_child(node)
	_update_claw_transform()

func _on_start_pressed() -> void:
	_start_new_run()

func _on_restart_pressed() -> void:
	_start_new_run()

func _start_new_run() -> void:
	run_count += 1
	money = 0
	dynamite = 0
	strength_active = false
	tnt_explosions = 0
	dynamite_uses = 0
	_load_level(1)
	phase = "playing"
	_sync_ui()

func _on_buy_strength() -> void:
	if phase != "shop" or strength_active or money < SHOP_STRENGTH_PRICE:
		return
	money -= SHOP_STRENGTH_PRICE
	strength_active = true
	shop_status_label.text = "Bought Strength Drink! Faster reeling in Level %d." % (level + 1)
	_play_sfx("shop_buy")
	_sync_ui()

func _on_buy_dynamite() -> void:
	if phase != "shop" or money < SHOP_DYNAMITE_PRICE:
		return
	money -= SHOP_DYNAMITE_PRICE
	dynamite += 1
	shop_status_label.text = "Bought Dynamite! (Owned: %d)" % dynamite
	_play_sfx("shop_buy")
	_sync_ui()

func _on_next_level_pressed() -> void:
	if phase != "shop":
		return
	_load_level(level + 1)
	phase = "playing"
	_sync_ui()

func _spawn_popup(text: String, pos: Vector2, color: Color) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "ttl": 0.9})

func _spawn_blast(pos: Vector2, max_radius: float) -> void:
	_blasts.append({"pos": pos, "radius": 16.0, "max_radius": max_radius, "ttl": 0.4})

func _trigger_shake(duration: float, intensity: float) -> void:
	_shake_time = maxf(_shake_time, duration)
	_shake_intensity = maxf(_shake_intensity, intensity)

func _update_fx(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		if camera != null:
			if _shake_time <= 0.0:
				camera.offset = Vector2.ZERO
				_shake_intensity = 0.0
			else:
				camera.offset = Vector2(
					randf_range(-_shake_intensity, _shake_intensity),
					randf_range(-_shake_intensity, _shake_intensity)
				)
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(0, -34.0 * delta)
		p["ttl"] = float(p["ttl"]) - delta
		if float(p["ttl"]) <= 0.0:
			_popups.remove_at(i)
	for i in range(_blasts.size() - 1, -1, -1):
		var b: Dictionary = _blasts[i]
		b["ttl"] = float(b["ttl"]) - delta
		var progress := 1.0 - clampf(float(b["ttl"]) / 0.4, 0.0, 1.0)
		b["radius"] = lerpf(16.0, float(b["max_radius"]), progress)
		if float(b["ttl"]) <= 0.0:
			_blasts.remove_at(i)

func _on_draw_layer() -> void:
	# Multi-layered braided mining cable + metallic winch pulley
	draw_layer.draw_line(PIVOT + Vector2(1.5, 2.0), claw_area.position + Vector2(1.5, 2.0), Color(0.08, 0.04, 0.02, 0.45), 5.0, true)
	draw_layer.draw_line(PIVOT, claw_area.position, Color(0.24, 0.14, 0.07, 1.0), 4.5, true)
	draw_layer.draw_line(PIVOT, claw_area.position, Color(0.68, 0.50, 0.28, 1.0), 2.0, true)
	draw_layer.draw_circle(PIVOT, 6.5, Color(0.18, 0.11, 0.06, 1.0))
	draw_layer.draw_circle(PIVOT, 4.5, Color(0.74, 0.56, 0.24, 1.0))
	draw_layer.draw_circle(PIVOT, 2.0, Color(0.24, 0.16, 0.10, 1.0))

	for b in _blasts:
		var alpha := clampf(float(b["ttl"]) / 0.4, 0.0, 1.0)
		draw_layer.draw_circle(b["pos"], float(b["radius"]), Color(1.0, 0.52, 0.14, alpha * 0.45))
		draw_layer.draw_arc(b["pos"], float(b["radius"]), 0.0, TAU, 32, Color(1.0, 0.9, 0.4, alpha), 3.0)

	var font := ThemeDB.fallback_font
	for p in _popups:
		var alpha := clampf(float(p["ttl"]) / 0.9, 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		var txt := str(p["text"])
		var pos: Vector2 = p["pos"]
		draw_layer.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, 5, Color(0.10, 0.05, 0.01, alpha))
		draw_layer.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, col)

func _count_valuable_items() -> int:
	var n := 0
	for c in items_root.get_children():
		if is_instance_valid(c) and not c.collected and c.item_type != "stone" and c.item_type != "tnt":
			n += 1
	return n

func _count_all_items() -> int:
	var n := 0
	for c in items_root.get_children():
		if is_instance_valid(c) and not c.collected:
			n += 1
	return n

func _sync_ui() -> void:
	money_label.text = "Money: $%d / Goal: $%d" % [money, goal]
	level_label.text = "Level %d / %d" % [level, LEVELS.size()]
	time_label.text = "Time: %02ds" % int(ceil(time_left))
	dynamite_btn.text = "Dynamite x%d" % dynamite
	dynamite_btn.disabled = (phase != "playing" or dynamite <= 0 or claw_state != "retracting" or _grabbed_item == null)
	strength_badge.visible = strength_active

	title_panel.visible = (phase == "title")
	shop_panel.visible = (phase == "shop")
	end_panel.visible = (phase == "victory" or phase == "game_over")

	if phase == "shop":
		shop_money_label.text = "Your Gold: $%d" % money
		buy_strength_btn.disabled = strength_active or money < SHOP_STRENGTH_PRICE
		buy_strength_btn.text = "Owned" if strength_active else "Buy $%d" % SHOP_STRENGTH_PRICE
		buy_dynamite_btn.disabled = money < SHOP_DYNAMITE_PRICE
		buy_dynamite_btn.text = "Buy $%d (x%d)" % [SHOP_DYNAMITE_PRICE, dynamite]

	if phase == "victory":
		end_title.text = "MINE CLEARED — VICTORY!"
		end_summary.text = "Final Gold: $%d (Goal: $%d)" % [money, goal]
	elif phase == "game_over":
		end_title.text = "TIME UP — GAME OVER"
		end_summary.text = "Level %d: $%d / $%d Goal" % [level, money, goal]

func get_aim_angle_to(item_id: String) -> float:
	var target := items_root.get_node_or_null(item_id)
	if target == null:
		return 999.0
	var d: Vector2 = target.position - PIVOT
	return rad_to_deg(atan2(d.x, d.y))

func get_harness_state() -> Dictionary:
	return {
		"phase": phase,
		"level": level,
		"money": money,
		"goal": goal,
		"time_left": snapped(time_left, 0.1),
		"claw_state": claw_state,
		"claw_angle_deg": snapped(claw_angle_deg, 0.1),
		"claw_length": snapped(claw_length, 0.1),
		"grabbed_type": _grabbed_item.item_type if (_grabbed_item != null and is_instance_valid(_grabbed_item)) else "",
		"dynamite": dynamite,
		"strength_active": strength_active,
		"tnt_explosions": tnt_explosions,
		"dynamite_uses": dynamite_uses,
		"items_remaining": _count_all_items(),
		"run_count": run_count,
	}
