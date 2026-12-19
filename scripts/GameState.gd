extends Node
class_name GameState

const SAVE_PATH := "user://tech_empire_mobile_v1.json"

# كتالوج الأجهزة الإلكترونية (10 منتجات أساسية في الإصدار v0.1)
var products: Array = [
	{
		"id": 0, "name": "هاتف Nova Lite 10", "cat": "phone",
		"cost": 75, "base": 115, "color": Color(0.20, 0.72, 0.98),
		"pos": Vector3(-4.5, 0.0, -5.5), "rot": 0.0, "start_unlocked": true
	},
	{
		"id": 1, "name": "هاتف Orion X5", "cat": "phone",
		"cost": 220, "base": 320, "color": Color(0.55, 0.36, 0.96),
		"pos": Vector3(-1.5, 0.0, -5.5), "rot": 0.0, "start_unlocked": true
	},
	{
		"id": 2, "name": "هاتف Titan Ultra", "cat": "phone",
		"cost": 650, "base": 890, "color": Color(0.95, 0.74, 0.22),
		"pos": Vector3(1.5, 0.0, -5.5), "rot": 0.0, "start_unlocked": false
	},
	{
		"id": 3, "name": "تابلت Pad Air", "cat": "tablet",
		"cost": 180, "base": 265, "color": Color(0.22, 0.85, 0.65),
		"pos": Vector3(4.5, 0.0, -5.5), "rot": 0.0, "start_unlocked": true
	},
	{
		"id": 4, "name": "ماوس ألعاب RGB", "cat": "mouse",
		"cost": 15, "base": 28, "color": Color(0.96, 0.26, 0.45),
		"pos": Vector3(-5.9, 0.0, -2.8), "rot": PI * 0.5, "start_unlocked": true
	},
	{
		"id": 5, "name": "كيبورد ميكانيكي", "cat": "keyboard",
		"cost": 35, "base": 62, "color": Color(0.16, 0.88, 0.82),
		"pos": Vector3(-5.9, 0.0, -0.2), "rot": PI * 0.5, "start_unlocked": true
	},
	{
		"id": 6, "name": "سماعة ألعاب Pro", "cat": "headset",
		"cost": 28, "base": 52, "color": Color(0.98, 0.52, 0.18),
		"pos": Vector3(-5.9, 0.0, 2.4), "rot": PI * 0.5, "start_unlocked": true
	},
	{
		"id": 7, "name": "لابتوب UltraBook", "cat": "laptop",
		"cost": 420, "base": 595, "color": Color(0.75, 0.83, 0.90),
		"pos": Vector3(5.9, 0.0, -2.8), "rot": -PI * 0.5, "start_unlocked": false
	},
	{
		"id": 8, "name": "جهاز Console X", "cat": "console",
		"cost": 340, "base": 485, "color": Color(0.24, 0.46, 0.96),
		"pos": Vector3(5.9, 0.0, -0.2), "rot": -PI * 0.5, "start_unlocked": false
	},
	{
		"id": 9, "name": "حاسوب Gaming PC", "cat": "pc",
		"cost": 780, "base": 1120, "color": Color(0.86, 0.24, 0.92),
		"pos": Vector3(5.9, 0.0, 2.4), "rot": -PI * 0.5, "start_unlocked": false
	}
]

var missions: Array = [
	{"title": "بع 5 أجهزة إلكترونية", "key": "sales", "target": 5, "reward": 120},
	{"title": "حقق مبيعات بقيمة $500", "key": "revenue", "target": 500, "reward": 200},
	{"title": "بع 20 جهازاً إلكترونياً", "key": "sales", "target": 20, "reward": 350},
	{"title": "حقق مبيعات بقيمة $2,500", "key": "revenue", "target": 2500, "reward": 600},
	{"title": "اجمع $4,000 لشراء أول سيارة", "key": "money", "target": 4000, "reward": 800},
	{"title": "بع 80 جهازاً إلكترونياً", "key": "sales", "target": 80, "reward": 1500},
	{"title": "اجمع $15,000 لامتلاك الكاربون فايبر", "key": "money", "target": 15000, "reward": 3000},
	{"title": "حقق مبيعات بقيمة $50,000", "key": "revenue", "target": 50000, "reward": 8000}
]

var money: float = 1500.0
var day: int = 1
var time_hour: float = 8.0
var reputation: float = 30.0
var xp: int = 0
var capacity: int = 12

var stock: Array = []
var prices: Array = []
var unlocked: Array = []
var pending_boxes: Array = [] # Array of {"item_id": int, "count": int}

var has_cashier: bool = false
var has_rgb_decor: bool = false
var ads_level: int = 0

# الحياة الشخصية (السيارات والمنازل)
# car_level: 0=مشي، 1=سيدان حديثة، 2=دفع رباعي كاربون فايبر
var car_level: int = 0
# house_level: 0=غرفة إيجار، 1=شقة حديثة، 2=فيلا فاخرة
var house_level: int = 0

var sales: int = 0
var revenue: float = 0.0
var today_revenue: float = 0.0
var today_cost: float = 0.0
var today_upgrades: float = 0.0
var today_sales: int = 0
var today_missed: int = 0
var mission_index: int = 0

# إعدادات الهاتف
var quality_level: int = 1 # 0=منخفض، 1=متوسط، 2=عالٍ
var touch_sensitivity: float = 1.0

func _ready() -> void:
	reset_defaults()
	load_game()

