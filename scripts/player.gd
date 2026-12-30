## The capsule. Runs, jumps, climbs, and reads every number it uses out of a
## MovementConfig, so M14 can retune the whole game without opening this file.
##
## The rules live in scripts/logic/. This script owns state and the engine calls;
## it owns no arithmetic that a headless test would want to reach.
class_name Player
extends CharacterBody2D

## The game's movement, and the alternative it beat. M0 settled the
## jump-versus-ladders question in SPEC.md by feel: a storey is climbed, not
## jumped. Tab still swaps them live, which M14 will want.
@export var preset_climb: MovementConfig
@export var preset_strong: MovementConfig
@export var world: WorldConfig
@export var sword_config: SwordConfig
@export var death_config: DeathConfig
@export var sword_scene: PackedScene

## Hero heights to cycle with [ and ], around ART_DIRECTION.md's estimate of 40.
const HERO_HEIGHT_STEPS: PackedFloat32Array = [28.0, 34.0, 40.0, 46.0, 54.0]

## The pixel-art hero (`ANIMATION.md`): frames on an `AnimatedSprite2D`, picked
## by the scene's own `AnimationTree`. Drawn at 1x with its feet on the scene's
## origin, so nothing here scales it.
const SPRITE_SCENE: PackedScene = preload("res://scenes/hero_sprite.tscn")
const ATMOSPHERE: AtmosphereConfig = preload("res://config/atmosphere.tres")
## How fast a landing has to be, px/s, before it kicks up dust. Purely how it
## looks: a step down off a plinth is not worth a puff, a full jump is.
const DUST_LANDING_SPEED: float = 260.0
## The shake when lava takes you: art px, and how long it takes to settle.
## Smaller than the generator's, because this one happens a lot.
## How often he flickers while nothing can hit him, seconds. Only how it looks.
const MERCY_BLINK: float = 0.2
const LAVA_SHAKE: float = 2.0
const LAVA_SHAKE_SECONDS: float = 0.25
const ATMOSPHERE_ECHO: AtmosphereConfig = preload("res://config/atmosphere.tres")
const AUDIO: AudioConfig = preload("res://config/audio.tres")


## Back at the checkpoint, at `at`, with the controls returning after
## `frozen_for` seconds. The room listens and resets what it built nearby.
signal respawned(at: Vector2, frozen_for: float)

var config: MovementConfig
## Null only if `SPRITE_SCENE` fails to load, in which case `_draw` falls back
## to the capsule rather than showing nothing.
var _sprite: Node2D = null
## `_sprite`'s own `AnimationTree`. Null under the same condition as `_sprite`,
## or if a future sprite scene drops the node; `_update_animation` no-ops
## either way.
var _anim_tree: AnimationTree = null
## How long the landing pose holds, read once from the sprite's own "land"
## animation length rather than duplicated as a number here, so retiming the
## pose in `hero_sprite.tscn` is the only place that has to change. Zero (no
## hold at all) if the sprite or the animation is missing.
var _land_pose_duration := 0.0
## How tall the hero's frame is, px, read off the sprite (`head_top`).
var _frame_height := 0.0
## Counts down from `_land_pose_duration` after a landing; `Locomotion` reads
## it to hold the LAND state for that long before falling back to idle/run.
var _landing_timer := 0.0
## The throw and catch pose holds, read the same way `_land_pose_duration` is:
## off the sprite's own "throw" and "catch" animation lengths, so retiming
## either pose in `hero_sprite.tscn` is again the only place that has to change.
var _throw_pose_duration := 0.0
var _catch_pose_duration := 0.0
## Count down after a throw fires or an in-flight catch lands; `Locomotion`
## reads them the way it reads `_landing_timer`, except these two win even
## while airborne. See `Locomotion.state_for`'s own comment for why.
var _throw_timer := 0.0
var _catch_timer := 0.0
## Where the next death puts you. Starts as wherever the room placed you and
## moves only when a brazier is lit, which is the only thing in the game that
## touches it.
var spawn_point := Vector2.ZERO
## Read by the debug overlay. How many braziers have been lit, so "did that one
## take" is answerable by looking rather than by dying to find out.
var checkpoints_lit := 0

## Ammunition. SPEC.md: a set of three swords that is never lost (Matt,
## 2026-12-27). A thrown sword leaves your hand the moment you throw it and
## comes back when you catch it, walk to it or recall it (`SwordTally`).
var swords_held := 0
## The set. Normally the config's three, but a room may hand out fewer: M2's
## switch room needs you to hold exactly one, or recall is not the only way
## to get your sword back and the puzzle has a second solution.
var swords_owned := 0
## Your swords out in the world, oldest first, so an empty-handed throw knows
## which one to send home. Pruned as they come back.
var _thrown: Array[Sword] = []
## Act 4's gems in hand (`Gem`, `GemHolder`). Carried between rooms like swords
## and never lost to a death.
var gems_held := 0
## What a room loaded on its own starts with. A real run carries the count in.
@export var starting_gems := 0
## Which way a throw goes. Held rather than derived from velocity, or a standing
## player would have no facing to throw along.
var facing := 1.0
var _throw_cooldown := 0.0
## How long the throw button has been down. SPEC.md puts recall on a hold of the
## same button, so this is what separates the two.
var _throw_held := 0.0
var _recall_fired := false
## The throw button went down with an empty hand. The throw that sends the
## oldest sword home waits for the release, so a hold is still a pure recall,
## as it always was with nothing in hand (`_step_throw_button`).
var _empty_press := false
## The sword that never leaves his hand (`Slash`), set up in `_ready`.
var _slash := Slash.new()

