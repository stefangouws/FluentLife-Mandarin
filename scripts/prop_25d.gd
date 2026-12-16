extends Node3D
## Reusable 4-angle camera-relative 2.5D prop sprite (BILLBOARD_FIXED_Y).
## Uses 4 true isometric 3/4 views [Front-SW, Back-SE, Back-SW, Front-SE] so orbiting
## the 45° isometric camera makes every prop look stationary like a real 3D object.

const CELL_H: float = 320.0
const BASELINE_Y: float = 304.0
const BASELINE_MARGIN_PX: float = CELL_H - BASELINE_Y
const DIR_LABELS: Array[String] = ["South (+Z)", "East (+X)", "North (-Z)", "West (-X)"]

## View profiles mapping rel_index 0..3 ([Front-↙, Back-↘, Back-↙, Front-↘]) -> [sheet_col, flip_h].
const VIEW_PROFILES: Dictionary = {
	# Standard: Col 0 = Front faces ↘, Col 2 = Back faces ↙ (counters, display, fridge, bar, machines, POS, caddy)
	"front_se_back_sw": [[0, true], [2, true], [2, false], [0, false]],
	# Col 0 = Front faces ↙, Col 2 = Back faces ↙ (menu_board, cafe_chair)
	"front_sw_back_sw": [[0, false], [2, true], [2, false], [0, true]],
	# Col 0 = Front faces ↙, Col 2 = Back faces ↘ (cafe_sign)
	"front_sw_back_se": [[0, false], [2, false], [2, true], [0, true]],
	# Col 0 = Iso NW-SE, Col 2 = Iso SW-NE (pickup_tray)
	"iso_pair": [[0, false], [2, false], [0, true], [2, true]],
	# All 4 columns are already full 3/4 isometric (planter, square_table, round_table)
	"all_four_iso": [[0, false], [1, false], [2, false], [3, false]],
}

var facing_index: int = 0 # 0..3 in world space (0=South +Z, 1=East +X, 2=North -Z, 3=West -X)
var _view_table: Array = []
var _sprite: Sprite3D = null
var _camera_yaw_rad: float = deg_to_rad(45.0)


func setup(tex_path: String, world_height_m: float, y_offset: float = 0.0, p_facing_index: int = 0, profile_name: String = "front_se_back_sw") -> bool:
	if not ResourceLoader.exists(tex_path):
		return false
	facing_index = posmod(p_facing_index, 4)
	_view_table = VIEW_PROFILES.get(profile_name, VIEW_PROFILES["front_se_back_sw"])

	_sprite = Sprite3D.new()
	_sprite.texture = load(tex_path)
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.pixel_size = world_height_m / 276.0
	_sprite.offset = Vector2(0.0, CELL_H * 0.5 - BASELINE_MARGIN_PX)
	_sprite.position = Vector3(0.0, y_offset, 0.0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.centered = true
	_sprite.shaded = false
	_sprite.double_sided = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sprite.layers = 2
	add_child(_sprite)

	update_view(_camera_yaw_rad)
	return true


func update_view(camera_yaw_rad: float) -> void:
	_camera_yaw_rad = camera_yaw_rad
	if _sprite == null or _view_table.size() < 4:
		return
	# Camera sits at 45° + quadrant * 90°. Subtracting 45° yields exact quadrant 0..3.
	var cam_q: int = posmod(roundi((rad_to_deg(camera_yaw_rad) - 45.0) / 90.0), 4)
	var rel: int = posmod(cam_q - facing_index, 4)
	var entry: Array = _view_table[rel]
	_sprite.frame = int(entry[0])
	_sprite.flip_h = bool(entry[1])


func set_facing_index(new_idx: int, camera_yaw_rad: float) -> void:
	facing_index = posmod(new_idx, 4)
	update_view(camera_yaw_rad)


func rotate_cw(camera_yaw_rad: float) -> int:
	facing_index = posmod(facing_index + 1, 4)
	update_view(camera_yaw_rad)
	return facing_index


func get_displayed_frame() -> int:
	return _sprite.frame if _sprite != null else 0


func get_displayed_flip() -> bool:
	return _sprite.flip_h if _sprite != null else false


func get_facing_label() -> String:
	return DIR_LABELS[posmod(facing_index, 4)]
