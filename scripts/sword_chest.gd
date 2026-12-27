## A chest, standing where a level put it. It gives nothing now (Matt,
## 2026-12-27): swords are never lost, so there is nothing to top up, and a
## chest that did nothing with a fourth sword about read as broken. What each
## chest should hold instead is Matt's to pick; until then it is scenery, and
## the level files keep every `C` where it was.
##
## The art still shows gold hilts standing out of it, which promised swords
## (`ART_DIRECTION.md`). It changes with whatever the chests come to hold.
## Art: `assets/art/act1/props/sword_chest.png`.
class_name SwordChest
extends Node2D

const ART: Texture2D = preload("res://assets/art/act1/props/sword_chest.png")


func _draw() -> void:
	draw_texture(ART, Vector2(-ART.get_width() * 0.5, -ART.get_height()))
