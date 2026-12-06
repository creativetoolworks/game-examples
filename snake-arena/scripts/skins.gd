extends RefCounted
class_name SnakeSkins

## Continuous ribbon-body character renderer + 6 high-craft original skins
## with custom head crests, cheeks, chomping mouth, blinking/fierce gaze-tracking eyes,
## continuous specular spine highlight, and Team Battle trims (zero beaded-circle seams!).

const TEAM_COLORS := [
	{"id": 0, "name": "Red Squad", "cn": "红队", "shape": "▲", "primary": Color(0.96, 0.26, 0.30, 1.0), "secondary": Color(0.76, 0.14, 0.20, 1.0), "glow": Color(1.0, 0.48, 0.50, 1.0)},
	{"id": 1, "name": "Blue Squad", "cn": "蓝队", "shape": "●", "primary": Color(0.18, 0.60, 0.98, 1.0), "secondary": Color(0.10, 0.36, 0.78, 1.0), "glow": Color(0.42, 0.82, 1.0, 1.0)},
	{"id": 2, "name": "Gold Squad", "cn": "黄队", "shape": "◆", "primary": Color(0.98, 0.76, 0.14, 1.0), "secondary": Color(0.80, 0.52, 0.06, 1.0), "glow": Color(1.0, 0.90, 0.40, 1.0)},
]

const CATALOG := [
	{
		"id": "emerald_dragon",
		"name": "翡翠青龙",
		"en": "Emerald Dragon",
		"price": 0,
		"crest": "dragon_horns",
		"pattern": "banded",
		"colors": [Color(0.14, 0.84, 0.52), Color(0.08, 0.68, 0.42), Color(0.26, 0.92, 0.60), Color(0.96, 0.80, 0.24)],
		"belly": Color(0.76, 1.0, 0.86),
		"rim": Color(0.05, 0.26, 0.16),
		"glow": Color(0.22, 0.96, 0.64),
		"cheek": Color(1.0, 0.52, 0.56, 0.48),
		"eye_iris": Color(0.98, 0.72, 0.14),
	},
	{
		"id": "magma_viper",
		"name": "熔岩火蛇",
		"en": "Magma Viper",
		"price": 120,
		"crest": "flame_fins",
		"pattern": "pulse",
		"colors": [Color(0.96, 0.32, 0.14), Color(0.78, 0.14, 0.12), Color(1.0, 0.58, 0.16), Color(0.36, 0.10, 0.12)],
		"belly": Color(1.0, 0.84, 0.35),
		"rim": Color(0.24, 0.04, 0.04),
		"glow": Color(1.0, 0.46, 0.14),
		"cheek": Color(1.0, 0.82, 0.24, 0.45),
		"eye_iris": Color(1.0, 0.88, 0.20),
	},
	{
		"id": "neon_cyber",
		"name": "霓虹赛博",
		"en": "Neon Cyber",
		"price": 240,
		"crest": "cyber_visor",
		"pattern": "chevron",
		"colors": [Color(0.14, 0.82, 1.0), Color(0.56, 0.24, 0.98), Color(0.98, 0.26, 0.72), Color(0.14, 0.48, 0.96)],
		"belly": Color(0.78, 0.96, 1.0),
		"rim": Color(0.08, 0.08, 0.26),
		"glow": Color(0.26, 0.92, 1.0),
		"cheek": Color(0.98, 0.32, 0.84, 0.45),
		"eye_iris": Color(0.98, 0.24, 0.78),
	},
	{
		"id": "candy_rainbow",
		"name": "糖果彩虹",
		"en": "Candy Rainbow",
		"price": 360,
		"crest": "star_antennae",
		"pattern": "rainbow",
		"colors": [Color(1.0, 0.42, 0.56), Color(1.0, 0.70, 0.26), Color(0.98, 0.90, 0.30), Color(0.34, 0.90, 0.60), Color(0.34, 0.72, 1.0), Color(0.76, 0.46, 1.0)],
		"belly": Color(1.0, 0.96, 0.98),
		"rim": Color(0.30, 0.12, 0.26),
		"glow": Color(1.0, 0.62, 0.88),
		"cheek": Color(1.0, 0.45, 0.62, 0.52),
		"eye_iris": Color(0.22, 0.16, 0.34),
	},
	{
		"id": "shadow_gold",
		"name": "暗影金蛇",
		"en": "Shadow Gold",
		"price": 520,
		"crest": "royal_crown",
		"pattern": "banded",
		"colors": [Color(0.18, 0.18, 0.25), Color(0.98, 0.80, 0.22), Color(0.13, 0.14, 0.20), Color(0.86, 0.64, 0.14)],
		"belly": Color(1.0, 0.92, 0.56),
		"rim": Color(0.05, 0.05, 0.09),
		"glow": Color(1.0, 0.84, 0.26),
		"cheek": Color(1.0, 0.78, 0.22, 0.42),
		"eye_iris": Color(0.98, 0.28, 0.22),
	},
	{
		"id": "starlight_mecha",
		"name": "星际机甲",
		"en": "Starlight Mecha",
		"price": 700,
		"crest": "mecha_plates",
		"pattern": "chevron",
		"colors": [Color(0.84, 0.90, 0.96), Color(0.46, 0.58, 0.74), Color(0.16, 0.88, 0.94), Color(0.66, 0.76, 0.88)],
		"belly": Color(0.96, 0.99, 1.0),
		"rim": Color(0.12, 0.18, 0.28),
		"glow": Color(0.26, 0.94, 1.0),
		"cheek": Color(0.22, 0.88, 1.0, 0.42),
		"eye_iris": Color(0.12, 0.92, 0.98),
	},
]

