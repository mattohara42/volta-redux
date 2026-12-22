# BUILD_PLAN.md: M0 to M16

> Read `SPEC.md` first. **Work exactly one milestone at a time**, and state
> which one is active at the start of every session, with its done-when.

## The shape of the plan, and the one rule that matters

Four phases: **the verb**, **the look**, **the game**, **ship**. They are in that
order for a reason.

**No art before M5, and no level building before M10.** The previous attempt at
this project died, and the most common way a project like this dies is by
spending its energy on assets for a game whose core does not yet feel good. M0
through M4 are grey boxes and capsules. If the game is not fun as coloured
rectangles, painting it will not help, and finding that out costs four
milestones instead of ten.

**G1, the vertical slice gate, sits after M5 and it is a real gate.** One room,
finished: art, sound, hazards, an enemy, the sword. Play it. If it is not fun,
stop and rework the spec. That gate is the whole reason the phases are ordered
this way.

---

## Phase 1: the verb (M0 to M4)

Grey boxes throughout. No PNG enters the repo in this phase.

### M0: the project, and how it feels to move
Godot 4 project, git, CI (`godot --headless` runs the test scenes), one grey
room, a capsule that runs and jumps.

Movement carries **coyote time, jump buffering, variable jump height by hold
duration, and air control**, all of them exposed in one tuning resource
(`config/movement.tres`) rather than scattered through the character script.

**Done when**: a capsule crosses a grey room and the jump feels good enough that
you stop noticing it, and every number that decides that lives in one file.

### M1: throw, return, catch, consume
The sword's four base states. Flies out to max range, turns, returns to the
player's *current* position, is caught by standing in its path, is destroyed on
contact with anything solid.

**Done when**: all four states work in a grey room, the catch window is a tunable
number, and a missed catch leaves a sword on the floor you can walk over to pick
up.

### M2: the sword as a tool
Embed in wood, recall on hold, stand on an embedded sword, hit a switch across a
gap.

**Done when**: there is a grey room that **cannot be finished** without standing
on your own thrown sword, and a second one that cannot be finished without
recalling it while it holds a switch down.

### M3: hazards and the death loop
Lava, spikes, geysers, moving and falling platforms. Braziers as checkpoints, lit
by walking past. Instant respawn with swords restored.

**Done when**: death to respawn to moving again is **under one second**, measured,
and dying twenty times in a row is annoying but not tedious.

### M4: the enemies
Five of `SPEC.md`'s six, as coloured shapes with real behaviour: bat, scorpion,
giant ant, floating eyeball, dragon. The eyeball has to actually eat a returning
sword. The sixth, the generator, is Act 3's boss and needs the sword's `conduct`
state and the conductivity vocabulary that don't exist until M12. It ships
there, not here: building it now would mean doing M12's work under M4's name.

**Done when**: each of the five is beatable, each punishes the mistake its row
names, and the grey rooms proving them are survivable with three swords.

---

## Phase 2: the look (M5 to M9)

### M5: the art spike, one room end to end
**One** room, fully drawn. One background, one tileset, one animated hero, one
enemy. The point is to run the whole pipeline once (`ART.md`) before committing
to eighteen rooms of it, and to find out what a room actually costs.

**Done when**: that room is in the game, at final quality, and `ART.md` carries
the real number of generations it took.

**Reopened 2026-09-26 for pixel art.** The first pass was painted (Gemini, 4x,
a cutout rig) and it is done and recorded in `ART.md`. The switch to Sprite
Fusion and pixel art (`ART_DIRECTION.md`) means the same room is redrawn once
more, through the new pipeline, with the same done-when plus credits spent.
This PR is also where the project's texture filter flips to Nearest.

**Closed 2026-09-28**, in pixel art: Matt called the room final quality.

### 🚧 G1: the vertical slice gate
Take M5's room, add sound, and play it for an hour. **This is a decision point,
not a milestone.** Fun: continue to M6. Not fun: the fault is in `SPEC.md` and
that is where the fix goes. Do not proceed on the theory that seventeen more
rooms will fix one that is not fun.

**Passed** on the painted art. The art change does not reopen it: G1 judged
the game, not the picture.

### M6: the hero, animated
Idle, run, jump, fall, land, throw, catch, climb, die, the somersault and the
dive, all as pixel-art frame animations on the existing `AnimationTree` state
machine (`ANIMATION.md`). The seven rig states already built are replaced, and
the state logic behind them (`Locomotion`) carries over.

