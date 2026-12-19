extends CanvasLayer
class_name MobileUI

signal joystick_changed(vec: Vector2)
signal look_dragged(delta_px: Vector2)
signal interact_pressed
signal open_supplier_requested
signal open_upgrades_requested
signal open_life_requested
signal open_report_requested
signal open_settings_requested
signal pause_requested
signal resume_requested
signal new_game_requested
signal next_day_requested
signal order_product_requested(item_id: int, qty: int)
signal price_change_requested(item_id: int, delta_val: int)
signal upgrade_buy_requested(code: String)
signal haggle_decision(action: String, price: float)
signal quality_changed(level: int)
signal sensitivity_changed(val: float)

var state: GameState
var arabic_font: Font
var root_ctrl: Control

# HUD
var hud_layer: Control
var money_lbl: Label
var stats_lbl: Label
var level_lbl: Label
var xp_bar: ProgressBar
var prompt_panel: PanelContainer
var prompt_lbl: Label
var mission_lbl: Label
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer: float = 0.0

# Touch Controls
var joy_bg: Panel
var joy_knob: Panel
var interact_btn: Button
var joy_touch_id: int = -1
var look_touch_id: int = -1
var mouse_looking: bool = false
var joy_radius: float = 54.0

# Modal Overlay
var modal_bg: ColorRect
var modal_content: VBoxContainer
var modal_open: bool = false

func setup(game_state: GameState, font_res: Font) -> void:
	layer = 10
	state = game_state
	arabic_font = font_res

	root_ctrl = Control.new()
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_RTL
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.theme = _build_theme()
	add_child(root_ctrl)

	_build_hud()
	_build_touch_controls()
	_build_modal()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false

func _build_theme() -> Theme:
	var t := Theme.new()
	if arabic_font != null:
		t.default_font = arabic_font
	t.default_font_size = 20

	var btn_norm := _box_style(Color(0.14, 0.84, 0.60), 14, Color(0.32, 0.96, 0.74), 1)
	var btn_hov := _box_style(Color(0.20, 0.92, 0.68), 14, Color(0.50, 1.0, 0.84), 2)
	var btn_dis := _box_style(Color(0.22, 0.28, 0.34, 0.75), 14, Color(1, 1, 1, 0.1), 1)

	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hov)
	t.set_stylebox("pressed", "Button", btn_hov)
	t.set_stylebox("disabled", "Button", btn_dis)
	t.set_color("font_color", "Button", Color(0.03, 0.14, 0.12))
	t.set_color("font_hover_color", "Button", Color(0.03, 0.14, 0.12))
	t.set_color("font_pressed_color", "Button", Color(0.03, 0.14, 0.12))
	t.set_color("font_disabled_color", "Button", Color(0.75, 0.82, 0.88))
	t.set_color("font_color", "Label", Color.WHITE)
	return t

