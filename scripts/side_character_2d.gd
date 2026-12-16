extends Node2D
## Reusable 2D side-scrolling character (Player, Barista, Student, Neighbor).
## Uses existing left/right idle, walk (1x4 strips), and sit sprites at large expressive scale,
## with universal HandItemSocket, grounded shadow, and floating Mandarin speech bubble.

const WALK_STRIP_COLS: int = 4
const WALK_FPS: float = 6.5

const IDLE_CHAR_PX: float = 690.0
const IDLE_FRAME_H: float = 768.0
const IDLE_FEET_MARGIN: float = 24.0

const SIT_CHAR_PX: float = 590.0
const SIT_FRAME_H: float = 660.0
const SIT_FEET_MARGIN: float = 24.0

const HELD_PROP_DIR: String = "res://assets/sprites/props_held/"
const HELD_PROP_HEIGHTS_PX: Dictionary = {
	"coffee": 44.0,
	"water": 44.0,
	"milk_tea": 48.0,
	"rice_bowl": 50.0,
	"cooked_rice": 50.0,
	"food_plate": 54.0,
	"uncooked_rice": 50.0,
	"snack": 48.0,
}

var char_id: String = ""
var display_name: String = ""
var target_height_px: float = 248.0
var sit_height_px: float = 204.0
var facing: int = 1 # 1 = right, -1 = left
var is_sitting: bool = false
var is_moving: bool = false
var held_item: String = ""

var _visual_root: Node2D
var _shadow: Sprite2D
var _anim_sprite: AnimatedSprite2D
var _sit_sprite: AnimatedSprite2D
var _hand_sprite: Sprite2D
var _bubble_panel: PanelContainer
var _bubble_zh: Label
var _bubble_py: Label
var _bubble_timer: float = 0.0

var _has_walk: bool = false
var _has_sit: bool = false
var _bob_time: float = 0.0
var _sprite_dir: String = ""


func setup(p_id: String, p_sprite_dir: String, p_height_px: float = 248.0, p_facing: int = 1) -> void:
	char_id = p_id
	_sprite_dir = p_sprite_dir
	target_height_px = p_height_px
	sit_height_px = p_height_px * 0.82
	facing = 1 if p_facing >= 0 else -1
	name = "SideChar2D_" + p_id


func _ready() -> void:
	_build_shadow()

	_visual_root = Node2D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_build_sprites()
	_build_hand_socket()
	_build_speech_bubble()
	_refresh_visual()


func _process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and _bubble_panel != null:
			_bubble_panel.visible = false

	if is_moving and not is_sitting and not _has_walk:
		_bob_time += delta * 10.5
		_visual_root.position.y = -absf(sin(_bob_time)) * 9.0
	else:
		_bob_time = 0.0
		_visual_root.position.y = 0.0


func set_facing(dir: int) -> void:
	var new_dir: int = 1 if dir >= 0 else -1
	if facing != new_dir:
		facing = new_dir
		_refresh_visual()


func set_moving(moving: bool) -> void:
	if is_moving != moving:
		is_moving = moving
		_refresh_visual()


func set_sitting(sit: bool, seat_facing: int = 0) -> void:
	is_sitting = sit
	if seat_facing != 0:
		facing = 1 if seat_facing > 0 else -1
	if sit:
		is_moving = false
	_refresh_visual()


func set_held_item(item_name: String) -> void:
	held_item = item_name
	if _hand_sprite == null:
		return
	var mapped: String = "rice_bowl" if item_name == "cooked_rice" else item_name
	if mapped.is_empty():
		_hand_sprite.visible = false
		_hand_sprite.texture = null
		return
	var path: String = HELD_PROP_DIR + mapped + ".png"
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		_hand_sprite.texture = tex
		var desired_h: float = float(HELD_PROP_HEIGHTS_PX.get(mapped, 46.0))
		var sc: float = desired_h / maxf(1.0, float(tex.get_height()))
		_hand_sprite.scale = Vector2(sc, sc)
		_hand_sprite.visible = true
		_sync_hand_pos()
	else:
		_hand_sprite.visible = false


