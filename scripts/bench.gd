## Shared plumbing for the Phase 1 grey benches, and for the real rooms.
##
## The benches are instruments, not rooms. The real rooms in Phase 3 extend this
## too (`Act1Wall` is one): their geometry is `Rect2` constants a test
## can measure against `Motion.jump_reach`, drawn with `TileArt`, rather than a
## Godot TileMap. Rooms are written and checked in code, without the editor,
## and a rectangle a test can read beats tile data it cannot. Revisit if a room
## ever needs painting by hand.
class_name Bench
extends Node2D

@export var world: WorldConfig
## Only the benches that place a spike bed wire this. Lava needs no shape
## tuning, so most rooms leave it null and never ask for it.
@export var hazards: HazardConfig
## Only the benches that place an enemy wire this.
@export var enemies: EnemyConfig
## Dressed as this act though in none of them: a test level measuring what a
## real one costs (`tools/frame_time.gd`). Rooms in an act leave it empty.
@export var dress_as: ActConfig

const ATMOSPHERE: AtmosphereConfig = preload("res://config/atmosphere.tres")
const DEATH: DeathConfig = preload("res://config/death.tres")

const ROOM_HEIGHT: float = 360.0
const FLOOR_TOP: float = 320.0
const SLAB: float = 24.0
const LADDER_WIDTH: float = 16.0
## A ladder overshoots the ledge it serves, so you climb above the surface and
## step onto it rather than stopping level with it and falling off.
const LADDER_OVERSHOOT: float = 28.0
## How much of a spike tooth is drawn as its lit point. Purely how it looks, so
## it stays here rather than in `config/hazards.tres` with the numbers that
## decide whether it kills you.
const TIP_FRACTION: float = 0.6

var _solids: Array[Rect2] = []
var _ladders: Array[Rect2] = []
var _woods: Array[Rect2] = []
var _spike_beds: Array[Rect2] = []
## How tall this room is. One screen unless a room says otherwise: a level
## five floors tall (`GridRoom`) sets it from its map before building.
var room_height := ROOM_HEIGHT
## What `WalkBack` needs to know about the room, recorded as it is built.
var _walk := WalkBack.Layout.new()


## A notification rather than `_ready`, because every room overrides `_ready`
## and not all of them call up to this one: Godot sends a notification to every
## script in the chain regardless. Deferred, so the field is added after the
## room has built everything it is going to light.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		_dress_the_room.call_deferred()
		_listen_for_respawns.call_deferred()


## The room puts its own timed mechanisms back when the hero respawns, rather
## than the hero reaching in to do it (`BACKLOG.md`'s old smell). Only those it
## built, and only near where the hero came back (`RespawnRules`).
func _listen_for_respawns() -> void:
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Player
		if player != null and is_ancestor_of(player) and not player.respawned.is_connected(_on_hero_respawned):
			player.respawned.connect(_on_hero_respawned)


func _on_hero_respawned(at: Vector2, frozen_for: float) -> void:
	var reach := DEATH.reset_reach
	for node in get_tree().get_nodes_in_group("mechanisms"):
		var mechanism := node as Node2D
		if mechanism != null and is_ancestor_of(mechanism) and RespawnRules.within_reach(at, mechanism.global_position, reach):
			mechanism.call("reset", frozen_for)
	# What you killed since this brazier comes back; what you killed before it
	# is gone for good (`RespawnRules.revives`).
	var hero := get_tree().get_first_node_in_group("player")
	var lit_now := int(hero.get("checkpoints_lit")) if hero != null else 0
	for node in get_tree().get_nodes_in_group("fallen_enemies"):
		var enemy := node as Enemy
		if enemy == null or not is_ancestor_of(enemy):
			continue
		if RespawnRules.revives(enemy.fell_at_checkpoint, lit_now):
			enemy.revive(frozen_for)
		else:
			enemy.queue_free()


