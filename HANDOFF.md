# HANDOFF.md

> **Rewrite this file, never append.** Snapshot and pointers only, under 150 lines.

## Status

| | |
|---|---|
| **State** | waiting on Matt's play |
| **Updated** | 2026-12-30 |
| **Last change** | Matt's Dec 30 playtest. `dec30-fixes`: the cave ferry crash (a hit stop made a ferry's speed 0/0; `HitStop.STOPPED`), the invisible sleeper (killed asleep, it came back drawing only its outline), the wall's one-switch doors latch, ladders asked not counted, portals slide the view and mark their pairs; CI checks `dev.sh ferries`, `enemies`, `climbs`. `dec30-forest-art` on top: `ForestArt` draws wood as limbs growing from trunks (a tree drawn behind where there was none), posts as young trunks, the deep run as a log, ground with worn sides and rounded tops; the vine is twisted green strands (`tools/vine-art.py`). Numbers in `audits/2026-12-30-forest-art.md`. |
| **Blocked on Matt** | Play both: the ferry, the oak's sleeper, a portal trip, the wall's doors, then the forest's look. The cave's switch W (ferry gate) still holds a sword, his call. The forest's background trunks and the oak's foot are unchanged. Still open: the shaft's climb pace, the high bank's shelf jump, the opening's four lines (`LORE.md`), wall enemy count, `BRIEF.md`'s pillars, USP and session length. |
| **Next** | Matt plays. Then N4. |
| **Links** | [Design review](https://claude.ai/artifact/3W1WwdBb7SB7BgcUTBu1x3), [look review](https://claude.ai/artifact/VznJakffciS7aC1PSZj6y3). No live site: it is a native app. |

**Phase:** 3 rebuilt, depth before breadth. **G2 passed** on the rebuilt Act 1 (Matt, 2026-11-12). N3 and S1 are done:
Matt picked the sharp rules (2026-12-16), now the only rules (`SPEC.md`).
**Active milestone:** W1, the wall is a fight (`BUILD_PLAN.md`). Then N4.
**W1 done-when:** Matt plays the wall and says it is a challenge to get
through, with more slashing than throwing.
**Then:** N4, once Matt approves `levels/act1_forest.beats`, then N5.

## Where it is

The design review (2026-12-08) found the sword's rules punish using it; S1
fixed it. The look is reviewed too (N5 in `BUILD_PLAN.md`). Merge rule:
enable auto-merge, never merge over red (`CLAUDE.md`, #208).

## The next action

**Matt approves `levels/act1_forest.beats`.** Beats 4, 8, 13, 14 and 16
were written for the old rules (armour lost the sword); rewordings for the
sharp rules are proposed in the project thread, not yet in the file. Beat
16's move is benched (`bench_n4_moat`): a 6 frame window, and a throw
mid-flip may now be a second answer.

## Blocked on Matt

1. **Play the three merged features** and judge the dials (all in
   `config/`) and calls: the hunt's sight and instant turn (#203); the
   slash's reach and recovery, and whether it belongs outside `Sword`
   (#210); the portal's 3 s open and 1 s shut (#206).
2. **The slash's art, next 15 credits**: the first `animate` turned the hero
   round and curved the blade (`ART.md`, *The slash*). Same prompt again, or
   the reworded one there? The placeholder stands until then.
3. **Approve `levels/act1_forest.beats`** with the reworded beats, and
   play `bench_n4_moat` to judge beat 16's window. Blocks building N4. N5's support
   rule (every platform and climbable visibly held up) is free if it goes in
   first. **And `levels/act2_caverns.beats`**, which blocks Act 2 (R4).
4. **N5's calls** (`BUILD_PLAN.md`, N5): whether N5 follows N4 (blocks N5);
   paint-over in Gemini or Claude's code mock first (blocks step 1); 30
   credits for the bank block (blocks step 3); whether the vine, the ladder
   and the trunk pass go ahead of N4 as small PRs, and the trunk's lean,
   about 6 to 8 px proposed (blocks those PRs).
5. **Close N1**: play the N1 benches (F2) and say which combinations are
   worth beats. An input to the forest sheet, so worth doing first.
6. **Frame time on a real machine**: `tools/dev.sh frametime`, then with
   `act1_forest.tscn` and `act1_wall.tscn`: p95 under 16.7 ms? Blocks R3's
   frame-rate half.
7. **Older and still open**: R2's final quality (the flame, the sword, the
   doors, the ride); `RoomM7Sheet` consistent in treatment (closes M7); the
   unattended calls from 2026-10-05; M4's dragon pacing; a play log
   (`user://`, #136). Two rulings that waited on N1: faster ladder
   climbing, and a test build that lets you throw mid-somersault.

**Matt's to judge while playing Act 1** (dials in `config/`): the forest's
fronds; the storm (FLASHES in the pause menu); the cards and lettering; the
death line's fly-in; the tall wall painting's mirror seams.

## Traps that will bite again

**No Godot is preinstalled**; fetch the 4.7.2 Linux binary to `~/godot/godot`
each session, and `pip install scipy` before `tools/synth` or `tools/key.py`.
**Opening the project rewrites `project.godot`**: close the editor,
`git diff project.godot`, restore, then pull. **A new `class_name` script
fails every caller until a reimport**, and a new test's `.uid` only appears
on the import after it: run `tools/dev.sh import` and commit the `.uid`.
A parse error or a script error mid-test is a test failure. **Tests run
before the tree is ready**, so nothing needing `get_tree()` can be tested
headless. **Indexing a `const` array of preloaded resources** folds at parse
time and fails to compile: go through a typed variable.

**Never edit a tree a scenario run is reading**: each scenario starts its
own Godot, so a mid-run edit mixes two versions. Use a `git worktree` per
branch. **A branch cut before a fix** goes red on its push run and green on
its PR run (the PR run tests the merge); merge `main` in. **Auto-merge only
takes while a required check is still pending**: once CI is green GitHub
refuses it, so enable it right after opening the PR. A PR whose state reads
`unstable` rather than `blocked` with CI running means `main` requires no
check. **Two branches
that add scenarios at the same spot** conflict in `tools/scenarios_data.py`;
keep both blocks.

**`*.import` is gitignored**: an import setting set there holds on one
machine only; loops live in the WAV (`smpl`) or in code (#120). **Godot's
movie writer is how to see and hear a real run**: `godot --path . <scene>
--write-movie out/f.png --fixed-fps 30 --quit-after N`. **Only a plain
launch touches the save; `--script` never does**, because a tool's room is
not `current_scene`, which is also why `shot` leaves the room tag blank.
That is deliberate, not a bug to fix. **`capture --zoom` is relative to
the 640x360 design**, so on the 1280x720 window it draws at twice the zoom.
**The capture lifts the room's reveal** after its 12-frame settle rather
than wait it out: waiting moved every run's start by a render-speed amount
and broke scenarios under load (#218). **The island scenario's jump comes
out lower if the hero idles longer before it** (47 px at 12 frames, 32 px at
25): unexplained, and a sign it rides on something it should not.

**A ladder with nothing at its top makes the hero bob there**, and a jump
pressed mid-bob does nothing. **A missed return falls with its homeward
speed** and lands about 140 px past the hero. **A bat's box is where it can
kill you**, pulled in by half its body wherever it touches solid (#201): a
sword or a throw line in a bat's reach needs a cell of air between box and
wall. **A scorpion is only a sword fight in a tunnel**: the throw is flat at
18 px and it is 34 px tall. **A scorpion that sees you hunts you** now: a
beat that relied on its fixed range needs re-checking in play. **Walk-back's
"exit out of reach" means the level is blocked**: its drawing is full height.
**The forest's trunks are decoration, not solid**, and its boughs are solid:
a trunk's art can change freely, but it must still meet its boughs.

**Sprite Fusion**: the key is a cloud network secret, so run the client as
`SPRITE_FUSION_API_KEY=proxy-injected tools/sprite-fusion.py ...` (`ART.md`).
`style-reference` ignores `size`, `animate` starts on the input's pose,
frames can boil (filmstrip first), a big pose change can turn the figure
round, an SSL EOF charges nothing. **Gemini sheets**: `key.py --spill-hue`
eats purple-brown bark with the magenta; key a sheet with warm purples at
`--tolerance 40` and no spill. **A test can pass while a texture is
missing**: shoot the room after art. **A grid level's look is baked at
load**: shoot it, headless draws nothing.

## Settled, do not relitigate

**Pixel art.** **Straight sword, asymmetric hilt.** **M5 final quality.**
**Moving jumps are somersaults; dives cost a recovery pause** (2026-09-28).
**M4:** contact with any enemy kills; the dragon dies only to RECALLING.
**G1, G2, N0, N3:** passed. **Enemies killed since the brazier come back at
a respawn** (2026-10-13). **`LEVELS.md`'s twelve questions** (2026-09-28).
**R1's play half** (2026-10-07). **The slash** (2026-10-25): its own button,
armour turns it, no boss damage. **The portal is the original's** (2026-10-25).
**Auto-merge on green** (2026-11-12). **The foreground kit and assets** are
good enough to go on with (2026-10-24); Matt reopened the trees on
2026-11-12 (N5).

## Pointers

`SPEC.md` what the game is · `BUILD_PLAN.md` what to build next ·
`ART_DIRECTION.md` how it looks · `ANIMATION.md` what moves ·
`ART.md`/`GEMINI_NOTES.md` before any art · `assets/audio/README.md` sound ·
`CLAUDE.md` how to work here · `audits/` numbers-only audit results · `README.md` running it · `BACKLOG.md` raised
and not judged · `LEVELS.md` Matt's level vision, decided. Open issue: #209
(scenarios by goal, not frame count).
