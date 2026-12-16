extends RefCounted

const CATALOG: Dictionary = {
	# --- DOORS ---
	"door": {
		"name_en": "Single Wood Door",
		"hanzi": "门",
		"pinyin": "mén",
		"brand": "Modern Entry",
		"category": "doors",
		"room": "living",
		"price": 120,
		"solid": true,
		"is_door": true,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#A56D40"), Color("#5C3D28"), Color("#F2EFE9")],
	},
	"archway": {
		"name_en": "Archway",
		"hanzi": "拱门",
		"pinyin": "gǒngmén",
		"brand": "Clean Trim",
		"category": "doors",
		"room": "living",
		"price": 150,
		"solid": false,
		"is_door": true,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#EFECE6"), Color("#8C6239"), Color("#3A404D")],
	},
	"french_door": {
		"name_en": "Double French Door",
		"hanzi": "双开门",
		"pinyin": "shuāngkāimén",
		"brand": "Luxury Patio",
		"category": "doors",
		"room": "cafe",
		"price": 280,
		"solid": true,
		"is_door": true,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#F7F6F2"), Color("#2E3440"), Color("#8D5B3C")],
	},
	# --- WINDOWS ---
	"window_single": {
		"name_en": "Single Window",
		"hanzi": "单窗",
		"pinyin": "dānchuāng",
		"brand": "ClearView",
		"category": "windows",
		"room": "living",
		"price": 95,
		"solid": true,
		"is_door": false,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#F8FAFC"), Color("#334155"), Color("#8B5E3C")],
	},
	"window_wide": {
		"name_en": "Wide Picture Window",
		"hanzi": "落地窗",
		"pinyin": "luòdìchuāng",
		"brand": "Panorama",
		"category": "windows",
		"room": "cafe",
		"price": 220,
		"solid": true,
		"is_door": false,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#334155"), Color("#F8FAFC"), Color("#1B3C87")],
	},
	"window_bay": {
		"name_en": "Bay Window",
		"hanzi": "飘窗",
		"pinyin": "piāochuāng",
		"brand": "Cozy Nook",
		"category": "windows",
		"room": "bedroom",
		"price": 340,
		"solid": true,
		"is_door": false,
		"wall_mounted": true,
		"needs": {},
		"swatches": [Color("#F5F2EB"), Color("#78553A"), Color("#475569")],
	},
	# --- CHINESE FURNITURE & APPLIANCES ---
	"luckin_machine": {
		"name_en": "Luckin Coffee Machine",
		"hanzi": "瑞幸咖啡机",
		"pinyin": "Ruìxìng kāfēijī",
		"brand": "Luckin 瑞幸",
		"category": "furniture",
		"room": "cafe",
		"price": 650,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Energy": 25.0, "Fun": 10.0},
		"swatches": [Color("#1B3C87"), Color("#1E293B"), Color("#B91C1C")],
	},
	"cafe_counter": {
		"name_en": "Café Counter",
		"hanzi": "咖啡吧台",
		"pinyin": "kāfēi bātái",
		"brand": "Luckin Bar",
		"category": "furniture",
		"room": "cafe",
		"price": 420,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Social": 15.0},
		"swatches": [Color("#1B3C87"), Color("#8B5A36"), Color("#374151")],
	},
	"fridge": {
		"name_en": "Haier Fridge",
		"hanzi": "海尔冰箱",
		"pinyin": "Hǎi'ěr bīngxiāng",
		"brand": "Haier 海尔",
		"category": "furniture",
		"room": "kitchen",
		"price": 890,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Hunger": 30.0},
		"swatches": [Color("#E2E8F0"), Color("#475569"), Color("#F8FAFC")],
	},
	"rice_cooker": {
		"name_en": "Midea Rice Cooker",
		"hanzi": "美的电饭煲",
		"pinyin": "Měidì diànfànbāo",
		"brand": "Midea 美的",
		"category": "furniture",
		"room": "kitchen",
		"price": 180,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Hunger": 35.0},
		"swatches": [Color("#FAF7F2"), Color("#FBCFE8"), Color("#CBD5E1")],
	},
	"tea_table": {
		"name_en": "Kung Fu Tea Table",
		"hanzi": "功夫茶桌",
		"pinyin": "gōngfu cházhuō",
		"brand": "茶艺 Tea",
		"category": "furniture",
		"room": "living",
		"price": 320,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Social": 20.0, "Fun": 15.0},
		"swatches": [Color("#8B5A36"), Color("#5C3A21"), Color("#B07D50")],
	},
	"sofa": {
		"name_en": "Living Room Sofa",
		"hanzi": "沙发",
		"pinyin": "shāfā",
		"brand": "Modern Home",
		"category": "furniture",
		"room": "living",
		"price": 540,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Energy": 18.0, "Fun": 12.0},
		"swatches": [Color("#4C8E8A"), Color("#D97757"), Color("#64748B")],
	},
	"bed": {
		"name_en": "Apartment Bed",
		"hanzi": "双人床",
		"pinyin": "shuāngrénchuáng",
		"brand": "Cozy Sleep",
		"category": "furniture",
		"room": "bedroom",
		"price": 780,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Energy": 45.0},
		"swatches": [Color("#4A7CC7"), Color("#6D9B7E"), Color("#D98282")],
	},
	"toilet": {
		"name_en": "Arrow Smart Toilet",
		"hanzi": "箭牌马桶",
		"pinyin": "Jiànpái mǎtǒng",
		"brand": "ARROW 箭牌",
		"category": "furniture",
		"room": "bathroom",
		"price": 460,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Bladder": 50.0},
		"swatches": [Color("#F4F7FA"), Color("#E2E8F0")],
	},
	"sink": {
		"name_en": "Washbasin Sink",
		"hanzi": "洗手台",
		"pinyin": "xǐshǒutái",
		"brand": "ARROW 箭牌",
		"category": "furniture",
		"room": "bathroom",
		"price": 260,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Hygiene": 35.0},
		"swatches": [Color("#CBD5E1"), Color("#D6C6B2"), Color("#475569")],
	},
	"lantern": {
		"name_en": "Red Lantern",
		"hanzi": "红灯笼",
		"pinyin": "hóng dēnglong",
		"brand": "Festival",
		"category": "furniture",
		"room": "outdoor",
		"price": 45,
		"solid": false,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 10.0},
		"swatches": [Color("#DC2626"), Color("#EA580C"), Color("#E11D48")],
	},
	"street_lamp": {
		"name_en": "Street Lamp",
		"hanzi": "路灯",
		"pinyin": "lùdēng",
		"brand": "City Utility",
		"category": "furniture",
		"room": "outdoor",
		"price": 190,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 5.0},
		"swatches": [Color("#374151"), Color("#1E293B"), Color("#6B7280")],
	},
	"tree": {
		"name_en": "Street Tree",
		"hanzi": "行道树",
		"pinyin": "xíngdàoshù",
		"brand": "Urban Green",
		"category": "furniture",
		"room": "outdoor",
		"price": 110,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 8.0},
		"swatches": [Color("#3D8B40"), Color("#65A30D"), Color("#D97706")],
	},
	"shared_bike": {
		"name_en": "Shared Bike",
		"hanzi": "共享单车",
		"pinyin": "gòngxiǎng dānchē",
		"brand": "HelloBike 哈啰",
		"category": "furniture",
		"room": "outdoor",
		"price": 85,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 15.0},
		"swatches": [Color("#2563EB"), Color("#FACC15"), Color("#10B981")],
	},
	"parcel_locker": {
		"name_en": "Hive Box Locker",
		"hanzi": "丰巢快递柜",
		"pinyin": "Fēngcháo kuàidìguì",
		"brand": "Hive Box 丰巢",
		"category": "furniture",
		"room": "outdoor",
		"price": 310,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 12.0, "Social": 10.0},
		"swatches": [Color("#F59E0B"), Color("#E5E7EB"), Color("#334155")],
	},
	"planter": {
		"name_en": "Bamboo Planter",
		"hanzi": "竹子花箱",
		"pinyin": "zhúzi huāxiāng",
		"brand": "Urban Decor",
		"category": "furniture",
		"room": "outdoor",
		"price": 75,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 6.0},
		"swatches": [Color("#6B4F3A"), Color("#475569"), Color("#D6C6B2")],
	},
	"menu_board": {
		"name_en": "Café Menu Board",
		"hanzi": "咖啡菜单牌",
		"pinyin": "kāfēi càidānpái",
		"brand": "Luckin 瑞幸",
		"category": "furniture",
		"room": "cafe",
		"price": 65,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 5.0},
		"swatches": [Color("#1B3C87"), Color("#1E293B"), Color("#78350F")],
	},
	"rug": {
		"name_en": "Woven Area Rug",
		"hanzi": "地毯",
		"pinyin": "dìtǎn",
		"brand": "Cozy Home",
		"category": "furniture",
		"room": "living",
		"price": 90,
		"solid": false,
		"is_door": false,
		"wall_mounted": false,
		"needs": {"Fun": 4.0},
		"swatches": [Color("#D6C6B2"), Color("#93C5FD"), Color("#FCA5A5")],
	},
	"kitchen_cupboard": {
		"name_en": "Kitchen Cupboard",
		"hanzi": "橱柜",
		"pinyin": "chúguì",
		"brand": "Midea Home",
		"category": "furniture",
		"room": "kitchen",
		"price": 240,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {},
		"swatches": [Color("#E7DFD3"), Color("#8B5A36"), Color("#475569")],
	},
	"wall_cabinet": {
		"name_en": "Wall Cabinet",
		"hanzi": "吊柜",
		"pinyin": "diàoguì",
		"brand": "Midea Home",
		"category": "furniture",
		"room": "kitchen",
		"price": 160,
		"solid": false,
		"is_door": false,
		"wall_mounted": true,
		"material": "wood",
		"needs": {},
		"swatches": [Color("#F5F2EB"), Color("#A56D40"), Color("#64748B")],
	},
	"dining_table": {
		"name_en": "Dining Table",
		"hanzi": "餐桌",
		"pinyin": "cānzhuō",
		"brand": "Warm Wood",
		"category": "furniture",
		"room": "kitchen",
		"price": 310,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {"Social": 12.0},
		"swatches": [Color("#8B5A36"), Color("#B07D50"), Color("#4A3525")],
	},
	"stool": {
		"name_en": "Classic Stool",
		"hanzi": "板凳",
		"pinyin": "bǎndèng",
		"brand": "Old Shanghai",
		"category": "furniture",
		"room": "kitchen",
		"price": 45,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"sittable": true,
		"material": "wood",
		"needs": {"Energy": 10.0},
		"swatches": [Color("#A56D40"), Color("#DC2626"), Color("#2563EB")],
	},
	"display_case": {
		"name_en": "Pastry Display Case",
		"hanzi": "甜品展示柜",
		"pinyin": "tiánpǐn zhǎnshìguì",
		"brand": "Luckin Bakery",
		"category": "furniture",
		"room": "cafe",
		"price": 480,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "glass",
		"needs": {"Hunger": 18.0, "Fun": 8.0},
		"swatches": [Color("#E2E8F0"), Color("#1B3C87"), Color("#334155")],
	},
	"bistro_set": {
		"name_en": "Café Bistro Set",
		"hanzi": "咖啡桌椅",
		"pinyin": "kāfēi zhuōyǐ",
		"brand": "Shanghai Café",
		"category": "furniture",
		"room": "cafe",
		"price": 260,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"sittable": true,
		"material": "wood",
		"needs": {"Energy": 14.0, "Social": 15.0},
		"swatches": [Color("#8B5A36"), Color("#1E293B"), Color("#D6C6B2")],
	},
	"pendant_light": {
		"name_en": "Hanging Pendant Light",
		"hanzi": "吊灯",
		"pinyin": "diàodēng",
		"brand": "Warm Brass",
		"category": "furniture",
		"room": "cafe",
		"price": 85,
		"solid": false,
		"is_door": false,
		"wall_mounted": false,
		"material": "glossy_metal",
		"needs": {"Fun": 6.0},
		"swatches": [Color("#F59E0B"), Color("#1E293B"), Color("#E2E8F0")],
	},
	"ac_unit": {
		"name_en": "AC Compressor Unit",
		"hanzi": "空调外机",
		"pinyin": "kōngtiáo wàijī",
		"brand": "Gree 格力",
		"category": "furniture",
		"room": "outdoor",
		"price": 290,
		"solid": false,
		"is_door": false,
		"wall_mounted": true,
		"material": "glossy_metal",
		"needs": {},
		"swatches": [Color("#E2E8F0"), Color("#CBD5E1"), Color("#94A3B8")],
	},
	"security_window": {
		"name_en": "Security Cage Window",
		"hanzi": "防盗窗",
		"pinyin": "fángdàochuāng",
		"brand": "SafeHome",
		"category": "windows",
		"room": "living",
		"price": 175,
		"solid": true,
		"is_door": false,
		"wall_mounted": true,
		"material": "glass",
		"needs": {},
		"swatches": [Color("#CBD5E1"), Color("#334155"), Color("#1B3C87")],
	},
	"nightstand_lamp": {
		"name_en": "Nightstand & Lamp",
		"hanzi": "床头柜台灯",
		"pinyin": "chuángtóuguì táidēng",
		"brand": "Warm Oak",
		"category": "furniture",
		"room": "bedroom",
		"price": 140,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {"Fun": 5.0},
		"swatches": [Color("#D4A574"), Color("#8B5A36"), Color("#E5DDD0")],
	},
	"bookshelf": {
		"name_en": "Oak Bookshelf",
		"hanzi": "书架",
		"pinyin": "shūjià",
		"brand": "Warm Oak",
		"category": "furniture",
		"room": "living",
		"price": 210,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {"Fun": 14.0},
		"swatches": [Color("#D4A574"), Color("#6E472B"), Color("#F5F0E6")],
	},
	"study_desk": {
		"name_en": "Study Desk & Laptop",
		"hanzi": "书桌电脑",
		"pinyin": "shūzhuō diànnǎo",
		"brand": "Studio Home",
		"category": "furniture",
		"room": "bedroom",
		"price": 340,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"sittable": true,
		"material": "wood",
		"needs": {"Fun": 18.0},
		"swatches": [Color("#D4A574"), Color("#8B5A36"), Color("#475569")],
	},
	"coffee_table": {
		"name_en": "Coffee Table",
		"hanzi": "茶几",
		"pinyin": "chájī",
		"brand": "Warm Oak",
		"category": "furniture",
		"room": "living",
		"price": 135,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {"Social": 8.0},
		"swatches": [Color("#D4A574"), Color("#6E472B"), Color("#E7DFD3")],
	},
	"microwave": {
		"name_en": "Microwave Oven",
		"hanzi": "微波炉",
		"pinyin": "wēibōlú",
		"brand": "Midea 美的",
		"category": "furniture",
		"room": "kitchen",
		"price": 150,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "glossy_metal",
		"needs": {"Hunger": 15.0},
		"swatches": [Color("#E2E8F0"), Color("#334155")],
	},
	"shower_tray": {
		"name_en": "Shower Stall",
		"hanzi": "淋浴间",
		"pinyin": "línyùjiān",
		"brand": "ARROW 箭牌",
		"category": "furniture",
		"room": "bathroom",
		"price": 320,
		"solid": false,
		"is_door": false,
		"wall_mounted": false,
		"material": "ceramic",
		"needs": {"Hygiene": 55.0},
		"swatches": [Color("#F8FAFC"), Color("#E2E8F0")],
	},
	"cafe_booth": {
		"name_en": "Café Booth Seating",
		"hanzi": "卡座沙发",
		"pinyin": "kǎzuò shāfā",
		"brand": "Shanghai Café",
		"category": "furniture",
		"room": "cafe",
		"price": 380,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"sittable": true,
		"material": "fabric",
		"needs": {"Energy": 16.0, "Social": 18.0},
		"swatches": [Color("#D6CBB8"), Color("#8B5A36"), Color("#4C8E8A")],
	},
	"stairs": {
		"name_en": "Wooden Stairs",
		"hanzi": "楼梯",
		"pinyin": "lóutī",
		"brand": "Timber Craft",
		"category": "furniture",
		"room": "living",
		"price": 350,
		"solid": true,
		"is_door": false,
		"wall_mounted": false,
		"material": "wood",
		"needs": {},
		"swatches": [Color("#8B5A36"), Color("#D4A574")],
	},
}


