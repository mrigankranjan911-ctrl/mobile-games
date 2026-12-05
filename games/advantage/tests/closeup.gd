extends SceneTree
## Close-up renders of the athlete: -- <stroke> <phase> <out.png>
## Views: right hand, torso front, torso back, shorts/legs side.
var frame := 0
var cam: Camera3D
var p: TennisPlayer
var args: PackedStringArray
var shots: Array = []

func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.4, 0.55)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.55, 0.55)
	env.environment = e
	w.add_child(env)
	p = TennisPlayer.new()
	p.setup(0, {}, true)
	w.add_child(p)
	cam = Camera3D.new()
	cam.fov = 35.0
	w.add_child(cam)

func _process(_dt: float) -> bool:
	frame += 1
	if frame > 40 or p == null:
		quit()
		return false
	p.show_pose(args[0], int(args[1]))
	var hand: Vector3 = p.J["wrist_R"].global_position
	var views := [
		[hand + Vector3(0.35, 0.15, -0.55), hand],
		[Vector3(0, 1.3, -1.6), Vector3(0, 1.15, 0)],
		[Vector3(0.3, 1.3, 1.6), Vector3(0, 1.1, 0)],
		[Vector3(1.6, 0.8, -0.3), Vector3(0, 0.7, 0)],
	]
	var i: int = (frame - 3) / 2
	if frame < 3:
		return false
	if i >= views.size():
		var W := Image.create(1600, 400, false, Image.FORMAT_RGB8)
		for k in shots.size():
			W.blit_rect(shots[k], Rect2i(0, 0, 400, 400), Vector2i(k * 400, 0))
		W.save_png(args[2])
		quit()
		return false
	if frame % 2 == 1:
		cam.look_at_from_position(views[i][0], views[i][1], Vector3.UP)
	else:
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		shots.append(img)
	return false