**Done when**: every state transitions cleanly into every other state it can
reach, and the somersault reads as a somersault at game size in a screenshot,
not just in the editor.

### M7: the enemy sheet
Six enemies, derived from one another so they match (`ART.md`: a sheet if
Sprite Fusion takes one, the style reference operation if not). Animated in
frames, wired to the M4 behaviours.

**Done when**: the six are on screen, distinguishable at game size, and
consistent with each other in treatment.

**Built for all six** (2026-09-28, the generator 2026-09-30): scorpion, ant,
eyeball, dragon and bat are on screen in `RoomM7Sheet`, wired to their M4
behaviours; the generator stands beside them as a sprite, its behaviour being
M12's. Awaiting Matt's eye on "consistent in treatment" (`ART.md`).

### M8: environments
Tilesets for the four acts, parallax backgrounds, props. The acts have to look
like four different places.

**Done when**: a screenshot from each act is unmistakably its own act.

### M9: lava, electricity, atmosphere
**Shaders and particles, not art.** Bubbling lava is a scrolling noise
displacement on a gradient plus a particle emitter plus heat haze. Arcs, sparks
and charged surfaces are the same. Nothing in this milestone is a generated
asset, and if something here is being drawn as a PNG loop, that is the bug.

**Done when**: the lava bubbles, the generator arcs, and neither is a texture
someone drew frame by frame.

**Built 2026-09-28, ahead of M8 (which needed credits)**: the lava bubbles, an
arc and a charged surface are shaders and particles with a test that no effect
loads an image (`ART.md`). The arc is ready for the generator to use; the
generator itself is M12's.

**Extended 2026-10-05**: a coloured dark that lights push back (`LightField`),
code-drawn far layers for Acts 2 to 4 until they are painted (`Backdrop`), and
bursts for every event the player should notice (`Burst`). `ART.md` has the
light layer's write-up.

---

## Phase 3: the game (M10 to M14)

### M10: Act 1, the moat and the outer wall
Four rooms, built for real. The teaching act.

**Done when**: someone who has never played it gets through Act 1 without being
told what the sword does.

**Room 1 built 2026-09-28**: `Act1Bank`, the moat bank. A safe bank to throw
from, then a culvert with a sleeping scorpion that only a throw in its back
gets you past, a checkpoint, and a sally port with an awake one. Existing art
only; waiting on Matt's play before rooms 2 to 4.

### M11: Act 2, the lava caverns
Five rooms plus the dragon.

**Done when**: playable start to finish, and the dragon is beatable without
spending a sword on it.

### M12: Act 3, the generator
Six rooms plus the generator boss. The conductivity vocabulary.

**Done when**: playable start to finish, and the boss cannot be beaten by
throwing.

### M13: Act 4, the Hall of Volta
Three rooms, Volta, the three gems, the cage, the ending.

**Done when**: the game can be completed from a new save.

### M14: the pass
Play the whole thing repeatedly. Retune every room. This is where a game becomes
good and it is not optional.

**Done when**: three full playthroughs with no note worth writing down.

**Paused 2026-10-06 by its own first playthrough.** Matt and the kids played it
and the notes (`BACKLOG.md`) were bigger than tuning: the game is about a tenth
of the size it should be. M14 resumes after R4, on the game at full size.

---

## Phase 3, rebuilt: the scale (R1 to R4, and G2)

Decided by Matt on 2026-10-06 (`LEVELS.md`). Each act becomes two or three
large levels, five to ten floors tall, written as text grids. The first build's
rooms become sections of those levels rather than being thrown away. Same rule
as everywhere else: one milestone at a time.

### R1: what the playtest hit
The chest fills your hand to three, ignoring swords left out. A walk-back
checker, a pure function in `scripts/logic/` over a room's solids, ladders and
`config/movement.tres`, finds every surface you can reach but not return from,
and runs in CI on every room. The first sword switch is taught in front of the
player with its gate in view and a visible link between them. The caged dragon
is seen whole, in a quiet stretch away from the switch.

**Done when**: the chest and the checker have tests, the checker passes on
every room that survives the rebuild, and the bailey's switch and cage are shot
from a real build. Whether a kid now finds the switch unaided is Matt's to
answer by watching one.

### R2: the placeholders
The sword (in hand, flying, embedded, lying), the room exit and the
portcullis, the dragon's flame, and Lothar riding the dragon. Art through
`ART.md`; the flame stays code (shaders and particles), only better.