static func get_item_data(item_id: String) -> Dictionary:
	return CATALOG.get(item_id, {})


static func get_default_swatch(item_id: String) -> Color:
	var data: Dictionary = get_item_data(item_id)
	var swatches: Array = data.get("swatches", [])
	if swatches.is_empty():
		return Color.WHITE
	return swatches[0]


static func get_material_kind(item_id: String) -> String:
	var data: Dictionary = get_item_data(item_id)
	if data.has("material"):
		return str(data["material"])
	match item_id:
		"luckin_machine", "rice_cooker", "fridge", "parcel_locker", "street_lamp":
			return "glossy_metal"
		"window_single", "window_wide", "window_bay", "french_door":
			return "glass"
		"toilet", "sink":
			return "ceramic"
		"sofa", "bed", "rug":
			return "fabric"
		"tree", "planter":
			return "foliage"
		_:
			return "wood"


static func draw_asset(canvas: CanvasItem, item_id: String, tint: Color, door_progress: float = 0.0, highlighted: bool = false, extra_state: Dictionary = {}) -> void:
	match item_id:
		"door":
			_draw_door(canvas, tint, door_progress, false)
		"archway":
			_draw_archway(canvas, tint)
		"french_door":
			_draw_door(canvas, tint, door_progress, true)
		"window_single":
			_draw_window(canvas, tint, 44.0, false)
		"window_wide":
			_draw_window(canvas, tint, 62.0, false)
		"window_bay":
			_draw_window(canvas, tint, 56.0, true)
		"security_window":
			_draw_security_window(canvas, tint)
		"luckin_machine":
			_draw_luckin_machine(canvas, tint, extra_state)
		"fridge":
			_draw_fridge(canvas, tint, extra_state)
		"rice_cooker":
			_draw_rice_cooker(canvas, tint, extra_state)
		"kitchen_cupboard":
			_draw_kitchen_cupboard(canvas, tint, extra_state)
		"wall_cabinet":
			_draw_wall_cabinet(canvas, tint, extra_state)
		"dining_table":
			_draw_dining_table(canvas, tint)
		"stool":
			_draw_stool(canvas, tint)
		"cafe_counter":
			_draw_cafe_counter(canvas, tint)
		"display_case":
			_draw_display_case(canvas, tint)
		"bistro_set":
			_draw_bistro_set(canvas, tint)
		"pendant_light":
			_draw_pendant_light(canvas, tint, extra_state)
		"ac_unit":
			_draw_ac_unit(canvas, tint)
		"tea_table":
			_draw_tea_table(canvas, tint)
		"sofa":
			_draw_sofa(canvas, tint)
		"bed":
			_draw_bed(canvas, tint)
		"toilet":
			_draw_toilet(canvas, tint)
		"sink":
			_draw_sink(canvas, tint)
		"lantern":
			_draw_lantern(canvas, tint, extra_state)
		"street_lamp":
			_draw_street_lamp(canvas, tint)
		"tree":
			_draw_tree(canvas, tint)
		"shared_bike":
			_draw_shared_bike(canvas, tint)
		"parcel_locker":
			_draw_parcel_locker(canvas, tint)
		"planter":
			_draw_planter(canvas, tint)
		"menu_board":
			_draw_menu_board(canvas, tint)
		"rug":
			_draw_rug(canvas, tint)

	if highlighted:
		canvas.draw_rect(Rect2(-28.0, -28.0, 56.0, 56.0), Color(0.17, 0.49, 0.91, 0.9), false, 2.5)