func reset_defaults() -> void:
	money = 1500.0
	day = 1
	time_hour = 8.0
	reputation = 30.0
	xp = 0
	capacity = 12
	has_cashier = false
	has_rgb_decor = false
	ads_level = 0
	car_level = 0
	house_level = 0
	sales = 0
	revenue = 0.0
	today_revenue = 0.0
	today_cost = 0.0
	today_upgrades = 0.0
	today_sales = 0
	today_missed = 0
	mission_index = 0
	pending_boxes = []

	stock = [4, 2, 0, 2, 6, 5, 5, 0, 0, 0]
	prices = []
	unlocked = []
	for p in products:
		prices.append(int(p["base"]))
		unlocked.append(bool(p["start_unlocked"]))

func format_money(amount: float) -> String:
	var neg: bool = amount < 0.0
	var val: int = int(round(abs(amount)))
	var s: String = str(val)
	var out: String = ""
	var cnt: int = 0
	for i in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[i] + out
		cnt += 1
	return ("-$" if neg else "$") + out

func get_daily_expense() -> float:
	var store_rent: float = 25.0
	var home_rent: float = 10.0 if house_level == 0 else 0.0
	var salary: float = 35.0 if has_cashier else 0.0
	return store_rent + home_rent + salary

func get_house_name() -> String:
	if house_level == 1:
		return "شقة حديثة"
	elif house_level >= 2:
		return "فيلا فاخرة"
	return "غرفة صغيرة (إيجار)"

func get_car_name() -> String:
	if car_level == 1:
		return "سيارة سيدان حديثة"
	elif car_level >= 2:
		return "دفع رباعي كاربون فايبر"
	return "لا توجد سيارة (المشي)"

func get_level() -> int:
	return 1 + int(xp / 150)

func get_pending_count_for(item_id: int) -> int:
	var total: int = 0
	for b in pending_boxes:
		if int(b["item_id"]) == item_id:
			total += int(b["count"])
	return total

func get_metric(key: String) -> float:
	if key == "sales":
		return float(sales)
	elif key == "revenue":
		return revenue
	elif key == "money":
		return money
	return 0.0

func save_game(extra_reserved: Dictionary = {}, carried_box: Dictionary = {}) -> void:
	var save_stock: Array = stock.duplicate()
	for k in extra_reserved.keys():
		var idx: int = int(k)
		if idx >= 0 and idx < save_stock.size():
			save_stock[idx] = int(save_stock[idx]) + int(extra_reserved[k])

	var save_boxes: Array = []
	for b in pending_boxes:
		save_boxes.append({"item_id": int(b["item_id"]), "count": int(b["count"])})
	if carried_box.size() > 0:
		save_boxes.append({
			"item_id": int(carried_box["item_id"]),
			"count": int(carried_box["count"])
		})

	var payload: Dictionary = {
		"money": money,
		"day": day,
		"time_hour": time_hour,
		"reputation": reputation,
		"xp": xp,
		"capacity": capacity,
		"stock": save_stock,
		"prices": prices,
		"unlocked": unlocked,
		"pending_boxes": save_boxes,
		"has_cashier": has_cashier,
		"has_rgb_decor": has_rgb_decor,
		"ads_level": ads_level,
		"car_level": car_level,
		"house_level": house_level,
		"sales": sales,
		"revenue": revenue,
		"today_revenue": today_revenue,
		"today_cost": today_cost,
		"today_upgrades": today_upgrades,
		"today_sales": today_sales,
		"today_missed": today_missed,
		"mission_index": mission_index,
		"quality_level": quality_level,
		"touch_sensitivity": touch_sensitivity
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var raw: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if not d.has("stock") or d["stock"].size() != products.size():
		return

	money = float(d.get("money", 1500.0))
	day = int(d.get("day", 1))
	time_hour = clampf(float(d.get("time_hour", 8.0)), 8.0, 21.8)
	reputation = clampf(float(d.get("reputation", 30.0)), 0.0, 100.0)
	xp = int(d.get("xp", 0))
	capacity = int(d.get("capacity", 12))
	has_cashier = bool(d.get("has_cashier", false))
	has_rgb_decor = bool(d.get("has_rgb_decor", false))
	ads_level = int(d.get("ads_level", 0))
	car_level = int(d.get("car_level", 0))
	house_level = int(d.get("house_level", 0))
	sales = int(d.get("sales", 0))
	revenue = float(d.get("revenue", 0.0))
	today_revenue = float(d.get("today_revenue", 0.0))
	today_cost = float(d.get("today_cost", 0.0))
	today_upgrades = float(d.get("today_upgrades", 0.0))
	today_sales = int(d.get("today_sales", 0))
	today_missed = int(d.get("today_missed", 0))
	mission_index = int(d.get("mission_index", 0))
	quality_level = clampi(int(d.get("quality_level", 1)), 0, 2)
	touch_sensitivity = clampf(float(d.get("touch_sensitivity", 1.0)), 0.4, 2.2)

	stock = []
	for v in d["stock"]:
		stock.append(int(v))
	prices = []
	for v in d["prices"]:
		prices.append(int(v))
	unlocked = []
	for v in d["unlocked"]:
		unlocked.append(bool(v))
	pending_boxes = []
	if d.has("pending_boxes") and typeof(d["pending_boxes"]) == TYPE_ARRAY:
		for b in d["pending_boxes"]:
			if typeof(b) == TYPE_DICTIONARY:
				pending_boxes.append({
					"item_id": int(b.get("item_id", 0)),
					"count": int(b.get("count", 1))
				})

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	reset_defaults()
