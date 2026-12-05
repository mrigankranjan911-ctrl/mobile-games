class_name CourtBuilder
extends RefCounted
## Builds the stadium: textured court and surrounds, lines, net, sponsor boards,
## sloped stands full of spectators, umpire chair, benches, HDRI sky and sun.

const TEX := {
	"hard": preload("res://assets/tex/hard.png"),
	"hard_out": preload("res://assets/tex/hard_out.png"),
	"clay": preload("res://assets/tex/clay.png"),
	"grass": preload("res://assets/tex/grass.png"),
	"crowd": preload("res://assets/tex/crowd.png"),
	"ads": preload("res://assets/tex/ads.png"),
	"net": preload("res://assets/tex/net.png"),
	"sky": preload("res://assets/tex/sky.hdr"),
}


static func _mat(c: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _tex_mat(tex: Texture2D, uv: Vector2, tint := Color.WHITE, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _plane(parent: Node3D, size: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A sloped stand facing the court, tiled with spectators.
static func _stand(parent: Node3D, width: float, dist: float, depth: float, rise: float, yaw: float, crowd: StandardMaterial3D) -> void:
	var pivot := Node3D.new()
	pivot.rotation.y = yaw
	parent.add_child(pivot)
	var slope: float = sqrt(depth * depth + rise * rise)
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width, slope)
	mi.mesh = qm
	var m2: StandardMaterial3D = crowd.duplicate()
	m2.uv1_scale = Vector3(width / 22.0, slope / 3.2, 1)
	mi.material_override = m2
	# quad faces +z; tilt it back so it rises away from the court (toward -z)
	mi.rotation.x = -(PI / 2.0 - atan2(rise, depth))
	mi.position = Vector3(0, 1.3 + rise * 0.5, -(dist + depth * 0.5))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)
	# roof rim
	_box(pivot, Vector3(width, 1.4, 0.6), Vector3(0, 1.3 + rise + 0.7, -(dist + depth + 0.3)), _mat(Color(0.12, 0.16, 0.2)))
	_box(pivot, Vector3(width, 0.25, 3.0), Vector3(0, 1.3 + rise + 1.5, -(dist + depth - 1.0)), _mat(Color(0.85, 0.87, 0.9)))


static func _board(parent: Node3D, size: Vector2, pos: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.12)
	back.mesh = bm
	back.material_override = _mat(Color(0.08, 0.1, 0.12))
	back.position = Vector3(0, 0, -0.07)
	mi.add_child(back)
	return mi


static func _build_net(root: Node3D, tape_m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 64
	var cell := 0.36                     # one texture tile = 8 cells of 4.5 cm
	for i in steps:
		var x0: float = -Court.NET_HALF + 2.0 * Court.NET_HALF * i / steps
		var x1: float = -Court.NET_HALF + 2.0 * Court.NET_HALF * (i + 1) / steps
		var t0: float = Court.net_height(x0) - 0.05
		var t1: float = Court.net_height(x1) - 0.05
		var quad := [Vector3(x0, 0.025, 0), Vector3(x1, 0.025, 0), Vector3(x1, t1, 0), Vector3(x0, 0.025, 0), Vector3(x1, t1, 0), Vector3(x0, t0, 0)]
		for v in quad:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x / cell, v.y / cell))
			st.add_vertex(v)
	var net_mat := StandardMaterial3D.new()
	net_mat.albedo_texture = TEX["net"]
	net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	net_mat.alpha_scissor_threshold = 0.3
	net_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	net_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var net := MeshInstance3D.new()
	net.mesh = st.commit()
	net.material_override = net_mat
	root.add_child(net)
	# tape: a thin box section that follows the same curve
	var tp := SurfaceTool.new()
	tp.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var x0: float = -Court.NET_HALF + 2.0 * Court.NET_HALF * i / steps
		var x1: float = -Court.NET_HALF + 2.0 * Court.NET_HALF * (i + 1) / steps
		var y0: float = Court.net_height(x0)
		var y1: float = Court.net_height(x1)
		for zs in [-0.012, 0.012]:
			for v in [Vector3(x0, y0 - 0.065, zs), Vector3(x1, y1 - 0.065, zs), Vector3(x1, y1, zs),
					Vector3(x0, y0 - 0.065, zs), Vector3(x1, y1, zs), Vector3(x0, y0, zs)]:
				tp.set_normal(Vector3(0, 0, signf(zs)))
				tp.add_vertex(v)
		for v in [Vector3(x0, y0, -0.012), Vector3(x1, y1, -0.012), Vector3(x1, y1, 0.012),
				Vector3(x0, y0, -0.012), Vector3(x1, y1, 0.012), Vector3(x0, y0, 0.012)]:
			tp.set_normal(Vector3.UP)
			tp.add_vertex(v)
	var tape := MeshInstance3D.new()
	tape.mesh = tp.commit()
	var tm: StandardMaterial3D = (tape_m as StandardMaterial3D).duplicate()
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tape.material_override = tm
	root.add_child(tape)
	_box(root, Vector3(0.05, Court.NET_CENTER - 0.02, 0.03), Vector3(0, (Court.NET_CENTER - 0.02) * 0.5, 0), tape_m)
	# bottom cord
	_box(root, Vector3(Court.NET_HALF * 2.0, 0.012, 0.012), Vector3(0, 0.025, 0), _mat(Color(0.1, 0.1, 0.1)))