static func _draw_door(canvas: CanvasItem, tint: Color, door_progress: float, double_leaf: bool) -> void:
	var frame_col: Color = Color("#2C313C")
	var frame_trim: Color = Color("#4B5563")
	var leaf_col: Color = tint
	var leaf_hi: Color = tint.lightened(0.22)
	var knob_col: Color = Color("#F5CE53")
	var shadow_col: Color = Color(0.0, 0.0, 0.0, 0.22)

	# Recessed threshold & static doorframe jambs
	canvas.draw_rect(Rect2(-26.0, -6.0, 52.0, 12.0), Color(0.12, 0.14, 0.18, 0.35))
	canvas.draw_rect(Rect2(-28.0, -8.0, 7.0, 16.0), frame_col)
	canvas.draw_rect(Rect2(21.0, -8.0, 7.0, 16.0), frame_col)
	canvas.draw_rect(Rect2(-27.0, -7.0, 5.0, 14.0), frame_trim)
	canvas.draw_rect(Rect2(22.0, -7.0, 5.0, 14.0), frame_trim)

	if double_leaf:
		var angle: float = -PI * 0.46 * door_progress
		# Swinging floor shadows
		canvas.draw_set_transform(Vector2(-22.0, 0.0) + Vector2(4.0, 6.0), angle, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -3.5, 22.0, 8.0), shadow_col)
		canvas.draw_set_transform(Vector2(22.0, 0.0) + Vector2(4.0, 6.0), -angle, Vector2.ONE)
		canvas.draw_rect(Rect2(-22.0, -3.5, 22.0, 8.0), shadow_col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Hinged leaves
		canvas.draw_set_transform(Vector2(-22.0, 0.0), angle, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -4.0, 22.0, 8.0), leaf_col)
		canvas.draw_rect(Rect2(3.0, -2.0, 16.0, 4.0), Color("#BAE6FD"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		canvas.draw_set_transform(Vector2(22.0, 0.0), -angle, Vector2.ONE)
		canvas.draw_rect(Rect2(-22.0, -4.0, 22.0, 8.0), leaf_col)
		canvas.draw_rect(Rect2(-19.0, -2.0, 16.0, 4.0), Color("#BAE6FD"))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var angle: float = -PI * 0.48 * door_progress
		# Swinging floor shadow
		canvas.draw_set_transform(Vector2(-22.0, 0.0) + Vector2(5.0, 7.0), angle, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -4.0, 44.0, 9.0), shadow_col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Hinged leaf
		canvas.draw_set_transform(Vector2(-22.0, 0.0), angle, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -4.5, 44.0, 9.0), leaf_col.darkened(0.22))
		canvas.draw_rect(Rect2(1.0, -3.5, 42.0, 7.0), leaf_col)
		canvas.draw_rect(Rect2(3.0, -2.0, 38.0, 3.0), leaf_hi)
		canvas.draw_circle(Vector2(37.0, 1.5), 2.5, knob_col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_archway(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -7.0, 7.0, 14.0), tint.darkened(0.25))
	canvas.draw_rect(Rect2(19.0, -7.0, 7.0, 14.0), tint.darkened(0.25))
	canvas.draw_line(Vector2(-22.0, 0.0), Vector2(22.0, 0.0), tint, 4.0)


static func _draw_window(canvas: CanvasItem, tint: Color, width: float, is_bay: bool) -> void:
	var half: float = width * 0.5
	if is_bay:
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(-half, -4.0),
			Vector2(-half + 8.0, 10.0),
			Vector2(half - 8.0, 10.0),
			Vector2(half, -4.0),
		])
		canvas.draw_polyline(pts, tint, 8.0, true)
		canvas.draw_polyline(pts, Color("#7DD3FC"), 4.0, true)
	else:
		canvas.draw_rect(Rect2(-half, -7.0, width, 14.0), tint)
		canvas.draw_rect(Rect2(-half + 3.0, -4.0, width - 6.0, 8.0), Color("#7DD3FC"))
		canvas.draw_line(Vector2(0.0, -7.0), Vector2(0.0, 7.0), tint, 2.5)


