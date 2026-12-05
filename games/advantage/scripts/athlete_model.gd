class_name AthleteModel
extends Node3D
## A skinned athlete (Quaternius Universal Base Characters, CC0) driven by the
## TennisPlayer's pose rig. Each frame the rig's joint rotations are retargeted
## onto the model's skeleton: limbs are corrected from the model's T-pose to the
## rig's arms-down rest, then follow the rig's rotations exactly.

const BODIES := {
	"male": preload("res://assets/chars/male.gltf"),
	"female": preload("res://assets/chars/female.gltf"),
}
const HAIR := {
	"short": preload("res://assets/chars/hair_simpleparted.gltf"),
	"buzz": preload("res://assets/chars/hair_buzzed.gltf"),
	"long": preload("res://assets/chars/hair_long.gltf"),
	"bun": preload("res://assets/chars/hair_buns.gltf"),
	"buzz_f": preload("res://assets/chars/hair_buzzedfemale.gltf"),
	"beard": preload("res://assets/chars/hair_beard.gltf"),
}
const TEX := {
	"male_light": preload("res://assets/chars/male_light.png"),
	"male_dark": preload("res://assets/chars/male_dark.png"),
	"female_light": preload("res://assets/chars/female_light.png"),
	"female_dark": preload("res://assets/chars/female_dark.png"),
	"male_normal": preload("res://assets/chars/male_normal.png"),
	"female_normal": preload("res://assets/chars/female_normal.png"),
	"male_kit": preload("res://assets/chars/male_kit.png"),
	"female_kit": preload("res://assets/chars/female_kit.png"),
}
const SHADER := preload("res://assets/shaders/athlete.gdshader")
const CLOTH := preload("res://assets/shaders/garment.gdshader")
const FABRIC := preload("res://assets/tex/fabric.png")
const FABRIC_N := preload("res://assets/tex/fabric_n.png")
const FINGERS := ["index", "middle", "ring", "pinky"]
const CURL := [50.0, 62.0, 40.0]      # degrees per finger joint, knuckle to tip

# rig joint -> model bone
const MAP := {
	"pelvis": "pelvis", "neck": "neck_01", "head": "Head",
	"shoulder_R": "upperarm_r", "elbow_R": "lowerarm_r", "wrist_R": "hand_r",
	"shoulder_L": "upperarm_l", "elbow_L": "lowerarm_l", "wrist_L": "hand_l",
	"hip_R": "thigh_r", "knee_R": "calf_r", "ankle_R": "foot_r",
	"hip_L": "thigh_l", "knee_L": "calf_l", "ankle_L": "foot_l",
}
const SPINE := ["spine_01", "spine_02", "spine_03"]
const CHILD := {
	"upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l",
	"thigh_r": "calf_r", "calf_r": "foot_r", "thigh_l": "calf_l", "calf_l": "foot_l",
}

var skel: Skeleton3D
var body_mi: MeshInstance3D
var _order: Array = []            # bone indices, parents first
var _rest_g: Array = []           # global rest per bone (skeleton space)
var _rest_l: Array = []           # local rest per bone
var _corr := {}                   # bone idx -> Basis correcting T-pose to arms-down
var _driver_for := {}             # bone idx -> rig joint name
var _K: Transform3D               # skeleton space -> player space
var _Kinv: Transform3D
var _finger := {}                 # finger bone -> [side ("r"/"l"), joint number, is_thumb]
var _hand_frame := {}             # "r"/"l" -> {h, n, d} unit vectors in hand-local space
var racket_ok := false