static func build(surface: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Stadium"
	var court_tex: Texture2D = TEX["hard"] if surface == "hard" else TEX[surface]
	var out_tex: Texture2D = TEX["hard_out"] if surface == "hard" else TEX[surface]
	var out_tint := Color(0.75, 0.78, 0.75) if surface == "hard" else Color(0.75, 0.75, 0.75)
	# ground, surrounds, court
	_box(root, Vector3(90, 0.1, 100), Vector3(0, -0.07, 0), _mat(Color(0.1, 0.16, 0.13)))
	_plane(root, Vector2(19.0, 38.0), Vector3(0, -0.005, 0), _tex_mat(out_tex, Vector2(6, 12), out_tint))
	_plane(root, Vector2(Court.HALF_W_DBL * 2.0, Court.HALF_LEN * 2.0), Vector3(0, 0.0, 0), _tex_mat(court_tex, Vector2(4, 8), Color(0.78, 0.8, 0.86) if surface == "hard" else Color(0.85, 0.85, 0.85)))
	# lines (5 cm, baselines 10 cm)
	var lm := _mat(Color(0.97, 0.97, 0.95), 0.6)
	var y := 0.006
	var lw := 0.05
	for zs in [-1.0, 1.0]:
		_box(root, Vector3(Court.HALF_W_DBL * 2.0, 0.004, 0.1), Vector3(0, y, zs * Court.HALF_LEN), lm)
		_box(root, Vector3(Court.HALF_W * 2.0, 0.004, lw), Vector3(0, y, zs * Court.SERVICE), lm)
		_box(root, Vector3(lw, 0.004, 0.2), Vector3(0, y, zs * (Court.HALF_LEN - 0.1)), lm)
		_box(root, Vector3(lw, 0.004, Court.SERVICE), Vector3(0, y, zs * Court.SERVICE * 0.5), lm)
	for xs in [-1.0, 1.0]:
		_box(root, Vector3(lw, 0.004, Court.HALF_LEN * 2.0), Vector3(xs * Court.HALF_W, y, 0), lm)
		_box(root, Vector3(lw, 0.004, Court.HALF_LEN * 2.0), Vector3(xs * Court.HALF_W_DBL, y, 0), lm)
	# net: mesh that follows the real sag (0.914 m centre, 1.07 m at the posts),
	# white tape along the top, centre strap
	_build_net(root, lm)
	for xs in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.045
		cyl.bottom_radius = 0.05
		cyl.height = 1.1
		post.mesh = cyl
		post.position = Vector3(xs * Court.NET_HALF, 0.55, 0)
		post.material_override = _mat(Color(0.12, 0.28, 0.2), 0.4)
		root.add_child(post)
	# sponsor boards around the court (facing inward)
	var ads := _tex_mat(TEX["ads"], Vector2(1, 1), Color.WHITE, 0.6)
	var ads_side := _tex_mat(TEX["ads"], Vector2(2, 1), Color.WHITE, 0.6)
	_board(root, Vector2(19.0, 1.0), Vector3(0, 0.5, -19.0), 0.0, ads)
	_board(root, Vector2(19.0, 1.0), Vector3(0, 0.5, 19.0), PI, ads)
	_board(root, Vector2(38.0, 1.0), Vector3(-9.5, 0.5, 0), PI / 2.0, ads_side)
	_board(root, Vector2(38.0, 1.0), Vector3(9.5, 0.5, 0), -PI / 2.0, ads_side)
	# stands on all four sides
	var crowd := _tex_mat(TEX["crowd"], Vector2(1, 1), Color(0.8, 0.8, 0.8), 1.0)
	_stand(root, 34.0, 19.3, 14.0, 10.0, 0.0, crowd)
	_stand(root, 34.0, 19.3, 14.0, 10.0, PI, crowd)
	_stand(root, 44.0, 9.8, 12.0, 9.0, PI / 2.0, crowd)
	_stand(root, 44.0, 9.8, 12.0, 9.0, -PI / 2.0, crowd)
	# umpire chair and player benches
	var chair_m := _mat(Color(0.14, 0.32, 0.24), 0.6)
	var cx: float = -Court.NET_HALF - 0.9
	for lx in [-0.25, 0.25]:
		for lz in [-0.25, 0.25]:
			_box(root, Vector3(0.06, 1.9, 0.06), Vector3(cx + lx, 0.95, lz), chair_m, true)
	_box(root, Vector3(0.7, 0.12, 0.7), Vector3(cx, 1.95, 0), chair_m, true)
	_box(root, Vector3(0.08, 0.7, 0.7), Vector3(cx - 0.31, 2.3, 0), chair_m, true)
	_box(root, Vector3(0.3, 0.55, 0.36), Vector3(cx + 0.05, 2.3, 0), _mat(Color(0.15, 0.2, 0.35)), true)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.11
	hs.height = 0.22
	head.mesh = hs
	head.material_override = _mat(Color(0.85, 0.65, 0.5))
	head.position = Vector3(cx + 0.05, 2.7, 0)
	root.add_child(head)
	for zs in [-1.0, 1.0]:
		_box(root, Vector3(0.5, 0.45, 1.6), Vector3(-8.2, 0.23, zs * 2.2), _mat(Color(0.2, 0.35, 0.6)), true)
		var umb := MeshInstance3D.new()
		var um := CylinderMesh.new()
		um.top_radius = 0.02
		um.bottom_radius = 0.9
		um.height = 0.35
		umb.mesh = um
		umb.material_override = _mat(Color(0.92, 0.92, 0.94))
		umb.position = Vector3(-8.2, 2.1, zs * 2.2)
		root.add_child(umb)
		_box(root, Vector3(0.04, 2.0, 0.04), Vector3(-8.2, 1.0, zs * 2.2), _mat(Color(0.3, 0.3, 0.3)))
	# light and sky
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -32, 0)
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	root.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = TEX["sky"]
	sky.sky_material = pano
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	env.environment = e
	root.add_child(env)
	return root
