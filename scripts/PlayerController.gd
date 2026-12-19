extends CharacterBody3D
class_name PlayerController

const MOVE_SPEED := 4.0
const GRAVITY := 18.0

var camera: Camera3D
var ray: RayCast3D
var hand_box: Node3D

var move_input: Vector2 = Vector2.ZERO
var cam_pitch: float = 0.0
var bob_time: float = 0.0
var controls_enabled: bool = false

var current_target: Dictionary = {}
var carried_box: Dictionary = {} # {} أو {"item_id": int, "count": int}

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.65
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	add_child(cs)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.60, 0)
	camera.fov = 72.0
	camera.near = 0.05
	camera.far = 120.0
	add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -3.5)
	ray.collision_mask = 3
	ray.collide_with_bodies = true
	ray.collide_with_areas = true
	ray.enabled = true
	camera.add_child(ray)

	# الصندوق المحمول في يد اللاعب
	hand_box = Node3D.new()
	hand_box.position = Vector3(0.38, -0.34, -0.68)
	hand_box.visible = false
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.30, 0.36)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.58, 0.36)
	mi.material_override = mat
	hand_box.add_child(mi)
	camera.add_child(hand_box)

func reset_pose() -> void:
	position = Vector3(0.0, 0.05, 4.2)
	rotation = Vector3.ZERO
	cam_pitch = 0.0
	camera.rotation = Vector3.ZERO
	velocity = Vector3.ZERO

func apply_look_delta(delta_px: Vector2, sensitivity: float) -> void:
	if not controls_enabled:
		return
	var sens: float = 0.0042 * sensitivity
	rotate_y(-delta_px.x * sens)
	cam_pitch = clampf(cam_pitch - delta_px.y * sens, -1.20, 1.20)
	camera.rotation.x = cam_pitch

func set_carried_box(box_data: Dictionary) -> void:
	carried_box = box_data
	hand_box.visible = carried_box.size() > 0

func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector3.ZERO
		return

	# دعم إضافي للكيبورد عند الاختبار على اللابتوب
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0

	var inp: Vector2 = move_input + kb
	if inp.length() > 1.0:
		inp = inp.normalized()

	var forward: Vector3 = -transform.basis.z
	var right: Vector3 = transform.basis.x
	var dir: Vector3 = (forward * (-inp.y) + right * inp.x)
	dir.y = 0.0
	if dir.length() > 0.01:
		dir = dir.normalized()

	velocity.x = dir.x * MOVE_SPEED
	velocity.z = dir.z * MOVE_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	if inp.length() > 0.12:
		bob_time += delta * 10.0
		camera.position.y = 1.60 + sin(bob_time) * 0.03
	else:
		camera.position.y = lerpf(camera.position.y, 1.60, 0.14)

	_update_target()

func _update_target() -> void:
	current_target = {}
	if ray.is_colliding():
		var col = ray.get_collider()
		if col and col.has_meta("interact_type"):
			current_target = {
				"type": str(col.get_meta("interact_type")),
				"id": int(col.get_meta("interact_id"))
			}
