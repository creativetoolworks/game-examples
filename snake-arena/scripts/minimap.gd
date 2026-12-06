extends Control
class_name SnakeMinimap

## Adaptive radar minimap: Square radar for rectangular 4399 classic arenas (showing corners),
## Circular radar for Battle Royale shrinking-zone arena, adapted to both Light and Dark themes.

var sim: SnakeArenaSim
var theme_mode: String = "light"

func _draw() -> void:
	if sim == null:
		return
	var is_light := (theme_mode == "light")
	var is_rect := sim.is_rect_arena()
	var center := size * 0.5
	var rad := minf(size.x, size.y) * 0.45
	var bg_c := Color(0.98, 0.97, 0.94, 0.88) if is_light else Color(0.04, 0.06, 0.11, 0.86)
	var border_c := Color(0.24, 0.56, 0.78, 0.90) if is_light else Color(0.28, 0.56, 0.84, 0.88)
	var grid_c := Color(0.45, 0.52, 0.62, 0.22) if is_light else Color(0.22, 0.36, 0.54, 0.25)

	var extent := SnakeArenaSim.RECT_HALF_EXTENT if is_rect else SnakeArenaSim.ARENA_RADIUS
	var scale_f := rad / extent

	if is_rect:
		var r := Rect2(center - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		draw_rect(r, bg_c, true)
		draw_rect(r, border_c, false, 2.2)
	else:
		draw_circle(center, rad + 3.0, bg_c)
		draw_arc(center, rad + 3.0, 0.0, TAU, 48, border_c, 2.2, true)

	draw_line(center - Vector2(rad, 0), center + Vector2(rad, 0), grid_c, 1.0)
	draw_line(center - Vector2(0, rad), center + Vector2(0, rad), grid_c, 1.0)

	if not is_rect and sim.safe_radius < SnakeArenaSim.ARENA_RADIUS - 5.0:
		var sr := clampf(sim.safe_radius * scale_f, 4.0, rad)
		draw_arc(center, sr, 0.0, TAU, 40, Color(0.96, 0.24, 0.32, 0.94), 2.0, true)

	for f in sim.foods:
		if str(f["kind"]) == "corpse":
			var rel: Vector2 = ((f["pos"] as Vector2) - SnakeArenaSim.ARENA_CENTER) * scale_f
			if is_rect:
				rel.x = clampf(rel.x, -rad + 2.0, rad - 2.0)
				rel.y = clampf(rel.y, -rad + 2.0, rad - 2.0)
			elif rel.length() > rad:
				continue
			draw_circle(center + rel, 2.0, Color(0.96, 0.72, 0.14, 0.78))

	var leader_id := sim.get_leader_snake_id()
	for s in sim.snakes:
		if not s["alive"]:
			continue
		var rel: Vector2 = ((s["head"] as Vector2) - SnakeArenaSim.ARENA_CENTER) * scale_f
		if is_rect:
			rel.x = clampf(rel.x, -rad + 3.0, rad - 3.0)
			rel.y = clampf(rel.y, -rad + 3.0, rad - 3.0)
		elif rel.length() > rad:
			rel = rel.normalized() * rad
		var pt := center + rel
		if s["is_player"]:
			var h := float(s["heading"])
			var fwd := Vector2(cos(h), sin(h))
			var right := Vector2(-fwd.y, fwd.x)
			var tri := PackedVector2Array([
				pt + fwd * 6.8,
				pt - fwd * 4.6 + right * 4.4,
				pt - fwd * 4.6 - right * 4.4,
			])
			draw_colored_polygon(tri, Color(0.10, 0.78, 0.44, 1.0) if is_light else Color(0.32, 1.0, 0.62, 1.0))
			draw_polyline(tri, Color(0.03, 0.10, 0.06, 1.0), 1.4, true)
		else:
			var col := Color(0.92, 0.32, 0.38, 0.88)
			if int(s["team_id"]) >= 0:
				col = SnakeSkins.get_team(int(s["team_id"]))["primary"]
			if int(s["id"]) == leader_id:
				draw_circle(pt, 4.5, Color(0.98, 0.74, 0.10, 1.0))
				draw_arc(pt, 4.5, 0.0, TAU, 16, Color(0.25, 0.14, 0.02, 0.9), 1.2, true)
			else:
				draw_circle(pt, 2.8, col)