**Done when**: each is in the game and Matt calls it final quality in a
screenshot from a real build.

### R3: the tools for big levels
The text-grid level format and its parser in `scripts/logic/`, feeding the same
`Bench` builders that exist now. The respawn reset moved out of `player.gd`: a
level hears "the hero is back" and resets what it built near that brazier. A
save at braziers rather than per act. A frame-time check on a ten-screen by
five-floor grey level before any art goes on one.

**Done when**: a room re-expressed as a grid (the bailey, Matt 2026-10-07:
16 px cells, one room ported as the proof) still passes `tools/dev.sh route`,
its tests and its scenarios, and the grey level holds frame rate in a real
build.

### 🚧 G2: Act 1 at full size
Act 1 rebuilt as one or two large levels: the forest, the moat and the outer
wall, five to ten floors, mixed enemy groups, today's four rooms folded in as
sections. Then Matt and the kids play it. **A gate, as G1 was.**

Matt, 2026-10-07: **two levels**, the forest and the moat (folding in the
bank), then the outer wall to the castle gate (folding in the wall, the
bailey and the gate). **Grey-boxed first** in today's Act 1 tiles and played
before any art; no credits until it plays. New pieces are the cheap reskins
(cracked branches are falling slabs, vines are ladders, skeletons are dormant
scorpions) plus **the stump warp**, one way (`Stump`).

**Done when**: it is fun at that size and the cost of one level, in sessions
and credits, is written down. Not fun, or not affordable three more times: the
fix goes in `SPEC.md` before anything else is built.

### G2's first answer: not fun yet, so depth before breadth (N0 to N3)
Matt, 2026-10-07, before playing level 2: the game is "far too short, simple,
and stilted", the levels "simple platforms, lots of basic blocks, huge blocky
areas, a lot of linear play". A review of the code and both levels found the
cause is how levels are made, not the mechanics: area spent instead of ideas,
fights decided standing still, systems built and never placeable, every
surface drawn as one texture with a lip. Matt adopted its plan: keep the
engine, the 16 px text grid and one-scene levels, prove a new way of building
on the outer wall, and only then grow the rest. R4 waits.

### N0: fixes and the method
The forest's borrowed castle window lights go, `Act1Wall` stops redrawing the
whole level every frame, grain runs along tall wood, no lintel of moss hangs
upside down under the forest's trunks, the wrong comment about throwing from a
ladder is corrected, and the camera looks ahead (its numbers in `config/`).
`SPEC.md` gains *How a level is built*: a beat sheet before a map, each idea
introduced, developed, twisted and combined, loops back to a brazier, optional
pockets, varied gaps.

**Done when**: Matt has approved that section's wording, the fixes are shot
before and after from a real build, and the camera's feel is Matt's to judge
by playing.