## A room that belongs to an act gets that act's far layers (`Backdrop`) and
## its dark (`LightField`). A bench belongs to none and stays as it was drawn,
## lit evenly, because it is an instrument.
func _dress_the_room() -> void:
	var act_state := get_node_or_null("/root/ActState")
	if act_state == null or scene_file_path.is_empty():
		return
	var act: ActConfig = act_state.act_of(scene_file_path)
	if act == null:
		act = dress_as
	if act == null:
		return
	# The room arrives out of the dark rather than cutting in.
	Dissolve.reveal(self, ATMOSPHERE.room_reveal_seconds)
	add_child(Nudge.new())
	if act.backdrop != Backdrop.Style.NONE:
		var backdrop := Backdrop.new()
		backdrop.setup(act.backdrop as Backdrop.Style, hash(scene_file_path), room_height)
		add_child(backdrop)
	if act.storm != Storm.Kind.NONE:
		var storm := Storm.new()
		add_child(storm)
		storm.setup(act.storm as Storm.Kind, TileArt.painted_windows(_room_width(), _art(act), room_height), hash(scene_file_path))
		# First among the room's children, so its glow on the painting draws
		# over the room's own drawing (the painting) and under everything the
		# room built on top of it.
		move_child(storm, 0)
		var roofs := indoors(true)
		if roofs != null:
			storm.shelter(roofs, indoors_size())
	if act.ambient_light != Color.WHITE:
		var field := LightField.new()
		field.setup(act.ambient_light, act.ceiling_dim, room_height)
		add_child(field)
		var inside := indoors(false)
		if inside != null:
			field.darken_indoors(inside, indoors_size(), _art(act).indoor_light)
			var fires := firelight()
			if fires != null:
				field.keep_dark(fires.map, _art(act).unlit_light)
		var path := route()
		if path != null:
			field.lift_route(path, ATMOSPHERE.route_floor)
			_lift_touchables()
		# Dust in the air, only seen where something lights it. Ash in the
		# caverns, where the air is hot.
		var ash := act.backdrop == Backdrop.Style.CAVERN
		add_child(Motes.make(Palette.FIRE_FALLOFF if ash else Palette.STONE_LIT))
		# Wherever the painting behind the room is lit, the room is too.
		for point in TileArt.painted_lights(_room_width(), _art(act), room_height):
			var window := LightSource.point(ATMOSPHERE.light_window_radius, Palette.FIRE_CORE, ATMOSPHERE.light_window_strength, ATMOSPHERE.light_window_flicker)
			window.position = point
			add_child(window)


## Where this room is under a roof, one texel a cell, white inside
## (`GridRoom`), or null for a room that cannot say. With `stone`, solid stone
## counts too.
func indoors(_stone: bool) -> ImageTexture:
	return null


## What keeps this room's insides dark until a fire is lit (`GridRoom`), or
## null for a room that is as lit as it will ever be.
func firelight() -> Firelight:
	return null


## Where this room's route runs, one texel a cell over `indoors_size`: its
## ladders and the lips of its floors (`GridRoom`), or null for a room that
## cannot say.
func route() -> ImageTexture:
	return null


## Over the dark, whatever this room's touchables need to read (`GridRoom`).
func _lift_touchables() -> void:
	pass


## The art px `indoors` covers.
func indoors_size() -> Vector2:
	return Vector2(_room_width(), room_height)


## The art this room is drawn in: its act's, unless the room has its own.
## The painting's lights come from here, so a room never borrows the windows
## of a painting it does not show.
func _art(act: ActConfig) -> ActTiles:
	return act.tiles


func _add_solid(rect: Rect2) -> StaticBody2D:
	_solids.append(rect)
	_walk.solids.append(rect)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.position = rect.get_center()
	body.add_child(shape)
	add_child(body)
	return body


