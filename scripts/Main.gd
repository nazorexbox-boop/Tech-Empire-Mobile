extends Node3D

var state: GameState
var sfx: SoundFX
var world: WorldBuilder
var player: PlayerController
var customers: CustomerManager
var ui: MobileUI

var playing: bool = false
var day_closing: bool = false
var active_haggle_customer: Dictionary = {}
var hud_timer: float = 0.0
var save_timer: float = 0.0

func _ready() -> void:
	randomize()

	var arabic_font: Font = null
	if ResourceLoader.exists("res://assets/fonts/Tajawal-Bold.ttf"):
		arabic_font = load("res://assets/fonts/Tajawal-Bold.ttf")

	state = GameState.new()
	add_child(state)

	sfx = SoundFX.new()
	add_child(sfx)

	world = WorldBuilder.new()
	add_child(world)
	world.setup(state, arabic_font)

	player = PlayerController.new()
	add_child(player)
	player.reset_pose()

	customers = CustomerManager.new()
	add_child(customers)
	customers.setup(state, world)
	customers.customer_left_angry.connect(func():
		ui.show_toast("غادر زبون بسبب الانتظار الطويل عند الكاشير!")
	)
	customers.auto_checkout_requested.connect(func(): _do_checkout(true))

	ui = MobileUI.new()
	add_child(ui)
	ui.setup(state, arabic_font)
	_connect_ui()

	_apply_quality_settings()
	world.update_sky(state.time_hour)
	ui.update_hud(0)
	ui.show_title_screen()

func _connect_ui() -> void:
	ui.joystick_changed.connect(func(v: Vector2): player.move_input = v)
	ui.look_dragged.connect(func(d: Vector2): player.apply_look_delta(d, state.touch_sensitivity))
	ui.interact_pressed.connect(_on_interact)
	ui.pause_requested.connect(_open_pause)
	ui.resume_requested.connect(_resume_game)
	ui.open_supplier_requested.connect(func():
		if not day_closing:
			_set_playing(false)
			ui.show_supplier_menu(-1)
	)
	ui.open_upgrades_requested.connect(func():
		if not day_closing:
			_set_playing(false)
			ui.show_upgrades_menu()
	)
	ui.open_life_requested.connect(func():
		if not day_closing:
			_set_playing(false)
			ui.show_life_menu()
	)
	ui.open_report_requested.connect(func():
		if not day_closing:
			_set_playing(false)
			ui.show_report_menu()
	)
	ui.open_settings_requested.connect(func():
		if not day_closing:
			_set_playing(false)
			ui.show_settings_menu()
	)
	ui.new_game_requested.connect(_on_new_game)
	ui.next_day_requested.connect(_on_next_day)
	ui.order_product_requested.connect(_on_order_product)
	ui.price_change_requested.connect(_on_price_change)
	ui.upgrade_buy_requested.connect(_on_buy_upgrade)
	ui.haggle_decision.connect(_on_haggle_decision)
	ui.quality_changed.connect(func(lv: int):
		state.quality_level = lv
		_apply_quality_settings()
		_save_now()
		ui.show_settings_menu()
	)
	ui.sensitivity_changed.connect(func(v: float):
		state.touch_sensitivity = v
		_save_now()
	)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui.modal_open and not day_closing:
			_resume_game()
		elif playing:
			_open_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_now()

func _apply_quality_settings() -> void:
	world.apply_quality(state.quality_level)
	customers.apply_quality(state.quality_level)

func _set_playing(active: bool) -> void:
	playing = active
	player.controls_enabled = active

func _resume_game() -> void:
	if day_closing:
		return
	ui.close_modal()
	_set_playing(true)

func _open_pause() -> void:
	if day_closing:
		return
	_set_playing(false)
	ui.show_pause_menu()

func _on_new_game() -> void:
	customers.clear_all_for_night()
	player.set_carried_box({})
	world.highlight_shelf(-1)
	state.clear_save()
	world.refresh_all_shelves()
	world.refresh_upgrades_visuals()
	world.rebuild_delivery_boxes()
	world.update_sky(state.time_hour)
	player.reset_pose()
	day_closing = false
	ui.show_toast("تم بدء إمبراطورية جديدة!")
	_resume_game()

func _process(delta: float) -> void:
	if not playing:
		return

	state.time_hour += delta * 0.062
	customers.tick(delta)
	_update_prompt_text()

	hud_timer += delta
	if hud_timer >= 0.20:
		hud_timer = 0.0
		ui.update_hud(customers.queue.size())
		world.update_sky(state.time_hour)
		_check_mission()

	save_timer += delta
	if save_timer >= 12.0:
		save_timer = 0.0
		_save_now()

	if state.time_hour >= 22.0:
		_close_day()

