extends Node3D
## 2.5D billboarded 8-way sprite rig for the main character.
## Uses separate 1x4 walk strips for all 8 directions, the front-facing idle reference
## for idle_down, and keeps the existing carrying_coffee & receive_coffee sheets intact.

signal receive_finished

const IDLE_DOWN_TEX: String = "res://assets/sprites/player/main_idle_down.png"
const SIT_DIR_PATH: String = "res://assets/sprites/player/sit/"
const WALK_DIR_PATH: String = "res://assets/sprites/player/walk/"
const WALK_SHEET_FALLBACK: String = "res://assets/sprites/player/main_walk_sheet.png"
const COFFEE_SHEET: String = "res://assets/sprites/player/main_walk_coffee_sheet.png"
const RECEIVE_SHEET: String = "res://assets/sprites/player/main_receive_coffee.png"

const ALL_DIRS: Array[String] = [
	"right", "up_right", "up", "up_left",
	"left", "down_left", "down", "down_right",
]
const COFFEE_DIR_NAMES: Array[String] = ["down", "down_right", "right", "up_right", "up"]
const WALK_FPS: float = 6.0 # steady, smooth casual stroll
const RECEIVE_FPS: float = 4.0

## World height of the character (metres) – matches the capsule collider.
const CHAR_HEIGHT_M: float = 1.75
const SIT_CHAR_HEIGHT_M: float = 1.42
const SIT_FRAME_H: float = 660.0
const SIT_CHAR_PX: float = 590.0
const SIT_FEET_MARGIN_PX: float = 24.0

## New 1x4 walk strips: 4 frames of 420 x 768, char height = 690 px, feet at y = 744.
const WALK_STRIP_COLS: int = 4
const WALK_STRIP_FRAME_H: float = 768.0
const WALK_STRIP_CHAR_PX: float = 690.0
const WALK_STRIP_FEET_MARGIN_PX: float = 24.0

## Front-facing idle reference: 768 x 1024, char height = 909 px (y = 63..971), bottom margin = 53.
const IDLE_DOWN_FRAME_H: float = 1024.0
const IDLE_DOWN_CHAR_PX: float = 909.0
const IDLE_DOWN_FEET_MARGIN_PX: float = 53.0

## Existing 5x4 carrying-coffee sheet: char ~190 px tall, feet ~5 px above cell bottom.
const SHEET_COLS: int = 5
const SHEET_ROWS: int = 4
const COFFEE_CHAR_PX: float = 190.0
const COFFEE_FEET_MARGIN_PX: float = 5.0

## Existing 4x1 receive-coffee sequence: char ~533 px tall, feet at y = 562.
const RECEIVE_CHAR_PX: float = 533.0
const RECEIVE_FEET_Y_PX: float = 562.0

## Octant (0 = screen-right, counter-clockwise) -> [coffee column index, flip_h].
const COFFEE_OCTANT_MAP: Array = [
	[2, false], # right
	[3, false], # up-right
	[4, false], # up
	[3, true],  # up-left
	[2, true],  # left
	[1, true],  # down-left
	[0, false], # down
	[1, false], # down-right
]

const HELD_PROP_DIR: String = "res://assets/sprites/props_held/"

## Hand anchor positions (metres, relative to feet origin) per canonical facing direction.
## X is automatically mirrored for left-facing directions; Z > 0 renders in front, Z < 0 behind.
const HAND_SOCKETS: Dictionary = {
	"down": Vector3(0.20, 0.98, 0.03),
	"down_right": Vector3(0.28, 0.98, 0.03),
	"right": Vector3(0.32, 0.98, 0.03),
	"up_right": Vector3(0.22, 0.98, -0.03),
	"up": Vector3(0.18, 0.98, -0.03),
	"up_left": Vector3(-0.22, 0.98, -0.03),
	"left": Vector3(-0.32, 0.98, 0.03),
	"down_left": Vector3(-0.28, 0.98, 0.03),
}

## World height (metres) for each swappable handheld prop in assets/sprites/props_held/.
const HELD_PROP_HEIGHTS: Dictionary = {
	"water": 0.25,
	"milk_tea": 0.26,
	"rice_bowl": 0.29,
	"food_plate": 0.34,
	"uncooked_rice": 0.30,
	"snack": 0.30,
}

