## Baseline audit run (AUDITS.md). Launches the game as a plain launch would
## (the main scene as the current scene, so ActState shows the opening card and
## runs the save), then plays it with a simple bot and logs what was on screen.
##
## The bot: waits WAIT_START seconds, then holds right; jumps when it stops
## making ground; climbs when it is stuck on a ladder or vine; turns back for a
## second when stuck long; throws at an enemy ahead at its height; slashes one
## in reach. It moves like a bot, not a new player.
##
##   xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 60 \
##       --script /abs/audit_run.gd -- --out=/abs/outdir --seconds=600
extends SceneTree

const WAIT_START := 1.0
const SHOT_EVERY := 30.0
const ACTIONS := ["move_left", "move_right", "jump", "climb_up", "climb_down", "throw", "slash", "pause"]

var _out := ""
var _seconds := 600.0
var _frame := 0
var _log: FileAccess
var _text_log: FileAccess
var _last_text_sig := ""
var _last_x := 0.0
var _stuck := 0
var _jump_left := 0
var _back_left := 0
var _climb_left := 0
var _throw_cool := 0
var _held: Dictionary = {}
var _last_room := ""
var _last_deaths := 0
var _last_paused := false
var _started := false
var _wp_room := ""
var _wp_index := 0
var _wp_best := INF
var _wp_since := 0
var _wp_deaths := 0
var _skips: Array = []
const WAYPOINTS := {
	"act1_forest.tscn": [Vector2(1528, 544), Vector2(2040, 672), Vector2(2268, 624), Vector2(4678, 672), Vector2(5152, 768)],
	"act1_wall.tscn": [Vector2(736, 596), Vector2(1660, 596), Vector2(2124, 608), Vector2(2326, 320), Vector2(2700, 320), Vector2(3232, 416), Vector2(3136, 608), Vector2(4700, 704), Vector2(5640, 704), Vector2(5880, 416), Vector2(6176, 640), Vector2(6500, 404), Vector2(7048, 416), Vector2(7700, 416), Vector2(7935, 704)],
}
const STUCK_FRAMES := 25 * 60


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--seconds="):
			_seconds = a.get_slice("=", 1).to_float()
	DirAccess.make_dir_recursive_absolute(_out + "/shots")
	_log = FileAccess.open(_out + "/frames.tsv", FileAccess.WRITE)
	_log.store_line("frame\tt\troom\tpaused\tx\ty\tdeaths\tdead\tswords\tpressed\theld\ttext_items\ttext_area_px")
	_text_log = FileAccess.open(_out + "/text.tsv", FileAccess.WRITE)
	_text_log.store_line("frame\tt\titems")
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	change_scene_to_file(main)


func _process(_delta: float) -> bool:
	_frame += 1
	var t := _frame / 60.0
	if t > _seconds:
		_finish()
		return true
	if not _started and current_scene != null:
		_started = true
		# A plain launch shows the title from ActState's deferred start, which
		# runs before a --script's first scene is in; call it the same way.
		var act_state := root.get_node_or_null("ActState")
		if act_state != null:
			act_state.call("_start_or_resume")
	var player := _player()
	var pressed: Array[String] = []
	var want: Dictionary = {}
	if player != null and t >= WAIT_START and not paused:
		_waypoints(player)
		want = _bot(player)
	for a in ACTIONS:
		var on: bool = want.get(a, false)
		var was: bool = _held.get(a, false)
		if on and not was:
			Input.action_press(a)
			pressed.append(a)
		elif was and not on:
			Input.action_release(a)
		_held[a] = on
	var held: Array[String] = []
	for a in ACTIONS:
		if _held[a]:
			held.append(a)
	var texts := _visible_text()
	var sig := JSON.stringify(texts.map(func(e): return [e.text, snappedf(e.alpha, 0.05)]))
	if sig != _last_text_sig:
		_text_log.store_line("%d\t%.3f\t%s" % [_frame, t, JSON.stringify(texts)])
		_last_text_sig = sig
	var area := 0.0
	for e in texts:
		if e.alpha > 0.05:
			area += e.w * e.h
	var room := current_scene.scene_file_path.get_file() if current_scene else ""
	var deaths := player.deaths if player else 0
	_log.store_line("%d\t%.3f\t%s\t%s\t%.1f\t%.1f\t%d\t%s\t%d\t%s\t%s\t%d\t%.0f" % [
		_frame, t, room, paused, player.global_position.x if player else 0.0,
		player.global_position.y if player else 0.0, deaths,
		player.is_dead() if player else false, player.swords_held if player else 0,
		",".join(pressed), ",".join(held), texts.size(), area])
	var event := ""
	if room != _last_room:
		event = "room"
	elif deaths != _last_deaths:
		event = "death"
	elif _skips.size() > 0 and _skips[-1].frame == _frame:
		event = "skip"
	elif paused != _last_paused:
		event = "paused" if paused else "unpaused"
	_last_room = room
	_last_deaths = deaths
	_last_paused = paused
	if _frame % int(SHOT_EVERY * 60) == 0 or _frame == 30 or event != "":
		_shot("%06d_%s" % [_frame, event if event != "" else "t"])
	# Death lines are mid-flight 0.5 s after a death; shoot that too.
	return false


func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(_out + "/shots/" + name + ".png")


