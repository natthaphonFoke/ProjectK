class_name FightCloud
extends Control
## เมฆต่อสู้แบบการ์ตูน วาดด้วยโค้ดทั้งก้อน ก้อนควันกระเพื่อม มีดาว ดาบ และเส้นแรงโผล่ออกมาเป็นจังหวะ

const INK := Color("5b5560")
const SHADE := Color("d5dbe4")
const STARS: Array[Color] = [Color("ffc62e"), Color("ff6b52"), Color("7cc4f4")]

var _now := randf() * 9.0
var _swords: Texture2D = Kit.glyph(&"swords")


func _init(across := 58.0) -> void:
	custom_minimum_size = Vector2(across, across)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_now += delta
		queue_redraw()


func _draw() -> void:
	paint(self, size / 2.0, minf(size.x, size.y) * 0.5, _now, _swords)


## radius คือขอบนอกสุดของก้อน
static func paint(canvas: CanvasItem, middle: Vector2, radius: float, now: float, swords: Texture2D) -> void:
	# เส้นแรงและดาวที่พุ่งออกจากก้อน อยู่หลังควัน
	for i in 7:
		var beat := fposmod(now * 1.3 + i * 0.37, 1.0)
		var way := Vector2.from_angle(i * TAU / 7.0 + floorf(now * 1.3 + i * 0.37) * 1.9)
		var far := radius * lerpf(0.55, 1.05, beat)
		var fade := 1.0 - beat * beat
		if i % 2:
			canvas.draw_line(middle + way * far * 0.72, middle + way * far, Color(INK, fade), radius * 0.055, true)
		else:
			_star(canvas, middle + way * far, radius * 0.20 * (0.6 + 0.5 * beat), now * 3.0 + i, Color(STARS[i % 3], fade))
	var puffs: Array[Vector3] = []
	for i in 9:
		var turn := i * TAU / 9.0 + sin(now * 2.1 + i) * 0.10
		var far := radius * (0.40 + 0.05 * sin(now * 7.0 + i * 2.3))
		puffs.append(Vector3(cos(turn) * far, sin(turn) * far * 0.86, radius * (0.27 + 0.035 * sin(now * 9.0 + i * 1.7))))
	for puff in puffs:
		canvas.draw_circle(middle + Vector2(puff.x, puff.y), puff.z + radius * 0.045, INK, true, -1.0, true)
	for puff in puffs:
		canvas.draw_circle(middle + Vector2(puff.x, puff.y + radius * 0.02), puff.z, SHADE, true, -1.0, true)
	for puff in puffs:
		canvas.draw_circle(middle + Vector2(puff.x * 0.94, puff.y * 0.92 - radius * 0.045), puff.z * 0.90, Color.WHITE, true, -1.0, true)
	canvas.draw_circle(middle + Vector2(0, -radius * 0.03), radius * 0.45, Color.WHITE, true, -1.0, true)
	# ดาบไขว้สั่นอยู่กลางก้อน
	var room := radius * (0.86 + 0.07 * sin(now * 11.0))
	canvas.draw_set_transform(middle + Vector2(sin(now * 23.0), cos(now * 19.0)) * radius * 0.03, sin(now * 6.0) * 0.16)
	canvas.draw_texture_rect(swords, Rect2(-Vector2.ONE * room / 2.0, Vector2.ONE * room), false)
	canvas.draw_set_transform(Vector2.ZERO)


static func _star(canvas: CanvasItem, at: Vector2, radius: float, turn: float, color: Color) -> void:
	if radius < 0.5 or color.a < 0.02:
		return
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(turn + i * PI / 5.0) * radius * (1.0 if i % 2 == 0 else 0.46))
	canvas.draw_colored_polygon(points, color)
