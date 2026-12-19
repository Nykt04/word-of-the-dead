class_name PixelSprites
extends RefCounted

# Procedural 16px-grid original pixel art textures (cached per key; swapped for PNGs in Phase 5).
static var _cache: Dictionary = {}


static func get_texture(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture = _build_by_key(key)
	_cache[key] = tex
	return tex


static func _build_by_key(key: String) -> ImageTexture:
	match key:
		"guardian_sprout":
			return _build_texture(
				PackedStringArray([
					"......oooo......",
					"....ooLLLLoo....",
					"...oLLGGGGLLo...",
					"..oLGGoYYoGGLo..",
					"..oLGoYYYYoGGoo.",
					"..oLGoYWWYoGGGLo",
					"..oLGoYYYYoGGGLo",
					"..oLGGoYYoGGLoo.",
					"...oLGGGGGGoo...",
					"....ooGGGGoo....",
					"......oGGo......",
					"...oo.oGGo.oo...",
					"..oLLooGGoLLo...",
					"..oGGLoGGooGLo..",
					"...oGGoGGoGGo...",
					"....ooGDDGoo....",
					"......oDDo......",
					".....ooDDoo.....",
					"....oDDDDDDo....",
					"...oDMMMMMMDo...",
					"....oooooooo....",
				]),
				{
					"o": Color("#0d1b14"),
					"G": Color("#3f9960"),
					"L": Color("#7ce098"),
					"D": Color("#286440"),
					"M": Color("#4d3c2e"),
					"Y": Color("#f5cf64"),
					"W": Color("#fff5c2"),
				}
			)
		"guardian_wilted":
			return _build_texture(
				PackedStringArray([
					"................",
					"................",
					"................",
					".....oooooo.....",
					"...ooAAAAAAoo...",
					"..oAAaaaaaaAAo..",
					"..oAaDDDDDDaAo..",
					"...ooaaooYYaAo..",
					".....oDDoYYaAo..",
					"....oDDo.oaaao..",
					"...oDDo...ooo...",
					"..oAAo.oDDo.....",
					"..oaaDoDDoAAo...",
					"...ooDoDDoaaDo..",
					".....ooDDooaa...",
					"......oDDo......",
					".....ooDDoo.....",
					"....oDDDDDDo....",
					"...oDMMMMMMDo...",
					"....oooooooo....",
					"................",
				]),
				{
					"o": Color("#141714"),
					"A": Color("#8b876d"),
					"a": Color("#666450"),
					"D": Color("#46473a"),
					"M": Color("#4d3c2e"),
					"Y": Color("#b39b4f"),
				}
			)
		"shambler_0":
			return _build_texture(
				PackedStringArray([
					".....oooooo.....",
					"....oSSSSSSo....",
					"...oSSssssSSo...",
					"...oSEsSSsSSo...",
					"...oSSssssSSo...",
					"....oSssssSo....",
					"...ooMMMMMMoo...",
					"..oMMmMMMMmMMo..",
					".oSSoMMMMMMmMo..",
					".oSsoMMmMMMmMo..",
					"..oo.oMMMMMMo...",
					".....oMmMMmMo...",
					".....oMMMMMMo...",
					"....oMmMMMmMMo..",
					"....oMMo..oMMo..",
					"....oDDo..oDDo..",
					"....oDDo..oDDo..",
					"...oBBBo..oBBBo.",
					"...ooooo..ooooo.",
				]),
				{
					"o": Color("#111713"),
					"S": Color("#9cb094"),
					"s": Color("#74876d"),
					"E": Color("#e0c95e"),
					"M": Color("#45573f"),
					"m": Color("#637a57"),
					"D": Color("#2d382a"),
					"B": Color("#2b2622"),
				}
			)
		"shambler_1":
			return _build_texture(
				PackedStringArray([
					"................",
					".....oooooo.....",
					"....oSSSSSSo....",
					"...oSSssssSSo...",
					"...oSEsSSsSSo...",
					"...oSSssssSSo...",
					"....oSssssSo....",
					"...ooMMMMMMoo...",
					"..oMMmMMMMmMMo..",
					".oSSoMMMMMMmMo..",
					"..oo.oMMmMMMo...",
					".....oMMMMMMo...",
					"....oMmMMMmMMo..",
					"....oMMMMMMMMo..",
					".....oMMooMMo...",
					"....oDDo..oDDo..",
					"...oDDo....oDDo.",
					"..oBBBo....oBBBo",
					"..ooooo....ooooo",
				]),
				{
					"o": Color("#111713"),
					"S": Color("#9cb094"),
					"s": Color("#74876d"),
					"E": Color("#e0c95e"),
					"M": Color("#45573f"),
					"m": Color("#637a57"),
					"D": Color("#2d382a"),
					"B": Color("#2b2622"),
				}
			)
		"seed_projectile":
			return _build_texture(
				PackedStringArray([
					"..ooooo...",
					".oGGYYWo..",
					"oGGYYWWWo.",
					"oGGYYWWWo.",
					".oGGYYWo..",
					"..ooooo...",
				]),
				{
					"o": Color("#0e1f15"),
					"G": Color("#6ed48f"),
					"Y": Color("#f5cf64"),
					"W": Color("#fff8cf"),
				}
			)
		"gate_intact":
			return _build_gate_texture(0)
		"gate_cracked":
			return _build_gate_texture(1)
		"gate_broken":
			return _build_gate_texture(2)
		_:
			return _build_texture(PackedStringArray(["oo", "oo"]), {"o": Color.MAGENTA})


static func _build_gate_texture(damage_state: int) -> ImageTexture:
	var w := 10
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline := Color("#1a1614")
	var wood_dark := Color("#5c4a39")
	var wood_mid := Color("#806952")
	var wood_hi := Color("#a68c70")
	var iron := Color("#464d59")
	var iron_hi := Color("#6a7485")
	var moss := Color("#4e784b")

	for y in range(h):
		# Top/bottom iron brackets
		var is_band := (y >= 8 and y <= 11) or (y >= 36 and y <= 39)
		for x in range(1, w - 1):
			if damage_state == 2 and ((y >= 16 and y <= 26 and x >= 4) or (y >= 28 and y <= 31 and x <= 5)):
				continue
			if damage_state >= 1 and ((y == 21 and x >= 3 and x <= 6) or (y == 22 and x >= 4 and x <= 7)):
				img.set_pixel(x, y, outline)
				continue

			if x == 1 or x == w - 2 or y == 0 or y == h - 1:
				img.set_pixel(x, y, outline)
			elif is_band:
				img.set_pixel(x, y, iron_hi if x == 3 else iron)
			elif x == 2:
				img.set_pixel(x, y, wood_hi)
			elif x >= 6:
				img.set_pixel(x, y, wood_dark)
			else:
				img.set_pixel(x, y, wood_mid)

		# Subtle moss flecks near top/bottom posts
		if damage_state < 2 and (y == 3 or y == 4 or y == 43):
			img.set_pixel(3, y, moss)
			if y == 4:
				img.set_pixel(4, y, moss)

	return ImageTexture.create_from_image(img)


static func _build_texture(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	var h := rows.size()
	var w := rows[0].length() if h > 0 else 1
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var row := rows[y]
		for x in range(mini(w, row.length())):
			var ch := row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)
