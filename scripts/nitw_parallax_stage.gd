extends Node2D
## Multi-Layer Vector/Illustrated Parallax Stage for Fluent Life (Night in the Woods art pipeline).
## Loads crisp layered Figma .svg (or .png) masters from res://assets/scenes/<scene_id>/ with:
##   - True parallax scroll depth on exterior skies & skylines
##   - Depth-split foreground service counter (Barista stands behind at z=8, counter z=14, Player z=16!)
##   - Foreground atmospheric lantern/lamp glow overlay (z=22)
##   - 100% code-rendered dynamic Mandarin/English signage (zero text baked into art assets!)

const NitWWorldBuilder = preload("res://scripts/nitw_world_builder.gd")
const InteractiveHighlight = preload("res://scripts/interactive_highlight.gd")

var _fallback_world: NitWWorldBuilder
var _bg_layers_root: Node2D
var _mid_fg_root: Node2D
var _fg_layers_root: Node2D
var _rice_led_dot: ColorRect = null
var _apt_clues_node: Node2D = null
var _using_illustrated_art: bool = false
var _lang_mgr: Node = null
var _dynamic_signs: Array[Dictionary] = [] # [{rtl: RichTextLabel, sign_id: String, fallback: String}]
var _street_case01_props: _StreetCase01Props = null
var _highlight_mats: Dictionary = {} # prop_id -> Array[ShaderMaterial]
var _active_highlight_id: String = ""


func _ready() -> void:
	_bg_layers_root = Node2D.new()
	_bg_layers_root.name = "IllustratedBGLayers"
	_bg_layers_root.z_index = 0
	add_child(_bg_layers_root)

	_fallback_world = NitWWorldBuilder.new()
	_fallback_world.name = "FallbackWorld"
	_fallback_world.z_index = 1
	add_child(_fallback_world)

	# Mid-foreground occlusion layer (e.g. Café Service Counter: in front of Barista z=8..20, behind Player z=25..37!)
	_mid_fg_root = Node2D.new()
	_mid_fg_root.name = "IllustratedMidFGLayers"
	_mid_fg_root.z_index = 22
	add_child(_mid_fg_root)

	# Top atmospheric overlay (lantern glows, pendant lamp cones, cutaway doorframe)
	_fg_layers_root = Node2D.new()
	_fg_layers_root.name = "IllustratedFGLayers"
	_fg_layers_root.z_index = 40
	add_child(_fg_layers_root)


func load_scene(scene_id: String) -> Dictionary:
	var fallback_meta: Dictionary = _fallback_world.load_scene(scene_id)

	for root: Node2D in [_bg_layers_root, _mid_fg_root, _fg_layers_root]:
		for ch: Node in root.get_children():
			ch.queue_free()
	_rice_led_dot = null
	_apt_clues_node = null
	_street_case01_props = null
	_dynamic_signs.clear()
	_highlight_mats.clear()
	_active_highlight_id = ""

	match scene_id:
		"street":
			if ResourceLoader.exists("res://assets/scenes/street/01_sky.svg"):
				return _load_street_svg_master()
		"cafe":
			if ResourceLoader.exists("res://assets/scenes/cafe/01_shell.svg"):
				return _load_cafe_svg_master()
		"apartment":
			if ResourceLoader.exists("res://assets/scenes/apartment/01_shell.svg"):
				return _load_apartment_svg_master()
		"metro":
			if ResourceLoader.exists("res://assets/scenes/metro/01_shell.svg"):
				return _load_metro_svg_master()

	# Fallback to legacy PNG drop-ins or procedural world
	var w: float = float(fallback_meta.get("width", 1600.0))
	var base_dir: String = "res://assets/scenes/%s/" % scene_id
	var loaded_any: bool = false
	for spec: Array in [["01_sky.png", 0.05], ["02_far_skyline.png", 0.20], ["03_mid.png", 1.00], ["bg.png", 1.00]]:
		var path: String = base_dir + str(spec[0])
		if ResourceLoader.exists(path):
			_add_parallax_layer(_bg_layers_root, path, float(spec[1]), w, 720.0)
			loaded_any = true
	_using_illustrated_art = loaded_any
	_fallback_world.visible = not _using_illustrated_art
	return fallback_meta


