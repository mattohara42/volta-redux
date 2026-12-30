## Does every ladder and vine take you anywhere across its drawn width?
## (Matt, Dec 30: Up on a forest vine did not catch at first.)
##
## Loads each room as the real current scene and stands the hero at the foot
## of each ladder, at its left edge, its middle and its right edge, as drawn
## (`Bench.LADDER_WIDTH`), then holds Up. Fails where he does not climb.
##
## `tools/dev.sh climbs [filter]` runs it. Exits 1 on any failure.
extends SceneTree

const LOAD_SECONDS: float = 15.0
## How far inside the drawn edge the edge test stands, in px.
const INSET: float = 1.0
const SETTLE: int = 4
const HOLD: int = 8

var _rooms: Array[String] = []
var _room := -1
var _frame := 0
var _since := 0
var _failures := 0
var _player: Player
var _ladders: Array[Area2D] = []
var _case := 0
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
	if _player == null:
		_frame += 1
		if _frame < 3:
			return false
		_player = get_first_node_in_group("player") as Player
		_ladders.clear()
		for node in get_nodes_in_group("ladders"):
			if node is Area2D and scene.is_ancestor_of(node):
				_ladders.append(node)
		# A climb is what is checked, not a fight.
		for node in get_nodes_in_group("enemies"):
			node.queue_free()
		if _player == null or _ladders.is_empty():
			_next_room()
			return false
		_case = -1
		_next_case()
		return false
	_frame += 1
	if bool(_player.get("_dead")):
		_frame = 0
		return false
	if _frame == 1:
		_place()
	elif _frame == SETTLE:
		Input.action_press("climb_up")
	elif _frame == SETTLE + HOLD:
		Input.action_release("climb_up")
		_checked += 1
		if not _player.climbing:
			var ladder := _ladders[_case / 3]
			_fail("the ladder at %s does not take him %s" % [ladder.global_position.round(), ["at its left edge", "in its middle", "at its right edge"][_case % 3]])
		_next_case()
	return false


func _place() -> void:
	var ladder := _ladders[_case / 3]
	var box := (ladder.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	var half := box.size.x * 0.5 - INSET
	var dx: float = [-half, 0.0, half][_case % 3]
	var foot := ladder.global_position.y + box.size.y * 0.5
	_player.climbing = false
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(ladder.global_position.x + dx, foot - _player.world.hero_height * 0.5 - 1.0)


func _next_case() -> void:
	_case += 1
	_frame = 0
	if _case >= _ladders.size() * 3:
		print("ok    %s: %d ladders" % [_rooms[_room], _ladders.size()])
		_next_room()


func _next_room() -> void:
	_room += 1
	_player = null
	_frame = 0
	_since = Time.get_ticks_msec()
	if _room >= _rooms.size():
		print("climbs: %d checked, %d failed" % [_checked, _failures])
		quit(1 if _failures > 0 else 0)
		return
	change_scene_to_file(_rooms[_room])


func _fail(why: String) -> void:
	_failures += 1
	printerr("FAIL  %s: %s" % [_rooms[_room], why])