## Solid like anything else, and in the "wood" group so a sword can tell. Wood
## is not its own physics layer: it is ordinary geometry that happens to bite,
## and a layer would mean every room declaring it solid twice.
func _add_wood(rect: Rect2, drawn := true) -> void:
	_add_solid(rect).add_to_group("wood")
	_walk.embeddable.append(rect)
	# Drawn as wood rather than stone, so it comes back out of the stone list.
	_solids.remove_at(_solids.size() - 1)
	# `drawn` is false for wood that paints itself, like a switch, which would
	# otherwise get plank grain drawn underneath it.
	if drawn:
		_woods.append(rect)


## Lava. Not solid: you fall into it and it kills you, which is the whole of
## SPEC.md's hazard design and the reason `Hazard` has no other behaviour. How it
## looks is `LavaSurface`'s, over the same rectangle.
func _add_lava(rect: Rect2) -> Hazard:
	var hazard := Hazard.new()
	hazard.configure(rect.size)
	hazard.cause = DeathMessages.Cause.LAVA
	_walk.deadly.append(rect)
	hazard.position = rect.get_center()
	add_child(hazard)
	var surface := LavaSurface.new()
	surface.setup(rect)
	add_child(surface)
	return hazard


## A bed of spikes standing on the surface at `surface_y`, `count` teeth wide,
## with its left-hand tooth starting at `x`.
##
## A room gives it a surface and a number of teeth rather than a rectangle,
## because the rectangle is made of `config/hazards.tres` and a room that
## carried its own pixel height would go stale the moment M14 retunes the teeth.
##
## What is drawn and what kills are not the same rectangle here, which is the
## one thing about spikes worth being careful with. See `Spikes.lethal_box`.
func _add_spikes(surface_y: float, x: float, count: int) -> Hazard:
	if hazards == null:
		# A bench copied without the resource would place an invisible box that
		# kills, which is a worse bug than having no spikes at all.
		push_error("bench: a spike bed needs config/hazards.tres wired into the scene")
		return null
	var bed := Spikes.bed_on(
		surface_y, x, count, hazards.spike_tooth_pitch, hazards.spike_tooth_height
	)
	_spike_beds.append(bed)
	var lethal := Spikes.lethal_box(bed, hazards.spike_tooth_pitch, hazards.spike_grace)
	var hazard := Hazard.new()
	hazard.configure(lethal.size)
	hazard.cause = DeathMessages.Cause.SPIKES
	_walk.deadly.append(lethal)
	hazard.position = lethal.get_center()
	add_child(hazard)
	return hazard


## A platform that lets go once you stand on it, with its top face at
## `rect.position.y`. It falls until it is out of the room and then comes back.
##
## The room owns where it is and how far it has to fall, because both are facts
## about the room: `FallingPlatform` knows what it does and not where it is.
func _add_falling_platform(rect: Rect2) -> FallingPlatform:
	if hazards == null:
		# A bench copied without the resource would place a slab with no clock
		# in it, which reads as ordinary floor and is a worse bug than no
		# platform at all.
		push_error("bench: a falling platform needs config/hazards.tres wired into the scene")
		return null
	_walk.solids.append(rect)
	_walk.slabs.append(rect)
	var platform := FallingPlatform.new()
	# Far enough to be below the room, plus its own depth so nothing is left
	# poking up into the gap it used to fill.
	platform.configure(rect.size, room_height - rect.position.y + rect.size.y, hazards)
	platform.position = rect.get_center()
	add_child(platform)
	return platform


## A ferry: a platform that crosses `travel` and comes back, on a clock that
## started before the player did and has no trigger on it at all. `rect` is
## where it sits at the near end of that trip, with its top face at
## `rect.position.y`.
##
## The room owns where it goes and how far, for the same reason it owns a
## falling platform's drop: both are facts about the moat, and `MovingPlatform`
## knows what it does rather than where it is.
func _add_moving_platform(rect: Rect2, travel: Vector2) -> MovingPlatform:
	if hazards == null:
		# A bench copied without the resource would place a slab with no clock
		# in it, which reads as ordinary floor over a moat nobody can cross.
		push_error("bench: a moving platform needs config/hazards.tres wired into the scene")
		return null
	_walk.ferries.append(rect)
	_walk.ferry_travel.append(travel)
	var platform := MovingPlatform.new()
	platform.configure(rect.size, travel, hazards)
	platform.position = rect.get_center()
	add_child(platform)
	return platform


