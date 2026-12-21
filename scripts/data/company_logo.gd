class_name CompanyLogo

const ATLAS := preload("res://assets/ui/company_logos.png")
const CELL := 128
const COLUMNS := 8
const COUNT := 47
const SKIP := [26]


static func index_for(company: String) -> int:
	var usable: Array = range(COUNT).filter(func(i: int) -> bool: return not SKIP.has(i))
	return usable[absi(hash(company + str(GameState.run_seed))) % usable.size()]


static func texture(company: String) -> AtlasTexture:
	var i := index_for(company)
	var t := AtlasTexture.new()
	t.atlas = ATLAS
	t.region = Rect2((i % COLUMNS) * CELL, (i / COLUMNS) * CELL, CELL, CELL)
	return t


static func rect(company: String, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture(company)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size = Vector2(side, side)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
