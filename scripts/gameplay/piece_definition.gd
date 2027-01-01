class_name PieceDefinition
extends Resource
## Presentation data for one piece type. Rules never read this resource.

enum Travel { SLIDE, LEAP, STEP }

@export var type := Chess.Type.PAWN
@export var sol_texture: Texture2D
@export var luna_texture: Texture2D
@export var glyph: Texture2D
@export_group("Motion")
@export var travel := Travel.SLIDE
## Seconds for a one-square move, before distance is added.
@export var base_time := 0.16
## Extra seconds per additional square travelled.
@export var time_per_square := 0.018
## Height in pixels the piece rises while travelling.
@export var lift := 5.0
## Squash on landing; 0 keeps the piece rigid.
@export var landing_squash := 0.10
@export var transition := Tween.TRANS_CUBIC
@export_group("Impact")
## Scales particles and board kick when this piece is captured.
@export var weight := 1.0


func texture(side: int) -> Texture2D:
	return sol_texture if side == Chess.Side.SOL else luna_texture