## Set by a jump taken while moving, cleared on landing or on grabbing a ladder.
## While it holds the slash does nothing (`SlashRules.can_slash`); the throw
## still goes.
var _somersaulting := false
## Counts down after landing from a dive, rooting the hero. Read by `Locomotion`
## the way the landing hold is.
var _recovery_timer := 0.0

# Forgiveness windows, owned here and interpreted by JumpGate.
var _coyote_timer := 0.0
var _buffer_timer := 0.0

## The death loop. `_death_elapsed` accumulates real deltas rather than being
## compared against a wall clock, so `last_downtime` is what the game actually
## took and not what config/death.tres asked for. Those differ by up to a frame
## and the measured one is the one M3's done-when is about.
var _dead := false
var _death_elapsed := 0.0
## Read by the debug overlay. Seconds from dying to the controls answering, as
## measured on the last death. Zero until you have died once.
var last_downtime := 0.0
## Read by the debug overlay. Dying twenty times in a row is the other half of
## M3's done-when and counting them is how you know you did.
var deaths := 0

## Touches from an enemy the ward will still take (`WardRules`).
var ward := 0
## Read by the capture tool: hits the ward has taken.
var hits_taken := 0
## Seconds left in which nothing can hit him, and in which a hit is throwing him.
var _mercy := 0.0
var _knocked := 0.0

## The death message, which the 1984 original had fifteen of. A bag per cause
## is what makes the rotation unique: every line a cause can say is seen once
## before any repeats. `message_index` is read by `_draw` and by the overlay.
var message_index := -1
## What killed you last, for the overlay and the capture tool.
var last_cause: DeathMessages.Cause = DeathMessages.Cause.ANY
var _message_bags: Dictionary = {}
var _message_timer := 0.0

## How fast something is carrying the hero upward this physics step, px/s, or
## zero for the usual arrangement where gravity decides. Written by whatever is
## doing the lifting and spent in the same step.
##
## Nothing here counts entering or leaving anything, unlike the ladder probe
## below. A geyser is a column you are inside rather than a fixture you take hold
## of, and the honest way to say that is that it has to keep saying so: one frame
## without a lift and the hero is falling again, which is what stepping sideways
## out of a jet is.
var _lift_speed := 0.0

## Read by the debug overlay.
var climbing := false

# Read by the debug overlay. The apex of the jump you are in or just finished,
# measured in px above the point you left the floor.
var peak_height := 0.0
var _takeoff_y := 0.0

@onready var _message_label: Label = $DeathMessage/Label
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _ladder_probe: Area2D = $LadderProbe
@onready var _probe_shape: CollisionShape2D = $LadderProbe/CollisionShape2D
## ANIMATION.md: "an actor and its sound are one event off one tick, never
## two schedules." The throw sound belongs to the hero, not the sword: a
## thrown sword's own life starts a frame later than the press that spends it.
@onready var _sound: AudioStreamPlayer2D = $Sound


func _ready() -> void:
	add_to_group("player")
	config = preset_climb
	spawn_point = global_position
	swords_owned = sword_config.starting_swords
	# Walking in from the room before you bring the whole set, since none is
	# ever lost (`SwordTally`). The call still closes the carry for the log.
	var act_state := get_node_or_null("/root/ActState")
	if act_state != null:
		act_state.arriving_swords(swords_owned)
	swords_held = swords_owned
	ward = ward_full()
	gems_held = starting_gems
	if act_state != null:
		gems_held = act_state.arriving_gems(starting_gems)
	if SPRITE_SCENE != null:
		_sprite = SPRITE_SCENE.instantiate()
		add_child(_sprite)
		_anim_tree = _sprite.get_node_or_null("AnimationTree")
		var frames := _sprite.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if frames != null:
			_frame_height = -frames.offset.y
		# Lit along the edge from whatever real light is nearest (not its own).
		RimLight.attach(_sprite.get_node_or_null("AnimatedSprite2D") as CanvasItem, self)
		Echo.attach(_sprite.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D, ATMOSPHERE_ECHO.echo_hero)
		var anim_player := _sprite.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim_player != null and anim_player.has_animation("land"):
			_land_pose_duration = anim_player.get_animation("land").length
		if anim_player != null and anim_player.has_animation("throw"):
			_throw_pose_duration = anim_player.get_animation("throw").length
		if anim_player != null and anim_player.has_animation("catch"):
			_catch_pose_duration = anim_player.get_animation("catch").length
	_apply_hero_size(world.hero_height)
	_slash.setup(sword_config)
	add_child(_slash)
	# A faint rim of firelight that goes where the hero goes, so the thing you
	# steer is never lost in a room's dark (`LightField`).
	add_child(LightSource.point(ATMOSPHERE.light_hero_radius, Palette.FIRE_CORE, ATMOSPHERE.light_hero_strength))
	_sound.bus = Sfx.BUS
	Lettering.apply(_message_label, death_config.message_font_size, Palette.FIRE_HOT)
	_message_label.text = ""