## A geyser filling the shaft `column`. Its bottom face is the surface the jet
## comes out of and its top face is as high as the jet can carry anything.
##
## The room owns both, for the same reason it owns a ferry's span and a falling
## slab's drop: how far a mechanism moves you is a fact about the place it was
## put, and `Geyser` knows what it does rather than where it is.
func _add_geyser(column: Rect2) -> Geyser:
	if hazards == null:
		# A bench copied without the resource would place a shaft with no clock in
		# it, which is a way up that never comes and a room nobody can finish.
		push_error("bench: a geyser needs config/hazards.tres wired into the scene")
		return null
	_walk.geysers.append(column)
	var geyser := Geyser.new()
	geyser.configure(column.size, hazards)
	geyser.position = column.get_center()
	add_child(geyser)
	# Behind the hero, like a brazier and for the same reason. A jet is the one
	# mechanism in M3 that the hero is inside rather than on top of, and
	# ART_DIRECTION.md makes silhouette a rule rather than a taste: drawn over the
	# capsule, a column hides the thing the player is steering.
	move_child(geyser, 0)
	return geyser


## A bat, tumbling a Lissajous path inside a box centred on `rect`. `rect`'s
## size is the killing box and `half_extents` is how far it is allowed to roam
## either side of that centre, which is a fact about the room the way a
## ferry's span is.
func _add_bat(rect: Rect2, half_extents: Vector2) -> Bat:
	if enemies == null:
		# A bench copied without the resource would place a bat with no path,
		# which stands still, which is not a bat.
		push_error("bench: a bat needs config/enemies.tres wired into the scene")
		return null
	var bat := Bat.new()
	bat.place(rect.size, half_extents, enemies)
	bat.position = rect.get_center()
	add_child(bat)
	return bat


## A scorpion, walking from `rect`'s centre out to `range` and back. `rect`'s
## size is its killing box, and the room owns `range` for the same reason it
## owns a ferry's span: how far a patrol goes is a fact about the floor it is
## walking, not about what a scorpion does.
func _add_scorpion(rect: Rect2, range: float) -> Scorpion:
	if enemies == null:
		push_error("bench: a scorpion needs config/enemies.tres wired into the scene")
		return null
	var scorpion := Scorpion.new()
	scorpion.place(rect.size, range, enemies)
	scorpion.position = rect.get_center()
	add_child(scorpion)
	return scorpion


## A giant ant, walking the inside of `track` forever. `size` is its killing
## box; `track` is the loop itself, already pulled in from the walls by
## however far the ant's own body sits off them, the same way a spike bed's
## lethal box is inset from the drawn teeth.
func _add_ant(size: Vector2, track: Rect2) -> GiantAnt:
	if enemies == null:
		push_error("bench: an ant needs config/enemies.tres wired into the scene")
		return null
	var ant := GiantAnt.new()
	ant.place(size, track, enemies)
	add_child(ant)
	return ant


## A giant ant walking an open floor, `range` px out to the right of `home`
## and back.
func _add_floor_ant(size: Vector2, home: Vector2, range: float) -> GiantAnt:
	if enemies == null:
		push_error("bench: an ant needs config/enemies.tres wired into the scene")
		return null
	var ant := GiantAnt.new()
	ant.place_on_floor(size, home, range, enemies)
	add_child(ant)
	return ant


## A floating eyeball, starting at `rect`'s centre and drifting to stay level
## with the hero for as long as it is inside `roam`. `rect`'s size is its
## killing box.
func _add_eyeball(rect: Rect2, roam: Rect2) -> Eyeball:
	if enemies == null:
		push_error("bench: an eyeball needs config/enemies.tres wired into the scene")
		return null
	var eyeball := Eyeball.new()
	eyeball.place(rect.size, roam, enemies)
	eyeball.position = rect.get_center()
	add_child(eyeball)
	return eyeball


