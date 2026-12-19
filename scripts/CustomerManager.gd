extends Node3D
class_name CustomerManager

signal customer_left_angry
signal auto_checkout_requested

var state: GameState
var world: WorldBuilder

var customers: Array = []
var queue: Array = []
var spawn_timer: float = 2.0
var auto_timer: float = 0.0
var anim_time: float = 0.0
var max_customers: int = 8

func setup(game_state: GameState, world_builder: WorldBuilder) -> void:
	state = game_state
	world = world_builder

func apply_quality(q: int) -> void:
	max_customers = 5 if q == 0 else (8 if q == 1 else 12)

func tick(delta: float) -> void:
	anim_time += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0 and state.time_hour < 21.35:
		_spawn_customer()
		var rate: float = (0.65 + state.reputation / 120.0) * (1.0 + float(state.ads_level) * 0.28)
		spawn_timer = randf_range(4.2, 7.0) / rate

	for c in customers.duplicate():
		_update_customer(c, delta)

	if state.has_cashier and queue.size() > 0:
		auto_timer += delta
		if auto_timer >= 3.4:
			auto_timer = 0.0
			auto_checkout_requested.emit()
	else:
		auto_timer = 0.0

func _spawn_customer() -> void:
	if customers.size() >= max_customers:
		return
	var avail: Array = []
	for i in range(state.products.size()):
		if bool(state.unlocked[i]) and int(state.stock[i]) > 0:
			avail.append(i)
	if avail.size() == 0:
		state.today_missed += 1
		state.reputation = clampf(state.reputation - 0.35, 0.0, 100.0)
		return

	var item_id: int = int(avail[randi() % avail.size()])
	var p: Dictionary = state.products[item_id]
	var shirts: Array = [
		Color(0.90, 0.28, 0.38), Color(0.24, 0.56, 0.90), Color(0.94, 0.72, 0.20),
		Color(0.56, 0.36, 0.88), Color(0.18, 0.74, 0.56), Color(0.94, 0.48, 0.20)
	]
	var npc := world.create_cartoon_person(shirts[randi() % shirts.size()])
	npc.position = Vector3(randf_range(-0.9, 0.9), 0.0, 9.2)
	add_child(npc)

	var p_pos: Vector3 = p["pos"]
	var p_rot: float = float(p["rot"])
	var sx: float = p_pos.x + sin(p_rot) * 1.35
	var sz: float = p_pos.z + cos(p_rot) * 1.35

	var c: Dictionary = {
		"node": npc,
		"item_id": item_id,
		"state": "shopping",
		"reserved": false,
		"paid": false,
		"haggled": false,
		"speed": randf_range(1.25, 1.75),
		"patience": randf_range(65.0, 100.0),
		"wait": 0.0,
		"price": 0.0,
		"path": [
			Vector2(0.0, 5.4),
			Vector2(0.0, 0.4),
			Vector2(sx, 0.4),
			Vector2(sx, sz)
		]
	}
	customers.append(c)

func _walk_to(c: Dictionary, tx: float, tz: float, delta: float) -> bool:
	var n: Node3D = c["node"]
	var dx: float = tx - n.position.x
	var dz: float = tz - n.position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	var legs: Array = n.get_meta("legs")
	var arms: Array = n.get_meta("arms")
	if dist < 0.10:
		legs[0].rotation.x = 0.0
		legs[1].rotation.x = 0.0
		arms[0].rotation.x = 0.0
		arms[1].rotation.x = 0.0
		return true

	var step: float = minf(dist, float(c["speed"]) * delta)
	n.position.x += (dx / dist) * step
	n.position.z += (dz / dist) * step
	n.rotation.y = atan2(dx, dz)

	var swing: float = sin(anim_time * 8.5 + float(c["item_id"])) * 0.42
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	arms[0].rotation.x = -swing * 0.8
	arms[1].rotation.x = swing * 0.8
	return false

func _update_customer(c: Dictionary, delta: float) -> void:
	var st: String = str(c["state"])
	if st == "queue":
		var idx: int = queue.find(c)
		if idx < 0:
			return
		var tx: float = 3.4 - float(idx) * 0.92
		var tz: float = 3.25
		if idx > 5:
			tx = -1.2
			tz = 3.25 - float(idx - 5) * 0.85
		var arrived: bool = _walk_to(c, tx, tz, delta)
		if arrived:
			c["node"].rotation.y = 0.0
		c["wait"] = float(c["wait"]) + delta
		if float(c["wait"]) > float(c["patience"]):
			release_customer_item(c)
			state.reputation = clampf(state.reputation - 2.8, 0.0, 100.0)
			state.today_missed += 1
			send_customer_away(c)
			customer_left_angry.emit()
		return

	var path: Array = c["path"]
	if path.size() > 0:
		var pt: Vector2 = path[0]
		if _walk_to(c, pt.x, pt.y, delta):
			path.pop_front()
		return

	if st == "shopping":
		var item_id: int = int(c["item_id"])
		var p: Dictionary = state.products[item_id]
		var ratio: float = float(state.prices[item_id]) / float(p["base"])
		var buy_chance: float = clampf(1.12 - (ratio - 1.0) * 0.85, 0.08, 1.0)
		if int(state.stock[item_id]) <= 0 or randf() > buy_chance:
			state.today_missed += 1
			state.reputation = clampf(state.reputation - 0.5, 0.0, 100.0)
			send_customer_away(c)
			return

		state.stock[item_id] = int(state.stock[item_id]) - 1
		c["reserved"] = true
		c["price"] = float(state.prices[item_id])
		world.refresh_shelf(item_id)

		# صندوق صغير بيد الزبون
		world.add_box(c["node"], Vector3(0.36, 0.82, 0.14), Vector3(0.24, 0.24, 0.24), world.get_mat(p["color"], 0.4))
		c["state"] = "returning"
		var n: Node3D = c["node"]
		c["path"] = [Vector2(n.position.x, 0.4), Vector2(0.4, 0.4)]
	elif st == "returning":
		c["state"] = "queue"
		queue.append(c)
	elif st == "leaving":
		var n: Node3D = c["node"]
		if is_instance_valid(n):
			n.queue_free()
		customers.erase(c)

func get_front_customer() -> Dictionary:
	if queue.size() == 0:
		return {}
	var c: Dictionary = queue[0]
	var n: Node3D = c["node"]
	if Vector2(n.position.x - 3.4, n.position.z - 3.25).length() > 0.45:
		return {}
	return c

func release_customer_item(c: Dictionary) -> void:
	if bool(c["reserved"]) and not bool(c["paid"]):
		var item_id: int = int(c["item_id"])
		state.stock[item_id] = int(state.stock[item_id]) + 1
		c["reserved"] = false
		world.refresh_shelf(item_id)

func send_customer_away(c: Dictionary) -> void:
	queue.erase(c)
	c["state"] = "leaving"
	c["path"] = [Vector2(0.0, 1.2), Vector2(0.0, 5.8), Vector2(randf_range(-1.2, 1.2), 9.8)]

func get_reserved_counts() -> Dictionary:
	var res: Dictionary = {}
	for c in customers:
		if bool(c["reserved"]) and not bool(c["paid"]):
			var iid: int = int(c["item_id"])
			res[iid] = int(res.get(iid, 0)) + 1
	return res

func clear_all_for_night() -> void:
	for c in customers:
		release_customer_item(c)
		var n: Node3D = c["node"]
		if is_instance_valid(n):
			n.queue_free()
	customers.clear()
	queue.clear()
	spawn_timer = 1.8
