extends Node
## Lightweight day/time simulation clock driving NPC schedules and sun warmth.

signal minute_changed(day_idx: int, hour: int, minute: int)
signal hour_changed(day_idx: int, hour: int)
signal speed_changed(speed_mult: float)

const DAY_NAMES_ZH: Array[String] = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const DAY_NAMES_EN: Array[String] = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]

## Base rate: 1.0 real second = 1 game minute at 1x speed (1 game hour = 60s at 1x, 20s at 3x).
const MINUTES_PER_SEC: float = 1.0

var day_idx: int = 4 # Friday (周五)
var hour: int = 8
var minute: int = 0
var speed_multiplier: float = 1.0
var paused: bool = false

var _accum_min: float = 0.0


func _process(delta: float) -> void:
	if paused:
		return
	_accum_min += delta * MINUTES_PER_SEC * speed_multiplier
	if _accum_min < 1.0:
		return

	var whole_mins: int = int(_accum_min)
	_accum_min -= float(whole_mins)
	var prev_hour: int = hour
	minute += whole_mins
	while minute >= 60:
		minute -= 60
		hour += 1
		if hour >= 24:
			hour = 0
			day_idx = (day_idx + 1) % 7
	minute_changed.emit(day_idx, hour, minute)
	if hour != prev_hour:
		hour_changed.emit(day_idx, hour)


func cycle_speed() -> float:
	speed_multiplier = 3.0 if speed_multiplier < 2.0 else 1.0
	speed_changed.emit(speed_multiplier)
	return speed_multiplier


func get_time_float() -> float:
	return float(hour) + float(minute) / 60.0


func get_display_text() -> String:
	return "%s %02d:%02d" % [DAY_NAMES_EN[day_idx], hour, minute]


func get_display_text_zh() -> String:
	return "%s %02d:%02d" % [DAY_NAMES_ZH[day_idx], hour, minute]


func set_time(p_day: int, p_hour: int, p_minute: int = 0) -> void:
	day_idx = posmod(p_day, 7)
	hour = clampi(p_hour, 0, 23)
	minute = clampi(p_minute, 0, 59)
	_accum_min = 0.0
	minute_changed.emit(day_idx, hour, minute)
	hour_changed.emit(day_idx, hour)


## Returns gentle morning -> midday -> golden afternoon -> cozy evening lighting values.
func get_lighting_state() -> Dictionary:
	var t: float = get_time_float()
	var sun_col: Color
	var sun_energy: float
	var ambient_energy: float
	var pitch_deg: float = -50.0

	if t < 6.0 or t >= 21.0:
		# Night / early dawn
		sun_col = Color("#9AB4D6")
		sun_energy = 0.24
		ambient_energy = 0.20
		pitch_deg = -40.0
	elif t < 9.5:
		# Morning crisp warm-gold ramp
		var k: float = (t - 6.0) / 3.5
		sun_col = Color("#FFD7A6").lerp(Color("#FFEAD2"), k)
		sun_energy = lerpf(0.55, 0.82, k)
		ambient_energy = lerpf(0.30, 0.42, k)
		pitch_deg = lerpf(-32.0, -48.0, k)
	elif t < 16.0:
		# Bright midday -> pleasant afternoon
		var k2: float = (t - 9.5) / 6.5
		sun_col = Color("#FFEAD2").lerp(Color("#FFF0DC"), sin(k2 * PI))
		sun_energy = 0.82
		ambient_energy = 0.42
		pitch_deg = lerpf(-48.0, -56.0, sin(k2 * PI))
	elif t < 19.5:
		# Golden hour -> sunset amber
		var k3: float = (t - 16.0) / 3.5
		sun_col = Color("#FFEAD2").lerp(Color("#FFB37A"), k3)
		sun_energy = lerpf(0.82, 0.45, k3)
		ambient_energy = lerpf(0.42, 0.28, k3)
		pitch_deg = lerpf(-48.0, -28.0, k3)
	else:
		# Dusk transition into night
		var k4: float = (t - 19.5) / 1.5
		sun_col = Color("#FFB37A").lerp(Color("#9AB4D6"), k4)
		sun_energy = lerpf(0.45, 0.24, k4)
		ambient_energy = lerpf(0.28, 0.20, k4)
		pitch_deg = lerpf(-28.0, -40.0, k4)

	return {
		"sun_color": sun_col,
		"sun_energy": sun_energy,
		"ambient_energy": ambient_energy,
		"pitch_deg": pitch_deg,
	}
