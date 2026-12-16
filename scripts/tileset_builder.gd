extends RefCounted

const LightingMaterials = preload("res://scripts/lighting_materials.gd")

const TILE_SIZE: int = 64
const SOURCE_ID: int = 0

const TILE_GRASS: Vector2i = Vector2i(0, 0)
const TILE_WOOD_FLOOR: Vector2i = Vector2i(1, 0)
const TILE_STONE_TILE: Vector2i = Vector2i(2, 0)
const TILE_CARPET: Vector2i = Vector2i(3, 0)
const TILE_SIDEWALK: Vector2i = Vector2i(4, 0)
const TILE_ROAD: Vector2i = Vector2i(5, 0)
const TILE_CROSSWALK: Vector2i = Vector2i(6, 0)


static func build_tileset() -> Dictionary:
	var atlas_cols: int = 7
	var atlas_image: Image = Image.create(TILE_SIZE * atlas_cols, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var normal_atlas: Image = Image.create(TILE_SIZE * atlas_cols, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var spec_atlas: Image = Image.create(TILE_SIZE * atlas_cols, TILE_SIZE, false, Image.FORMAT_RGBA8)
	atlas_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	normal_atlas.fill(Color(0.5, 0.5, 1.0, 1.0))
	spec_atlas.fill(Color(0.2, 0.2, 0.2, 1.0))

	var images: Dictionary = {
		TILE_GRASS: _create_grass_image(),
		TILE_WOOD_FLOOR: _create_wood_floor_image(),
		TILE_STONE_TILE: _create_stone_tile_image(),
		TILE_CARPET: _create_carpet_image(),
		TILE_SIDEWALK: _create_sidewalk_image(),
		TILE_ROAD: _create_road_image(),
		TILE_CROSSWALK: _create_crosswalk_image(),
	}

	var individual_textures: Dictionary = {}
	for coord: Vector2i in images.keys():
		var img: Image = images[coord]
		var dst: Vector2i = Vector2i(coord.x * TILE_SIZE, 0)
		atlas_image.blit_rect(img, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), dst)
		normal_atlas.blit_rect(_create_tile_normal(coord), Rect2i(0, 0, TILE_SIZE, TILE_SIZE), dst)
		spec_atlas.blit_rect(_create_tile_specular(coord), Rect2i(0, 0, TILE_SIZE, TILE_SIZE), dst)
		individual_textures[coord] = ImageTexture.create_from_image(img)

	var canvas_atlas_tex: CanvasTexture = LightingMaterials.create_canvas_texture(
		atlas_image,
		normal_atlas,
		spec_atlas,
		0.65,
		Color(1.0, 0.98, 0.94)
	)

	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	var atlas_source: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas_source.texture = canvas_atlas_tex
	atlas_source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for coord: Vector2i in images.keys():
		atlas_source.create_tile(coord)

	tile_set.add_source(atlas_source, SOURCE_ID)

	return {
		"tile_set": tile_set,
		"textures": individual_textures,
	}


static func _create_tile_normal(coord: Vector2i) -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var nx: float = 0.5
			var ny: float = 0.5
			var nz: float = 1.0
			match coord:
				TILE_GRASS:
					nx = 0.5 + sin(float(x) * 0.45) * 0.08
					ny = 0.5 + cos(float(y) * 0.45) * 0.08
				TILE_WOOD_FLOOR:
					var row: int = y % 16
					var plank_idx: int = y / 16
					var joint_x: int = 32 if plank_idx % 2 == 0 else 16
					if row == 0:
						ny = 0.25
					elif row == 1:
						ny = 0.72
					else:
						ny = 0.5 + sin(float(y) * 0.8 + float(x) * 0.1) * 0.04
					if x == joint_x or (plank_idx % 2 == 1 and x == 48):
						nx = 0.28
				TILE_STONE_TILE, TILE_SIDEWALK:
					var lx: int = x % 32
					var ly: int = y % 32
					if lx == 0:
						nx = 0.25
					elif lx == 1:
						nx = 0.75
					if ly == 0:
						ny = 0.25
					elif ly == 1:
						ny = 0.75
				TILE_CARPET:
					nx = 0.5 + sin(float(x) * 0.9) * 0.12
					ny = 0.5 + cos(float(y) * 0.9) * 0.12
				TILE_ROAD, TILE_CROSSWALK:
					var grain: float = sin(float(x) * 1.7 + float(y) * 2.3) * 0.07
					nx = 0.5 + grain
					ny = 0.5 - grain
			img.set_pixel(x, y, Color(nx, ny, nz, 1.0))
	return img


static func _create_tile_specular(coord: Vector2i) -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var s: float = 0.15
			match coord:
				TILE_GRASS:
					s = 0.08
				TILE_WOOD_FLOOR:
					var row: int = y % 16
					s = 0.12 if row == 0 else 0.56
				TILE_STONE_TILE:
					var lx: int = x % 32
					var ly: int = y % 32
					s = 0.14 if (lx == 0 or ly == 0) else 0.86
				TILE_CARPET:
					s = 0.06
				TILE_SIDEWALK:
					s = 0.22
				TILE_ROAD:
					s = 0.18
				TILE_CROSSWALK:
					var band: int = y % 16
					s = 0.42 if (band >= 3 and band <= 12 and x >= 8 and x <= 55) else 0.18
			img.set_pixel(x, y, Color(s, s, s, 1.0))
	return img


static func _create_grass_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var c1: Color = Color("#6BB35C")
	var c2: Color = Color("#74BC64")
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var n: float = (sin(float(x) * 0.14) * cos(float(y) * 0.14)) * 0.5 + 0.5
			img.set_pixel(x, y, c1.lerp(c2, n))
	return img


static func _create_wood_floor_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var plank_a: Color = Color("#D4A373")
	var plank_b: Color = Color("#CA9868")
	var seam: Color = Color("#B07D50")
	var highlight: Color = Color("#DFB386")

	for y: int in range(TILE_SIZE):
		var plank_idx: int = y / 16
		var row: int = y % 16
		var base: Color = plank_a if plank_idx % 2 == 0 else plank_b
		for x: int in range(TILE_SIZE):
			var c: Color = base
			if row == 0:
				c = seam
			elif row == 1:
				c = highlight
			var joint_x: int = 32 if plank_idx % 2 == 0 else 16
			if x == joint_x or (plank_idx % 2 == 1 and x == 48):
				c = seam
			img.set_pixel(x, y, c)
	return img


static func _create_stone_tile_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var tile_a: Color = Color("#EFECE6")
	var tile_b: Color = Color("#E7E2DA")
	var grout: Color = Color("#D2CCC0")

	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var lx: int = x % 32
			var ly: int = y % 32
			if lx == 0 or ly == 0:
				img.set_pixel(x, y, grout)
			else:
				var qx: int = x / 32
				var qy: int = y / 32
				img.set_pixel(x, y, tile_a if ((qx + qy) % 2 == 0) else tile_b)
	return img


static func _create_carpet_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var base: Color = Color("#D8D2C8")
	var soft: Color = Color("#CFC8BD")
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var weave: float = sin(float(x) * 0.4) * sin(float(y) * 0.4) * 0.5 + 0.5
			img.set_pixel(x, y, base.lerp(soft, weave * 0.45))
	return img


static func _create_sidewalk_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var paver_a: Color = Color("#C8CCD1")
	var paver_b: Color = Color("#BFC4CA")
	var grout: Color = Color("#A5AAB1")
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var lx: int = x % 32
			var ly: int = y % 32
			if lx == 0 or ly == 0:
				img.set_pixel(x, y, grout)
			else:
				var px: int = x / 32
				var py: int = y / 32
				img.set_pixel(x, y, paver_a if ((px + py) % 2 == 0) else paver_b)
	return img


static func _create_road_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var asphalt: Color = Color("#42474F")
	var lane_yellow: Color = Color("#EBC148")
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var c: Color = asphalt
			if y >= 30 and y <= 33 and x >= 12 and x <= 51:
				c = lane_yellow
			img.set_pixel(x, y, c)
	return img


static func _create_crosswalk_image() -> Image:
	var img: Image = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	var asphalt: Color = Color("#42474F")
	var stripe: Color = Color("#F5F7FA")
	for y: int in range(TILE_SIZE):
		for x: int in range(TILE_SIZE):
			var c: Color = asphalt
			var band: int = y % 16
			if band >= 3 and band <= 12 and x >= 8 and x <= 55:
				c = stripe
			img.set_pixel(x, y, c)
	return img
