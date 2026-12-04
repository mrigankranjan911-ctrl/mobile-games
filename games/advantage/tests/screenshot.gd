extends SceneTree
## Renders screenshots of the title screen and a live match (needs a display, e.g. xvfb-run).
var frame := 0
var main: Node

func _initialize() -> void:
	var sc: PackedScene = load("res://main.tscn")
	main = sc.instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 90:
		_snap("/tmp/shot_title.png")
		root.get_node("Save").data["tutorial_done"] = false
		main._start_match()
		main.game.enable_press_bot(1)
		main.game.ais[0].on_point_start()
	if frame == 100:
		_snap("/tmp/shot_intro.png")
	if frame == 150:
		_snap("/tmp/shot_match1.png")
		print("controls ", main.controls.size, " active ", main.controls.active, " visible ", main.controls.is_visible_in_tree(), " root ", main.ui_root.size)
	if frame == 260:
		_snap("/tmp/shot_match2.png")
	if frame == 330:
		main._open_skip()
	if frame == 334:
		_snap("/tmp/shot_skip.png")
		main._resume()
	if frame == 380:
		_snap("/tmp/shot_match3.png")
		main._pause()
	if frame == 400:
		_snap("/tmp/shot_pause.png")
		main._open_help()
	if frame == 420:
		_snap("/tmp/shot_help.png")
		quit()
	return false

func _snap(path: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("saved ", path, " ", img.get_size())
