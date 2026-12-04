class_name TennisPlayer
extends Node3D
## A player on court: movement, swing timing window, and (rough) visuals.

const SWING_WINDOW := 0.30
const SWING_LEN := 0.45

var side := 0
var fwd_sign := -1.0          # world z direction toward the net
var vel := Vector3.ZERO
var max_speed := 6.0
var accel := 32.0
var skill := 0.6
var power := 25.0

var swing_t := -1.0
var swing_kind := "hit"
var swing_connected := false
var cooldown := 0.0
var squash := 0.0
var run_phase := 0.0

var _body: Node3D
var _racket: Node3D
var _visual := true


func setup(s: int, shirt: Color, shorts: Color, skin: Color, hair: Color, visual: bool) -> void:
	side = s
	fwd_sign = -1.0 if s == 0 else 1.0
	rotation.y = 0.0 if s == 0 else PI
	_visual = visual
	if visual:
		_build(shirt, shorts, skin, hair)


func configure(p_skill: float, p_power: float, p_speed: float) -> void:
	skill = p_skill
	power = p_power
	max_speed = p_speed


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	return m


func _mesh(mesh: Mesh, c: Color, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build(shirt: Color, shorts: Color, skin: Color, hair: Color) -> void:
	_body = Node3D.new()
	add_child(_body)
	for lx in [-0.11, 0.11]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.075
		leg.bottom_radius = 0.06
		leg.height = 0.82
		_mesh(leg, skin, Vector3(lx, 0.41, 0), _body)
		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.13, 0.08, 0.26)
		_mesh(shoe, Color(0.95, 0.95, 0.95), Vector3(lx, 0.04, -0.04), _body)
	var sh := CylinderMesh.new()
	sh.top_radius = 0.2
	sh.bottom_radius = 0.22
	sh.height = 0.26
	_mesh(sh, shorts, Vector3(0, 0.86, 0), _body)
	var torso := CapsuleMesh.new()
	torso.radius = 0.21
	torso.height = 0.72
	_mesh(torso, shirt, Vector3(0, 1.22, 0), _body)
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.27
	_mesh(head, skin, Vector3(0, 1.72, 0), _body)
	var cap := SphereMesh.new()
	cap.radius = 0.138
	cap.height = 0.16
	cap.is_hemisphere = true
	_mesh(cap, hair, Vector3(0, 1.75, 0.01), _body)
	# racket: pivot at the right shoulder, racket points along local +x
	_racket = Node3D.new()
	_racket.position = Vector3(0.24, 1.3, 0)
	_body.add_child(_racket)
	var arm := CylinderMesh.new()
	arm.top_radius = 0.045
	arm.bottom_radius = 0.04
	arm.height = 0.5
	var arm_mi := _mesh(arm, skin, Vector3(0.22, 0, 0), _racket)
	arm_mi.rotation.z = PI / 2
	var handle := CylinderMesh.new()
	handle.top_radius = 0.018
	handle.bottom_radius = 0.018
	handle.height = 0.3
	var h_mi := _mesh(handle, Color(0.15, 0.15, 0.15), Vector3(0.58, 0, 0), _racket)
	h_mi.rotation.z = PI / 2
	var ring := TorusMesh.new()
	ring.inner_radius = 0.11
	ring.outer_radius = 0.135
	var r_mi := _mesh(ring, Color(0.9, 0.15, 0.12), Vector3(0.86, 0, 0), _racket)
	r_mi.rotation.x = PI / 2
	r_mi.scale = Vector3(1.0, 1.0, 1.25)
	var strings := CylinderMesh.new()
	strings.top_radius = 0.115
	strings.bottom_radius = 0.115
	strings.height = 0.005
	var s_mi := _mesh(strings, Color(1, 1, 1, 0.45), Vector3(0.86, 0, 0), _racket)
	s_mi.rotation.x = PI / 2
	s_mi.scale = Vector3(1.0, 1.0, 1.25)
	(s_mi.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_set_racket_rest()


func _set_racket_rest() -> void:
	if _racket:
		_racket.rotation = Vector3(0, deg_to_rad(40), deg_to_rad(-35))


func reset_swing() -> void:
	swing_t = -1.0
	swing_connected = false
	cooldown = 0.0
	vel = Vector3.ZERO
	_set_racket_rest()


func start_swing(kind: String) -> bool:
	if swing_t >= 0.0 or cooldown > 0.0:
		return false
	swing_t = 0.0
	swing_kind = kind
	swing_connected = false
	return true


func window_open() -> bool:
	return swing_t >= 0.0 and swing_t <= SWING_WINDOW and not swing_connected


func on_hit(kind: String) -> void:
	if swing_t < 0.0:
		swing_t = 0.12
	swing_kind = kind
	swing_connected = true
	swing_t = maxf(swing_t, 0.14)
	squash = 1.0


func move_dir(dir: Vector2, dt: float) -> void:
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target := Vector3(dir.x, 0.0, dir.y) * max_speed
	vel = vel.move_toward(target, accel * dt)
	position += vel * dt
	var zmin: float = 0.7 if side == 0 else -(Court.HALF_LEN + 5.0)
	var zmax: float = Court.HALF_LEN + 5.0 if side == 0 else -0.7
	position.z = clampf(position.z, zmin, zmax)
	position.x = clampf(position.x, -8.5, 8.5)
	position.y = 0.0


func update_anim(dt: float) -> void:
	if cooldown > 0.0:
		cooldown -= dt
	if swing_t >= 0.0:
		swing_t += dt
		if swing_t >= SWING_LEN:
			swing_t = -1.0
			cooldown = 0.12
			_set_racket_rest()
	if not _visual:
		return
	var spd: float = Vector2(vel.x, vel.z).length()
	run_phase += dt * (4.0 + spd * 2.2)
	squash = move_toward(squash, 0.0, dt * 5.0)
	var bob: float = absf(sin(run_phase)) * 0.06 * clampf(spd / 4.0, 0.0, 1.0)
	_body.position.y = bob
	_body.scale = Vector3(1.0 + squash * 0.12, 1.0 - squash * 0.1, 1.0 + squash * 0.12)
	# lean into the run (local frame: player faces -z)
	var local_v: Vector3 = basis.inverse() * vel
	_body.rotation.z = clampf(-local_v.x * 0.03, -0.25, 0.25)
	_body.rotation.x = clampf(local_v.z * 0.025, -0.2, 0.2)
	if swing_t >= 0.0:
		var k: float = clampf(swing_t / 0.32, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 2.0)
		match swing_kind:
			"smash", "serve":
				_racket.rotation = Vector3(lerpf(deg_to_rad(-60), deg_to_rad(120), k), deg_to_rad(80), deg_to_rad(70) * (1.0 - k))
			"lob":
				_racket.rotation = Vector3(0, lerpf(deg_to_rad(-80), deg_to_rad(110), k), lerpf(deg_to_rad(-40), deg_to_rad(40), k))
			_:
				_racket.rotation = Vector3(0, lerpf(deg_to_rad(-110), deg_to_rad(165), k), lerpf(deg_to_rad(-20), deg_to_rad(15), k))