func _load_street_svg_master() -> Dictionary:
	# 3 Seamless Chengdu Dusk Tiles (each 3200x900 @ 0.8x = 2560x720):
	#   West  (0..2560):     Canal Bridge -> Bike/Tailor -> Bakery -> Pharmacy -> Barber -> Tea/Mahjong Park -> 24h Store -> Cainiao
	#   Center (2560..5120): Multi-Story Apartment -> Convenience Store -> Fruit Stand -> Alley Steps -> Fluent Life Café
	#   East  (5120..7680):  Bubble Tea -> Grocery -> Sichuan Skewers -> Baozi Stand -> Chengdu Metro Entrance
	var tile_w: float = 2560.0
	var has_west: bool = ResourceLoader.exists("res://assets/scenes/street/04_west_buildings.svg")
	var has_ext: bool = ResourceLoader.exists("res://assets/scenes/street/04_ext_buildings.svg")
	var c_off: float = tile_w if has_west else 0.0
	var e_off: float = c_off + tile_w
	var total_w: float = tile_w + (tile_w if has_west else 0.0) + (tile_w if has_ext else 0.0)
	var h: float = 720.0
	var fy: float = 652.0
	var base: String = "res://assets/scenes/street/"

	_add_parallax_layer(_bg_layers_root, base + "01_sky.svg", 0.04, tile_w, h, 0.0)
	if has_west and has_ext:
		if ResourceLoader.exists(base + "02_far_skyline_west.svg"):
			_add_parallax_layer(_bg_layers_root, base + "02_far_skyline_west.svg", 0.66, tile_w, h, 0.0)
		_add_parallax_layer(_bg_layers_root, base + "02_far_skyline.svg", 0.66, tile_w, h, 2200.0)
		if ResourceLoader.exists(base + "02_far_skyline_ext.svg"):
			_add_parallax_layer(_bg_layers_root, base + "02_far_skyline_ext.svg", 0.66, tile_w, h, 4400.0)
	else:
		_add_parallax_layer(_bg_layers_root, base + "02_far_skyline.svg", 0.42 if has_ext else 0.22, tile_w, h, 0.0)
		if has_ext and ResourceLoader.exists(base + "02_far_skyline_ext.svg"):
			_add_parallax_layer(_bg_layers_root, base + "02_far_skyline_ext.svg", 0.42, tile_w, h, tile_w)

	if has_west:
		_add_static_layer(_bg_layers_root, base + "04_west_buildings.svg", tile_w, h, 3, 0.0)
		_add_static_layer(_bg_layers_root, base + "05_west_props.svg", tile_w, h, 4, 0.0)

	_add_static_layer(_bg_layers_root, base + "03_mid_apt.svg", tile_w, h, 2, c_off)
	_add_static_layer(_bg_layers_root, base + "04_mid_alley_cafe.svg", tile_w, h, 3, c_off)
	_add_static_layer(_bg_layers_root, base + "05_mid_props.svg", tile_w, h, 4, c_off)

	if has_ext:
		_add_static_layer(_bg_layers_root, base + "04_ext_buildings.svg", tile_w, h, 3, e_off)
		_add_static_layer(_bg_layers_root, base + "05_ext_props.svg", tile_w, h, 4, e_off)

	# Code-rendered dynamic Mandarin & English signage (zero baked text in Figma/SVGs!)
	var sign_root: Node2D = Node2D.new()
	sign_root.name = "StreetCodeSignage"
	sign_root.z_index = 6
	_bg_layers_root.add_child(sign_root)

	# West block signage (Canal Bridge -> Cainiao Parcel Station) — driven live by LanguageDisplayManager!
	if has_west:
		_add_dynamic_sign(sign_root, Rect2(355.0, 541.0, 77.0, 43.0), "sign_canal", "Canal Bridge\nPlaza", 9, Color("#F2EADF"))
		_add_dynamic_sign(sign_root, Rect2(491.0, 412.0, 206.0, 38.0), "sign_bike_tailor", "Bike Repair & Tailor", 12, Color("#F5E2BC"))
		_add_dynamic_sign(sign_root, Rect2(755.0, 384.0, 232.0, 44.0), "sign_bakery", "Bakery", 13, Color("#3B2418"))
		_add_dynamic_sign(sign_root, Rect2(1066.0, 428.0, 178.0, 38.0), "sign_pharmacy", "Pharmacy", 13, Color("#F7DEA3"))
		_add_dynamic_sign(sign_root, Rect2(1299.0, 409.0, 182.0, 40.0), "sign_barber", "Barber Shop", 13, Color("#3B2418"))
		_add_dynamic_sign(sign_root, Rect2(1917.0, 392.0, 330.0, 34.0), "sign_conv", "24h Store", 15, Color("#284B7A"))
		_add_dynamic_sign(sign_root, Rect2(2282.0, 393.0, 250.0, 48.0), "sign_cainiao", "Parcel Station", 14, Color("#1D5CA3"))

	# Center block signage (Apartment -> Alley -> Fluent Life Café)
	_add_dynamic_sign(sign_root, Rect2(c_off + 424.0, 411.0, 115.0, 32.0), "sign_apt_gate", "Apt. Entrance", 11, Color("#F4F6FA"))
	_add_dynamic_sign(sign_root, Rect2(c_off + 707.0, 390.0, 214.0, 34.0), "sign_conv", "24h Store", 15, Color("#284B7A"))
	_add_dynamic_sign(sign_root, Rect2(c_off + 1480.0, 334.0, 62.0, 28.0), "sign_teahouse", "Tea House", 9, Color("#F5D89B"))
	_add_dynamic_sign(sign_root, Rect2(c_off + 2034.0, 373.0, 198.0, 50.0), "sign_cafe", "FLUENT LIFE\nCAFE", 12, Color("#F6DBA0"))
	_add_dynamic_sign(sign_root, Rect2(c_off + 2277.0, 379.0, 139.0, 44.0), "sign_english_corner", "ENGLISH\nCORNER", 10, Color("#F4D89C"))

	# East block signage (Bubble Tea -> Grocery -> Skewers -> Baozi -> Chengdu Metro!)
	if has_ext:
		_add_dynamic_sign(sign_root, Rect2(e_off + 228.0, 380.0, 118.0, 36.0), "sign_boba", "Bubble Tea", 12, Color("#F7DEA3"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 348.0, 380.0, 116.0, 36.0), "sign_lemon_tea", "Lemon Tea", 10, Color("#EAD4A4"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 566.0, 355.0, 477.0, 46.0), "sign_grocery", "Neighborhood Grocery", 14, Color("#F7E2B2"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 1429.0, 409.0, 221.0, 38.0), "sign_skewers", "Sichuan Skewers", 13, Color("#F6DBA0"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 1798.0, 396.0, 230.0, 38.0), "sign_baozi", "Steamed Buns", 13, Color("#3B2418"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 1947.0, 443.0, 78.0, 28.0), "sign_baozi_menu", "Pork & Veg", 8, Color("#4A2D1E"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 2200.0, 386.0, 152.0, 48.0), "sign_metro", "Chengdu\nMetro", 13, Color("#F5FAFF"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 2355.0, 392.0, 67.0, 40.0), "sign_metro_exit", "ENTRANCE", 8, Color("#D6EBFA"))
		_add_dynamic_sign(sign_root, Rect2(e_off + 2100.0, 651.0, 212.0, 22.0), "sign_bikes", "Shared Bikes", 10, Color("#EBF1F7"))

	# Case #01 Penpot World Props on Street (Mahjong Table w/ steam & tiles + Cainiao Keypad Counter, w/ InteractiveHighlight!)
	_street_case01_props = _StreetCase01Props.new()
	_street_case01_props.name = "StreetCase01Props"
	_street_case01_props.z_index = 18
	_street_case01_props.setup(c_off, fy, _lang_mgr, _highlight_mats)
	_bg_layers_root.add_child(_street_case01_props)

	_using_illustrated_art = true
	_fallback_world.visible = false

	var plats: Array = []
	var inters: Array = []

	if has_west:
		plats.append_array([
			{"x1": 454.0, "x2": 732.0, "y": 362.0, "name": "bike_tailor_roof"},
			{"x1": 726.0, "x2": 1014.0, "y": 336.0, "name": "bakery_roof"},
			{"x1": 1004.0, "x2": 1274.0, "y": 210.0, "name": "pharmacy_upper_roof"},
			{"x1": 1006.0, "x2": 1272.0, "y": 398.0, "name": "pharmacy_awning"},
			{"x1": 1264.0, "x2": 1502.0, "y": 362.0, "name": "barber_roof"},
			{"x1": 1500.0, "x2": 1680.0, "y": 488.0, "name": "park_umbrella_1"},
			{"x1": 1725.0, "x2": 1905.0, "y": 488.0, "name": "park_umbrella_2"},
			{"x1": 1908.0, "x2": 2254.0, "y": 342.0, "name": "conv24_roof"},
			{"x1": 2252.0, "x2": 2546.0, "y": 388.0, "name": "cainiao_roof"},
		])
		inters.append_array([
			{"id": "canal_bridge", "x": 220.0, "y": fy, "zh": "石拱桥 · 社区广场", "py": "shígǒngqiáo · shèqū guǎngchǎng", "en": "Canal Stone Arch Bridge", "verb": "ADMIRE", "kind": "inspect"},
			{"id": "bike_tailor", "x": 594.0, "y": fy, "zh": "修车 · 裁缝铺", "py": "xiūchē · cáifengpù", "en": "Bike Repair & Tailor Shop", "verb": "LOOK", "kind": "inspect"},
			{"id": "bakery_shop", "x": 872.0, "y": fy, "zh": "面包房", "py": "miànbāofáng", "en": "Bakery", "verb": "BUY ¥15", "kind": "street_food", "price": 15, "energy": 25.0, "held": "food_plate", "item_id": "sign_bakery"},
			{"id": "pharmacy_shop", "x": 1154.0, "y": fy, "zh": "大药房", "py": "dàyàofáng", "en": "Community Pharmacy", "verb": "LOOK", "kind": "inspect"},
			{"id": "barber_shop", "x": 1394.0, "y": fy, "zh": "理发店", "py": "lǐfàdiàn", "en": "Vintage Barber Shop", "verb": "LOOK", "kind": "inspect"},
			{"id": "mahjong_table", "x": 1790.0, "y": fy, "zh": "麻将桌", "py": "májiàngzhuō", "en": "Mahjong Park Table (1–5)", "verb": "PLAY", "kind": "mahjong_table", "item_id": "sign_mj_table"},
			{"id": "conv24_store", "x": 2104.0, "y": fy, "zh": "24小时便利店", "py": "biànlìdiàn · kuàngquánshuǐ", "en": "Buy Bottled Water (¥8)", "verb": "BUY ¥8", "kind": "street_food", "price": 8, "energy": 15.0, "held": "water"},
			{"id": "cainiao_counter", "x": 2642.0, "y": fy, "zh": "菜鸟驿站 · 密码柜", "py": "Càiniǎo Yìzhàn · mìmǎguì", "en": "Cainiao Parcel Locker (#52143)", "verb": "UNLOCK", "kind": "cainiao_counter", "item_id": "sign_cainiao"},
		])

	plats.append_array([
		{"x1": c_off + 350.0, "x2": c_off + 618.0, "y": 362.0, "name": "unit_gate_roof"},
		{"x1": c_off + 922.0, "x2": c_off + 1133.0, "y": 403.0, "name": "fruit_awning"},
		{"x1": c_off + 1520.0, "x2": c_off + 1790.0, "y": 546.0, "name": "alley_steps"},
		{"x1": c_off + 1712.0, "x2": c_off + 2500.0, "y": 374.0, "name": "cafe_curved_roof"},
	])
	inters.append_array([
		{"id": "door_apt", "x": c_off + 482.0, "y": fy, "zh": "单元门", "py": "dānyuánmén", "en": "Enter Apartment 402", "verb": "ENTER", "kind": "door", "target_scene": "apartment", "spawn_x": 455.0, "item_id": "sign_apt_gate"},
		{"id": "conv_store", "x": c_off + 814.0, "y": fy, "zh": "便利店", "py": "biànlìdiàn", "en": "Convenience Store", "verb": "LOOK", "kind": "inspect"},
		{"id": "fruit_stand", "x": c_off + 1027.0, "y": fy, "zh": "水果摊", "py": "shuǐguǒtān", "en": "Fresh Fruit Stand", "verb": "LOOK", "kind": "inspect"},
		{"id": "alley_bike", "x": c_off + 1296.0, "y": fy, "zh": "自行车", "py": "zìxíngchē", "en": "Bicycle", "verb": "INSPECT", "kind": "inspect"},
		{"id": "outdoor_tea", "x": c_off + 1892.0, "y": fy, "zh": "盖碗茶桌", "py": "gàiwǎncházhuō", "en": "Sit at Sidewalk Tea Table", "verb": "SIT", "kind": "seat", "seat_facing": 1},
		{"id": "door_cafe", "x": c_off + 2133.0, "y": fy, "zh": "流利生活咖啡馆", "py": "Liúlì Shēnghuó Kāfēiguǎn", "en": "Enter Fluent Life Café", "verb": "ENTER", "kind": "door", "target_scene": "cafe", "spawn_x": 150.0},
		{"id": "english_corner_seat", "x": c_off + 2348.0, "y": fy, "zh": "英语角", "py": "Yīngyǔjiǎo", "en": "Sit at English Corner", "verb": "SIT", "kind": "seat", "seat_facing": -1},
	])

	if has_ext:
		plats.append_array([
			{"x1": e_off + 180.0, "x2": e_off + 510.0, "y": 326.0, "name": "boba_roof"},
			{"x1": e_off + 525.0, "x2": e_off + 1086.0, "y": 322.0, "name": "grocery_roof"},
			{"x1": e_off + 1317.0, "x2": e_off + 1766.0, "y": 333.0, "name": "skewer_roof"},
			{"x1": e_off + 1760.0, "x2": e_off + 2068.0, "y": 349.0, "name": "baozi_roof"},
			{"x1": e_off + 2144.0, "x2": e_off + 2488.0, "y": 326.0, "name": "metro_canopy"},
		])
		inters.append_array([
			{"id": "boba_stall", "x": e_off + 346.0, "y": fy, "zh": "珍珠奶茶", "py": "zhēnzhū nǎichá", "en": "Order Boba Milk Tea (¥22)", "verb": "ORDER ¥22", "kind": "street_food", "price": 22, "energy": 25.0, "held": "milk_tea"},
			{"id": "grocery_store", "x": e_off + 832.0, "y": fy, "zh": "社鲜超市", "py": "shèxiān chāoshì", "en": "Neighborhood Grocery Store", "verb": "BROWSE", "kind": "inspect"},
			{"id": "skewer_table", "x": e_off + 1427.0, "y": fy, "zh": "路边小桌", "py": "lùbiān xiǎozhuō", "en": "Sit at Street Table", "verb": "SIT", "kind": "seat", "seat_facing": 1},
			{"id": "skewer_shop", "x": e_off + 1616.0, "y": fy, "zh": "串串香", "py": "chuànchuànxiāng", "en": "Sichuan Hot Skewers (¥18)", "verb": "EAT ¥18", "kind": "street_food", "price": 18, "energy": 30.0, "held": "food_plate"},
			{"id": "baozi_stand", "x": e_off + 1907.0, "y": fy, "zh": "包子豆浆", "py": "bāozi dòujiāng", "en": "Steamed Baozi & Soy Milk (¥12)", "verb": "EAT ¥12", "kind": "street_food", "price": 12, "energy": 25.0, "held": "food_plate"},
			{"id": "shared_bikes", "x": e_off + 2219.0, "y": fy, "zh": "共享单车", "py": "gòngxiǎng dānchē", "en": "Shared Bicycles", "verb": "LOOK", "kind": "inspect"},
			{"id": "metro_entrance", "x": e_off + 2330.0, "y": fy, "zh": "成都地铁站", "py": "Chéngdū dìtiězhàn", "en": "Enter Chengdu Metro", "verb": "ENTER", "kind": "door", "target_scene": "metro", "spawn_x": 270.0},
		])

	return {
		"title_zh": "流利生活街",
		"title_en": "Chengdu Dusk Street",
		"width": total_w,
		"center_offset": c_off,
		"floor_y": fy,
		"walk_min_x": 64.0,
		"walk_max_x": total_w - 64.0,
		"platforms": plats,
		"interactables": inters,
	}


