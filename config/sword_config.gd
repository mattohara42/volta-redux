## Every number that decides how the sword behaves.
##
## SPEC.md: the sword is the game. These are the numbers that decide whether a
## throw is a decision or a formality, so they get their own file and no script
## sets one.
class_name SwordConfig
extends Resource

@export_group("Flight")
## Outbound and return speed, px/s. One number: a sword that came back slower
## than it left would let you outrun your own throw.
@export var speed: float = 420.0
## How far it flies before it turns, px.
@export var max_range: float = 200.0
## How far it will travel on the way back before giving up and dropping, px.
## Above max_range, so standing still is always a catch and running away is not.
@export var max_return_distance: float = 300.0
## Visual only. A spinning sword makes its state readable at 40 px.
@export var spin_speed: float = 14.0

@export_group("Catching")
## The catch window. Distance from the sword to the player's centre at which a
## returning sword is back in your hand, px.
@export var catch_radius: float = 14.0
## How close you have to walk to a sword lying on the floor to pick it up, px.
@export var pickup_radius: float = 16.0
## Seconds between throws, so a held button is not an automatic weapon.
@export var throw_cooldown: float = 0.18

@export_group("Embed and recall")
## Recall speed, px/s. Its own number rather than `speed`, because a recall is a
## decision you make under pressure and how long it takes you to get the sword
## back is the cost of that decision.
@export var recall_speed: float = 380.0
## How long the throw button has to be held before every embedded sword comes
## home, seconds. Long enough that no throw tap reaches it.
@export var recall_hold_time: float = 0.35

@export_group("Dropping")
## A spent sword falls. It does not use the player's gravity: it is a thrown
## object, not a body, and it should not float like one.
@export var fall_gravity: float = 900.0
## Horizontal decay while falling, px/s^2. A missed sword should land near where
## it passed you, not sail to the end of the room.
@export var fall_drag: float = 600.0
@export var max_fall_speed: float = 500.0
## How fast a sword that clanged off stone or armour is knocked back the way it
## came, px/s, before gravity and drag have it.
@export var clang_speed: float = 90.0

@export_group("Ammunition")
## SPEC.md: three swords, cap five. Ten was the original's number and it is why
## no single throw mattered there.
@export var starting_swords: int = 3
@export var max_swords: int = 5
## What a sword chest tops you up to: the swords you own (in hand and out in the
## room) are brought up to this, never past it. Matt, 2026-10-03: early rooms
## resupply from a chest of three, later rooms from hidden swords or a mechanism.
@export var chest_fill: int = 3
## How far past its blade an embedded sword reaches for metal, px. This is what
## lets a sword thrown into an insulating seam touch the conductors either side.
@export var conduct_reach: float = 3.0

@export_group("Slash")
## The sword that never leaves his hand (`SPEC.md`). How far past the hero's
## front the strike reaches, px. Shorter than a scorpion's body is wide, so
## a slash is a step into danger and the throw stays the way to reach.
@export var slash_reach: float = 22.0
## How tall the strike is, px, centred on the hero's middle.
@export var slash_height: float = 28.0
## How long the strike can cut, seconds, from the press.
@export var slash_active: float = 0.12
## The pause after the strike before the next can start, seconds. The price
## of a free attack: a missed slash leaves you standing in front of it.
@export var slash_recovery: float = 0.3
## How far the blade swings, degrees, drawn through the strike. Look only.
@export var slash_sweep_degrees: float = 150.0

@export_group("Feel")
## The weight of a hit, approved by Matt with the slice (2026-12-08): the
## game holds still for this long when a sword or a slash kills, seconds.
## Zero turns it off. `HitStop` does the holding.
@export var hit_stop_kill: float = 0.06
## The same for a sword caught in the air: shorter, a click rather than a thud.
@export var hit_stop_catch: float = 0.03
## Screen shake on a kill, art px at the start, and how long it takes to
## settle, seconds. `ART_DIRECTION.md` allows shake for sword hits since the
## slice; keep it small, because this game has a lot of them.
@export var shake_kill: float = 2.0
@export var shake_kill_seconds: float = 0.15
## The same for a sword biting wood or metal: a nudge, not a hit.
@export var shake_embed: float = 1.0
@export var shake_embed_seconds: float = 0.08
## How far the newest sword in the counter jumps when one comes home, whole
## art px, and how long it stays up, seconds. Whole pixels, so the HUD keeps
## the art's pixel size.
@export var counter_pulse_px: float = 2.0
@export var counter_pulse_seconds: float = 0.15

@export_group("Sound")
## BUILD_PLAN.md M15: "The throw, the catch, the embed and the recall need
## four distinguishable sounds, because the sword's state is information the
## player needs without looking." Rendered from code by `tools/synth/`, each
## built to differ from the other three in every way an ear sorts sounds;
## `assets/audio/README.md` says how.
@export var throw_sound: AudioStream
@export var catch_sound: AudioStream
@export var embed_sound: AudioStream
@export var recall_sound: AudioStream
## The rest of what a sword says, rendered with the four above
## (`tools/synth/`). `fly_sound` loops for as long as the sword is in the
## air and the engine pans it with the sword, which is how M15's done-when
## (play with the screen dimmed and still know where your sword is) is met.
@export var fly_sound: AudioStream
@export var break_sound: AudioStream
@export var clatter_sound: AudioStream
@export var fry_sound: AudioStream
