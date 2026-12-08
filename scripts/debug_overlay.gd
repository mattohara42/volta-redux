## The instrument panel for M0. Every number on it is one you are about to make
## a decision with, and it exists because "that felt like it cleared the tier"
## and "that cleared the tier" are different claims.
extends CanvasLayer

const LEGEND: PackedStringArray = [
	"A/D move   Space jump   J throw   hold J recall   K slash   W/S ladders",
	"Tab preset   [ ] hero size   R respawn   F1 hide   F2 bench",
]

## The Phase 1 instruments, in order. These are benches and not game rooms: the
## real ones in Phase 3 are sequenced by act state in an autoload, and no room
## ever names another (CLAUDE.md).
const BENCHES: PackedStringArray = [
	"res://scenes/rooms/room_m0.tscn",
	"res://scenes/rooms/room_m1.tscn",
	"res://scenes/rooms/room_m2.tscn",
	"res://scenes/rooms/room_m2_gap.tscn",
	"res://scenes/rooms/room_m2_switch.tscn",
	"res://scenes/rooms/room_m3.tscn",
	"res://scenes/rooms/room_m3_spikes.tscn",
	"res://scenes/rooms/room_m3_falling.tscn",
	"res://scenes/rooms/room_m3_moving.tscn",
	"res://scenes/rooms/room_m3_geysers.tscn",
	"res://scenes/rooms/room_m4_enemies.tscn",
	"res://scenes/rooms/room_m4_plate.tscn",
	"res://scenes/rooms/room_m4_dormant.tscn",
	"res://scenes/rooms/room_m4_dragon.tscn",
	"res://scenes/rooms/room_m5_wall.tscn",
	"res://scenes/rooms/room_m7_sheet.tscn",
	"res://scenes/rooms/room_m9_atmosphere.tscn",
	"res://scenes/rooms/room_m12_circuit.tscn",
	"res://scenes/rooms/bench_n1.tscn",
	"res://scenes/rooms/bench_n1_found.tscn",
	"res://scenes/rooms/bench_n1_combos.tscn",
	"res://scenes/rooms/s1_slice.tscn",
	"res://scenes/rooms/act1_forest.tscn",
	"res://scenes/rooms/act1_wall.tscn",
	"res://scenes/rooms/act1_wall_old.tscn",
	"res://scenes/rooms/act2_mouth.tscn",
	"res://scenes/rooms/act2_geysers.tscn",
	"res://scenes/rooms/act2_causeway.tscn",
	"res://scenes/rooms/act2_tide.tscn",
	"res://scenes/rooms/act2_mine.tscn",
	"res://scenes/rooms/act2_lair.tscn",
	"res://scenes/rooms/act3_hall.tscn",
	"res://scenes/rooms/act3_insulator.tscn",
	"res://scenes/rooms/act3_floor.tscn",
	"res://scenes/rooms/act3_series.tscn",
]

## The game rooms set this, so a playthrough starts on the room and not on
## the instruments. F1 still brings the panel up there.
@export var starts_hidden := false

## Whether the panel shows, once F1 has been pressed this session. Static, so it
## survives the scene change at every exit: each room makes its own overlay, and
## a panel hidden in one room should not come back in the next.
static var _shown_by_choice: Variant = null

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = $Panel/Margin/Label

## The room's name, shown whenever the panel is not, so a bench that starts
## with the panel hidden still says which bench it is. Not in an act's rooms,
## where it sat over the title and the game: F1's panel names the room there.
var _room_tag: Label
var _in_an_act := false
var _player: Player
var _world: WorldConfig
var _death: DeathConfig


func _ready() -> void:
	var found := get_tree().get_first_node_in_group("player")
	_player = found as Player
	if _player != null:
		_world = _player.world
		_death = _player.death_config
	var style := StyleBoxFlat.new()
	# STONE_DEEP over BACKDROP, because a panel the colour of the room it sits on
	# is not a panel. Found by looking at a screenshot, not by a test.
	style.bg_color = Color(Palette.STONE_DEEP, 0.92)
	style.border_color = Color(Palette.STONE_MID, 0.9)
	style.set_border_width_all(1)
	style.set_content_margin_all(4.0)
	_panel.add_theme_stylebox_override("panel", style)
	_label.add_theme_color_override("font_color", Palette.FIRE_HOT)
	_label.add_theme_font_size_override("font_size", 7)
	_panel.visible = (not starts_hidden) if _shown_by_choice == null else _shown_by_choice
	var act_state := get_node_or_null("/root/ActState")
	# The room this overlay was saved into, which is set before the tree has
	# made it the current scene.
	var scene := owner if owner != null else get_tree().current_scene
	if act_state != null and scene != null:
		_in_an_act = act_state.act_of(scene.scene_file_path) != null
	_room_tag = Label.new()
	_room_tag.position = Vector2(4.0, 2.0)
	_room_tag.add_theme_color_override("font_color", Palette.FIRE_HOT)
	_room_tag.add_theme_font_size_override("font_size", 7)
	add_child(_room_tag)


## Which room this is and where it sits in the F2 cycle, because several
## benches look alike and the scene name was nowhere on screen.
func _room_here() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	var here := scene.scene_file_path
	var index := BENCHES.find(here)
	var place := "not in the F2 cycle" if index < 0 else "%d of %d in the F2 cycle" % [
		index + 1, BENCHES.size()
	]
	return "%s   %s" % [here.get_file().get_basename(), place]