func _load_cafe_svg_master() -> Dictionary:
	# Master artboard 1920x1080 scaled 0.6667x -> 1280x720 world units
	var w: float = 1280.0
	var h: float = 720.0
	var fy: float = 594.0
	var base: String = "res://assets/scenes/cafe/"

	_add_static_layer(_bg_layers_root, base + "01_shell.svg", w, h, 0)
	_add_static_layer(_bg_layers_root, base + "02_windows.svg", w, h, 1)
	_add_static_layer(_bg_layers_root, base + "03_backwall.svg", w, h, 2)
	_add_static_layer(_bg_layers_root, base + "04_booknook.svg", w, h, 3)

	# Depth-split Service Counter at z=14 (occludes Barista at z=8, behind Player at z=16!)
	_add_static_layer(_mid_fg_root, base + "05_fg_counter.svg", w, h, 0)

	# Atmospheric lanterns, pendant lamps & fairy lights at z=22
	_add_static_layer(_fg_layers_root, base + "06_fg_lights.svg", w, h, 0)

	# Code-rendered Café Signage (Backwall chalkboard/menu/book nook at z=5; counter plaque & 福/生 on _mid_fg_root!)
	var back_signs: Node2D = Node2D.new()
	back_signs.name = "CafeBackSignage"
	back_signs.z_index = 5
	_bg_layers_root.add_child(back_signs)

	_add_dynamic_sign(back_signs, Rect2(251.0, 323.0, 97.0, 118.0), "sign_cafe_special", "TODAY'S SPECIAL\nGaiwan Tea\nESPRESSO", 9, Color("#F2EBE0"))
	_add_dynamic_sign(back_signs, Rect2(821.0, 310.0, 68.0, 90.0), "sign_cafe_menu", "Fluent Life\nCoffee ¥28\nMilk Tea ¥22", 8, Color("#F5E7CE"))
	_add_dynamic_sign(back_signs, Rect2(1088.0, 303.0, 72.0, 27.0), "sign_book_nook", "BOOK EXCHANGE", 7, Color("#3B2418"))

	var counter_signs: Node2D = Node2D.new()
	counter_signs.name = "CafeCounterSignage"
	counter_signs.z_index = 1
	_mid_fg_root.add_child(counter_signs)

	_add_dynamic_sign(counter_signs, Rect2(749.0, 509.0, 59.0, 16.0), "sign_order", "ORDER", 7, Color("#2E1D14"))

	_using_illustrated_art = true
	_fallback_world.visible = false

	return {
		"title_zh": "流利生活咖啡馆",
		"title_en": "Fluent Life Café",
		"width": w,
		"floor_y": fy,
		"walk_min_x": 74.0,
		"walk_max_x": 1208.0,
		"platforms": [
			# Playful NitW jumpable counter ledge (1.05 m waist/chest height!)
			{"x1": 628.0, "x2": 1040.0, "y": 508.0, "name": "service_counter"},
		],
		"interactables": [
			{"id": "exit_street", "x": 115.0, "y": fy, "zh": "出门", "py": "chūmén", "en": "Exit to Street", "verb": "EXIT", "kind": "door", "target_scene": "street", "spawn_x": 4693.0 if ResourceLoader.exists("res://assets/scenes/street/04_west_buildings.svg") else 2133.0},
			{"id": "bamboo_lounge", "x": 240.0, "y": fy, "zh": "竹编椅 · 喝茶", "py": "zhúbiānyǐ · hē chá", "en": "Sit in Bamboo Chair", "verb": "SIT", "kind": "seat", "seat_facing": 1},
			{"id": "window_table", "x": 492.0, "y": fy, "zh": "窗边座位", "py": "chuāngbiān zuòwèi", "en": "Sit by Lattice Window", "verb": "SIT", "kind": "seat", "seat_facing": -1},
			{"id": "barista_counter", "x": 765.0, "y": fy, "zh": "点单", "py": "diǎndān", "en": "Order Coffee / Milk Tea", "verb": "ORDER", "kind": "barista"},
			{"id": "book_nook", "x": 1126.0, "y": fy, "zh": "借阅角", "py": "jièyuèjiǎo", "en": "Browse Book Exchange", "verb": "READ", "kind": "inspect"},
		],
	}


