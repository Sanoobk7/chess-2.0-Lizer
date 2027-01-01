class_name PieceAnimator
extends RefCounted
## Movement identities. Each piece type travels its own way, described by its
## PieceDefinition: anticipation, travel, then a landing in settle().

const ANTICIPATION := 0.045


static func travel(sprite: PieceSprite, target: Vector2, move: ChessMove, speed: float) -> void:
	# A borrower moves the way its lender would.
	var style := PieceLibrary.of(move.borrowed_type if move.is_borrowed() else sprite.type)
	var start := sprite.position
	var squares := start.distance_to(target) / BoardGeometry.TILE
	var duration := (style.base_time + style.time_per_square * maxf(0.0, squares - 1.0)) * speed
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "squash", 0.10, ANTICIPATION * speed)
	match style.travel:
		PieceDefinition.Travel.LEAP:
			tween.tween_property(sprite, "squash", -0.12, 0.05 * speed)
			tween.parallel().tween_method(_arc.bind(sprite, start, target, style.lift), 0.0, 1.0, duration) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		PieceDefinition.Travel.STEP:
			tween.tween_property(sprite, "squash", 0.0, 0.03 * speed)
			tween.parallel().tween_property(sprite, "lift", style.lift, duration * 0.35)
			tween.parallel().tween_property(sprite, "position", target, duration) \
				.set_trans(style.transition as Tween.TransitionType).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(sprite, "lift", 0.0, 0.05 * speed).set_ease(Tween.EASE_IN)
		_:
			tween.tween_property(sprite, "squash", -0.04, 0.03 * speed)
			tween.parallel().tween_property(sprite, "lift", style.lift, 0.05 * speed)
			tween.parallel().tween_property(sprite, "position", target, duration) \
				.set_trans(style.transition as Tween.TransitionType).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(sprite, "lift", 0.0, 0.04 * speed).set_ease(Tween.EASE_IN)
	await tween.finished


static func _arc(progress: float, sprite: PieceSprite, start: Vector2, target: Vector2, height: float) -> void:
	sprite.position = start.lerp(target, progress)
	sprite.lift = sin(progress * PI) * height


## Finish of a drag: the piece is already in the hand, so it only falls.
static func drop(sprite: PieceSprite, target: Vector2, speed: float) -> void:
	var tween := sprite.create_tween().set_parallel()
	tween.tween_property(sprite, "position", target, 0.06 * speed)
	tween.tween_property(sprite, "lift", 0.0, 0.07 * speed).from(12.0).set_ease(Tween.EASE_IN)
	await tween.finished


## Landing squash and recovery; captures hold for a beat to sell the impact.
static func settle(sprite: PieceSprite, speed: float, impact: bool) -> void:
	var style := PieceLibrary.of(sprite.type)
	var tween := sprite.create_tween()
	sprite.squash = style.landing_squash * (1.5 if impact else 1.0)
	if impact:
		tween.tween_interval(0.05 * speed)
	tween.tween_property(sprite, "squash", -0.03, 0.05 * speed)
	tween.tween_property(sprite, "squash", 0.0, 0.07 * speed)
	await tween.finished