func _cycle_bench() -> void:
	var here := get_tree().current_scene.scene_file_path
	var index := BENCHES.find(here)
	get_tree().change_scene_to_file(BENCHES[(index + 1) % BENCHES.size()])


## What the platforms are doing. Their whole content is a clock, so there is
## nothing to look at that says which slab is about to let go, or how long a
## ferry has been sitting at the dock you are running for.
func _platforms_in_play() -> String:
	var platforms := get_tree().get_nodes_in_group("platforms")
	if platforms.is_empty():
		return "no platforms here"
	var counts := {}
	for node in platforms:
		var platform := node as Platform
		if platform == null:
			continue
		var label := platform.status()
		counts[label] = int(counts.get(label, 0)) + 1
	var parts: PackedStringArray = []
	for label in counts:
		parts.append("%d %s" % [counts[label], label])
	return ", ".join(parts)


## What the geysers are doing. Same reason as the platforms: the whole content
## of one is a clock, and a vent about to go and a vent that has just gone quiet
## are the same picture. The one difference is that this clock is also the room's
## way up, so "dormant" is the answer to "why can I not get out of here".
func _geysers_in_play() -> String:
	var geysers := get_tree().get_nodes_in_group("geysers")
	if geysers.is_empty():
		return "no geysers here"
	var counts := {}
	for node in geysers:
		var geyser := node as Geyser
		if geyser == null:
			continue
		var label := geyser.status()
		counts[label] = int(counts.get(label, 0)) + 1
	var parts: PackedStringArray = []
	for label in counts:
		parts.append("%d %s" % [counts[label], label])
	return ", ".join(parts)


## What every sword on screen is doing, which is the whole instrument for M1.
func _swords_in_play() -> String:
	var states: PackedStringArray = []
	for node in get_tree().get_nodes_in_group("swords"):
		var sword := node as Sword
		if sword != null:
			states.append(SwordFlight.state_name(sword.state))
	if states.is_empty():
		return "none in play"
	return ", ".join(states)


## How many braziers are lit, out of how many the room has. The checkpoint
## position on its own cannot tell you whether the one you just ran past took.
func _braziers_lit() -> String:
	var braziers := get_tree().get_nodes_in_group("braziers")
	if braziers.is_empty():
		return "no braziers here"
	var lit := 0
	for node in braziers:
		var brazier := node as Brazier
		if brazier != null and brazier.is_lit:
			lit += 1
	return "%d of %d braziers lit" % [lit, braziers.size()]


func _state_of(player: Player) -> String:
	if player.is_dead():
		return DeathClock.phase_name(player.death_phase())
	if player.climbing:
		return "climbing"
	return "on floor" if player.is_on_floor() else "airborne"


func _process(_delta: float) -> void:
	# F1 and F2 are bench tools: a release build neither shows the panel nor
	# drops a player into the bench cycle (`BACKLOG.md`).
	if not OS.is_debug_build():
		_panel.visible = false
		_room_tag.visible = false
		return
	if Input.is_action_just_pressed("debug_next_bench"):
		_cycle_bench()
		return
	if Input.is_action_just_pressed("debug_toggle_overlay"):
		_panel.visible = not _panel.visible
		_shown_by_choice = _panel.visible
	_room_tag.visible = not _panel.visible and not _in_an_act
	if _room_tag.visible:
		_room_tag.text = _room_here()
	if _player == null or not _panel.visible:
		return

	var config := _player.config
	var gravity := Motion.gravity_for(config.jump_height, config.time_to_apex)
	var takeoff := Motion.jump_speed_for(
		config.jump_height, config.time_to_apex, get_physics_process_delta_time()
	)
	var cleared := "clears a tier" if _player.peak_height >= _world.tier_height else "short of a tier"

	_label.text = "\n".join([
		"room        %s" % _room_here(),
		"preset      %s   (jump %.0f px in %.2f s)" % [
			config.preset_name, config.jump_height, config.time_to_apex
		],
		"rules       %s   (F3 swaps)" % (_player.sword_rules.rules_name if _player.sword_rules != null else "none"),
		"derived     gravity %.0f px/s^2   takeoff %.0f px/s" % [gravity, takeoff],
		"hero        %.0f x %.0f px   tier %.0f px" % [
			_world.hero_width, _world.hero_height, _world.tier_height
		],
		"velocity    %6.0f, %6.0f   %s" % [
			_player.velocity.x, _player.velocity.y,
			_state_of(_player)
		],
		"last jump   %.0f px apex   %s" % [_player.peak_height, cleared],
		"swords      %d held   %s" % [_player.swords_held, _swords_in_play()],
		"platforms   %s" % _platforms_in_play(),
		"geysers     %s" % _geysers_in_play(),
		"checkpoint  %.0f, %.0f   %s" % [
			_player.spawn_point.x, _player.spawn_point.y, _braziers_lit()
		],
		"deaths      %d   last loop %s   budget %.2f s" % [
			_player.deaths,
			"none yet" if _player.deaths == 0 else "%.3f s" % _player.last_downtime,
			DeathClock.downtime(_death.death_hold, _death.respawn_freeze),
		],
		"fps         %d" % Engine.get_frames_per_second(),
		"",
	] + Array(LEGEND))