func _update_prompt_text() -> void:
	var t: Dictionary = player.current_target
	if player.carried_box.size() > 0:
		var cid: int = int(player.carried_box["item_id"])
		var cqty: int = int(player.carried_box["count"])
		var cname: String = str(state.products[cid]["name"])
		if t.size() > 0 and str(t["type"]) == "shelf" and int(t["id"]) == cid:
			ui.set_prompt("تفريغ الصندوق على الرف: %s (×%d)" % [cname, cqty], true)
		else:
			ui.set_prompt("تحمل صندوق %s (×%d) — اتجه إلى السهم الأخضر" % [cname, cqty], false)
		return

	if t.size() == 0:
		if state.pending_boxes.size() > 0:
			ui.set_prompt("لديك %d صندوق في منطقة الاستلام أمام الباب" % state.pending_boxes.size(), false)
		else:
			ui.set_prompt("انظر إلى الرف أو الكاشير أو الكمبيوتر واضغط «تفاعل»", false)
		return

	var ttype: String = str(t["type"])
	var tid: int = int(t["id"])
	if ttype == "cashier":
		var fc := customers.get_front_customer()
		if fc.size() > 0:
			ui.set_prompt("محاسبة الزبون — %s" % state.format_money(float(fc["price"])), true)
		else:
			ui.set_prompt("الكاشير — لا يوجد زبون جاهز حالياً", false)
	elif ttype == "computer":
		ui.set_prompt("فتح كمبيوتر التوريد لطلب أجهزة جديدة", true)
	elif ttype == "box":
		if tid >= 0 and tid < state.pending_boxes.size():
			var bd: Dictionary = state.pending_boxes[tid]
			var pname: String = str(state.products[int(bd["item_id"])]["name"])
			ui.set_prompt("حمل صندوق: %s (×%d)" % [pname, int(bd["count"])], true)
	elif ttype == "shelf":
		var p: Dictionary = state.products[tid]
		if bool(state.unlocked[tid]):
			ui.set_prompt("%s | المخزون: %d | السعر: %s" % [
				str(p["name"]), int(state.stock[tid]), state.format_money(float(state.prices[tid]))
			], true)
		else:
			ui.set_prompt("قسم مغلق: %s — اضغط لفتحه" % str(p["name"]), true)
	elif ttype == "car":
		ui.set_prompt("سيارتك الخاصة: %s" % state.get_car_name(), true)

func _on_interact() -> void:
	if not playing:
		return
	var t: Dictionary = player.current_target

	# إذا كان اللاعب يحمل صندوقاً
	if player.carried_box.size() > 0:
		var cid: int = int(player.carried_box["item_id"])
		var cqty: int = int(player.carried_box["count"])
		if t.size() > 0 and str(t["type"]) == "shelf" and int(t["id"]) == cid:
			state.stock[cid] = mini(state.capacity, int(state.stock[cid]) + cqty)
			state.xp += 6
			player.set_carried_box({})
			world.highlight_shelf(-1)
			world.refresh_shelf(cid)
			sfx.play("place")
			ui.show_toast("تم ترتيب %d قطعة من %s على الرف!" % [cqty, str(state.products[cid]["name"])])
			_save_now()
		else:
			ui.show_toast("اتجه إلى رف %s المحدد بالسهم الأخضر!" % str(state.products[cid]["name"]))
			sfx.play("error")
		return

	if t.size() == 0:
		ui.show_toast("اقترب أكثر وانظر نحو الشيء المطلوب")
		return

	var ttype: String = str(t["type"])
	var tid: int = int(t["id"])

	if ttype == "cashier":
		_do_checkout(false)
	elif ttype == "computer":
		_set_playing(false)
		ui.show_supplier_menu(-1)
	elif ttype == "box":
		if tid >= 0 and tid < state.pending_boxes.size():
			var b: Dictionary = state.pending_boxes[tid]
			state.pending_boxes.remove_at(tid)
			player.set_carried_box(b)
			world.rebuild_delivery_boxes()
			world.highlight_shelf(int(b["item_id"]))
			sfx.play("pickup")
			ui.show_toast("حملت الصندوق! ضعه على الرف المشار إليه بالسهم الأخضر")
	elif ttype == "shelf":
		_set_playing(false)
		if bool(state.unlocked[tid]):
			ui.show_supplier_menu(tid)
		else:
			ui.show_upgrades_menu()
	elif ttype == "car":
		sfx.play("win")
		ui.show_toast("يا وحش! سيارتك %s جاهزة في الموقف" % state.get_car_name())