func _box_style(bg: Color, radius: int = 16, border: Color = Color(1, 1, 1, 0.16), bw: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _style_secondary(btn: Button) -> void:
	var s := _box_style(Color(0.12, 0.22, 0.33, 0.94), 13, Color(1, 1, 1, 0.22), 1)
	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("hover", _box_style(Color(0.18, 0.30, 0.44), 13, Color(0.35, 0.95, 0.78), 1))
	btn.add_theme_stylebox_override("pressed", s)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

func _build_hud() -> void:
	hud_layer = Control.new()
	hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(hud_layer)

	# لوحة الحالة العلوية (يمين الشاشة)
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", _box_style(Color(0.04, 0.10, 0.17, 0.86), 18))
	hud_panel.anchor_left = 1.0
	hud_panel.anchor_right = 1.0
	hud_panel.offset_left = -285
	hud_panel.offset_right = -14
	hud_panel.offset_top = 14
	hud_panel.offset_bottom = 185
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hud_panel.add_child(hv)

	var brand := Label.new()
	brand.text = "إمبراطورية التقنية"
	brand.add_theme_font_size_override("font_size", 14)
	brand.add_theme_color_override("font_color", Color(0.38, 0.98, 0.78))
	hv.add_child(brand)

	money_lbl = Label.new()
	money_lbl.text = "$1,500"
	money_lbl.add_theme_font_size_override("font_size", 30)
	money_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.72))
	hv.add_child(money_lbl)

	stats_lbl = Label.new()
	stats_lbl.add_theme_font_size_override("font_size", 15)
	stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.97))
	hv.add_child(stats_lbl)

	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(0, 8)
	xp_bar.show_percentage = false
	hv.add_child(xp_bar)

	level_lbl = Label.new()
	level_lbl.add_theme_font_size_override("font_size", 13)
	level_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
	hv.add_child(level_lbl)

	# أزرار الوصول السريع (يسار الشاشة - مثل هاتفك)
	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(14, 14)
	top_bar.add_theme_constant_override("separation", 8)
	hud_layer.add_child(top_bar)

	var quick_btns: Array = [
		["☰", pause_requested],
		["التوريد", open_supplier_requested],
		["التطوير", open_upgrades_requested],
		["السيارات والبيت", open_life_requested],
		["الحسابات", open_report_requested],
		["الإعدادات", open_settings_requested]
	]
	for qb in quick_btns:
		var b := Button.new()
		b.text = str(qb[0])
		b.custom_minimum_size = Vector2(64, 48)
		b.add_theme_font_size_override("font_size", 16)
		_style_secondary(b)
		var sig: Signal = qb[1]
		b.pressed.connect(func(): sig.emit())
		top_bar.add_child(b)

	# نقطة التصويب في المنتصف
	var cross := Panel.new()
	cross.custom_minimum_size = Vector2(8, 8)
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -4
	cross.offset_right = 4
	cross.offset_top = -4
	cross.offset_bottom = 4
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.92), 6, Color(0, 0, 0, 0.7), 1))
	hud_layer.add_child(cross)

	# شريط التلميح عند النظر للأغراض
	prompt_panel = PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", _box_style(Color(0.05, 0.12, 0.20, 0.88), 14))
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -250
	prompt_panel.offset_right = 250
	prompt_panel.offset_top = -120
	prompt_panel.offset_bottom = -72
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(prompt_panel)

	prompt_lbl = Label.new()
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_size_override("font_size", 17)
	prompt_panel.add_child(prompt_lbl)

	# شريط المهمة الحالية أسفل المنتصف
	var m_panel := PanelContainer.new()
	m_panel.add_theme_stylebox_override("panel", _box_style(Color(0.04, 0.11, 0.18, 0.78), 12))
	m_panel.anchor_left = 0.5
	m_panel.anchor_right = 0.5
	m_panel.anchor_top = 1.0
	m_panel.anchor_bottom = 1.0
	m_panel.offset_left = -220
	m_panel.offset_right = 220
	m_panel.offset_top = -62
	m_panel.offset_bottom = -12
	m_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(m_panel)

	mission_lbl = Label.new()
	mission_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_lbl.add_theme_font_size_override("font_size", 15)
	mission_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.78))
	m_panel.add_child(mission_lbl)

	# الإشعار المنبثق
	toast_panel = PanelContainer.new()
	toast_panel.add_theme_stylebox_override("panel", _box_style(Color(0.05, 0.18, 0.24, 0.95), 14, Color(0.32, 0.98, 0.75), 2))
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 0.16
	toast_panel.anchor_bottom = 0.16
	toast_panel.offset_left = -240
	toast_panel.offset_right = 240
	toast_panel.offset_top = 0
	toast_panel.offset_bottom = 52
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(toast_panel)

	toast_lbl = Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 18)
	toast_panel.add_child(toast_lbl)

