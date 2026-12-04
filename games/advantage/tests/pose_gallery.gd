extends SceneTree
## Renders every stroke's key poses from the broadcast angle and from the side.
var frame := 0
var cam: Camera3D

func _initialize() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.45, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.6)
	env.environment = e
	w.add_child(env)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 400)
	floor_mi.mesh = pm
	w.add_child(floor_mi)
	var strokes := ["ready", "fh", "bh", "serve", "vol_fh", "lob_fh"]
	for i in strokes.size():
		for ph in 3:
			var p := TennisPlayer.new()
			p.setup(0, {"band": Color(0.9, 0.4, 0.1)}, true)
			w.add_child(p)
			p.position = Vector3(ph * 2.2 - 2.2, 0, i * 30.0)
			p.show_pose(strokes[i], ph if strokes[i] != "ready" else 0)
	cam = Camera3D.new()
	cam.fov = 32.0
	w.add_child(cam)

var strokes_list := ["ready", "fh", "bh", "serve", "vol_fh", "lob_fh"]
var shot := 0

func _process(_dt: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	# two views per stroke row: from behind (broadcast) and from the side
	var row: int = shot / 2
	var view: int = shot % 2
	var z: float = row * 30.0
	if frame % 3 == 0:
		if view == 0:
			cam.look_at_from_position(Vector3(0, 2.0, z + 7.0), Vector3(0, 1.0, z), Vector3.UP)
		else:
			cam.look_at_from_position(Vector3(9.0, 1.3, z - 1.0), Vector3(0, 1.0, z), Vector3.UP)
	elif frame % 3 == 2:
		root.get_texture().get_image().save_png("/tmp/pose_%s_%d.png" % [strokes_list[row], view])
		shot += 1
		if shot >= strokes_list.size() * 2:
			quit()
	return false
