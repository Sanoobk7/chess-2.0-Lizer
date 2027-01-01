class_name RulesConfig
extends Resource
## Switches for the rules that distinguish Chess 2.0 from classical chess.
## Turning them all off yields orthodox chess, which the test-suite uses to
## verify move generation against published perft numbers.

@export var display_name := "Afterglow"
## The piece a side moved last may not move on that side's next turn.
@export var spent_rest := true
## While spent, a piece lends its movement to friendly pieces touching it.
@export var spent_lends := true
## Half-moves without capture or pawn move before the game is drawn.
@export var quiet_move_limit := 100
## Occurrences of a position that draw the game.
@export var repetition_limit := 3


static func classical() -> RulesConfig:
	var config := RulesConfig.new()
	config.display_name = "Classical"
	config.spent_rest = false
	config.spent_lends = false
	return config