func _do_checkout(is_auto: bool) -> void:
	var c := customers.get_front_customer()
	if c.size() == 0:
		if not is_auto:
			ui.show_toast("لا يوجد زبون عند الكاشير الآن")
		return

	var item_id: int = int(c["item_id"])
	var ask_price: float = float(c["price"])

	# نظام المساومة التفاعلي (عند المحاسبة اليدوية للأجهزة بقيمة 100$ فأكثر)
	if not is_auto and not bool(c["haggled"]) and ask_price >= 100.0 and randf() < 0.28:
		c["haggled"] = true
		active_haggle_customer = c
		var offer: float = round(ask_price * randf_range(0.85, 0.92))
		_set_playing(false)
		ui.show_haggle_dialog(str(state.products[item_id]["name"]), ask_price, offer)
		return

	_complete_sale(c, ask_price, 0.6)

func _on_haggle_decision(action: String, target_price: float) -> void:
	var c: Dictionary = active_haggle_customer
	active_haggle_customer = {}
	_resume_game()
	if c.size() == 0:
		return

	var item_id: int = int(c["item_id"])
	var base_price: float = float(state.products[item_id]["base"])
	if action == "accept":
		_complete_sale(c, target_price, 1.8)
	elif action == "mid":
		if randf() < 0.72:
			_complete_sale(c, target_price, 1.0)
		else:
			customers.release_customer_item(c)
			customers.send_customer_away(c)
			state.today_missed += 1
			sfx.play("error")
			ui.show_toast("رفض الزبون العرض الوسط وغادر المتجر")
	else:
		var ok_chance: float = 0.55 if target_price <= base_price * 1.12 else 0.25
		if randf() < ok_chance:
			_complete_sale(c, target_price, 0.3)
		else:
			customers.release_customer_item(c)
			customers.send_customer_away(c)
			state.today_missed += 1
			state.reputation = clampf(state.reputation - 0.8, 0.0, 100.0)
			sfx.play("error")
			ui.show_toast("لم يقتنع الزبون بالسعر وغادر")

func _complete_sale(c: Dictionary, final_price: float, rep_gain: float) -> void:
	c["paid"] = true
	c["reserved"] = false
	var item_id: int = int(c["item_id"])
	state.money += final_price
	state.revenue += final_price
	state.today_revenue += final_price
	state.sales += 1
	state.today_sales += 1
	state.xp += 12
	state.reputation = clampf(state.reputation + rep_gain, 0.0, 100.0)
	customers.send_customer_away(c)

	world.set_cashier_screen("+" + state.format_money(final_price))
	sfx.play("cash")
	ui.show_toast("تم بيع %s  +%s" % [str(state.products[item_id]["name"]), state.format_money(final_price)])
	_save_now()

func _on_order_product(item_id: int, qty: int) -> void:
	if not bool(state.unlocked[item_id]):
		return
	var p: Dictionary = state.products[item_id]
	var cost: float = float(p["cost"])
	var res_dict := customers.get_reserved_counts()
	var carried_cnt: int = int(player.carried_box["count"]) if (player.carried_box.size() > 0 and int(player.carried_box["item_id"]) == item_id) else 0
	var space_left: int = state.capacity - int(state.stock[item_id]) - state.get_pending_count_for(item_id) - int(res_dict.get(item_id, 0)) - carried_cnt
	var afford: int = int(floor(state.money / cost))
	var actual: int = mini(qty, mini(space_left, afford))

	if actual <= 0:
		sfx.play("error")
		ui.show_toast("الرصيد غير كافٍ أو الرف ممتلئ بالطلبات!")
		return

	state.money -= float(actual) * cost
	state.today_cost += float(actual) * cost
	state.pending_boxes.append({"item_id": item_id, "count": actual})
	world.rebuild_delivery_boxes()
	sfx.play("beep")
	ui.show_toast("وصل صندوق %s (×%d) إلى منطقة الاستلام أمام الباب!" % [str(p["name"]), actual])
	_save_now()
	ui.show_supplier_menu(-1)

func _on_price_change(item_id: int, delta_val: int) -> void:
	var p: Dictionary = state.products[item_id]
	var min_p: int = int(p["cost"])
	var max_p: int = int(p["base"]) * 3
	state.prices[item_id] = clampi(int(state.prices[item_id]) + delta_val, min_p, max_p)
	world.refresh_shelf(item_id)
	sfx.play("beep")
	_save_now()
	ui.show_supplier_menu(-1)