func _physics_process(delta: float) -> void:
	_handle_debug_keys()

	# Ticked before the dead branch returns, or the message would freeze on screen
	# for the length of the hold and then vanish the instant you could move.
	_message_timer = maxf(_message_timer - delta, 0.0)
	_update_message()

	# Before the input reads, not after. A dead player who still gets a frame of
	# steering is the bug this ordering exists to prevent.
	if _dead:
		_step_death(delta)
		return

	_step_mercy(delta)
	if _dead:
		return
	var on_floor := is_on_floor()
	_recovery_timer = maxf(_recovery_timer - delta, 0.0)
	var recovering := _recovery_timer > 0.0
	# Nothing answers during a dive's recovery, facing included.
	var input_dir := 0.0 if recovering else Input.get_axis("move_left", "move_right")
	var climb_dir := 0.0 if recovering else Input.get_axis("climb_up", "climb_down")
	if not is_zero_approx(input_dir):
		facing = signf(input_dir)
	_throw_cooldown = maxf(_throw_cooldown - delta, 0.0)
	_throw_timer = maxf(_throw_timer - delta, 0.0)
	_catch_timer = maxf(_catch_timer - delta, 0.0)
	_step_throw_button(delta)
	_step_slash()

	_coyote_timer = JumpGate.coyote_next(on_floor, _coyote_timer, config.coyote_time, delta)
	_buffer_timer = JumpGate.buffer_next(
		Input.is_action_just_pressed("jump") and not recovering,
		_buffer_timer, config.jump_buffer_time, delta
	)

	if _knocked > 0.0:
		_knocked -= delta
		_step_knock(delta)
	elif recovering:
		_step_recovery(delta)
	elif climbing:
		_step_climbing(input_dir, climb_dir, delta)
	else:
		_step_airborne(input_dir, climb_dir, on_floor, delta)

	# The speed the body hits the floor at: `move_and_slide` zeroes it on impact.
	var fall_speed := velocity.y
	move_and_slide()
	# Spent. Whatever was lifting has to say so again next frame or the hero is
	# falling, which is the whole of how you get out of a jet.
	_lift_speed = 0.0
	# After the move, so the apex is the position the body actually reached and
	# not the one it held a frame earlier.
	_track_peak()
	# Checked again after the move: `on_floor` above is where the body ended
	# last frame, this is where it ended this one, and the edge between the
	# two is a landing.
	var grounded_now := is_on_floor()
	if grounded_now and not on_floor:
		_somersaulting = false
		if Locomotion.lands_a_dive(fall_speed, config.dive_fall_speed):
			_recovery_timer = config.dive_recovery_time
			_landing_timer = 0.0
			# A dive lands hard: dust both ways, twice over.
			Burst.emit(get_parent(), _feet(), Burst.Kind.DUST)
			Burst.emit(get_parent(), _feet(), Burst.Kind.DEBRIS)
			Sfx.play(self, AUDIO.land)
		else:
			_landing_timer = _land_pose_duration
			if fall_speed > DUST_LANDING_SPEED:
				Burst.emit(get_parent(), _feet(), Burst.Kind.DUST)
				Sfx.play(self, AUDIO.land, true)
	else:
		_landing_timer = maxf(_landing_timer - delta, 0.0)
	_update_sprite()
	_update_animation(grounded_now)
	queue_redraw()


## Asked of the probe each time rather than counted from enter and exit
## signals: a count can drift (a respawn or a lift moving a ladder under the
## hero), and a vine that will not take you when you are standing on it is
## the bug Matt hit on Dec 30.
func _on_a_ladder() -> bool:
	return _ladder_probe.has_overlapping_areas()


func _step_climbing(input_dir: float, climb_dir: float, delta: float) -> void:
	if not _on_a_ladder() or Input.is_action_just_pressed("jump"):
		climbing = false
		if Input.is_action_just_pressed("jump"):
			_jump(delta)
		return
	velocity.y = climb_dir * config.climb_speed
	velocity.x = Motion.step_horizontal(
		velocity.x, input_dir, config.air_accel, config.ground_friction,
		config.climb_speed, delta
	)


## Thrown by a hit: gravity, and nothing he presses.
func _step_knock(delta: float) -> void:
	var gravity := Motion.gravity_for(config.jump_height, config.time_to_apex)
	velocity.y = Motion.step_vertical(
		velocity.y, gravity, config.fall_gravity_multiplier, config.max_fall_speed, delta
	)
	_buffer_timer = 0.0


func _step_mercy(delta: float) -> void:
	if _mercy <= 0.0:
		return
	_mercy = maxf(_mercy - delta, 0.0)
	if _mercy > 0.0:
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		(node as Enemy).touch_again(self)


