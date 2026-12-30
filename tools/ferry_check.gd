## Can the hero ride every ferry, through a hit stop, and come out whole?
## (Matt's Dec 30 crash: a catch's hit stop while riding the cave's ferry over
## lava put a NaN into the hero's velocity and the game never recovered;
## `HitStop` explains why.)
##
## Loads each room that has a ferry as the real current scene, stands the hero
## on every ferry in it and rides one whole trip there and back, with a hit
## stop kicked twice on the way. Fails if the hero's position or velocity is
## ever not finite, if he falls off a ferry he was standing still on, or if a
## stop never lets go.
##
## `tools/dev.sh ferries [filter]` runs it, a filter keeping rooms whose path
## contains it. Run it with a fixed frame rate so each frame is one step:
## dev.sh passes `--fixed-fps 60`. Exits 1 on any failure.
extends SceneTree

const HAZARDS: HazardConfig = preload("res://config/hazards.tres")
const SWORD: SwordConfig = preload("res://config/sword.tres")
## How far above the slab the hero is dropped, so he lands on it.
const DROP: float = 30.0
## Frames to settle on the slab before the ride is judged.
const SETTLE: int = 20
## The most the hero may lag or lead the slab under him, in pixels.
const SLIP: float = 12.0
const LOAD_SECONDS: float = 15.0

var _rooms: Array[String] = []
var _room := -1
var _ferries: Array[MovingPlatform] = []
var _ferry := -1
var _player: Player
var _frame := 0
var _ride_frames := 0
var _offset := Vector2.ZERO
var _since := 0
var _failures := 0
var _rides := 0
var _failed_this := false
var _kicks := 0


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
		_ferries.clear()
		for node in scene.get_children():
			if node is MovingPlatform:
				_ferries.append(node)
		if _ferries.is_empty() or _player == null:
			_next_room()
			return false
		# The ride is what is checked, not a fight: a bat that comes down on
		# the hero mid-crossing is the room working, not the ferry failing.
		for node in scene.get_children():
			if node is Enemy:
				node.queue_free()
		_next_ferry()
		return false
	_step_ride()
	return false


func _step_ride() -> void:
	var ferry := _ferries[_ferry]
	var v := _player.velocity
	var p := _player.global_position
	if not (is_finite(v.x) and is_finite(v.y) and is_finite(p.x) and is_finite(p.y)):
		_fail("ferry %d: the hero went non-finite (v=%s p=%s) on frame %d" % [_ferry, v, p, _frame])
		_next_ferry()
		return
	if bool(_player.get("_dead")):
		# Still dying from before the drop: wait it out, then drop again.
		_frame = 0
		return
	_frame += 1
	if _frame == 1:
		_player.global_position = ferry.global_position + Vector2(0.0, -DROP)
		_player.velocity = Vector2.ZERO
		return
	if _frame == SETTLE:
		_offset = _player.global_position - ferry.global_position
		if not _player.is_on_floor():
			_fail("ferry %d: the hero never landed on it (hero %s, slab %s)" % [_ferry, _player.global_position, ferry.global_position])
			_next_ferry()
		return
	if _frame < SETTLE:
		return
	var at := _frame - SETTLE
	# Two stops: one leaving the dock, one mid-crossing, so both a docked and
	# a moving slab are under the hero when the clock all but stops.
	if (_kicks == 0 and at >= _ride_frames / 8) or (_kicks == 1 and at >= _ride_frames * 5 / 8):
		_kicks += 1
		HitStop.kick(_player, SWORD.hit_stop_catch)
	if HitStop.stopped():
		# Real time, not frames: a stop is let go by a real-time timer.
		_frame -= 1
		if Time.get_ticks_msec() - _since > LOAD_SECONDS * 1000.0:
			_fail("ferry %d: a hit stop never let go" % _ferry)
			Engine.time_scale = 1.0
			_next_ferry()
		return
	_since = Time.get_ticks_msec()
	var slip := (_player.global_position - ferry.global_position) - _offset
	if slip.length() > SLIP:
		_fail("ferry %d: the hero slid %s off where he stood, %d frames in" % [_ferry, slip.round(), at])
		_next_ferry()
		return
	if at >= _ride_frames:
		_rides += 1
		_next_ferry()


func _next_ferry() -> void:
	_ferry += 1
	_frame = 0
	_since = Time.get_ticks_msec()
	if _ferry >= _ferries.size():
		if not _failed_this:
			print("ok    %s: %d ferr%s ridden" % [_rooms[_room], _ferries.size(), "y" if _ferries.size() == 1 else "ies"])
		_next_room()
		return
	var ferry := _ferries[_ferry]
	var travel: Vector2 = ferry.get("_travel")
	var crossing := PlatformFerry.travel_seconds(travel.length(), HAZARDS.platform_travel_speed)
	_ride_frames = int(ceilf(PlatformFerry.period(crossing, HAZARDS.platform_wait_time) * 60.0))
	_kicks = 0
	ferry.reset(0.0)


func _next_room() -> void:
	_room += 1
	_player = null
	_ferry = -1
	_frame = 0
	_failed_this = false
	_since = Time.get_ticks_msec()
	if _room >= _rooms.size():
		print("ferries: %d ridden, %d failed" % [_rides, _failures])
		quit(1 if _failures > 0 else 0)
		return
	change_scene_to_file(_rooms[_room])


func _fail(why: String) -> void:
	_failures += 1
	_failed_this = true
	printerr("FAIL  %s: %s" % [_rooms[_room], why])