func _on_buy_upgrade(code: String) -> void:
	var costs: Dictionary = {
		"unlock_laptop": 450, "unlock_console": 600, "unlock_titan": 900,
		"unlock_pc": 1400, "cashier": 500, "rgb": 250, "capacity": 400,
		"ads": 250 + state.ads_level * 250,
		"car_sedan": 3500, "car_carbon": 12000, "house_apt": 5000, "house_villa": 25000
	}
	if not costs.has(code):
		return
	var price: float = float(costs[code])
	if state.money < price:
		sfx.play("error")
		ui.show_toast("تحتاج إلى المزيد من المال (%s)" % state.format_money(price))
		return

	state.money -= price
	state.today_upgrades += price
	state.xp += 35

	var is_life: bool = false
	if code == "unlock_laptop":
		state.unlocked[7] = true
	elif code == "unlock_console":
		state.unlocked[8] = true
	elif code == "unlock_titan":
		state.unlocked[2] = true
	elif code == "unlock_pc":
		state.unlocked[9] = true
	elif code == "cashier":
		state.has_cashier = true
	elif code == "rgb":
		state.has_rgb_decor = true
		state.reputation = clampf(state.reputation + 15.0, 0.0, 100.0)
	elif code == "capacity":
		state.capacity = 24
	elif code == "ads":
		state.ads_level = mini(3, state.ads_level + 1)
	elif code == "car_sedan":
		state.car_level = maxi(state.car_level, 1)
		state.reputation = clampf(state.reputation + 8.0, 0.0, 100.0)
		is_life = true
	elif code == "car_carbon":
		state.car_level = 2
		state.reputation = clampf(state.reputation + 20.0, 0.0, 100.0)
		is_life = true
	elif code == "house_apt":
		state.house_level = maxi(state.house_level, 1)
		is_life = true
	elif code == "house_villa":
		state.house_level = 2
		state.reputation = clampf(state.reputation + 25.0, 0.0, 100.0)
		is_life = true

	world.refresh_all_shelves()
	world.refresh_upgrades_visuals()
	sfx.play("win")
	ui.show_toast("مبروك! تم التطوير بنجاح")
	_save_now()
	if is_life:
		ui.show_life_menu()
	else:
		ui.show_upgrades_menu()

func _check_mission() -> void:
	if state.mission_index >= state.missions.size():
		return
	var ms: Dictionary = state.missions[state.mission_index]
	if state.get_metric(str(ms["key"])) >= float(ms["target"]):
		var rew: float = float(ms["reward"])
		state.money += rew
		state.xp += 60
		state.mission_index += 1
		sfx.play("win")
		ui.show_toast("أنجزت المهمة! المكافأة +%s" % state.format_money(rew))
		_save_now()

func _close_day() -> void:
	day_closing = true
	_set_playing(false)
	customers.clear_all_for_night()

	# إرجاع الصندوق المحمول إلى منطقة الاستلام حتى لا يضيع
	if player.carried_box.size() > 0:
		state.pending_boxes.append(player.carried_box)
		player.set_carried_box({})
		world.highlight_shelf(-1)
		world.rebuild_delivery_boxes()

	var expense: float = state.get_daily_expense()
	state.money -= expense
	var net: float = state.today_revenue - state.today_cost - state.today_upgrades - expense

	var old_day: int = state.day
	var old_rev: float = state.today_revenue
	var old_sales: int = state.today_sales
	var old_missed: int = state.today_missed

	state.day += 1
	state.time_hour = 8.0
	state.today_revenue = 0.0
	state.today_cost = 0.0
	state.today_upgrades = 0.0
	state.today_sales = 0
	state.today_missed = 0
	state.reputation = clampf(state.reputation + 1.0, 0.0, 100.0)
	_save_now()

	ui.show_daily_report(old_day, old_rev, old_sales, old_missed, expense, net)

func _on_next_day() -> void:
	day_closing = false
	var has_any_stock: bool = state.pending_boxes.size() > 0
	for q in state.stock:
		if int(q) > 0:
			has_any_stock = true
	if state.money < 20.0 and not has_any_stock:
		state.money = 150.0
		ui.show_toast("تم منحك دعماً طارئاً بقيمة $150 لمواصلة التجارة")
	player.reset_pose()
	world.update_sky(state.time_hour)
	_save_now()
	_resume_game()

func _save_now() -> void:
	if state and customers and player:
		state.save_game(customers.get_reserved_counts(), player.carried_box)
