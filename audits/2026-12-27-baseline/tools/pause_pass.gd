## Opens the pause menu over the first room and records what it shows.
extends SceneTree

var _out := ""
var _f := 0
var _opened_at := -1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_out)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))


func _process(_d: float) -> bool:
	_f += 1
	var pause := root.get_node_or_null("Pause") as CanvasLayer
	if _f == 120:
		Input.action_press("pause")
	elif _f == 121:
		Input.action_release("pause")
	if _opened_at < 0 and pause != null and pause.visible:
		_opened_at = _f
		print("pause: visible %d frame(s) after the press" % (_f - 120))
	if _f == 150:
		root.get_texture().get_image().save_png(_out + "/pause_open.png")
		var items: Array = []
		for c in pause.find_children("*", "", true, false):
			if (c is Label or c is Button) and (c as Control).text != "":
				var ctl := c as Control
				var r := ctl.get_global_rect()
				var font := ctl.get_theme_font("font")
				var size := ctl.get_theme_font_size("font_size")
				var ts := font.get_string_size(ctl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
				items.append({"text": ctl.text, "kind": ctl.get_class(), "size": size,
					"box": [r.position.x, r.position.y, r.size.x, r.size.y], "text_w": ts.x, "text_h": ts.y})
		var f := FileAccess.open(_out + "/pause.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(items))
		f.close()
	if _f == 151:
		Input.action_press("ui_down")
	elif _f == 152:
		Input.action_release("ui_down")
	if _f == 170:
		root.get_texture().get_image().save_png(_out + "/pause_focus2.png")
		Input.action_press("pause")
	elif _f == 171:
		Input.action_release("pause")
	if _f > 171 and pause != null and not pause.visible:
		print("pause: hidden %d frame(s) after the second press" % (_f - 170))
		quit(0)
		return true
	if _f > 400:
		quit(1)
		return true
	return false