## A dragon, its body at `rect`, breathing into `breath_size` centred
## `breath_offset` from its own centre. All three are the room's to decide,
## the way a ferry's span and a geyser's shaft are: what the dragon does is
## `Dragon`'s, where it does it to is the arena's.
func _add_dragon(rect: Rect2, breath_offset: Vector2, breath_size: Vector2) -> Dragon:
	if enemies == null:
		push_error("bench: a dragon needs config/enemies.tres wired into the scene")
		return null
	var dragon := Dragon.new()
	dragon.place(rect.size, breath_offset, breath_size, enemies)
	dragon.position = rect.get_center()
	add_child(dragon)
	return dragon


## A pair of portal doors (`Portal`). `first` opens first. Walk-back counts
## the pair as a way both ways, since each door takes you to the other.
func _add_portal(first: Rect2, second: Rect2) -> Portal:
	if hazards == null:
		push_error("bench: a portal needs config/hazards.tres wired into the scene")
		return null
	var portal := Portal.new()
	portal.pair = get_children().filter(func(n: Node) -> bool: return n is Portal).size()
	portal.configure(first, second, hazards)
	add_child(portal)
	# Behind the hero: a doorway is something you stand in front of.
	move_child(portal, 0)
	_walk.portals.append(PortalCycle.foot_of(first))
	_walk.portals.append(PortalCycle.foot_of(second))
	return portal


## A brazier standing on the floor at `base`, which is a point on a surface and
## not a rectangle: a brazier has no extent you can collide with, only a place
## it stands and a zone that notices you went past.
func _add_brazier(base: Vector2) -> Brazier:
	var brazier := Brazier.new()
	brazier.configure()
	brazier.position = base
	add_child(brazier)
	# Behind the hero. A room's own `_draw` runs before any child, so the only
	# thing child order decides is which mechanism paints over which, and a
	# brazier bowl is at chest height: left last in the list it hides the hero
	# standing at the checkpoint it just put them at.
	move_child(brazier, 0)
	return brazier


## A switch, sized to `rect`, with its detection area grown past the block so a
## sword resting against its face registers. It is wood, so a throw bites it.
func _add_switch(rect: Rect2) -> SwordSwitch:
	_add_wood(rect, false)
	var switch := SwordSwitch.new()
	switch.configure(rect.size)
	switch.position = rect.get_center()
	add_child(switch)
	return switch


## A floor plate, sized to `rect` and sitting flush with the floor at
## `rect.position.y`. Not wood and not a hazard: whatever solid it sits on is
## the room's own floor, drawn underneath it same as any other patch of
## ground.
func _add_plate(rect: Rect2) -> FloorPlate:
	var plate := FloorPlate.new()
	plate.configure(rect.size)
	plate.position = rect.get_center()
	add_child(plate)
	return plate


## A gate. Solid until something opens it, and it is the room that decides what.
func _add_gate(rect: Rect2) -> Gate:
	var gate := Gate.new()
	gate.configure(rect.size)
	gate.position = rect.get_center()
	add_child(gate)
	return gate


## The room's circuit (`SPEC.md` → *Conduct*). One per room that has current.
func _add_network() -> CircuitNetwork:
	var network := CircuitNetwork.new()
	add_child(network)
	return network


## A piece of metal in `network`. A source is live always. `art` tiles it.
func _add_conductor(
	network: CircuitNetwork, rect: Rect2, source: bool = false, art: Texture2D = null
) -> Conductor:
	_walk.solids.append(rect)
	_walk.embeddable.append(rect)
	var piece := Conductor.new()
	piece.configure(rect, source)
	piece.art = art
	add_child(piece)
	network.add(piece)
	return piece


## A live field that kills the hero and destroys any sword crossing it
## (`Barrier`). A source unless a room wires it into a circuit.
func _add_barrier(rect: Rect2, source: bool = true) -> Barrier:
	_walk.deadly.append(rect)
	var barrier := Barrier.new()
	barrier.configure(rect, source)
	add_child(barrier)
	return barrier


