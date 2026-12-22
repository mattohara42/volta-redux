## A torch in an iron bracket on the outer wall. It changes nothing about play,
## which is why it is not a `Brazier`. Indoors it waits, smouldering, for a
## brazier's light to reach it or the hero to walk past, and lights the wall
## round itself when it catches (`Firelight`).
##
## The torch and bracket are generated art (`assets/art/act1/props/`). The flame
## is code, the way every fire in the game is (`CLAUDE.md`, atmosphere is code).
class_name WallTorch
extends Node2D

const ART: Texture2D = preload("res://assets/art/act1/props/wall_torch.png")
const CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")
## Where the pitch-soaked head is in the art, from the node, which sits at the
## middle of the sprite's bottom edge. Read off the delivery, so it moves if the
## art does.
const HEAD := Vector2(7.0, -30.0)
## The same, for a fire that is not a torch (`FireBasket`).
var head := HEAD
## How the flame looks. Purely visual, like `Brazier.FLAME_HEIGHT`.
var flame_height: float = 10.0
var flame_half_width: float = 4.0
var light_radius: float = CONFIG.light_torch_radius
var light_strength: float = CONFIG.light_torch_strength

## The hero lights one he passes within this box of its foot, px.
const TOUCH := Vector2(28.0, 56.0)
## What a torch waiting for fire gives off: enough to find it by.
const SMOULDER_RADIUS: float = 20.0
const SMOULDER_STRENGTH: float = 0.4

var is_lit := true
var _flicker := 0.0
var _smoulder: LightSource


func _ready() -> void:
	if is_lit:
		_burn()


## Waiting for fire. Called before it is added to the room, or after.
func put_out() -> void:
	is_lit = false
	for child in get_children():
		child.queue_free()
	_smoulder = LightSource.point(SMOULDER_RADIUS, Palette.FIRE_CORE, SMOULDER_STRENGTH)
	_smoulder.position = head
	add_child(_smoulder)
	var touch := Area2D.new()
	touch.collision_layer = 0
	touch.collision_mask = 4
	touch.monitorable = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = TOUCH
	shape.shape = box
	shape.position = Vector2(0.0, -TOUCH.y * 0.5)
	touch.add_child(shape)
	touch.body_entered.connect(_on_touched)
	add_child(touch)


func _on_touched(_body: Node2D) -> void:
	if not is_lit:
		catch_fire()
		Firelight.kindle(self, CONFIG.fire_reach_torch)


func catch_fire() -> void:
	if is_lit:
		return
	is_lit = true
	_smoulder.queue_free()
	Burst.emit(get_parent(), global_position + head, Burst.Kind.FLARE)
	Sfx.play(self, Sfx.CONFIG.brazier, true)
	_burn()


func _burn() -> void:
	var light := LightGlow.make(light_radius, Palette.FIRE_FALLOFF, light_strength, CONFIG.light_torch_flicker)
	light.position += head + Vector2(0.0, -flame_height * 0.4)
	add_child(light)
	add_child(Embers.rising(head + Vector2(0.0, -flame_height * 0.6), flame_half_width * 0.5, 0.5))


func _process(delta: float) -> void:
	_flicker = fmod(_flicker + delta, TAU)
	queue_redraw()


func _draw() -> void:
	draw_texture(ART, Vector2(-ART.get_width() * 0.5, -ART.get_height()))
	if not is_lit:
		draw_rect(Rect2(head - Vector2.ONE, Vector2(2.0, 2.0)), Palette.FIRE_CORE)
		return
	Flame.draw(self, head, flame_half_width, flame_height, _flicker)
