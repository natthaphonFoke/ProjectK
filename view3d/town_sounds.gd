class_name TownSounds
extends Node3D
## เสียงของเมือง: ธรรมชาติตามเวลาและความสูงของกล้อง เสียงทำงานจากจุดที่คนทำ และเสียงเหตุการณ์
## เสียงทั้งหมดสร้างจาก tools/audio/make_sounds.py

const FOLDER := "res://assets/sounds/%s.ogg"
## เครื่องมือที่มีเสียง และจำนวนเสียงที่สลับกัน
const STRIKES: Dictionary[StringName, int] = {&"axe": 3, &"pick": 3, &"rake": 1, &"bow": 1, &"hit": 3, &"bite": 1,
	&"slash": 1, &"magic": 1, &"heal": 1, &"horn_short": 1, &"loom": 1, &"mug": 1, &"water": 1}
const VOICES := 12
## เสียงทำงานพร้อมกันหลายคนเว้นอย่างน้อยเท่านี้ กันเสียงซ้อนจนดัง
const STRIKE_GAP_MS := 45
const REACH := 65.0
## ระยะกล้องที่ได้ยินเสียงใกล้พื้นเต็มที่ และที่เหลือแต่ลม
const LOW := 20.0
const HIGH := 90.0
const FADE_SPEED := 1.5

var _ambience: Dictionary[StringName, AudioStreamPlayer] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _events := AudioStreamPlayer.new()
var _next_voice := 0
var _last_strike := 0
## เสียงเตือนภัย แยกจากเสียงเหตุการณ์อื่นเพื่อไม่ให้ถูกตัด
var _alarm := AudioStreamPlayer.new()


func _ready() -> void:
	for kind: StringName in [&"loop_birds", &"loop_crickets", &"loop_wind"]:
		var player := AudioStreamPlayer.new()
		player.stream = _looped(kind)
		player.volume_linear = 0.0
		add_child(player)
		player.play()
		_ambience[kind] = player
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		_tune(voice)
		add_child(voice)
		_voices.append(voice)
	_events.max_polyphony = 4
	_events.volume_db = -5.0
	add_child(_events)
	_alarm.volume_db = -7.0
	add_child(_alarm)


## เสียงวนที่อยู่กับที่ เช่นกองไฟ ยังไม่เริ่มเล่น
static func loop_at(kind: StringName, volume: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = _looped(kind)
	_tune(player)
	player.volume_db = volume
	return player


func update(hour: float, camera_distance: float, delta: float) -> void:
	var near := 1.0 - smoothstep(LOW, HIGH, camera_distance)
	var day := smoothstep(4.8, 6.5, hour) * (1.0 - smoothstep(18.0, 19.8, hour))
	var goals: Dictionary[StringName, float] = {
		&"loop_birds": day * lerpf(0.10, 0.40, near) * (1.0 - 0.8 * Look.season.w), &"loop_crickets": (1.0 - day) * lerpf(0.05, 0.24, near) * (1.0 - Look.season.w),
		&"loop_wind": lerpf(0.42, 0.12, near) * (1.0 + 0.6 * Look.season.w)}
	for kind in goals:
		_ambience[kind].volume_linear = move_toward(_ambience[kind].volume_linear, goals[kind], delta * FADE_SPEED * 0.4)


func strike(tool: StringName, place: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if not STRIKES.has(tool) or now - _last_strike < STRIKE_GAP_MS:
		return
	_last_strike = now
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	var count := STRIKES[tool]
	voice.stream = load(FOLDER % (tool if count == 1 else StringName("%s_%d" % [tool, randi() % count])))
	voice.position = place
	voice.pitch_scale = randf_range(0.93, 1.07)
	voice.play()


func event(kind: StringName) -> void:
	_events.stream = load(FOLDER % kind)
	_events.play()


func alarm(kind: StringName) -> void:
	_alarm.stream = load(FOLDER % kind)
	_alarm.play()


static func _tune(player: AudioStreamPlayer3D) -> void:
	player.unit_size = 14.0
	player.max_distance = REACH
	player.attenuation_filter_cutoff_hz = 20500.0


static func _looped(kind: StringName) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load(FOLDER % kind)
	stream.loop = true
	return stream