### N1: everything built is placeable, and every combination is proved
The level format gains the ant, the eyeball, the floor plate, a lift, a
geyser, a gate that needs two switches, a slab that drops the second time you
cross it, and a sword lying loose to be found. A sword that kills is lost
wherever it was, embedded or lying (Matt, 2026-10-07: `SPEC.md`'s "both die").
Each combination worth a beat (a recall kill line through a wall, a ledge
thrown from a ladder, a sword dropped onto a plate, a throw from a falling
slab) gets a bench and a scenario.

**Done when**: each new entry has a parser test and a bench that passes
walkback, route and scenarios, and Matt has played the benches (F2) and said
which combinations are worth building beats around.

### N2: the minimum look
The tiles are built once rather than redrawn every frame. Solid interiors
shade down to the act's coloured dark; edges and corners are chosen by their
neighbours; a back-wall layer (a new `[back]` section in the level file, still
text) stands behind the hero; decoration placed by rules is written into the
level file, so it stays reviewable (Matt, 2026-10-07). What is solid does not
change, so every test and scenario still holds.

**Done when**: both Act 1 levels are shot before and after, frame time is no
worse, the palette check passes, and Matt calls a shot natural-looking.

### N3: the outer wall rebuilt from a beat sheet, the proof
Matt sketches the beat sheet; Claude builds it in text, a screen-sized
section at a time rather than painted rectangles. Towers, a guardroom, five
floors in use, two loops back to braziers, optional pockets (a fourth sword
off the high road). The lessons Matt approved stay. The old wall stays
loadable to compare.

**Done when**: route, walkback, tests and scenarios pass, every beat is shot
where the sheet puts it, and Matt and the kids play Act 1 from a new game and
say it is better. That reruns G2. Then the forest gets a density pass, and R4
builds Acts 2 to 4 the same way, as fewer, denser levels.

**Passed 2026-11-12, and with it G2.** Matt played Act 1 on the rebuilt wall:
"much better than it was in earlier versions, but we need to keep evolving it."
The three features held for the gate (the scorpion's hunt, the slash, the
portal) merge now, and the forest's density pass is next.

### W1: the wall is a fight (Matt, 2026-12-22). Before N4
From his playtest of the outer wall: too empty, too much sword puzzle, the
slash too short to use, the bats in step and predictable, and a tunnel too low
to jump in. In order, a PR each: the bats fly paths of their own; the slash is
longer and quicker; the wall's low ceilings are raised and its empty
stretches get fights the slash wins, ants first.

From his second playtest, the same day: swords are never lost to a kill, an
enemy's first touch breaks a ward, castle rooms are dark until a fire is lit,
and the two long roofs lead to a beacon and live coals (`SPEC.md` → *Fire is
what you hunt for*).

**Done when**: Matt plays the wall from its first brazier and says it is a
challenge to get through, with more slashing than throwing.

### N4: the forest rebuilt from a beat sheet
The same method on level 1. The forest gets its own sheet
(`levels/act1_forest.beats`): every screen a beat or cut, each idea given
its four beats, two loops back to a brazier, a pocket or two, and the portal
(#206) placed where going and coming back are each a risk. Kept: the oak,
the river crossed in the branches, the nest, the culvert out.

**Done when**: Matt has approved the sheet, route, walkback, tests and
scenarios pass, every beat is shot where the sheet puts it, and Matt plays
Act 1 from a new game and says the forest now matches the wall.

### N5: the look of a level (proposed 2026-11-12, Matt to confirm)
Matt, 2026-11-12: the levels look "blocky, awkward, amateurish, unpolished"
beside the Sprite Fusion characters, and "the ladders, vines and trees look
too straight, flat, blocky, unnatural". That answers N2's done-when: not
natural. Shot from a real build, the cause is that the characters are drawn
and the levels are computed. Every visible edge is a 16 px collision edge
with no corner or end art (`TileArt.draw_edges`); the earth tile is
per-pixel noise (151 colours in 256 px) that averages to a flat slab; the
painted backdrop is drawn at world coordinates, so it has no parallax, and
is mirrored across and down; trunks are opaque rectangular crops, stacked
and flipped; the vine tile is two solid rails; pixelated paintings, crisp
sprites and flat fills share the play layer; nothing lights the route; and
platforms float. The case with pictures is Matt's page
(https://claude.ai/artifact/VznJakffciS7aC1PSZj6y3, private), and the
evidence is `assets/art_raw/_experiments/look_*.png`.

The method: keep the grid for play and stop drawing it. Collision does not
change, so no test moves. Four rules go to `ART_DIRECTION.md` once Matt
agrees them: soft means far (pixelated paintings only behind the play
layer); art may cross the collision edge, never the surface you stand on;
every platform and every climbable has a visible support; the route is the
brightest band on every screen. Each step is shot before and after.

0. The capture settles past the room's reveal (a small PR on its own; N4's
   beat shots need it too).
1. An art target: one screen finished by any means. Matt's Gemini
   paint-over of the opening screen (the prompt is on the page) beside a
   code-only version on a branch. It settles which steps matter most and
   what geometry the art needs from the layout.
2. Depth: `Parallax2D` layers, losing contrast toward a fog colour going
   back, a near-black foreground, no mirroring down.
3. Edges off the grid: a dual grid per material, fifteen pieces lit from
   above. Hypothesis to test for 30 credits: one 64 px Sprite Fusion bank
   block, cut into the pieces, so they agree.
4. Materials with forms: clustered earth and bark instead of noise.
5. Landmarks as set pieces: the oak, the river, the nest, the culvert. A
   drawn trunk kit (bends, a fork, a collar per bough), assembled along a
   curve through the bough roots.
6. Light and colour: a light per screen on the route, one palette per act
   for environment art, the vine off cyan.

Three parts need no other decision, and two were tested and reverted on
2026-11-12. The vine drawn in code as a four-pixel stem wandering up to 3 px
inside its cell, with leaves at uneven gaps in moss green, reads as a plant;
whether it still reads as climbable is Matt's to play. Trunks drawn a row at
a time through a 40% taper and a 10 to 16 px lean read as trees from a
distance and as bent rubber up close, because the bark slides instead of
turning: the code pass wants about 6 to 8 px, and the trees that matter want
the drawn kit. The castle ladder wants a gap you see the wall through, umber
rails lit on one side, a cast shadow and brackets.

**Done when**: Matt points at the art target and says that is the game; the
forest is shot before and after against it; route, walkback, tests and
scenarios still pass; frame time is no worse; and Matt plays Act 1 and says
the forest now matches the characters. The caverns take the method when R4
builds them, and the wall last.

### S1: the slice, the sword's rules on trial (Matt, 2026-12-08). Done 2026-12-16
**Result** (Matt, 2026-12-16): the sharp rules, "a lot better". They are
the only rules now, written into `SPEC.md`; the switches and F3 are gone.
The slash's pose no longer outlasts its strike (Matt found the arm hung).

A design review (https://claude.ai/artifact/3W1WwdBb7SB7BgcUTBu1x3) found
that almost every use of the sword ended in losing it: a kill spends it on
either leg, stone destroys it, a running jump cannot throw, and the slash
kills for free. So the safe play was not to throw, and the game played as
walking, climbing and slashing. Matt agreed to test three changes in one
room before N4 and N5 go further, with the review's answers to its three
calls: the slice comes before N4, changes 1 to 3 go in, and a sword's hits
get hit-stop and a small shake (`ART_DIRECTION.md` now allows it).

The three changes were switches in `SwordRules`, F3 swapping them live: the
return cuts through what it kills and comes on home; stone and armour knock
a sword down rather than break it; and a somersault can throw. The room is
`scenes/rooms/s1_slice.tscn` (`levels/s1_slice.level`), on F2's bench
cycle. The feel pass applies everywhere,
its numbers in `config/sword.tres` (*Feel*): hit-stop on a kill and on an
in-air catch, a one or two pixel shake on a kill and a bite, and the
newest sword in the counter jumping when one comes home.

Not in this step: the review's fourth change (an in-air catch gives a hop),
held until the first three are judged; and the N5 art target on this room,
which follows once the rules are settled.

**Done when**: Matt plays the slice under both rule sets and says which is
the game. The winner goes into `SPEC.md` and becomes the only set (the
switches and the loser are deleted); N4's beat sheet is re-read against it.

### R4: Acts 2 to 4 at full size
Only after N3, and G2 passing on the rebuilt Act 1. Each act's existing rooms become sections of its levels; the
dragon, the generator and Volta stay. Then M14, then M16.

**Done when**: the game can be completed from a new save at full size, as
M13's was at the old one.

---

## Phase 4: ship (M15, M16)

### M15: audio
Music per act, and the sound the sword makes. **The throw, the catch, the embed
and the recall need four distinguishable sounds**, because the sword's state is
information the player needs without looking.

**Done when**: you can play with the screen dimmed and still know where your
sword is.

**Built 2026-10-05, ahead of M14 at Matt's request**: every sound and every act's
loop is rendered from code by `tools/synth/` (`assets/audio/README.md`), the
sword's four states built to differ, a fly loop panned with a sword in the air,
ambience beds and loops on lava and current. Nobody has listened yet, so the
done-when is still Matt's to answer.

### M16: menus, saves, export
Title, pause, options, key remapping, save per act. Web export and desktop
builds. Netlify or itch.io.

**Three pieces pulled forward 2026-10-05**: an opening card over the first room
(`OpeningCard`), a pause menu with the two volume levels (`PauseMenu`), and the
save per act (`SavePoint`), so M14's playthroughs need not be one sitting.
Launching resumes the act; the pause menu's NEW GAME starts over. The title
screen, key remapping and export are untouched.

**And 2026-10-24**: the lettering (`ART_DIRECTION.md`, *Lettering*), each act
named over its first room as it begins, and an end card that holds until a
press rather than dropping the player into a new game after 2.5 s.

**Done when**: it is at a URL and someone else has finished it.

---

## Rough sizing

Phase 1 is small and fast, and it is where the game is decided. Phase 2 is the
one with the round trips through the image generator in it. Phase 3 is the
longest by wall clock and the least uncertain. **If time runs short, cut levels
from Acts 2 and 3, never milestones from Phase 1, and never G2.** A short game with a good verb
is a game. A long one without is the 1984 original.