var _walk_sprite: AnimatedSprite3D
var _idle_down_sprite: AnimatedSprite3D = null
var _sit_sprite: AnimatedSprite3D = null
var _coffee_sprite: AnimatedSprite3D = null
var _receive_sprite: AnimatedSprite3D = null
var _hand_item_sprite: Sprite3D = null
var _shadow: Decal

var _facing_dir: String = "down"
var _facing_octant: int = 6 # down
var _world_facing_xz: Vector2 = Vector2(0.7071, 0.7071) # faces initial 45° SE camera -> idle_down
var _receiving: bool = false
var _using_separate_strips: bool = false


func is_available() -> bool:
	return ResourceLoader.exists(WALK_DIR_PATH + "walk_down.png") or ResourceLoader.exists(WALK_SHEET_FALLBACK)


func is_receiving() -> bool:
	return _receiving


func build() -> void:
	_using_separate_strips = ResourceLoader.exists(WALK_DIR_PATH + "walk_down.png")

	if _using_separate_strips:
		_walk_sprite = _make_sprite(CHAR_HEIGHT_M / WALK_STRIP_CHAR_PX)
		_walk_sprite.sprite_frames = _build_separate_walk_frames()
		_walk_sprite.offset = Vector2(0.0, WALK_STRIP_FRAME_H * 0.5 - WALK_STRIP_FEET_MARGIN_PX)
		add_child(_walk_sprite)

		if ResourceLoader.exists(IDLE_DOWN_TEX):
			_idle_down_sprite = _make_sprite(CHAR_HEIGHT_M / IDLE_DOWN_CHAR_PX)
			var isf: SpriteFrames = SpriteFrames.new()
			isf.remove_animation("default")
			isf.add_animation("idle_down")
			isf.set_animation_loop("idle_down", false)
			isf.set_animation_speed("idle_down", 1.0)
			isf.add_frame("idle_down", load(IDLE_DOWN_TEX))
			_idle_down_sprite.sprite_frames = isf
			_idle_down_sprite.offset = Vector2(0.0, IDLE_DOWN_FRAME_H * 0.5 - IDLE_DOWN_FEET_MARGIN_PX)
			add_child(_idle_down_sprite)
			_idle_down_sprite.play("idle_down")
			_walk_sprite.visible = false
		else:
			_walk_sprite.play("idle_down")

		if ResourceLoader.exists(COFFEE_SHEET):
			_coffee_sprite = _make_sprite(CHAR_HEIGHT_M / COFFEE_CHAR_PX)
			_coffee_sprite.sprite_frames = _build_coffee_frames()
			var cell_h: float = 818.0 / float(SHEET_ROWS)
			_coffee_sprite.offset = Vector2(0.0, cell_h * 0.5 - COFFEE_FEET_MARGIN_PX)
			_coffee_sprite.visible = false
			add_child(_coffee_sprite)
	else:
		_walk_sprite = _make_sprite(CHAR_HEIGHT_M / COFFEE_CHAR_PX)
		_walk_sprite.sprite_frames = _build_coffee_frames()
		var cell_h: float = 818.0 / float(SHEET_ROWS)
		_walk_sprite.offset = Vector2(0.0, cell_h * 0.5 - COFFEE_FEET_MARGIN_PX)
		add_child(_walk_sprite)
		_walk_sprite.play("idle_down")

	if ResourceLoader.exists(RECEIVE_SHEET):
		_receive_sprite = _make_sprite(CHAR_HEIGHT_M / RECEIVE_CHAR_PX)
		_receive_sprite.sprite_frames = _build_receive_frames()
		_receive_sprite.offset = Vector2(0.0, RECEIVE_FEET_Y_PX * 0.5)
		_receive_sprite.visible = false
		_receive_sprite.animation_finished.connect(_on_receive_done)
		add_child(_receive_sprite)

	if ResourceLoader.exists(SIT_DIR_PATH + "sit_down.png"):
		_sit_sprite = _make_sprite(SIT_CHAR_HEIGHT_M / SIT_CHAR_PX)
		_sit_sprite.sprite_frames = _build_sit_frames()
		_sit_sprite.offset = Vector2(0.0, SIT_FRAME_H * 0.5 - SIT_FEET_MARGIN_PX)
		_sit_sprite.visible = false
		add_child(_sit_sprite)

	_hand_item_sprite = Sprite3D.new()
	_hand_item_sprite.name = "HandItemSocket"
	_hand_item_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_hand_item_sprite.shaded = false
	_hand_item_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_hand_item_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand_item_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_item_sprite.layers = 2
	_hand_item_sprite.visible = false
	add_child(_hand_item_sprite)

	_build_contact_shadow()