func show_speech_bubble(zh: String, py: String = "", duration: float = 3.8) -> void:
	if _bubble_panel == null:
		return
	_bubble_zh.text = zh
	_bubble_py.text = py
	_bubble_py.visible = not py.is_empty()
	_bubble_panel.visible = true
	_bubble_panel.reset_size()
	var sz: Vector2 = _bubble_panel.get_combined_minimum_size()
	var top_y: float = -(sit_height_px if is_sitting else target_height_px) - sz.y - 18.0
	_bubble_panel.position = Vector2(-sz.x * 0.5, top_y)
	_bubble_panel.pivot_offset = Vector2(sz.x * 0.5, sz.y)
	_bubble_panel.scale = Vector2(0.82, 0.82)
	var tw: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bubble_panel, "scale", Vector2.ONE, 0.22)
	_bubble_timer = duration


func hide_speech_bubble() -> void:
	if _bubble_panel != null:
		_bubble_panel.visible = false
	_bubble_timer = 0.0


func _refresh_visual() -> void:
	if _anim_sprite == null:
		return
	var dir_str: String = "right" if facing >= 0 else "left"

	if is_sitting and _has_sit and _sit_sprite != null:
		_anim_sprite.visible = false
		_sit_sprite.visible = true
		var sanim: String = "sit_" + dir_str
		if _sit_sprite.sprite_frames.has_animation(sanim):
			_sit_sprite.play(sanim)
		_sync_hand_pos()
		return

	if _sit_sprite != null:
		_sit_sprite.visible = false
	_anim_sprite.visible = true

	var target_anim: String = ("walk_" if (is_moving and _has_walk) else "idle_") + dir_str
	if not _anim_sprite.sprite_frames.has_animation(target_anim):
		target_anim = "idle_right" if _anim_sprite.sprite_frames.has_animation("idle_right") else "idle_down"
	if _anim_sprite.animation != target_anim or (is_moving and not _anim_sprite.is_playing()):
		_anim_sprite.play(target_anim)
	_sync_hand_pos()


func _sync_hand_pos() -> void:
	if _hand_sprite == null or not _hand_sprite.visible:
		return
	var hx: float = 34.0 * float(facing)
	var hy: float = -102.0 if is_sitting else -132.0
	_hand_sprite.position = Vector2(hx, hy)


func _build_shadow() -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.06, 0.04, 0.03, 0.36))
	grad.set_color(1, Color(0.06, 0.04, 0.03, 0.0))
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 128
	gtex.height = 64

	_shadow = Sprite2D.new()
	_shadow.texture = gtex
	_shadow.scale = Vector2(0.95, 0.45)
	_shadow.position = Vector2(0.0, 2.0)
	add_child(_shadow)


