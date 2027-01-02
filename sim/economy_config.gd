class_name EconomyConfig
extends RefCounted
## ตัวเลขของเศรษฐกิจช่วงต้นเกม (T164) ปรับสมดุลที่ไฟล์นี้ที่เดียว เงินทุกจำนวนเป็นทองแดง (Currency)
## ราคาก่อสร้าง ค่าเช่า และเวลาสร้างอยู่ที่ PlotWorks ราคารับซื้อและที่เก็บของแต่ละชนิดอยู่ที่ ResourceRegistry

const COPPER_PER_SILVER := 100
const SILVER_PER_GOLD := 100

## เมืองใหม่: เงินเมือง คนเริ่มเกม และกี่คนที่รู้ความถนัดแล้วหนึ่งงาน
const START_COPPER := 10000
const START_PEOPLE := 5
const START_KNOWN := 2

## โกดังหนึ่งหลังเก็บของเพิ่มได้ชนิดละเท่าไร
const WAREHOUSE_ROOM := 200

## ราคารับซื้อต่อหน่วยต่ำสุดที่จ่าย
const LEAST_PRICE := 1
## ยิ่งของเต็มคลังยิ่งรับซื้อถูก: [เต็มไม่เกินกี่ % จ่ายกี่ % ของราคาเต็ม ชื่อ]
const PRICE_TIERS: Array[Array] = [[50, 100, "ราคาปกติ"], [80, 70, "ของเริ่มเยอะ"], [100, 40, "ของล้นคลัง"]]

## ใบสั่งซื้อและเช็คเมือง (T167): หนึ่งวันยาวกี่วินาที เช็คครบกำหนดในกี่วัน
const DAY_SECONDS := 300.0
const CHEQUE_DAYS := 3
## ความไว้ใจของเมืองตอนเริ่ม ลดวันละเท่าไรตอนหยุดงาน และฟื้นวันละเท่าไรตอนปกติ
const TRUST_START := 70
const TRUST_LOSS := 10
const TRUST_GAIN := 5
## ตลาด: ซื้อครั้งละกี่ทองแดง ซื้อแล้วกี่วินาทีจึงอยากซื้ออีก โอกาสที่คนว่างจะเดินไป และไปไกลได้กี่ช่อง
const MARKET_PRICE := 5
const MARKET_AGAIN_SECONDS := 45.0
const MARKET_CHANCE := 0.5
const MARKET_REACH := 30.0

## ส่งของครบกี่เที่ยวจึงรู้ว่าคนนั้นเก่งและชอบงานนั้นแค่ไหน
const DISCOVERY_TRIPS_REQUIRED := 3
## เก็บของเร็วแค่ไหนตาม Knacks.Aptitude
const APTITUDE_SPEED: Array[float] = [0.75, 1.0, 1.25, 1.5]
## โอกาสสุ่มได้แต่ละระดับของ Knacks.Aptitude และ Knacks.Preference
const APTITUDE_ODDS: Array[float] = [25.0, 40.0, 25.0, 10.0]
const PREFERENCE_ODDS: Array[float] = [20.0, 40.0, 25.0, 15.0]

## ไปตัดไม้และขุดหินในพื้นที่ที่สั่งได้ไกลจากศาลากลางกี่ช่อง
const ZONE_REACH := 60.0
## จ้างเร่งด่วน (T166): ค่าจ้างต่อช่อง วิ่งไปทำเร็วเท่านี้ (ช่องต่อวินาที) และลงมือเร็วกว่าปกติกี่เท่า
const URGENT_WAGE := 5
const URGENT_PACE := 2.8
const URGENT_HASTE := 1.6
## คลังเต็มทั้งที่ใบสั่งซื้อยังไม่ครบ ถือของรอแล้วลองส่งใหม่ทุกกี่วินาที
const WAIT_SECONDS := 2.0
