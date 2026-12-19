extends Node3D
class_name WorldBuilder

var state: GameState
var arabic_font: Font

var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var indoor_light: OmniLight3D

var shelf_nodes: Array = [] # Array of Dictionaries
var cashier_screen_label: Label3D
var cashier_npc: Node3D
var rgb_decor_group: Node3D
var delivery_container: Node3D
var target_arrow: Node3D
var parked_sedan: Node3D
var parked_carbon_suv: Node3D
var traffic_cars: Array = []

var _mat_cache: Dictionary = {}
var _elapsed: float = 0.0

func setup(game_state: GameState, font_res: Font) -> void:
	state = game_state
	arabic_font = font_res
	_build_environment()
	_build_city_and_street()
	_build_store_structure()
	_build_shelves()
	_build_cashier_and_pc()
	_build_rgb_decor()
	_build_parked_vehicles()
	_build_delivery_zone()
	_build_target_arrow()
	refresh_all_shelves()
	refresh_upgrades_visuals()
	rebuild_delivery_boxes()

func _process(delta: float) -> void:
	_elapsed += delta
	# حركة السيارات في الشارع
	for tc in traffic_cars:
		var node: Node3D = tc["node"]
		if not node.visible:
			continue
		var dir: float = float(tc["dir"])
		var spd: float = float(tc["speed"])
		node.position.x += dir * spd * delta
		if node.position.x > 40.0:
			node.position.x = -40.0
		elif node.position.x < -40.0:
			node.position.x = 40.0

	# حركة السهم الأخضر فوق الرف المستهدف أثناء حمل الصندوق
	if target_arrow and target_arrow.visible:
		target_arrow.position.y = 3.25 + sin(_elapsed * 5.0) * 0.16
		target_arrow.rotation.y += delta * 2.5

func get_mat(col: Color, rough: float = 0.65, metal: float = 0.05, emit: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s_%.2f_%.2f_%.2f" % [col.to_html(true), rough, metal, emit]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	_mat_cache[key] = m
	return m

func add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, solid: bool = false, meta: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

	if solid or meta.size() > 0:
		var body := StaticBody3D.new()
		body.position = pos
		var layer: int = 0
		if solid:
			layer += 1
		if meta.size() > 0:
			layer += 2
		body.collision_layer = layer
		body.collision_mask = 0
		for k in meta.keys():
			body.set_meta(k, meta[k])
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		body.add_child(cs)
		parent.add_child(body)
	return mi

func add_cyl(parent: Node3D, pos: Vector3, rad: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func add_label3d(parent: Node3D, text: String, pos: Vector3, rot_y: float = 0.0, px_size: float = 0.006, col: Color = Color.WHITE, f_size: int = 40) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation.y = rot_y
	lbl.pixel_size = px_size
	lbl.font_size = f_size
	lbl.modulate = col
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.04, 0.09, 0.15)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.language = "ar"
	if arabic_font != null:
		lbl.font = arabic_font
	parent.add_child(lbl)
	return lbl

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.58, 0.94)
	sky_mat.sky_horizon_color = Color(0.70, 0.87, 0.98)
	sky_mat.ground_bottom_color = Color(0.32, 0.42, 0.34)
	sky_mat.ground_horizon_color = Color(0.56, 0.72, 0.65)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35.0
	add_child(sun)

	indoor_light = OmniLight3D.new()
	indoor_light.position = Vector3(0.0, 3.6, 0.0)
	indoor_light.light_color = Color(0.96, 0.98, 1.0)
	indoor_light.light_energy = 2.0
	indoor_light.omni_range = 15.0
	add_child(indoor_light)

func update_sky(hour: float) -> void:
	var phase: float = clampf((hour - 6.0) / 16.0, 0.0, 1.0)
	var day_factor: float = clampf(sin(phase * PI), 0.0, 1.0)
	sky_mat.sky_top_color = Color(0.04, 0.07, 0.16).lerp(Color(0.22, 0.58, 0.94), day_factor)
	sky_mat.sky_horizon_color = Color(0.11, 0.14, 0.25).lerp(Color(0.70, 0.88, 0.98), day_factor)
	sun.light_energy = 0.15 + day_factor * 1.4
	sun.rotation_degrees.x = -15.0 - day_factor * 50.0
	indoor_light.light_energy = 2.8 - day_factor * 0.9

