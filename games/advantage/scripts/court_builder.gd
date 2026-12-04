class_name CourtBuilder
extends RefCounted
## Builds the stadium: court, lines, net, stands, lights. Rough art for the prototype.


static func _mat(c: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = _mat(c)
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func build(surface: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Stadium"
	var sp: Dictionary = Court.SURFACES[surface]
	var court_c: Color = sp["court"]
	var out_c: Color = sp["out"]
	# ground and surrounds
	_box(root, Vector3(70, 0.1, 80), Vector3(0, -0.06, 0), Color(0.12, 0.2, 0.16))
	_box(root, Vector3(19.0, 0.02, 38.0), Vector3(0, -0.01, 0), out_c)
	_box(root, Vector3(Court.HALF_W_DBL * 2.0, 0.02, Court.HALF_LEN * 2.0), Vector3(0, 0.0, 0), court_c)
	# lines (5 cm, baselines 10 cm)
	var lc := Color(0.97, 0.97, 0.95)
	var y := 0.012
	var lw := 0.05
	for zs in [-1.0, 1.0]:
		_box(root, Vector3(Court.HALF_W_DBL * 2.0, 0.004, 0.1), Vector3(0, y, zs * Court.HALF_LEN), lc)
		_box(root, Vector3(Court.HALF_W * 2.0, 0.004, lw), Vector3(0, y, zs * Court.SERVICE), lc)
		_box(root, Vector3(lw, 0.004, 0.2), Vector3(0, y, zs * (Court.HALF_LEN - 0.1)), lc)
		_box(root, Vector3(lw, 0.004, Court.SERVICE), Vector3(0, y, zs * Court.SERVICE * 0.5), lc)
	for xs in [-1.0, 1.0]:
		_box(root, Vector3(lw, 0.004, Court.HALF_LEN * 2.0), Vector3(xs * Court.HALF_W, y, 0), lc)
		_box(root, Vector3(lw, 0.004, Court.HALF_LEN * 2.0), Vector3(xs * Court.HALF_W_DBL, y, 0), lc)
	# net: mesh panel, white tape, posts
	var net_mi := _box(root, Vector3(Court.NET_HALF * 2.0, 0.9, 0.02), Vector3(0, 0.47, 0), Color(0.05, 0.05, 0.07, 0.55))
	net_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_box(root, Vector3(Court.NET_HALF * 2.0, 0.06, 0.04), Vector3(0, 0.93, 0), lc, true)
	_box(root, Vector3(0.05, 0.92, 0.03), Vector3(0, 0.46, 0), lc)
	for xs in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.05
		cyl.height = 1.07
		post.mesh = cyl
		post.position = Vector3(xs * Court.NET_HALF, 0.535, 0)
		post.material_override = _mat(Color(0.2, 0.3, 0.25))
		root.add_child(post)
	# back and side walls with sponsor-coloured boards
	var wall_c := Color(0.08, 0.22, 0.17)
	for zs in [-1.0, 1.0]:
		_box(root, Vector3(19.0, 1.0, 0.2), Vector3(0, 0.5, zs * 19.0), wall_c)
	for xs in [-1.0, 1.0]:
		_box(root, Vector3(0.2, 1.0, 38.0), Vector3(xs * 9.5, 0.5, 0), wall_c)
	# stands: stepped tiers with a speckled "crowd"
	var crowd := _crowd_material()
	for zs in [-1.0, 1.0]:
		for i in 6:
			var tier := _box(root, Vector3(30.0, 0.8, 1.6), Vector3(0, 1.2 + i * 0.8, zs * (20.2 + i * 1.6)), Color.WHITE)
			tier.material_override = crowd
	for xs in [-1.0, 1.0]:
		for i in 6:
			var tier := _box(root, Vector3(1.6, 0.8, 41.0), Vector3(xs * (10.7 + i * 1.6), 1.2 + i * 0.8, 0), Color.WHITE)
			tier.material_override = crowd
	# umpire chair
	_box(root, Vector3(0.6, 2.0, 0.6), Vector3(-Court.NET_HALF - 0.9, 1.0, 0), Color(0.15, 0.32, 0.24), true)
	# light and sky
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	root.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var skym := ProceduralSkyMaterial.new()
	skym.sky_top_color = Color(0.25, 0.48, 0.85)
	skym.sky_horizon_color = Color(0.72, 0.82, 0.92)
	skym.ground_horizon_color = Color(0.5, 0.55, 0.5)
	sky.sky_material = skym
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	return root


static func _crowd_material() -> StandardMaterial3D:
	var img := Image.create(96, 24, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var palette := [Color(0.85, 0.85, 0.85), Color(0.2, 0.3, 0.6), Color(0.75, 0.2, 0.2), Color(0.95, 0.8, 0.3),
		Color(0.25, 0.25, 0.25), Color(0.9, 0.6, 0.45), Color(0.35, 0.55, 0.35), Color(0.55, 0.4, 0.3)]
	for x in 96:
		for y in 24:
			var c: Color = palette[rng.randi() % palette.size()]
			img.set_pixel(x, y, c.darkened(rng.randf_range(0.35, 0.65)).lerp(Color(0.3, 0.3, 0.32), 0.35))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = Vector3(4, 1, 1)
	m.roughness = 1.0
	return m