## Rooted after a dive lands. Gravity still presses the body to the floor, and
## nothing else answers.
func _step_recovery(delta: float) -> void:
	var gravity := Motion.gravity_for(config.jump_height, config.time_to_apex)
	velocity.y = Motion.step_vertical(
		velocity.y, gravity, config.fall_gravity_multiplier, config.max_fall_speed, delta
	)
	velocity.x = 0.0
	_buffer_timer = 0.0


func _step_airborne(input_dir: float, climb_dir: float, on_floor: bool, delta: float) -> void:
	if _on_a_ladder() and not is_zero_approx(climb_dir):
		climbing = true
		_somersaulting = false
		velocity = Vector2.ZERO
		return

	if _lift_speed > 0.0:
		# A column owns your vertical speed for as long as you are in it, gravity
		# and the jump's release damping included. Rising at a fixed speed is what
		# makes the drawn jet a promise about where it puts you, and it is what
		# makes leaving one a decision rather than a thing that happens to you.
		velocity.y = -_lift_speed
		# A ride is not a jump, and the overlay's apex reading is about jumps.
		# Held at the body's own height while the column has hold of it, so what
		# it reports afterwards is how far you coasted above the top of the jet.
		_takeoff_y = global_position.y
		peak_height = 0.0
	else:
		var gravity := Motion.gravity_for(config.jump_height, config.time_to_apex)
		velocity.y = Motion.step_vertical(
			velocity.y, gravity, config.fall_gravity_multiplier, config.max_fall_speed, delta
		)
		if Input.is_action_just_released("jump"):
			velocity.y = Motion.damp_on_release(velocity.y, config.jump_release_damping)

	velocity.x = Motion.step_horizontal(
		velocity.x,
		input_dir,
		config.ground_accel if on_floor else config.air_accel,
		config.ground_friction if on_floor else config.air_friction,
		config.max_run_speed,
		delta
	)

	if JumpGate.should_jump(_coyote_timer, _buffer_timer):
		_jump(delta)


## One button, two verbs. The throw goes out on the press so it never feels
## laggy, and the recall fires later in the same hold, once the button has been
## down longer than any tap. Holding therefore throws and then calls everything
## home, which is what you want when you are out of swords and standing on one.
## With an empty hand the press throws nothing: a tap throws on the release,
## sending the oldest sword out home to make room, and a hold recalls them all.
func _step_throw_button(delta: float) -> void:
	# A held button that runs into a dive's recovery never recalls: the count
	# resets every frame the recovery lasts.
	if not Locomotion.can_throw(_recovery_timer > 0.0):
		_throw_held = 0.0
		_recall_fired = false
		_empty_press = false
		return
	if not Input.is_action_pressed("throw"):
		if _empty_press and not _recall_fired:
			_throw()
		_throw_held = 0.0
		_recall_fired = false
		_empty_press = false
		return
	if Input.is_action_just_pressed("throw"):
		if swords_held > 0:
			_throw()
		else:
			_empty_press = true
	_throw_held += delta
	if SwordFlight.recall_triggered(_throw_held, sword_config.recall_hold_time, _recall_fired):
		_recall_fired = true
		_recall_swords()


## The slash, on its own button so the throw and its hold-to-recall are
## untouched. Free and always there; `Slash` owns its reach and recovery.
## Until the hero has a slash animation he holds the throw pose while the
## blade sweeps, and only that long: the recovery after it gates the next
## slash but holds no pose, or the arm hangs out after the blade has finished.
func _step_slash() -> void:
	if not Input.is_action_just_pressed("slash"):
		return
	if not _slash.ready_to_slash(_somersaulting, _recovery_timer > 0.0):
		return
	_slash.strike(facing, world.hero_width * 0.5)
	_throw_timer = maxf(_throw_timer, sword_config.slash_active)
	if sword_config.throw_sound != null:
		_sound.stream = sword_config.throw_sound
		_sound.play()


## Shouts at every sword in the level. Which ones answer is decided inside the
## machine that owns them.
func _recall_swords() -> void:
	for node in get_tree().get_nodes_in_group("swords"):
		var sword := node as Sword
		if sword != null:
			sword.recall()


## Hit by a beast or a boss, at `from`. The ward takes it if there is any left:
## he is thrown clear and spared for a moment. On a ladder he holds on.
func struck(cause: DeathMessages.Cause, from: Vector2) -> void:
	if _dead:
		return
	match WardRules.struck(ward, _mercy):
		WardRules.Outcome.SPARED:
			return
		WardRules.Outcome.DIES:
			die(cause)
			return
	ward -= 1
	hits_taken += 1
	_mercy = death_config.mercy_seconds
	if not climbing:
		_knocked = death_config.knock_seconds
		_recovery_timer = 0.0
		_somersaulting = false
		velocity = WardRules.knock_velocity(global_position.x, from.x, facing, death_config.knock)
	Burst.emit(get_parent(), global_position, Burst.Kind.FLARE)
	Sfx.play(self, AUDIO.zap)
	# A heavy hit (`GAMEPLAY.md`, rule 3): the shorter freeze, and a shake that
	# grows with every flame already lost.
	HitStop.kick(self, sword_config.hit_stop_heavy)
	var lost := maxi(ward_full() - ward - 1, 0)
	Shake.kick(self, sword_config.shake_ward + sword_config.shake_ward_per_loss * lost, sword_config.shake_ward_seconds)


