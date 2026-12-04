extends Node
## Settings and progress, saved on the device.

const PATH := "user://save.json"

var data := {
	"music": true, "sfx": true, "vibration": true, "assist": true,
	"tutorial_done": false, "format": 1, "difficulty": 1, "surface": 0,
	"wins": 0, "losses": 0, "profile": {},
}


func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for k in parsed:
					data[k] = parsed[k]


func get_v(key: String) -> Variant:
	return data.get(key)


func set_v(key: String, value: Variant) -> void:
	data[key] = value
	write()


func write() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
