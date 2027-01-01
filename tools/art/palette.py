"""The Chromatic Duel palette. Every ramp runs dark to light and shifts hue on
the way: Sol's shadows fall towards violet-brown and its lights towards pale
yellow; Luna's shadows fall towards violet and its lights towards cyan-white."""
def h(*xs): return [tuple(int(x[i:i+2],16) for i in (0,2,4)) for x in xs]
SOL_BODY = h('4a2c35','7d4f43','b5835a','dcb583','f3dfb4','fffaea')
SOL_TRIM = h('3b1f2b','6e3a2c','a8641f','dc9a2e','f7cc5c','fff1b0')
SOL_GEM  = h('7a1f2b','c43c2c','ff7b34','ffb84d','ffe69a','ffffff')
LUNA_BODY= h('120f26','211c46','343069','4d4f93','7480bb','b4c4e6')
LUNA_TRIM= h('1d1b38','424a70','6f80a3','9fb4c9','d0e1ea','ffffff')
LUNA_GEM = h('123a5c','1c6f92','35adb9','74e0d8','c3fbf0','ffffff')
SOL_LINE=(0x2a,0x14,0x20); LUNA_LINE=(0x0a,0x08,0x18)
INK=h('0c0a14','110f18','1a1726','262236','37324a','4d4763')
LIGHT_STONE=h('8d8578','a0978a','aea596','bab1a1','c8c0af','d8d0be')
DARK_STONE =h('454956','535865','5f6572','6a717d','78808a','8d949c')
BRONZE=h('1e141c','34222a','523537','7a5140','a8774c','d6a860')
SOL_GLOW=(0xff,0xb8,0x4d); LUNA_GLOW=(0x5f,0xd9,0xe0)