static func get_skin(skin_id: String) -> Dictionary:
	for s in CATALOG:
		if s["id"] == skin_id:
			return s
	return CATALOG[0]

static func get_team(team_id: int) -> Dictionary:
	if team_id >= 0 and team_id < TEAM_COLORS.size():
		return TEAM_COLORS[team_id]
	return TEAM_COLORS[0]

static func segment_color(skin: Dictionary, seg_idx: int, team_id: int = -1, boosting: bool = false, anim_time: float = 0.0) -> Color:
	var c: Color
	if team_id >= 0:
		var tm := get_team(team_id)
		var base_c: Color = tm["primary"] if ((seg_idx / 2) % 2 == 0) else tm["secondary"]
		c = base_c.lerp(skin["colors"][seg_idx % skin["colors"].size()], 0.22)
	else:
		var cols: Array = skin["colors"]
		var pat: String = str(skin["pattern"])
		if pat == "rainbow":
			c = cols[(seg_idx / 2) % cols.size()]
		elif pat == "pulse":
			var w := 0.5 + 0.5 * sin(float(seg_idx) * 0.55 - anim_time * 5.2)
			c = (cols[(seg_idx / 2) % cols.size()] as Color).lerp(cols[2], w * 0.36)
		else:
			c = cols[(seg_idx / 3) % cols.size()]
	if boosting:
		var pulse := 0.35 + 0.35 * sin(anim_time * 18.0 - float(seg_idx) * 0.65)
		c = c.lerp(Color(1.0, 0.98, 0.90), pulse * 0.45)
	return c

static func _draw_safe_trapezoid(canvas: CanvasItem, a: Vector2, b: Vector2, r_a: float, r_b: float, col: Color) -> void:
	var d := b - a
	var len_sq := d.length_squared()
	if len_sq < 0.04 or r_a <= 0.1 or r_b <= 0.1:
		return
	var seg_n := Vector2(-d.y, d.x) / sqrt(len_sq)
	# Strictly convex, non-self-intersecting trapezoid with guaranteed positive area
	var q := PackedVector2Array([
		a + seg_n * r_a,
		a - seg_n * r_a,
		b - seg_n * r_b,
		b + seg_n * r_b,
	])
	canvas.draw_colored_polygon(q, col)