## Killed, with no second chance: by lava, spikes, live metal or a fall, which
## call this themselves, and by an enemy once the ward is gone (`struck`).
##
## Idempotent, because lava is one area and falling into it reports on more than
## one frame. A second call inside a death would otherwise restart the clock and
## strand you.
func die(cause: DeathMessages.Cause = DeathMessages.Cause.ANY) -> void:
	if _dead:
		return
	_dead = true
	last_cause = cause
	_slash.cancel()
	_death_elapsed = 0.0
	velocity = Vector2.ZERO
	climbing = false
	_somersaulting = false
	_recovery_timer = 0.0
	deaths += 1
	# What is left of you going up as embers, from where you were, and what
	# did it: sparks for current, the surface heaving for lava, which is one
	# of the two things `ART_DIRECTION.md` allows a shake for.
	Burst.emit(get_parent(), global_position, Burst.Kind.EMBERS)
	match cause:
		DeathMessages.Cause.CURRENT:
			Burst.emit(get_parent(), global_position, Burst.Kind.ARC_SPARKS)
			Sfx.play(self, AUDIO.zap)
		DeathMessages.Cause.LAVA:
			Burst.emit(get_parent(), _feet(), Burst.Kind.SPARKS)
			Shake.kick(self, LAVA_SHAKE, LAVA_SHAKE_SECONDS)
		DeathMessages.Cause.BEAST, DeathMessages.Cause.SPIKES:
			Burst.emit(get_parent(), global_position, Burst.Kind.CHITIN)
	Sfx.play(self, AUDIO.die)
	var audio := get_node_or_null("/root/Audio")
	if audio != null:
		audio.muffle()
	var act_state := get_node_or_null("/root/ActState")
	if act_state != null:
		act_state.record_death(cause)
	_draw_a_message(cause)
	queue_redraw()


## Carried upward at `speed` px/s for this physics step. Called by a geyser, and
## by nothing else.
##
## The hero does not know what a geyser is. It knows that something has taken
## over its vertical speed, which is the same arrangement `Hazard` has with
## `die`: the mechanism owns the rule and the hero owns the body. The strongest
## claim wins, so two jets that overlap is a room's oddity and not a bug here.
##
## A dead body is not lifted. The death loop deliberately stops calling
## `move_and_slide`, so a lift arriving mid-death would be spent on nothing and
## then be waiting in the field when the respawn put the hero down somewhere else.
func lift(speed: float) -> void:
	if _dead:
		return
	_lift_speed = maxf(_lift_speed, speed)


## Takes one line from the bag of what killed you, refilling it from every
## line that cause may say when it runs dry. The message
## outlasts the loop on purpose: it is still on screen once you have the
## controls back, so reading it costs none of SPEC.md's one second.
func _draw_a_message(cause: DeathMessages.Cause) -> void:
	if death_config.message_seconds <= 0.0:
		message_index = -1
		return
	var bag: PackedInt32Array = _message_bags.get(cause, PackedInt32Array())
	bag = DeathMessages.refill_if_empty(bag, DeathMessages.pool_for(cause))
	var slot := DeathMessages.slot_for(randf(), bag.size())
	if slot < 0:
		message_index = -1
		return
	message_index = bag[slot]
	bag.remove_at(slot)
	_message_bags[cause] = bag
	_message_timer = death_config.message_seconds


## One physics step of being dead. `move_and_slide` is deliberately not called,
## so the body stays where it was killed for the whole hold rather than sliding
## or falling through what it died on.
func _step_death(delta: float) -> void:
	var hold := death_config.death_hold
	var freeze := death_config.respawn_freeze
	var before := _death_elapsed
	_death_elapsed += delta

	if DeathClock.crosses_placement(before, _death_elapsed, hold):
		_place_at_checkpoint(death_config.restore_swords)
		# Rekindled at the brazier.
		Burst.emit(get_parent(), global_position, Burst.Kind.KINDLE)
		Sfx.play(self, AUDIO.respawn)

	if DeathClock.has_control(_death_elapsed, hold, freeze):
		# The measured figure, not the budgeted one. It overshoots config by up
		# to a frame because control returns on a step boundary, and that
		# overshoot is real: it is what the player waited through.
		last_downtime = _death_elapsed
		_dead = false
		_death_elapsed = 0.0
	_update_sprite()
	_update_animation(is_on_floor())
	queue_redraw()


