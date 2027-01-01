class_name Palette
extends RefCounted
## Engine-side mirror of tools/art/palette.py.

const INK := Color("110f18")
const INK_RAISED := Color("1a1726")
const MUTED := Color("9a93ad")
const TEXT := Color("f0e8d8")
const GOLD := Color("f7cc5c")
const SOL := Color("ffb84d")
const SOL_PALE := Color("fff1b0")
const LUNA := Color("5fd9e0")
const LUNA_PALE := Color("c3fbf0")
const DANGER := Color("ff5a4a")
const MOVE_HINT := Color("fffaea")


static func glow(side: int) -> Color:
	return SOL if side == Chess.Side.SOL else LUNA


static func pale(side: int) -> Color:
	return SOL_PALE if side == Chess.Side.SOL else LUNA_PALE
