class_name TennisPlayer
extends Node3D
## A tennis player: movement, the swing window, and an articulated athlete with
## keyframed strokes (forehand, two-handed backhand, serve, smash, volleys, lobs),
## a run/shuffle cycle and a ready stance. Joint names follow a humanoid rig so a
## skinned model can take over the same poses later.

const SWING_WINDOW := 0.45   # how long a press stays live
const SWING_DELAY := 0.12    # press-to-contact time of a perfectly timed swing
const IDEAL_FWD := 0.5       # ideal contact: this far in front of the body (m)

var thigh_len := 0.46
var shin_len := 0.46
var foot_h := 0.07
var model: AthleteModel

var side := 0
var fwd_sign := -1.0
var vel := Vector3.ZERO
var max_speed := 6.0
var accel := 32.0
var skill := 0.6
var power := 25.0
var serve_pow := 1.0
var volley_mult := 1.0

# gameplay swing state
var swing_t := -1.0
var swing_kind := "hit"
var swing_connected := false
var cooldown := 0.0
var timing_err := 0.0

# animation state
var anim_state := "idle"     # idle / prep / swing / trophy
var stroke := "fh"
var anim_t := 0.0
var stroke_w := 0.0
var contact_h := 1.0
var run_phase := 0.0
var squash := 0.0
var reach := Vector3.ZERO
var reach_t := 0.0

var _visual := true
var _vis: Node3D
var J := {}                  # joint name -> Node3D
var _cur := {}               # joint name -> Vector3 (degrees), smoothed


# ---------------------------------------------------------------- poses (degrees, Euler YXZ)
# spine: x = lean forward, y = turn (negative = turn right), z = side bend
# shoulders: x = raise forward, z = raise sideways (R: +out, L: -out); elbows: x = bend
const READY := {
	"spine": Vector3(14, 0, 0), "neck": Vector3(-8, 0, 0),
	"shoulder_R": Vector3(30, 0, 12), "elbow_R": Vector3(55, 0, 0), "wrist_R": Vector3(30, 0, 0),
	"shoulder_L": Vector3(35, 0, 22), "elbow_L": Vector3(60, 0, 0), "wrist_L": Vector3(0, 0, 0),
	"hip_R": Vector3(28, 0, 7), "knee_R": Vector3(-48, 0, 0), "ankle_R": Vector3(20, 0, 0),
	"hip_L": Vector3(28, 0, -7), "knee_L": Vector3(-48, 0, 0), "ankle_L": Vector3(20, 0, 0),
}