func _load_apartment_svg_master() -> Dictionary:
	# Master artboard 1920x1080 scaled 0.6667x -> 1280x720 world units
	var w: float = 1280.0
	var h: float = 720.0
	var fy: float = 538.0
	var base: String = "res://assets/scenes/apartment/"

	_add_static_layer(_bg_layers_root, base + "01_shell.svg", w, h, 0)
	_add_static_layer(_bg_layers_root, base + "02_balcony.svg", w, h, 1)
	_add_static_layer(_bg_layers_root, base + "03_living_dining.svg", w, h, 2)
	_add_static_layer(_bg_layers_root, base + "04_kitchen.svg", w, h, 3)
	_add_static_layer(_bg_layers_root, base + "05_bedroom.svg", w, h, 4)
	_add_static_layer(_fg_layers_root, base + "06_lights.svg", w, h, 0)
	_add_static_layer(_fg_layers_root, base + "07_fg_cutaway.svg", w, h, 4)

	# Dynamic Rice Cooker LED dot overlay on the kitchenette counter!
	_rice_led_dot = ColorRect.new()
	_rice_led_dot.color = Color("#34C759")
	_rice_led_dot.size = Vector2(7.0, 7.0)
	_rice_led_dot.position = Vector2(846.0, 423.0)
	_rice_led_dot.z_index = 6
	_bg_layers_root.add_child(_rice_led_dot)

	# Detailed Penpot Apt 402 Threshold & Door (brass 402 plaque, red eviction notice under sill, warm light strip) + open window!
	_apt_clues_node = _Apartment402Clues.new()
	_apt_clues_node.name = "Apartment402Clues"
	_apt_clues_node.position = Vector2(456.0, fy)
	_apt_clues_node.z_index = 6
	_apt_clues_node.lang_mgr = _lang_mgr
	_apt_clues_node.setup_door(_highlight_mats)
	_bg_layers_root.add_child(_apt_clues_node)

	_using_illustrated_art = true
	_fallback_world.visible = false

	return {
		"title_zh": "402室 · 阳光公寓",
		"title_en": "Apartment 402 · Ginkgo Lane",
		"width": w,
		"floor_y": fy,
		"walk_min_x": 110.0,
		"walk_max_x": 1220.0,
		"platforms": [
			{"x1": 118.0, "x2": 258.0, "y": 468.0, "name": "sofa_top"},
			{"x1": 756.0, "x2": 926.0, "y": 438.0, "name": "kitchen_counter"},
			{"x1": 1044.0, "x2": 1240.0, "y": 472.0, "name": "patchwork_bed"},
		],
		"interactables": [
			{"id": "open_window", "x": 122.0, "y": fy, "zh": "敞开的窗户", "py": "chǎngkāi de chuānghu", "en": "Look Out Over Ginkgo Lane", "verb": "LOOK OUT", "kind": "open_window"},
			{"id": "living_sofa", "x": 188.0, "y": fy, "zh": "沙发", "py": "shāfā", "en": "Sit on Sofa", "verb": "SIT", "kind": "seat", "seat_facing": 1},
			{"id": "retro_tv", "x": 366.0, "y": fy, "zh": "老电视", "py": "lǎo diànshì", "en": "Retro CRT TV", "verb": "WATCH", "kind": "inspect"},
			{"id": "apt_402_door", "x": 478.0, "y": fy, "zh": "402室门", "py": "sì líng èr shì mén", "en": "Apartment 402 Door (Exit to Ginkgo Lane)", "verb": "EXIT", "kind": "door", "target_scene": "street", "spawn_x": 3042.0 if ResourceLoader.exists("res://assets/scenes/street/04_west_buildings.svg") else 482.0},
			{"id": "cupboard", "x": 676.0, "y": fy, "zh": "冰箱 · 生米", "py": "bīngxiāng · shēngmǐ", "en": "Grab Uncooked Rice", "verb": "GRAB RICE", "kind": "cupboard"},
			{"id": "rice_cooker", "x": 848.0, "y": fy, "zh": "电饭锅", "py": "diànfànguō", "en": "Cook / Eat Steamed Rice", "verb": "COOK", "kind": "rice_cooker"},
			{"id": "old_zhou_strongbox", "x": 1105.0, "y": fy, "zh": "老周的锁箱", "py": "Lǎo Zhōu de suǒxiāng", "en": "Old Zhou's Locked Strongbox", "verb": "INSPECT", "kind": "old_zhou_strongbox"},
			{"id": "study_desk", "x": 1165.0, "y": fy, "zh": "书桌", "py": "shūzhuō", "en": "Review Mandarin Notes", "verb": "STUDY", "kind": "inspect"},
			{"id": "bed", "x": 1196.0, "y": fy, "zh": "床", "py": "chuáng", "en": "Take a Cozy Nap (+40 Energy)", "verb": "REST", "kind": "bed"},
		],
	}