func apply_quality(q: int) -> void:
	sun.shadow_enabled = (q >= 1)
	var max_cars: int = 2 if q == 0 else (3 if q == 1 else 4)
	for i in range(traffic_cars.size()):
		traffic_cars[i]["node"].visible = (i < max_cars)

func _build_city_and_street() -> void:
	# الأرضية العشبية الكارتونية
	add_box(self, Vector3(0, -0.35, 6), Vector3(130, 0.5, 110), get_mat(Color(0.42, 0.67, 0.41), 0.85), true)
	# الرصيف الأمامي وساحة الموقف
	add_box(self, Vector3(0, -0.06, 8.7), Vector3(36, 0.12, 4.6), get_mat(Color(0.76, 0.80, 0.84), 0.7), true)
	# الشارع الإسفلتي
	add_box(self, Vector3(0, -0.10, 15.2), Vector3(110, 0.12, 8.4), get_mat(Color(0.21, 0.24, 0.29), 0.8))
	# الرصيف المقابل
	add_box(self, Vector3(0, -0.06, 21.0), Vector3(90, 0.12, 3.2), get_mat(Color(0.74, 0.78, 0.82), 0.7))

	# خطوط الشارع البيضاء
	var stripe_mat := get_mat(Color(0.96, 0.94, 0.76), 0.5)
	for x in range(-42, 44, 5):
		add_box(self, Vector3(float(x), -0.03, 15.2), Vector3(2.4, 0.02, 0.16), stripe_mat)

	# مبانٍ كارتونية ملونة في الجهة المقابلة
	var b_colors: Array = [
		Color(0.89, 0.75, 0.62), Color(0.60, 0.74, 0.86),
		Color(0.86, 0.64, 0.62), Color(0.68, 0.82, 0.74)
	]
	var win_mat := get_mat(Color(0.18, 0.34, 0.48), 0.2, 0.1, 0.15)
	var roof_mat := get_mat(Color(0.24, 0.31, 0.38), 0.7)
	for idx in range(-4, 5):
		var bx: float = float(idx) * 9.5
		var bh: float = 6.5 + float(abs(idx * 37) % 7)
		var col: Color = b_colors[abs(idx) % b_colors.size()]
		add_box(self, Vector3(bx, bh * 0.5, 27.5), Vector3(8.2, bh, 9.0), get_mat(col, 0.75))
		add_box(self, Vector3(bx, bh + 0.15, 27.5), Vector3(8.5, 0.3, 9.3), roof_mat)
		for fy in range(1, int(bh) - 1, 2):
			for wx in [-2.2, 0.0, 2.2]:
				add_box(self, Vector3(bx + wx, float(fy) + 0.8, 22.96), Vector3(1.2, 1.1, 0.1), win_mat)

	# مبانٍ جانبية لطيفة
	add_box(self, Vector3(-16.0, 3.6, 0.0), Vector3(10.0, 7.2, 16.0), get_mat(Color(0.58, 0.68, 0.78), 0.75))
	add_box(self, Vector3(16.0, 3.6, 0.0), Vector3(10.0, 7.2, 16.0), get_mat(Color(0.84, 0.74, 0.64), 0.75))

	# أشجار كارتونية
	for tx in [-11.0, -8.5, 11.2, -20.0, 20.0]:
		_make_cartoon_tree(Vector3(tx, 0.0, 9.8))
	for tx in [-24.0, -14.0, -4.0, 6.0, 16.0, 26.0]:
		_make_cartoon_tree(Vector3(tx, 0.0, 21.0))

	# حواجز خفية حول ساحة اللعب حتى لا يبتعد اللاعب عن المتجر والرصيف
	_add_invisible_wall(Vector3(0.0, 2.0, 11.1), Vector3(24.0, 4.0, 0.3))
	_add_invisible_wall(Vector3(-11.5, 2.0, 8.8), Vector3(0.3, 4.0, 5.2))
	_add_invisible_wall(Vector3(11.5, 2.0, 8.8), Vector3(0.3, 4.0, 5.2))

	# سيارات متحركة في الشارع
	_spawn_traffic_car(Vector3(-22.0, 0.0, 13.1), 1.0, Color(0.90, 0.25, 0.30), 6.2)
	_spawn_traffic_car(Vector3(14.0, 0.0, 13.1), 1.0, Color(0.95, 0.76, 0.20), 5.0)
	_spawn_traffic_car(Vector3(26.0, 0.0, 17.3), -1.0, Color(0.22, 0.56, 0.92), 6.8)
	_spawn_traffic_car(Vector3(-8.0, 0.0, 17.3), -1.0, Color(0.92, 0.94, 0.97), 5.5)

