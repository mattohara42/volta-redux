"""Every capture.gd scenario CI runs, as data.

Ported from .github/workflows/ci.yml so the same scenarios run locally
through `tools/dev.sh scenarios` and in CI through the same command, per
CLAUDE.md: "Build and test through tools/dev.sh... it is what CI runs, so a
command that works there works here." Before this, the 28 capture-and-grep
steps existed only inline in the workflow YAML, so reproducing a CI failure
meant reading shell embedded in YAML and retyping it by hand.

Each scenario is a dict:
    name       -- human-readable, matches the CI step name it replaces
    scene      -- res:// path to the room
    out        -- output PNG, written to the repo root (gitignored)
    input      -- capture.gd's --input phase string, or "" for none
    zoom       -- --zoom
    centre     -- (x, y) for --centre
    at         -- optional (x, y): the hero's feet start there, lit as a
                  checkpoint, for a scenario partway through a big level
    checks     -- list of check dicts, run against capture.gd's combined
                  stdout+stderr; empty list means "must simply not crash"

Check types:
    contains          -- substring must appear literally
    not_contains       -- substring must not appear
    contains_regex     -- a regex must match somewhere in the log
    not_contains_regex -- a regex must not match anywhere in the log
    count_regex        -- a regex must match exactly `count` times
    player_position    -- "capture: player at (X, Y..." must satisfy the
                           given min_x/max_x/min_y/max_y bounds (any subset)

Every check carries the same failure message the CI step's `echo` line did,
so a local failure reads the same as a CI one did.
"""

# Act 3's toll room up to the moment the gate lifts: drop to the yard, one
# throw from the floor and one from each step of the stair.
TOLL_PAID = (
	"move_right:157;-:40;move_left:2;-:10;throw:4;-:40;move_right,jump:14;-:30;"
	"move_left:2;-:10;throw:4;-:40;move_right,jump:14;-:30;move_left:2;-:10;throw:4;-:40"
)

# Act 3's rungs room from the start to the high tier: crate, dead rung, tier,
# crate, dead rung, tier.
RUNGS_UP = (
	"move_right:60;move_right,jump:14;-:30;throw:4;-:40;move_right:6;-:4;move_right,jump:14;-:30;"
	"move_right,jump:16;-:30;move_right,jump:10;-:30;throw:4;-:40;move_right:8;-:4;"
	"move_right,jump:14;-:30;move_right,jump:16;-:30"
)
RUNGS_RECALLED = RUNGS_UP + ";move_right:70;-:20;throw:40;-:90"

# The generator's three breaks, the same throws as the toll's: the yard, then
# each step of the stair. The arcs are timed so none lands on this route.
GENERATOR_LOOP = TOLL_PAID

# Act 4's throne up to the dais: the gallery, the shelf's gem, three
# pedestals. Two gems ride in from the earlier rooms (the scene's
# starting_gems).
THRONE_PREFIX = (
	"move_right:40;move_right,jump:14;-:30;throw:4;-:30;move_right:4;-:2;"
	"move_right,jump:14;-:30;move_right,jump:14;-:30;move_right:30;-:6;throw:4;-:60;"
	"move_right:62;move_right,jump:14;move_right:20;move_right,jump:14;move_right:20;"
	"move_right,jump:14;move_right:30;-:4"
)
THRONE_BRIDGED = THRONE_PREFIX + ";throw:4;move_left:16"

