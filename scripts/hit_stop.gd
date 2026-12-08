## The game held still for a few hundredths of a second, so a hit lands
## (`SwordConfig.hit_stop_kill`, `hit_stop_catch`). Approved by Matt with the
## slice, 2026-12-08.
##
## It stops game time by setting `Engine.time_scale` to zero and starts it
## again off a timer that ignores the time scale. Physics frames keep ticking
## with nothing moving, and `tools/capture.gd` waits those out rather than
## counting them, so a scenario's frame counts mean the same game time with
## or without a hit in it. A longer stop asked for during a shorter one wins;
## a shorter one does not cut a longer one short.
class_name HitStop
extends RefCounted

## When the current stop ends, in engine ticks (ms). Shared, because there is
## one game clock to stop.
static var _until_ms := 0
## The tree whose clock the timers run on, kept so a timer that fires early
## can set another for what is left.
static var _tree: SceneTree


static func kick(from: Node, seconds: float) -> void:
	if seconds <= 0.0 or from == null or not from.is_inside_tree():
		return
	var ends := Time.get_ticks_msec() + int(ceilf(seconds * 1000.0))
	if ends <= _until_ms:
		return
	_until_ms = ends
	_tree = from.get_tree()
	Engine.time_scale = 0.0
	_arm(seconds)


static func _arm(seconds: float) -> void:
	_tree.create_timer(seconds, true, false, true).timeout.connect(_release)


## A timer's first frame can carry time from before it was set, so under load
## it can fire early. Early, it sets another for the rest rather than leave
## the game stopped for good.
static func _release() -> void:
	var left := _until_ms - Time.get_ticks_msec()
	if left <= 1:
		Engine.time_scale = 1.0
	elif is_instance_valid(_tree):
		_arm(float(left) / 1000.0)
	else:
		Engine.time_scale = 1.0