func _build_touch_controls() -> void:
	# عصا التحكم اليسرى (Virtual Joystick)
	joy_bg = Panel.new()
	joy_bg.anchor_left = 0.0
	joy_bg.anchor_right = 0.0
	joy_bg.anchor_top = 1.0
	joy_bg.anchor_bottom = 1.0
	joy_bg.offset_left = 34
	joy_bg.offset_right = 194
	joy_bg.offset_top = -194
	joy_bg.offset_bottom = -34
	joy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_bg.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.12), 80, Color(1, 1, 1, 0.36), 2))
	hud_layer.add_child(joy_bg)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(64, 64)
	joy_knob.position = Vector2(48, 48)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.add_theme_stylebox_override("panel", _box_style(Color(0.32, 0.98, 0.78, 0.78), 32, Color.WHITE, 2))
	joy_bg.add_child(joy_knob)

	# زر التفاعل الكبير (يمين الأسفل)
	interact_btn = Button.new()
	interact_btn.text = "تفاعل"
	interact_btn.anchor_left = 1.0
	interact_btn.anchor_right = 1.0
	interact_btn.anchor_top = 1.0
	interact_btn.anchor_bottom = 1.0
	interact_btn.offset_left = -152
	interact_btn.offset_right = -32
	interact_btn.offset_top = -152
	interact_btn.offset_bottom = -32
	interact_btn.add_theme_font_size_override("font_size", 24)
	var circle := _box_style(Color(0.14, 0.86, 0.62, 0.92), 60, Color(0.65, 1.0, 0.88), 3)
	interact_btn.add_theme_stylebox_override("normal", circle)
	interact_btn.add_theme_stylebox_override("hover", circle)
	interact_btn.add_theme_stylebox_override("pressed", _box_style(Color(0.32, 1.0, 0.76), 60, Color.WHITE, 3))
	interact_btn.pressed.connect(func(): interact_pressed.emit())
	hud_layer.add_child(interact_btn)

func _build_modal() -> void:
	modal_bg = ColorRect.new()
	modal_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_bg.color = Color(0.02, 0.06, 0.11, 0.78)
	modal_bg.visible = false
	root_ctrl.add_child(modal_bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_bg.add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(880, 540)
	frame.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.14, 0.22, 0.97), 24, Color(0.30, 0.95, 0.76, 0.35), 2))
	center.add_child(frame)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(840, 510)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(sc)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	sc.add_child(margin)

	modal_content = VBoxContainer.new()
	modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_content.add_theme_constant_override("separation", 12)
	margin.add_child(modal_content)

# ---- تحكم اللمس المتعدد (Multi-Touch) ----
func _input(event: InputEvent) -> void:
	if modal_open:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			if joy_touch_id == -1 and joy_bg.get_global_rect().grow(36.0).has_point(t.position):
				joy_touch_id = t.index
				_update_joy(t.position)
				get_viewport().set_input_as_handled()
		else:
			if t.index == joy_touch_id:
				_reset_joy()
				get_viewport().set_input_as_handled()
			elif t.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == joy_touch_id:
			_update_joy(d.position)
			get_viewport().set_input_as_handled()
		elif d.index == look_touch_id:
			look_dragged.emit(d.relative)
			get_viewport().set_input_as_handled()
	# دعم الماوس عند التجربة على اللابتوب
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			mouse_looking = mb.pressed
	elif event is InputEventMouseMotion and mouse_looking:
		look_dragged.emit(event.relative)

func _unhandled_input(event: InputEvent) -> void:
	if modal_open:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed and look_touch_id == -1 and t.index != joy_touch_id:
			look_touch_id = t.index

func _update_joy(screen_pos: Vector2) -> void:
	var rect: Rect2 = joy_bg.get_global_rect()
	var center: Vector2 = rect.position + rect.size * 0.5
	var delta_v: Vector2 = screen_pos - center
	if delta_v.length() > joy_radius:
		delta_v = delta_v.normalized() * joy_radius
	joy_knob.position = (rect.size * 0.5) - (joy_knob.size * 0.5) + delta_v
	joystick_changed.emit(delta_v / joy_radius)

func _reset_joy() -> void:
	joy_touch_id = -1
	joy_knob.position = (joy_bg.size * 0.5) - (joy_knob.size * 0.5)
	joystick_changed.emit(Vector2.ZERO)

