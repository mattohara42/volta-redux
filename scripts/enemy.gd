## What every one of the six SPEC.md enemies has in common: touching it kills
## you, and it can be killed back.
##
## Extends `Hazard` rather than composing one, because "touches the hero, hero
## dies" is exactly `Hazard`'s whole job and SPEC.md's kill list already has
## animals on it beside lava, water and spikes. `configure` reclaims the two
## fields that make an enemy different from a hazard that never moves: it has
## to sit on a physics layer a sword can stop against (`Hazard`'s own boxes are
## invisible to everything on purpose, so a thrown sword would sail through),
## and it has to be told when a sword arrived so it can decide, itself, whether
## that hit was a killing one.
##
## That decision is the one piece every species overrides. A bat, an ant and an
## eyeball die to any contact, so the base implementation says yes to all of
## them, and only `Scorpion` says anything else, per SPEC.md's "must be hit
## from behind or above". Nothing about the sword's own machine changes: see
## `Sword._on_area_entered`.
class_name Enemy
extends Hazard

## Lost, wherever it was. A room listens for this to leave something behind,
## like the gem Act 4's guard carries.
signal defeated(at: Vector2)

## Layer 6, "enemies". A sword watches it and nothing else does, the same
## arrangement lava and spikes have with layer 3: a box only the thing that
## needs to see it can see.
const ENEMY_LAYER: int = 1 << 5

## Every species stores the same resource under the same name, so it lives
## here once rather than five times: `place` sets it, `_step_dormancy` reads
## it, and a species reads it for whatever numbers its own patrol needs.
var _config: EnemyConfig

## True while decoration rather than an enemy: no patrol, no seeking, no
## killing on touch, until the hero comes within `_wake_range`. SPEC.md's
## six do not include this on their own; it is LEVELS.md's "is this
## decoration or is it alive" trick, built once here so any species can use
## it rather than once per costume.
var is_dormant := false
var _wake_range := 0.0
## Whether it still moves its wings or legs asleep. Off for what poses as a
## statue, on for a bat, which hangs in open air (`Bat`).
var _animates_asleep := false

## Whether this one comes back at a respawn when it was killed since the last
## brazier (`RespawnRules.revives`). Off for one whose death leaves something
## behind that a second death would leave again, like Act 4's guard's gem.
var revives := true

## How many braziers the hero had lit when this fell. Read by the room at a
## respawn to decide between bringing it back and letting it go.
var fell_at_checkpoint := 0

var _starts_dormant := false
var _fallen := false
## Seconds of warning left before a sleeper wakes (`GAMEPLAY.md`, rule 4).
var _waking := 0.0
## A sleeper that twitches now and then (`start_dormant` in a species), and
## where it is in its own clock.
var _twitches_asleep := false
var _twitch_clock := 0.0
var _twitch_left := 0.0
var _warn_light: LightSource = null
## True from a warned waking until the species has used it: a sleeper that
## has just warned does not warn a second time when it starts to hunt.
var _woke_warned := false

## The frame-animated sprite a species draws itself with (`ANIMATION.md`), set
## by `_attach_sprite`. Art faces right; `_face_sprite` mirrors it.
var _sprite: Node2D = null
var _sprite_tree: AnimationTree = null
## The state `_attach_sprite` started the tree in, started again by
## `_set_sprite_animating` when a tree comes back on stopped.
var _sprite_state: StringName = &""


func configure(size: Vector2) -> void:
	super.configure(size)
	cause = DeathMessages.Cause.BEAST
	add_to_group("enemies")
	collision_layer = ENEMY_LAYER
	# Others can find this one now: a hazard is invisible on purpose, and an
	# enemy has to be the opposite, or the sword that is supposed to stop
	# against it sails through.
	monitorable = true
	# Still watching the player (inherited from Hazard's mask=4) and now the
	# swords layer too, so both halves of "both die" have one place to start
	# from: whichever of the two shows up in this box first.
	collision_mask |= SWORD_LAYER
	area_entered.connect(_on_area_entered)


## Layer 4, matching `scenes/sword.tscn`'s `collision_layer`.
const SWORD_LAYER: int = 1 << 3
## The hit's weight, held and shaken by the sword's own numbers, since every
## kill in this game is a sword's (thrown, recalled or slashed).
const SWORD: SwordConfig = preload("res://config/sword.tres")
const LIGHT_CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")