## Attaches any drink/food PNG from assets/sprites/props_held/ to the character's hand socket.
## Pass "" or "coffee" (which uses the painted coffee_walk_* sheet) to hide the overlay.
func set_held_overlay(item_name: String) -> void:
	if _hand_item_sprite == null:
		return
	var mapped: String = "rice_bowl" if item_name == "cooked_rice" else item_name
	if mapped.is_empty() or mapped == "coffee":
		_hand_item_sprite.visible = false
		_hand_item_sprite.texture = null
		return
	var path: String = HELD_PROP_DIR + mapped + ".png"
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		_hand_item_sprite.texture = tex
		var target_h: float = float(HELD_PROP_HEIGHTS.get(mapped, 0.26))
		_hand_item_sprite.pixel_size = target_h / maxf(1.0, float(tex.get_height()))
		_hand_item_sprite.visible = true
		_sync_hand_socket(0.0)
	else:
		_hand_item_sprite.visible = false


func _sync_hand_socket(camera_yaw: float) -> void:
	if _hand_item_sprite == null or not _hand_item_sprite.visible:
		return
	var sock: Vector3 = HAND_SOCKETS.get(_facing_dir, Vector3(0.24, 0.98, 0.03))
	# Rotate screen-space X and Z into world space so the prop stays glued to the hand from every angle!
	var right_v: Vector3 = Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var back_v: Vector3 = Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
	_hand_item_sprite.position = right_v * sock.x + back_v * sock.z + Vector3(0.0, sock.y, 0.0)
	_hand_item_sprite.render_priority = 2 if sock.z >= 0.0 else -1


## Called every physics frame by the player.
func update_motion(velocity: Vector3, camera_yaw: float, carrying_coffee: bool, is_sitting: bool = false) -> void:
	if _receiving:
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = horiz_speed >= 0.1 and not is_sitting
	if moving:
		_world_facing_xz = Vector2(velocity.x, velocity.z).normalized()

	# Always project world-space facing into the current camera basis so orbiting with Q/E
	# rotates around the stationary character like a real 3D figure.
	var vel_dir: Vector3 = Vector3(_world_facing_xz.x, 0.0, _world_facing_xz.y)
	var right_v: Vector3 = Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var up_v: Vector3 = Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw)) # away from camera = screen-up
	var sx: float = vel_dir.dot(right_v)
	var sy: float = vel_dir.dot(up_v)
	_facing_octant = posmod(roundi(atan2(sy, sx) / (PI * 0.25)), 8)
	_facing_dir = ALL_DIRS[_facing_octant]
	_sync_hand_socket(camera_yaw)

	if is_sitting and _sit_sprite != null:
		_walk_sprite.visible = false
		if _idle_down_sprite != null:
			_idle_down_sprite.visible = false
		if _coffee_sprite != null:
			_coffee_sprite.visible = false
		_sit_sprite.visible = true
		var s_anim: String = "sit_" + _facing_dir
		if _sit_sprite.sprite_frames.has_animation(s_anim) and _sit_sprite.animation != s_anim:
			_sit_sprite.play(s_anim)
		return
	elif _sit_sprite != null:
		_sit_sprite.visible = false

	if not _using_separate_strips:
		var col: int = int(COFFEE_OCTANT_MAP[_facing_octant][0])
		var flip_fb: bool = bool(COFFEE_OCTANT_MAP[_facing_octant][1])
		var prefix: String = "coffee_" if carrying_coffee else ""
		var state_fb: String = "walk_" if moving else "idle_"
		var anim_fb: String = prefix + state_fb + COFFEE_DIR_NAMES[col]
		_walk_sprite.flip_h = flip_fb
		if _walk_sprite.animation != anim_fb or not _walk_sprite.is_playing():
			_walk_sprite.play(anim_fb)
		return

	# Carrying coffee uses the dedicated 5x4 coffee sheet.
	if carrying_coffee and _coffee_sprite != null:
		_walk_sprite.visible = false
		if _idle_down_sprite != null:
			_idle_down_sprite.visible = false
		_coffee_sprite.visible = true
		var c_col: int = int(COFFEE_OCTANT_MAP[_facing_octant][0])
		var c_flip: bool = bool(COFFEE_OCTANT_MAP[_facing_octant][1])
		var c_state: String = "walk_" if moving else "idle_"
		var c_anim: String = "coffee_" + c_state + COFFEE_DIR_NAMES[c_col]
		_coffee_sprite.flip_h = c_flip
		if _coffee_sprite.animation != c_anim or not _coffee_sprite.is_playing():
			_coffee_sprite.play(c_anim)
		return

	if _coffee_sprite != null:
		_coffee_sprite.visible = false

	# Dedicated front-facing idle reference sprite.
	if not moving and _facing_dir == "down" and _idle_down_sprite != null:
		_walk_sprite.visible = false
		_idle_down_sprite.visible = true
		if _idle_down_sprite.animation != "idle_down":
			_idle_down_sprite.play("idle_down")
		return

	if _idle_down_sprite != null:
		_idle_down_sprite.visible = false
	_walk_sprite.visible = true
	_walk_sprite.flip_h = false

	var target_anim: String = ("walk_" if moving else "idle_") + _facing_dir
	if _walk_sprite.animation != target_anim or (moving and not _walk_sprite.is_playing()):
		_walk_sprite.play(target_anim)
	_walk_sprite.position.y = 0.0


