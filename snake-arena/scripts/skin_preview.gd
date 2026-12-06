extends Control
class_name SnakeSkinPreview

## Live animated continuous-ribbon snake preview canvas inside the Skin Workshop.

var skin_id: String = "emerald_dragon"
var theme_mode: String = "light"
var _anim_time := 0.0

func _process(delta: float) -> void:
	if visible:
		_anim_time += delta
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var is_light := (theme_mode == "light")
	if is_light:
		draw_rect(r, Color(0.965, 0.953, 0.918, 0.98), true)
		var g_col := Color(0.90, 0.88, 0.83, 0.72)
		var gx := 32.0
		while gx < size.x:
			draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), g_col, 1.0)
			gx += 32.0
		var gy := 32.0
		while gy < size.y:
			draw_line(Vector2(0.0, gy), Vector2(size.x, gy), g_col, 1.0)
			gy += 32.0
		draw_rect(r, Color(0.24, 0.64, 0.86, 0.75), false, 2.0)
		draw_circle(r.get_center(), minf(size.x, size.y) * 0.44, Color(1.0, 1.0, 1.0, 0.50))
	else:
		draw_rect(r, Color(0.06, 0.09, 0.16, 0.94), true)
		draw_rect(r, Color(0.28, 0.56, 0.88, 0.70), false, 2.0)
		draw_circle(r.get_center(), minf(size.x, size.y) * 0.44, Color(0.18, 0.34, 0.56, 0.22))
	SnakeSkins.draw_snake_preview(self, r, skin_id, _anim_time)