func _load_metro_svg_master() -> Dictionary:
	# Underground Chengdu Metro Station Cutaway (1920x1080 @ 0.6667x -> 1280x720)
	var w: float = 1280.0
	var h: float = 720.0
	var fy: float = 554.0
	var base: String = "res://assets/scenes/metro/"

	_add_static_layer(_bg_layers_root, base + "01_shell.svg", w, h, 0)
	_add_static_layer(_bg_layers_root, base + "02_train_psd.svg", w, h, 1)
	_add_static_layer(_bg_layers_root, base + "03_mezzanine_stairs.svg", w, h, 2)
	_add_static_layer(_bg_layers_root, base + "04_elevator_props.svg", w, h, 3)
	_add_static_layer(_bg_layers_root, base + "05_pillars.svg", w, h, 4)
	_add_static_layer(_fg_layers_root, base + "06_lights.svg", w, h, 0)

	# Code-rendered dynamic Chengdu Metro signage (zero text baked in SVG art!)
	var sign_root: Node2D = Node2D.new()
	sign_root.name = "MetroCodeSignage"
	sign_root.z_index = 6
	_bg_layers_root.add_child(sign_root)

	_add_dynamic_sign(sign_root, Rect2(60.0, 192.0, 152.0, 34.0), "sign_metro_platform", "← Platform | Exit A, B →", 9, Color("#F4E19A"))
	_add_dynamic_sign(sign_root, Rect2(830.0, 189.0, 44.0, 34.0), "sign_metro_exit_b", "Exit B", 9, Color("#F4E19A"))
	_add_dynamic_sign(sign_root, Rect2(246.0, 364.0, 94.0, 24.0), "sign_cafe", "FLUENT LIFE", 8, Color("#233240"))
	_add_dynamic_sign(sign_root, Rect2(636.0, 364.0, 94.0, 24.0), "sign_cafe", "FLUENT LIFE", 8, Color("#233240"))
	_add_dynamic_sign(sign_root, Rect2(834.0, 364.0, 94.0, 24.0), "sign_cafe", "FLUENT LIFE", 8, Color("#233240"))
	_add_dynamic_sign(sign_root, Rect2(1061.0, 405.0, 87.0, 22.0), "sign_metro_elevator", "Elevator", 10, Color("#F0F6FA"))

	_using_illustrated_art = true
	_fallback_world.visible = false

	var street_return_x: float = 7450.0 if ResourceLoader.exists("res://assets/scenes/street/04_west_buildings.svg") else 4890.0

	return {
		"title_zh": "流利生活地铁站",
		"title_en": "Fluent Life Metro Station",
		"width": w,
		"floor_y": fy,
		"walk_min_x": 76.0,
		"walk_max_x": 1152.0,
		"platforms": [
			# Hoppable staircase/escalator landings up to the upper Mezzanine Concourse!
			{"x1": 40.0, "x2": 220.0, "y": 468.0, "name": "metro_stairs_low"},
			{"x1": 40.0, "x2": 180.0, "y": 388.0, "name": "metro_stairs_mid"},
			{"x1": 342.0, "x2": 1164.0, "y": 310.0, "name": "metro_mezzanine"},
		],
		"interactables": [
			{"id": "exit_metro_street", "x": 265.0, "y": fy, "zh": "出口 A · 扶梯", "py": "chūkǒu A · fútī", "en": "Ride Escalator Up to Street", "verb": "EXIT", "kind": "door", "target_scene": "street", "spawn_x": street_return_x},
			{"id": "metro_train", "x": 525.0, "y": fy, "zh": "地铁列车", "py": "dìtiě lièchē", "en": "Chengdu Metro Train (Next: 春熙路)", "verb": "LOOK", "kind": "inspect"},
			{"id": "metro_bench_1", "x": 610.0, "y": fy, "zh": "候车座椅", "py": "hòuchē zuòyǐ", "en": "Sit on Platform Bench", "verb": "SIT", "kind": "seat", "seat_facing": 1},
			{"id": "metro_intercom", "x": 715.0, "y": fy, "zh": "求助按钮", "py": "qiúzhù ànniǔ", "en": "Station Help Intercom", "verb": "LOOK", "kind": "inspect"},
			{"id": "metro_bench_2", "x": 815.0, "y": fy, "zh": "候车座椅", "py": "hòuchē zuòyǐ", "en": "Sit on Platform Bench", "verb": "SIT", "kind": "seat", "seat_facing": -1},
			{"id": "panda_poster", "x": 945.0, "y": fy, "zh": "文明乘车", "py": "wénmíng chéngchē", "en": "Panda Courtesy Poster", "verb": "READ", "kind": "inspect"},
			{"id": "metro_elevator", "x": 1105.0, "y": fy, "zh": "无障碍电梯", "py": "wúzhàng'ài diàntī", "en": "Accessibility Elevator", "verb": "LOOK", "kind": "inspect"},
			{"id": "metro_map_upper", "x": 723.0, "y": 310.0, "zh": "地铁路线图", "py": "dìtiě lùxiàntú", "en": "Chengdu Metro Network Map", "verb": "MAP", "kind": "inspect"},
			{"id": "metro_gates_upper", "x": 868.0, "y": 310.0, "zh": "检票闸机", "py": "jiǎnpiào zhájī", "en": "Metro Ticket Turnstiles", "verb": "TAP", "kind": "inspect"},
		],
	}