func _finish() -> void:
	_shot("%06d_end" % _frame)
	var f := FileAccess.open(_out + "/skips.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_skips))
	f.close()
	_log.close()
	_text_log.close()
	quit(0)


func _player() -> Player:
	var p := get_first_node_in_group("player")
	return p as Player


func _target() -> Vector2:
	var list: Array = WAYPOINTS.get(_wp_room, [])
	if _wp_index < list.size():
		return list[_wp_index]
	return Vector2(INF, 0)


## Waypoints along the route. The bot heads for the next one; when it gets
## no closer for STUCK_FRAMES, or dies three times without getting closer,
## the run puts the hero there and logs a skip.
func _waypoints(p: Player) -> void:
	var room := current_scene.scene_file_path.get_file()
	if room != _wp_room:
		_wp_room = room
		_wp_index = 0
		_wp_best = INF
		_wp_since = 0
		_wp_deaths = p.deaths
	var list: Array = WAYPOINTS.get(room, [])
	if _wp_index >= list.size():
		return
	var target: Vector2 = list[_wp_index]
	var d := p.global_position.distance_to(target)
	if d < 48.0:
		_wp_index += 1
		_wp_best = INF
		_wp_since = 0
		_wp_deaths = p.deaths
		return
	if d < _wp_best - 16.0:
		_wp_best = d
		_wp_since = 0
		_wp_deaths = p.deaths
		return
	_wp_since += 1
	if (_wp_since > STUCK_FRAMES or p.deaths - _wp_deaths >= 3) and not p.is_dead():
		_skips.append({"frame": _frame, "t": _frame / 60.0, "room": room,
			"from": [p.global_position.x, p.global_position.y], "to": [target.x, target.y],
			"why": "stuck 25 s" if _wp_since > STUCK_FRAMES else "3 deaths"})
		p.global_position = target
		p.velocity = Vector2.ZERO
		_wp_index += 1
		_wp_best = INF
		_wp_since = 0
		_wp_deaths = p.deaths


func _bot(p: Player) -> Dictionary:
	var target := _target()
	var dir := 1.0 if target.x >= p.global_position.x else -1.0
	var w := {"move_right": true} if dir > 0.0 else {"move_left": true}
	if p.is_dead():
		_stuck = 0
		return {}
	var x := p.global_position.x
	if _throw_cool > 0:
		_throw_cool -= 1
	# An enemy ahead at the hero's height.
	for e in get_nodes_in_group("enemies"):
		var n := e as Node2D
		if n == null or not n.is_visible_in_tree():
			continue
		var dx := (n.global_position.x - x) * dir
		var dy := absf(n.global_position.y - p.global_position.y)
		if dy < 40.0 and dx > 0.0 and dx < 48.0:
			w["slash"] = _frame % 20 < 4
		elif dy < 40.0 and dx > 0.0 and dx < 200.0 and _throw_cool == 0 and p.swords_held > 0:
			w["throw"] = true
			_throw_cool = 50
	if _back_left > 0:
		_back_left -= 1
		w = {"move_left": true} if dir > 0.0 else {"move_right": true}
		_last_x = x
		return w
	if _climb_left > 0:
		_climb_left -= 1
		w["climb_up"] = true
		_last_x = x
		return w
	if _jump_left > 0:
		_jump_left -= 1
		w["jump"] = true
	elif p.is_on_floor() and not p.test_move(p.global_transform.translated(Vector2(dir * 14.0, 0.0)), Vector2(0.0, 20.0)):
		# The floor ends just ahead: jump off the edge rather than walk off it.
		_jump_left = 14
		w["jump"] = true
	if absf(x - _last_x) < 0.3:
		_stuck += 1
	else:
		_stuck = 0
	_last_x = x
	if _stuck == 15 and _jump_left == 0:
		_jump_left = 14
	elif _stuck == 60:
		_climb_left = 180
	elif _stuck >= 240:
		_back_left = 60
		_stuck = 0
	return w


## Every visible, non-empty Label or Button, with the screen rect its text
## covers (measured with the font, not the control's box) and its alpha.
func _visible_text() -> Array:
	var out: Array = []
	_walk(root, out)
	return out


func _walk(node: Node, out: Array) -> void:
	if node is Label or node is Button:
		var c := node as Control
		var text: String = c.text
		if text.strip_edges() != "" and c.is_visible_in_tree():
			var alpha := c.get_global_transform_with_canvas().get_scale().x
			alpha = _alpha(c)
			var font := c.get_theme_font("font")
			var size := c.get_theme_font_size("font_size")
			var ts := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size) if font else Vector2.ZERO
			var sc := c.get_global_transform_with_canvas().get_scale()
			# Design pixels: the canvas is 640x360, the window twice that.
			out.append({"text": text, "alpha": alpha, "size": size,
				"w": ts.x * sc.x, "h": ts.y * sc.y, "kind": c.get_class(),
				"layer": _layer(c), "path": str(c.get_path()).get_slice("/", 2)})
	for child in node.get_children():
		_walk(child, out)


func _alpha(c: CanvasItem) -> float:
	var a := 1.0
	var n: Node = c
	while n != null:
		if n is CanvasItem:
			a *= (n as CanvasItem).modulate.a * (n as CanvasItem).self_modulate.a if n == c else (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a


func _layer(c: Node) -> int:
	var n := c.get_parent()
	while n != null:
		if n is CanvasLayer:
			return (n as CanvasLayer).layer
		n = n.get_parent()
	return 0
