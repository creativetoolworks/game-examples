extends Node2D
class_name SnakeArenaView

## High-speed batched character renderer for Snake Arena Classic.
## Uses continuous ribbon snakes (zero beaded seams!), chomping/blinking expressions,
## expanding eat-ripple rings, boost tail sparkles, theme-aware typography, and
## exact rectangular/circular + tapered-capsule collision debug overlays.

const UI_FONT: Font = preload("res://assets/fonts/ui_font.ttf")

var sim: SnakeArenaSim
var theme_mode: String = "light"
var popups: Array[Dictionary] = [] # {text, pos, color, ttl, max_ttl}
var rings: Array[Dictionary] = []  # {pos, color, radius, max_radius, ttl, max_ttl}
var _anim_time := 0.0

func add_popup(text: String, world_pos: Vector2, color: Color) -> void:
	popups.append({
		"text": text,
		"pos": world_pos,
		"color": color,
		"ttl": 0.95,
		"max_ttl": 0.95,
	})

func add_ring(world_pos: Vector2, color: Color, max_r: float = 34.0) -> void:
	if rings.size() > 28:
		rings.pop_front()
	rings.append({
		"pos": world_pos,
		"color": color,
		"radius": 6.0,
		"max_radius": max_r,
		"ttl": 0.28,
		"max_ttl": 0.28,
	})

func clear_fx() -> void:
	popups.clear()
	rings.clear()

func update_visuals(delta: float) -> void:
	_anim_time += delta
	for i in range(popups.size() - 1, -1, -1):
		var p := popups[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -44.0 * delta)
		p["ttl"] = float(p["ttl"]) - delta
		if float(p["ttl"]) <= 0.0:
			popups.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		var rg := rings[i]
		rg["ttl"] = float(rg["ttl"]) - delta
		var prog := 1.0 - clampf(float(rg["ttl"]) / float(rg["max_ttl"]), 0.0, 1.0)
		rg["radius"] = lerpf(6.0, float(rg["max_radius"]), prog)
		if float(rg["ttl"]) <= 0.0:
			rings.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if sim == null:
		return

	var cam := get_viewport().get_camera_2d()
	var view_rect := Rect2(Vector2.ZERO, Vector2(SnakeArenaSim.WORLD_SIZE, SnakeArenaSim.WORLD_SIZE))
	if cam != null:
		var vp_size := get_viewport_rect().size / cam.zoom
		view_rect = Rect2(cam.get_screen_center_position() - vp_size * 0.5 - Vector2(140, 140), vp_size + Vector2(280, 280))

	_draw_foods(view_rect)
	_draw_rings(view_rect)
	_draw_snakes(view_rect)
	_draw_popups()

	if get_tree().debug_collisions_hint:
		_draw_collision_overlay(view_rect)