func set_time_hour(h: float) -> void:
	if _fallback_world != null:
		_fallback_world.time_hour = h


func set_rice_led(col: Color) -> void:
	if _fallback_world != null:
		_fallback_world.set_rice_led(col)
	if _rice_led_dot != null:
		_rice_led_dot.color = col


func rustle_bamboo_at(world_x: float, impulse_vx: float) -> void:
	if _fallback_world != null and _fallback_world.visible:
		_fallback_world.rustle_bamboo_at(world_x, impulse_vx)


func _add_parallax_layer(parent: Node2D, tex_path: String, scroll_x: float, target_w: float, target_h: float, offset_x: float = 0.0) -> void:
	var p2d: Parallax2D = Parallax2D.new()
	p2d.scroll_scale = Vector2(scroll_x, 1.0)
	parent.add_child(p2d)

	var sp: Sprite2D = Sprite2D.new()
	var tex: Texture2D = load(tex_path)
	sp.texture = tex
	sp.centered = false
	sp.position = Vector2(offset_x, 0.0)
	sp.scale = Vector2(target_w / maxf(1.0, float(tex.get_width())), target_h / maxf(1.0, float(tex.get_height())))
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p2d.add_child(sp)


func _add_static_layer(parent: Node2D, tex_path: String, target_w: float, target_h: float, z_ord: int, offset_x: float = 0.0) -> void:
	var sp: Sprite2D = Sprite2D.new()
	var tex: Texture2D = load(tex_path)
	sp.texture = tex
	sp.centered = false
	sp.position = Vector2(offset_x, 0.0)
	sp.z_index = z_ord
	sp.scale = Vector2(target_w / maxf(1.0, float(tex.get_width())), target_h / maxf(1.0, float(tex.get_height())))
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sp)


