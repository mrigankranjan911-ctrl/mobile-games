extends SceneTree
## Renders one pose from 4 angles: tests/pose_one.gd -- <stroke> <phase>
var frame := 0
var cam: Camera3D
var views := [Vector3(0, 2.2, 4.5), Vector3(0, 2.2, 4.5), Vector3(4.5, 1.3, 0), Vector3(0, 1.4, -4.5), Vector3(0.01, 6, 0)]
var tag := ""
var _p: TennisPlayer
var _args: Array

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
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
	pm.size = Vector2(20, 20)
	floor_mi.mesh = pm
	w.add_child(floor_mi)
	# net direction marker (the player faces -z, toward this bar)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3, 0.1, 0.1)
	bar.mesh = bm
	bar.position = Vector3(0, 0.05, -2)
	w.add_child(bar)
	var p := TennisPlayer.new()
	p.setup(0, {"band": Color(0.9, 0.4, 0.1)}, true)
	w.add_child(p)
	var extra := {}
	if args.size() > 2:
		var d: Dictionary = JSON.parse_string(args[2])
		for k in d:
			extra[k] = Vector3(d[k][0], d[k][1], d[k][2])
	_p = p
	_args = [args[0], int(args[1]), extra]
	tag = args[0] + "_" + args[1]
	cam = Camera3D.new()
	cam.fov = 45.0
	w.add_child(cam)

func _process(_dt: float) -> bool:
	frame += 1
	_p.show_pose(_args[0], _args[1], _args[2])
	var i: int = frame / 2
	if i >= views.size():
		quit()
		return false
	if frame % 2 == 0:
		cam.look_at_from_position(views[i], Vector3(0, 1.0, 0), Vector3.UP if i < 4 else Vector3(0, 0, -1))
	else:
		root.get_texture().get_image().save_png("/tmp/one_%d.png" % i)
	return false