static func draw_continuous_snake(
	canvas: CanvasItem,
	segs: PackedVector2Array,
	heading: float,
	look_dir: Vector2,
	radius: float,
	skin: Dictionary,
	team_id: int,
	boosting: bool,
	anim_time: float,
	alpha_mult: float = 1.0,
	chomp_t: float = 0.0,
	blinking: bool = false,
	cull_rect: Rect2 = Rect2()
) -> void:
	var n := segs.size()
	if n < 2:
		return

	var glow_c: Color = get_team(team_id)["glow"] if team_id >= 0 else skin["glow"]
	var rim_c: Color = skin["rim"]
	rim_c.a = alpha_mult
	var do_cull := cull_rect.size.x > 1.0 and cull_rect.size.y > 1.0

	# Precompute tapered radii along spine
	var radii := PackedFloat32Array()
	radii.resize(n)
	var denom := float(maxi(1, n - 1))
	var tail_start := maxi(1, int(floor(float(n) * 0.72)))
	for i in range(n):
		var t := float(i) / denom
		var taper := 1.0 - maxf(0.0, (t - 0.72) / 0.28) * 0.56
		radii[i] = radius * taper

	# Pass 1: Continuous soft grounded shadow ribbon (single fast polyline!)
	var shadow_off := Vector2(3.5, 5.5)
	var sh_col := Color(0.02, 0.03, 0.06, 0.20 * alpha_mult)
	var sh_pts := PackedVector2Array()
	sh_pts.resize(n)
	for i in range(n):
		sh_pts[i] = segs[i] + shadow_off
	canvas.draw_polyline(sh_pts, sh_col, radius * 1.85, false)
	if not do_cull or cull_rect.has_point(segs[0]):
		canvas.draw_circle(sh_pts[0], radii[0] * 1.04, sh_col)

	# Pass 2: Boost speed aura ribbon (single fast polyline!)
	if boosting:
		var aura_col := Color(glow_c.r, glow_c.g, glow_c.b, 0.22 * alpha_mult)
		canvas.draw_polyline(segs, aura_col, radius * 2.85, false)

	# Pass 3: Continuous crisp dark outer outline silhouette (polyline for main body + tapered tail)
	var rim_pad := 2.0
	if tail_start >= 1:
		var main_body := segs.slice(0, mini(n, tail_start + 1))
		if main_body.size() >= 2:
			canvas.draw_polyline(main_body, rim_c, (radius + rim_pad) * 2.0, false)
	for i in range(tail_start, n - 1):
		if do_cull and not cull_rect.has_point(segs[i]) and not cull_rect.has_point(segs[i + 1]):
			continue
		_draw_safe_trapezoid(canvas, segs[i], segs[i + 1], radii[i] + rim_pad, radii[i + 1] + rim_pad, rim_c)
	# Smooth bend elbows only where visible and turning sharply
	for i in range(1, n - 1):
		if do_cull and not cull_rect.has_point(segs[i]):
			continue
		var d0 := segs[i - 1] - segs[i]
		var d1 := segs[i] - segs[i + 1]
		if d0.length_squared() > 0.04 and d1.length_squared() > 0.04:
			if d0.normalized().dot(d1.normalized()) < 0.985 or i >= tail_start:
				canvas.draw_circle(segs[i], radii[i] + rim_pad, rim_c)
	if not do_cull or cull_rect.has_point(segs[0]):
		canvas.draw_circle(segs[0], radii[0] * 1.08 + rim_pad, rim_c)
	if not do_cull or cull_rect.has_point(segs[n - 1]):
		canvas.draw_circle(segs[n - 1], radii[n - 1] + rim_pad, rim_c)

	# Pass 4: Continuous seamless patterned body ribbon (tail -> head, culled to visible segments!)
	var tail_col := segment_color(skin, n - 1, team_id, boosting, anim_time)
	tail_col.a = alpha_mult
	if not do_cull or cull_rect.has_point(segs[n - 1]):
		canvas.draw_circle(segs[n - 1], radii[n - 1], tail_col)
	for i in range(n - 2, -1, -1):
		if do_cull and not cull_rect.has_point(segs[i]) and not cull_rect.has_point(segs[i + 1]):
			continue
		var col := segment_color(skin, i, team_id, boosting, anim_time)
		col.a = alpha_mult
		_draw_safe_trapezoid(canvas, segs[i], segs[i + 1], radii[i], radii[i + 1], col)
		if i > 0:
			var d0 := segs[i - 1] - segs[i]
			var d1 := segs[i] - segs[i + 1]
			if d0.length_squared() > 0.04 and d1.length_squared() > 0.04 and d0.normalized().dot(d1.normalized()) < 0.992:
				canvas.draw_circle(segs[i], radii[i], col)

	# Pass 5: Continuous glossy specular spine highlight running smoothly down the back
	var hi_pts := PackedVector2Array()
	hi_pts.resize(n)
	for i in range(n):
		hi_pts[i] = segs[i] + Vector2(-radii[i] * 0.22, -radii[i] * 0.28)
	canvas.draw_polyline(hi_pts, Color(1.0, 1.0, 1.0, 0.26 * alpha_mult), maxf(2.2, radius * 0.26), false)

	# Pass 6: Sculpted expressive character head (only if head is visible!)
	var head := segs[0]
	if do_cull and not cull_rect.has_point(head):
		return
	var head_r := radius * 1.08
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-fwd.y, fwd.x)
	var head_col := segment_color(skin, 0, team_id, boosting, anim_time)
	head_col.a = alpha_mult
	canvas.draw_circle(head, head_r, head_col)
	canvas.draw_circle(head + Vector2(-head_r * 0.24, -head_r * 0.28), head_r * 0.34, Color(1.0, 1.0, 1.0, 0.26 * alpha_mult))

	# Cute opening mouth animation when eating food!
	if chomp_t > 0.01:
		var mouth_open := clampf(sin(chomp_t * PI), 0.0, 1.0)
		var mouth_pos := head + fwd * (head_r * 0.72)
		var mouth_r := head_r * (0.28 + 0.26 * mouth_open)
		canvas.draw_circle(mouth_pos, mouth_r + 1.2, rim_c)
		canvas.draw_circle(mouth_pos, mouth_r, Color(0.86, 0.22, 0.30, alpha_mult))
		canvas.draw_circle(mouth_pos - fwd * (mouth_r * 0.25), mouth_r * 0.52, Color(1.0, 0.56, 0.62, alpha_mult))

	# Cute rosy cheeks
	var cheek_c: Color = skin["cheek"]
	cheek_c.a *= alpha_mult
	for side: float in [-1.0, 1.0]:
		var cp := head + fwd * (head_r * 0.14) + right * (side * head_r * 0.72)
		canvas.draw_circle(cp, head_r * 0.22, cheek_c)

	draw_head_crest(canvas, head, heading, head_r, skin, team_id)
	draw_eyes(canvas, head, heading, look_dir, head_r, skin, boosting, blinking)