## Back at the checkpoint. Swords in play are destroyed rather than left lying,
## or a room would fill with the evidence of twenty failed attempts.
func _place_at_checkpoint(restore_swords: bool) -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	_somersaulting = false
	_recovery_timer = 0.0
	peak_height = 0.0
	# Whatever was carrying you is not carrying you any more, and it is about to
	# be put back at the start of its own clock a few lines below.
	_lift_speed = 0.0
	ward = ward_full()
	_mercy = 0.0
	_knocked = 0.0
	# Loose swords were the failed attempt and go back to your hand; a sword
	# stuck in a wall or a switch stays, so a gate it holds far behind you
	# stays open (Matt, 2026-10-07). The hand is the rest of the set.
	var swords: Array[Sword] = []
	var embedded: Array[bool] = []
	for node in get_tree().get_nodes_in_group("swords"):
		var sword := node as Sword
		if sword != null and not sword.placed:
			swords.append(sword)
			embedded.append(sword.state == SwordFlight.State.EMBEDDED and not sword.replaced)
	var cleared := RespawnRules.swords_to_clear(embedded, 0, swords_owned)
	for i in cleared:
		swords[i].queue_free()
	if restore_swords:
		swords_held = SwordTally.in_hand(swords_owned, swords.size() - cleared.size())
	# The room puts its own clocks back (`Bench`), only near here: a slab that
	# let go back at home, a ferry back at the dock you respawn beside. M3's
	# bargain is that a death costs you the jump you missed and nothing else.
	respawned.emit(global_position, death_config.respawn_freeze)


## Put the hero's feet at `feet`, standing still, as the capture tool's
## `--at` does. The camera cuts rather than gliding across the level.
func warp_to(feet: Vector2) -> void:
	global_position = feet - Vector2(0.0, world.hero_height * 0.5)
	velocity = Vector2.ZERO
	_somersaulting = false
	_lift_speed = 0.0
	peak_height = 0.0
	for child in get_children():
		var camera := child as Camera2D
		if camera != null:
			camera.reset_smoothing()


## Out of a portal's other door with his feet at `feet`, still moving the way
## he went in (`Portal`): the original's portal kept you running.
func pass_through(feet: Vector2) -> void:
	var kept := velocity
	var flipping := _somersaulting
	var camera := get_node_or_null("Camera2D") as HeroCamera
	var before := camera.get_screen_center_position() if camera != null else Vector2.ZERO
	warp_to(feet)
	velocity = kept
	_somersaulting = flipping
	# The view slides from the door you went in to the one you came out of
	# (Matt, Dec 30), rather than cutting.
	if camera != null:
		camera.glide_from(before)


## Where the hero's feet meet the floor, in canvas coordinates.
func _feet() -> Vector2:
	return global_position + Vector2(0.0, world.hero_height * 0.5)


## The top of the hero's frame, in canvas coordinates: where the sword counter
## stands (`GAMEPLAY.md` rule 9). The frame is the same height in every pose,
## so the counter rides with him and does not bob with his animation.
func head_top() -> Vector2:
	var height := _frame_height if _frame_height > 0.0 else world.hero_height
	return _feet() - Vector2(0.0, height)


func is_dead() -> bool:
	return _dead


## For the overlay. ALIVE while alive, so the caller needs no null case.
func death_phase() -> DeathClock.Phase:
	if not _dead:
		return DeathClock.Phase.ALIVE
	return DeathClock.phase_at(
		_death_elapsed, death_config.death_hold, death_config.respawn_freeze
	)


## Banks a checkpoint. Called by a `Brazier` the moment it lights, and by
## nothing else: SPEC.md has exactly one way to move where a death costs you
## from. `base` is the floor point the brazier stands on, and `Checkpoints` owns
## turning that into a position a hero of this height stands at.
func light_checkpoint(base: Vector2) -> void:
	spawn_point = Checkpoints.stand_point(base, world.hero_height)
	checkpoints_lit += 1
	# The save picks up here (`ActState`). A room under a tool is not the
	# current scene, and saves nothing.
	var act_state := get_node_or_null("/root/ActState")
	var scene := get_tree().current_scene
	if act_state != null and scene != null and scene.is_ancestor_of(self):
		# Swords still out are yours, and a resumed level has none lying in it.
		act_state.checkpoint_lit(scene.scene_file_path, base, swords_owned, gems_held)


## Set by a room that hands out a different number. Also resets what you are
## holding, since it is called before the room's puzzle has begun.
func set_swords_at_spawn(count: int) -> void:
	swords_owned = count
	swords_held = count


## Swords of yours out in the level: in the air, stuck or lying. One lying
## where the level put it is not yours until you find it.
func swords_out() -> int:
	var out := 0
	for node in get_tree().get_nodes_in_group("swords"):
		var sword := node as Sword
		if (
			sword != null and not sword.placed and not sword.replaced
			and sword.state != SwordFlight.State.CAUGHT and sword.state != SwordFlight.State.DESTROYED
		):
			out += 1
	return out


## A brazier: the ward is whole again. The swords need nothing from it, since
## none is ever lost; the hand is squared with the set in case it drifted.
func rekindle() -> void:
	ward = ward_full()
	swords_held = maxi(swords_held, SwordTally.in_hand(swords_owned, swords_out()))


## What the ward takes when it is whole (`WardRules.full`).
func ward_full() -> int:
	var act_state := get_node_or_null("/root/ActState")
	var coals: int = act_state.coals.size() if act_state != null else 0
	return WardRules.full(death_config.ward_hits, coals, death_config.ward_most)


## A live coal found: remembered for the run, and the ward is whole again.
func take_coal(key: String) -> void:
	var act_state := get_node_or_null("/root/ActState")
	if act_state != null:
		act_state.coal_taken(key)
	ward = ward_full()


