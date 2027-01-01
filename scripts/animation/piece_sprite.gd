class_name PieceSprite
extends Node2D
## One piece on the board: contact shadow plus shaded sprite. Exposes simple
## properties that animations drive; it makes no gameplay decisions.

const SHADER := preload("res://assets/shaders/piece.gdshader")
const SHADOW := preload("res://assets/sprites/effects/shadow.png")
## Spent pieces cool towards these, so the faction stays readable.
const DRAIN_TINTS: Array[Vector3] = [Vector3(0.74, 0.61, 0.54), Vector3(0.46, 0.47, 0.72)]
## Sprite centre relative to the centre of its square.
const SPRITE_OFFSET := Vector2(0, -9)
const SHADOW_OFFSET := Vector2(0, 12)

var side := Chess.Side.SOL
var type := Chess.Type.PAWN
var square := Chess.NO_SQUARE
## Height above the board in pixels.
var lift := 0.0:
	set(value):
		lift = value
		_arrange()
## Positive squashes (wide and short), negative stretches.
var squash := 0.0:
	set(value):
		squash = value
		_arrange()
## Luna's pieces turn to face their player in tabletop seating.
var upside_down := false:
	set(value):
		upside_down = value
		_arrange()

var _shadow := Sprite2D.new()
var _body := Sprite2D.new()
var _material := ShaderMaterial.new()
var _status: Tween


func setup(piece: int, at: int) -> void:
	side = Chess.side_of(piece) as Chess.Side
	square = at
	_shadow.texture = SHADOW
	_material.shader = SHADER
	_body.material = _material
	set_parameter(DRAIN_TINTS[side], &"drain_tint")
	add_child(_shadow)
	add_child(_body)
	set_type(Chess.type_of(piece))


func set_type(new_type: int) -> void:
	type = new_type as Chess.Type
	_body.texture = PieceLibrary.of(type).texture(side)
	_arrange()


func set_parameter(value: Variant, parameter: StringName) -> void:
	_material.set_shader_parameter(parameter, value)


func set_outline(color: Color) -> void:
	set_parameter(color, &"outline")


func clear_outline() -> void:
	set_parameter(Color(1, 1, 1, 0), &"outline")


## Fades the piece between rested and spent.
func set_spent(spent: bool, seconds: float) -> void:
	var target := 1.0 if spent else 0.0
	var current: Variant = _material.get_shader_parameter(&"drain")
	var from: float = current if current != null else 0.0
	if _status != null:
		_status.kill()
	if seconds <= 0.0 or is_equal_approx(from, target):
		set_parameter(target, &"drain")
		return
	_status = create_tween()
	_status.tween_method(set_parameter.bind(&"drain"), from, target, seconds)


func flash(color: Color, seconds: float) -> void:
	var clear := Color(color, 0.0)
	create_tween().tween_method(set_parameter.bind(&"flash"), Color(color, 0.9), clear, seconds)


func sweep_glint(seconds: float) -> void:
	create_tween().tween_method(set_parameter.bind(&"glint"), -0.3, 1.8, seconds)


func _arrange() -> void:
	var facing := -1.0 if upside_down else 1.0
	var half := 21.0
	# Squash around the foot of the piece so it stays planted.
	_body.scale = Vector2(1.0 + squash * 0.7, 1.0 - squash)
	_body.rotation = PI if upside_down else 0.0
	_body.position = (SPRITE_OFFSET + Vector2(0, half * squash - lift)) * facing
	_shadow.position = SHADOW_OFFSET * facing
	_shadow.scale = Vector2.ONE * (1.0 - clampf(lift / 60.0, 0.0, 0.35))
	_shadow.modulate.a = 1.0 - clampf(lift / 40.0, 0.0, 0.5)
