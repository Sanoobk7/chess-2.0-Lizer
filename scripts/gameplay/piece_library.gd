class_name PieceLibrary
extends RefCounted
## Access to the six PieceDefinition resources by piece type.

static var _definitions: Dictionary[int, PieceDefinition] = {}


static func of(type: int) -> PieceDefinition:
	if _definitions.is_empty():
		for file: String in ["pawn", "knight", "bishop", "rook", "queen", "king"]:
			var definition: PieceDefinition = load("res://resources/pieces/%s.tres" % file)
			_definitions[definition.type] = definition
	return _definitions[type]
