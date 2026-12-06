extends Node2D
class_name SnakeArenaFloor

## Dual-theme, dual-geometry arena floor renderer:
## - "light": Authentic 4399 classic bright warm cream square grid + crisp red-white danger walls
## - "dark": Sleek obsidian honeycomb hex grid + glowing crimson energy walls
## Supports BOTH rectangular straight-wall classic arena (with 4 real 90-deg trap corners!)
## AND circular Battle Royale shrinking poison-ring arena.

var sim: SnakeArenaSim
var theme_mode: String = "light" # "light" | "dark"
var _light_grid_tex: ImageTexture
var _dark_hex_tex: ImageTexture
var _anim_time := 0.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_light_grid_tex = _bake_light_grid_tile()
	_dark_hex_tex = _bake_dark_hex_tile()

func _bake_light_grid_tile() -> ImageTexture:
	# Authentic 4399 bright warm cream square grid (64x64) with crisp, low-distraction lines
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var fill := Color(0.965, 0.953, 0.918, 1.0)
	var dot := Color(0.895, 0.875, 0.825, 1.0)
	var line := Color(0.905, 0.888, 0.840, 1.0)
	for y in range(sz):
		for x in range(sz):
			var c := fill
			if x == 0 or y == 0:
				c = line
			elif (x <= 2 or x >= sz - 2) and (y <= 2 or y >= sz - 2):
				c = dot
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _bake_dark_hex_tile() -> ImageTexture:
	var tw := 84
	var th := 48
	var img := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	var bg := Color(0.056, 0.080, 0.138, 1.0)
	var inner_hi := Color(0.078, 0.110, 0.184, 1.0)
	var line_c := Color(0.18, 0.34, 0.54, 1.0)
	var centers := [
		Vector2(0.0, 0.0), Vector2(84.0, 0.0),
		Vector2(42.0, 24.0),
		Vector2(0.0, 48.0), Vector2(84.0, 48.0),
		Vector2(42.0, -24.0), Vector2(42.0, 72.0),
	]
	for y in range(th):
		for x in range(tw):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var best_d := 999.0
			for c in centers:
				var rel: Vector2 = (p - (c as Vector2)).abs()
				var hd: float = maxf(rel.y, rel.x * 0.8660254 + rel.y * 0.5)
				if hd < best_d:
					best_d = hd
			var norm := best_d / 24.0
			var col: Color
			if norm > 0.91:
				var t := clampf((norm - 0.91) / 0.09, 0.0, 1.0)
				col = bg.lerp(line_c, t * 0.72)
			else:
				col = inner_hi.lerp(bg, clampf(norm * 0.95, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func update_floor(delta: float) -> void:
	_anim_time += delta
	queue_redraw()

func _draw() -> void:
	var is_light := (theme_mode == "light")
	var pitch_x := 64.0 if is_light else 84.0
	var pitch_y := 64.0 if is_light else 48.0
	var cam := get_viewport().get_camera_2d()
	var tile_rect := Rect2(0.0, 0.0, SnakeArenaSim.WORLD_SIZE, SnakeArenaSim.WORLD_SIZE)
	if cam != null:
		var vp_half := (get_viewport_rect().size / cam.zoom) * 0.5 + Vector2(pitch_x * 2.0, pitch_y * 2.0)
		var cpos := cam.get_screen_center_position()
		var min_x := floorf((cpos.x - vp_half.x) / pitch_x) * pitch_x
		var min_y := floorf((cpos.y - vp_half.y) / pitch_y) * pitch_y
		var max_x := ceilf((cpos.x + vp_half.x) / pitch_x) * pitch_x
		var max_y := ceilf((cpos.y + vp_half.y) / pitch_y) * pitch_y
		tile_rect = Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

	var tex := _light_grid_tex if is_light else _dark_hex_tex
	if tex != null:
		draw_texture_rect(tex, tile_rect, true)
	else:
		draw_rect(tile_rect, Color(0.965, 0.953, 0.918) if is_light else Color(0.056, 0.080, 0.138), true)

	var center := SnakeArenaSim.ARENA_CENTER
	var is_rect := (sim == null or sim.is_rect_arena())

	if is_rect:
		var h := SnakeArenaSim.RECT_HALF_EXTENT
		var arena_r := Rect2(center.x - h, center.y - h, h * 2.0, h * 2.0)
		var out_col := Color(0.86, 0.82, 0.76, 0.92) if is_light else Color(0.025, 0.015, 0.035, 0.86)
		var pad := 900.0
		# Draw 4 clean outer boundary slabs around the rectangular arena (zero overlap, crisp 90-deg corners!)
		draw_rect(Rect2(arena_r.position.x - pad, arena_r.position.y - pad, arena_r.size.x + pad * 2.0, pad), out_col, true)
		draw_rect(Rect2(arena_r.position.x - pad, arena_r.end.y, arena_r.size.x + pad * 2.0, pad), out_col, true)
		draw_rect(Rect2(arena_r.position.x - pad, arena_r.position.y, pad, arena_r.size.y), out_col, true)
		draw_rect(Rect2(arena_r.end.x, arena_r.position.y, pad, arena_r.size.y), out_col, true)

		# Crisp red/coral danger wall with inner soft warning band
		draw_rect(arena_r, Color(0.96, 0.24, 0.28, 0.22), false, 22.0)
		draw_rect(arena_r, Color(0.94, 0.22, 0.28, 0.96), false, 7.0)
		draw_rect(arena_r.grow(-5.0), Color(1.0, 0.78, 0.78, 0.65), false, 2.0)
	else:
		var ar := SnakeArenaSim.ARENA_RADIUS
		var out_col := Color(0.84, 0.80, 0.74, 0.92) if is_light else Color(0.025, 0.015, 0.035, 0.86)
		_draw_annulus(center, ar, ar + 900.0, out_col, 84)

		# Battle Royale shrinking poison zone tint + pulsing crimson ring
		if sim != null and sim.safe_radius < ar - 4.0:
			var sr := maxf(24.0, sim.safe_radius)
			var pulse := 0.72 + 0.28 * sin(_anim_time * 5.0)
			_draw_annulus(center, sr, ar, Color(0.88, 0.12, 0.18, 0.28 if is_light else 0.34), 72)
			draw_arc(center, sr, 0.0, TAU, 84, Color(1.0, 0.24, 0.32, 0.35 * pulse), 16.0, true)
			draw_arc(center, sr, 0.0, TAU, 84, Color(0.96, 0.22, 0.30, 0.96 * pulse), 5.0, true)

		draw_arc(center, ar, 0.0, TAU, 96, Color(0.96, 0.20, 0.28, 0.26), 24.0, true)
		draw_arc(center, ar, 0.0, TAU, 96, Color(0.94, 0.22, 0.30, 0.96), 6.0, true)

func _draw_annulus(center: Vector2, r_inner: float, r_outer: float, col: Color, steps: int) -> void:
	if r_outer <= r_inner + 1.0:
		return
	var step_ang := TAU / float(steps)
	for i in range(steps):
		var a0 := float(i) * step_ang
		var a1 := float(i + 1) * step_ang
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var quad := PackedVector2Array([
			center + d0 * r_inner,
			center + d0 * r_outer,
			center + d1 * r_outer,
			center + d1 * r_inner,
		])
		draw_colored_polygon(quad, col)