func _on_area_entered(area: Area2D) -> void:
	if _fallen or not area.is_in_group("swords"):
		return
	if is_vulnerable_to(area):
		# Wherever the sword was: flying, stuck in something this walked
		# into, or lying where this crawled over it. The sword drops.
		var sword := area as Sword
		if sword != null:
			sword.killed()
		_defeat()


## Cut by the hero's slash (`Slash`), from the hand at `from`. The same
## question a thrown sword's hit asks, `is_vulnerable_to`, so armour that
## bounces a throw turns a cut, and the dragon, which only a recalling sword
## gets through, shrugs one off. A turned cut throws sparks so the player
## sees it landed and did nothing. Nothing is spent either way: the sword in
## the hand never leaves it.
func slashed(from: Node2D) -> void:
	if _fallen:
		return
	if is_vulnerable_to(from):
		_defeat()
	else:
		Burst.emit(get_parent(), from.global_position, Burst.Kind.SPARKS)


## What losing does. Every enemy but one simply goes: `SPEC.md`'s "both die".
## The dragon overrides this, because it is overpowered and chained rather than
## killed, and it is the same dragon you free in Act 4.
func _defeat() -> void:
	if _sprite != null:
		EnemyGhost.of(_sprite.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D, get_parent())
	Burst.emit(get_parent(), global_position, Burst.Kind.CHITIN)
	Sfx.play(self, Sfx.CONFIG.kill, true)
	Shake.kick(self, SWORD.shake_kill, SWORD.shake_kill_seconds)
	HitStop.kick(self, SWORD.hit_stop_kill)
	defeated.emit(global_position)
	_fall()


## Gone from the level, but kept, hidden and switched off, so the room can
## bring it back if the hero dies before the next brazier. Kept rather than
## rebuilt so whatever the room wired to it stays wired.
func _fall() -> void:
	if not revives:
		queue_free()
		return
	var hero := get_tree().get_first_node_in_group("player")
	fell_at_checkpoint = int(hero.get("checkpoints_lit")) if hero != null else 0
	_fallen = true
	visible = false
	remove_from_group("enemies")
	remove_from_group("mechanisms")
	add_to_group("fallen_enemies")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_physics_process(false)


## Back where the room first put it, asleep again if it started asleep, with
## its clock parked for the hero's freeze like any other mechanism.
func revive(frozen_for: float) -> void:
	_fallen = false
	visible = true
	remove_from_group("fallen_enemies")
	add_to_group("enemies")
	add_to_group("mechanisms")
	is_dormant = _starts_dormant
	_waking = 0.0
	_woke_warned = false
	_twitch_left = 0.0
	_set_sprite_animating(_animates_asleep or not is_dormant)
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	set_physics_process(true)
	call("reset", frozen_for)


## Dormant decoration does not kill on touch. `Hazard`'s own signal calls
## this; overridden rather than left alone so "asleep" means asleep, not
## merely still. A sword can still test it early: `_on_area_entered` above
## is untouched, so a suspicious player gets to be right about a statue.
func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player != null and not is_dormant:
		player.struck(cause, global_position)


## Still on top of him when his mercy runs out: that is another touch.
func touch_again(player: Player) -> void:
	if not _fallen and overlaps_body(player):
		_on_body_entered(player)


## True for every enemy but the scorpion. Takes the sword's node rather than
## just its position, because a species that cares about more than position
## (a sword's state, say) should be able to ask without a second signal.
func is_vulnerable_to(_sword: Node2D) -> bool:
	return true


## Opts an already-placed enemy into starting dormant. Called by whoever
## placed it, after `place`, because "does this one start asleep" is a room
## decision the way a patrol's range is, not a fact about the species.
func start_dormant() -> void:
	is_dormant = true
	_starts_dormant = true
	_wake_range = _config.dormant_wake_range


## Puts a sprite scene on this enemy and travels its `AnimationTree` to
## `state`. Called from a species' `_ready`, once. The sprite sits at this
## node's origin, which is the middle of the killing box, and each scene's
## own offset lands the creature's feet on the box's bottom edge.
func _attach_sprite(scene: PackedScene, state: String) -> void:
	_sprite = scene.instantiate()
	add_child(_sprite)
	_sprite_tree = _sprite.get_node("AnimationTree") as AnimationTree
	_sprite_state = state
	_sprite_tree["parameters/playback"].travel(state)
	RimLight.attach(_sprite.get_node_or_null("AnimatedSprite2D") as CanvasItem, self)
	# Its shape over the dark, so it reads in an unlit corner (`GAMEPLAY.md`,
	# rule 5).
	Echo.attach(_sprite.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D, LIGHT_CONFIG.echo_enemy)