static func draw_head_crest(canvas: CanvasItem, pos: Vector2, heading: float, radius: float, skin: Dictionary, team_id: int = -1) -> void:
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-fwd.y, fwd.x)
	var crest: String = str(skin["crest"])
	var glow_c: Color = get_team(team_id)["glow"] if team_id >= 0 else skin["glow"]
	var rim_c: Color = skin["rim"]

	match crest:
		"dragon_horns":
			for side: float in [-1.0, 1.0]:
				var base_p: Vector2 = pos - fwd * (radius * 0.2) + right * (side * radius * 0.55)
				var mid_p: Vector2 = pos - fwd * (radius * 0.95) + right * (side * radius * 1.15)
				var tip_p: Vector2 = pos - fwd * (radius * 1.45) + right * (side * radius * 0.85)
				canvas.draw_polyline(PackedVector2Array([base_p, mid_p, tip_p]), rim_c, maxf(3.0, radius * 0.32), true)
				canvas.draw_polyline(PackedVector2Array([base_p, mid_p, tip_p]), Color(0.98, 0.84, 0.30), maxf(1.8, radius * 0.18), true)
		"flame_fins":
			for side: float in [-1.0, 1.0]:
				var pts := PackedVector2Array([
					pos + fwd * (radius * 0.15) + right * (side * radius * 0.7),
					pos - fwd * (radius * 0.75) + right * (side * radius * 1.35),
					pos - fwd * (radius * 0.95) + right * (side * radius * 0.45),
				])
				canvas.draw_colored_polygon(pts, Color(1.0, 0.62, 0.14, 0.95))
				canvas.draw_polyline(pts, rim_c, 1.8, true)
		"cyber_visor":
			var p1 := pos + fwd * (radius * 0.55) - right * (radius * 0.78)
			var p2 := pos + fwd * (radius * 0.82)
			var p3 := pos + fwd * (radius * 0.55) + right * (radius * 0.78)
			canvas.draw_polyline(PackedVector2Array([p1, p2, p3]), rim_c, maxf(3.5, radius * 0.30), true)
			canvas.draw_polyline(PackedVector2Array([p1, p2, p3]), glow_c, maxf(2.0, radius * 0.16), true)
		"star_antennae":
			for side: float in [-1.0, 1.0]:
				var b: Vector2 = pos + fwd * (radius * 0.25) + right * (side * radius * 0.45)
				var t: Vector2 = pos + fwd * (radius * 1.15) + right * (side * radius * 0.82)
				canvas.draw_line(b, t, Color(1.0, 0.95, 0.98), maxf(1.6, radius * 0.12), true)
				canvas.draw_circle(t, radius * 0.26, Color(1.0, 0.92, 0.34))
				canvas.draw_circle(t, radius * 0.13, Color(1.0, 1.0, 1.0))
		"royal_crown":
			var c_base := pos - fwd * (radius * 0.35)
			var pts := PackedVector2Array([
				c_base - right * (radius * 0.65),
				c_base - right * (radius * 0.78) - fwd * (radius * 0.72),
				c_base - right * (radius * 0.25) - fwd * (radius * 0.35),
				c_base - fwd * (radius * 0.92),
				c_base + right * (radius * 0.25) - fwd * (radius * 0.35),
				c_base + right * (radius * 0.78) - fwd * (radius * 0.72),
				c_base + right * (radius * 0.65),
			])
			canvas.draw_colored_polygon(pts, Color(1.0, 0.84, 0.22))
			canvas.draw_polyline(pts, rim_c, 1.8, true)
		"mecha_plates":
			for side: float in [-1.0, 1.0]:
				var pts := PackedVector2Array([
					pos + fwd * (radius * 0.35) + right * (side * radius * 0.62),
					pos - fwd * (radius * 0.25) + right * (side * radius * 1.18),
					pos - fwd * (radius * 0.85) + right * (side * radius * 0.88),
					pos - fwd * (radius * 0.45) + right * (side * radius * 0.45),
				])
				canvas.draw_colored_polygon(pts, Color(0.74, 0.84, 0.94))
				canvas.draw_polyline(pts, glow_c, 1.8, true)