func _build_sprites() -> void:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.remove_animation("default")

	var walk_dir: String = _sprite_dir + "walk/"
	var idle_dir: String = _sprite_dir + "idle/"

	for dir_str: String in ["right", "left"]:
		var walk_path: String = walk_dir + "walk_" + dir_str + ".png"
		if ResourceLoader.exists(walk_path):
			_has_walk = true
			var tex: Texture2D = load(walk_path)
			var fw: float = float(tex.get_width()) / float(WALK_STRIP_COLS)
			var fh: float = float(tex.get_height())
			var w_anim: String = "walk_" + dir_str
			sf.add_animation(w_anim)
			sf.set_animation_loop(w_anim, true)
			sf.set_animation_speed(w_anim, WALK_FPS)
			for c: int in range(WALK_STRIP_COLS):
				var at: AtlasTexture = AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(floorf(float(c) * fw), 0.0, floorf(fw), fh)
				sf.add_frame(w_anim, at)

			# Idle from idle/ if available, else Frame 1 of walk strip.
			var i_anim: String = "idle_" + dir_str
			sf.add_animation(i_anim)
			sf.set_animation_loop(i_anim, false)
			sf.set_animation_speed(i_anim, 1.0)
			var ipath: String = idle_dir + "idle_" + dir_str + ".png"
			if ResourceLoader.exists(ipath):
				sf.add_frame(i_anim, load(ipath))
			else:
				var at_idle: AtlasTexture = AtlasTexture.new()
				at_idle.atlas = tex
				at_idle.region = Rect2(floorf(fw), 0.0, floorf(fw), fh)
				sf.add_frame(i_anim, at_idle)
		else:
			var ipath2: String = idle_dir + "idle_" + dir_str + ".png"
			if ResourceLoader.exists(ipath2):
				var i_anim2: String = "idle_" + dir_str
				sf.add_animation(i_anim2)
				sf.set_animation_loop(i_anim2, false)
				sf.set_animation_speed(i_anim2, 1.0)
				sf.add_frame(i_anim2, load(ipath2))

	if ResourceLoader.exists(idle_dir + "idle_down.png"):
		sf.add_animation("idle_down")
		sf.set_animation_loop("idle_down", false)
		sf.add_frame("idle_down", load(idle_dir + "idle_down.png"))

	_anim_sprite = AnimatedSprite2D.new()
	_anim_sprite.sprite_frames = sf
	_anim_sprite.centered = true
	_anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sc: float = target_height_px / IDLE_CHAR_PX
	_anim_sprite.scale = Vector2(sc, sc)
	_anim_sprite.offset = Vector2(0.0, -(IDLE_FRAME_H * 0.5 - IDLE_FEET_MARGIN))
	_visual_root.add_child(_anim_sprite)

	var sit_dir: String = _sprite_dir + "sit/"
	if ResourceLoader.exists(sit_dir + "sit_right.png"):
		_has_sit = true
		var ssf: SpriteFrames = SpriteFrames.new()
		ssf.remove_animation("default")
		for dir_str: String in ["right", "left", "down"]:
			var sp: String = sit_dir + "sit_" + dir_str + ".png"
			if ResourceLoader.exists(sp):
				var sanim: String = "sit_" + dir_str
				ssf.add_animation(sanim)
				ssf.set_animation_loop(sanim, false)
				ssf.add_frame(sanim, load(sp))
		_sit_sprite = AnimatedSprite2D.new()
		_sit_sprite.sprite_frames = ssf
		_sit_sprite.centered = true
		_sit_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var ssc: float = sit_height_px / SIT_CHAR_PX
		_sit_sprite.scale = Vector2(ssc, ssc)
		_sit_sprite.offset = Vector2(0.0, -(SIT_FRAME_H * 0.5 - SIT_FEET_MARGIN))
		_sit_sprite.visible = false
		_visual_root.add_child(_sit_sprite)


func _build_hand_socket() -> void:
	_hand_sprite = Sprite2D.new()
	_hand_sprite.name = "HandItemSocket"
	_hand_sprite.centered = true
	_hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand_sprite.visible = false
	_visual_root.add_child(_hand_sprite)


func _build_speech_bubble() -> void:
	_bubble_panel = PanelContainer.new()
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_panel.visible = false
	_bubble_panel.z_index = 25

	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.11, 0.18, 0.90)
	st.set_corner_radius_all(14)
	st.set_border_width_all(1)
	st.border_color = Color(0.31, 0.82, 0.91, 0.72)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	st.shadow_size = 8
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	_bubble_panel.add_theme_stylebox_override("panel", st)
	add_child(_bubble_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 1)
	_bubble_panel.add_child(vbox)

	_bubble_zh = Label.new()
	_bubble_zh.add_theme_font_size_override("font_size", 16)
	_bubble_zh.add_theme_color_override("font_color", Color("#FFFDF7"))
	_bubble_zh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_bubble_zh)

	_bubble_py = Label.new()
	_bubble_py.add_theme_font_size_override("font_size", 11)
	_bubble_py.add_theme_color_override("font_color", Color("#FDE68A"))
	_bubble_py.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_bubble_py)