func reset_touch_state() -> void:
	_reset_joy()
	look_touch_id = -1
	mouse_looking = false

# ---- تحديث HUD ----
func update_hud(queue_len: int) -> void:
	money_lbl.text = state.format_money(state.money)
	var h: int = int(floor(state.time_hour))
	var m: int = int(floor((state.time_hour - float(h)) * 60.0))
	var period: String = "ص" if h < 12 else "م"
	var h12: int = h if h <= 12 else h - 12
	if h12 == 0:
		h12 = 12
	stats_lbl.text = "اليوم %d  |  %02d:%02d %s\nالسمعة: %d%%  |  الطابور: %d" % [
		state.day, h12, m, period, int(round(state.reputation)), queue_len
	]
	xp_bar.value = float(state.xp % 150) / 150.0 * 100.0
	level_lbl.text = "المستوى %d  —  %d XP" % [state.get_level(), state.xp]

	if state.mission_index < state.missions.size():
		var ms: Dictionary = state.missions[state.mission_index]
		var cur: int = int(floor(state.get_metric(str(ms["key"]))))
		mission_lbl.text = "المهمة: %s  (%d / %d)  •  المكافأة %s" % [
			str(ms["title"]), cur, int(ms["target"]), state.format_money(float(ms["reward"]))
		]
	else:
		mission_lbl.text = "أصبحت إمبراطور التقنية في المدينة!"

func set_prompt(text: String, highlight_action: bool = false) -> void:
	prompt_lbl.text = text
	interact_btn.modulate = Color(1, 1, 1, 1.0) if highlight_action else Color(0.85, 0.92, 0.95, 0.65)

func show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_panel.visible = true
	toast_timer = 2.6

# ---- أدوات بناء النوافذ المنبثقة ----
func _open_modal_clean() -> void:
	reset_touch_state()
	modal_open = true
	modal_bg.visible = true
	for c in modal_content.get_children():
		c.queue_free()

func close_modal() -> void:
	modal_open = false
	modal_bg.visible = false

func _add_title(title: String, sub: String = "") -> void:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_content.add_child(hb)

	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(0.38, 0.98, 0.78))
	hb.add_child(lbl)

	if sub != "":
		var sl := Label.new()
		sl.text = sub
		sl.add_theme_font_size_override("font_size", 22)
		sl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
		hb.add_child(sl)

func _add_card(parent: Control) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.06), 16, Color(1, 1, 1, 0.14), 1))
	parent.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	return vb

# ---- الشاشات ----
func show_title_screen() -> void:
	_open_modal_clean()
	var t1 := Label.new()
	t1.text = "إمبراطورية التقنية — TECH EMPIRE"
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_font_size_override("font_size", 36)
	t1.add_theme_color_override("font_color", Color(0.34, 0.98, 0.78))
	modal_content.add_child(t1)

	var desc := Label.new()
	desc.text = "ابدأ بمتجر إلكترونيات صغير، اطلب الأجهزة واستلم الصناديق، ساوم الزبائن،\nوطوّر تجارتك وحياتك حتى تمتلك الكاربون فايبر والفيلا الفاخرة!"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.add_theme_color_override("font_color", Color(0.84, 0.91, 0.96))
	modal_content.add_child(desc)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	modal_content.add_child(grid)
	for info in [
		["رأس المال", state.format_money(state.money)],
		["اليوم", str(state.day)],
		["السمعة", "%d%%" % int(round(state.reputation))]
	]:
		var c := _add_card(grid)
		var l1 := Label.new()
		l1.text = str(info[0])
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l1)
		var l2 := Label.new()
		l2.text = str(info[1])
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.add_theme_font_size_override("font_size", 26)
		l2.add_theme_color_override("font_color", Color(0.42, 1.0, 0.74))
		c.add_child(l2)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	modal_content.add_child(row)

	var play_b := Button.new()
	play_b.text = "متابعة الإمبراطورية" if (state.sales > 0 or state.day > 1) else "ابدأ اللعب"
	play_b.custom_minimum_size = Vector2(240, 58)
	play_b.add_theme_font_size_override("font_size", 24)
	play_b.pressed.connect(func(): resume_requested.emit())
	row.add_child(play_b)

	var new_b := Button.new()
	new_b.text = "لعبة جديدة"
	new_b.custom_minimum_size = Vector2(170, 58)
	_style_secondary(new_b)
	new_b.pressed.connect(func(): new_game_requested.emit())
	row.add_child(new_b)

	var tip := Label.new()
	tip.text = "التحكم بالهاتف: العصا اليسرى للحركة • اسحب يمين الشاشة للنظر • اضغط «تفاعل» لحمل الصناديق والمحاسبة"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 15)
	tip.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
	modal_content.add_child(tip)