static func draw_eyes(canvas: CanvasItem, pos: Vector2, heading: float, look_dir: Vector2, radius: float, skin: Dictionary, boosting: bool, blinking: bool = false) -> void:
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-fwd.y, fwd.x)
	var eye_r := radius * 0.38 # Classic 4399 big expressive Q-cute eyes!
	var pupil_r := eye_r * (0.58 if boosting else 0.50)
	var gaze := look_dir.normalized() if look_dir.length_squared() > 0.01 else fwd
	var iris_c: Color = skin["eye_iris"]

	for side: float in [-1.0, 1.0]:
		var eye_pos: Vector2 = pos + fwd * (radius * 0.36) + right * (side * radius * 0.48)
		if blinking:
			# Cute curved closed eyelid blink
			var p_a := eye_pos - right * (eye_r * 0.75)
			var p_m := eye_pos + fwd * (eye_r * 0.35)
			var p_b := eye_pos + right * (eye_r * 0.75)
			canvas.draw_polyline(PackedVector2Array([p_a, p_m, p_b]), skin["rim"], maxf(2.4, eye_r * 0.35), true)
			continue
		canvas.draw_circle(eye_pos, eye_r + 1.4, skin["rim"])
		canvas.draw_circle(eye_pos, eye_r, Color(0.99, 0.99, 1.0))
		var pupil_pos: Vector2 = eye_pos + gaze * (eye_r * 0.32)
		canvas.draw_circle(pupil_pos, pupil_r * 1.15, iris_c)
		canvas.draw_circle(pupil_pos, pupil_r * 0.72, Color(0.05, 0.06, 0.10))
		canvas.draw_circle(pupil_pos - Vector2(eye_r * 0.18, eye_r * 0.22), pupil_r * 0.34, Color(1.0, 1.0, 1.0, 0.96))
		# Determined angry-cute brow line when boosting!
		if boosting:
			var brow_in := eye_pos + fwd * (eye_r * 0.78) - right * (side * eye_r * 0.72)
			var brow_out := eye_pos + fwd * (eye_r * 0.25) + right * (side * eye_r * 0.85)
			canvas.draw_line(brow_in, brow_out, skin["rim"], maxf(2.2, eye_r * 0.32), true)