const STROKES := {
	"fh": [
		{"spine": Vector3(12, -78, 0), "shoulder_R": Vector3(-20, 0, 60), "elbow_R": Vector3(100, 90, 0), "wrist_R": Vector3(0, 0, 0),
			"shoulder_L": Vector3(80, 0, -5), "elbow_L": Vector3(10, 0, 0)},
		{"spine": Vector3(10, -12, 0), "shoulder_R": Vector3(35, 0, 22), "elbow_R": Vector3(20, 0, 0), "wrist_R": Vector3(0, 0, 70),
			"shoulder_L": Vector3(25, 0, 30), "elbow_L": Vector3(55, 0, 0)},
		{"spine": Vector3(8, 50, 0), "shoulder_R": Vector3(100, 0, -45), "elbow_R": Vector3(110, 0, 0), "wrist_R": Vector3(20, 0, 0),
			"shoulder_L": Vector3(25, 0, -30), "elbow_L": Vector3(60, 0, 0)},
	],
	"bh": [
		{"spine": Vector3(12, 82, 0), "shoulder_R": Vector3(10, 0, -60), "elbow_R": Vector3(90, 90, 0), "wrist_R": Vector3(0, 0, 0),
			"shoulder_L": Vector3(-20, 0, -40), "elbow_L": Vector3(100, 90, 0)},
		{"spine": Vector3(10, 15, 0), "shoulder_R": Vector3(35, 0, -30), "elbow_R": Vector3(20, 0, 0), "wrist_R": Vector3(0, 0, -70),
			"shoulder_L": Vector3(40, 0, -10), "elbow_L": Vector3(40, 0, 0)},
		{"spine": Vector3(8, -50, 0), "shoulder_R": Vector3(100, 0, 40), "elbow_R": Vector3(110, 0, 0), "wrist_R": Vector3(20, 0, 0),
			"shoulder_L": Vector3(110, 0, 30), "elbow_L": Vector3(100, 0, 0)},
	],
	"vol_fh": [
		{"spine": Vector3(14, -35, 0), "shoulder_R": Vector3(0, 0, 50), "elbow_R": Vector3(100, 90, 0), "wrist_R": Vector3(0, 0, 0),
			"shoulder_L": Vector3(60, 0, 10), "elbow_L": Vector3(30, 0, 0)},
		{"spine": Vector3(14, -15, 0), "shoulder_R": Vector3(45, 0, 35), "elbow_R": Vector3(40, 0, 0), "wrist_R": Vector3(40, 0, 30),
			"shoulder_L": Vector3(50, 0, -30), "elbow_L": Vector3(40, 0, 0)},
		{"spine": Vector3(14, -8, 0), "shoulder_R": Vector3(60, 0, 25), "elbow_R": Vector3(30, 0, 0), "wrist_R": Vector3(40, 0, 20),
			"shoulder_L": Vector3(45, 0, -30), "elbow_L": Vector3(45, 0, 0)},
	],
	"vol_bh": [
		{"spine": Vector3(14, 40, 0), "shoulder_R": Vector3(15, 0, -55), "elbow_R": Vector3(95, 90, 0), "wrist_R": Vector3(0, 0, 0),
			"shoulder_L": Vector3(30, 0, -10), "elbow_L": Vector3(90, 0, 0)},
		{"spine": Vector3(14, 18, 0), "shoulder_R": Vector3(45, 0, -35), "elbow_R": Vector3(40, 0, 0), "wrist_R": Vector3(40, 0, -30),
			"shoulder_L": Vector3(20, 0, -40), "elbow_L": Vector3(30, 0, 0)},
		{"spine": Vector3(14, 8, 0), "shoulder_R": Vector3(60, 0, -25), "elbow_R": Vector3(30, 0, 0), "wrist_R": Vector3(40, 0, -20),
			"shoulder_L": Vector3(10, 0, -45), "elbow_L": Vector3(20, 0, 0)},
	],
	"lob_fh": [
		{"spine": Vector3(18, -70, 0), "shoulder_R": Vector3(-30, 0, 30), "elbow_R": Vector3(25, 0, 0), "wrist_R": Vector3(-20, 0, 0),
			"shoulder_L": Vector3(70, 0, -10), "elbow_L": Vector3(15, 0, 0)},
		{"spine": Vector3(10, -15, 0), "shoulder_R": Vector3(30, 0, 50), "elbow_R": Vector3(10, 0, 0), "wrist_R": Vector3(-50, 0, 20),
			"shoulder_L": Vector3(50, 0, -30), "elbow_L": Vector3(40, 0, 0)},
		{"spine": Vector3(-5, 20, 0), "shoulder_R": Vector3(165, 0, 5), "elbow_R": Vector3(15, 0, 0), "wrist_R": Vector3(-10, 0, 0),
			"shoulder_L": Vector3(30, 0, -30), "elbow_L": Vector3(50, 0, 0)},
	],
	"lob_bh": [
		{"spine": Vector3(18, 75, 0), "shoulder_R": Vector3(-10, 0, -45), "elbow_R": Vector3(40, 0, 0), "wrist_R": Vector3(-20, 0, 0),
			"shoulder_L": Vector3(-20, 0, -15), "elbow_L": Vector3(60, 0, 0)},
		{"spine": Vector3(10, 15, 0), "shoulder_R": Vector3(35, 0, -40), "elbow_R": Vector3(10, 0, 0), "wrist_R": Vector3(-50, 0, -20),
			"shoulder_L": Vector3(35, 0, -10), "elbow_L": Vector3(35, 0, 0)},
		{"spine": Vector3(-5, -20, 0), "shoulder_R": Vector3(165, 0, -5), "elbow_R": Vector3(15, 0, 0), "wrist_R": Vector3(-10, 0, 0),
			"shoulder_L": Vector3(160, 0, 10), "elbow_L": Vector3(30, 0, 0)},
	],
	"serve": [
		{"spine": Vector3(-14, -45, 0), "shoulder_R": Vector3(-10, 0, 85), "elbow_R": Vector3(110, -90, 0), "wrist_R": Vector3(0, 0, 0),
			"shoulder_L": Vector3(172, 0, -5), "elbow_L": Vector3(0, 0, 0),
			"hip_R": Vector3(10, 0, 8), "knee_R": Vector3(-55, 0, 0), "hip_L": Vector3(30, 0, -6), "knee_L": Vector3(-50, 0, 0)},
		{"spine": Vector3(6, -5, 0), "shoulder_R": Vector3(172, 0, 12), "elbow_R": Vector3(5, 0, 0), "wrist_R": Vector3(-15, 0, 0),
			"shoulder_L": Vector3(70, 0, -15), "elbow_L": Vector3(60, 0, 0),
			"hip_R": Vector3(5, 0, 6), "knee_R": Vector3(-5, 0, 0), "hip_L": Vector3(5, 0, -6), "knee_L": Vector3(-5, 0, 0)},
		{"spine": Vector3(32, 35, 0), "shoulder_R": Vector3(35, 0, -45), "elbow_R": Vector3(25, 0, 0), "wrist_R": Vector3(-30, 0, 0),
			"shoulder_L": Vector3(30, 0, -20), "elbow_L": Vector3(50, 0, 0),
			"hip_R": Vector3(45, 0, 6), "knee_R": Vector3(-30, 0, 0), "hip_L": Vector3(-10, 0, -6), "knee_L": Vector3(-35, 0, 0)},
	],
}