func show_pause_menu() -> void:
	_open_modal_clean()
	_add_title("قائمة اللعبة", state.format_money(state.money))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	var items: Array = [
		["متابعة اللعب", resume_requested, false],
		["مركز التوريد والأسعار", open_supplier_requested, true],
		["تطوير المتجر والأقسام", open_upgrades_requested, true],
		["السيارات والمنازل", open_life_requested, true],
		["الإدارة المالية", open_report_requested, true],
		["إعدادات الرسوم واللمس", open_settings_requested, true],
		["بدء لعبة جديدة", new_game_requested, true]
	]
	for it in items:
		var b := Button.new()
		b.text = str(it[0])
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if bool(it[2]):
			_style_secondary(b)
		var sig: Signal = it[1]
		b.pressed.connect(func(): sig.emit())
		grid.add_child(b)

func show_supplier_menu(selected_id: int = -1) -> void:
	_open_modal_clean()
	_add_title("مركز التوريد وإدارة الأسعار", state.format_money(state.money))

	var info := Label.new()
	info.text = "بعد الشراء، تصل الكراتين إلى «منطقة استلام البضائع» أمام باب المتجر لترتيبها على الرفوف."
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	modal_content.add_child(info)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	for i in range(state.products.size()):
		if selected_id != -1 and selected_id != i:
			continue
		var p: Dictionary = state.products[i]
		var card := _add_card(grid)
		var head := Label.new()
		head.text = "%s  —  المخزون %d/%d" % [str(p["name"]), int(state.stock[i]), state.capacity]
		head.add_theme_font_size_override("font_size", 19)
		card.add_child(head)

		if not bool(state.unlocked[i]):
			var lk := Label.new()
			lk.text = "هذا القسم مغلق حالياً."
			lk.add_theme_color_override("font_color", Color(1.0, 0.56, 0.60))
			card.add_child(lk)
			var ub := Button.new()
			ub.text = "الذهاب إلى التطوير"
			ub.pressed.connect(func(): open_upgrades_requested.emit())
			card.add_child(ub)
			continue

		var pend: int = state.get_pending_count_for(i)
		var det := Label.new()
		det.text = "الجملة: %s  |  السوق: %s  |  بصناديق الاستلام: %d" % [
			state.format_money(float(p["cost"])), state.format_money(float(p["base"])), pend
		]
		det.add_theme_font_size_override("font_size", 14)
		det.add_theme_color_override("font_color", Color(0.78, 0.86, 0.92))
		card.add_child(det)

		# تعديل السعر
		var pr_row := HBoxContainer.new()
		pr_row.add_theme_constant_override("separation", 8)
		card.add_child(pr_row)

		var step: int = 5 if int(p["base"]) >= 100 else 2
		var minus_b := Button.new()
		minus_b.text = "-$%d" % step
		_style_secondary(minus_b)
		minus_b.pressed.connect(func(): price_change_requested.emit(i, -step))
		pr_row.add_child(minus_b)

		var pl := Label.new()
		pl.text = "سعر البيع: " + state.format_money(float(state.prices[i]))
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.74))
		pr_row.add_child(pl)

		var plus_b := Button.new()
		plus_b.text = "+$%d" % step
		_style_secondary(plus_b)
		plus_b.pressed.connect(func(): price_change_requested.emit(i, step))
		pr_row.add_child(plus_b)

		# أزرار طلب الصناديق
		var buy_row := HBoxContainer.new()
		buy_row.add_theme_constant_override("separation", 8)
		card.add_child(buy_row)

		var b1 := Button.new()
		b1.text = "طلب صندوق (×2)"
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b1.pressed.connect(func(): order_product_requested.emit(i, 2))
		buy_row.add_child(b1)

		var b2 := Button.new()
		b2.text = "طلب صندوق (×5)"
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_secondary(b2)
		b2.pressed.connect(func(): order_product_requested.emit(i, 5))
		buy_row.add_child(b2)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	modal_content.add_child(foot)
	var back := Button.new()
	back.text = "العودة للمتجر"
	back.pressed.connect(func(): resume_requested.emit())
	foot.add_child(back)
	if selected_id != -1:
		var all_b := Button.new()
		all_b.text = "عرض كل الأجهزة"
		_style_secondary(all_b)
		all_b.pressed.connect(func(): open_supplier_requested.emit())
		foot.add_child(all_b)

