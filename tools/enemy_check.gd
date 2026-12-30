## Is every enemy in every room where you can see it and where it can move?
## (Matt, Dec 30: "an invisible enemy right before the first torch".)
##
## Loads each room as the real current scene and checks, for every enemy in
## it:
##   1. its killing box is not inside the room's solid ground or walls, so
##      nothing waits buried where you cannot see it or reach it; and
##   2. killed and brought back twice, asleep or awake, it still draws: its
##      sprite has an animation with frames. Before the fix in `Enemy.
##      _set_sprite_animating` a sleeper killed asleep came back drawing
##      nothing but a grey outline, and still killed on touch.
##
## `tools/dev.sh enemies [filter]` runs it, a filter keeping rooms whose path
## contains it. Exits 1 on any failure.
extends SceneTree

const WORLD_MASK := 1
## How far a box may touch a wall before it counts as inside one, in px: a
## scorpion stands on its floor and a sleeping bat hangs from its ceiling.
const TOUCH: float = 3.0
const LOAD_SECONDS: float = 15.0
## Frames each enemy gets between being killed and brought back.
const BEAT: int = 90

var _rooms: Array[String] = []
var _room := -1
var _frame := 0
var _since := 0
var _failures := 0
var _enemies: Array = []
var _checked := 0


func _init() -> void:
	var filter := ""
	for arg in OS.get_cmdline_user_args():
		filter = arg
	var act_state: Script = load("res://scripts/act_state.gd")
	for act: ActConfig in act_state.ACTS:
		for room in act.rooms:
			if filter.is_empty() or room.contains(filter):
				_rooms.append(room)
	_next_room()


func _physics_process(_delta: float) -> bool:
	if _room >= _rooms.size():
		return true
	var scene := current_scene
	if scene == null or scene.scene_file_path != _rooms[_room]:
		if Time.get_ticks_msec() - _since > LOAD_SECONDS * 1000.0:
			_fail("never loaded")
			_next_room()
		return false
	_frame += 1
	if _frame == 3:
		_enemies = []
		for node in get_nodes_in_group("enemies"):
			if node is Enemy and scene.is_ancestor_of(node):
				_enemies.append(node)
		_check_buried(scene)
		# Awake first, as the sleeper was when Matt passed it: a tree that has
		# run and then been switched off is the one that came back stopped.
		for node in _enemies:
			node.call("_set_sprite_animating", true)
		# Kill each one twice, bringing it back each time, the way a death
		# before the next brazier does. Far from the hero, so none wakes.
		var hero := get_first_node_in_group("player") as Node2D
		if hero != null:
			hero.process_mode = Node.PROCESS_MODE_DISABLED
	var cycle := (_frame - 3) / BEAT
	var step := (_frame - 3) % BEAT
	if _frame > 3 and step == 0 and cycle <= 4:
		for node in _enemies:
			if not is_instance_valid(node):
				continue
			var enemy := node as Enemy
			if cycle % 2 == 1:
				enemy.call("_fall")
			else:
				enemy.revive(0.0)
	if cycle == 5 and step == 0:
		# What a waking does to its sprite: the tree comes back on.
		for node in _enemies:
			if is_instance_valid(node):
				node.call("_set_sprite_animating", true)
	if cycle == 6 and step == BEAT - 1:
		_check_drawn()
		_next_room()
	return false


func _check_buried(scene: Node) -> void:
	var space := (scene as Node2D).get_world_2d().direct_space_state
	for enemy: Enemy in _enemies:
		var box: Vector2 = enemy.killing_box - Vector2(TOUCH, TOUCH) * 2.0
		if box.x <= 0.0 or box.y <= 0.0:
			continue
		var shape := RectangleShape2D.new()
		shape.size = box
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0.0, enemy.global_position)
		query.collision_mask = WORLD_MASK
		query.collide_with_areas = false
		if not space.intersect_shape(query, 1).is_empty():
			_fail("%s at %s is inside the ground or a wall" % [enemy.status(), enemy.global_position.round()])


func _check_drawn() -> void:
	for node in _enemies:
		if not is_instance_valid(node) or not (node as Enemy).revives:
			continue
		var enemy := node as Enemy
		_checked += 1
		var sprite := enemy.find_child("AnimatedSprite2D", true, false) as AnimatedSprite2D
		if sprite == null:
			continue
		var frames := sprite.sprite_frames
		if frames == null or not frames.has_animation(sprite.animation) or frames.get_frame_count(sprite.animation) == 0:
			_fail("%s at %s draws nothing after coming back (animation '%s')" % [enemy.status(), enemy.global_position.round(), sprite.animation])


func _next_room() -> void:
	if _room >= 0 and _room < _rooms.size():
		print("done  %s: %d enem%s" % [_rooms[_room], _enemies.size(), "y" if _enemies.size() == 1 else "ies"])
	_room += 1
	_frame = 0
	_enemies = []
	_since = Time.get_ticks_msec()
	if _room >= _rooms.size():
		print("enemies: %d checked, %d failed" % [_checked, _failures])
		quit(1 if _failures > 0 else 0)
		return
	change_scene_to_file(_rooms[_room])


func _fail(why: String) -> void:
	_failures += 1
	printerr("FAIL  %s: %s" % [_rooms[_room], why])
