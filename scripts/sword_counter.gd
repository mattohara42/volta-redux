## The sword counter: the one piece of HUD the game has, with the ward's flames
## beside it and Act 4's gems above. `SPEC.md` makes the count the difficulty
## dial, and a dial you cannot see is not one.
##
## It stands over the hero's head, not in a corner (`GAMEPLAY.md` rule 9, Matt,
## 2026-12-27): your eyes are on him already, so the count is read without
## looking away. `HudLayout` says where each piece sits.
##
## A small upright sword per sword you own, drawn pixel by pixel in the
## sword's own gold so it reads as the thing it counts. A sword in hand is
## solid; one that is out (flying, embedded, on the floor) is a dim silhouette,
## because it can still come back and the player needs to know that without
## looking for it.
##
## It shows only when something changes (Matt, 2026-12-27: always on was too
## distracting): a throw, a catch, a recall, the ward or a gem. Then it stays
## a moment and fades (`SwordConfig.counter_show_seconds`). A broken ward's
## cold wick is the exception and stays lit, because the next touch kills.
##
## It stays on the HUD's own canvas layer and follows him there, so the room's
## darkness and a storm never cover it. Reads the player it belongs to and the
## "swords" group each frame, and only redraws when the tally changes; moving
## with him needs no redraw. Sizes are design pixels, not tuning.
class_name SwordCounter
extends Node2D

var _player: Player
var _icons: Array[bool] = []
var _gems := 0
var _ward := 0
var _ward_full := 0
## The hand's count last frame, so a sword coming home can be seen arriving.
var _held_before := -1
## Seconds left of the newest sword's jump (`SwordConfig.counter_pulse_px`).
var _pulse_left := 0.0
## Real seconds since the tally last changed. Starts at zero so the counter
## shows as a room begins, then fades like any other change.
var _since_change := 0.0
## The ward's flames, drawn on their own node so they can stay lit while the
## swords fade: `self_modulate` fades this node's own drawing only.
var _flames := Node2D.new()


func _ready() -> void:
	_player = _find_player()
	add_child(_flames)
	_flames.draw.connect(_draw_flames)


func _find_player() -> Player:
	var node := get_parent()
	while node != null:
		if node is Player:
			return node
		node = node.get_parent()
	return null


func _process(delta: float) -> void:
	if _player == null:
		return
	# Real seconds, not game seconds: a catch's hit-stop holds game time near
	# zero, and the jump that marks the catch should not wait it out.
	var real := delta / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / 60.0
	if _held_before >= 0 and _player.swords_held > _held_before:
		_pulse_left = _player.sword_config.counter_pulse_seconds
		queue_redraw()
	_held_before = _player.swords_held
	if _pulse_left > 0.0:
		_pulse_left = maxf(_pulse_left - real, 0.0)
		if _pulse_left <= 0.0:
			queue_redraw()
	var icons := SwordTally.icons(_player.swords_held, _player.swords_out(), _player.swords_owned)
	if icons != _icons or _player.gems_held != _gems or _player.ward != _ward or _player.ward_full() != _ward_full:
		_icons = icons
		_gems = _player.gems_held
		_ward = _player.ward
		_ward_full = _player.ward_full()
		_since_change = 0.0
		queue_redraw()
		_flames.queue_redraw()
	else:
		_since_change += real
	var shown := HudLayout.shown(
		_since_change, _player.sword_config.counter_show_seconds, _player.sword_config.counter_fade_seconds
	)
	self_modulate.a = shown
	_flames.modulate.a = 1.0 if _ward < _ward_full else shown
	var head := _player.get_canvas_transform() * _player.head_top()
	position = HudLayout.row_origin(head, _icons.size(), _ward_full, _gems, get_viewport_rect().size)


func _draw() -> void:
	var count := _icons.size()
	# The newest sword in hand jumps when one comes home, in whole pixels.
	var newest := _player.swords_held - 1 if _player != null else -1
	var lift := roundf(_player.sword_config.counter_pulse_px) if _pulse_left > 0.0 and _player != null else 0.0
	for i in count:
		var up := lift if i == newest else 0.0
		_draw_icon(HudLayout.sword_at(i) - Vector2(0.0, up), _icons[i])
	# Act 4's gems, above the row, only once there are any.
	var width := HudLayout.row_width(count, _ward_full)
	for i in _gems:
		Gem.draw_gem(self, HudLayout.gem_centre(i, _gems, width), HudLayout.GEM_SIZE)


## The ward's flames, after the swords (`WardRules`), on `_flames`.
func _draw_flames() -> void:
	for i in _ward_full:
		_draw_flame(HudLayout.flame_at(i, _icons.size()), i < _ward)


## A small flame while the ward will take a hit, and its cold wick once spent.
func _draw_flame(at: Vector2, burning: bool) -> void:
	var parts: Array[Rect2] = [Rect2(2, 0, 1, 2), Rect2(1, 2, 3, 2), Rect2(0, 4, 5, 2), Rect2(1, 6, 3, 1)]
	for part in parts:
		_flames.draw_rect(Rect2(at + part.position - Vector2.ONE, part.size + Vector2(2, 2)), Palette.STONE_DEEP)
	for part in parts:
		_flames.draw_rect(Rect2(at + part.position, part.size), Palette.FIRE_CORE if burning else Palette.STONE_LIT)
	if burning:
		_flames.draw_rect(Rect2(at + Vector2(2, 3), Vector2(1, 3)), Palette.FIRE_HOT)


## Point up: a 1 px tip, a 2 px blade, a crossguard wider on one side (the
## asymmetric hilt the sword already has), a grip and a pommel. Everything sits
## on a 1 px coloured-dark border so it reads over lava glow as well as stone.
func _draw_icon(at: Vector2, in_hand: bool) -> void:
	var parts: Array[Rect2] = [
		Rect2(2, 0, 1, 1),  # tip
		Rect2(1, 1, 2, 7),  # blade
		Rect2(0, 8, 5, 1),  # crossguard, longer to the left
		Rect2(1, 9, 2, 3),  # grip
		Rect2(1, 12, 2, 1),  # pommel
	]
	for part in parts:
		draw_rect(Rect2(at + part.position - Vector2.ONE, part.size + Vector2(2, 2)), Palette.STONE_DEEP)
	for i in parts.size():
		var part := parts[i]
		var rect := Rect2(at + part.position, part.size)
		if in_hand:
			draw_rect(rect, Palette.GOLD_FACE if i <= 1 else Palette.GOLD_SHADE)
		else:
			draw_rect(rect, Palette.STONE_LIT)