# ---------------------------------------------------------------- setup

func setup(s: int, look: Dictionary, visual: bool) -> void:
	side = s
	fwd_sign = -1.0 if s == 0 else 1.0
	rotation.y = 0.0 if s == 0 else PI
	_visual = visual
	if visual:
		if look.get("model", true):
			_build_model(look)
		else:
			_build(look)
		for k in READY:
			_cur[k] = READY[k]
		_apply_pose()


func configure(p_skill: float, p_power: float, p_speed: float) -> void:
	skill = p_skill
	power = p_power
	max_speed = p_speed


func _mat(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _cap(parent: Node3D, r: float, length: float, c: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(length, r * 2.0)
	cm.radial_segments = 14
	cm.rings = 6
	mi.mesh = cm
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r1: float, r2: float, length: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r2
	cm.height = length
	cm.radial_segments = 14
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _sph(parent: Node3D, r: float, c: Color, pos: Vector3, scl := Vector3.ONE, hemi := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * (1.0 if hemi else 2.0)
	sm.is_hemisphere = hemi
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = _mat(c)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _joint(name_: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = name_
	n.position = pos
	parent.add_child(n)
	J[name_] = n
	return n


func _build(look: Dictionary) -> void:
	var skin: Color = look.get("skin", Color(0.76, 0.56, 0.42))
	var shirt: Color = look.get("shirt", Color(0.95, 0.95, 0.97))
	var shorts: Color = look.get("shorts", Color(0.12, 0.18, 0.4))
	var shoes: Color = look.get("shoes", Color(0.96, 0.96, 0.96))
	var hair: Color = look.get("hair", Color(0.08, 0.06, 0.05))
	var trim: Color = look.get("trim", Color(0.9, 0.3, 0.1))
	var style: String = look.get("hair_style", "short")
	_vis = Node3D.new()
	add_child(_vis)
	var pelvis := _joint("pelvis", _vis, Vector3(0, 0.98, 0))
	# shorts / hips
	_cyl(pelvis, 0.155, 0.17, 0.24, shorts, Vector3(0, -0.04, 0))
	var spine := _joint("spine", pelvis, Vector3(0, 0.02, 0))
	# torso: tapered chest
	_cap(spine, 0.165, 0.56, shirt, Vector3(0, 0.27, 0), Vector3.ZERO, Vector3(1.12, 1.0, 0.78))
	_cyl(spine, 0.06, 0.07, 0.04, trim, Vector3(0, 0.535, 0))
	var neck := _joint("neck", spine, Vector3(0, 0.55, 0))
	_cyl(neck, 0.048, 0.055, 0.1, skin, Vector3(0, 0.04, 0))
	var head := _joint("head", neck, Vector3(0, 0.15, 0))
	_sph(head, 0.105, skin, Vector3.ZERO, Vector3(0.92, 1.1, 1.0))
	_sph(head, 0.022, skin.darkened(0.08), Vector3(0, -0.01, -0.1))        # nose
	for ex in [-0.035, 0.035]:
		_sph(head, 0.012, Color(0.08, 0.06, 0.05), Vector3(ex, 0.02, -0.092))  # eyes
	_sph(head, 0.018, skin, Vector3(0.098, 0.0, 0.0))                        # ears
	_sph(head, 0.018, skin, Vector3(-0.098, 0.0, 0.0))
	match style:
		"long":
			_sph(head, 0.112, hair, Vector3(0, 0.012, 0.008), Vector3(0.96, 1.05, 1.05), true)
			_cap(head, 0.05, 0.26, hair, Vector3(0, -0.06, 0.1), Vector3(25, 0, 0))
		"bun":
			_sph(head, 0.111, hair, Vector3(0, 0.012, 0.005), Vector3(0.96, 1.05, 1.04), true)
			_sph(head, 0.05, hair, Vector3(0, 0.08, 0.09))
		"buzz":
			_sph(head, 0.107, hair, Vector3(0, 0.018, 0.0), Vector3(0.93, 1.0, 1.0), true)
		_:
			_sph(head, 0.113, hair, Vector3(0, 0.015, 0.006), Vector3(0.97, 1.12, 1.06), true)
	if look.has("band"):
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.098
		tm.outer_radius = 0.113
		band.mesh = tm
		band.material_override = _mat(look["band"])
		band.position = Vector3(0, 0.045, 0)
		band.scale = Vector3(0.95, 1.4, 1.0)
		head.add_child(band)
	# arms
	for sd in ["R", "L"]:
		var sx: float = 0.2 if sd == "R" else -0.2
		var sh := _joint("shoulder_" + sd, spine, Vector3(sx, 0.48, 0))
		_sph(sh, 0.07, shirt, Vector3.ZERO)
		_cyl(sh, 0.068, 0.062, 0.13, shirt, Vector3(0, -0.06, 0))                     # sleeve
		_cap(sh, 0.05, 0.3, skin, Vector3(0, -0.16, 0))
		var el := _joint("elbow_" + sd, sh, Vector3(0, -0.3, 0))
		_cap(el, 0.044, 0.28, skin, Vector3(0, -0.13, 0))
		var wr := _joint("wrist_" + sd, el, Vector3(0, -0.27, 0))
		_sph(wr, 0.045, skin, Vector3(0, -0.03, 0), Vector3(0.9, 1.2, 0.7))
		if sd == "R":
			_cyl(wr, 0.047, 0.047, 0.05, Color(0.95, 0.95, 0.95), Vector3(0, 0.03, 0))  # wristband
			_build_racket(wr, trim)
	# legs
	for sd in ["R", "L"]:
		var hx: float = 0.095 if sd == "R" else -0.095
		var hip := _joint("hip_" + sd, pelvis, Vector3(hx, -0.06, 0))
		_cyl(hip, 0.09, 0.085, 0.2, shorts, Vector3(0, -0.07, 0))
		_cap(hip, 0.072, 0.46, skin, Vector3(0, -0.23, 0))
		var kn := _joint("knee_" + sd, hip, Vector3(0, -thigh_len, 0))
		_cap(kn, 0.058, 0.44, skin, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.08))
		_cyl(kn, 0.05, 0.047, 0.12, Color(0.97, 0.97, 0.97), Vector3(0, -0.37, 0))    # sock
		var an := _joint("ankle_" + sd, kn, Vector3(0, -shin_len, 0))
		_cap(an, 0.05, 0.26, shoes, Vector3(0, -0.035, -0.06), Vector3(90, 0, 0), Vector3(1.05, 1.0, 0.75))
		_cyl(an, 0.052, 0.052, 0.02, trim, Vector3(0, -0.06, -0.06), Vector3(90, 0, 0))


## Skinned athlete: the rig is built to the model's proportions and drives its skeleton.
func _build_model(look: Dictionary) -> void:
	_vis = Node3D.new()
	add_child(_vis)
	model = AthleteModel.new()
	add_child(model)
	model.build(look)
	var rp: Dictionary = model.rest_positions(self)
	thigh_len = model.limb_length("thigh_r", "calf_r")
	shin_len = model.limb_length("calf_r", "foot_r")
	foot_h = (rp["ankle_R"] as Vector3).y
	var up_len: float = model.limb_length("upperarm_r", "lowerarm_r")
	var fore_len: float = model.limb_length("lowerarm_r", "hand_r")
	var pelvis := _joint("pelvis", _vis, rp["pelvis"])
	var spine := _joint("spine", pelvis, rp["spine"] - rp["pelvis"])
	var neck := _joint("neck", spine, rp["neck"] - rp["spine"])
	_joint("head", neck, rp["head"] - rp["neck"])
	for sd in ["R", "L"]:
		var sh := _joint("shoulder_" + sd, spine, rp["shoulder_" + sd] - rp["spine"])
		var el := _joint("elbow_" + sd, sh, Vector3(0, -up_len, 0))
		var wr := _joint("wrist_" + sd, el, Vector3(0, -fore_len, 0))
		if sd == "R":
			_build_racket(wr, look.get("racket", Color(0.85, 0.2, 0.12)))
	for sd in ["R", "L"]:
		var hip := _joint("hip_" + sd, pelvis, rp["hip_" + sd] - rp["pelvis"])
		var kn := _joint("knee_" + sd, hip, Vector3(0, -thigh_len, 0))
		_joint("ankle_" + sd, kn, Vector3(0, -shin_len, 0))


const STRINGS_TEX := preload("res://assets/tex/strings.png")
const HEAD_A := 0.128     # racket head half-width
const HEAD_B := 0.160     # racket head half-length
const HEAD_Y := -0.505    # head centre along the racket (handle end at 0)


## A proper racket: oval tubular frame, open throat, octagonal wrapped grip with a butt
## cap, and strings clipped to the inside of the frame.
func _build_racket(wrist: Node3D, trim: Color) -> void:
	var r := Node3D.new()
	r.name = "racket"
	r.position = Vector3(0, -0.04, 0)
	wrist.add_child(r)
	J["racket"] = r
	var frame_m := _mat(trim, 0.35)
	frame_m.metallic = 0.25
	var dark := _mat(Color(0.08, 0.08, 0.09), 0.5)
	# frame: tube swept around the head ellipse
	var ring := PackedVector3Array()
	for k in 48:
		var t: float = TAU * k / 48.0
		ring.append(Vector3(HEAD_A * cos(t), HEAD_Y + HEAD_B * sin(t), 0))
	_add_mesh(r, _tube(ring, true, 0.0095, 8), frame_m)
	# throat: two arms from the grip into the bottom of the head, plus the bridge
	var throat_top := HEAD_Y + HEAD_B * 0.82
	for sx in [-1.0, 1.0]:
		var arm := PackedVector3Array([Vector3(0.012 * sx, -0.215, 0), Vector3(0.03 * sx, -0.27, 0),
			Vector3(0.062 * sx, throat_top + 0.012, 0), Vector3(HEAD_A * 0.6 * sx, HEAD_Y + HEAD_B * 0.8, 0)])
		_add_mesh(r, _tube(arm, false, 0.0085, 8), frame_m)
	# grip: octagonal prism, darker wrap, butt cap
	_add_mesh(r, _prism(0.0, -0.215, 0.0155, 8), dark)
	_add_mesh(r, _prism(0.004, -0.012, 0.0185, 8), dark)
	_add_mesh(r, _prism(-0.205, -0.225, 0.0165, 8), frame_m)
	# strings: an elliptical sheet just inside the frame
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ia: float = HEAD_A - 0.006
	var ib: float = HEAD_B - 0.006
	var c := Vector3(0, HEAD_Y, 0)
	for k in 40:
		var t0: float = TAU * k / 40.0
		var t1: float = TAU * (k + 1) / 40.0
		for v in [c, Vector3(ia * cos(t0), HEAD_Y + ib * sin(t0), 0), Vector3(ia * cos(t1), HEAD_Y + ib * sin(t1), 0)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2((v.x / ia) * 0.5 + 0.5, ((v.y - HEAD_Y) / ib) * 0.62 + 0.5) * Vector2(1.0, 1.0))
			st.add_vertex(v)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = STRINGS_TEX
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.4
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sm.roughness = 0.6
	var smi := MeshInstance3D.new()
	smi.mesh = st.commit()
	smi.material_override = sm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(smi)


func _add_mesh(parent: Node3D, mesh: Mesh, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	parent.add_child(mi)


## Tube along a polyline in the racket's XY plane (racket face normal is +Z).
func _tube(pts: PackedVector3Array, closed: bool, rad: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = pts.size()
	var rings: Array = []
	for i in n:
		var prev: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else pts[i]
		var nxt: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
		var tng: Vector3 = (nxt - prev).normalized()
		var side: Vector3 = tng.cross(Vector3.BACK).normalized()
		var ring: Array = []
		for k in segs:
			var t: float = TAU * k / segs
			var off: Vector3 = side * cos(t) + Vector3.BACK * sin(t)
			ring.append([pts[i] + off * rad, off])
		rings.append(ring)
	var count: int = n if closed else n - 1
	for i in count:
		var r0: Array = rings[i]
		var r1: Array = rings[(i + 1) % n]
		for k in segs:
			var k1: int = (k + 1) % segs
			for v in [r0[k], r1[k], r1[k1], r0[k], r1[k1], r0[k1]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	return st.commit()


## Octagonal grip section from y0 down to y1.
func _prism(y0: float, y1: float, rad: float, segs: int) -> ArrayMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = absf(y0 - y1)
	cm.radial_segments = segs
	cm.rings = 1
	var am := ArrayMesh.new()
	var arr: Array = cm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += Vector3(0, (y0 + y1) * 0.5, 0)
		verts[i].z *= 0.8          # grips are slightly flattened
	arr[Mesh.ARRAY_VERTEX] = verts
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


# ---------------------------------------------------------------- gameplay API

func reset_swing() -> void:
	swing_t = -1.0
	swing_connected = false
	cooldown = 0.0
	vel = Vector3.ZERO
	anim_state = "idle"
	stroke_w = 0.0
	reach = Vector3.ZERO


## Opens the swing window (a button press). Returns false while still recovering.
func start_swing(kind: String, forehand: bool) -> bool:
	if swing_t >= 0.0 or cooldown > 0.0:
		return false
	swing_t = 0.0
	swing_kind = kind
	swing_connected = false
	timing_err = 0.0
	if anim_state == "idle" or anim_state == "prep":
		_begin_prep(kind, forehand)
	return true


## Visual anticipation (unit turn) before the ball arrives.
func prepare(forehand: bool, kind: String = "hit") -> void:
	if anim_state == "idle":
		_begin_prep(kind, forehand)


func serve_toss() -> void:
	stroke = "serve"
	anim_state = "trophy"
	anim_t = 0.0


func _begin_prep(kind: String, forehand: bool) -> void:
	var near_net: bool = absf(position.z) < 7.0
	if kind == "lob":
		stroke = "lob_fh" if forehand else "lob_bh"
	elif near_net:
		stroke = "vol_fh" if forehand else "vol_bh"
	else:
		stroke = "fh" if forehand else "bh"
	anim_state = "prep"
	anim_t = 0.0


func window_open() -> bool:
	return swing_t >= 0.0 and swing_t <= SWING_WINDOW and not swing_connected


func on_hit(kind: String, ball_pos: Vector3) -> void:
	swing_connected = true
	if swing_t < 0.0:
		swing_t = SWING_DELAY
	swing_kind = kind
	squash = 1.0
	var rel: Vector3 = basis.inverse() * (ball_pos - position)
	contact_h = ball_pos.y
	match kind:
		"serve", "smash":
			stroke = "serve"
		_:
			if anim_state != "prep" or stroke == "serve":
				_begin_prep(kind, rel.x >= -0.1)
	anim_state = "swing"
	anim_t = 0.0
	# reach: slide the body so the racket meets the ball
	if _visual:
		var fh: bool = stroke in ["fh", "vol_fh", "lob_fh"]
		var expect := Vector3(0.85 if fh else -0.85, 0.0, -0.45)
		if stroke == "serve":
			expect = Vector3(0.25, 0.0, -0.3)
		reach = Vector3(clampf(rel.x - expect.x, -0.35, 0.35), 0.0, clampf(rel.z - expect.z, -0.3, 0.3))
		reach_t = 0.35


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


# ---------------------------------------------------------------- animation

func update_anim(dt: float) -> void:
	if cooldown > 0.0:
		cooldown -= dt
	if swing_t >= 0.0:
		swing_t += dt
		if swing_t > SWING_WINDOW and not swing_connected and anim_state == "prep":
			anim_state = "swing"     # whiff: swing through anyway
			anim_t = 0.0
		if swing_t >= SWING_WINDOW + 0.1:
			swing_t = -1.0
			cooldown = 0.1
	if not _visual:
		if anim_state == "swing":
			anim_t += dt
			if anim_t > 0.6:
				anim_state = "idle"
		return
	anim_t += dt
	var target: Dictionary = READY.duplicate()
	var local_v: Vector3 = basis.inverse() * vel
	var spd: float = Vector2(vel.x, vel.z).length()
	# locomotion
	var run_k: float = clampf(spd / 3.0, 0.0, 1.0)
	if run_k > 0.02:
		run_phase += dt * (5.0 + spd * 1.6)
		var fwd_amt: float = clampf(-local_v.z / max_speed, -1.0, 1.0)
		var lat_amt: float = clampf(local_v.x / max_speed, -1.0, 1.0)
		var s1: float = sin(run_phase)
		var s2: float = sin(run_phase + PI)
		var stride: float = 40.0 * absf(fwd_amt) + 12.0 * absf(lat_amt)
		var sgn: float = 1.0 if fwd_amt >= 0.0 else -1.0
		target["hip_R"] = target["hip_R"].lerp(Vector3(20 + stride * s1 * sgn, 0, 7 + 16 * lat_amt * s1), run_k)
		target["hip_L"] = target["hip_L"].lerp(Vector3(20 + stride * s2 * sgn, 0, -7 + 16 * lat_amt * s2), run_k)
		target["knee_R"] = target["knee_R"].lerp(Vector3(-25 - 55 * maxf(0.0, cos(run_phase)), 0, 0), run_k)
		target["knee_L"] = target["knee_L"].lerp(Vector3(-25 - 55 * maxf(0.0, cos(run_phase + PI)), 0, 0), run_k)
		target["shoulder_L"] = target["shoulder_L"].lerp(Vector3(20 - 35 * s1 * absf(fwd_amt), 0, -20), run_k * 0.8)
		target["spine"] = target["spine"] + Vector3(10 * fwd_amt * run_k, 0, -6 * lat_amt * run_k)
	# stroke layer
	var want_w := 0.0
	match anim_state:
		"prep":
			want_w = 1.0
			_overlay(target, STROKES[stroke][0], 1.0)
		"trophy":
			want_w = 1.0
			_overlay(target, STROKES["serve"][0], clampf(anim_t / 0.3, 0.0, 1.0), true)
		"swing":
			want_w = 1.0
			var keys: Array = STROKES[stroke]
			var t_contact := 0.06
			var t_follow := 0.26
			var pose: Dictionary
			if anim_t < t_contact:
				pose = _mix(keys[0], keys[1], anim_t / t_contact)
			elif anim_t < t_follow:
				pose = _mix(keys[1], keys[2], _ease((anim_t - t_contact) / (t_follow - t_contact)))
			else:
				pose = keys[2]
			var fade: float = clampf(1.0 - (anim_t - 0.55) / 0.25, 0.0, 1.0)
			_overlay(target, _height_adjust(pose), fade, stroke == "serve")
			if anim_t > 0.8:
				anim_state = "idle"
	stroke_w = move_toward(stroke_w, want_w, dt * 6.0)
	# smoothing: crisp during swings, softer otherwise
	var k: float = 1.0 - exp(-dt * (30.0 if anim_state == "swing" else 14.0))
	for name_ in target:
		_cur[name_] = (_cur.get(name_, target[name_]) as Vector3).lerp(target[name_], k)
	_apply_pose()
	# body: pelvis height from leg geometry, reach slide, squash
	var hr: float = _leg_height(_cur["hip_R"], _cur["knee_R"])
	var hl: float = _leg_height(_cur["hip_L"], _cur["knee_L"])
	var pel_y: float = maxf(hr, hl) + foot_h
	J["pelvis"].position.y = pel_y
	reach_t = maxf(0.0, reach_t - dt)
	var rk: float = sin(clampf(reach_t / 0.35, 0.0, 1.0) * PI)
	_vis.position = reach * rk
	squash = move_toward(squash, 0.0, dt * 5.0)
	_vis.scale = Vector3(1.0 + squash * 0.05, 1.0 - squash * 0.04, 1.0 + squash * 0.05)
	_vis.rotation.z = clampf(-local_v.x * 0.025, -0.2, 0.2) * (1.0 - stroke_w * 0.7)
	if model:
		model.apply(self, J)


func _height_adjust(pose: Dictionary) -> Dictionary:
	# low balls: bend more; high balls: lift the arm
	if stroke == "serve":
		return pose
	var out: Dictionary = pose.duplicate()
	var dh: float = clampf(contact_h - 1.0, -0.8, 1.0)
	if out.has("shoulder_R"):
		out["shoulder_R"] = out["shoulder_R"] + Vector3(dh * 35.0, 0, 0)
	if dh < -0.3:
		out["hip_R"] = Vector3(45, 0, 8)
		out["knee_R"] = Vector3(-80, 0, 0)
		out["hip_L"] = Vector3(45, 0, -8)
		out["knee_L"] = Vector3(-80, 0, 0)
	return out


func _overlay(target: Dictionary, pose: Dictionary, w: float, legs := false) -> void:
	for name_ in pose:
		if not legs and (name_.begins_with("hip") or name_.begins_with("knee")):
			continue
		target[name_] = (target.get(name_, Vector3.ZERO) as Vector3).lerp(pose[name_], w)


func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for name_ in a:
		out[name_] = (a[name_] as Vector3).lerp(b.get(name_, a[name_]), clampf(t, 0.0, 1.0))
	for name_ in b:
		if not out.has(name_):
			out[name_] = b[name_]
	return out


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 2.2)


func _leg_height(hip: Vector3, knee: Vector3) -> float:
	var a: float = deg_to_rad(hip.x)
	var b: float = deg_to_rad(hip.x + knee.x)
	var c: float = cos(deg_to_rad(hip.z))
	return (thigh_len * cos(a) + shin_len * cos(b)) * c


func _apply_pose() -> void:
	for name_ in _cur:
		if J.has(name_):
			J[name_].rotation_degrees = _cur[name_]


## Freezes a key pose (tests/pose_gallery.gd uses this to check the strokes).
func show_pose(stroke_name: String, idx: int, extra: Dictionary = {}) -> void:
	var target: Dictionary = READY.duplicate()
	if stroke_name != "ready":
		_overlay(target, STROKES[stroke_name][idx], 1.0, stroke_name == "serve")
	for k in extra:
		target[k] = extra[k]
	for k in target:
		_cur[k] = target[k]
	_apply_pose()
	J["pelvis"].position.y = maxf(_leg_height(_cur["hip_R"], _cur["knee_R"]), _leg_height(_cur["hip_L"], _cur["knee_L"])) + foot_h
	if model:
		model.apply(self, J)
