extends Node2D
## Fluent Life 2D — Side-Scrolling Cozy Mandarin Life-Sim Vertical Slice
## 3 connected Shanghai scenes (Apartment <-> Street <-> Sip & Stroll Café),
## autonomous NPCs with floating Mandarin bubbles, Persona-style HUD, and DialoguePanel.

const SideCharacter2D = preload("res://scripts/side_character_2d.gd")
const SideSceneBuilder = preload("res://scripts/side_scene_builder.gd")
const SideHUD = preload("res://scripts/side_hud.gd")
const DialoguePanel = preload("res://scripts/dialogue_panel.gd")
const WorldClock = preload("res://scripts/world_clock.gd")

const NPCS_DATA_PATH: String = "res://data/npcs.json"
const PLAYER_PORTRAIT: String = "res://assets/portraits/main_portrait.png"
const BARISTA_PORTRAIT: String = "res://assets/portraits/barista_portrait.png"

const PLAYER_SPEED: float = 340.0
const INTERACT_RANGE_PX: float = 115.0

var _bg_root: Node2D
var _mid_root: Node2D
var _fg_root: Node2D
var _camera: Camera2D
var _player: SideCharacter2D
var _barista: SideCharacter2D = null
var _hud: SideHUD
var _dialogue: DialoguePanel
var _world_clock: WorldClock

var _current_scene_id: String = "apartment"
var _scene_meta: Dictionary = {}
var _is_transitioning: bool = false

var _walk_target_x: float = -1.0
var _walk_done_cb: Callable = Callable()

var _money_rmb: int = 120
var _energy: float = 85.0
var _rice_state: String = "idle" # idle | cooking | cooked
var _rice_timer: float = 0.0
var _objectives_done: Dictionary = {}

var _npc_defs: Array[Dictionary] = []
var _npc_affinity: Dictionary = {}
var _cafe_npcs: Array[Dictionary] = [] # [{def, node, state, target_x, timer, bubble_timer, seat_x, seat_facing, bubble_idx}]

var _nearest_target: Dictionary = {} # {type: "prop"|"npc", data: ...}
var _active_dialogue_kind: String = "" # "barista" | "npc"
var _active_npc_entry: Dictionary = {}


func _ready() -> void:
	_bg_root = Node2D.new()
	_bg_root.name = "BackgroundLayer"
	_bg_root.z_index = 0
	add_child(_bg_root)

	_mid_root = Node2D.new()
	_mid_root.name = "CharactersLayer"
	_mid_root.z_index = 5
	add_child(_mid_root)

	_fg_root = Node2D.new()
	_fg_root.name = "ForegroundLayer"
	_fg_root.z_index = 10
	add_child(_fg_root)

	_player = SideCharacter2D.new()
	_player.setup("player", "res://assets/sprites/player/", 254.0, 1)
	_player.z_index = 2
	_mid_root.add_child(_player)

	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_right = int(SideSceneBuilder.SCENE_WIDTH)
	_camera.limit_top = 0
	_camera.limit_bottom = int(SideSceneBuilder.SCENE_HEIGHT)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	add_child(_camera)
	_camera.make_current()

	_world_clock = WorldClock.new()
	_world_clock.name = "WorldClock"
	add_child(_world_clock)
	_world_clock.minute_changed.connect(_on_clock_minute)

	_hud = SideHUD.new()
	_hud.name = "SideHUD"
	add_child(_hud)
	_hud.set_money(_money_rmb)
	_hud.set_energy(_energy)
	_hud.speed_toggled.connect(func() -> void:
		var spd: float = _world_clock.cycle_speed()
		_hud.set_speed(spd)
		_hud.show_toast("Clock Speed: %d×" % int(spd), 1.4)
	)
	_hud.drink_ordered.connect(func(h: String, p: String, en: String) -> void:
		_energy = minf(100.0, _energy + 18.0)
		_hud.set_energy(_energy)
		_hud.show_toast("Mobile Order: %s [%s] — %s (+18 Energy)" % [h, p, en], 3.0)
	)

	_dialogue = DialoguePanel.new()
	_dialogue.name = "DialoguePanel"
	add_child(_dialogue)
	_dialogue.set_left_portrait(PLAYER_PORTRAIT)
	_dialogue.visible = false
	_dialogue.choice_selected.connect(_on_dialogue_choice)
	_dialogue.closed.connect(_close_dialogue)

	_load_npc_defs()
	_load_scene("apartment", 520.0)
	_on_clock_minute(_world_clock.day_idx, _world_clock.hour, _world_clock.minute)
	_hud.show_toast("欢迎来到上海! A/D or Click to walk · [F] Interact · [Tab] Vocab Phone", 4.5)