## Throws a sword. The count drops now, not when the throw resolves, because
## the sword is out of your hands either way and the decision has been made.
## With an empty hand the whole set is out: the oldest one out flies home and
## the new throw takes its place, so no more than the set is ever out
## (`SwordTally.oldest_to_call`). If every sword out is in the air, there is
## nothing to call and the throw waits for one to land or come back.
func _throw() -> void:
	if _throw_cooldown > 0.0 or sword_scene == null or swords_owned <= 0:
		return
	if swords_held <= 0:
		var oldest := _oldest_to_call()
		if oldest == null:
			return
		oldest.replace()
	else:
		swords_held -= 1
	var sword := sword_scene.instantiate() as Sword
	get_parent().add_child(sword)
	sword.launch(self, facing)
	_track(sword)
	_throw_cooldown = sword_config.throw_cooldown
	_throw_timer = _throw_pose_duration
	if sword_config.throw_sound != null:
		_sound.stream = sword_config.throw_sound
		_sound.play()


## A sword lying in the level to be found (`Sword.lie`): picking it up goes
## to the hand like any other, but never past the set (`SwordTally`).
func adopt(sword: Sword) -> void:
	sword.recovered.connect(_on_sword_recovered)


## Watches a sword of yours out in the world: when it comes home, and when
## current burns it, which puts it back in your hand (never lost).
func _track(sword: Sword) -> void:
	_thrown.append(sword)
	sword.recovered.connect(_on_sword_recovered)
	sword.destroyed.connect(_on_sword_destroyed)


## The oldest sword out that a recall can call, or null.
func _oldest_to_call() -> Sword:
	var live: Array[Sword] = []
	for sword in _thrown:
		if is_instance_valid(sword) and not sword.replaced and sword.state != SwordFlight.State.CAUGHT and sword.state != SwordFlight.State.DESTROYED:
			live.append(sword)
	_thrown = live
	var states: Array[int] = []
	for sword in live:
		states.append(sword.state)
	var index := SwordTally.oldest_to_call(states)
	return live[index] if index >= 0 else null


## A picked-up sword refills the count exactly the same as a caught one; the
## sprite only cares about the difference. `caught_in_flight` is false for a
## sword walked over off the floor, and that never sets the catch pose: there
## is nothing to brace for, you just walked into it. A sword that adds nothing
## (the one an empty-handed throw sent home) sets no pose either.
func _on_sword_recovered(caught_in_flight: bool) -> void:
	var before := swords_held
	swords_held = SwordTally.after_return(swords_held, swords_owned, swords_out())
	if caught_in_flight and swords_held > before:
		_catch_timer = _catch_pose_duration
		HitStop.kick(self, sword_config.hit_stop_catch)


## Burnt by current (`Barrier`): gone from the world, back in the hand.
func _on_sword_destroyed() -> void:
	swords_held = SwordTally.after_return(swords_held, swords_owned, swords_out())


func _jump(delta: float) -> void:
	velocity.y = -Motion.jump_speed_for(config.jump_height, config.time_to_apex, delta)
	_somersaulting = Locomotion.starts_somersault(velocity.x, config.somersault_min_speed)
	# Taken here, before the body has moved. Sampling it from the floor check
	# instead reads the position after the first frame of the jump and reports
	# every apex one frame short.
	_takeoff_y = global_position.y
	peak_height = 0.0
	# Spend both windows, or one press keeps buying jumps all the way up.
	_coyote_timer = 0.0
	_buffer_timer = 0.0
	if is_on_floor():
		Burst.emit(get_parent(), _feet(), Burst.Kind.DUST)
	Sfx.play(self, AUDIO.flip if _somersaulting else AUDIO.jump, true)


## Records the apex of each jump so the overlay can answer "did that clear a
## tier" with a measurement instead of a guess. Called after the move, so it
## reads the height the body actually reached.
func _track_peak() -> void:
	if not is_on_floor():
		peak_height = maxf(peak_height, _takeoff_y - global_position.y)


func _apply_hero_size(height: float) -> void:
	world.hero_height = height
	var capsule := _shape.shape as CapsuleShape2D
	capsule.height = height
	capsule.radius = world.hero_width * 0.5
	var probe := _probe_shape.shape as RectangleShape2D
	probe.size = Vector2(world.hero_width * 0.5, height * 0.8)
	_update_sprite()
	queue_redraw()


## Stands the sprite's feet on the capsule's floor contact point and mirrors
## it by `facing`. Pixel art is never scaled (`ART_DIRECTION.md`), so M0's [
## and ] keys resize the capsule and not the picture.
## Tints it dead the way the capsule drew it: lava's darkest value rather than
## grey. Climbing needs no tint now that it has its own frames, and gold is
## reserved for what the player interacts with (ART_DIRECTION.md).
func _update_sprite() -> void:
	if _sprite == null:
		return
	_sprite.scale = Vector2(facing, 1.0)
	_sprite.position = Vector2(0.0, world.hero_height * 0.5)
	_sprite.modulate = Palette.LAVA_CRUST if _dead else Color.WHITE
	if _mercy > 0.0 and fmod(_mercy, MERCY_BLINK) < MERCY_BLINK * 0.5:
		_sprite.modulate.a = 0.4