func _draw_foods(view_rect: Rect2) -> void:
	var font: Font = UI_FONT if UI_FONT != null else ThemeDB.fallback_font
	var is_light := (theme_mode == "light")
	for f in sim.foods:
		var pos: Vector2 = f["pos"]
		if not view_rect.has_point(pos):
			continue
		var kind := str(f["kind"])
		var r := float(f["radius"])
		var col: Color = f["color"]
		var pulse := 1.0 + 0.14 * sin(_anim_time * 4.5 + float(f["phase"]))

		if kind == "powerup":
			var pt := str(f.get("power_type", "magnet"))
			var ring_r := r * 1.48 * pulse
			draw_circle(pos, ring_r, Color(col.r, col.g, col.b, 0.22))
			draw_arc(pos, ring_r, _anim_time * 2.4, _anim_time * 2.4 + TAU * 0.72, 24, col, 3.0, true)
			draw_circle(pos, r, Color(1.0, 1.0, 1.0, 0.96) if is_light else Color(0.08, 0.11, 0.18, 0.94))
			draw_arc(pos, r, 0.0, TAU, 24, col, 2.8, true)
			var tag := SnakeI18n.t("pu_tag_magnet") if pt == "magnet" else (SnakeI18n.t("pu_tag_double") if pt == "double" else SnakeI18n.t("pu_tag_shield"))
			draw_string(font, pos + Vector2(-9.0, 5.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 18, 13, col)
		elif kind == "corpse":
			draw_circle(pos + Vector2(1.5, 2.5), r * pulse, Color(0.0, 0.0, 0.0, 0.14 if is_light else 0.0))
			draw_circle(pos, r * 1.60 * pulse, Color(col.r, col.g, col.b, 0.26))
			draw_circle(pos, r * pulse, col)
			draw_circle(pos, r * 0.46 * pulse, Color(1.0, 0.99, 0.94, 0.95))
		elif kind == "boost_crumb":
			var s := r * pulse
			var pts := PackedVector2Array([
				pos + Vector2(0, -s), pos + Vector2(s, 0),
				pos + Vector2(0, s), pos + Vector2(-s, 0),
			])
			draw_circle(pos, s * 1.4, Color(col.r, col.g, col.b, 0.22))
			draw_colored_polygon(pts, col)
			draw_circle(pos, s * 0.34, Color(1.0, 1.0, 1.0, 0.9))
		else:
			if is_light:
				draw_circle(pos + Vector2(1.0, 1.8), r * pulse, Color(0.0, 0.0, 0.0, 0.10))
			draw_circle(pos, r * 1.50 * pulse, Color(col.r, col.g, col.b, 0.22))
			draw_circle(pos, r * pulse, col)
			draw_circle(pos - Vector2(r * 0.26, r * 0.26), r * 0.35, Color(1.0, 1.0, 1.0, 0.85))

func _draw_rings(view_rect: Rect2) -> void:
	for rg in rings:
		var pos: Vector2 = rg["pos"]
		if not view_rect.has_point(pos):
			continue
		var alpha := clampf(float(rg["ttl"]) / float(rg["max_ttl"]), 0.0, 1.0)
		var col: Color = rg["color"]
		col.a = alpha * 0.72
		draw_arc(pos, float(rg["radius"]), 0.0, TAU, 22, col, 2.4, true)

func _draw_snakes(view_rect: Rect2) -> void:
	var leader_id := sim.get_leader_snake_id()
	var font: Font = UI_FONT if UI_FONT != null else ThemeDB.fallback_font
	var is_light := (theme_mode == "light")

	var order: Array[Dictionary] = []
	for s in sim.snakes:
		if s["alive"] and not s["is_player"]:
			order.append(s)
	for s in sim.snakes:
		if s["alive"] and s["is_player"]:
			order.append(s)

	for s in order:
		var segs: PackedVector2Array = s["segments"]
		if segs.size() < 2:
			continue
		# Quick bounding cull
		var any_vis := false
		for i in range(0, segs.size(), 4):
			if view_rect.has_point(segs[i]):
				any_vis = true
				break
		if not any_vis and not view_rect.has_point(segs[segs.size() - 1]):
			continue

		var r := float(s["radius"])
		var skin := SnakeSkins.get_skin(str(s["skin_id"]))
		var team_id := int(s["team_id"])
		var boosting := bool(s["boosting"])
		var spawn_shield := float(s["spawn_shield"]) > 0.0
		var buff_shield := float(s["buff_shield"]) > 0.0
		var buff_magnet := float(s["buff_magnet"]) > 0.0
		var chomp_t := clampf(float(s.get("chomp_timer", 0.0)) / 0.22, 0.0, 1.0)
		var blinking := bool(s.get("blinking", false))

		var alpha_mult := 1.0
		if spawn_shield:
			alpha_mult = 0.62 + 0.32 * sin(_anim_time * 18.0)

		var head: Vector2 = s["head"]
		var heading := float(s["heading"])
		var look_dir: Vector2 = s["target_dir"]

		# Magnet field ring (subtle & clean so it never obscures the snake)
		if buff_magnet and view_rect.has_point(head):
			var mr := r + 135.0
			draw_arc(head, mr, _anim_time * 3.0, _anim_time * 3.0 + TAU * 0.62, 32, Color(0.92, 0.26, 0.80, 0.28), 2.2, true)
			draw_circle(head, mr, Color(0.92, 0.26, 0.80, 0.03))

		# Continuous liquid-smooth character snake body + expressive head (frustum-culled!)
		SnakeSkins.draw_continuous_snake(self, segs, heading, look_dir, r, skin, team_id, boosting, _anim_time, alpha_mult, chomp_t, blinking, view_rect)

		# Skin-tailored boost tail jet sparkles
		if boosting and segs.size() >= 3:
			var tail := segs[segs.size() - 1]
			var tail_dir := (segs[segs.size() - 1] - segs[segs.size() - 2]).normalized()
			var glow_c: Color = SnakeSkins.get_team(team_id)["glow"] if team_id >= 0 else skin["glow"]
			for sp_i in range(3):
				var phase_f := fmod(_anim_time * 12.0 + float(sp_i) * 0.33, 1.0)
				var sp_pos := tail + tail_dir * (phase_f * 32.0) + tail_dir.orthogonal() * (sin(_anim_time * 24.0 + float(sp_i) * 2.1) * 7.0)
				draw_circle(sp_pos, (1.0 - phase_f) * 5.2, Color(glow_c.r, glow_c.g, glow_c.b, (1.0 - phase_f) * 0.85))

		if not view_rect.has_point(head):
			continue

		if buff_shield or spawn_shield:
			var shield_col := Color(0.14, 0.84, 0.98, 0.90) if buff_shield else Color(0.98, 0.86, 0.24, 0.72)
			var sr := r * 1.55 + sin(_anim_time * 8.0) * 2.0
			draw_circle(head, sr, Color(shield_col.r, shield_col.g, shield_col.b, 0.14))
			draw_arc(head, sr, 0.0, TAU, 28, shield_col, 2.8, true)

		if int(s["id"]) == leader_id and sim.elapsed > 0.5:
			SnakeSkins.draw_mvp_crown(self, head, r, _anim_time)

		var team_prefix := (str(SnakeSkins.get_team(team_id)["shape"]) + " ") if team_id >= 0 else ""
		var label_txt := "%s%s (%d)" % [team_prefix, str(s["name"]), int(round(float(s["mass"])))]
		var tag_pos := head + Vector2(-64.0, r + 19.0)
		var tag_col: Color
		if bool(s["is_player"]):
			tag_col = Color(0.06, 0.42, 0.22) if is_light else Color(1.0, 0.94, 0.45)
		elif team_id >= 0:
			tag_col = SnakeSkins.get_team(team_id)["secondary"] if is_light else SnakeSkins.get_team(team_id)["glow"]
		else:
			tag_col = Color(0.18, 0.22, 0.30, 0.95) if is_light else Color(0.92, 0.95, 1.0, 0.90)
		var out_col := Color(1.0, 1.0, 1.0, 0.92) if is_light else Color(0.03, 0.04, 0.08, 0.92)
		draw_string_outline(font, tag_pos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, 128, 13, 3, out_col)
		draw_string(font, tag_pos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, 128, 13, tag_col)

func _draw_popups() -> void:
	var font: Font = UI_FONT if UI_FONT != null else ThemeDB.fallback_font
	for p in popups:
		var alpha := clampf(float(p["ttl"]) / float(p["max_ttl"]), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		var txt := str(p["text"])
		var pos: Vector2 = p["pos"]
		draw_string_outline(font, pos - Vector2(70.0, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, 5, Color(0.04, 0.05, 0.10, alpha))
		draw_string(font, pos - Vector2(70.0, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, col)

func _draw_collision_overlay(view_rect: Rect2) -> void:
	if sim.is_rect_arena():
		var h := SnakeArenaSim.RECT_HALF_EXTENT
		draw_rect(Rect2(SnakeArenaSim.ARENA_CENTER.x - h, SnakeArenaSim.ARENA_CENTER.y - h, h * 2.0, h * 2.0), Color(1.0, 0.18, 0.2, 0.9), false, 4.0)
	else:
		draw_arc(SnakeArenaSim.ARENA_CENTER, SnakeArenaSim.ARENA_RADIUS, 0.0, TAU, 96, Color(1.0, 0.2, 0.2, 0.9), 4.0)
		draw_arc(SnakeArenaSim.ARENA_CENTER, sim.safe_radius, 0.0, TAU, 96, Color(1.0, 0.65, 0.1, 0.9), 3.0)
	for s in sim.snakes:
		if not s["alive"]:
			continue
		var segs: PackedVector2Array = s["segments"]
		var base_r := float(s["radius"])
		var denom := float(maxi(1, segs.size() - 1))
		var c := Color(0.05, 0.85, 0.35, 0.85) if s["is_player"] else Color(0.15, 0.68, 0.98, 0.72)
		for i in range(0, segs.size(), 2):
			if view_rect.has_point(segs[i]):
				var t := float(i) / denom
				var taper := 1.0 - maxf(0.0, (t - 0.72) / 0.28) * 0.56
				draw_arc(segs[i], base_r * taper * 0.78, 0.0, TAU, 14, c, 2.0)