func build(look: Dictionary) -> void:
	var gender: String = look.get("body", "male")
	var inst: Node3D = BODIES[gender].instantiate()
	add_child(inst)
	rotation.y = PI   # the model faces +z; players face -z
	skel = _find_skeleton(inst)
	for c in _all_children(inst):
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			var nm: String = str(mi.name)
			if nm in ["Shirt", "Shorts", "Shoes"]:
				mi.material_override = _cloth(nm, look)
			elif mi.mesh and mi.mesh.get_surface_count() > 0 and mi.mesh.get_faces().size() > 9000:
				body_mi = mi
			elif mi.mesh:
				var m = mi.get_active_material(0)
				if m is StandardMaterial3D and str(m.resource_name).begins_with("MI_Hair"):
					var mm: StandardMaterial3D = m.duplicate()
					mm.albedo_color = look.get("hair", Color(0.1, 0.07, 0.05)) * 1.6
					mi.material_override = mm
	_skin_material(gender, look)
	_attach_hair(look)
	# rest data
	var n: int = skel.get_bone_count()
	_rest_g.resize(n)
	_rest_l.resize(n)
	for i in n:
		_rest_l[i] = skel.get_bone_rest(i)
		_rest_g[i] = skel.get_bone_global_rest(i)
	var done := {}
	for i in n:
		_add_order(i, done)
	for b in skel.get_bone_count():
		var nm: String = skel.get_bone_name(b)
		for f in FINGERS + ["thumb"]:
			if nm.begins_with(f + "_0") and not nm.contains("leaf"):
				var dir := Vector3.UP
				for c in skel.get_bone_children(b):
					dir = (skel.get_bone_rest(c).origin).normalized()
				_finger[b] = [nm.right(1), int(nm.substr(f.length() + 2, 1)), f == "thumb", dir]
	for sd in ["r", "l"]:
		var hb: int = skel.find_bone("hand_" + sd)
		var hp: Vector3 = (_rest_g[hb] as Transform3D).origin
		var ib: Basis = (_rest_g[hb] as Transform3D).basis.inverse()
		var d: Vector3 = ((_rest_g[skel.find_bone("middle_01_" + sd)] as Transform3D).origin - hp).normalized()
		var sx: Vector3 = (_rest_g[skel.find_bone("index_01_" + sd)] as Transform3D).origin - (_rest_g[skel.find_bone("pinky_01_" + sd)] as Transform3D).origin
		sx = (sx - d * sx.dot(d)).normalized()
		var pn: Vector3 = d.cross(sx)
		var thumb: Vector3 = (_rest_g[skel.find_bone("thumb_02_" + sd)] as Transform3D).origin - hp
		if thumb.dot(pn) < 0.0:
			pn = -pn
		# a tennis grip: the handle runs diagonally across the palm toward the index knuckle
		var h: Vector3 = (d * 0.55 + sx * 0.83).normalized()
		_hand_frame[sd] = {"h": ib * h, "n": ib * pn, "d": ib * d, "s": ib * sx}


func _add_order(i: int, done: Dictionary) -> void:
	if done.has(i):
		return
	var p: int = skel.get_bone_parent(i)
	if p >= 0:
		_add_order(p, done)
	done[i] = true
	_order.append(i)


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null


func _all_children(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all_children(c))
	return out