SCENARIOS: list[dict] = [
	{
		"name": "Screenshot the room",
		"scene": "res://scenes/rooms/room_m0.tscn",
		"out": "room_m0.png",
		"input": "move_right:2",
		"zoom": 0.38,
		"centre": (800, 180),
		"checks": [],
	},
	{
		"name": "Screenshot an embedded sword",
		"scene": "res://scenes/rooms/room_m2.tscn",
		"out": "room_m2_embed.png",
		"input": "move_left:10;throw:6;-:45",
		"zoom": 0.5,
		"centre": (250, 240),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "throwing into wood from a safe distance should not have killed the hero"},
			{"type": "contains", "pattern": "sword embedded",
				"message": "the throw should have embedded in the wood, not bounced or fallen"},
			{"type": "contains", "pattern": "sound played sword_embed.wav",
				"message": "embedding should have played the embed cue, not stayed quiet"},
		],
	},
	{
		"name": "Cross the M2 gap on a sword in the hoarding",
		"scene": "res://scenes/rooms/room_m2_gap.tscn",
		"out": "room_m2_gap.png",
		"input": "-:20;throw:4;-:40;move_right,jump:14;move_right:6;-:30;move_right,jump:16;move_right:16;-:20",
		"zoom": 0.5,
		"centre": (440, 250),
		"checks": [
			{"type": "player_position", "min_x": 488.0, "max_y": 250.0,
				"message": "the hero should be standing on the far side, past the hoarding"},
			{"type": "contains", "pattern": "sword embedded",
				"message": "the step should be a sword embedded in the hoarding"},
		],
	},
	{
		"name": "Screenshot the gate a sword opened",
		"scene": "res://scenes/rooms/room_m2_switch.tscn",
		"out": "room_m2_switch.png",
		"input": "move_left:10;throw:6;-:40",
		"zoom": 0.55,
		"centre": (220, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"switch at .* HELD",
				"message": "the embedded sword should be holding the switch down"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the switch being held should have opened the gate"},
		],
	},
	{
		"name": "Screenshot lava, and time a death",
		"scene": "res://scenes/rooms/room_m3.tscn",
		"out": "room_m3.png",
		"input": "move_right:100;-:60",
		"zoom": 0.55,
		"centre": (350, 220),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "walking off the ledge into lava did not kill anybody"},
		],
	},
	{
		"name": "Screenshot a respawn at a brazier",
		"scene": "res://scenes/rooms/room_m3.tscn",
		"out": "room_m3_brazier.png",
		"input": "move_right:86;move_right,jump:20;move_right:120;-:45",
		"zoom": 1.0,
		"centre": (470, 250),
		"checks": [
			{"type": "contains", "pattern": "brazier at (470.0, 320.0) LIT",
				"message": "walking past the second brazier should have lit it"},
			{"type": "contains", "pattern": "checkpoint (470.0, 302.0)",
				"message": "the respawn should have used the second brazier, not the first"},
		],
	},
	{
		"name": "Screenshot the spikes, and die on them",
		"scene": "res://scenes/rooms/room_m3_spikes.tscn",
		"out": "room_m3_spikes.png",
		"input": "move_right:80;-:60",
		"zoom": 1.0,
		"centre": (300, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "walking into the spikes did not kill anybody"},
		],
	},
	{
		"name": "Jump the marginal bed",
		"scene": "res://scenes/rooms/room_m3_spikes.tscn",
		"out": "room_m3_spikes_cleared.png",
		"input": "move_right:62;move_right,jump:20;move_right:84;move_right,jump:20;move_right:40",
		"zoom": 1.0,
		"centre": (650, 250),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the marginal bed killed a run that should have cleared it"},
		],
	},
	{
		"name": "Stand on a falling platform, and ride it in",
		"scene": "res://scenes/rooms/room_m3_falling.tscn",
		"out": "room_m3_falling.png",
		"input": "move_right:60;move_right,jump:16;jump:120",
		"zoom": 1.2,
		"centre": (380, 290),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "standing still on a falling platform did not kill anybody"},
			{"type": "not_contains_regex", "pattern": r"capture: platform .*(shaking|falling|gone)",
				"message": "a platform was still missing after the respawn"},
		],
	},
	{
		"name": "Cross both moats without stopping",
		"scene": "res://scenes/rooms/room_m3_falling.tscn",
		"out": "room_m3_falling_crossed.png",
		"input": (
			"move_right:58;move_right,jump:16;move_right:12;move_right,jump:16;move_right:12;"
			"move_right,jump:16;move_right:29;move_right,jump:16;move_right:12;move_right,jump:16;"
			"move_right:12;move_right,jump:16;move_right:12;move_right,jump:16;move_right:24"
		),
		"zoom": 1.2,
		"centre": (880, 290),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing killed a run that should have made it"},
		],
	},
	{
		"name": "Watch the ferry leave without you",
		"scene": "res://scenes/rooms/room_m3_moving.tscn",
		"out": "room_m3_moving.png",
		"input": "move_right:60;-:24",
		"zoom": 1.2,
		"centre": (200, 290),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "walking into the moat the ferry had left did not kill anybody"},
			{"type": "count_regex", "pattern": r"capture: platform .* home", "count": 2,
				"message": "a ferry was still out in the moat after the respawn"},
		],
	},
	{
		"name": "Die in the second moat, and catch the ferry from the respawn",
		"scene": "res://scenes/rooms/room_m3_moving.tscn",
		"out": "room_m3_moving_respawn.png",
		"input": (
			"move_right:37;-:143;move_right:17;-:76;move_right:8;move_right,jump:30;"
			"move_right:25;-:85;move_right:57;move_right,jump:30;-:40"
		),
		"zoom": 1.0,
		"centre": (620, 270),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: 1 death\(s\)",
				"message": "the respawn missed the ferry and died again"},
			# 548 is RoomM3Moving.ISLAND_END: past it there is no floor.
			{"type": "player_position", "min_x": 548,
				"message": "the hero is back on the island and not on the ferry"},
		],
	},
	{
		"name": "Ride both ferries across",
		"scene": "res://scenes/rooms/room_m3_moving.tscn",
		"out": "room_m3_moving_crossed.png",
		"input": (
			"move_right:37;-:143;move_right:17;-:76;move_right:8;move_right,jump:30;"
			"move_right:25;-:25;move_right,jump:30;-:109;move_right:10;move_right,jump:30;move_right:10"
		),
		"zoom": 1.0,
		"centre": (780, 270),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing killed a run that should have made it"},
		],
	},
	{
		"name": "Ride a jet out of a lava moat",
		"scene": "res://scenes/rooms/room_m3_geysers.tscn",
		"out": "room_m3_geysers.png",
		"input": "move_right:110;-:75;move_right:90",
		"zoom": 1.0,
		"centre": (430, 200),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing killed a run that should have made it"},
			# 508 is RoomM3Geysers.FAR_BANK_START and 224 is the lip it was
			# reached from. Past one and above the other is the far bank.
			{"type": "player_position", "min_x": 508, "max_y": 224,
				"message": "the hero is not up on the far bank"},
		],
	},
	{
		"name": "Step off the lip with nothing coming up",
		"scene": "res://scenes/rooms/room_m3_geysers.tscn",
		"out": "room_m3_geysers_respawn.png",
		"input": "move_right:110;-:157;move_right:170",
		"zoom": 1.0,
		"centre": (500, 180),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: 1 death\(s\)",
				"message": "either the quiet moat did not kill anybody, or the respawn missed the jet"},
			{"type": "player_position", "min_x": 508,
				"message": "the hero is short of the far bank"},
		],
	},
	{
		"name": "Screenshot the enemy bench",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_enemies.png",
		"input": "-:12",
		"zoom": 0.34,
		"centre": (500, 220),
		"checks": [],
	},
	{
		"name": "Walk into an enemy and die",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_touch.png",
		"input": "move_right:80;-:200",
		"zoom": 1.0,
		"centre": (280, 300),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "standing in the scorpion's patrol did not kill anybody"},
			{"type": "contains_regex", "pattern": r"capture: ward took [1-9]",
				"message": "the ward should have taken the first touch"},
		],
	},
	{
		"name": "Kill the scorpion from behind",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_scorpion_behind.png",
		"input": "move_right:45;throw:6;-:40",
		"zoom": 1.0,
		"centre": (280, 300),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the hero should not have died throwing from a safe distance"},
			{"type": "not_contains", "pattern": "scorpion alive",
				"message": "a hit from behind should have killed the scorpion"},
		],
	},
	{
		"name": "A kill since the brazier comes back at a respawn",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_revive.png",
		"input": "move_right:45;throw:6;-:40;debug_respawn:1;-:20",
		"zoom": 1.0,
		"centre": (280, 300),
		"checks": [
			{"type": "contains", "pattern": "scorpion alive",
				"message": "a scorpion killed since the brazier should be back after a respawn"},
		],
	},
	{
		"name": "A kill before the last brazier stays dead",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_stays_dead.png",
		"input": "move_right:45;throw:6;-:40;move_right:110;-:10;debug_respawn:1;-:20",
		"zoom": 1.0,
		"centre": (280, 300),
		"checks": [
			{"type": "contains", "pattern": "brazier at (430.0, 320.0) LIT",
				"message": "the run should have lit the middle brazier before respawning"},
			{"type": "not_contains", "pattern": "scorpion alive",
				"message": "a scorpion killed before the last brazier lit should stay dead"},
		],
	},
	{
		"name": "Bounce a sword off the scorpion's front",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_scorpion_front.png",
		"input": "-:150;move_right:45;throw:6;-:30",
		"zoom": 1.0,
		"centre": (280, 300),
		"checks": [
			{"type": "contains", "pattern": "scorpion alive",
				"message": "a front hit should have bounced off the armour, not killed it"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the hero should not have died throwing from a safe distance"},
		],
	},
	{
		# SPEC.md, the slash (Matt, 2026-10-25): run up behind the scorpion as
		# it walks away and cut it. Free: the hand still holds three.
		"name": "Slash a scorpion in the back",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_slash_back.png",
		"input": "debug_toggle_overlay:1;move_right:78;slash:2;-:30",
		"zoom": 3.0,
		"centre": (310, 290),
		"checks": [
			{"type": "not_contains", "pattern": "scorpion alive",
				"message": "a slash into the scorpion's back should have killed it"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "the slash should not have spent a throwing sword"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the hero should not have died cutting it from behind"},
		],
	},
	{
		# Meet it head on and cut its face from 18 px, inside the 36 px reach:
		# the armour turns the slash as it bounces a throw.
		"name": "A slash at a scorpion's face is turned",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_slash_face.png",
		"input": "debug_toggle_overlay:1;-:150;move_right:64;slash:2;-:2",
		"zoom": 3.0,
		"centre": (290, 290),
		"checks": [
			{"type": "contains", "pattern": "scorpion alive",
				"message": "the armour should have turned a slash at the scorpion's face"},
			{"type": "player_position", "min_x": 262.0,
				"message": "the hero should have been within reach of its face when he cut"},
		],
	},
	{
		# SPEC.md, *The scorpion hunts*: the hero waits 145 px short of the
		# scorpion's range, which its walk never reaches but its sight (160)
		# does. Walking back toward him, it sees him, leaves its range and
		# comes after him.
		"name": "A scorpion that sees you comes after you",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_scorpion_hunts.png",
		"input": "move_right:18;-:360",
		"zoom": 1.0,
		"centre": (200, 300),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: ward took [1-9]",
				"message": "the scorpion should have left its range and caught a hero it could see"},
		],
	},
	{
		# The same wait from the brazier, 200 px short: past its sight, so it
		# never sees him, and walks its range.
		"name": "A scorpion does not hunt a hero out of its sight",
		"scene": "res://scenes/rooms/room_m4_enemies.tscn",
		"out": "room_m4_scorpion_unseen.png",
		"input": "-:330",
		"zoom": 1.0,
		"centre": (200, 300),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "a hero out of its sight should never have been hunted"},
			{"type": "contains_regex", "pattern": r"scorpion alive at \((2[4-9][0-9]|[34][0-9][0-9])\.",
				"message": "a scorpion that saw nobody should still be inside its range"},
		],
	},
	{
		"name": "Screenshot the dragon's arena",
		"scene": "res://scenes/rooms/room_m4_dragon.tscn",
		"out": "room_m4_dragon.png",
		"input": "debug_toggle_overlay:1;-:12",
		"zoom": 0.7,
		"centre": (280, 260),
		"checks": [],
	},
	{
		"name": "Bounce the only sword off the dragon's body",
		"scene": "res://scenes/rooms/room_m4_dragon.tscn",
		"out": "room_m4_dragon_bounce.png",
		"input": "move_right:18;move_right,jump:8;move_right:24;move_right:20;-:5;throw:6;-:30",
		"zoom": 1.0,
		"centre": (280, 280),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "throwing from a safe distance should not have killed the hero"},
			{"type": "contains_regex", "pattern": r"dragon.*alive",
				"message": "a fresh throw should have bounced off the dragon, not killed it"},
		],
	},
	{
		"name": "Get caught by the dragon's breath",
		"scene": "res://scenes/rooms/room_m4_dragon.tscn",
		"out": "room_m4_dragon_breath.png",
		"input": "move_right:18;move_right,jump:8;move_right:25;-:3;move_right:4;-:230",
		"zoom": 1.0,
		"centre": (220, 280),
		"checks": [
			{"type": "contains", "pattern": "capture: ward took 1 hit(s), 0 left",
				"message": "standing where the breath reaches should have cost the ward over a full period"},
		],
	},
	{
		"name": "Embed past the dragon and recall it home through the body",
		"scene": "res://scenes/rooms/room_m4_dragon.tscn",
		"out": "room_m4_dragon_recall.png",
		"input": (
			"move_right:18;move_right,jump:8;move_right:24;throw:6;-:40;move_right:20;-:5;"
			"throw:25;-:20"
		),
		"zoom": 1.0,
		"centre": (280, 280),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the hero should not have died pulling this off"},
			{"type": "contains", "pattern": "capture: no enemies remaining",
				"message": "the recall should have killed the dragon"},
			{"type": "contains", "pattern": "1 sword(s) held",
				"message": (
					"BUILD_PLAN.md's M11 done-when is beating the dragon without spending a "
					"sword: it should have come home"
				)},
		],
	},
	{
		"name": "Screenshot the floor plate bench",
		"scene": "res://scenes/rooms/room_m4_plate.tscn",
		"out": "room_m4_plate.png",
		"input": "-:5",
		"zoom": 1.0,
		"centre": (250, 260),
		"checks": [],
	},
	{
		"name": "Stand on the plate and open the gate",
		"scene": "res://scenes/rooms/room_m4_plate.tscn",
		"out": "room_m4_plate_open.png",
		"input": "move_right:65;-:10",
		"zoom": 1.0,
		"centre": (250, 260),
		"checks": [
			{"type": "contains_regex", "pattern": r"plate at .* HELD",
				"message": "standing on the plate should have held it down"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the gate should have opened with the plate held"},
		],
	},
	{
		"name": "Leave a sword on the plate from the ladder",
		"scene": "res://scenes/rooms/room_m4_plate.tscn",
		"out": "room_m4_plate_sword.png",
		"input": (
			# Stays up the ladder, so it is the sword and not the hero's own
			# weight on the plate. A missed return that arrives exactly over
			# the hero falls rather than hanging there (N1).
			"move_right:65;move_left:2;-:5;throw:6;-:5;climb_up:80;-:30"
		),
		"zoom": 1.0,
		"centre": (250, 260),
		"checks": [
			{"type": "contains", "pattern": "sword grounded",
				"message": "the missed throw should have landed grounded, not caught or destroyed"},
			{"type": "contains_regex", "pattern": r"plate at .* HELD",
				"message": "the grounded sword should have held the plate down"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the gate should be open with the sword weighing the plate"},
		],
	},
	{
		"name": "Screenshot the dormant bench",
		"scene": "res://scenes/rooms/room_m4_dormant.tscn",
		"out": "room_m4_dormant.png",
		"input": "-:10",
		"zoom": 1.0,
		"centre": (200, 260),
		"checks": [
			{"type": "contains", "pattern": "scorpion (dormant) alive",
				"message": "the scorpion should start dormant"},
			{"type": "contains_regex", "pattern": r"plate at .* HELD",
				"message": "the dormant scorpion's own weight should hold the plate down"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the gate should already be open before the hero arrives"},
		],
	},
	{
		"name": "Wake the dormant scorpion by approaching it",
		"scene": "res://scenes/rooms/room_m4_dormant.tscn",
		"out": "room_m4_dormant_wake.png",
		# Its warning (GAMEPLAY.md rule 4) holds it asleep a half second more.
		"input": "move_right:50;-:36",
		"zoom": 1.0,
		"centre": (220, 260),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "approaching alone should not have killed the hero"},
			{"type": "contains", "pattern": "scorpion alive",
				"message": "getting this close should have woken the scorpion"},
		],
	},
	{
		# GAMEPLAY.md rule 1: before anything can hurt you, the clearing runs
		# into a course of runs and jumps (a ditch, a ledge, a wide ditch, a
		# stump). Falling in a ditch costs seconds, never a life.
		"name": "Act 1 forest: the first minute is runs and jumps, and nothing can hurt you",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_course.png",
		"at": (120, 800),
		"input": "move_right:60;move_right,jump:24;move_right:20;move_right,jump:24;move_right:10;move_right,jump:24;move_right:10;move_right,jump:24;move_right:10;move_right,jump:24;move_right:6;move_right,jump:24;move_right:10;move_right,jump:24;move_right:40",
		"zoom": 1.0,
		"centre": (600, 700),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the course has nothing in it that can kill"},
			{"type": "player_position", "min_x": 780, "max_x": 1200,
				"message": "runs and jumps carry the hero over the course to the oak"},
		],
	},
	{
		"name": "Act 1 forest: the clearing is safe to throw and catch in",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_clearing.png",
		"input": "move_right:6;-:4;throw:4;-:70",
		"zoom": 1.0,
		"centre": (320, 700),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "a throw in the clearing should come home and be caught"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nothing in the clearing should kill"},
		],
	},
	{
		"name": "Act 1 forest: kill the scorpion asleep under the oak with a throw in its back",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_sleeper.png",
		"at": (1148, 800),
		"input": "move_right:2;-:8;throw:4;-:50",
		"zoom": 1.0,
		"centre": (1048, 700),
		"checks": [
			{"type": "not_contains", "pattern": "scorpion (dormant) alive at (1224.",
				"message": "a throw into the sleeping scorpion's back did not kill it"},
			{"type": "contains", "pattern": "2 sword(s) held",
				"message": "the thrown sword should be out of the hand"},
			{"type": "contains", "pattern": "sword grounded",
				"message": "and lying where it struck, not lost"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died under the oak"},
		],
	},
	{
		"name": "Act 1 forest: a throw into the woken scorpion's face is knocked down",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_armour.png",
		"at": (1154, 800),
		"input": "move_right:12;-:400;throw:4;-:30",
		"zoom": 1.0,
		"centre": (1088, 700),
		"checks": [
			{"type": "contains_regex", "pattern": r"scorpion alive at \(1[1-3][0-9][0-9]\.",
				"message": "the woken scorpion should have survived a throw into its armour"},
			{"type": "contains_regex", "pattern": r"capture: sword (falling|grounded)",
				"message": "the armour should have knocked the sword down at its feet"},
		],
	},
	{
		"name": "Act 1 forest: the first vine climbs all the way to the branch",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_vine.png",
		"at": (1384, 800),
		"input": "move_right:10;climb_up:220;move_right:12;-:20",
		"zoom": 1.0,
		"centre": (1448, 600),
		"checks": [
			{"type": "player_position", "min_x": 1424, "max_x": 1552, "max_y": 530,
				"message": "the hero should be standing on the branch at the vine's top"},
		],
	},
	{
		"name": "Act 1 forest: the vine up the oak's trunk climbs to its crown bough",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_oak.png",
		"at": (1176, 800),
		"input": "climb_up:400;move_right:20;-:20",
		"zoom": 1.0,
		"centre": (1248, 400),
		"checks": [
			{"type": "player_position", "min_x": 1200, "max_x": 1296, "max_y": 275,
				"message": "the hero should be standing on top of the oak"},
		],
	},
	{
		"name": "Act 1 forest: off the oak's vine onto a bough beside it",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_bough.png",
		"at": (1176, 800),
		"input": "climb_up:150;move_left:30;-:40",
		"zoom": 1.0,
		"centre": (1128, 600),
		"checks": [
			{"type": "player_position", "min_x": 1008, "max_x": 1152, "max_y": 590,
				"message": "the hero should be standing on the left bough, off the vine"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "stepping off the vine should not kill"},
		],
	},
	{
		"name": "Act 1 forest: the first river branches, the cracked one included, can be jumped",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_river.png",
		"at": (1528, 544),
		# The wait is for the river's bat, which has a path of its own now:
		# a run started here goes in the middle of two clear seconds.
		"input": "-:96;move_right:5;move_right,jump:14;move_right:13;move_right:12;move_right,jump:14;move_right:13;-:30",
		"zoom": 1.0,
		"centre": (1648, 480),
		"checks": [
			{"type": "player_position", "min_x": 1712, "max_x": 1824, "max_y": 530,
				"message": "the hero should be standing on the third branch"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing should not kill a hero who keeps moving"},
		],
	},
	{
		"name": "Act 1 forest: from the island up onto the next cracked branch and on",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_island.png",
		"at": (2268, 624),
		"input": "move_right:9;move_right,jump:14;move_right:13;-:30",
		"zoom": 1.0,
		"centre": (2328, 560),
		"checks": [
			{"type": "player_position", "min_x": 2352, "max_x": 2432, "max_y": 580,
				"message": "the hero should be standing on the branch past the cracked one"},
		],
	},
	{
		# The original's portal (`Portal`): the island's door opens first. Run
		# into it and come out of the canopy's.
		"name": "Act 1 forest: the island's portal brings you up in the canopy",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_portal_up.png",
		"at": (2040, 672),
		"input": "move_right:24;-:40",
		"zoom": 1.0,
		"centre": (3048, 200),
		"checks": [
			{"type": "player_position", "min_x": 3068, "max_x": 3148, "max_y": 180,
				"message": "the hero should be standing in the canopy's door"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "a portal should not kill"},
		],
	},
	{
		# The same run in the gap after the island's turn: a shut door is a
		# wall's picture, and you stand in front of it.
		"name": "Act 1 forest: a shut portal takes you nowhere",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_portal_shut.png",
		"at": (2040, 672),
		"input": "-:192;move_right:24;-:20",
		"zoom": 1.0,
		"centre": (2128, 600),
		"checks": [
			{"type": "player_position", "min_x": 2112, "max_x": 2144, "min_y": 640,
				"message": "the hero should still be at the island's door"},
		],
	},
	{
		# Both ways (`LEVELS.md`): standing in the canopy's door, its turn
		# comes after the island's, and it sends you back down.
		"name": "Act 1 forest: the canopy's portal takes you back to the island",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_portal_back.png",
		"at": (3098, 192),
		"input": "-:300",
		"zoom": 1.0,
		"centre": (2128, 600),
		"checks": [
			{"type": "player_position", "min_x": 2112, "max_x": 2144, "min_y": 640,
				"message": "the hero should have come out of the island's door"},
		],
	},
	{
		"name": "Act 1 forest: the portal past the nest brings you down at the moat",
		"scene": "res://scenes/rooms/act1_forest.tscn",
		"out": "act1_forest_portal_down.png",
		"at": (4678, 672),
		"input": "move_right:14;-:40",
		"zoom": 1.0,
		"centre": (5148, 700),
		"checks": [
			{"type": "player_position", "min_x": 5152, "max_x": 5198, "min_y": 760,
				"message": "the hero should be standing at the moat's door"},
		],
	},
	{
		"name": "Act 1 wall: from the sill, a throw kills the guard head on",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_sill.png",
		"at": (960, 404),
		"input": "-:270;throw:4;-:40",
		"zoom": 1.4,
		"centre": (1060, 380),
		"checks": [
			{"type": "not_contains_regex", "pattern": r"scorpion alive at \(1[0-9]{3}\.",
				"message": "a throw from the sill should land on top of the guard and kill it facing you"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the guard never comes out of the passage"},
		],
	},
	{
		"name": "Act 1 wall: from the walk, the same throw meets the guard's face",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_walk.png",
		"at": (984, 416),
		"input": "-:270;throw:4;-:40",
		"zoom": 1.4,
		"centre": (1060, 380),
		"checks": [
			{"type": "contains_regex", "pattern": r"scorpion alive at \(1[0-9]{3}\.",
				"message": "a level throw at a scorpion facing you should hit its armour"},
		],
	},
	{
		"name": "Act 1 wall: the breach is crossed on slabs that fall",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_breach.png",
		"at": (1400, 416),
		"input": "move_right:20;move_right,jump:16;move_right:13;move_right,jump:16;move_right:13;move_right,jump:16;move_right:13;move_right,jump:16;move_right:13;-:20",
		"zoom": 1.0,
		"centre": (1640, 420),
		"checks": [
			{"type": "player_position", "min_x": 1792, "max_x": 1856, "max_y": 400,
				"message": "the hero should be on the landing past the breach"},
			{"type": "contains", "pattern": "gone",
				"message": "the slabs should have fallen behind the hero"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died crossing"},
		],
	},
	{
		"name": "Act 1 wall: the high road, bats first, then the scaffolds",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_high_road.png",
		"at": (1264, 224),
		"input": "-:1;throw:4;-:40;throw:4;-:40;throw:4;-:40;move_right,jump:16;move_right:13;move_right,jump:16;move_right:13;-:25;throw:4;-:30;throw:4;-:30;move_right:4;move_right,jump:16;move_right:17;move_right,jump:16;move_right:17;move_right:30;-:10",
		"zoom": 1.0,
		"centre": (1520, 240),
		"checks": [
			{"type": "player_position", "min_x": 1648, "max_y": 245,
				"message": "the hero should be on the last scaffold, by the ladder down"},
			{"type": "not_contains_regex", "pattern": r"bat alive at \(1[3-7][0-9]{2}\.",
				"message": "both high-road bats should die to throws along the line"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died on the high road"},
		],
	},
	{
		"name": "Act 1 wall: lighting the hall's brazier lights the hall",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_hall_lit.png",
		"at": (1690, 608),
		"input": "move_right:10;-:260",
		"zoom": 1.0,
		"centre": (1400, 500),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9] of [0-9]+ torch",
				"message": "the light should have rolled out and caught the hall's torches and baskets"},
		],
	},
	{
		"name": "Act 1 wall: the hall is dark until a fire is lit",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_hall_dark.png",
		"at": (1230, 608),
		"input": "-:30",
		"zoom": 1.0,
		"centre": (1400, 500),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: 0 of [0-9]+ torch",
				"message": "nothing should burn before he lights something"},
		],
	},
	{
		"name": "Act 1 wall: the beacon on the west roof opens the vault",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_beacon.png",
		"at": (920, 320),
		"input": "move_left:30;-:60",
		"zoom": 1.0,
		"centre": (1000, 400),
		"checks": [
			{"type": "contains", "pattern": "gate at (1064.0, 464.0) OPEN",
				"message": "lighting the beacon should have raised the hidden gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nothing should reach him at the beacon"},
		],
	},
	{
		"name": "Act 1 wall: wood holds a thrown sword, and recall brings it home",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_recall.png",
		"at": (1990, 512),
		"input": "-:8;throw:4;-:40;throw:40;-:60",
		"zoom": 1.4,
		"centre": (2020, 480),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "recall should have brought the embedded sword back to hand"},
			{"type": "contains", "pattern": "no swords in play",
				"message": "nothing should be left in the wooden hurdle after a recall"},
		],
	},
	{
		"name": "Act 1 wall: a fourth throw sends the oldest sword home, so three at most are out",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_fourth_throw.png",
		"at": (1944, 512),
		"input": "-:8;throw:4;-:30;throw:4;-:30;throw:4;-:30;throw:4;-:60",
		"zoom": 1.4,
		"centre": (1990, 480),
		"checks": [
			{"type": "player_position", "min_x": 1934, "max_x": 1954,
				"message": "the hero should be standing in the chest"},
			{"type": "count_regex", "pattern": r"capture: sword embedded", "count": 3,
				"message": "three swords should be stuck in the wooden hurdle, never four"},
			{"type": "contains", "pattern": "0 sword(s) held",
				"message": "the whole set is out, and the chest gives nothing now"},
		],
	},
	{
		"name": "Act 1 wall: the bailey's switch is ahead of the yard, and a throw raises the gate",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_bailey_switch.png",
		"at": (2800, 576),
		"input": "-:8;throw:4;-:90",
		"zoom": 1.0,
		"centre": (2960, 470),
		"checks": [
			{"type": "contains", "pattern": "switch at (2904.0, 560.0) HELD",
				"message": "a throw straight ahead from the yard should land in the switch"},
			{"type": "contains", "pattern": "gate at (3152.0, 448.0) OPEN",
				"message": "the switch should have raised the bailey gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nothing in the bailey should have killed"},
		],
	},
	{
		"name": "Act 1 wall: cross the ditch by standing on a sword in the hoarding",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_ditch.png",
		"at": (3440, 512),
		"input": "-:12;throw:4;-:40;move_right,jump:14;move_right:6;-:30;move_right,jump:16;move_right:16;-:20",
		"zoom": 1.4,
		"centre": (3520, 450),
		"checks": [
			{"type": "player_position", "min_x": 3536, "max_y": 440,
				"message": "the hero should be standing on the far side, past the hoarding"},
			{"type": "contains", "pattern": "sword embedded",
				"message": "the step should be a sword embedded in the hoarding"},
			{"type": "contains", "pattern": "no deaths",
				"message": "nobody should have died crossing"},
		],
	},
	{
		"name": "Act 1 wall: the castle's plinth is its switch, and a throw raises the last gate",
		"scene": "res://scenes/rooms/act1_wall_old.tscn",
		"out": "act1_wall_old_castle_gate.png",
		"at": (3800, 576),
		"input": "-:8;throw:4;-:90",
		"zoom": 1.4,
		"centre": (3900, 500),
		"checks": [
			{"type": "contains", "pattern": "switch at (3912.0, 560.0) HELD",
				"message": "a throw straight ahead from the gate yard should land in the plinth's switch"},
			{"type": "contains", "pattern": "gate at (3952.0, 480.0) OPEN",
				"message": "the switch should have raised the castle gate"},
		],
	},
	{
		# Act 2's one level, beat 4: the vent at the foot of the first slabs'
		# pit throws you back up to the undercroft's bank. A fall costs the
		# way back up, never a life.
		"name": "Act 2 caverns: the vent throws a fallen hero back up to the bank",
		"scene": "res://scenes/rooms/act2_caverns.tscn",
		"out": "act2_caverns_vent.png",
		"at": (848, 320),
		"input": "-:100;move_left:10;-:30",
		"zoom": 1.0,
		"centre": (800, 220),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the vent should not kill"},
			{"type": "player_position", "max_x": 830, "max_y": 228,
				"message": "the hero should be back up on the bank before the slabs"},
		],
	},
	{
		# Beat 14: the rising shaft. Its tide climbs past the ledge at a pace
		# you can see coming, and the alcove at the flue's foot, outside the
		# shaft, is where you watch it from.
		"name": "Act 2 caverns: the shaft's tide climbs while the alcove stays dry",
		"scene": "res://scenes/rooms/act2_caverns.tscn",
		"out": "act2_caverns_shaft.png",
		"at": (5500, 672),
		"input": "-:240",
		"zoom": 1.0,
		"centre": (5380, 600),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the alcove is outside the shaft's tide"},
		],
	},
	{
		"name": "Act 2: ride both jets up the geyser shaft",
		"scene": "res://scenes/rooms/act2_geysers.tscn",
		"out": "act2_geysers_ride.png",
		"input": "move_right:110;-:75;move_right:90",
		"zoom": 1.0,
		"centre": (430, 200),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the climb killed a run that should have made it"},
			{"type": "player_position", "min_x": 508, "max_y": 224,
				"message": "the hero is not up on the far bank"},
		],
	},
	{
		"name": "Act 2: kill the causeway bat from the island, then cross",
		"scene": "res://scenes/rooms/act2_causeway.tscn",
		"out": "act2_causeway_crossed.png",
		"input": (
			"move_right:58;move_right,jump:16;move_right:12;move_right,jump:16;move_right:12;"
			"move_right,jump:16;move_right:20;-:90;throw:4;-:70;move_right:22;move_right,jump:16;"
			"move_right:12;move_right,jump:16;move_right:12;move_right,jump:16;move_right:12;"
			"move_right,jump:16;move_right:24"
		),
		"zoom": 1.0,
		"centre": (860, 250),
		"checks": [
			{"type": "contains", "pattern": "no enemies remaining",
				"message": "a timed throw from the island should have killed the bat"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing killed a run that should have made it"},
			{"type": "player_position", "min_x": 944,
				"message": "the hero is not on the far bank"},
		],
	},
	{
		"name": "Act 2: wait out a high tide on a refuge",
		"scene": "res://scenes/rooms/act2_tide.tscn",
		"out": "act2_tide_refuge.png",
		"input": "move_right:102;move_right,jump:14;move_right:4;-:200",
		"zoom": 1.0,
		"centre": (500, 250),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "a hero on the refuge should have outlasted the high tide"},
			{"type": "player_position", "min_x": 431, "max_x": 489, "max_y": 270,
				"message": "the hero should be standing on the first refuge"},
		],
	},
	{
		"name": "Act 2: a high tide kills a hero left in the passage",
		"scene": "res://scenes/rooms/act2_tide.tscn",
		"out": "act2_tide_flooded.png",
		"input": "move_right:70;-:200",
		"zoom": 1.0,
		"centre": (500, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: 1 death\(s\)",
				"message": "standing in the passage through a high tide should kill"},
		],
	},
	{
		"name": "Act 2: climb the mine on two swords, kill the eyeball, recall both",
		"scene": "res://scenes/rooms/act2_mine.tscn",
		"out": "act2_mine_climbed.png",
		"input": (
			"move_right:99;-:12;throw:4;-:40;move_right,jump:14;move_right:6;-:30;"
			"move_right,jump:16;move_right:16;-:20;-:10;throw:4;-:30;move_right:76;-:12;"
			"throw:4;-:40;move_right,jump:14;move_right:6;-:30;move_right,jump:16;"
			"move_right:16;-:20;throw:40;-:90"
		),
		"zoom": 1.0,
		"centre": (860, 200),
		"checks": [
			{"type": "player_position", "min_x": 888, "max_y": 190,
				"message": "the hero should be on the top level"},
			{"type": "contains", "pattern": "no enemies remaining",
				"message": "the throw from the landing should have killed the eyeball"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "recall should have brought home both steps and the sword that killed the eyeball"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died on the climb"},
		],
	},
	{
		"name": "Act 2: chain the dragon with a recall and walk on past it",
		"scene": "res://scenes/rooms/act2_lair.tscn",
		"out": "act2_lair_chained.png",
		"input": (
			"move_right:18;move_right,jump:8;move_right:24;throw:6;-:40;move_right:20;-:5;"
			"throw:25;-:20;move_right:80;-:20"
		),
		"zoom": 1.6,
		"centre": (380, 260),
		"checks": [
			{"type": "contains", "pattern": "capture: no enemies remaining",
				"message": "the recall should have chained the dragon"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "a chained dragon should no longer kill on contact"},
			{"type": "player_position", "min_x": 430,
				"message": "the hero should have walked under the timber past the dragon"},
			{"type": "contains", "pattern": "1 sword(s) held",
				"message": "the fight should have cost nothing: the room's one sword is back in hand"},
		],
	},
	{
		"name": "Act 3 bench: a sword in the seam carries current to the switch",
		"scene": "res://scenes/rooms/room_m12_circuit.tscn",
		"out": "room_m12_bridged.png",
		"input": "move_left:2;-:10;throw:4;-:40",
		"zoom": 1.2,
		"centre": (240, 240),
		"checks": [
			{"type": "contains", "pattern": "sword embedded",
				"message": "the sword should have bitten the metal either side of the seam"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "current through the bridged seam should have opened the gate"},
		],
	},
	{
		"name": "Act 3 bench: recalling the bridge drops the gate",
		"scene": "res://scenes/rooms/room_m12_circuit.tscn",
		"out": "room_m12_recalled.png",
		"input": "move_left:2;-:10;throw:4;-:40;throw:30;-:60",
		"zoom": 1.0,
		"centre": (240, 240),
		"checks": [
			{"type": "contains", "pattern": "1 sword(s) held",
				"message": "the recall should have brought the only sword home"},
			{"type": "contains_regex", "pattern": r"gate at .* SHUT",
				"message": "with the bridge gone the gate should have dropped"},
		],
	},
	{
		"name": "Act 3 bench: live metal kills",
		"scene": "res://scenes/rooms/room_m12_circuit.tscn",
		"out": "room_m12_live_plate.png",
		"input": "move_left:30;-:10",
		"zoom": 1.0,
		"centre": (240, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9][0-9]* death",
				"message": "stepping on the live plate should have killed"},
		],
	},
	{
		"name": "Act 3: bridge the hall's seam and the gate rises",
		"scene": "res://scenes/rooms/act3_hall.tscn",
		"out": "act3_hall_bridged.png",
		"input": "move_right:160;-:20;move_left:2;-:10;throw:4;-:40",
		"zoom": 1.2,
		"centre": (600, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "a sword across the seam should have opened the gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "dropping past the recessed live face should be safe"},
		],
	},
	{
		"name": "Act 3: the insulator's wooden seam carries nothing",
		"scene": "res://scenes/rooms/act3_insulator.tscn",
		"out": "act3_insulator_decoy.png",
		"input": "move_right:160;-:30;move_left:2;-:10;throw:4;-:40",
		"zoom": 1.2,
		"centre": (600, 250),
		"checks": [
			{"type": "contains", "pattern": "sword embedded",
				"message": "the sword should have bitten the copper and the wood"},
			{"type": "contains_regex", "pattern": r"gate at .* SHUT",
				"message": "copper over wood carries no current, so the gate stays shut"},
		],
	},
	{
		"name": "Act 3: the insulator's copper seam, thrown from the step, opens it",
		"scene": "res://scenes/rooms/act3_insulator.tscn",
		"out": "act3_insulator_bridged.png",
		"input": (
			"move_right:160;-:30;move_left:2;-:10;throw:4;-:40;move_right,jump:14;"
			"move_right:4;-:20;move_left:2;-:10;throw:4;-:40"
		),
		"zoom": 1.2,
		"centre": (600, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the copper seam bridged from the step should have opened the gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 3: bridging while standing on the copper floor kills",
		"scene": "res://scenes/rooms/act3_floor.tscn",
		"out": "act3_floor_shocked.png",
		"input": "move_right:160;-:20;move_left:2;-:10;throw:4;-:40",
		"zoom": 1.0,
		"centre": (600, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: 1 death",
				"message": "the current let through should have run through the hero's feet"},
		],
	},
	{
		"name": "Act 3: step off the copper, then bridge",
		"scene": "res://scenes/rooms/act3_floor.tscn",
		"out": "act3_floor_bridged.png",
		"input": "move_right:160;-:10;move_right:30;-:20;move_left:2;-:10;throw:4;-:40",
		"zoom": 1.2,
		"centre": (620, 250),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "throwing from the stone should be safe"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "the bridged seam should have opened the gate"},
		],
	},
	{
		"name": "Act 3: one of two seams in series opens nothing",
		"scene": "res://scenes/rooms/act3_series.tscn",
		"out": "act3_series_one.png",
		"input": "move_right:160;-:30;move_left:2;-:10;throw:4;-:40",
		"zoom": 1.0,
		"centre": (600, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* SHUT",
				"message": "one bridged seam of two should leave the gate shut"},
		],
	},
	{
		"name": "Act 3: both seams in series open the gate",
		"scene": "res://scenes/rooms/act3_series.tscn",
		"out": "act3_series_both.png",
		"input": (
			"move_right:160;-:30;move_left:2;-:10;throw:4;-:40;move_right,jump:14;"
			"move_right:4;-:20;move_left:2;-:10;throw:4;-:40"
		),
		"zoom": 1.2,
		"centre": (620, 250),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "both seams bridged should open the gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 3: the toll takes every sword to open the gate",
		"scene": "res://scenes/rooms/act3_toll.tscn",
		"out": "act3_toll_paid.png",
		"input": TOLL_PAID,
		"zoom": 1.2,
		"centre": (640, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "three bridged seams should open the gate"},
			{"type": "contains", "pattern": "0 sword(s) held",
				"message": "and leave nothing in hand"},
			{"type": "count_regex", "pattern": r"sword embedded at \(552\.0", "count": 3,
				"message": "each sword should stand out of the face, not sink through a seam"},
		],
	},
	{
		"name": "Act 3: recall past the toll and climb out",
		"scene": "res://scenes/rooms/act3_toll.tscn",
		"out": "act3_toll_out.png",
		"input": TOLL_PAID + (
			";move_right:120;-:20;throw:40;-:60;throw:4;-:40;move_right:14;-:20;"
			"move_right,jump:14;-:20;move_right,jump:14;move_right:60"
		),
		"zoom": 1.2,
		"centre": (1040, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"gate at .* SHUT",
				"message": "the recall should have dropped the gate behind the hero"},
			{"type": "player_position", "min_x": 1180.0, "max_y": 260.0,
				"message": "the hero should be up on the way out"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 3: a rung in live copper kills",
		"scene": "res://scenes/rooms/act3_rungs.tscn",
		"out": "act3_rungs_live.png",
		"input": (
			"move_right:60;-:4;move_right,jump:14;move_right:30;-:30;move_left:9;-:20;"
			"move_right:1;-:10;throw:4;-:30;move_right,jump:14;-:30"
		),
		"zoom": 1.6,
		"centre": (380, 260),
		"checks": [
			{"type": "contains", "pattern": "1 death(s)",
				"message": "stepping onto a sword in live copper should kill"},
		],
	},
	{
		"name": "Act 3: recall from the bridge and every sword comes home",
		"scene": "res://scenes/rooms/act3_rungs.tscn",
		"out": "act3_rungs_bridge.png",
		"input": RUNGS_RECALLED,
		"zoom": 1.0,
		"centre": (700, 220),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "recalled from above, the rungs should fly over the barrier"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 3: recall from beyond the barrier and the rungs burn, back to the hand",
		"scene": "res://scenes/rooms/act3_rungs.tscn",
		"out": "act3_rungs_lost.png",
		"input": RUNGS_UP + ";move_right:110;-:40;throw:40;-:90",
		"zoom": 1.0,
		"centre": (700, 220),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "the two rungs burn in the live field and come back to the hand: never lost"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 3: two wooden steps out of the rungs room",
		"scene": "res://scenes/rooms/act3_rungs.tscn",
		"out": "act3_rungs_out.png",
		"input": RUNGS_RECALLED + (
			";move_right:40;-:40;throw:4;-:40;move_right:6;-:4;move_right,jump:14;-:30;"
			"move_right,jump:16;-:30;throw:4;-:40;move_right:8;-:4;move_right,jump:14;-:30;"
			"move_right,jump:16;move_right:40"
		),
		"zoom": 1.0,
		"centre": (900, 220),
		"checks": [
			{"type": "player_position", "min_x": 1060.0, "max_y": 190.0,
				"message": "the hero should be up on the way out"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		# Its casing is metal it will not bite, so a sword clangs off it and
		# drops like one off stone (S1, Matt, 2026-12-16).
		"name": "Act 3: a sword thrown at the generator clangs off it",
		"scene": "res://scenes/rooms/act3_generator.tscn",
		"out": "act3_generator_thrown.png",
		"input": (
			"move_right:157;-:40;move_right,jump:14;-:30;move_right,jump:14;-:30;"
			"move_right:1;-:4;throw:4;-:30"
		),
		"zoom": 1.0,
		"centre": (700, 220),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: sword (falling|grounded)",
				"message": "the sword thrown at the casing should have dropped off it"},
			{"type": "not_contains", "pattern": "capture: sword embedded",
				"message": "and not stuck in it"},
			{"type": "contains", "pattern": "capture: generator live",
				"message": "the generator cannot be beaten by throwing"},
		],
	},
	{
		"name": "Act 3: standing still under the generator's arc kills",
		"scene": "res://scenes/rooms/act3_generator.tscn",
		"out": "act3_generator_struck.png",
		"input": "move_right:157;-:150",
		"zoom": 1.0,
		"centre": (700, 220),
		"checks": [
			{"type": "contains", "pattern": "1 death(s)",
				"message": "the arc should strike where the hero stood"},
		],
	},
	{
		"name": "Act 3: bridge all three breaks and the generator shorts",
		"scene": "res://scenes/rooms/act3_generator.tscn",
		"out": "act3_generator_shorted.png",
		"input": GENERATOR_LOOP + ";move_right:30;-:60",
		"zoom": 1.0,
		"centre": (700, 220),
		"checks": [
			{"type": "contains", "pattern": "capture: generator SHORTED",
				"message": "closing the loop should short the generator"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "and lift the gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "dodging the arc after the last throw"},
		],
	},
	{
		"name": "Act 3: recall the swords and walk out past the dead generator",
		"scene": "res://scenes/rooms/act3_generator.tscn",
		"out": "act3_generator_out.png",
		"input": GENERATOR_LOOP + ";move_right:30;-:20;throw:40;-:60;move_right:80",
		"zoom": 1.0,
		"centre": (800, 220),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "a shorted loop is dead copper, so every sword comes home"},
			{"type": "player_position", "min_x": 960.0,
				"message": "the hero should be through the gate"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "M13 bench: one gem set leaves the gate shut",
		"scene": "res://scenes/rooms/room_m13_gems.tscn",
		"out": "room_m13_one_gem.png",
		"input": "move_right:120;-:10",
		"zoom": 1.0,
		"centre": (500, 220),
		"checks": [
			{"type": "contains", "pattern": "2 gem(s) held",
				"message": "three picked up, one set"},
			{"type": "count_regex", "pattern": r"holder FILLED", "count": 1,
				"message": "only the first holder should have its gem"},
			{"type": "contains_regex", "pattern": r"gate at .* SHUT",
				"message": "one break closed of three opens nothing"},
		],
	},
	{
		"name": "M13 bench: three gems close the circuit and open the gate",
		"scene": "res://scenes/rooms/room_m13_gems.tscn",
		"out": "room_m13_three_gems.png",
		"input": (
			"move_right:120;move_right,jump:14;move_right:30;move_right,jump:14;"
			"move_right:30;move_right,jump:14;move_right:60"
		),
		"zoom": 1.0,
		"centre": (500, 220),
		"checks": [
			{"type": "count_regex", "pattern": r"holder FILLED", "count": 3,
				"message": "every holder should have its gem"},
			{"type": "contains_regex", "pattern": r"gate at .* OPEN",
				"message": "and current should reach the switch"},
		],
	},
	{
		"name": "Act 4: cut the gallery's shelf down and take its gem",
		"scene": "res://scenes/rooms/act4_gallery.tscn",
		"out": "act4_gallery_gem.png",
		"input": (
			"move_right:80;move_right,jump:14;-:30;throw:4;-:30;move_right:4;-:2;"
			"move_right,jump:14;-:30;move_right,jump:14;-:30;move_right:30;-:6;throw:4;"
			"-:90;move_right:90;-:30"
		),
		"zoom": 1.0,
		"centre": (560, 220),
		"checks": [
			{"type": "contains", "pattern": "capture: shelf CUT",
				"message": "a throw from the gallery should knock the shelf away"},
			{"type": "contains", "pattern": "1 gem(s) held",
				"message": "and the fallen gem should be picked up"},
			{"type": "contains", "pattern": "2 sword(s) held",
				"message": "the shelf sword flew on and came home; the step sword is still in the wood"},
		],
	},
	{
		"name": "Act 4: kill the guard from the step and take its gem",
		"scene": "res://scenes/rooms/act4_guard.tscn",
		"out": "act4_guard_gem.png",
		"input": "move_right:100;-:540;throw:4;-:30;move_right:200;-:10",
		"zoom": 1.0,
		"centre": (600, 220),
		"checks": [
			{"type": "contains", "pattern": "capture: no enemies remaining",
				"message": "a throw from the step should kill the guard head on"},
			{"type": "contains", "pattern": "1 gem(s) held",
				"message": "and the gem it carried should be picked up"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died"},
		],
	},
	{
		"name": "Act 4: three gems, the dais seam, and the dragon finishes Volta",
		"scene": "res://scenes/rooms/act4_throne.tscn",
		"out": "act4_throne_won.png",
		"input": THRONE_BRIDGED + ";-:320;move_right:20;-:30",
		"zoom": 1.0,
		"centre": (900, 200),
		"checks": [
			{"type": "count_regex", "pattern": r"holder FILLED", "count": 3,
				"message": "the two carried gems and the shelf's should all be set"},
			{"type": "contains", "pattern": "capture: chains FREE",
				"message": "current held on the chains should burn them through"},
			{"type": "contains", "pattern": "capture: volta DEFEATED",
				"message": "and the dragon should put Volta in the fire"},
			{"type": "player_position", "min_x": 870.0,
				"message": "the hero should reach the dragon, which is the way out"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the hall's current dies with him, so the dais is safe"},
		],
	},
	{
		"name": "Act 4: Volta's pull tears the bridge out and the burn starts again",
		"scene": "res://scenes/rooms/act4_throne.tscn",
		"out": "act4_throne_pulled.png",
		# Dodge bolts 0 and 1, then bridge just before cast 2, which is a pull.
		"input": THRONE_PREFIX + ";move_left:16;-:100;move_left:16;-:80;move_right:28;-:4;throw:4;-:60",
		"zoom": 1.0,
		"centre": (900, 200),
		"checks": [
			{"type": "contains", "pattern": "STRIKING (pull)",
				"message": "the cast that lands should be a pull"},
			{"type": "contains", "pattern": "capture: chains holding, burn 0.0",
				"message": "a pull mid-burn should leave the chains on, the burn started again"},
			{"type": "not_contains", "pattern": "sword embedded",
				"message": "every embedded sword should have been torn out"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "and nobody should have died, so this is the pull and not a respawn"},
		],
	},
	{
		"name": "Act 4: ride the dragon out between the pillars",
		"scene": "res://scenes/rooms/act4_flight.tscn",
		"out": "act4_flight_out.png",
		"input": "-:205;climb_down:28;-:100;climb_up:39;-:95;climb_down:28;-:100;climb_down:14;-:300",
		"zoom": 1.0,
		"centre": (2100, 180),
		"checks": [
			{"type": "contains", "pattern": "0 crash(es), FINISHED",
				"message": "the course should be flyable with up and down alone"},
		],
	},
	{
		"name": "Act 4: a pillar sends the flight back to the start",
		"scene": "res://scenes/rooms/act4_flight.tscn",
		"out": "act4_flight_crash.png",
		"input": "climb_up:200;-:60",
		"zoom": 1.0,
		"centre": (400, 180),
		"checks": [
			{"type": "contains_regex", "pattern": r"rider at \d+, [1-9]\d* crash",
				"message": "hugging the ceiling should hit the first pillar"},
			{"type": "not_contains", "pattern": "FINISHED",
				"message": "and the flight should start again"},
		],
	},
	{
		"name": "N1 bench: standing on a plate opens the gate it names",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_plate.png",
		"at": (250, 320),
		"input": "-:30",
		"zoom": 2.0,
		"centre": (330, 260),
		"checks": [
			{"type": "contains", "pattern": "plate at (272.0, 316.0) HELD",
				"message": "the hero's weight should hold the plate"},
			{"type": "contains_regex", "pattern": r"gate at \(424\.0, [0-9.]+\) OPEN",
				"message": "and the gate it opens should be open"},
		],
	},
	{
		"name": "N1 bench: stepping off the plate shuts its gate",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_plate_off.png",
		"at": (250, 320),
		"input": "-:30;move_right:30;-:30",
		"zoom": 2.0,
		"centre": (330, 260),
		"checks": [
			{"type": "contains", "pattern": "plate at (272.0, 316.0) free",
				"message": "nothing should be on the plate"},
			{"type": "contains_regex", "pattern": r"gate at \(424\.0, [0-9.]+\) SHUT",
				"message": "so the gate should be shut again"},
		],
	},
	{
		"name": "N1 bench: one of a gate's two switches is not enough",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_one_switch.png",
		"at": (520, 320),
		"input": "-:20;throw:4;-:40",
		"zoom": 2.0,
		"centre": (660, 260),
		"checks": [
			{"type": "contains", "pattern": "switch at (592.0, 304.0) HELD",
				"message": "the throw should hold the first switch"},
			{"type": "contains", "pattern": "switch at (680.0, 272.0) free",
				"message": "a throw from the floor cannot reach the second"},
			{"type": "contains_regex", "pattern": r"gate at \(776\.0, [0-9.]+\) SHUT",
				"message": "so the gate needing both should stay shut"},
		],
	},
	{
		"name": "N1 bench: both switches, the second from on top of the first, open the gate",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_two_switches.png",
		"at": (520, 320),
		"input": "-:20;throw:4;-:40;move_right,jump:14;move_right:8;-:30;throw:4;-:40",
		"zoom": 2.0,
		"centre": (660, 260),
		"checks": [
			{"type": "contains", "pattern": "switch at (592.0, 304.0) HELD",
				"message": "the first switch should be held"},
			{"type": "contains", "pattern": "switch at (680.0, 272.0) HELD",
				"message": "and the second, thrown at from on top of the first"},
			{"type": "contains_regex", "pattern": r"gate at \(776\.0, [0-9.]+\) OPEN",
				"message": "so the gate should open"},
		],
	},
	{
		"name": "N1 bench: the lift carries the hero up a storey to the ledge",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_lift.png",
		"at": (904, 312),
		"input": "-:80;move_right:30;-:10",
		"zoom": 1.0,
		"centre": (960, 240),
		"checks": [
			{"type": "player_position", "min_x": 940, "max_y": 215,
				"message": "the hero should be on the ledge a storey up"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nobody should have died riding it"},
		],
	},
	{
		"name": "N1 bench: the geyser throws the hero up to the shelf",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_geyser.png",
		"at": (968, 224),
		"input": "-:50;move_right:30;-:20",
		"zoom": 1.0,
		"centre": (1040, 180),
		"checks": [
			{"type": "player_position", "min_x": 1000, "max_y": 120,
				"message": "the hero should be on the shelf a storey higher"},
			{"type": "contains", "pattern": "checkpoint (1032.0",
				"message": "and have lit the shelf's brazier"},
		],
	},
	{
		"name": "N1 bench: the ant comes down the hollow's wall and along its floor",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_ant.png",
		"at": (1600, 320),
		"input": "-:300",
		"zoom": 1.0,
		"centre": (1560, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"1 death\(s\).*last by beast",
				"message": "standing on the hollow's floor should be death by the ant"},
		],
	},
	{
		"name": "N1 bench: the eyeball drifts level with the hero",
		"scene": "res://scenes/rooms/bench_n1.tscn",
		"out": "bench_n1_eyeball.png",
		"at": (1700, 320),
		"input": "-:200",
		"zoom": 1.0,
		"centre": (1780, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"eyeball alive at \([0-9.]+, (29[0-9]|30[0-9])\.",
				"message": "the eyeball should have come down level with the hero's middle"},
		],
	},
	{
		"name": "N1 found bench: the slab holds the first landing",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_slab_holds.png",
		"at": (160, 320),
		"input": "move_right,jump:14;move_right:10;-:60",
		"zoom": 1.5,
		"centre": (288, 280),
		"checks": [
			{"type": "contains", "pattern": "platform at (288.0, 328.0) steady",
				"message": "the slab should hold the first landing"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "and the hero should be standing on it"},
		],
	},
	{
		"name": "N1 found bench: the slab goes on the second landing",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_slab_goes.png",
		"at": (160, 320),
		"input": "move_right,jump:14;move_right:10;-:30;jump:14;-:60",
		"zoom": 1.5,
		"centre": (288, 280),
		"checks": [
			{"type": "not_contains", "pattern": "platform at (288.0, 328.0) steady",
				"message": "the second landing should have sent the slab"},
			{"type": "contains", "pattern": "last by spikes",
				"message": "and the hero down onto the thorns with it"},
		],
	},
	{
		"name": "N1 found bench: a sword lying on the floor is found",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_found_sword.png",
		"at": (450, 320),
		"input": "move_right:30;-:10",
		"zoom": 1.5,
		"centre": (500, 280),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "a full set takes no fourth: walking over it adds nothing"},
			{"type": "not_contains", "pattern": "sword grounded at (504.0",
				"message": "and it should be gone from the floor"},
		],
	},
	{
		"name": "N1 found bench: a death takes a found sword back to where it lay",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_found_lost.png",
		"at": (450, 320),
		"input": "move_right:30;move_left:90;-:90",
		"zoom": 1.5,
		"centre": (500, 280),
		"checks": [
			{"type": "contains", "pattern": "1 death(s)",
				"message": "the hero should have died in the thorns"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "a found sword does not survive a death (Matt, 2026-10-08)"},
			{"type": "contains", "pattern": "sword grounded at (504.0, 316.0)",
				"message": "it should be lying where it was found again"},
		],
	},
	{
		"name": "N1 found bench: a bat that flies into a stuck sword knocks it to the floor",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_bat_kill.png",
		"at": (640, 320),
		# The post stands a cell clear of the bat's box, so the box keeps its
		# full reach (`BatFlight.fitted_box`) and the bat finds the sword's
		# hilt in its own time, between 380 and 440 frames.
		"input": "-:30;throw:4;-:12;move_left:20;-:500",
		"zoom": 1.5,
		"centre": (650, 270),
		"checks": [
			{"type": "not_contains", "pattern": "bat alive",
				"message": "the bat should have died on the sword in the post"},
			{"type": "not_contains", "pattern": "sword embedded at (712.0",
				"message": "and knocked the sword out of the post"},
			{"type": "contains_regex", "pattern": r"sword grounded at \(7",
				"message": "which should be lying under it, not lost"},
			{"type": "contains", "pattern": "2 sword(s) held",
				"message": "so the hand is one short"},
		],
	},
	{
		"name": "N1 found bench: an ant that crawls over a lying sword dies on it",
		"scene": "res://scenes/rooms/bench_n1_found.tscn",
		"out": "bench_n1_ant_kill.png",
		"input": "-:400",
		"zoom": 1.0,
		"centre": (900, 240),
		"checks": [
			{"type": "not_contains", "pattern": "ant alive",
				"message": "the ant should have died on the sword in its hollow"},
			{"type": "contains", "pattern": "sword grounded at (920.0",
				"message": "and the sword should still be lying there to find"},
		],
	},
	{
		"name": "N1 combos: from the top of the ladder, no jump reaches the wall's top",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_ladder_short.png",
		"at": (216, 320),
		"input": "climb_up:150;climb_up,move_right,jump:14;move_right:20;-:20",
		"zoom": 1.5,
		"centre": (250, 180),
		"checks": [
			{"type": "player_position", "min_y": 200,
				"message": "without a sword in the wall, the hero should end up back on the floor"},
		],
	},
	{
		"name": "N1 combos: a sword thrown from the ladder is the step onto the wall",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_ladder_ledge.png",
		"at": (216, 320),
		"input": (
			"climb_up:150;climb_up,throw:4;climb_down:20;-:4;jump:2;jump,move_right:8;jump:10;-:20;"
			"move_right,jump:14;move_right:6;-:20"
		),
		"zoom": 1.5,
		"centre": (260, 110),
		"checks": [
			{"type": "contains", "pattern": "sword embedded at (248.0",
				"message": "the throw from the ladder should stick in the wall"},
			{"type": "player_position", "min_x": 250, "max_y": 40,
				"message": "and the hero should be on the wall's top, from the sword"},
		],
	},
	{
		"name": "N1 combos: a catch missed from the ladder drops the sword onto the plate",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_plate_drop.png",
		"at": (584, 320),
		"input": "climb_up:100;-:4;throw:4;climb_down:100;-:60",
		"zoom": 1.2,
		"centre": (600, 220),
		"checks": [
			{"type": "contains_regex", "pattern": r"sword grounded at \((3[89]\d|4\d\d|5[0-3]\d)\.",
				"message": "the missed sword should lie on the plate"},
			{"type": "contains", "pattern": "plate at (464.0, 316.0) HELD",
				"message": "and hold it down"},
			{"type": "contains_regex", "pattern": r"gate at \(840\.0, [0-9.]+\) OPEN",
				"message": "so the gate should be open"},
		],
	},
	{
		"name": "N1 combos: a throw from the last falling slab sticks in the wall",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_slab_throw.png",
		"at": (850, 320),
		"input": "move_right:10;move_right,jump:14;move_right:8;-:4;move_right,jump:14;move_right:2;-:12;move_right,jump:14;move_right:8;-:10;throw:4;-:12",
		"zoom": 1.2,
		"centre": (1100, 260),
		"checks": [
			{"type": "contains", "pattern": "sword embedded at (1208.0",
				"message": "the throw from the slab should stick in the wall's face"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "with the hero still on the slab"},
		],
	},
	{
		"name": "N1 combos: from that sword, onto the wall's top before the slab goes",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_slab_over.png",
		"at": (850, 320),
		"input": "move_right:10;move_right,jump:14;move_right:8;-:4;move_right,jump:14;move_right:2;-:12;move_right,jump:14;move_right:8;-:10;throw:4;move_right,jump:14;move_right:2;-:16;move_right,jump:14;move_right:6;-:20",
		"zoom": 1.2,
		"centre": (1180, 260),
		"checks": [
			{"type": "player_position", "min_x": 1216, "max_y": 245,
				"message": "the hero should be on the wall's top"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "and alive"},
		],
	},
	{
		"name": "N1 combos: a flat throw passes under the bat",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_recall_setup.png",
		"at": (1560, 320),
		"input": "-:10;throw:4;-:20",
		"zoom": 1.5,
		"centre": (1600, 240),
		"checks": [
			{"type": "contains", "pattern": "sword embedded at (1688.0",
				"message": "the throw should stick in the post"},
			{"type": "contains", "pattern": "bat alive",
				"message": "passing under the bat"},
		],
	},
	{
		"name": "N1 combos: recalled from up the ladder, the line home runs through the bat",
		"scene": "res://scenes/rooms/bench_n1_combos.tscn",
		"out": "bench_n1_recall_kill.png",
		"at": (1560, 320),
		"input": "-:10;throw:4;-:20;move_left:30;climb_up:120;-:2;throw:40;-:30",
		"zoom": 1.2,
		"centre": (1580, 220),
		"checks": [
			{"type": "not_contains", "pattern": "bat alive",
				"message": "the recall should have killed the bat"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "and come home: a recall cannot fail"},
		],
	},
	{
		"name": "N3 wall: from the postern's sill a throw kills the sleeping skeleton",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_postern_sill.png",
		"input": "-:10;throw:4;-:50",
		"zoom": 1.0,
		"centre": (880, 560),
		"at": (736, 596),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the sill is out of the skeleton's reach"},
			{"type": "not_contains", "pattern": "scorpion (dormant) alive at (832",
				"message": "the throw from the sill should have killed the sleeping skeleton"},
		],
	},
	{
		"name": "N3 wall: from the guardroom's far step a throw kills the second guard",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_guardroom_step.png",
		"input": "-:10;move_left:1;-:4;throw:4;-:60",
		"zoom": 1.0,
		"centre": (1500, 560),
		"at": (1660, 596),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the far step is out of the guards' reach"},
			{"type": "not_contains_regex", "pattern": r"scorpion alive at \((14|15)[0-9][0-9]\.",
				"message": "the throw from the far step should have killed the second guard"},
		],
	},
	{
		"name": "N3 wall: the tower stair's first ladder climbs onto its landing",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_tower_climb.png",
		"input": "climb_up:110;move_left:20;-:20",
		"zoom": 1.0,
		"centre": (2050, 460),
		"at": (2124, 608),
		"checks": [
			{"type": "player_position", "max_x": 2100, "min_y": 490, "max_y": 498,
				"message": "the hero should be standing on the first landing, through the hole in it"},
		],
	},
	{
		"name": "N3 wall: the ladder past the inner gate climbs through the roof beside the planks",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_gate_roof_climb.png",
		"input": "climb_up:240;move_left:20;-:20",
		"zoom": 1.0,
		"centre": (7740, 560),
		"at": (7736, 704),
		"checks": [
			{"type": "player_position", "max_y": 420,
				"message": "the hero should climb out onto the roof, through the hole beside the planks"},
		],
	},
	{
		"name": "N3 wall: the lookout's planks hold going out and drop you on the walk coming back",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_lookout.png",
		"input": "climb_up:90;move_right:75;-:30;move_left:40;-:60",
		"zoom": 1.0,
		"centre": (2450, 260),
		"at": (2326, 320),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the drop from the planks is onto the walk, and nothing waits there"},
			{"type": "contains", "pattern": "platform at (2448.0, 856.0) gone",
				"message": "the planks should have gone on the way back"},
			{"type": "player_position", "min_y": 298, "max_y": 306,
				"message": "the hero should be back on the walk"},
		],
	},
	{
		"name": "N3 wall: a sword in the gatehouse switch lets you through its gate",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_gatehouse.png",
		"input": "-:6;throw:4;-:40;move_right:110;-:10",
		"zoom": 1.0,
		"centre": (2880, 330),
		"at": (2700, 320),
		"checks": [
			{"type": "contains", "pattern": "switch at (2840.0, 304.0) HELD",
				"message": "the throw from the walk should be held by the switch"},
			{"type": "player_position", "min_x": 2940,
				"message": "the hero should have dropped into the gap and walked through the gate"},
		],
	},
	{
		"name": "N3 wall: home from the hoarding chest on your own sword",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_hoarding.png",
		"input": "move_right:6;move_right,jump:14;move_right:40;-:20;move_left:1;-:4;throw:4;-:40;move_left,jump:14;-:10;move_left,jump:14;move_left:20;-:30",
		"zoom": 1.0,
		"centre": (3330, 380),
		"at": (3232, 416),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "out over the planks and home again should not have killed anybody"},
			{"type": "player_position", "max_x": 3240,
				"message": "the hero should be back where the hoarding starts"},
		],
	},
	{
		"name": "N3 wall: walking home from the hoarding chest drops you on the spikes",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_hoarding_walk.png",
		"input": "move_right:6;move_right,jump:14;move_right:40;-:20;move_left:60;-:30",
		"zoom": 1.0,
		"centre": (3330, 380),
		"at": (3232, 416),
		"checks": [
			{"type": "contains", "pattern": "last by spikes",
				"message": "the planks should hold once and no more"},
		],
	},
	{
		"name": "N3 wall: the loop's switch opens the tower's foot from the corridor",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_loop.png",
		"input": "move_left:1;-:4;throw:4;-:40;move_left:16;move_left,jump:16;move_left:20;move_left,jump:16;move_left:60;-:10",
		"zoom": 1.0,
		"centre": (2250, 560),
		"at": (2420, 608),
		"checks": [
			{"type": "contains", "pattern": "gate at (2184.0, 584.0) OPEN",
				"message": "the corridor's switch should hold the tower's gate open"},
			{"type": "player_position", "max_x": 2170,
				"message": "the hero should be through the gate into the tower's foot"},
		],
	},
	{
		"name": "W1 wall: a slash cuts down the first ant in the corridor, face to face",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_slash_ant.png",
		# As it turns back toward him at the near end of its walk.
		"input": "-:118;slash:2;-:20",
		"zoom": 1.5,
		"centre": (3200, 560),
		"at": (3136, 608),
		"checks": [
			{"type": "not_contains_regex", "pattern": r"ant alive at \(3[12][0-9]{2}\.",
				"message": "the ant should have died to the slash"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "and it should have cost no sword"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "from outside the ant's reach"},
		],
	},
	{
		"name": "N3 wall: a sword in the yard's switch opens the gate on floor 2",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_bailey_yard.png",
		"input": "-:6;throw:4;-:40;move_right:12;-:6;climb_up:110;move_right:70;-:10",
		"zoom": 1.0,
		"centre": (4850, 600),
		"at": (4700, 704),
		"checks": [
			{"type": "contains", "pattern": "gate at (4912.0, 560.0) OPEN",
				"message": "the yard's switch should hold its gate open"},
			{"type": "player_position", "min_x": 4935, "max_y": 594,
				"message": "the hero should have climbed to floor 2 and gone through the gate"},
		],
	},
	{
		"name": "N3 wall: the barbican roost wakes as you climb past it",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_roost.png",
		"input": "-:2;climb_up:40;-:1",
		"zoom": 1.0,
		"centre": (5620, 560),
		"at": (5640, 704),
		"checks": [
			{"type": "count_regex", "pattern": r"capture: bat \(dormant\) alive", "count": 1,
				"message": "the low bat should wake as the climb passes it, the high one not yet"},
		],
	},
	{
		"name": "N3 wall: the bailey wall's planks drop you to the ditch's lip",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_bailey_wall.png",
		"input": "move_right:70;-:20;move_left:40;-:70",
		"zoom": 1.0,
		"centre": (6000, 520),
		"at": (5880, 416),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the drop to the lip should not kill"},
			{"type": "player_position", "min_y": 618, "max_y": 626,
				"message": "the hero should be on the ditch's lip"},
		],
	},
	{
		"name": "N3 wall: cross the ditch by standing on a sword in its wooden face",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_ditch.png",
		"input": "-:12;throw:4;-:40;move_right,jump:14;move_right:6;-:30;move_right,jump:16;move_right:16;-:20",
		"zoom": 1.0,
		"centre": (6250, 560),
		"at": (6176, 640),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the crossing should not kill"},
			{"type": "player_position", "min_x": 6290, "max_y": 562,
				"message": "the hero should be standing on the far side"},
		],
	},
	{
		"name": "N3 wall: a quick throw from the gallery step kills the skeleton past the eye",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_gallery_quick.png",
		"input": "-:2;throw:4;-:50",
		"zoom": 1.0,
		"centre": (6600, 350),
		"at": (6500, 404),
		"checks": [
			{"type": "not_contains", "pattern": "scorpion (dormant) alive at (6704",
				"message": "a throw before the eye settles should kill the skeleton"},
			{"type": "contains_regex", "pattern": r"eyeball alive at \(65",
				"message": "and pass the eye by"},
		],
	},
	{
		"name": "N3 wall: a slow throw from the gallery step is eaten by the eye",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_gallery_slow.png",
		"input": "-:120;throw:4;-:50",
		"zoom": 1.0,
		"centre": (6600, 350),
		"at": (6500, 404),
		"checks": [
			{"type": "contains", "pattern": "scorpion (dormant) alive at (6704",
				"message": "once the eye sits on your line the throw should not reach the skeleton"},
			{"type": "not_contains_regex", "pattern": r"eyeball alive at \(65",
				"message": "the eye should have taken the sword"},
		],
	},
	{
		"name": "N3 wall: two switches, the second from on the first, open the inner gate",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_inner_gate.png",
		"input": "-:20;throw:4;-:40;move_right,jump:14;move_right:8;-:30;throw:4;-:40;move_right,jump:14;move_right:20;move_right,jump:14;move_right:40;-:10;move_right:60;-:5",
		"zoom": 1.0,
		"centre": (7300, 350),
		"at": (7048, 416),
		"checks": [
			{"type": "contains", "pattern": "gate at (7304.0, 296.0) OPEN",
				"message": "both switches held should open the inner gate"},
			{"type": "player_position", "min_x": 7330,
				"message": "the hero should be through the inner gate"},
		],
	},
	{
		"name": "N3 wall: drop through the plinth approach's planks behind the scorpion and kill it",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_plinth_approach.png",
		"input": "move_right,jump:16;move_right:54;-:180;move_left:30;-:62;move_right:1;-:2;throw:4;-:40",
		"zoom": 1.0,
		"centre": (7850, 560),
		"at": (7700, 416),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "a drop timed behind the scorpion should not kill"},
			{"type": "not_contains_regex", "pattern": r"scorpion alive at \(7[78]",
				"message": "the throw into its back should kill the yard scorpion"},
		],
	},
	{
		"name": "N3 wall: from the step on the yard's pillar a throw kills the plinth's guard",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_gate_yard_step.png",
		"input": "move_right,jump:14;move_right:4;-:20;throw:4;-:40",
		"zoom": 1.0,
		"centre": (8150, 600),
		"at": (7935, 704),
		"checks": [
			{"type": "not_contains_regex", "pattern": r"scorpion alive at \(8[12]",
				"message": "the throw from the step should kill the guard on the plinth"},
		],
	},
	{
		"name": "N3 wall: a sword in the plinth's face raises the castle gate, and you walk out",
		"scene": "res://scenes/rooms/act1_wall.tscn",
		"out": "act1_wall_castle_gate.png",
		"input": "move_right,jump:14;move_right:4;-:20;throw:4;-:40;move_right:10;-:20;throw:4;-:40;move_right,jump:14;move_right:120;-:30",
		"zoom": 1.0,
		"centre": (8150, 600),
		"at": (7935, 704),
		"checks": [
			{"type": "contains", "pattern": "switch at (8088.0, 688.0) HELD",
				"message": "the throw from the yard should be held by the plinth's face"},
			{"type": "player_position", "min_x": 8280, "max_y": 658,
				"message": "the hero should be on the plinth, through the castle gate"},
		],
	},
	{
		# N4's beat 16 (`levels/act1_forest.beats`): a throw into a scorpion's
		# armour is knocked down at its feet, so throw the other way,
		# somersault over it as it hunts you, and the sword coming home cuts
		# through its back and on to the hand. The jump works from frame 127
		# to 132 with the throw at 86: this is 129.
		"name": "N4 bench: throw away, somersault over the hunting scorpion, and the sword comes home through its back",
		"scene": "res://scenes/rooms/bench_n4_moat.tscn",
		"out": "bench_n4_moat.png",
		"input": "-:116;move_left:1;throw:4;-:38;move_right,jump:20;move_right:10;-:90",
		"zoom": 1.0,
		"centre": (400, 240),
		"checks": [
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "the somersault should clear the scorpion and land the hero safe"},
			{"type": "not_contains", "pattern": "scorpion alive",
				"message": "the returning sword should have killed the scorpion from behind"},
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "and cut on through it, home to the hand"},
		],
	},
	{
		# The same move jumped five frames late: the hero lands, the landing
		# pause holds him, and the scorpion that turned to follow arrives first.
		"name": "N4 bench: the same somersault jumped late is caught before the sword is home",
		"scene": "res://scenes/rooms/bench_n4_moat.tscn",
		"out": "bench_n4_moat_late.png",
		"input": "-:116;move_left:1;throw:4;-:43;move_right,jump:20;move_right:10;-:40",
		"zoom": 1.0,
		"centre": (400, 240),
		"checks": [
			{"type": "contains_regex", "pattern": r"capture: [1-9]\d* death",
				"message": "a late somersault should be caught by the scorpion"},
		],
	},
	# S1, the slice (`BUILD_PLAN.md`): the sword's rules as Matt picked them
	# (2026-12-16), each played in the room built to try them.
	{
		"name": "S1 slice: sharp, a throw into the standing stone clangs off and is picked up again",
		"scene": "res://scenes/rooms/s1_slice.tscn",
		"out": "s1_clang_sharp.png",
		"input": "throw:4;-:60;move_right:30;-:20",
		"zoom": 1.0,
		"centre": (200, 380),
		"checks": [
			{"type": "contains", "pattern": "3 sword(s) held",
				"message": "the sword should have dropped off the stone and been walked over"},
		],
	},
	{
		"name": "S1 slice: sharp, a running jump throws mid-somersault",
		"scene": "res://scenes/rooms/s1_slice.tscn",
		"out": "s1_flip_sharp.png",
		"input": "move_right:20;move_right,jump:6;move_right,throw:4;-:2",
		"zoom": 1.0,
		"centre": (300, 380),
		"checks": [
			{"type": "contains", "pattern": "2 sword(s) held",
				"message": "the throw should leave the hand in the flip"},
			{"type": "contains", "pattern": "capture: sword flying",
				"message": "and be in the air"},
		],
	},
	{
		"name": "S1 slice: the trunk, a sword in it is the step up, recalled from the top",
		"scene": "res://scenes/rooms/s1_slice.tscn",
		"out": "s1_trunk.png",
		"input": "-:10;throw:4;-:30;move_left:12;-:10;move_right,jump:14;move_right:8;-:20;jump:14;move_right:10;-:20;throw:40;-:60",
		"zoom": 2.0,
		"centre": (1040, 360),
		"at": (1000, 416),
		"checks": [
			{"type": "player_position", "min_x": 1030, "max_y": 340,
				"message": "the hero should be on the high ground past the trunk"},
			{"type": "contains", "pattern": "capture: no deaths",
				"message": "nothing on the way up kills"},
		],
	},
]
