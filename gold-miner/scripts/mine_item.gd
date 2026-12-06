extends Area2D

const ShineShader = preload("res://polish/shine_2d.gdshader")

var item_id := ""
var item_type := "gold_small"
var value := 100
var weight := 1.3
var radius := 14.0
var collected := false

var _sprite: Sprite2D
var _shape: CollisionShape2D

func setup(id_name: String, kind: String, pos: Vector2, tex: Texture2D, val: int, wt: float, rad: float) -> void:
	name = id_name
	item_id = id_name
	item_type = kind
	value = val
	weight = wt
	radius = rad
	position = pos

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = tex
	# Sprites are authored at 2x Retina resolution for crisp hand-painted detail
	_sprite.scale = Vector2(0.52, 0.52)

	if kind == "gold_big" or kind == "gold_med" or kind == "gold_small" or kind == "diamond":
		var mat := ShaderMaterial.new()
		mat.shader = ShineShader
		mat.set_shader_parameter("speed", 0.55 if kind == "diamond" else 0.38)
		mat.set_shader_parameter("intensity", 0.85 if kind == "diamond" else 0.55)
		mat.set_shader_parameter("shine_color", Color(0.85, 0.98, 1.0, 1.0) if kind == "diamond" else Color(1.0, 0.96, 0.78, 1.0))
		_sprite.material = mat

	add_child(_sprite)

	_shape = CollisionShape2D.new()
	_shape.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = rad
	_shape.shape = circle
	add_child(_shape)

func disable_collision() -> void:
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _shape != null:
		_shape.set_deferred("disabled", true)
