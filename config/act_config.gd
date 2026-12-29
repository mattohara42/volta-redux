## One act: its name and its rooms, in the order you walk them. The order lives
## here rather than in any room, because a room that knows what comes next
## cannot be tested or reordered (`CLAUDE.md`). Reordering an act is an edit to
## its `.tres` and nothing else.
class_name ActConfig
extends Resource

## What the act-complete card calls it. A string a player reads.
@export var title: String = ""
## Scene paths, first room first. Exits only lead forward (Matt, 2026-10-03).
@export var rooms: PackedStringArray = []
## How long the act-complete card holds before the next act starts, seconds.
## After the last act it is how long the end card holds before it asks for a
## press, and it then waits for one.
@export var complete_card_seconds: float = 2.5
## The card's lettering, in the same size as the death messages. A multiple of
## the font's 10 px grid (`Lettering`); the game's name is set at twice it.
@export var card_font_size: int = 20
## The story's opening on a new game, told while you play (`IntroLines`):
## one line at a time, each shown as the hero passes the x of the same index
## in the first room, held `intro_hold_seconds` and faded over
## `intro_fade_seconds`. Empty shows nothing. Matt owns the words (`LORE.md`).
@export var intro_lines: PackedStringArray = []
@export var intro_at_x: PackedFloat32Array = []
@export var intro_hold_seconds: float = 3.0
@export var intro_fade_seconds: float = 1.0

## The act's ground and painting (`ActTiles`). Rooms draw from their own copy;
## this one is for what the act as a whole needs from it, the lights the
## painting carries.
@export var tiles: ActTiles
## The doorway every room's exit is drawn as, in this act's own material
## (R2, 2026-10-06: the exit used to be a gold rectangle).
@export var exit_art: Texture2D

## The act's loop (`tools/synth/music.py`), played by `Audio` in every room of
## the act and carried across from one room to the next without a break.
@export var music: AudioStream
## The room the act's boss is fought in, and the loop it plays there instead
## of the act's own. Empty in an act with no boss.
@export_file("*.tscn") var boss_room: String = ""
@export var boss_music: AudioStream
## The act's ambience bed (`tools/synth/sfx.py`), under the music: wind on the
## wall in the rain, the mountain breathing, the works humming, rain in the hall.
@export var ambience: AudioStream

## The far layers drawn by `Backdrop` while the act has no painted background:
## 0 none, 1 the caverns, 2 the works, 3 the hall (`Backdrop.Style`).
@export_enum("None", "Cavern", "Works", "Hall") var backdrop: int = 0

## The storm over the act (`Storm`): none; rain driven across the foreground
## and lightning behind the room (Act 1, out on the wall); or lightning seen
## only through the painting's windows (Act 4, inside the hall). Either
## flashes over everything with thunder after it.
@export_enum("None", "Rain", "Windows") var storm: int = 0

@export_group("Light")
## What the dark is in this act: everything no light reaches is multiplied by
## this (`LightField`). White is no dark at all. A coloured dark, never a grey
## one (`ART_DIRECTION.md`), and `test_light_field.gd` holds it to that.
@export var ambient_light: Color = Color.WHITE
## How much darker the top of a room is than its floor, 0 to 1. Light in this
## game comes from below.
@export_range(0.0, 1.0) var ceiling_dim: float = 0.0