func _load_npc_defs() -> void:
	_npc_defs.clear()
	if not FileAccess.file_exists(NPCS_DATA_PATH):
		return
	var f: FileAccess = FileAccess.open(NPCS_DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for item: Variant in (parsed as Dictionary).get("npcs", []):
			if item is Dictionary:
				var d: Dictionary = item
				_npc_defs.append(d)
				_npc_affinity[str(d.get("id", ""))] = 20


func _load_scene(scene_id: String, spawn_x: float) -> void:
	_close_dialogue()
	_clear_scene_characters()
	_current_scene_id = scene_id
	_scene_meta = SideSceneBuilder.build_scene(scene_id, _bg_root, _fg_root)

	var floor_y: float = float(_scene_meta.get("floor_y", SideSceneBuilder.FLOOR_Y))
	_player.set_sitting(false)
	_player.position = Vector2(clampf(spawn_x, float(_scene_meta.get("walk_min_x", 120.0)), float(_scene_meta.get("walk_max_x", 1800.0))), floor_y)
	_walk_target_x = -1.0
	_walk_done_cb = Callable()

	_camera.position = Vector2(_player.position.x, 360.0)
	_hud.set_location(str(_scene_meta.get("title_zh", "")), str(_scene_meta.get("title_en", "")))
	_apply_sky_tint()

	if scene_id == "cafe":
		_spawn_cafe_cast(floor_y)
	elif scene_id == "street":
		_spawn_street_strollers(floor_y)


func _clear_scene_characters() -> void:
	if _barista != null and is_instance_valid(_barista):
		_barista.queue_free()
	_barista = null
	for entry: Dictionary in _cafe_npcs:
		var n: SideCharacter2D = entry.get("node", null)
		if n != null and is_instance_valid(n):
			n.queue_free()
	_cafe_npcs.clear()


func _spawn_cafe_cast(floor_y: float) -> void:
	# Barista behind the foreground counter (z_index = 1 < fg_root z_index = 10)
	_barista = SideCharacter2D.new()
	_barista.setup("barista", "res://assets/sprites/barista/", 238.0, 1)
	_barista.position = Vector2(680.0, floor_y - 36.0)
	_barista.z_index = -1
	_mid_root.add_child(_barista)

	var seats: Array = _scene_meta.get("npc_seats", [])
	for i: int in range(_npc_defs.size()):
		var def: Dictionary = _npc_defs[i]
		var npc: SideCharacter2D = SideCharacter2D.new()
		npc.setup(str(def.get("id", "npc")), str(def.get("sprite_dir", "")), 244.0, 1)
		npc.z_index = 1
		_mid_root.add_child(npc)

		var seat: Dictionary = seats[i % seats.size()] if not seats.is_empty() else {"x": 1300.0 + float(i) * 320.0, "facing": -1}
		if i == 0:
			# First NPC (Lin Xiao) starts walking in to order so you watch the live routine!
			npc.position = Vector2(240.0, floor_y)
			npc.show_speech_bubble(str(def.get("bubbles", {}).get("entering", {}).get("zh", "你好！")), str(def.get("bubbles", {}).get("entering", {}).get("py", "")), 3.6)
			_cafe_npcs.append({
				"def": def, "node": npc, "state": "to_counter",
				"target_x": 635.0, "timer": 0.0, "bubble_timer": 4.0,
				"seat_x": float(seat["x"]), "seat_facing": int(seat["facing"]), "bubble_idx": 0,
			})
		else:
			# Second NPC (Uncle Chen) is already relaxing at a table with his hot Americano!
			npc.position = Vector2(float(seat["x"]), floor_y)
			npc.set_held_item(str(def.get("favorite_drink", "coffee")))
			npc.set_sitting(true, int(seat["facing"]))
			_cafe_npcs.append({
				"def": def, "node": npc, "state": "sitting",
				"target_x": float(seat["x"]), "timer": 38.0, "bubble_timer": 5.5,
				"seat_x": float(seat["x"]), "seat_facing": int(seat["facing"]), "bubble_idx": 0,
			})


func _spawn_street_strollers(floor_y: float) -> void:
	# Show a neighbor strolling casually along the Shanghai sidewalk
	if _npc_defs.size() >= 2:
		var def: Dictionary = _npc_defs[1]
		var npc: SideCharacter2D = SideCharacter2D.new()
		npc.setup(str(def.get("id", "neighbor")), str(def.get("sprite_dir", "")), 244.0, 1)
		npc.position = Vector2(820.0, floor_y)
		npc.z_index = 1
		_mid_root.add_child(npc)
		_cafe_npcs.append({
			"def": def, "node": npc, "state": "stroll",
			"target_x": 1340.0, "timer": 0.0, "bubble_timer": 4.5,
			"seat_x": 820.0, "seat_facing": 1, "bubble_idx": 0,
		})


func _process(delta: float) -> void:
	if _rice_state == "cooking":
		_rice_timer += delta
		if _rice_timer >= 3.5:
			_rice_state = "cooked"
			_hud.show_toast("米饭熟了! Rice is ready — interact with the Rice Cooker (电饭锅) to eat!", 3.8)
			_update_rice_cooker_led()

	# Gentle cozy energy drain (~14 min from 100 -> 0)
	_energy = maxf(0.0, _energy - 0.11 * delta)
	_hud.set_energy(_energy)

	if not _is_transitioning:
		_update_player_movement(delta)
		_update_npcs(delta)
		_update_nearest_target()

	# Smooth horizontal camera follow + gentle vertical lift when DialoguePanel is open
	var target_cam_y: float = 420.0 if _dialogue.visible else 360.0
	_camera.position = _camera.position.lerp(Vector2(_player.position.x, target_cam_y), minf(1.0, 8.0 * delta))

	# Auto-close dialogue if walking far away from speaker
	if _dialogue.visible:
		var speaker_x: float = 680.0
		if _active_dialogue_kind == "npc" and _active_npc_entry.has("node"):
			var n: SideCharacter2D = _active_npc_entry["node"]
			if is_instance_valid(n):
				speaker_x = n.position.x
		if absf(_player.position.x - speaker_x) > 360.0:
			_close_dialogue()


func _update_player_movement(delta: float) -> void:
	var move_dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		move_dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		move_dir += 1.0

	var min_x: float = float(_scene_meta.get("walk_min_x", 120.0))
	var max_x: float = float(_scene_meta.get("walk_max_x", 1800.0))

	if absf(move_dir) > 0.01:
		if _player.is_sitting:
			_player.set_sitting(false)
		_walk_target_x = -1.0
		_walk_done_cb = Callable()
		_player.position.x = clampf(_player.position.x + move_dir * PLAYER_SPEED * delta, min_x, max_x)
		_player.set_facing(1 if move_dir > 0.0 else -1)
		_player.set_moving(true)
	elif _walk_target_x >= 0.0:
		var dx: float = _walk_target_x - _player.position.x
		var step: float = PLAYER_SPEED * delta
		if absf(dx) <= maxf(8.0, step):
			_player.position.x = clampf(_walk_target_x, min_x, max_x)
			_walk_target_x = -1.0
			_player.set_moving(false)
			if _walk_done_cb.is_valid():
				var cb: Callable = _walk_done_cb
				_walk_done_cb = Callable()
				cb.call()
		else:
			var s: float = signf(dx)
			_player.position.x = clampf(_player.position.x + s * step, min_x, max_x)
			_player.set_facing(1 if s > 0.0 else -1)
			_player.set_moving(true)
	else:
		_player.set_moving(false)


func _update_npcs(delta: float) -> void:
	var spd_mult: float = _world_clock.speed_multiplier if _world_clock != null else 1.0
	var eff_delta: float = delta * spd_mult

	for entry: Dictionary in _cafe_npcs:
		var npc: SideCharacter2D = entry["node"]
		if not is_instance_valid(npc):
			continue
		if _dialogue.visible and _active_dialogue_kind == "npc" and _active_npc_entry == entry:
			npc.set_moving(false)
			continue

		var def: Dictionary = entry["def"]
		var bubbles: Dictionary = def.get("bubbles", {})
		var st: String = str(entry["state"])
		var speed: float = 165.0

		match st:
			"to_counter":
				if _move_npc_toward(npc, float(entry["target_x"]), speed * eff_delta):
					npc.set_facing(1)
					entry["state"] = "ordering"
					entry["timer"] = 3.2
					var ob: Dictionary = bubbles.get("ordering", {})
					npc.show_speech_bubble(str(ob.get("zh", "你好！")), str(ob.get("py", "")), 3.6)
			"ordering":
				entry["timer"] = float(entry["timer"]) - eff_delta
				if float(entry["timer"]) <= 0.0:
					npc.set_held_item(str(def.get("favorite_drink", "coffee")))
					var rb: Dictionary = bubbles.get("received", {})
					npc.show_speech_bubble(str(rb.get("zh", "谢谢！")), str(rb.get("py", "")), 3.0)
					entry["state"] = "to_seat"
					entry["target_x"] = float(entry["seat_x"])
			"to_seat":
				if _move_npc_toward(npc, float(entry["target_x"]), speed * eff_delta):
					npc.set_sitting(true, int(entry["seat_facing"]))
					entry["state"] = "sitting"
					entry["timer"] = 45.0
					entry["bubble_timer"] = 4.5
			"sitting":
				entry["bubble_timer"] = float(entry["bubble_timer"]) - delta
				if float(entry["bubble_timer"]) <= 0.0:
					entry["bubble_timer"] = 9.5
					var s_arr: Array = bubbles.get("sitting", [])
					if not s_arr.is_empty():
						var idx: int = int(entry["bubble_idx"]) % s_arr.size()
						entry["bubble_idx"] = idx + 1
						var sb: Dictionary = s_arr[idx]
						npc.show_speech_bubble(str(sb.get("zh", "")), str(sb.get("py", "")), 4.0)
			"stroll":
				if _move_npc_toward(npc, float(entry["target_x"]), 110.0 * eff_delta):
					entry["target_x"] = 620.0 if float(entry["target_x"]) > 1000.0 else 1380.0
				entry["bubble_timer"] = float(entry["bubble_timer"]) - delta
				if float(entry["bubble_timer"]) <= 0.0:
					entry["bubble_timer"] = 10.0
					npc.show_speech_bubble("今天天气真不错呀！", "Jīntiān tiānqì zhēn búcuò ya!", 3.6)


func _move_npc_toward(npc: SideCharacter2D, target_x: float, step: float) -> bool:
	var dx: float = target_x - npc.position.x
	if absf(dx) <= maxf(6.0, step):
		npc.position.x = target_x
		npc.set_moving(false)
		return true
	var dir: int = 1 if dx > 0.0 else -1
	npc.position.x += float(dir) * step
	npc.set_facing(dir)
	npc.set_moving(true)
	return false


func _update_nearest_target() -> void:
	_nearest_target = {}
	var best_d: float = INTERACT_RANGE_PX

	for entry: Dictionary in _cafe_npcs:
		var npc: SideCharacter2D = entry["node"]
		if not is_instance_valid(npc):
			continue
		var d: float = absf(_player.position.x - npc.position.x)
		if d < best_d:
			best_d = d
			_nearest_target = {"type": "npc", "entry": entry}

	for prop: Dictionary in _scene_meta.get("interactables", []):
		var d2: float = absf(_player.position.x - float(prop["x"]))
		if d2 < best_d:
			best_d = d2
			_nearest_target = {"type": "prop", "prop": prop}

	if _nearest_target.is_empty():
		_hud.show_prompt("")
	elif _nearest_target["type"] == "npc":
		var def: Dictionary = _nearest_target["entry"]["def"]
		_hud.show_prompt("[F] Talk to %s · %s" % [str(def.get("name_zh", "")), str(def.get("name_en", ""))])
	else:
		var p: Dictionary = _nearest_target["prop"]
		_hud.show_prompt("[F] %s [%s] — %s" % [str(p["zh"]), str(p["py"]), str(p["en"])])


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_F and not _nearest_target.is_empty():
				_interact_with_target(_nearest_target)
				return
			elif ke.keycode == KEY_TAB or ke.keycode == KEY_P:
				_hud.toggle_phone()
				return
			elif ke.keycode == KEY_ESCAPE and _dialogue.visible:
				_close_dialogue()
				return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _hud.is_mouse_over_ui() or _dialogue.is_mouse_over():
				return
			var world_pos: Vector2 = get_global_mouse_position()
			# Check clicked NPC first
			for entry: Dictionary in _cafe_npcs:
				var npc: SideCharacter2D = entry["node"]
				if is_instance_valid(npc) and absf(world_pos.x - npc.position.x) < 55.0 and world_pos.y > npc.position.y - 260.0 and world_pos.y < npc.position.y + 30.0:
					_walk_and_run(npc.position.x - 85.0 * signf(npc.position.x - _player.position.x), func() -> void: _start_npc_dialogue(entry))
					return
			# Check clicked interactable
			for prop: Dictionary in _scene_meta.get("interactables", []):
				if absf(world_pos.x - float(prop["x"])) < 70.0 and world_pos.y > 220.0 and world_pos.y < 640.0:
					var target_dict: Dictionary = {"type": "prop", "prop": prop}
					_walk_and_run(float(prop["x"]), func() -> void: _interact_with_target(target_dict))
					return
			# Otherwise walk to clicked X on floor
			if _player.is_sitting:
				_player.set_sitting(false)
			_walk_target_x = clampf(world_pos.x, float(_scene_meta.get("walk_min_x", 120.0)), float(_scene_meta.get("walk_max_x", 1800.0)))
			_walk_done_cb = Callable()


func _walk_and_run(target_x: float, cb: Callable) -> void:
	if _player.is_sitting:
		_player.set_sitting(false)
	var clamped: float = clampf(target_x, float(_scene_meta.get("walk_min_x", 120.0)), float(_scene_meta.get("walk_max_x", 1800.0)))
	if absf(_player.position.x - clamped) <= 75.0:
		cb.call()
	else:
		_walk_target_x = clamped
		_walk_done_cb = cb


func _interact_with_target(t: Dictionary) -> void:
	if t["type"] == "npc":
		_start_npc_dialogue(t["entry"])
		return
	var p: Dictionary = t["prop"]
	_hud.unlock_vocab_word(str(p["id"]), str(p["zh"]), str(p["py"]), str(p["en"]))

	match str(p["kind"]):
		"door":
			_transition_to_scene(str(p["target_scene"]), float(p["spawn_x"]))
		"bed":
			_energy = minf(100.0, _energy + 40.0)
			_hud.set_energy(_energy)
			_player.show_speech_bubble("睡得好香！", "Shuì de hǎo xiāng!", 2.8)
			_hud.show_toast("Rested in bed! (+40 Energy)", 2.8)
		"cupboard":
			_player.set_held_item("uncooked_rice")
			_hud.set_held_item("uncooked_rice")
			_player.show_speech_bubble("拿生米！", "Ná shēngmǐ!", 2.5)
			_hud.show_toast("Got Uncooked Rice (生米) — walk to the Rice Cooker (电饭锅)!", 3.2)
		"rice_cooker":
			if _rice_state == "idle":
				if _player.held_item == "uncooked_rice":
					_player.set_held_item("")
					_hud.set_held_item("")
					_rice_state = "cooking"
					_rice_timer = 0.0
					_update_rice_cooker_led()
					_hud.show_toast("煮米饭中… Cooking rice in Dianfanguo (3.5s)!", 3.2)
				else:
					_hud.show_toast("Grab Uncooked Rice from the Cupboard (橱柜) first!", 2.8)
			elif _rice_state == "cooking":
				_hud.show_toast("Rice is still steaming…", 2.0)
			elif _rice_state == "cooked":
				_rice_state = "idle"
				_update_rice_cooker_led()
				_player.set_held_item("cooked_rice")
				_hud.set_held_item("cooked_rice")
				_energy = minf(100.0, _energy + 35.0)
				_hud.set_energy(_energy)
				_player.show_speech_bubble("真香！", "Zhēn xiāng!", 2.8)
				_complete_objective("cook_rice", "Cooked breakfast (煮米饭)! +35 Energy")
		"fridge":
			_player.set_held_item("snack")
			_hud.set_held_item("snack")
			_energy = minf(100.0, _energy + 15.0)
			_hud.set_energy(_energy)
			_hud.show_toast("冰箱冷饮! Grabbed a cold drink (+15 Energy)", 2.8)
		"barista":
			_start_barista_dialogue()
		"seat":
			_player.position.x = float(p["x"])
			_player.set_sitting(true, int(p.get("seat_facing", 1)))
			_energy = minf(100.0, _energy + 10.0)
			_hud.set_energy(_energy)
			_hud.show_toast("坐下休息 · Sitting at table (press A/D to stand up)", 2.8)
		"inspect":
			_player.show_speech_bubble("%s!" % str(p["zh"]), str(p["py"]), 2.8)
			_hud.show_toast("Vocab unlocked: %s [%s] — %s" % [str(p["zh"]), str(p["py"]), str(p["en"])], 3.0)


func _transition_to_scene(target_scene: String, spawn_x: float) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_hud.play_fade_transition(func() -> void:
		_load_scene(target_scene, spawn_x)
		_is_transitioning = false
	)


func _update_rice_cooker_led() -> void:
	var refs: Dictionary = _scene_meta.get("refs", {})
	if refs.has("rice_cooker_led") and is_instance_valid(refs["rice_cooker_led"]):
		var led: ColorRect = refs["rice_cooker_led"]
		if _rice_state == "cooking":
			led.color = Color("#EF4444")
		elif _rice_state == "cooked":
			led.color = Color("#F59E0B")
		else:
			led.color = Color("#34C759")


func _start_barista_dialogue() -> void:
	_active_dialogue_kind = "barista"
	_active_npc_entry = {}
	_dialogue.set_right_portrait(BARISTA_PORTRAIT, DialoguePanel.RIGHT_CROP)
	_dialogue.visible = true
	_hud.set_dialogue_open(true)
	_dialogue.set_content({
		"badge": "LV.2  Sip & Stroll — Barista · 苏晴",
		"affinity_tag": "Wallet: ¥%d" % _money_rmb,
		"hanzi": "你好！欢迎光临！请问想喝点什么？",
		"pinyin": "Nǐ hǎo! Huānyíng guānglín! Qǐngwèn xiǎng hē diǎn shénme?",
		"en": "Hello! Welcome! What would you like to drink?",
		"vocab_tag": "咖啡 [kāfēi] - coffee",
		"choices": [
			{"hanzi": "我要一杯热美式咖啡。(¥28)", "pinyin": "Wǒ yào yì bēi rè měishì kāfēi.", "en": "Hot Americano · ¥28"},
			{"hanzi": "我要一杯珍珠奶茶。(¥22)", "pinyin": "Wǒ yào yì bēi zhēnzhū nǎichá.", "en": "Boba Milk Tea · ¥22"},
			{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
		],
	})


func _start_npc_dialogue(entry: Dictionary) -> void:
	_active_dialogue_kind = "npc"
	_active_npc_entry = entry
	var def: Dictionary = entry["def"]
	var npc_id: String = str(def.get("id", ""))
	var dlg: Dictionary = def.get("dialogue", {})
	var aff: int = int(_npc_affinity.get(npc_id, 20))
	var fav_id: String = str(def.get("favorite_drink", ""))
	var fav_zh: String = str(def.get("favorite_drink_zh", ""))

	_dialogue.set_right_portrait(str(def.get("portrait", "")), Rect2())

	var g_zh: String = str(dlg.get("greeting_zh", "你好！"))
	var g_py: String = str(dlg.get("greeting_py", "Nǐ hǎo!"))
	var g_en: String = str(dlg.get("greeting_en", "Hello!"))

	if not fav_id.is_empty() and _player.held_item == fav_id:
		_player.set_held_item("")
		_hud.set_held_item("")
		aff = mini(100, aff + 25)
		_npc_affinity[npc_id] = aff
		g_zh = "哇！这是给我的%s吗？太感谢你了！" % fav_zh
		g_py = "Wā! Zhè shì gěi wǒ de %s ma? Tài gǎnxiè nǐ le!" % str(def.get("favorite_drink_py", ""))
		g_en = "Whoa! Is this %s for me? Thank you so much!" % str(def.get("favorite_drink_en", ""))
		_complete_objective("gift_drink", "Gifted %s to %s! (+25 Affinity)" % [fav_zh, str(def.get("name_zh", ""))])

	_dialogue.visible = true
	_hud.set_dialogue_open(true)
	_dialogue.set_content({
		"badge": str(def.get("badge", "Neighbor Chat")),
		"affinity_tag": "♥ %d/100 · Fav: %s" % [aff, fav_zh],
		"hanzi": g_zh,
		"pinyin": g_py,
		"en": g_en,
		"vocab_tag": str(dlg.get("vocab_tag", "")),
		"choices": dlg.get("choices", []),
	})


func _on_dialogue_choice(idx: int) -> void:
	if _active_dialogue_kind == "barista":
		if idx == 2:
			_hud.unlock_vocab_word("ask_price", "多少钱", "duōshao qián", "how much is it")
			_dialogue.set_content({
				"badge": "LV.2  Sip & Stroll — Barista · 苏晴",
				"affinity_tag": "Wallet: ¥%d" % _money_rmb,
				"hanzi": "热美式二十八块，珍珠奶茶二十二块！",
				"pinyin": "Rè měishì èrshíbā kuài, zhēnzhū nǎichá èrshí'èr kuài!",
				"en": "Hot Americano is 28 RMB, Boba Milk Tea is 22 RMB!",
				"vocab_tag": "多少钱 [duōshao qián] - how much",
				"choices": [
					{"hanzi": "我要一杯热美式咖啡。(¥28)", "pinyin": "Wǒ yào yì bēi rè měishì kāfēi.", "en": "Hot Americano · ¥28"},
					{"hanzi": "我要一杯珍珠奶茶。(¥22)", "pinyin": "Wǒ yào yì bēi zhēnzhū nǎichá.", "en": "Boba Milk Tea · ¥22"},
					{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Excuse me, how much is it?"},
				],
			})
			return

		var is_coffee: bool = (idx == 0)
		var price: int = 28 if is_coffee else 22
		if _money_rmb < price:
			_hud.show_toast("Not enough RMB! (Need ¥%d)" % price, 2.5)
			return
		_money_rmb -= price
		_hud.set_money(_money_rmb)
		var drink_id: String = "coffee" if is_coffee else "milk_tea"
		var d_zh: String = "热美式咖啡" if is_coffee else "珍珠奶茶"
		var d_py: String = "rè měishì kāfēi" if is_coffee else "zhēnzhū nǎichá"
		_player.set_held_item(drink_id)
		_hud.set_held_item(drink_id)
		_energy = minf(100.0, _energy + 25.0)
		_hud.set_energy(_energy)
		_hud.unlock_vocab_word("drink_" + drink_id, d_zh, d_py, "Hot Americano" if is_coffee else "Boba Milk Tea")
		_complete_objective("order_drink", "Ordered %s (¥%d)! +25 Energy" % [d_zh, price])
		_dialogue.set_content({
			"badge": "LV.2  Sip & Stroll — Order Ready",
			"affinity_tag": "Wallet: ¥%d" % _money_rmb,
			"hanzi": "您的%s好了，请慢用！",
			"pinyin": "Nín de %s hǎo le, qǐng màn yòng!" % d_py,
			"en": "Your drink is ready, please enjoy!",
			"vocab_tag": "请慢用 [qǐng màn yòng] - please enjoy",
			"choices": [
				{"hanzi": "我要一杯热美式咖啡。(¥28)", "pinyin": "Wǒ yào yì bēi rè měishì kāfēi.", "en": "Order Hot Americano · ¥28"},
				{"hanzi": "我要一杯珍珠奶茶。(¥22)", "pinyin": "Wǒ yào yì bēi zhēnzhū nǎichá.", "en": "Order Boba Milk Tea · ¥22"},
				{"hanzi": "请问，多少钱？", "pinyin": "Qǐngwèn, duōshao qián?", "en": "Ask price again"},
			],
		})
		return

	if _active_dialogue_kind == "npc" and not _active_npc_entry.is_empty():
		var def: Dictionary = _active_npc_entry["def"]
		var npc_id: String = str(def.get("id", ""))
		var dlg: Dictionary = def.get("dialogue", {})
		var choices: Array = dlg.get("choices", [])
		if idx < 0 or idx >= choices.size():
			return
		var ch: Dictionary = choices[idx]
		var aff_delta: int = int(ch.get("affinity_delta", 12))
		var new_aff: int = mini(100, int(_npc_affinity.get(npc_id, 20)) + aff_delta)
		_npc_affinity[npc_id] = new_aff
		_hud.unlock_vocab_word(str(ch.get("vocab_id", "")), str(ch.get("vocab_zh", "")), str(ch.get("vocab_py", "")), str(ch.get("vocab_en", "")))
		_complete_objective("chat_npc", "Chatted with %s! (+%d Affinity)" % [str(def.get("name_zh", "")), aff_delta])
		var npc_node: SideCharacter2D = _active_npc_entry["node"]
		if is_instance_valid(npc_node):
			npc_node.show_speech_bubble(str(ch.get("reply_zh", "")), str(ch.get("reply_py", "")), 3.6)
		_dialogue.set_content({
			"badge": str(def.get("badge", "Neighbor Chat")),
			"affinity_tag": "♥ %d/100 · Fav: %s" % [new_aff, str(def.get("favorite_drink_zh", ""))],
			"hanzi": str(ch.get("reply_zh", "")),
			"pinyin": str(ch.get("reply_py", "")),
			"en": str(ch.get("reply_en", "")),
			"vocab_tag": "%s [%s] - %s" % [str(ch.get("vocab_zh", "")), str(ch.get("vocab_py", "")), str(ch.get("vocab_en", ""))],
			"choices": choices,
		})


func _close_dialogue() -> void:
	if _dialogue != null:
		_dialogue.visible = false
	_active_dialogue_kind = ""
	_active_npc_entry = {}
	if _hud != null:
		_hud.set_dialogue_open(false)


func _complete_objective(obj_id: String, toast_msg: String) -> void:
	if not _objectives_done.get(obj_id, false):
		_objectives_done[obj_id] = true
		_hud.set_objective_done(obj_id, true)
	_hud.show_toast(toast_msg, 3.4)


func _on_clock_minute(_day: int, _hour: int, _minute: int) -> void:
	if _hud != null and _world_clock != null:
		_hud.set_clock(_world_clock.get_display_text())
	_apply_sky_tint()


func _apply_sky_tint() -> void:
	if _world_clock == null:
		return
	var refs: Dictionary = _scene_meta.get("refs", {})
	if refs.has("sky_tint_node") and is_instance_valid(refs["sky_tint_node"]):
		var sky: ColorRect = refs["sky_tint_node"]
		var t: float = _world_clock.get_time_float()
		if t < 6.0 or t >= 20.5:
			sky.color = Color("#1E293B")
		elif t < 10.0:
			sky.color = Color("#FDE68A").lerp(Color("#93C5FD"), (t - 6.0) / 4.0)
		elif t < 16.5:
			sky.color = Color("#93C5FD")
		else:
			sky.color = Color("#93C5FD").lerp(Color("#FB923C"), (t - 16.5) / 4.0)
