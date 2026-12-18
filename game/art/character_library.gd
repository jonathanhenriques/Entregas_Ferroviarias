extends RefCounted

## PNGs originais preservados. O recorte é feito pela textura, sem alterar os arquivos.
const TEXTURES = {
	"bear": preload("res://game/art/characters/bear.png"),
	"badger": preload("res://game/art/characters/badger.png"),
	"fiscal": preload("res://game/art/characters/fiscal.png"),
	"client_01": preload("res://game/art/characters/client_01.png"),
	"client_02": preload("res://game/art/characters/client_02.png")
}
const CROPS = {
	"bear": Rect2(450, 0, 750, 1000),
	"badger": Rect2(450, 20, 750, 950),
	"fiscal": Rect2(460, 20, 750, 950),
	"client_01": Rect2(600, 30, 660, 920),
	"client_02": Rect2(450, 30, 800, 930)
}


static func portrait(id: String, close_up: bool = false) -> AtlasTexture:
	var result = AtlasTexture.new()
	result.atlas = TEXTURES[id]
	result.region = CROPS[id]
	if close_up:
		result.region.size.y = 550
	return result