static func _draw_security_window(canvas: CanvasItem, tint: Color) -> void:
	# Corrugated rain awning
	canvas.draw_rect(Rect2(-26.0, -14.0, 52.0, 7.0), Color("#2563EB"))
	canvas.draw_rect(Rect2(-26.0, -9.0, 52.0, 2.0), Color("#1E40AF"))
	# Window frame & glass
	canvas.draw_rect(Rect2(-22.0, -7.0, 44.0, 14.0), tint)
	canvas.draw_rect(Rect2(-19.0, -4.0, 38.0, 8.0), Color("#7DD3FC"))
	# Stainless steel Fangdaochuang cage bars
	canvas.draw_rect(Rect2(-24.0, -7.0, 48.0, 16.0), Color("#CBD5E1"), false, 2.0)
	for bx: float in [-14.0, -5.0, 5.0, 14.0]:
		canvas.draw_line(Vector2(bx, -7.0), Vector2(bx, 9.0), Color("#E2E8F0"), 1.6)


static func _draw_luckin_machine(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	canvas.draw_rect(Rect2(-22.0, -20.0, 44.0, 44.0), Color(0.0, 0.0, 0.0, 0.18))
	canvas.draw_rect(Rect2(-22.0, -24.0, 44.0, 44.0), tint)
	canvas.draw_rect(Rect2(-20.0, -22.0, 40.0, 14.0), tint.lightened(0.18))
	canvas.draw_rect(Rect2(-14.0, -2.0, 28.0, 12.0), Color("#E2E8F0"))
	canvas.draw_rect(Rect2(-12.0, 10.0, 24.0, 7.0), Color("#334155"))
	canvas.draw_rect(Rect2(-4.0, 1.0, 8.0, 10.0), Color.WHITE)
	canvas.draw_circle(Vector2(0.0, -15.0), 4.5, Color.WHITE)
	canvas.draw_circle(Vector2(0.0, -15.0), 2.2, tint)
	if bool(extra_state.get("is_brewing", false)):
		var t: float = float(extra_state.get("anim_time", 0.0))
		for i: int in range(3):
			var sy: float = -4.0 - fmod(t * 22.0 + float(i) * 7.0, 20.0)
			var sx: float = sin(t * 5.0 + float(i) * 2.0) * 3.0
			canvas.draw_circle(Vector2(sx, sy), 3.0, Color(1.0, 1.0, 1.0, 0.55))


static func _draw_fridge(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var open_p: float = float(extra_state.get("open_progress", 0.0))
	canvas.draw_rect(Rect2(-20.0, -20.0, 40.0, 44.0), Color(0.0, 0.0, 0.0, 0.22))
	canvas.draw_rect(Rect2(-20.0, -24.0, 40.0, 44.0), tint.darkened(0.18))
	if open_p > 0.05:
		# Interior glow & shelves
		canvas.draw_rect(Rect2(-17.0, -21.0, 34.0, 38.0), Color("#FEF9C3").lerp(Color("#BAE6FD"), 0.35))
		canvas.draw_line(Vector2(-16.0, -8.0), Vector2(16.0, -8.0), Color("#94A3B8"), 2.0)
		canvas.draw_line(Vector2(-16.0, 5.0), Vector2(16.0, 5.0), Color("#94A3B8"), 2.0)
		# Swinging double doors
		var ang: float = open_p * PI * 0.42
		canvas.draw_set_transform(Vector2(-18.0, 18.0), ang, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -38.0, 18.0, 38.0), tint)
		canvas.draw_set_transform(Vector2(18.0, 18.0), -ang, Vector2.ONE)
		canvas.draw_rect(Rect2(-18.0, -38.0, 18.0, 38.0), tint)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_rect(Rect2(-18.0, -22.0, 36.0, 40.0), tint)
		canvas.draw_line(Vector2(0.0, -22.0), Vector2(0.0, 18.0), tint.darkened(0.28), 2.0)
		canvas.draw_rect(Rect2(-5.0, -9.0, 2.5, 14.0), Color("#64748B"))
		canvas.draw_rect(Rect2(2.5, -9.0, 2.5, 14.0), Color("#64748B"))
		canvas.draw_rect(Rect2(-14.0, -16.0, 9.0, 4.0), Color("#2B7DE9"))


static func _draw_rice_cooker(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var lid_p: float = float(extra_state.get("lid_progress", 0.0))
	var is_cooking: bool = bool(extra_state.get("is_cooking", false))
	var has_cooked: bool = bool(extra_state.get("has_cooked_rice", false))
	var has_raw: bool = bool(extra_state.get("has_raw_rice", false))
	var t: float = float(extra_state.get("anim_time", 0.0))

	canvas.draw_circle(Vector2(2.0, 4.0), 17.0, Color(0.0, 0.0, 0.0, 0.20))
	canvas.draw_circle(Vector2(0.0, 0.0), 17.0, tint.darkened(0.16))
	# Inner pot when lid is open
	if lid_p > 0.05:
		canvas.draw_circle(Vector2(0.0, -2.0), 13.0, Color("#334155"))
		if has_cooked or has_raw:
			canvas.draw_circle(Vector2(0.0, -2.0), 10.5, Color("#FFFDF7"))
		# Hinged lid flipped back
		var lid_y: float = -2.0 - lid_p * 14.0
		canvas.draw_circle(Vector2(0.0, lid_y), 13.5, tint.lightened(0.06))
		canvas.draw_circle(Vector2(0.0, lid_y), 7.5, tint.darkened(0.08))
	else:
		canvas.draw_circle(Vector2(0.0, -2.0), 14.0, tint)
		canvas.draw_circle(Vector2(0.0, -2.0), 9.0, tint.darkened(0.08))
		canvas.draw_circle(Vector2(0.0, -8.0), 2.5, Color("#94A3B8")) # Steam vent

	# LED indicator light (Red = cooking, Amber = ready, Green = standby)
	var led_col: Color = Color("#EF4444") if is_cooking else (Color("#F59E0B") if has_cooked else Color("#34C759"))
	canvas.draw_circle(Vector2(0.0, 9.0), 3.0, led_col)

	# 2.5D animated steam particles when cooking or hot
	if is_cooking or has_cooked:
		var count: int = 4 if is_cooking else 2
		for i: int in range(count):
			var phase: float = fmod(t * (18.0 if is_cooking else 10.0) + float(i) * 6.0, 22.0)
			var alpha: float = clampf(1.0 - phase / 22.0, 0.0, 0.65)
			var sx: float = sin(t * 4.0 + float(i) * 1.7) * 4.0
			var sy: float = -10.0 - phase
			canvas.draw_circle(Vector2(sx, sy), 2.5 + phase * 0.1, Color(1.0, 1.0, 1.0, alpha))


static func _draw_kitchen_cupboard(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var open_p: float = float(extra_state.get("open_progress", 0.0))
	canvas.draw_rect(Rect2(-24.0, -16.0, 48.0, 38.0), Color(0.0, 0.0, 0.0, 0.20))
	canvas.draw_rect(Rect2(-24.0, -20.0, 48.0, 38.0), tint.darkened(0.18))
	canvas.draw_rect(Rect2(-22.0, -18.0, 44.0, 16.0), Color("#F8FAFC")) # Countertop
	# Cupboard front doors
	if open_p > 0.05:
		canvas.draw_rect(Rect2(-20.0, -2.0, 40.0, 18.0), Color("#1E293B"))
		canvas.draw_rect(Rect2(-16.0, 2.0, 12.0, 10.0), Color("#FAF7F2")) # Rice bag inside
		var ang: float = open_p * PI * 0.42
		canvas.draw_set_transform(Vector2(-22.0, 18.0), ang, Vector2.ONE)
		canvas.draw_rect(Rect2(0.0, -18.0, 21.0, 18.0), tint)
		canvas.draw_set_transform(Vector2(22.0, 18.0), -ang, Vector2.ONE)
		canvas.draw_rect(Rect2(-21.0, -18.0, 21.0, 18.0), tint)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_rect(Rect2(-22.0, -2.0, 21.0, 18.0), tint)
		canvas.draw_rect(Rect2(1.0, -2.0, 21.0, 18.0), tint)
		canvas.draw_rect(Rect2(-4.0, 3.0, 2.0, 7.0), Color("#64748B"))
		canvas.draw_rect(Rect2(2.0, 3.0, 2.0, 7.0), Color("#64748B"))


static func _draw_wall_cabinet(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var open_p: float = float(extra_state.get("open_progress", 0.0))
	canvas.draw_rect(Rect2(-22.0, -8.0, 44.0, 16.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-22.0, -10.0, 44.0, 16.0), tint.darkened(0.16))
	if open_p > 0.05:
		canvas.draw_rect(Rect2(-20.0, -8.0, 40.0, 12.0), Color("#1E293B"))
	else:
		canvas.draw_rect(Rect2(-20.0, -8.0, 19.0, 12.0), tint)
		canvas.draw_rect(Rect2(1.0, -8.0, 19.0, 12.0), tint)
		canvas.draw_circle(Vector2(-3.0, -2.0), 1.5, Color("#94A3B8"))
		canvas.draw_circle(Vector2(3.0, -2.0), 1.5, Color("#94A3B8"))


static func _draw_dining_table(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-24.0, -18.0, 48.0, 40.0), Color(0.0, 0.0, 0.0, 0.20))
	# Legs
	for lx: float in [-21.0, 15.0]:
		for ly: float in [-18.0, 12.0]:
			canvas.draw_rect(Rect2(lx, ly, 6.0, 8.0), tint.darkened(0.35))
	# Tabletop
	canvas.draw_rect(Rect2(-24.0, -22.0, 48.0, 38.0), tint.darkened(0.15))
	canvas.draw_rect(Rect2(-22.0, -20.0, 44.0, 34.0), tint)
	canvas.draw_rect(Rect2(-18.0, -16.0, 36.0, 26.0), tint.lightened(0.08), false, 1.5)
	# Bowls & chopsticks
	canvas.draw_circle(Vector2(-8.0, -4.0), 4.5, Color("#F8FAFC"))
	canvas.draw_circle(Vector2(8.0, 2.0), 4.5, Color("#F8FAFC"))
	canvas.draw_circle(Vector2(0.0, -10.0), 5.5, Color("#FEF3C7"))


static func _draw_stool(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_circle(Vector2(2.0, 4.0), 13.0, Color(0.0, 0.0, 0.0, 0.20))
	canvas.draw_rect(Rect2(-10.0, -8.0, 20.0, 16.0), tint.darkened(0.25))
	canvas.draw_circle(Vector2(0.0, -2.0), 11.0, tint)
	canvas.draw_circle(Vector2(0.0, -3.0), 7.5, tint.lightened(0.14))
	canvas.draw_rect(Rect2(-4.0, -4.5, 8.0, 3.0), tint.darkened(0.28))


static func _draw_display_case(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -18.0, 52.0, 40.0), Color(0.0, 0.0, 0.0, 0.22))
	canvas.draw_rect(Rect2(-26.0, -22.0, 52.0, 40.0), tint.darkened(0.22))
	# Chilled glass display interior
	canvas.draw_rect(Rect2(-23.0, -19.0, 46.0, 28.0), Color("#E0F2FE"))
	canvas.draw_rect(Rect2(-23.0, -5.0, 46.0, 2.0), Color("#94A3B8"))
	# Pastries & boba cups on shelves
	canvas.draw_circle(Vector2(-14.0, -12.0), 4.0, Color("#F59E0B"))
	canvas.draw_circle(Vector2(-2.0, -12.0), 4.0, Color("#F472B6"))
	canvas.draw_circle(Vector2(10.0, -12.0), 4.0, Color("#FBBF24"))
	canvas.draw_rect(Rect2(-16.0, -1.0, 7.0, 8.0), Color("#FDE68A"))
	canvas.draw_rect(Rect2(-4.0, -1.0, 7.0, 8.0), Color("#A7F3D0"))
	canvas.draw_rect(Rect2(8.0, -1.0, 7.0, 8.0), Color("#FBCFE8"))
	# Specular glass highlight streak
	canvas.draw_line(Vector2(-18.0, -18.0), Vector2(-6.0, 6.0), Color(1.0, 1.0, 1.0, 0.55), 3.0)
	canvas.draw_line(Vector2(2.0, -18.0), Vector2(12.0, 2.0), Color(1.0, 1.0, 1.0, 0.35), 2.0)


static func _draw_bistro_set(canvas: CanvasItem, tint: Color) -> void:
	# Two chairs
	canvas.draw_circle(Vector2(-18.0, 2.0), 9.0, Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_circle(Vector2(-18.0, 0.0), 8.5, tint.darkened(0.2))
	canvas.draw_circle(Vector2(18.0, 2.0), 9.0, Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_circle(Vector2(18.0, 0.0), 8.5, tint.darkened(0.2))
	# Round bistro table
	canvas.draw_circle(Vector2(2.0, 4.0), 15.0, Color(0.0, 0.0, 0.0, 0.22))
	canvas.draw_circle(Vector2(0.0, 0.0), 15.0, tint.darkened(0.18))
	canvas.draw_circle(Vector2(0.0, -2.0), 13.5, tint)
	# Coffee cup & saucer
	canvas.draw_circle(Vector2(-3.0, -3.0), 3.5, Color.WHITE)
	canvas.draw_circle(Vector2(-3.0, -3.0), 1.8, Color("#78350F"))
	canvas.draw_circle(Vector2(5.0, 1.0), 3.0, Color("#FDE68A"))


static func _draw_pendant_light(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var sway: float = float(extra_state.get("sway_angle", 0.0))
	canvas.draw_set_transform(Vector2.ZERO, sway, Vector2.ONE)
	canvas.draw_circle(Vector2(0.0, 0.0), 22.0, Color(1.0, 0.85, 0.5, 0.20))
	canvas.draw_line(Vector2(0.0, -18.0), Vector2(0.0, -4.0), Color("#334155"), 2.0)
	canvas.draw_circle(Vector2(0.0, 0.0), 10.0, tint)
	canvas.draw_circle(Vector2(0.0, 2.0), 5.5, Color("#FEF3C7"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_ac_unit(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-18.0, -8.0, 36.0, 20.0), Color(0.0, 0.0, 0.0, 0.20))
	canvas.draw_rect(Rect2(-17.0, -10.0, 34.0, 20.0), tint)
	canvas.draw_rect(Rect2(-17.0, -10.0, 34.0, 20.0), Color("#64748B"), false, 1.5)
	canvas.draw_circle(Vector2(-6.0, 0.0), 6.5, Color("#334155"))
	canvas.draw_line(Vector2(-12.0, 0.0), Vector2(0.0, 0.0), Color("#94A3B8"), 1.3)
	canvas.draw_line(Vector2(-6.0, -6.0), Vector2(-6.0, 6.0), Color("#94A3B8"), 1.3)
	canvas.draw_line(Vector2(17.0, 2.0), Vector2(22.0, 2.0), Color("#D97706"), 2.5)


static func _draw_cafe_counter(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -18.0, 52.0, 38.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-26.0, -22.0, 52.0, 38.0), tint)
	canvas.draw_rect(Rect2(-24.0, -20.0, 48.0, 22.0), Color("#DFC3A0"))
	canvas.draw_rect(Rect2(-16.0, -14.0, 14.0, 10.0), Color("#1E293B"))
	canvas.draw_circle(Vector2(12.0, -9.0), 4.5, Color.WHITE)


static func _draw_tea_table(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-24.0, -18.0, 48.0, 38.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-24.0, -22.0, 48.0, 38.0), tint.darkened(0.2))
	canvas.draw_rect(Rect2(-21.0, -19.0, 42.0, 32.0), tint)
	canvas.draw_rect(Rect2(-12.0, -10.0, 24.0, 16.0), tint.darkened(0.35))
	canvas.draw_circle(Vector2(-3.0, -2.0), 5.0, Color("#B4533C"))
	canvas.draw_circle(Vector2(7.0, -4.0), 3.0, Color("#A7F3D0"))
	canvas.draw_circle(Vector2(7.0, 3.0), 3.0, Color("#A7F3D0"))


static func _draw_sofa(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -16.0, 52.0, 36.0), Color(0.0, 0.0, 0.0, 0.18))
	canvas.draw_rect(Rect2(-26.0, -20.0, 52.0, 36.0), tint.darkened(0.18))
	canvas.draw_rect(Rect2(-20.0, -10.0, 40.0, 20.0), tint)
	canvas.draw_rect(Rect2(-24.0, -18.0, 48.0, 9.0), tint.darkened(0.28))
	canvas.draw_rect(Rect2(-26.0, -14.0, 7.0, 26.0), tint.darkened(0.28))
	canvas.draw_rect(Rect2(19.0, -14.0, 7.0, 26.0), tint.darkened(0.28))


static func _draw_bed(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -22.0, 52.0, 48.0), Color(0.0, 0.0, 0.0, 0.18))
	canvas.draw_rect(Rect2(-26.0, -26.0, 52.0, 48.0), Color("#6B4F3A"))
	canvas.draw_rect(Rect2(-23.0, -20.0, 46.0, 38.0), Color("#F8FAFC"))
	canvas.draw_rect(Rect2(-23.0, -2.0, 46.0, 20.0), tint)
	canvas.draw_rect(Rect2(-19.0, -18.0, 16.0, 10.0), Color("#E2E8F0"))
	canvas.draw_rect(Rect2(3.0, -18.0, 16.0, 10.0), Color("#E2E8F0"))


static func _draw_toilet(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-14.0, -20.0, 28.0, 42.0), Color(0.0, 0.0, 0.0, 0.14))
	canvas.draw_rect(Rect2(-13.0, -22.0, 26.0, 12.0), tint.darkened(0.08))
	canvas.draw_circle(Vector2(0.0, 3.0), 13.0, tint)
	canvas.draw_circle(Vector2(0.0, 4.0), 7.5, tint.darkened(0.14))
	canvas.draw_rect(Rect2(6.0, -18.0, 4.0, 4.0), Color("#2B7DE9"))


static func _draw_sink(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-22.0, -18.0, 44.0, 36.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-22.0, -20.0, 44.0, 34.0), tint)
	canvas.draw_rect(Rect2(-14.0, -12.0, 28.0, 20.0), Color("#F8FAFC"))
	canvas.draw_circle(Vector2(0.0, -2.0), 3.5, Color("#94A3B8"))
	canvas.draw_rect(Rect2(-2.5, -16.0, 5.0, 9.0), Color("#64748B"))


static func _draw_lantern(canvas: CanvasItem, tint: Color, extra_state: Dictionary = {}) -> void:
	var sway: float = float(extra_state.get("sway_angle", 0.0))
	canvas.draw_set_transform(Vector2.ZERO, sway, Vector2.ONE)
	canvas.draw_circle(Vector2(0.0, 0.0), 22.0, Color(tint.r, tint.g, tint.b, 0.22))
	canvas.draw_rect(Rect2(-5.0, -16.0, 10.0, 3.5), Color("#F5C542"))
	canvas.draw_circle(Vector2(0.0, 0.0), 12.0, tint)
	canvas.draw_circle(Vector2(-3.0, -3.0), 5.0, tint.lightened(0.25))
	canvas.draw_rect(Rect2(-4.0, 11.0, 8.0, 3.5), Color("#F5C542"))
	canvas.draw_line(Vector2(0.0, 14.5), Vector2(0.0, 22.0), Color("#F5C542"), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_street_lamp(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_circle(Vector2(0.0, -4.0), 24.0, Color(1.0, 0.9, 0.6, 0.18))
	canvas.draw_circle(Vector2(2.0, 4.0), 10.0, Color(0.0, 0.0, 0.0, 0.22))
	canvas.draw_circle(Vector2(0.0, 0.0), 7.0, tint)
	canvas.draw_circle(Vector2(0.0, -4.0), 9.0, Color("#FDE68A"))
	canvas.draw_circle(Vector2(0.0, -4.0), 5.0, Color("#FFFBEB"))


static func _draw_tree(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_circle(Vector2(4.0, 5.0), 24.0, Color(0.0, 0.0, 0.0, 0.18))
	canvas.draw_circle(Vector2(0.0, 0.0), 22.0, tint.darkened(0.18))
	canvas.draw_circle(Vector2(-3.0, -3.0), 17.0, tint)
	canvas.draw_circle(Vector2(5.0, -5.0), 12.0, tint.lightened(0.18))


static func _draw_shared_bike(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-20.0, -6.0, 40.0, 14.0), Color(0.0, 0.0, 0.0, 0.14))
	canvas.draw_circle(Vector2(-13.0, 2.0), 7.5, Color("#1F2937"))
	canvas.draw_circle(Vector2(-13.0, 2.0), 4.0, Color("#E5E7EB"))
	canvas.draw_circle(Vector2(13.0, 2.0), 7.5, Color("#1F2937"))
	canvas.draw_circle(Vector2(13.0, 2.0), 4.0, Color("#E5E7EB"))
	canvas.draw_line(Vector2(-13.0, 2.0), Vector2(0.0, -4.0), tint, 3.0, true)
	canvas.draw_line(Vector2(0.0, -4.0), Vector2(13.0, 2.0), tint, 3.0, true)
	canvas.draw_line(Vector2(10.0, -10.0), Vector2(13.0, 2.0), Color("#334155"), 2.5, true)
	canvas.draw_rect(Rect2(7.0, -12.0, 7.0, 4.0), Color("#111827")) # Basket
	canvas.draw_rect(Rect2(-4.0, -7.0, 6.0, 3.0), Color("#111827")) # Seat


static func _draw_parcel_locker(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-26.0, -18.0, 52.0, 38.0), Color(0.0, 0.0, 0.0, 0.18))
	canvas.draw_rect(Rect2(-26.0, -22.0, 52.0, 38.0), Color("#334155"))
	canvas.draw_rect(Rect2(-24.0, -20.0, 48.0, 34.0), tint)
	canvas.draw_rect(Rect2(-20.0, -16.0, 18.0, 26.0), tint.darkened(0.12))
	canvas.draw_rect(Rect2(2.0, -16.0, 18.0, 12.0), Color("#1E293B")) # Touch screen
	canvas.draw_rect(Rect2(2.0, -2.0, 18.0, 12.0), tint.darkened(0.12))


static func _draw_planter(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-24.0, -12.0, 48.0, 26.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-24.0, -15.0, 48.0, 26.0), tint)
	canvas.draw_rect(Rect2(-20.0, -11.0, 40.0, 18.0), Color("#3F2E21"))
	for bx: float in [-12.0, 0.0, 12.0]:
		canvas.draw_circle(Vector2(bx, -3.0), 8.0, Color("#2E7D32"))
		canvas.draw_circle(Vector2(bx - 2.0, -5.0), 5.0, Color("#4CAF50"))


static func _draw_menu_board(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-15.0, -14.0, 30.0, 32.0), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(-15.0, -18.0, 30.0, 32.0), tint)
	canvas.draw_rect(Rect2(-11.0, -14.0, 22.0, 22.0), Color("#1E293B"))
	canvas.draw_line(Vector2(-7.0, -8.0), Vector2(7.0, -8.0), Color("#F8FAFC"), 2.0)
	canvas.draw_line(Vector2(-7.0, -2.0), Vector2(5.0, -2.0), Color("#93C5FD"), 2.0)
	canvas.draw_line(Vector2(-7.0, 4.0), Vector2(6.0, 4.0), Color("#FDE68A"), 2.0)


static func _draw_rug(canvas: CanvasItem, tint: Color) -> void:
	canvas.draw_rect(Rect2(-28.0, -24.0, 56.0, 48.0), tint)
	canvas.draw_rect(Rect2(-24.0, -20.0, 48.0, 40.0), tint.lightened(0.14), false, 2.0)
