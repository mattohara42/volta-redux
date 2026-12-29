## Colour and value pass (AUDITS.md, audit 6). Loads each Act 1 room as the
## real current scene, stands the hero at points along the route, lets the
## camera settle, and saves a screenshot with the screen rect of everything you
## can touch, from the room's own level data and live nodes.
##
##   xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 60 \
##       --script /abs/color_pass.gd -- --out=/abs/outdir
extends SceneTree

const SETTLE := 90
const ROOMS := {
	"res://scenes/rooms/act1_forest.tscn": [Vector2(120, 782), Vector2(1176, 782), Vector2(1528, 544), Vector2(2040, 672), Vector2(2268, 624), Vector2(3098, 192), Vector2(3748, 640), Vector2(4678, 672), Vector2(5152, 768)],
	"res://scenes/rooms/act1_wall.tscn": [Vector2(300, 686), Vector2(736, 596), Vector2(1660, 596), Vector2(2124, 608), Vector2(2326, 320), Vector2(2700, 320), Vector2(3232, 416), Vector2(3136, 608), Vector2(4700, 704), Vector2(5640, 704), Vector2(5880, 416), Vector2(6176, 640), Vector2(6500, 404), Vector2(7048, 416), Vector2(7700, 416), Vector2(7935, 704)],
}

var _out := ""
var _queue: Array = []
var _wait := 0
var _loaded := ""
var _index := 0
var _shots: Array = []
var _toggle: Array = []
var _toggle_i := -1
var _toggle_wait := 0
var _hidden: Array = []
var _shot_entry: Dictionary = {}
const CLASSES := ["Player", "Scorpion", "Bat", "GiantAnt", "Eyeball", "SwordSwitch", "Gate", "Sword",
	"Brazier", "Portal", "Platform", "SwordChest", "FallingPlatform", "FloorPlate", "Enemy", "Skeleton"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_out)
	for room in ROOMS:
		for p in ROOMS[room]:
			_queue.append([room, p])


func _process(_delta: float) -> bool:
	if _index >= _queue.size():
		var f := FileAccess.open(_out + "/color_pass.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(_shots))
		f.close()
		quit(0)
		return true
	var room: String = _queue[_index][0]
	var at: Vector2 = _queue[_index][1]
	if _loaded != room:
		_loaded = room
		change_scene_to_file(room)
		_wait = 0
		return false
	if _toggle_i >= 0:
		return _step_toggle(room)
	var player := get_first_node_in_group("player") as Player
	if current_scene == null or player == null:
		return false
	_wait += 1
	if _wait == 2:
		player.global_position = at
		player.velocity = Vector2.ZERO
	# Hold the hero still at the point while the camera catches up.
	if _wait == SETTLE - 3:
		paused = true
	if _wait < SETTLE:
		player.global_position = Vector2(at.x, player.global_position.y) if _wait > 20 else at
		return false
	var name := "%s_%d_%d.png" % [room.get_file().get_basename(), int(at.x), int(at.y)]
	root.get_texture().get_image().save_png(_out + "/" + name)
	var xf := root.get_final_transform() * root.get_canvas_transform()
	var items: Array = []
	var gr := current_scene as GridRoom
	if gr != null and gr.level != null:
		var lv := gr.level
		var sets := {"ground_face": lv.ground_faces, "wall_face": lv.wall_faces, "castle_face": lv.castle_faces,
			"wood": lv.wood, "spikes": lv.spikes, "falling": lv.falling, "ladder": lv.ladders, "lava": lv.lava,
			"ground": lv.ground, "wall": lv.walls, "castle": lv.castle}
		for k in sets:
			for r: Rect2 in sets[k]:
				items.append({"kind": k, "rect": _screen(xf, r)})
		for b in lv.braziers:
			items.append({"kind": "brazier", "rect": _screen(xf, Rect2(b - Vector2(8, 24), Vector2(16, 24)))})
		for c in lv.chests:
			items.append({"kind": "chest", "rect": _screen(xf, Rect2(c - Vector2(12, 16), Vector2(24, 16)))})
		for t in lv.things:
			items.append({"kind": t.kind, "rect": _screen(xf, t.rect)})
	for e in get_nodes_in_group("enemies"):
		var n := e as Node2D
		if n != null and n.is_visible_in_tree():
			items.append({"kind": "enemy:" + n.get_class() + ":" + str(n.name), "rect": _screen(xf, Rect2(n.global_position - Vector2(16, 32), Vector2(32, 32))), "live": true})
	items.append({"kind": "hero", "rect": _screen(xf, Rect2(player.global_position - Vector2(12, 40), Vector2(24, 40))), "live": true})
	_shot_entry = {"room": room.get_file(), "at": [at.x, at.y], "file": name, "items": items, "nodes": []}
	# Then each touchable node on screen, its sprites hidden, the room frozen,
	# so the difference between the two shots is exactly the thing and the
	# hidden shot is exactly what is behind it.
	paused = true
	_toggle = []
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	_collect(current_scene, xf, view)
	_toggle_i = 0
	_toggle_wait = 0
	return false


func _collect(node: Node, xf: Transform2D, view: Rect2) -> void:
	var sc := node.get_script() as Script
	if sc != null and CLASSES.has(sc.get_global_name()) and node is Node2D and (node as Node2D).is_visible_in_tree():
		var p := xf * (node as Node2D).global_position
		if view.grow(-8).has_point(p):
			_toggle.append(node)
	for c in node.get_children():
		_collect(c, xf, view)


func _step_toggle(room: String) -> bool:
	if _toggle_i >= _toggle.size():
		paused = false
		_shots.append(_shot_entry)
		_toggle_i = -1
		_index += 1
		if _index < _queue.size() and _queue[_index][0] == room:
			_wait = 1
		return false
	var node: Node2D = _toggle[_toggle_i]
	if _toggle_wait == 0:
		_hidden = []
		for c in node.find_children("*", "", true, false):
			if c is Sprite2D or c is AnimatedSprite2D:
				_hidden.append(c)
		if _hidden.is_empty():
			_hidden.append(node)
		for h in _hidden:
			(h as CanvasItem).visible = false
	_toggle_wait += 1
	if _toggle_wait < 3:
		return false
	var xf := root.get_final_transform() * root.get_canvas_transform()
	var file := "%s_n%d.png" % [_shot_entry.file.get_basename(), _toggle_i]
	root.get_texture().get_image().save_png(_out + "/" + file)
	for h in _hidden:
		(h as CanvasItem).visible = true
	var p := xf * node.global_position
	_shot_entry.nodes.append({"class": (node.get_script() as Script).get_global_name(), "name": str(node.name),
		"hidden_file": file, "centre": [p.x, p.y], "hid": "sprites" if _hidden[0] != node else "node"})
	_toggle_i += 1
	_toggle_wait = 0
	return false


func _screen(xf: Transform2D, r: Rect2) -> Array:
	var a := xf * r.position
	var b := xf * r.end
	return [a.x, a.y, b.x, b.y]