func _add_invisible_wall(pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	body.add_child(cs)
	add_child(body)

func _make_cartoon_tree(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	add_child(g)
	add_cyl(g, Vector3(0, 1.2, 0), 0.22, 2.4, get_mat(Color(0.46, 0.33, 0.22), 0.85))
	var crown := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.35
	sm.height = 2.7
	sm.radial_segments = 10
	sm.rings = 6
	crown.mesh = sm
	crown.material_override = get_mat(Color(0.24, 0.66, 0.36), 0.75)
	crown.position = Vector3(0, 2.9, 0)
	g.add_child(crown)

func _build_store_structure() -> void:
	# أرضية المتجر المودرن
	add_box(self, Vector3(0, -0.05, 0), Vector3(14.0, 0.1, 13.0), get_mat(Color(0.88, 0.92, 0.95), 0.35), true)
	# خطوط بلاط زينة خفيفة
	var trim_mat := get_mat(Color(0.11, 0.27, 0.38), 0.4)
	add_box(self, Vector3(0, 0.005, 0), Vector3(13.2, 0.01, 0.12), trim_mat)
	add_box(self, Vector3(0, 0.005, 0), Vector3(0.12, 0.01, 12.2), trim_mat)

	# الجدران الرئيسية
	var wall_mat := get_mat(Color(0.92, 0.95, 0.97), 0.7)
	add_box(self, Vector3(0, 2.1, -6.5), Vector3(14.0, 4.2, 0.24), wall_mat, true)
	add_box(self, Vector3(-7.0, 2.1, 0), Vector3(0.24, 4.2, 13.0), wall_mat, true)
	add_box(self, Vector3(7.0, 2.1, 0), Vector3(0.24, 4.2, 13.0), wall_mat, true)
	# السقف
	add_box(self, Vector3(0, 4.25, 0), Vector3(14.5, 0.25, 13.5), get_mat(Color(0.84, 0.89, 0.93), 0.75))

	# شريط علوي أنيق داخل المتجر
	var brand_band := get_mat(Color(0.08, 0.23, 0.34), 0.4)
	add_box(self, Vector3(0, 3.85, -6.32), Vector3(13.8, 0.42, 0.12), brand_band)
	add_box(self, Vector3(-6.82, 3.85, 0), Vector3(0.12, 0.42, 12.8), brand_band)
	add_box(self, Vector3(6.82, 3.85, 0), Vector3(0.12, 0.42, 12.8), brand_band)

	# الواجهة الزجاجية الأمامية مع باب مفتوح بعرض 3.2م في المنتصف
	var glass_mat := get_mat(Color(0.54, 0.84, 0.98, 0.22), 0.1, 0.1)
	var frame_mat := get_mat(Color(0.10, 0.22, 0.32), 0.4)
	for side_x in [-4.3, 4.3]:
		add_box(self, Vector3(side_x, 1.9, 6.5), Vector3(5.4, 3.4, 0.12), glass_mat, true)
		add_box(self, Vector3(side_x, 0.25, 6.5), Vector3(5.4, 0.5, 0.22), frame_mat)
		add_box(self, Vector3(side_x, 3.8, 6.5), Vector3(5.4, 0.5, 0.22), frame_mat)
	for pillar_x in [-7.0, -1.6, 1.6, 7.0]:
		add_box(self, Vector3(pillar_x, 2.1, 6.5), Vector3(0.2, 4.2, 0.26), frame_mat)
	add_box(self, Vector3(0, 3.8, 6.5), Vector3(3.2, 0.55, 0.24), frame_mat)

	# اللوحة الرئيسية للمحل
	add_box(self, Vector3(0, 4.55, 6.55), Vector3(14.6, 1.05, 0.45), get_mat(Color(0.05, 0.16, 0.25), 0.35))
	add_box(self, Vector3(0, 4.02, 6.72), Vector3(14.5, 0.08, 0.14), get_mat(Color(0.20, 0.95, 0.72), 0.2, 0.0, 1.5))
	add_label3d(self, "إمبراطورية التقنية  •  TECH EMPIRE", Vector3(0, 4.58, 6.82), 0.0, 0.011, Color(0.32, 0.98, 0.76), 44)
	add_label3d(self, "أهلاً بكم في عالم الإلكترونيات", Vector3(0, 3.76, 6.32), PI, 0.006, Color(0.45, 0.98, 0.80), 34)

	# مصابيح السقف
	var lamp_emit := get_mat(Color(0.95, 0.99, 1.0), 0.2, 0.0, 1.6)
	var lamp_body := get_mat(Color(0.40, 0.50, 0.58), 0.5)
	for lx in [-3.8, 0.0, 3.8]:
		for lz in [-3.2, 0.5, 4.0]:
			add_box(self, Vector3(lx, 4.08, lz), Vector3(2.2, 0.08, 0.46), lamp_body)
			add_box(self, Vector3(lx, 4.02, lz), Vector3(2.0, 0.05, 0.34), lamp_emit)

func _build_shelves() -> void:
	var frame_mat := get_mat(Color(0.14, 0.24, 0.34), 0.45)
	var board_mat := get_mat(Color(0.86, 0.91, 0.95), 0.45)
	var back_mat := get_mat(Color(0.22, 0.34, 0.45), 0.55)
	var accent_mat := get_mat(Color(0.16, 0.78, 0.68), 0.3, 0.0, 0.5)

	for i in range(state.products.size()):
		var p: Dictionary = state.products[i]
		var g := Node3D.new()
		g.position = p["pos"]
		g.rotation.y = float(p["rot"])
		add_child(g)

		# جسم الرف الصلب القابل للتفاعل
		add_box(g, Vector3(0, 1.15, 0), Vector3(2.35, 2.3, 0.78), get_mat(Color(0, 0, 0, 0)), true, {
			"interact_type": "shelf",
			"interact_id": i
		})
		# المجسم المرئي للرف
		add_box(g, Vector3(0, 1.18, -0.32), Vector3(2.35, 2.36, 0.09), back_mat)
		for sx in [-1.14, 1.14]:
			add_box(g, Vector3(sx, 1.18, 0.0), Vector3(0.09, 2.36, 0.76), frame_mat)
		for row in range(4):
			var ry: float = 0.26 + float(row) * 0.58
			add_box(g, Vector3(0, ry, 0.0), Vector3(2.28, 0.07, 0.74), board_mat)
			add_box(g, Vector3(0, ry - 0.02, 0.37), Vector3(2.28, 0.06, 0.04), accent_mat)

		# لوحة اسم الجهاز والسعر
		add_box(g, Vector3(0, 2.52, 0.04), Vector3(2.34, 0.38, 0.12), get_mat(Color(0.07, 0.26, 0.36), 0.4))
		var header_lbl := add_label3d(g, str(p["name"]), Vector3(0, 2.54, 0.12), 0.0, 0.0055, Color.WHITE, 34)
		var price_lbl := add_label3d(g, "$0", Vector3(0, 2.24, 0.40), 0.0, 0.0052, Color(1.0, 0.87, 0.34), 34)

		# إنشاء 12 مجسماً ثلاثي الأبعاد مخصصاً لنوع الجهاز
		var item_meshes: Array = []
		for row in range(3):
			for col_i in range(4):
				var ix: float = -0.80 + float(col_i) * 0.53
				var iy: float = 0.31 + float(row) * 0.58
				var prod_node := _create_product_model(str(p["cat"]), p["color"])
				prod_node.position = Vector3(ix, iy, 0.08)
				g.add_child(prod_node)
				item_meshes.append(prod_node)

		shelf_nodes.append({
			"group": g,
			"header": header_lbl,
			"price": price_lbl,
			"items": item_meshes
		})

func _create_product_model(cat: String, col: Color) -> Node3D:
	var n := Node3D.new()
	var body_mat := get_mat(col, 0.35, 0.15)
	var dark_mat := get_mat(Color(0.11, 0.14, 0.19), 0.3, 0.2)
	var screen_mat := get_mat(col.lerp(Color.WHITE, 0.35), 0.15, 0.0, 0.9)
	var rgb_mat := get_mat(Color(0.24, 0.95, 0.82), 0.2, 0.0, 1.4)

	if cat == "phone":
		add_box(n, Vector3(0, 0.17, 0), Vector3(0.16, 0.31, 0.03), dark_mat)
		add_box(n, Vector3(0, 0.17, 0.018), Vector3(0.14, 0.27, 0.008), screen_mat)
		add_box(n, Vector3(0, 0.02, 0), Vector3(0.18, 0.04, 0.12), body_mat)
	elif cat == "tablet":
		add_box(n, Vector3(0, 0.19, 0), Vector3(0.32, 0.36, 0.035), dark_mat)
		add_box(n, Vector3(0, 0.19, 0.02), Vector3(0.29, 0.32, 0.008), screen_mat)
	elif cat == "mouse":
		add_box(n, Vector3(0, 0.06, 0), Vector3(0.14, 0.09, 0.22), dark_mat)
		add_box(n, Vector3(0, 0.105, -0.02), Vector3(0.03, 0.02, 0.07), rgb_mat)
		add_box(n, Vector3(0, 0.04, 0.0), Vector3(0.145, 0.025, 0.225), body_mat)
	elif cat == "keyboard":
		add_box(n, Vector3(0, 0.04, 0), Vector3(0.42, 0.05, 0.18), dark_mat)
		add_box(n, Vector3(0, 0.07, 0), Vector3(0.38, 0.02, 0.13), rgb_mat)
	elif cat == "headset":
		add_cyl(n, Vector3(0, 0.16, 0), 0.02, 0.30, dark_mat)
		add_box(n, Vector3(0, 0.31, 0), Vector3(0.24, 0.045, 0.06), body_mat)
		add_box(n, Vector3(-0.11, 0.21, 0), Vector3(0.05, 0.13, 0.10), dark_mat)
		add_box(n, Vector3(0.11, 0.21, 0), Vector3(0.05, 0.13, 0.10), dark_mat)
		add_box(n, Vector3(-0.135, 0.21, 0), Vector3(0.015, 0.08, 0.06), rgb_mat)
		add_box(n, Vector3(0.135, 0.21, 0), Vector3(0.015, 0.08, 0.06), rgb_mat)
	elif cat == "laptop":
		add_box(n, Vector3(0, 0.025, 0.04), Vector3(0.36, 0.03, 0.25), body_mat)
		var lid := add_box(n, Vector3(0, 0.16, -0.09), Vector3(0.36, 0.25, 0.025), dark_mat)
		lid.rotation.x = -0.18
		var scr := add_box(n, Vector3(0, 0.16, -0.075), Vector3(0.32, 0.21, 0.01), screen_mat)
		scr.rotation.x = -0.18
	elif cat == "console":
		add_box(n, Vector3(0, 0.20, 0), Vector3(0.14, 0.38, 0.24), dark_mat)
		add_box(n, Vector3(0.072, 0.20, 0), Vector3(0.012, 0.36, 0.22), get_mat(Color(0.95, 0.96, 0.99), 0.3))
		add_box(n, Vector3(0, 0.20, 0.122), Vector3(0.025, 0.32, 0.01), rgb_mat)
	else: # Gaming PC
		add_box(n, Vector3(0, 0.22, 0), Vector3(0.24, 0.42, 0.32), dark_mat)
		add_box(n, Vector3(0, 0.22, 0.162), Vector3(0.18, 0.36, 0.01), get_mat(col, 0.2, 0.0, 1.3))
		for fy in [0.11, 0.22, 0.33]:
			add_box(n, Vector3(0.122, fy, 0.0), Vector3(0.01, 0.08, 0.08), rgb_mat)
	return n

func refresh_shelf(index: int) -> void:
	if index < 0 or index >= shelf_nodes.size():
		return
	var s: Dictionary = shelf_nodes[index]
	var p: Dictionary = state.products[index]
	var is_open: bool = bool(state.unlocked[index])
	var qty: int = int(state.stock[index])
	var visible_count: int = int(ceil(float(qty) / float(max(state.capacity, 1)) * 12.0))
	if qty > 0 and visible_count == 0:
		visible_count = 1
	var items: Array = s["items"]
	for j in range(items.size()):
		items[j].visible = is_open and j < visible_count

	var h_lbl: Label3D = s["header"]
	var p_lbl: Label3D = s["price"]
	if is_open:
		h_lbl.text = "%s (%d)" % [str(p["name"]), qty]
		h_lbl.modulate = Color.WHITE
		p_lbl.text = state.format_money(float(state.prices[index]))
		p_lbl.modulate = Color(1.0, 0.87, 0.34)
	else:
		h_lbl.text = "قسم مغلق — " + str(p["name"])
		h_lbl.modulate = Color(1.0, 0.50, 0.55)
		p_lbl.text = "افتحه من التطوير"
		p_lbl.modulate = Color(0.85, 0.85, 0.90)

func refresh_all_shelves() -> void:
	for i in range(state.products.size()):
		refresh_shelf(i)

func _build_cashier_and_pc() -> void:
	# طاولة الكاشير
	var c_pos := Vector3(3.4, 0.0, 4.6)
	add_box(self, c_pos + Vector3(0, 0.50, 0), Vector3(2.8, 1.0, 1.0), get_mat(Color(0.08, 0.24, 0.34), 0.4), true, {
		"interact_type": "cashier",
		"interact_id": 0
	})
	add_box(self, c_pos + Vector3(0, 1.03, 0), Vector3(2.94, 0.08, 1.12), get_mat(Color(0.88, 0.93, 0.96), 0.3))
	# شاشة الكاشير
	add_box(self, c_pos + Vector3(0.65, 1.32, 0.05), Vector3(0.10, 0.52, 0.10), get_mat(Color(0.15, 0.19, 0.24)))
	add_box(self, c_pos + Vector3(0.65, 1.56, 0.05), Vector3(0.86, 0.52, 0.08), get_mat(Color(0.10, 0.15, 0.21)))
	cashier_screen_label = add_label3d(self, "الكاشير جاهز", c_pos + Vector3(0.65, 1.56, -0.01), PI, 0.0042, Color(0.32, 0.98, 0.72), 32)
	add_label3d(self, "المحاسبة  •  CASHIER", c_pos + Vector3(0, 0.55, -0.52), PI, 0.0055, Color(0.42, 0.98, 0.78), 34)

	# موظف الكاشير
	cashier_npc = create_cartoon_person(Color(0.09, 0.72, 0.56))
	cashier_npc.position = c_pos + Vector3(0.3, 0.0, 0.95)
	cashier_npc.rotation.y = PI
	add_child(cashier_npc)

	# مكتب كمبيوتر الموردين
	var pc_pos := Vector3(-3.8, 0.0, 4.8)
	add_box(self, pc_pos + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.9), get_mat(Color(0.14, 0.24, 0.34), 0.45), true, {
		"interact_type": "computer",
		"interact_id": 0
	})
	add_box(self, pc_pos + Vector3(0, 0.93, 0), Vector3(1.9, 0.07, 1.0), get_mat(Color(0.85, 0.90, 0.94), 0.35))
	add_box(self, pc_pos + Vector3(0, 1.32, 0.15), Vector3(0.95, 0.55, 0.08), get_mat(Color(0.10, 0.14, 0.20)))
	add_box(self, pc_pos + Vector3(0, 1.32, 0.10), Vector3(0.86, 0.46, 0.02), get_mat(Color(0.16, 0.55, 0.85), 0.2, 0.0, 0.9))
	add_label3d(self, "مركز التوريد", pc_pos + Vector3(0, 1.72, 0.10), PI, 0.005, Color(0.42, 0.94, 1.0), 34)

func _build_rgb_decor() -> void:
	rgb_decor_group = Node3D.new()
	add_child(rgb_decor_group)
	var cyan := get_mat(Color(0.18, 0.94, 0.92), 0.2, 0.0, 1.8)
	var purple := get_mat(Color(0.75, 0.25, 0.98), 0.2, 0.0, 1.8)
	add_box(rgb_decor_group, Vector3(0, 3.60, -6.28), Vector3(13.4, 0.07, 0.07), cyan)
	add_box(rgb_decor_group, Vector3(-6.78, 3.60, 0), Vector3(0.07, 0.07, 12.4), purple)
	add_box(rgb_decor_group, Vector3(6.78, 3.60, 0), Vector3(0.07, 0.07, 12.4), cyan)
	# نباتات ديكور
	for px in [-6.1, 6.1]:
		add_box(rgb_decor_group, Vector3(px, 0.35, 5.7), Vector3(0.65, 0.7, 0.65), get_mat(Color(0.72, 0.52, 0.36)))
		add_cyl(rgb_decor_group, Vector3(px, 1.05, 5.7), 0.35, 0.9, get_mat(Color(0.20, 0.72, 0.42)))

func _build_parked_vehicles() -> void:
	var park_pos := Vector3(7.2, 0.0, 8.7)
	# علامة الموقف
	add_box(self, Vector3(7.2, 0.01, 8.7), Vector3(4.8, 0.02, 2.6), get_mat(Color(0.26, 0.31, 0.38)))
	add_label3d(self, "موقف سيارتك", Vector3(7.2, 0.05, 7.1), 0.0, 0.005, Color(0.85, 0.95, 1.0), 30)

	# 1. سيارة سيدان حديثة
	parked_sedan = _make_car_mesh(Color(0.18, 0.52, 0.88), false, {
		"interact_type": "car", "interact_id": 1
	})
	parked_sedan.position = park_pos
	add_child(parked_sedan)

	# 2. سيارة دفع رباعي أسود كاربون فايبر (تحية لأول طلب!)
	parked_carbon_suv = _make_car_mesh(Color(0.07, 0.08, 0.10), true, {
		"interact_type": "car", "interact_id": 2
	})
	parked_carbon_suv.position = park_pos
	add_child(parked_carbon_suv)

func _make_car_mesh(col: Color, is_suv: bool, meta: Dictionary = {}) -> Node3D:
	var g := Node3D.new()
	var body_mat := get_mat(col, 0.20 if is_suv else 0.35, 0.65 if is_suv else 0.25)
	var win_mat := get_mat(Color(0.06, 0.10, 0.15), 0.12, 0.4)
	var wheel_mat := get_mat(Color(0.08, 0.09, 0.11), 0.8)
	var brake_mat := get_mat(Color(0.92, 0.12, 0.18), 0.3, 0.2, 0.5)
	var head_mat := get_mat(Color(0.95, 0.98, 1.0), 0.1, 0.0, 2.0)

	var h_body: float = 0.82 if is_suv else 0.62
	var len_body: float = 4.3 if is_suv else 3.8
	var w_body: float = 1.95 if is_suv else 1.72

	add_box(g, Vector3(0, 0.68, 0), Vector3(len_body, h_body, w_body), body_mat, meta.size() > 0, meta)
	add_box(g, Vector3(-0.25, 1.32 if is_suv else 1.18, 0), Vector3(2.45 if is_suv else 2.0, 0.66, w_body - 0.16), win_mat)
	add_box(g, Vector3(-0.25, 1.66 if is_suv else 1.50, 0), Vector3(2.55 if is_suv else 2.05, 0.10, w_body - 0.10), body_mat)

	for wx in [-1.35, 1.35]:
		for wz in [-w_body * 0.48, w_body * 0.48]:
			var w := add_cyl(g, Vector3(wx, 0.38, wz), 0.38, 0.24, wheel_mat)
			w.rotation.x = PI * 0.5
			if is_suv:
				var b := add_cyl(g, Vector3(wx, 0.38, wz * 1.03), 0.20, 0.26, brake_mat)
				b.rotation.x = PI * 0.5

	for hz in [-0.62, 0.62]:
		add_box(g, Vector3(len_body * 0.5 + 0.02, 0.72, hz), Vector3(0.06, 0.18, 0.36), head_mat)
	return g

func _spawn_traffic_car(pos: Vector3, dir: float, col: Color, spd: float) -> void:
	var c := _make_car_mesh(col, false)
	c.position = pos
	if dir < 0.0:
		c.rotation.y = PI
	add_child(c)
	traffic_cars.append({"node": c, "dir": dir, "speed": spd})

func _build_delivery_zone() -> void:
	add_box(self, Vector3(-3.2, 0.01, 8.2), Vector3(3.0, 0.03, 2.2), get_mat(Color(0.14, 0.65, 0.48), 0.5))
	add_label3d(self, "منطقة استلام البضائع", Vector3(-3.2, 0.06, 9.55), 0.0, 0.0055, Color(0.45, 1.0, 0.80), 34)
	delivery_container = Node3D.new()
	add_child(delivery_container)

func rebuild_delivery_boxes() -> void:
	for ch in delivery_container.get_children():
		ch.queue_free()
	var box_mat := get_mat(Color(0.76, 0.58, 0.36), 0.85)
	var tape_mat := get_mat(Color(0.90, 0.82, 0.62), 0.6)
	for i in range(state.pending_boxes.size()):
		var b: Dictionary = state.pending_boxes[i]
		var item_id: int = int(b["item_id"])
		var cnt: int = int(b["count"])
		var p: Dictionary = state.products[item_id]

		var gx: float = -4.1 + float(i % 4) * 0.62
		var gz: float = 7.75 + float((i / 4) % 2) * 0.72
		var gy: float = 0.28 + float(i / 8) * 0.56

		var node := Node3D.new()
		node.position = Vector3(gx, gy, gz)
		delivery_container.add_child(node)
		add_box(node, Vector3.ZERO, Vector3(0.52, 0.50, 0.52), box_mat, false, {
			"interact_type": "box",
			"interact_id": i
		})
		add_box(node, Vector3(0, 0.255, 0), Vector3(0.53, 0.02, 0.10), tape_mat)
		add_label3d(node, "%s ×%d" % [str(p["name"]), cnt], Vector3(0, 0.44, 0), 0.0, 0.0038, Color(1.0, 0.96, 0.70), 28)

func _build_target_arrow() -> void:
	target_arrow = Node3D.new()
	target_arrow.visible = false
	var arrow_mat := get_mat(Color(0.20, 0.98, 0.62), 0.2, 0.0, 1.8)
	add_box(target_arrow, Vector3(0, 0.22, 0), Vector3(0.16, 0.45, 0.16), arrow_mat)
	add_box(target_arrow, Vector3(0, -0.05, 0), Vector3(0.42, 0.16, 0.42), arrow_mat)
	add_child(target_arrow)

func highlight_shelf(item_id: int) -> void:
	if item_id < 0 or item_id >= state.products.size():
		target_arrow.visible = false
		return
	var p: Dictionary = state.products[item_id]
	var pos: Vector3 = p["pos"]
	target_arrow.position = Vector3(pos.x, 3.25, pos.z)
	target_arrow.visible = true

func refresh_upgrades_visuals() -> void:
	if cashier_npc:
		cashier_npc.visible = state.has_cashier
	if rgb_decor_group:
		rgb_decor_group.visible = state.has_rgb_decor
	if parked_sedan:
		parked_sedan.visible = (state.car_level == 1)
	if parked_carbon_suv:
		parked_carbon_suv.visible = (state.car_level >= 2)

func set_cashier_screen(txt: String) -> void:
	if cashier_screen_label:
		cashier_screen_label.text = txt

func create_cartoon_person(shirt_col: Color) -> Node3D:
	var g := Node3D.new()
	var skins: Array = [
		Color(0.92, 0.73, 0.58), Color(0.80, 0.58, 0.44),
		Color(0.96, 0.82, 0.70), Color(0.62, 0.41, 0.30)
	]
	var hairs: Array = [
		Color(0.14, 0.11, 0.10), Color(0.36, 0.25, 0.16), Color(0.10, 0.12, 0.16)
	]
	var skin_mat := get_mat(skins[randi() % skins.size()], 0.75)
	var shirt_mat := get_mat(shirt_col, 0.65)
	var pants_mat := get_mat(Color(0.18, 0.24, 0.34), 0.75)
	var hair_mat := get_mat(hairs[randi() % hairs.size()], 0.8)
	var eye_mat := get_mat(Color(0.10, 0.10, 0.12), 0.3)

	add_box(g, Vector3(0, 1.12, 0), Vector3(0.50, 0.64, 0.30), shirt_mat)
	add_box(g, Vector3(0, 1.66, 0), Vector3(0.38, 0.40, 0.38), skin_mat)
	add_box(g, Vector3(0, 1.88, -0.02), Vector3(0.41, 0.13, 0.40), hair_mat)
	add_box(g, Vector3(-0.09, 1.68, 0.195), Vector3(0.045, 0.045, 0.02), eye_mat)
	add_box(g, Vector3(0.09, 1.68, 0.195), Vector3(0.045, 0.045, 0.02), eye_mat)

	var legs: Array = []
	var arms: Array = []
	for s in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.14, 0.80, 0)
		add_box(leg, Vector3(0, -0.38, 0), Vector3(0.18, 0.76, 0.22), pants_mat)
		g.add_child(leg)
		legs.append(leg)

		var arm := Node3D.new()
		arm.position = Vector3(s * 0.33, 1.38, 0)
		add_box(arm, Vector3(0, -0.28, 0), Vector3(0.14, 0.56, 0.18), shirt_mat)
		add_box(arm, Vector3(0, -0.60, 0), Vector3(0.13, 0.14, 0.16), skin_mat)
		g.add_child(arm)
		arms.append(arm)

	g.set_meta("legs", legs)
	g.set_meta("arms", arms)
	return g
