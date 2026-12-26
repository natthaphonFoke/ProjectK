class_name Realm
extends RefCounted
## ตำแหน่งบนโต๊ะแผนที่ (x, z) tools/blender/realm.py อ่านค่าจากไฟล์นี้ แก้แล้วต้องสร้าง realm.glb ใหม่

const HOME := Vector2(0.0, 0.6)
## เรียงตาม Region.Place
const SITES: Array[Vector2] = [
	Vector2(-10.6, 4.2), Vector2(6.6, 5.6), Vector2(11.0, -5.2), Vector2(-2.6, 6.6),
	Vector2(-4.6, -3.6), Vector2(10.6, 0.8), Vector2(4.2, -4.6), Vector2(-10.2, -5.4)]
## จุดที่ถนนโค้งไปหา
const BENDS: Array[Vector2] = [
	Vector2(-5.6, 1.6), Vector2(4.4, 1.8), Vector2(7.6, -1.0), Vector2(0.8, 4.2),
	Vector2(-3.8, 0.0), Vector2(5.6, 1.6), Vector2(1.0, -3.0), Vector2(-6.6, -0.6)]


## จุดบนถนน far 0 คือเมืองเรา 1 คือที่หมาย
static func on_road(place: Region.Place, far: float) -> Vector2:
	var a := HOME.lerp(BENDS[place], far)
	return a.lerp(BENDS[place].lerp(SITES[place], far), far)
