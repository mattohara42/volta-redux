## A live coal: his ward takes one more touch, for good (`DeathConfig.
## ward_most` is the cap). What an out-of-the-way path leads to (Matt,
## 2026-12-22: "a long pathway up top, that is out of the way, should always
## lead to something useful"). `ActState` remembers which have been taken, so a
## death keeps them and a level never gives the same one twice.
class_name LiveCoal
extends Area2D

const SIZE := Vector2(16.0, 24.0)
const CUP := Vector2(12.0, 5.0)
const CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")

## Which coal this is, for `ActState`.
var key := ""
var _flicker := 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	shape.position = Vector2(0.0, -SIZE.y * 0.5)
	add_child(shape)
	# The player alone, layer 3, as `SwordChest` watches.
	collision_layer = 0
	collision_mask = 4
	monitorable = false
	body_entered.connect(_on_body_entered)
	var light := LightGlow.make(CONFIG.light_torch_radius * 0.5, Palette.FIRE_CORE, CONFIG.light_torch_strength, CONFIG.light_torch_flicker)
	light.position += Vector2(0.0, -CUP.y - 6.0)
	add_child(light)
	add_child(Embers.rising(Vector2(0.0, -CUP.y - 8.0), 3.0))


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player != null:
		player.take_coal(key)
		Burst.emit(get_parent(), global_position + Vector2(0.0, -SIZE.y * 0.5), Burst.Kind.KINDLE)
		Sfx.play(self, Sfx.CONFIG.gem)
		queue_free()


func _process(delta: float) -> void:
	_flicker = fmod(_flicker + delta, TAU)
	queue_redraw()


## The flame the HUD counts, standing in a gold cup: gold is what you take.
func _draw() -> void:
	draw_rect(Rect2(-CUP.x * 0.5, -CUP.y, CUP.x, 2.0), Palette.GOLD_FACE)
	draw_rect(Rect2(-CUP.x * 0.5 + 2.0, -CUP.y + 2.0, CUP.x - 4.0, 2.0), Palette.GOLD_SHADE)
	draw_rect(Rect2(-CUP.x * 0.5 + 1.0, -1.0, CUP.x - 2.0, 1.0), Palette.GOLD_FACE)
	Flame.draw(self, Vector2(0.0, -CUP.y), 5.0, 14.0, _flicker)