## One of Act 4's gems, lying on `base`.
func _add_gem(base: Vector2) -> Gem:
	var gem := Gem.new()
	gem.position = base
	add_child(gem)
	return gem


## A pedestal that takes a gem and joins `a` to `b` in `network` (`GemHolder`).
## Solid, so it is something you walk up to, and short enough to jump.
func _add_gem_holder(network: CircuitNetwork, rect: Rect2, a: Conductor, b: Conductor) -> GemHolder:
	_add_solid(rect)
	var holder := GemHolder.new()
	add_child(holder)
	holder.configure(rect, network, a, b)
	return holder


## A switch that needs current, in `network`, wired to nothing yet.
func _add_current_switch(network: CircuitNetwork, rect: Rect2) -> CurrentSwitch:
	var switch := CurrentSwitch.new()
	switch.configure(rect)
	add_child(switch)
	network.add(switch)
	return switch


## Where the room ends: the hero walking into `rect` is handed to `ActState`.
## Drawn as the act's doorway, standing on the floor under `rect`, unless
## `with_door` is false for an exit something else already shows.
func _add_exit(rect: Rect2, with_door := true) -> RoomExit:
	_walk.exit = rect
	var exit := RoomExit.new()
	exit.configure(rect.size)
	exit.position = rect.get_center()
	var act_state := get_node_or_null("/root/ActState")
	if with_door and act_state != null and not scene_file_path.is_empty():
		var act: ActConfig = act_state.act_of(scene_file_path)
		if act != null:
			exit.art = act.exit_art
	exit.drawn = with_door
	add_child(exit)
	# Behind the hero, who walks into it, like a brazier.
	move_child(exit, 0)
	return exit


## A chest of swords standing on the floor at `base`.
func _add_chest(base: Vector2) -> SwordChest:
	var chest := SwordChest.new()
	chest.position = base
	add_child(chest)
	move_child(chest, 0)
	return chest


## How many swords this room hands you, for a room whose puzzle depends on the
## count. Call it from `_ready`: the player is a child, so it is already up.
func _hand_out_swords(count: int) -> void:
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Player
		if player != null:
			player.set_swords_at_spawn(count)


## `top` is the surface the ladder serves; it is drawn reaching above that.
func _add_ladder(x: float, top: float, bottom: float) -> void:
	var rect := Rect2(x, top - LADDER_OVERSHOOT, LADDER_WIDTH, bottom - top + LADDER_OVERSHOOT)
	_ladders.append(rect)
	_walk.ladders.append(rect)
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	area.position = rect.get_center()
	# Layer 2 is ladders and nothing else, so the player's probe can watch for
	# them without hearing about the world geometry.
	area.collision_layer = 2
	area.collision_mask = 0
	area.add_to_group("ladders")
	area.add_child(shape)
	add_child(area)


## The room as `WalkBack` reads it: everything recorded while it was built,
## the hero's feet where it starts them, and its exit if it has one yet.
func walk_back_layout() -> WalkBack.Layout:
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Player
		if player != null:
			_walk.start = player.global_position + Vector2(0.0, world.hero_height * 0.5)
	return _walk


## Walls and a ceiling, so nothing leaves the instrument.
func _add_enclosure(width: float) -> void:
	_add_solid(Rect2(-SLAB, 0.0, SLAB, room_height))
	_add_solid(Rect2(width, 0.0, SLAB, room_height))
	_add_solid(Rect2(-SLAB, -SLAB, width + SLAB * 2.0, SLAB))


## How wide the room is, read off the camera bounds it set (`_frame_camera`),
## for what is laid across the whole room after it is built.
func _room_width() -> float:
	for node in get_tree().get_nodes_in_group("player"):
		for child in node.get_children():
			var camera := child as Camera2D
			if camera != null and camera.limit_right < 1000000:
				return float(camera.limit_right)
	return get_viewport_rect().size.x