func show_upgrades_menu() -> void:
	_open_modal_clean()
	_add_title("تطوير المتجر والأقسام", state.format_money(state.money))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	var ad_cost: int = 250 + state.ads_level * 250
	var list: Array = [
		["unlock_laptop", "فتح قسم اللابتوبات", "بيع أجهزة UltraBook بهامش ربح ممتاز", 450, bool(state.unlocked[7])],
		["unlock_console", "فتح قسم الكونسول", "بيع أجهزة Console X المطلوبة بقوة", 600, bool(state.unlocked[8])],
		["unlock_titan", "فتح قسم Titan Ultra", "أقوى هاتف رائد بأرباح عالية", 900, bool(state.unlocked[2])],
		["unlock_pc", "فتح قسم Gaming PC", "بيع حواسيب الألعاب الاحترافية", 1400, bool(state.unlocked[9])],
		["cashier", "توظيف موظف كاشير", "يحاسب الزبائن تلقائياً (راتب $35 يومياً)", 500, state.has_cashier],
		["rgb", "ديكور إضاءة RGB ونيون", "يجمّل المتجر ويرفع السمعة +15%", 250, state.has_rgb_decor],
		["capacity", "توسعة سعة الرفوف", "زيادة استيعاب كل رف إلى 24 جهازاً", 400, state.capacity >= 24],
		["ads", "حملة إعلانية (%d/3)" % state.ads_level, "زيادة سرعة دخول الزبائن للمتجر", ad_cost, state.ads_level >= 3]
	]
	for u in list:
		var card := _add_card(grid)
		var l1 := Label.new()
		l1.text = str(u[1])
		l1.add_theme_font_size_override("font_size", 19)
		card.add_child(l1)
		var l2 := Label.new()
		l2.text = str(u[2])
		l2.add_theme_font_size_override("font_size", 14)
		l2.add_theme_color_override("font_color", Color(0.76, 0.85, 0.92))
		card.add_child(l2)
		var b := Button.new()
		b.disabled = bool(u[4])
		b.text = "مكتمل ✓" if bool(u[4]) else ("شراء  " + state.format_money(float(u[3])))
		var code: String = str(u[0])
		b.pressed.connect(func(): upgrade_buy_requested.emit(code))
		card.add_child(b)

	var back := Button.new()
	back.text = "العودة للمتجر"
	back.pressed.connect(func(): resume_requested.emit())
	modal_content.add_child(back)