func _add_sign_label(parent: Node2D, box: Rect2, txt: String, font_sz: int, col: Color, center_v: bool) -> void:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.position = box.position
	lbl.size = box.size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if center_v else VERTICAL_ALIGNMENT_TOP
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.03, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_constant_override("line_spacing", -1)
	parent.add_child(lbl)


func set_language_manager(mgr: Node) -> void:
	_lang_mgr = mgr
	if _lang_mgr != null and not _lang_mgr.item_stage_changed.is_connected(_on_lang_stage_changed):
		_lang_mgr.item_stage_changed.connect(_on_lang_stage_changed)
	refresh_all_dynamic_signs()


func _on_lang_stage_changed(_item_id: String, _new_stage: int) -> void:
	refresh_all_dynamic_signs()


func refresh_all_dynamic_signs() -> void:
	for entry: Dictionary in _dynamic_signs:
		var rtl: RichTextLabel = entry.get("rtl", null)
		if rtl != null and is_instance_valid(rtl):
			var sid: String = str(entry.get("sign_id", ""))
			if _lang_mgr != null and _lang_mgr.has_method("format_sign_bbcode"):
				rtl.text = str(_lang_mgr.call("format_sign_bbcode", sid))
			else:
				rtl.text = "[center]%s[/center]" % str(entry.get("fallback", ""))


func _add_dynamic_sign(parent: Node2D, box: Rect2, sign_id: String, fallback_en: String, font_sz: int, col: Color) -> void:
	var rtl: RichTextLabel = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.scroll_active = false
	rtl.fit_content = false
	rtl.position = box.position
	rtl.size = box.size
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.add_theme_font_size_override("normal_font_size", font_sz)
	rtl.add_theme_color_override("default_color", col)
	rtl.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.03, 0.55))
	rtl.add_theme_constant_override("shadow_offset_x", 1)
	rtl.add_theme_constant_override("shadow_offset_y", 1)
	if _lang_mgr != null and _lang_mgr.has_method("format_sign_bbcode"):
		rtl.text = str(_lang_mgr.call("format_sign_bbcode", sign_id))
	else:
		rtl.text = "[center]%s[/center]" % fallback_en
	parent.add_child(rtl)
	_dynamic_signs.append({"rtl": rtl, "sign_id": sign_id, "fallback": fallback_en})


func set_recorder_led_mode(_mode: String) -> void:
	# Kept as safe no-op hook for IntroSequence after removing floor-mounted recorder prop.
	pass


func set_prop_highlight(prop_id: String) -> void:
	if _active_highlight_id == prop_id:
		return
	if not _active_highlight_id.is_empty() and _highlight_mats.has(_active_highlight_id):
		InteractiveHighlight.set_strength(_highlight_mats[_active_highlight_id], 0.0)
	_active_highlight_id = prop_id
	if not prop_id.is_empty() and _highlight_mats.has(prop_id):
		InteractiveHighlight.set_strength(_highlight_mats[prop_id], 1.0)


class _StreetCase01Props extends Node2D:
	var c_off: float = 2560.0
	var fy: float = 652.0
	var lang_mgr: Node = null
	var _t: float = 0.0
	var _sp_mj_table: Sprite2D = null
	var _sp_cainiao: Sprite2D = null

	func setup(p_c_off: float, p_fy: float, p_lang: Node, hl_map: Dictionary) -> void:
		c_off = p_c_off
		fy = p_fy
		lang_mgr = p_lang

		# 1. Carved Wooden Mahjong Table with Emerald Felt & Porcelain Teacups (x = 1790)
		if ResourceLoader.exists("res://assets/case_01/prop_mahjong_park_table.svg"):
			_sp_mj_table = Sprite2D.new()
			_sp_mj_table.texture = load("res://assets/case_01/prop_mahjong_park_table.svg")
			_sp_mj_table.position = Vector2(1790.0, fy - 42.0)
			_sp_mj_table.scale = Vector2(0.84, 0.84)
			var mat_mj: ShaderMaterial = InteractiveHighlight.attach_to_sprite(_sp_mj_table, 3.6)
			hl_map["mahjong_table"] = [mat_mj]
			add_child(_sp_mj_table)

		# 2. Lineless Smart Parcel Locker mounted flush on the clean plaster wall beside Cainiao Station (x = 2642, clear of storefront!)
		if ResourceLoader.exists("res://assets/case_01/prop_cainiao_counter.svg"):
			_sp_cainiao = Sprite2D.new()
			_sp_cainiao.texture = load("res://assets/case_01/prop_cainiao_counter.svg")
			_sp_cainiao.position = Vector2(2642.0, fy - 91.0)
			_sp_cainiao.scale = Vector2(0.84, 0.84)
			var mat_cn: ShaderMaterial = InteractiveHighlight.attach_to_sprite(_sp_cainiao, 3.4)
			hl_map["cainiao_counter"] = [mat_cn]
			add_child(_sp_cainiao)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# Rising porcelain teacup steam wisps above the Mahjong Park Table (x = 1790)!
		for cup_x: float in [1740.0, 1842.0]:
			for i: int in range(3):
				var p: float = fmod(_t * 0.42 + float(i) * 0.33, 1.0)
				var a: float = sin(PI * p) * 0.36
				draw_circle(Vector2(cup_x + sin(p * TAU + float(i)) * 5.0, fy - 62.0 - p * 32.0), 3.0 + p * 4.5, Color(1.0, 0.98, 0.92, a))

		# Subtle keypad status dot on the wall-mounted Cainiao Locker #52143 (x = 2642)
		var flags: Dictionary = lang_mgr.get("case_flags") if lang_mgr != null else {}
		var led_col: Color = Color("#10B981") if bool(flags.get("cainiao_keypad_cracked", false)) else Color("#F5DF9D")
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.8)
		draw_circle(Vector2(2642.0, fy - 126.0), 8.0, Color(led_col.r, led_col.g, led_col.b, 0.22 * pulse))
		draw_circle(Vector2(2642.0, fy - 126.0), 2.6, led_col)


