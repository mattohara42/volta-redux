## A window in a castle's back wall, onto the storm: night sky and rain behind
## iron bars, cold light on the floor under it, and Volta's lightning when it
## strikes. Scenery, placed by the level's `[decor]` (`w`), and drawn in code
## like everything else that moves with the weather (`CLAUDE.md`).
##
## Every number is `config/storm.tres`, every colour `Palette`.
class_name StormWindow
extends Node2D

const CONFIG: StormConfig = preload("res://config/storm.tres")

var _pane := Rect2()
var _light: LightSource
var _clock := 0.0
var _drops: Array[Vector3] = []


## `foot` is the middle of its sill, in room coordinates.
static func at(foot: Vector2) -> StormWindow:
	var window := StormWindow.new()
	window.position = foot
	var size := CONFIG.window_size
	window._pane = Rect2(Vector2(-size.x * 0.5, -size.y), size)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(foot)
	for i in CONFIG.window_drops:
		window._drops.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.8, 1.2)))
	return window


func _ready() -> void:
	_light = LightSource.point(CONFIG.window_cold_radius, Palette.STEAM_CORE, CONFIG.window_cold_strength)
	_light.position = Vector2(0.0, -_pane.size.y * 0.4)
	add_child(_light)


func _process(delta: float) -> void:
	_clock += delta
	_light.strength = CONFIG.window_cold_strength + _sky() * CONFIG.window_light_strength
	queue_redraw()


## How bright the storm's sky is now, 0 to 1.
func _sky() -> float:
	var storm := get_tree().get_first_node_in_group("storms") as Storm
	return storm.sky_now() if storm != null else 0.0


func _draw() -> void:
	var glass := StormRules.arch(_pane)
	# Dressed stone round it, lit on its edge, then the night.
	draw_colored_polygon(StormRules.arch(_pane.grow_individual(4.0, 5.0, 4.0, 0.0)), Palette.STONE_DEEP)
	draw_colored_polygon(StormRules.arch(_pane.grow(1.0)), Palette.BACKDROP)
	var sky := Palette.STONE_MID.lerp(Palette.ARC_CORE, _sky() * CONFIG.sky_lift)
	draw_colored_polygon(glass, sky)
	var slant := tan(deg_to_rad(CONFIG.rain_slant))
	var length := CONFIG.rain_streak_length * 0.6
	for drop in _drops:
		var fall := fposmod(drop.y + _clock * drop.z * CONFIG.rain_speed * 0.5 / _pane.size.y, 1.0)
		var y := _pane.position.y + fall * _pane.size.y
		var reach := maxf(StormRules.arch_half_width(_pane, y) - 1.0, 0.0)
		var x := (fposmod(drop.x + fall * slant, 1.0) - 0.5) * _pane.size.x
		if absf(x) < reach and absf(x - slant * length) < reach and y - length > _pane.position.y:
			draw_line(Vector2(x - slant * length, y - length), Vector2(x, y), Palette.STEAM_BODY, 1.0)
	# Bars, then the sill standing proud and catching the light.
	draw_rect(Rect2(-1.0, _pane.position.y, 2.0, _pane.size.y), Palette.BACKDROP)
	for f: float in [0.45, 0.72]:
		draw_rect(Rect2(_pane.position.x, roundf(_pane.position.y + _pane.size.y * f), _pane.size.x, 1.0), Palette.BACKDROP)
	draw_rect(Rect2(_pane.position.x - 6.0, -1.0, _pane.size.x + 12.0, 4.0), Palette.STONE_MID)
	draw_rect(Rect2(_pane.position.x - 6.0, -1.0, _pane.size.x + 12.0, 1.0), Palette.STONE_LIT)
	draw_rect(Rect2(_pane.position.x - 6.0, 3.0, _pane.size.x + 12.0, 1.0), Palette.BACKDROP)
	# The cold light it throws, down and across to the floor.
	var drop_to := CONFIG.window_shaft_length
	draw_colored_polygon(PackedVector2Array([
		Vector2(_pane.position.x, 4.0), Vector2(_pane.end.x, 4.0),
		Vector2(_pane.end.x + drop_to * slant * 1.6, 4.0 + drop_to), Vector2(_pane.position.x + drop_to * slant * 0.6, 4.0 + drop_to),
	]), Color(Palette.STEAM_CORE, CONFIG.window_shaft_alpha))