func show_life_menu() -> void:
	_open_modal_clean()
	_add_title("حياتك الشخصية — السيارات والمنازل", state.format_money(state.money))

	var cur := Label.new()
	cur.text = "سيارتك الحالية: %s   |   سكنك الحالي: %s" % [state.get_car_name(), state.get_house_name()]
	cur.add_theme_color_override("font_color", Color(0.45, 0.98, 0.80))
	modal_content.add_child(cur)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	var items: Array = [
		["car_sedan", "سيارة سيدان حديثة", "تظهر في موقف متجرك وترفع سمعتك +8%", 3500, state.car_level >= 1],
		["car_carbon", "دفع رباعي أسود كاربون فايبر", "نسخة فاخرة بلمسة كاربون وبريكات حمراء (+20% سمعة)", 12000, state.car_level >= 2],
		["house_apt", "امتلاك شقة حديثة", "تُلغي إيجار الغرفة اليومي ($10) للأبد", 5000, state.house_level >= 1],
		["house_villa", "امتلاك فيلا فاخرة", "قمة الرفاهية في المدينة وترفع سمعتك +25%", 25000, state.house_level >= 2]
	]
	for it in items:
		var card := _add_card(grid)
		var l1 := Label.new()
		l1.text = str(it[1])
		l1.add_theme_font_size_override("font_size", 20)
		card.add_child(l1)
		var l2 := Label.new()
		l2.text = str(it[2])
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD
		l2.add_theme_font_size_override("font_size", 14)
		l2.add_theme_color_override("font_color", Color(0.78, 0.86, 0.92))
		card.add_child(l2)
		var b := Button.new()
		b.disabled = bool(it[4])
		b.text = "مملوك ✓" if bool(it[4]) else ("شراء  " + state.format_money(float(it[3])))
		var code: String = str(it[0])
		b.pressed.connect(func(): upgrade_buy_requested.emit(code))
		card.add_child(b)

	var back := Button.new()
	back.text = "العودة للمتجر"
	back.pressed.connect(func(): resume_requested.emit())
	modal_content.add_child(back)

func show_report_menu() -> void:
	_open_modal_clean()
	_add_title("الإدارة المالية لمتجرك", state.format_money(state.money))

	var inv_val: float = 0.0
	for i in range(state.products.size()):
		inv_val += float(int(state.stock[i]) + state.get_pending_count_for(i)) * float(state.products[i]["cost"])

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	var blocks: Array = [
		["النقد المتوفر", state.format_money(state.money)],
		["قيمة المخزون بالتكلفة", state.format_money(inv_val)],
		["إجمالي المبيعات", "%s  (%d جهاز)" % [state.format_money(state.revenue), state.sales]],
		["مبيعات اليوم", "%s  (%d جهاز)" % [state.format_money(state.today_revenue), state.today_sales]],
		["مشتريات البضائع اليوم", state.format_money(state.today_cost)],
		["مصاريف نهاية اليوم", state.format_money(state.get_daily_expense())]
	]
	for bl in blocks:
		var c := _add_card(grid)
		var l1 := Label.new()
		l1.text = str(bl[0])
		l1.add_theme_font_size_override("font_size", 15)
		l1.add_theme_color_override("font_color", Color(0.75, 0.85, 0.92))
		c.add_child(l1)
		var l2 := Label.new()
		l2.text = str(bl[1])
		l2.add_theme_font_size_override("font_size", 24)
		l2.add_theme_color_override("font_color", Color(0.42, 1.0, 0.74))
		c.add_child(l2)

	var back := Button.new()
	back.text = "العودة للمتجر"
	back.pressed.connect(func(): resume_requested.emit())
	modal_content.add_child(back)

