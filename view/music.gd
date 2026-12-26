class_name Music
extends Node
## เพลงประกอบ เลือกตามเวลา ฤดู และภัย เล่นจบเพลงแล้วเงียบไปพักหนึ่งให้ได้ยินเสียงเมือง

const FOLDER := "res://assets/music/%s.ogg"
const BUS := &"Music"
const DEFAULT_VOLUME := 0.6
const DAY: Array[StringName] = [&"meadow", &"market"]
const SNOW := &"snow"
const DUSK := &"dusk"
const DANGER := &"danger"
## หลังชั่วโมงนี้หรือก่อนเช้าเป็นเพลงยามค่ำ
const EVENING := 18.5
const MORNING := 5.5
## วินาทีที่เงียบระหว่างเพลง
const PAUSE := Vector2(35.0, 80.0)
const FIRST_PAUSE := 4.0
## สัดส่วนความดังที่เปลี่ยนได้ต่อวินาที
const FADE := 0.45

## null คืออยู่หน้าแรก เล่นเพลงทุ่งหญ้าไปเรื่อยๆ
var sim: Simulation
## งานเทศกาลมีเพลงเต้นรำของตัวเอง
var _calm := AudioStreamPlayer.new()
var _danger := AudioStreamPlayer.new()
var _last := &""
var _wait := FIRST_PAUSE


func _ready() -> void:
	# หยุดเกมแล้วเพลงยังเล่นต่อ
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_volume(Settings.read("sound", "music", DEFAULT_VOLUME))
	for player: AudioStreamPlayer in [_calm, _danger]:
		player.bus = BUS
		player.volume_linear = 0.0
		add_child(player)
	var loop: AudioStreamOggVorbis = load(FOLDER % DANGER)
	loop.loop = true
	_danger.stream = loop


static func set_volume(volume: float) -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_volume_linear(bus, volume)
	AudioServer.set_bus_mute(bus, volume <= 0.0)


## เพลงที่เข้ากับตอนนี้ ไม่ซ้ำเพลงที่เพิ่งจบถ้ามีให้เลือก
static func pick(hour: float, season: Seasons.Kind, last := &"") -> StringName:
	if hour >= EVENING or hour < MORNING:
		return DUSK
	if season == Seasons.Kind.WINTER and last != SNOW:
		return SNOW
	return DAY[(DAY.find(last) + 1) % DAY.size()]


func is_in_danger() -> bool:
	return sim != null and not sim.raids.is_calm() and sim.raids.foes.any(func(enemy: Foe) -> bool: return enemy.spotted or enemy.kind != Foe.Kind.THIEF)


func now_playing() -> StringName:
	return DANGER if _danger.playing and _danger.volume_linear > _calm.volume_linear else _last if _calm.playing else &""


func _process(delta: float) -> void:
	var danger := is_in_danger()
	var party := sim != null and sim.festival.is_on
	_fade(_danger, danger, delta)
	_fade(_calm, not danger and not party, delta)
	if _calm.playing or danger or party:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_last = pick(sim.hour(), sim.season(), _last) if sim else DAY[0]
	_calm.stream = load(FOLDER % _last)
	_calm.play()
	_wait = randf_range(PAUSE.x, PAUSE.y) if sim else FIRST_PAUSE


## เบาจนเงียบแล้วหยุดเล่น เพลงภัยเริ่มใหม่ทุกครั้งที่ภัยมา
func _fade(player: AudioStreamPlayer, on: bool, delta: float) -> void:
	if on and player == _danger and not player.playing:
		player.play()
	player.volume_linear = move_toward(player.volume_linear, 1.0 if on else 0.0, delta * FADE)
	if not on and player.playing and player.volume_linear <= 0.0:
		player.stop()