## Plays the 4-frame "reach out & take the cup" sequence, then emits receive_finished.
func play_receive_coffee() -> void:
	if _receive_sprite == null:
		receive_finished.emit()
		return
	_receiving = true
	_walk_sprite.visible = false
	if _idle_down_sprite != null:
		_idle_down_sprite.visible = false
	if _coffee_sprite != null:
		_coffee_sprite.visible = false
	if _sit_sprite != null:
		_sit_sprite.visible = false
	_receive_sprite.visible = true
	# Sequence is drawn facing screen-right; mirror when the Sim faces left.
	_receive_sprite.flip_h = (_facing_dir in ["left", "up_left", "down_left"])
	_receive_sprite.frame = 0
	_receive_sprite.play("receive_coffee")


## Manually turn the sprite to face a specific world-space XZ direction (e.g. a chair's facing).
func set_world_facing(world_dir_xz: Vector2, camera_yaw: float = deg_to_rad(45.0), carrying_coffee: bool = false, is_sitting: bool = false) -> void:
	if world_dir_xz.length_squared() > 0.0001:
		_world_facing_xz = world_dir_xz.normalized()
	update_motion(Vector3.ZERO, camera_yaw, carrying_coffee, is_sitting)


## Manually turn the sprite to face a specific screen-space 8-way direction (e.g. facing the barista).
func set_facing_dir(dir_name: String, camera_yaw: float = deg_to_rad(45.0)) -> void:
	var idx: int = ALL_DIRS.find(dir_name)
	if idx >= 0:
		var ang: float = float(idx) * (PI * 0.25)
		var right_v: Vector3 = Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
		var up_v: Vector3 = Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
		var world_v: Vector3 = (right_v * cos(ang) + up_v * sin(ang)).normalized()
		_world_facing_xz = Vector2(world_v.x, world_v.z)
		update_motion(Vector3.ZERO, camera_yaw, false)


func _on_receive_done() -> void:
	_receiving = false
	_receive_sprite.visible = false
	_walk_sprite.visible = true
	receive_finished.emit()


func _make_sprite(px_size: float) -> AnimatedSprite3D:
	var s: AnimatedSprite3D = AnimatedSprite3D.new()
	s.pixel_size = px_size
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.centered = true
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Render layer 2 so the contact-shadow decal (cull_mask = 1) never darkens the sprite itself.
	s.layers = 2
	return s