func _cloth(part: String, look: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CLOTH
	m.set_shader_parameter("fabric", FABRIC)
	m.set_shader_parameter("fabric_n", FABRIC_N)
	match part:
		"Shirt":
			m.set_shader_parameter("base_color", look.get("shirt", Color(0.95, 0.95, 0.97)))
			m.set_shader_parameter("trim_color", look.get("trim", Color(0.9, 0.3, 0.1)))
		"Shorts":
			m.set_shader_parameter("base_color", look.get("shorts", Color(0.1, 0.16, 0.38)))
			m.set_shader_parameter("trim_color", look.get("shorts", Color(0.1, 0.16, 0.38)).darkened(0.12))
		"Shoes":
			m.set_shader_parameter("base_color", look.get("shoes", Color(0.96, 0.96, 0.96)))
			m.set_shader_parameter("trim_color", Color(0.93, 0.93, 0.9))
			m.set_shader_parameter("tile", 160.0)
			m.set_shader_parameter("rough", 0.6)
	return m


func _skin_material(gender: String, look: Dictionary) -> void:
	if body_mi == null:
		return
	var skin: Color = look.get("skin", Color(0.76, 0.56, 0.42))
	var dark: bool = skin.get_luminance() < 0.45
	var ref: Color = Color(0.46, 0.3, 0.22) if dark else Color(0.86, 0.62, 0.48)
	var tint := Color(clampf(skin.r / ref.r, 0.55, 1.5), clampf(skin.g / ref.g, 0.55, 1.5), clampf(skin.b / ref.b, 0.55, 1.5))
	var sm := ShaderMaterial.new()
	sm.shader = SHADER
	sm.set_shader_parameter("skin_tex", TEX[gender + ("_dark" if dark else "_light")])
	sm.set_shader_parameter("normal_tex", TEX[gender + "_normal"])
	sm.set_shader_parameter("kit_tex", TEX[gender + "_kit"])
	sm.set_shader_parameter("skin_tint", tint)
	sm.set_shader_parameter("shirt", look.get("shirt", Color(0.95, 0.95, 0.97)))
	sm.set_shader_parameter("shorts", look.get("shorts", Color(0.1, 0.16, 0.38)))
	sm.set_shader_parameter("shoes", look.get("shoes", Color(0.96, 0.96, 0.96)))
	sm.set_shader_parameter("socks", look.get("socks", Color(0.97, 0.97, 0.97)))
	body_mi.material_override = sm


func _attach_hair(look: Dictionary) -> void:
	var styles: Array = [look.get("hair_style", "short")]
	if look.get("beard", false):
		styles.append("beard")
	var head: int = skel.find_bone("Head")
	if head < 0:
		return
	for st in styles:
		if not HAIR.has(st):
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = "Head"
		skel.add_child(att)
		var h: Node3D = HAIR[st].instantiate()
		att.add_child(h)
		h.transform = skel.get_bone_global_rest(head).affine_inverse()
		for c in _all_children(h):
			if c is MeshInstance3D:
				var mi: MeshInstance3D = c
				var m = mi.get_active_material(0)
				if m is StandardMaterial3D:
					var mm: StandardMaterial3D = m.duplicate()
					mm.albedo_color = look.get("hair", Color(0.1, 0.07, 0.05)) * 1.6
					mi.material_override = mm


## Called once the rig exists: where every model joint sits in player space at rest.
func rest_positions(player: Node3D) -> Dictionary:
	_K = _rel(skel, player)
	_Kinv = _K.affine_inverse()
	var out := {}
	for j in MAP:
		var b: int = skel.find_bone(MAP[j])
		out[j] = _K * (_rest_g[b] as Transform3D).origin
	out["spine"] = _K * (_rest_g[skel.find_bone("spine_01")] as Transform3D).origin
	# limb corrections: model rest direction -> rig rest direction (straight down)
	var down_s: Vector3 = (_Kinv.basis * Vector3.DOWN).normalized()
	for bn in CHILD:
		var b: int = skel.find_bone(bn)
		var c: int = skel.find_bone(CHILD[bn])
		var d0: Vector3 = ((_rest_g[c] as Transform3D).origin - (_rest_g[b] as Transform3D).origin).normalized()
		_corr[b] = Basis(Quaternion(d0, down_s))
	for side in ["r", "l"]:
		var hand: int = skel.find_bone("hand_" + side)
		_corr[hand] = _corr[skel.find_bone("lowerarm_" + side)]
		var foot: int = skel.find_bone("foot_" + side)
		_corr[foot] = _corr[skel.find_bone("calf_" + side)]
	for j in MAP:
		_driver_for[skel.find_bone(MAP[j])] = j
	return out


func limb_length(a: String, b: String) -> float:
	return ((_rest_g[skel.find_bone(a)] as Transform3D).origin - (_rest_g[skel.find_bone(b)] as Transform3D).origin).length() * absf(_K.basis.get_scale().x)


static func _rel(n: Node3D, stop: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != stop:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## Copies the rig's pose onto the skeleton.
func apply(player: Node3D, rig: Dictionary) -> void:
	var Kb: Basis = _K.basis.orthonormalized()
	var Kib: Basis = Kb.inverse()
	var delta := {}
	for j in rig:
		var t: Transform3D = _rel(rig[j], player)
		delta[j] = Kib * t.basis.orthonormalized() * Kb     # rotation of joint since rest, in skeleton space
	var pel_t: Transform3D = _rel(rig["pelvis"], player)
	var g := {}
	var spine_d: Basis = delta["spine"]
	var pel_d: Basis = delta["pelvis"]
	for i in _order:
		var p: int = skel.get_bone_parent(i)
		var rest_g: Transform3D = _rest_g[i]
		var gb: Basis
		var origin: Vector3
		if p >= 0:
			origin = (g[p] as Transform3D) * (_rest_l[i] as Transform3D).origin
		else:
			origin = rest_g.origin
		var nm: String = skel.get_bone_name(i)
		if nm == "hand_r" and rig.has("racket"):
			gb = _grip_basis(player, rig, Kib, rest_g, g[p] as Transform3D)
		elif _driver_for.has(i):
			var j: String = _driver_for[i]
			var c: Basis = _corr.get(i, Basis.IDENTITY)
			gb = (delta[j] as Basis) * c * rest_g.basis
			if j == "pelvis":
				origin = _Kinv * pel_t.origin
		elif nm in SPINE:
			var k: float = (SPINE.find(nm) + 1) / 3.0
			gb = Basis(pel_d.get_rotation_quaternion().slerp(spine_d.get_rotation_quaternion(), k)) * rest_g.basis
		elif p >= 0:
			gb = (g[p] as Transform3D).basis * (_rest_l[i] as Transform3D).basis
			if _finger.has(i):
				gb = _curl(i, gb, g)
		else:
			gb = rest_g.basis
		g[i] = Transform3D(gb, origin)
	if rig.has("racket"):
		_place_racket(player, rig, g)
	for i in _order:
		var p: int = skel.get_bone_parent(i)
		var lt: Transform3D = (g[i] as Transform3D) if p < 0 else (g[p] as Transform3D).affine_inverse() * (g[i] as Transform3D)
		skel.set_bone_pose_rotation(i, lt.basis.get_rotation_quaternion())
		if skel.get_bone_name(i) == "pelvis":
			skel.set_bone_pose_position(i, lt.origin)


## Hand orientation from the racket: the palm faces the strings, the handle runs
## diagonally across the palm.
func _grip_basis(player: Node3D, rig: Dictionary, Kib: Basis, rest_g: Transform3D, parent_g: Transform3D) -> Basis:
	var rt: Transform3D = _rel(rig["racket"], player)
	var a: Vector3 = (Kib * rt.basis.orthonormalized() * Vector3.DOWN).normalized()      # toward the head
	var fnorm: Vector3 = (Kib * rt.basis.orthonormalized() * Vector3.BACK).normalized()  # string face
	var fr: Dictionary = _hand_frame["r"]
	var h_s: Vector3 = (rest_g.basis * (fr["h"] as Vector3)).normalized()
	var n_s: Vector3 = (rest_g.basis * (fr["n"] as Vector3)).normalized()
	n_s = (n_s - h_s * n_s.dot(h_s)).normalized()
	var m_rest := Basis(h_s, n_s, h_s.cross(n_s))
	var fore: Vector3 = (parent_g.basis * Vector3.UP).normalized()
	var best := Basis.IDENTITY
	var best_score := -9.0
	for sgn in [1.0, -1.0]:
		var nt: Vector3 = fnorm * sgn
		nt = (nt - a * nt.dot(a)).normalized()
		var r: Basis = Basis(a, nt, a.cross(nt)) * m_rest.inverse()
		var d_now: Vector3 = (r * rest_g.basis * (fr["d"] as Vector3)).normalized()
		var score: float = d_now.dot(fore)
		if score > best_score:
			best_score = score
			best = r
	return (best * rest_g.basis).orthonormalized()


## Curl a finger joint toward the palm (right hand: around the handle; left: relaxed).
func _curl(i: int, gb: Basis, g: Dictionary) -> Basis:
	var info: Array = _finger[i]
	var sd: String = info[0]
	var k: int = clampi(int(info[1]) - 1, 0, 2)
	var hb: int = skel.find_bone("hand_" + sd)
	if not g.has(hb):
		return gb
	var hand_b: Basis = (g[hb] as Transform3D).basis
	var fr: Dictionary = _hand_frame[sd]
	var axis: Vector3 = (hand_b * (fr["s"] as Vector3)).normalized()
	var n: Vector3 = (hand_b * (fr["n"] as Vector3)).normalized()
	var ang: float = deg_to_rad(CURL[k]) * (1.0 if sd == "r" else 0.85)
	if info[2]:
		axis = (hand_b * (fr["d"] as Vector3)).normalized()
		ang = deg_to_rad(28.0 if k == 0 else 18.0) * (1.0 if sd == "r" else 0.5)
	var f: Vector3 = (gb * (info[3] as Vector3)).normalized()
	var r := Basis(axis, ang)
	if ((r * f) - f).dot(n) < 0.0:
		r = Basis(axis, -ang)
	return (r * gb).orthonormalized()


## Moves the racket so its handle sits in the closed fingers.
func _place_racket(player: Node3D, rig: Dictionary, g: Dictionary) -> void:
	var hb: int = skel.find_bone("hand_r")
	if not g.has(hb):
		return
	var ht: Transform3D = g[hb]
	var fr: Dictionary = _hand_frame["r"]
	var grip: Vector3 = ht.origin + ht.basis * ((fr["d"] as Vector3) * 0.055 + (fr["n"] as Vector3) * 0.028)
	var rt: Transform3D = _rel(rig["racket"], player)
	var a: Vector3 = (rt.basis.orthonormalized() * Vector3.DOWN).normalized()
	var want: Vector3 = _K * grip - a * 0.07
	var wt: Transform3D = _rel(rig["racket"].get_parent(), player)
	rig["racket"].position = wt.affine_inverse() * want
	racket_ok = true