## The room owns the camera bounds, not the player. A player scene carrying one
## room's width cannot be dropped into a room of another size, which is exactly
## what happened when the M1 bench inherited the M0 bench's 1600.
func _frame_camera(width: float) -> void:
	for node in get_tree().get_nodes_in_group("player"):
		for child in node.get_children():
			var camera := child as Camera2D
			if camera == null:
				continue
			camera.limit_left = 0
			camera.limit_top = 0
			camera.limit_right = int(width)
			camera.limit_bottom = int(room_height)


func _draw_bench(width: float) -> void:
	draw_rect(Rect2(0.0, 0.0, width, room_height), Palette.BACKDROP)
	for rect in _solids:
		draw_rect(rect, Palette.STONE_MID)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3.0)), Palette.STONE_LIT)
	for rect in _woods:
		draw_rect(rect, Palette.WOOD_DEEP)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3.0)), Palette.WOOD_FACE)
		# Grain, so wood reads as wood at 40 px and not as brown stone. Vertical
		# on a plank taller than it is wide, horizontal otherwise.
		var along_y := rect.size.y > rect.size.x
		var span := rect.size.x if along_y else rect.size.y
		var count := int(span / 9.0)
		for i in range(1, count):
			var t := float(i) / float(count)
			if along_y:
				var x := rect.position.x + rect.size.x * t
				draw_line(
					Vector2(x, rect.position.y), Vector2(x, rect.end.y),
					Palette.WOOD_FACE, 1.0
				)
			else:
				var y := rect.position.y + rect.size.y * t
				draw_line(
					Vector2(rect.position.x, y), Vector2(rect.end.x, y),
					Palette.WOOD_FACE, 1.0
				)
	_draw_spike_beds()
	for rect in _ladders:
		# Cold and matte, with gold rungs. ART_DIRECTION.md reserves warm and
		# saturated for things that kill you, and a ladder is the opposite of
		# that, so a warm ladder teaches the player to read the room backwards.
		draw_rect(rect, Palette.STONE_DEEP)
		var rungs := int(rect.size.y / 12.0)
		for i in rungs:
			var y := rect.position.y + 12.0 * float(i) + 6.0
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Palette.GOLD_FACE, 2.0)
	_draw_ruler()


## The teeth, tooth by tooth, with a lit point on each.
##
## ART_DIRECTION.md gives spikes a dark warm body and a bright tip, and the
## reason the tip is a separate polygon rather than a line is that the point is
## what the player is reading: a row of lit points says "do not land here" from
## across the room, and a uniformly coloured triangle does not.
func _draw_spike_beds() -> void:
	for bed in _spike_beds:
		for tooth in Spikes.teeth(bed, hazards.spike_tooth_pitch):
			draw_colored_polygon(tooth, Palette.SPIKE_IRON)
			var apex := tooth[1]
			draw_colored_polygon(
				PackedVector2Array([
					tooth[0].lerp(apex, TIP_FRACTION), apex, tooth[2].lerp(apex, TIP_FRACTION)
				]),
				Palette.SPIKE_TIP
			)


## A height scale against the left wall, because "did that clear a tier" should
## be answered by looking rather than by arithmetic.
func _draw_ruler() -> void:
	var font := ThemeDB.fallback_font
	var y := FLOOR_TOP
	while y > 0.0:
		var height_above_floor := FLOOR_TOP - y
		var is_tier := is_zero_approx(fmod(height_above_floor, world.tier_height))
		var length := 26.0 if is_tier else 10.0
		var colour: Color = Palette.STONE_LIT if is_tier else Palette.STONE_MID
		draw_line(Vector2(0.0, y), Vector2(length, y), colour, 1.0)
		if is_tier and height_above_floor > 0.0:
			draw_string(
				font, Vector2(length + 4.0, y + 4.0), "%d" % int(height_above_floor),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Palette.STONE_LIT
			)
		y -= world.tile_size