func _build_separate_walk_frames() -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")

	for dir_name: String in ALL_DIRS:
		var strip_path: String = WALK_DIR_PATH + "walk_" + dir_name + ".png"
		if not ResourceLoader.exists(strip_path):
			continue
		var tex: Texture2D = load(strip_path)
		var fw: float = float(tex.get_width()) / float(WALK_STRIP_COLS)
		var fh: float = float(tex.get_height())

		var walk_anim: String = "walk_" + dir_name
		sf.add_animation(walk_anim)
		sf.set_animation_loop(walk_anim, true)
		sf.set_animation_speed(walk_anim, WALK_FPS)

		var idle_anim: String = "idle_" + dir_name
		sf.add_animation(idle_anim)
		sf.set_animation_loop(idle_anim, false)
		sf.set_animation_speed(idle_anim, 1.0)

		for c: int in range(WALK_STRIP_COLS):
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(floorf(float(c) * fw), 0.0, floorf(fw), fh)
			sf.add_frame(walk_anim, at)
			# Neutral standing frame for idle_*: use Frame 1 (planted/passing) so it looks natural at rest.
			if c == 1:
				sf.add_frame(idle_anim, at)

	return sf


func _build_coffee_frames() -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")
	if ResourceLoader.exists(COFFEE_SHEET):
		_add_sheet_anims(sf, load(COFFEE_SHEET), "coffee_")
	if not _using_separate_strips and ResourceLoader.exists(WALK_SHEET_FALLBACK):
		_add_sheet_anims(sf, load(WALK_SHEET_FALLBACK), "")
	return sf


func _add_sheet_anims(sf: SpriteFrames, tex: Texture2D, prefix: String) -> void:
	var cw: float = float(tex.get_width()) / float(SHEET_COLS)
	var ch: float = float(tex.get_height()) / float(SHEET_ROWS)
	for c: int in range(SHEET_COLS):
		var walk_name: String = prefix + "walk_" + COFFEE_DIR_NAMES[c]
		var idle_name: String = prefix + "idle_" + COFFEE_DIR_NAMES[c]
		sf.add_animation(walk_name)
		sf.set_animation_loop(walk_name, true)
		sf.set_animation_speed(walk_name, WALK_FPS)
		sf.add_animation(idle_name)
		sf.set_animation_loop(idle_name, false)
		sf.set_animation_speed(idle_name, 1.0)
		for r: int in range(SHEET_ROWS):
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(floorf(float(c) * cw), floorf(float(r) * ch), floorf(cw), floorf(ch))
			sf.add_frame(walk_name, at)
			if r == 0:
				sf.add_frame(idle_name, at)


func _build_sit_frames() -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")
	for dir_name: String in ALL_DIRS:
		var p: String = SIT_DIR_PATH + "sit_" + dir_name + ".png"
		if ResourceLoader.exists(p):
			var anim_name: String = "sit_" + dir_name
			sf.add_animation(anim_name)
			sf.set_animation_loop(anim_name, false)
			sf.set_animation_speed(anim_name, 1.0)
			sf.add_frame(anim_name, load(p))
	return sf


func _build_receive_frames() -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("receive_coffee")
	sf.set_animation_loop("receive_coffee", false)
	sf.set_animation_speed("receive_coffee", RECEIVE_FPS)
	var tex: Texture2D = load(RECEIVE_SHEET)
	var fw: float = float(tex.get_width()) / 4.0
	for i: int in range(4):
		var at: AtlasTexture = AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(floorf(float(i) * fw), 0.0, floorf(fw), RECEIVE_FEET_Y_PX)
		# Hold the final smiling frame holding the cup slightly longer so the handoff reads warmly.
		var dur: float = 1.9 if i == 3 else 1.0
		sf.add_frame("receive_coffee", at, dur)
	return sf


func _build_contact_shadow() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.55))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 128
	gtex.height = 128

	_shadow = Decal.new()
	_shadow.texture_albedo = gtex
	_shadow.size = Vector3(0.95, 0.6, 0.7)
	_shadow.position = Vector3(0.0, 0.25, 0.0)
	_shadow.upper_fade = 0.2
	_shadow.lower_fade = 0.2
	_shadow.cull_mask = 1
	add_child(_shadow)
