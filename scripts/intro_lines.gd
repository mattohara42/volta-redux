## The story's opening, told while you play (Matt's seed, 2026-12-27:
## "Lothar, coming down from the hills when he hears Volta is back... an intro
## with some splash screens and something about a magical sword and a
## destiny"). A few short lines, one at a time, each appearing as the hero
## passes a spot in the first room's course and fading on its own.
##
## Not a cutscene (`SPEC.md`, *Non-goals*): nothing waits, nothing takes the
## controls, and the room is live under every line, the way the opening card
## is. A player who runs straight past the spots sees each line as he passes;
## one who never moves sees only the title.
##
## Shown by `ActState` on a new game, over the first room only. The lines and
## the spots are the act's (`ActConfig.intro_lines`, `intro_at_x`): an empty
## list shows nothing.
class_name IntroLines
extends CanvasLayer

## Over the room and the HUD, under the opening card, so the title wins.
const LAYER := 89
## Where the line sits: under where the opening card's title sat.
const TOP := 72.0

var _lines: PackedStringArray
var _at_x: PackedFloat32Array
var _size := 20
var _hold := 3.0
var _fade := 1.0
var _next := 0
var _label: Label
var _clock := -1.0
var _room_path := ""
var _seen_room := false


static func make(act: ActConfig) -> IntroLines:
	var intro := IntroLines.new()
	intro.layer = LAYER
	intro._lines = act.intro_lines
	intro._at_x = act.intro_at_x
	intro._size = act.card_font_size
	intro._hold = act.intro_hold_seconds
	intro._fade = act.intro_fade_seconds
	intro._room_path = act.rooms[0] if act.rooms.size() > 0 else ""
	return intro


func _ready() -> void:
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_label.offset_top = TOP
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Lettering.apply(_label, _size, Palette.FIRE_HOT)
	_label.modulate.a = 0.0
	add_child(_label)


func _process(delta: float) -> void:
	# The story belongs to the first room only. A new game may still be on
	# its way there; once it has been and gone, so has the story.
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != _room_path:
		if _seen_room:
			queue_free()
		return
	_seen_room = true
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if _clock < 0.0:
		# The title first: a line waits until the opening card has gone.
		for node in get_tree().root.get_children():
			if node is OpeningCard:
				return
		if _next >= mini(_lines.size(), _at_x.size()):
			queue_free()
			return
		if hero != null and hero.global_position.x >= _at_x[_next]:
			_label.text = _lines[_next]
			_next += 1
			_clock = 0.0
		return
	_clock += delta
	_label.modulate.a = IntroLines.alpha(_clock, _hold, _fade)
	if _clock >= _hold + _fade:
		_clock = -1.0


## How visible a line is `t` seconds after it appears: a quick rise, a hold,
## a fade, gone at `hold + fade`.
static func alpha(t: float, hold: float, fade: float) -> float:
	var rise := minf(0.25, hold * 0.5)
	if t < rise:
		return t / rise
	if t < hold:
		return 1.0
	return clampf(1.0 - (t - hold) / maxf(fade, 0.01), 0.0, 1.0)
