## A great iron fire basket hanging in a hall, out of reach: the thing a hall
## has to look at once it is lit (Matt, 2026-12-22: "yes add something
## bigger"). It waits for a brazier's light to climb to it (`Firelight`).
##
## Drawn in code round the shared chain and flame. `position` is the ceiling.
class_name FireBasket
extends WallTorch

## How it looks: the chain's length, the basket's rim and foot, art px.
const DROP: float = 58.0
const RIM: float = 46.0
const FOOT: float = 26.0
const DEEP: float = 18.0


func _init() -> void:
	head = Vector2(0.0, DROP + 5.0)
	flame_half_width = 15.0
	flame_height = 34.0
	light_radius = CONFIG.light_basket_radius
	light_strength = CONFIG.light_basket_strength


func _draw() -> void:
	TileArt.draw_chain(self, 0.0, 0.0, DROP - 12.0, Palette.GROUND_SHADE[0])
	# Three stays from the ring to the rim.
	for side: float in [-1.0, 0.0, 1.0]:
		draw_line(Vector2(0.0, DROP - 13.0), Vector2(side * RIM * 0.5, DROP), Palette.STONE_DEEP, 2.0)
	if is_lit:
		Flame.draw(self, head + Vector2(-9.0, 2.0), flame_half_width * 0.5, flame_height * 0.6, _flicker + 1.3)
		Flame.draw(self, head + Vector2(9.0, 2.0), flame_half_width * 0.5, flame_height * 0.6, _flicker + 2.9)
		Flame.draw(self, head, flame_half_width, flame_height, _flicker)
	# The coals, seen between the bars, then the bars over them.
	var bowl := PackedVector2Array([
		Vector2(-RIM * 0.5, DROP + 2.0), Vector2(RIM * 0.5, DROP + 2.0),
		Vector2(FOOT * 0.5, DROP + DEEP), Vector2(-FOOT * 0.5, DROP + DEEP),
	])
	draw_colored_polygon(bowl, Palette.FIRE_FALLOFF if is_lit else Palette.BACKDROP)
	for i in 7:
		var t := float(i) / 6.0 - 0.5
		draw_line(Vector2(t * RIM, DROP), Vector2(t * FOOT, DROP + DEEP), Palette.STONE_DEEP, 2.0)
	draw_rect(Rect2(-RIM * 0.5 - 1.0, DROP, RIM + 2.0, 4.0), Palette.STONE_DEEP)
	draw_rect(Rect2(-RIM * 0.5 - 1.0, DROP, RIM + 2.0, 1.0), Palette.FIRE_CORE if is_lit else Palette.STONE_MID)
	draw_rect(Rect2(-FOOT * 0.5 - 1.0, DROP + DEEP - 1.0, FOOT + 2.0, 3.0), Palette.STONE_DEEP)
