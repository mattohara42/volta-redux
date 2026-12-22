## Every number that decides what dying costs.
##
## SPEC.md: the lethality is the good part and the punishment was the bad part.
## These are the numbers that decide whether dying twenty times in a row is
## annoying (fine) or tedious (a failed milestone), so they live here and no
## script sets one.
class_name DeathConfig
extends Resource

@export_group("The one second")
## How long the body stays where it died before it is moved to the checkpoint,
## seconds. This is the beat that makes a death read as a death rather than as
## the screen glitching, and it is the first number to cut if the loop feels
## slow.
@export var death_hold: float = 0.25
## How long after being placed at the checkpoint before the controls answer,
## seconds. Short, and it exists so you see where you are before you move, and
## so a held direction does not walk you straight back into what killed you.
@export var respawn_freeze: float = 0.15

@export_group("The message")
## How long the death message stays on screen, seconds. It deliberately outlasts
## the loop itself: the line is still there once you have the controls back, so
## reading it costs nothing. Set it to zero to turn the messages off.
@export var message_seconds: float = 2.2
## Point size of the death message, against a 640x360 viewport. It is centred on
## the screen and meant to be read at a glance while you are already running, so
## it is as large as the cards' lettering. A multiple of the font's 10 px grid
## (`Lettering`).
@export var message_font_size: int = 20
## How the line arrives and leaves (`DeathMessageMotion`). It flies in from
## behind the room over `message_fly_in` seconds, growing from
## `message_scale_from` to `message_scale_punch`, settles to its reading size
## over `message_settle`, and over its last `message_fade_out` seconds keeps
## growing toward `message_scale_exit` as it fades. Every scale is snapped to
## the font's pixel grid, so at 20 px only multiples of 0.5 mean anything.
@export var message_fly_in: float = 0.2
@export var message_settle: float = 0.15
@export var message_fade_out: float = 0.45
@export var message_scale_from: float = 0.5
@export var message_scale_punch: float = 1.5
@export var message_scale_exit: float = 3.0

@export_group("The ward")
## How many touches from an enemy the ward takes before one kills. Zero is the
## 1984 rule, where any touch does.
@export var ward_hits: int = 1
## The most it can ever take, however many live coals he has found.
@export var ward_most: int = 3
## How long after a hit nothing can hit him again, seconds.
@export var mercy_seconds: float = 1.0
## How a hit throws him, px/s: away from what hit him, and up.
@export var knock: Vector2 = Vector2(170.0, -150.0)
## How long he has no say in where he goes after one, seconds.
@export var knock_seconds: float = 0.18

@export_group("What comes back")
## Whether a respawn restores the swords you had spent. SPEC.md says it does:
## arriving at a checkpoint empty is the punishment the modernisation removes.
## Exposed rather than assumed because M14 will want to try it off once.
@export var restore_swords: bool = true
## How far from where you respawn a timed mechanism is put back to the start
## of its clock, px either way: about a screen. Further away, a big level
## keeps running (Matt, 2026-10-07).
@export var reset_reach: Vector2 = Vector2(640.0, 360.0)