class _Apartment402Clues extends Node2D:
	var lang_mgr: Node = null
	var _t: float = 0.0
	var _sp_door: Sprite2D = null

	func setup_door(hl_map: Dictionary) -> void:
		if ResourceLoader.exists("res://assets/case_01/prop_apt402_door.svg"):
			# Align pixel-for-pixel to the doorway cutout in 03_living_dining.svg (world x=428..528, y=278.7..506.7)
			# relative to _apt_clues_node at (456, 538): center local=(+22, -142.7), scale=(0.675, 0.827)
			_sp_door = Sprite2D.new()
			_sp_door.texture = load("res://assets/case_01/prop_apt402_door.svg")
			_sp_door.position = Vector2(22.0, -142.7)
			_sp_door.scale = Vector2(0.675, 0.827)
			var mat_door: ShaderMaterial = InteractiveHighlight.attach_to_sprite(_sp_door, 3.6)
			hl_map["apt_402_door"] = [mat_door]
			add_child(_sp_door)

			# Crisp dynamic brass "402" nameplate centered on the top brass plaque (svg y=77 -> local y=-207.2)
			var plaque: Label = Label.new()
			plaque.text = "402"
			plaque.position = Vector2(0.0, -216.2)
			plaque.size = Vector2(44.0, 18.0)
			plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			plaque.add_theme_font_size_override("font_size", 11)
			plaque.add_theme_color_override("font_color", Color("#3A240B"))
			add_child(plaque)

		# Old Zhou's Locked Strongbox inside Apartment 402 (world x=1105 -> local x=+649, resting beside study desk!)
		if ResourceLoader.exists("res://assets/case_01/prop_old_zhou_strongbox.svg"):
			var sp_box: Sprite2D = Sprite2D.new()
			sp_box.name = "OldZhouStrongbox"
			sp_box.texture = load("res://assets/case_01/prop_old_zhou_strongbox.svg")
			sp_box.position = Vector2(649.0, -34.0)
			sp_box.scale = Vector2(0.68, 0.68)
			var mat_box: ShaderMaterial = InteractiveHighlight.attach_to_sprite(sp_box, 3.6)
			hl_map["old_zhou_strongbox"] = [mat_box]
			add_child(sp_box)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# Open Balcony Window Living Connection to Ginkgo Lane below
		var win_x: float = -345.0
		var win_y: float = -196.0
		var breeze: float = sin(_t * 1.45) * 6.0
		draw_polygon(PackedVector2Array([
			Vector2(win_x - 36.0, win_y - 36.0),
			Vector2(win_x + 84.0, win_y - 20.0),
			Vector2(win_x + 210.0, 12.0),
			Vector2(win_x - 30.0, 12.0),
		]), PackedColorArray([
			Color(1.0, 0.84, 0.48, 0.14),
			Color(1.0, 0.84, 0.48, 0.10),
			Color(1.0, 0.84, 0.48, 0.0),
			Color(1.0, 0.84, 0.48, 0.0),
		]))
		var lg_pulse: float = 0.78 + 0.22 * sin(_t * 2.2)
		draw_circle(Vector2(win_x - 10.0, win_y + 42.0), 14.0, Color(1.0, 0.36, 0.20, 0.24 * lg_pulse))
		draw_circle(Vector2(win_x - 10.0, win_y + 42.0), 4.0, Color(1.0, 0.56, 0.32, 0.80 * lg_pulse))
		draw_circle(Vector2(win_x + 36.0, win_y + 58.0), 12.0, Color(1.0, 0.40, 0.22, 0.22 * lg_pulse))
		draw_circle(Vector2(win_x + 36.0, win_y + 58.0), 3.4, Color(1.0, 0.62, 0.36, 0.76 * lg_pulse))
		for li: int in range(3):
			var lp: float = fmod(_t * 0.28 + float(li) * 0.34, 1.0)
			var lx: float = win_x - 42.0 + lp * 124.0 + sin(_t * 2.4 + float(li)) * 6.0
			var ly: float = win_y - 44.0 + lp * 116.0
			draw_circle(Vector2(lx, ly), 3.2, Color(0.96, 0.78, 0.24, sin(PI * lp) * 0.85))
		draw_colored_polygon(PackedVector2Array([
			Vector2(win_x + 76.0, win_y - 84.0),
			Vector2(win_x + 102.0, win_y - 80.0),
			Vector2(win_x + 110.0 + breeze, win_y + 132.0),
			Vector2(win_x + 84.0 + breeze * 0.65, win_y + 136.0),
		]), Color(0.96, 0.90, 0.78, 0.22))