## The art faces right, so a species that walks or looks left mirrors it.
func _face_sprite(facing: float) -> void:
	_sprite.scale.x = facing


## A dormant enemy is decoration, and decoration holds still: the sprite's
## animation stops until it wakes.
##
## Switching a tree back on can find its state machine stopped at Start, with
## nothing playing: a sleeper killed asleep and revived came back that way
## (Matt's "invisible enemy" before the forest's first torch, Dec 30). With
## nothing playing, the mixer puts the sprite's animation back to its empty
## default and it draws nothing, while its echo still shows a grey outline
## and its body still kills. So it starts its state again whenever it is
## stopped.
func _set_sprite_animating(on: bool) -> void:
	if _sprite_tree == null:
		return
	if _sprite_tree.active != on:
		_sprite_tree.active = on
	if on:
		var playback: AnimationNodeStateMachinePlayback = _sprite_tree["parameters/playback"]
		var at := playback.get_current_node()
		if not playback.is_playing() or at == &"" or at == &"Start" or at == &"End":
			playback.start(_sprite_state)


## The one thing every species calls first in its own `_physics_process`.
## Returns true while still dormant, which is a species' cue to do nothing
## else this frame: a sleeping scorpion does not patrol, a sleeping bat does
## not tumble. Waking has no tell beyond starting to move, which is the
## point: the surprise is that decoration moves at all.
func _step_dormancy(delta: float) -> bool:
	if not is_dormant:
		# Cheap, and it catches a tree that came back on stopped a frame
		# after it was switched on (`_set_sprite_animating`).
		_set_sprite_animating(true)
		return false
	if _waking > 0.0:
		_waking -= delta
		if _waking <= 0.0:
			_waking = 0.0
			_woke_warned = true
			is_dormant = false
			_set_sprite_animating(true)
			return false
		return true
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and global_position.distance_to(player.global_position) <= _wake_range:
		if _config != null and _config.warning_time > 0.0:
			# Committed: it wakes even if the hero backs off, so the warning
			# always means what it says.
			_waking = _config.warning_time
			_set_sprite_animating(true)
			_telegraph(_waking)
			return true
		is_dormant = false
		_set_sprite_animating(true)
		return false
	_set_sprite_animating(_animates_asleep or _twitch(delta))
	return true


## Whether a sleeping twitcher is mid-twitch this frame. Its clock starts from
## where it was put, so no two keep time.
func _twitch(delta: float) -> bool:
	if not _twitches_asleep or _config == null or _config.twitch_every <= 0.0:
		return false
	if _twitch_left > 0.0:
		_twitch_left = maxf(_twitch_left - delta, 0.0)
		if _twitch_left <= 0.0 and _sprite != null:
			_sprite.position.y = 0.0
		return _twitch_left > 0.0
	_twitch_clock += delta
	var spread := 0.1 * _config.twitch_every * sin(float(hash(Vector2i(global_position))))
	if _twitch_clock >= _config.twitch_every + spread:
		_twitch_clock = 0.0
		_twitch_left = _config.twitch_seconds
		if _sprite != null:
			_sprite.position.y = -1.0
		return true
	return false


## The warning before it comes (`GAMEPLAY.md`, rule 4): a rattle, a hot flash
## on its body twice over, and its own light so the flash shows in the dark.
## `seconds` is how long the warning holds.
func _telegraph(seconds: float) -> void:
	Sfx.play(self, Sfx.CONFIG.warn)
	if _sprite != null:
		_sprite.position.y = 0.0
		var flash := create_tween()
		var half := maxf(seconds, 0.05) * 0.25
		for i in 2:
			flash.tween_property(_sprite, "modulate", Color(Palette.FIRE_HOT * 2.2, 1.0), half)
			flash.tween_property(_sprite, "modulate", Color.WHITE, half)
	if _warn_light != null:
		_warn_light.queue_free()
	_warn_light = LightSource.point(_config.warning_light_radius, Palette.FIRE_CORE, _config.warning_light_strength)
	add_child(_warn_light)
	var light := _warn_light
	get_tree().create_timer(maxf(seconds, 0.05), false).timeout.connect(func() -> void:
		if is_instance_valid(light):
			light.queue_free()
	)


func status() -> String:
	return "enemy" + _status_suffix()


func _status_suffix() -> String:
	return " (dormant)" if is_dormant else ""
