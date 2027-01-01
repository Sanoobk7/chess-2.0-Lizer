class_name BoardEffects
extends Node2D
## Short-lived impact effects. Everything here frees itself.

const BURST := preload("res://assets/sprites/effects/burst.png")
const SHARD := preload("res://assets/sprites/effects/shard.png")
const SPARK := preload("res://assets/sprites/effects/spark.png")
const BURST_FRAMES := 6
const BODY_COLORS: Array[PackedColorArray] = [
	["fffaea", "f3dfb4", "dcb583", "f7cc5c"],
	["b4c4e6", "7480bb", "4d4f93", "d0e1ea"],
]


func burst(at: Vector2, color: Color, size := 1.0) -> void:
	if not Settings.effects_enabled():
		return
	var sprite := Sprite2D.new()
	sprite.texture = BURST
	sprite.hframes = BURST_FRAMES
	sprite.position = at
	sprite.scale = Vector2.ONE * size
	sprite.modulate = color
	add_child(sprite)
	var tween := create_tween()
	tween.tween_property(sprite, "frame", BURST_FRAMES - 1, 0.22)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.05)
	tween.tween_callback(sprite.queue_free)


## Fragments of a captured piece, thrown along the blow.
func shatter(at: Vector2, side: int, direction: Vector2, weight: float) -> void:
	if not Settings.effects_enabled():
		return
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 0.85])
	ramp.colors = BODY_COLORS[side]
	var shards := _emitter(SHARD, at, int(10 + 9 * weight), 0.5)
	shards.direction = direction
	shards.spread = 62.0
	shards.initial_velocity_min = 50.0
	shards.initial_velocity_max = 130.0 + 40.0 * weight
	shards.gravity = Vector2(0, 260)
	shards.angular_velocity_min = -400.0
	shards.angular_velocity_max = 400.0
	shards.scale_amount_min = 0.6
	shards.scale_amount_max = 1.5
	shards.color_initial_ramp = ramp
	shards.emitting = true


## Motes of light that travel from the lender into a borrowing piece.
func transfer(from: Vector2, to: Vector2, color: Color) -> void:
	if not Settings.effects_enabled():
		return
	for i in 5:
		var mote := Sprite2D.new()
		mote.texture = SPARK
		mote.modulate = color
		mote.position = from
		add_child(mote)
		var side_step := (to - from).orthogonal().normalized() * (i - 2) * 5.0
		var tween := create_tween()
		tween.tween_interval(i * 0.015)
		tween.tween_property(mote, "position", from.lerp(to, 0.5) + side_step, 0.07)
		tween.tween_property(mote, "position", to, 0.07)
		tween.tween_callback(mote.queue_free)


func rise(at: Vector2, color: Color, amount: int) -> void:
	if not Settings.effects_enabled():
		return
	var sparks := _emitter(SPARK, at, amount, 0.9)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(16, 12)
	sparks.direction = Vector2.UP
	sparks.spread = 15.0
	sparks.initial_velocity_min = 20.0
	sparks.initial_velocity_max = 60.0
	sparks.gravity = Vector2(0, -20)
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.0
	sparks.color = color
	sparks.emitting = true


func _emitter(texture: Texture2D, at: Vector2, amount: int, life: float) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = texture
	particles.position = at
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.emitting = false
	particles.finished.connect(particles.queue_free)
	add_child(particles)
	return particles