## Travels the sprite's `AnimationTree` state machine to whatever `Locomotion`
## says the current ground contact, vertical speed and landing hold read as.
## The only thing this script does with the tree: `hero_sprite.tscn` owns the
## states and how they animate.
##
## Called during `_step_death` too, which is how the death plays: `dying` is
## the hold only, so by the respawn freeze the hero is standing again.
func _update_animation(grounded: bool) -> void:
	if _anim_tree == null:
		return
	var dying := _dead and _death_elapsed < death_config.death_hold
	var state := Locomotion.state_for(
		grounded, velocity.y, _landing_timer, velocity.x, _throw_timer, _catch_timer,
		climbing, dying, _somersaulting, config.dive_fall_speed, _recovery_timer
	)
	_anim_tree["parameters/playback"].travel(Locomotion.state_name(state))


func _handle_debug_keys() -> void:
	# Bench tools, not a player's: an exported release build ignores them
	# (`BACKLOG.md`), and every run from the editor or `tools/dev.sh` keeps them.
	if not OS.is_debug_build():
		return
	if Input.is_action_just_pressed("debug_next_preset"):
		config = preset_strong if config == preset_climb else preset_climb
	if Input.is_action_just_pressed("debug_respawn"):
		# R stays an instant teleport rather than a death. It is how you get out
		# of a bench you have wedged, and routing it through the death loop would
		# make the quickest key in the repo cost most of a second. Dying is what
		# lava is for.
		_place_at_checkpoint(true)
		_dead = false
		_death_elapsed = 0.0
	var step := 0
	if Input.is_action_just_pressed("debug_size_up"):
		step = 1
	elif Input.is_action_just_pressed("debug_size_down"):
		step = -1
	if step != 0:
		var i := _nearest_size_index(world.hero_height)
		_apply_hero_size(HERO_HEIGHT_STEPS[clampi(i + step, 0, HERO_HEIGHT_STEPS.size() - 1)])


func _nearest_size_index(height: float) -> int:
	var best := 0
	for i in HERO_HEIGHT_STEPS.size():
		if absf(HERO_HEIGHT_STEPS[i] - height) < absf(HERO_HEIGHT_STEPS[best] - height):
			best = i
	return best


## A capsule, drawn rather than imported. M5 drew the real thing
## (`_update_sprite`), so this only runs as the fallback for a scene that somehow
## has no sprite, and the shape it draws is still the one M0 settled on.
func _draw() -> void:
	if _sprite != null:
		return
	var h := world.hero_height
	var r := world.hero_width * 0.5
	var top := -h * 0.5 + r
	var bottom := h * 0.5 - r
	# ART_DIRECTION.md makes silhouette a rule rather than a taste, and against
	# STONE_MID platforms a STONE_LIT capsule does not separate. The fix the
	# direction names is a rim light from the nearest real light source, so the
	# grey box gets one too.
	# ART_DIRECTION.md reserves warm and saturated for what kills you, so a
	# killed hero borrows lava's darkest value rather than going grey, which the
	# direction forbids anyway.
	var body := Palette.STONE_LIT
	if _dead:
		body = Palette.LAVA_CRUST
	elif climbing:
		body = Color(Palette.GOLD_FACE, 0.95)
	draw_circle(Vector2(0.0, top), r, body)
	draw_circle(Vector2(0.0, bottom), r, body)
	draw_rect(Rect2(-r, top, r * 2.0, bottom - top), body)
	draw_line(
		Vector2(-facing * r * 0.85, top),
		Vector2(-facing * r * 0.85, bottom),
		Palette.FIRE_CORE,
		2.0
	)
	# A facing mark, so "which way am I pointing" is answerable at 40 px.
	draw_circle(Vector2(facing * r * 0.4, top + r * 0.2), r * 0.22, Palette.STONE_DEEP)


## The death message, centred on the screen and large enough to take in at a
## glance. It lives on its own CanvasLayer, so it ignores the camera and holds
## still while the body is placed back at the checkpoint underneath it, which is
## what lets it outlast the loop without costing any of SPEC.md's one second.
##
## It flies in from behind the room, punches, settles, and flies on toward you
## as it fades (`DeathMessageMotion`). The scale is pivoted on the label's
## centre, which is the screen's, so the line grows about where it is read.
func _update_message() -> void:
	if _message_timer <= 0.0 or message_index < 0:
		_message_label.text = ""
		return
	_message_label.text = DeathMessages.message_at(message_index)
	var c := death_config
	var elapsed := c.message_seconds - _message_timer
	# The smallest scale that keeps one font pixel a whole game pixel.
	var step := float(Lettering.GRID) / float(c.message_font_size)
	var s := DeathMessageMotion.scale_at(
		elapsed, c.message_seconds, c.message_fly_in, c.message_settle, c.message_fade_out,
		c.message_scale_from, c.message_scale_punch, c.message_scale_exit, step
	)
	_message_label.pivot_offset = (_message_label.size / 2.0).round()
	_message_label.scale = Vector2(s, s)
	var alpha := DeathMessageMotion.alpha_at(elapsed, c.message_seconds, c.message_fly_in, c.message_fade_out)
	_message_label.modulate = Color(1.0, 1.0, 1.0, alpha)