func show_settings_menu() -> void:
	_open_modal_clean()
	_add_title("إعدادات الهاتف والرسوم")

	var q_card := _add_card(modal_content)
	var ql := Label.new()
	ql.text = "جودة الرسوم (اختر منخفض للهواتف الاقتصادية):"
	q_card.add_child(ql)
	var qr := HBoxContainer.new()
	qr.add_theme_constant_override("separation", 10)
	q_card.add_child(qr)
	var names: Array = ["منخفض", "متوسط", "عالٍ"]
	for i in range(3):
		var b := Button.new()
		b.text = str(names[i]) + (" ✓" if state.quality_level == i else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if state.quality_level != i:
			_style_secondary(b)
		var lv: int = i
		b.pressed.connect(func(): quality_changed.emit(lv))
		qr.add_child(b)

	var s_card := _add_card(modal_content)
	var sl := Label.new()
	sl.text = "حساسية دوران الكاميرا باللمس: %.1f" % state.touch_sensitivity
	s_card.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.4
	slider.max_value = 2.2
	slider.step = 0.1
	slider.value = state.touch_sensitivity
	slider.value_changed.connect(func(v: float):
		sl.text = "حساسية دوران الكاميرا باللمس: %.1f" % v
		sensitivity_changed.emit(v)
	)
	s_card.add_child(slider)

	var back := Button.new()
	back.text = "حفظ والعودة"
	back.pressed.connect(func(): resume_requested.emit())
	modal_content.add_child(back)

func show_haggle_dialog(prod_name: String, ask_price: float, offer_price: float) -> void:
	_open_modal_clean()
	_add_title("مساومة مع الزبون", prod_name)

	var msg := Label.new()
	msg.text = "الزبون يقول: «سعر %s مرتفع قليلاً (%s)، هل تقبل بـ %s؟»" % [
		prod_name, state.format_money(ask_price), state.format_money(offer_price)
	]
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	msg.add_theme_font_size_override("font_size", 22)
	modal_content.add_child(msg)

	var mid_price: float = round((ask_price + offer_price) * 0.5)

	var b_acc := Button.new()
	b_acc.text = "موافق على عرض الزبون (%s) — يرفع السمعة" % state.format_money(offer_price)
	b_acc.custom_minimum_size = Vector2(0, 56)
	b_acc.pressed.connect(func(): haggle_decision.emit("accept", offer_price))
	modal_content.add_child(b_acc)

	var b_mid := Button.new()
	b_mid.text = "تقديم عرض وسط (%s)" % state.format_money(mid_price)
	b_mid.custom_minimum_size = Vector2(0, 56)
	_style_secondary(b_mid)
	b_mid.pressed.connect(func(): haggle_decision.emit("mid", mid_price))
	modal_content.add_child(b_mid)

	var b_ins := Button.new()
	b_ins.text = "الإصرار على السعر الأصلي (%s)" % state.format_money(ask_price)
	b_ins.custom_minimum_size = Vector2(0, 56)
	_style_secondary(b_ins)
	b_ins.pressed.connect(func(): haggle_decision.emit("insist", ask_price))
	modal_content.add_child(b_ins)

func show_daily_report(old_day: int, day_rev: float, day_sales: int, day_missed: int, expense: float, net: float) -> void:
	_open_modal_clean()
	_add_title("انتهى يوم العمل %d" % old_day, "تقرير الإغلاق")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	modal_content.add_child(grid)

	for row in [
		["مبيعات اليوم", state.format_money(day_rev)],
		["الأجهزة المباعة", str(day_sales)],
		["زبائن غادروا دون شراء", str(day_missed)],
		["الإيجار والرواتب", state.format_money(expense)]
	]:
		var c := _add_card(grid)
		var l1 := Label.new()
		l1.text = str(row[0])
		c.add_child(l1)
		var l2 := Label.new()
		l2.text = str(row[1])
		l2.add_theme_font_size_override("font_size", 24)
		c.add_child(l2)

	var net_l := Label.new()
	net_l.text = "صافي حركة النقد اليوم: " + state.format_money(net)
	net_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	net_l.add_theme_font_size_override("font_size", 28)
	net_l.add_theme_color_override("font_color", Color(0.35, 1.0, 0.72) if net >= 0.0 else Color(1.0, 0.45, 0.52))
	modal_content.add_child(net_l)

	var nb := Button.new()
	nb.text = "بدء اليوم %d" % state.day
	nb.custom_minimum_size = Vector2(0, 60)
	nb.add_theme_font_size_override("font_size", 24)
	nb.pressed.connect(func(): next_day_requested.emit())
	modal_content.add_child(nb)