static func draw_mvp_crown(canvas: CanvasItem, head_pos: Vector2, radius: float, anim_time: float) -> void:
	var bob := sin(anim_time * 4.5) * 3.0
	var c := head_pos + Vector2(0.0, -(radius + 16.0) + bob)
	var s := clampf(radius * 0.075, 0.90, 1.60)
	var pts := PackedVector2Array([
		c + Vector2(-12.0, 6.0) * s,
		c + Vector2(-14.0, -7.0) * s,
		c + Vector2(-5.0, -1.0) * s,
		c + Vector2(0.0, -12.0) * s,
		c + Vector2(5.0, -1.0) * s,
		c + Vector2(14.0, -7.0) * s,
		c + Vector2(12.0, 6.0) * s,
	])
	canvas.draw_colored_polygon(pts, Color(1.0, 0.84, 0.18, 0.98))
	canvas.draw_polyline(pts, Color(0.32, 0.18, 0.02, 1.0), 2.0, true)
	canvas.draw_circle(c + Vector2(0.0, -2.0) * s, 2.6 * s, Color(1.0, 0.25, 0.32))

static func draw_snake_preview(canvas: CanvasItem, rect: Rect2, skin_id: String, anim_time: float) -> void:
	var skin := get_skin(skin_id)
	var count := 30
	var center := rect.get_center()
	var span_x := rect.size.x * 0.68
	var pts := PackedVector2Array()
	pts.resize(count)
	for i in range(count):
		var t := float(i) / float(count - 1)
		var x := center.x + span_x * (0.42 - t * 0.86)
		var y := center.y + sin(anim_time * 3.8 - t * 4.8) * (rect.size.y * 0.17)
		pts[i] = Vector2(x, y)

	var base_r := minf(rect.size.y * 0.19, 19.5)
	var head_dir := (pts[0] - pts[1]).normalized()
	var heading := atan2(head_dir.y, head_dir.x)
	var blinking := fmod(anim_time, 3.4) > 3.26
	draw_continuous_snake(canvas, pts, heading, head_dir, base_r, skin, -1, false, anim_time, 1.0, 0.0, blinking)
