# GAMEPLAY.md: how the game should feel to play

Nine rules for how Volta Redux treats the player. Matt agreed them on
2026-12-27. They are checks for a playtest and a review, so most carry a
number. Any number here is a target that belongs in `config/`, never in a
script (`CLAUDE.md`, *Architecture rules*).

`SPEC.md` is still the source of truth. Where a rule here and the spec
disagree, the spec wins until Matt rules, and the disagreement goes under
*Open for Matt* below. This doc changes no code by itself. Bringing the
build in line with a rule is its own piece of work, on a milestone or in
`BACKLOG.md`.

## The rules

1. **Teach through the level.** No text tutorials. The first 60 seconds
   make you run and jump before anything can hurt you, and early falls cost
   seconds, not lives.
2. **Forgiving jumps.** 100 ms of coyote time and a 120 ms jump buffer,
   both as dials.
3. **Heavy hits.** A 40 ms freeze on heavy hits, plus a decaying screen
   shake scaled to damage, with an off switch.
4. **Fair enemies.** Every attack gets a 0.4 to 0.6 s warning, with a
   wind-up, a colour flash and a sound.
5. **Readable rooms.** Backgrounds sit darker and quieter than anything you
   can touch, and lines in the scenery lead toward the exit. This folds
   into N5 (`BUILD_PLAN.md`).
6. **No giveaways.** Puzzles get visual clues only, never a hint that hands
   over the answer.
7. **Gentle nudge.** After 20 s of wandering, the main objective pulses
   softly.
8. **Fair luck.** Any random drop or crit uses a pity timer, so there are no
   long dry streaks. *Applies later.*
9. **HUD on the hero.** Counters and bars live on the character, not
   floating on screen. *Open: see below.*

## Where the build stands (checked 2026-12-27)

1. **Teach through the level: mostly met.** There are no tutorial popups.
   The only words on screen are the opening and act cards (`OpeningCard`),
   which fade as soon as you move, and the death line (`DeathMessages`),
   which is flavour, not instruction. Dying already costs under a second
   and there are no lives (`SPEC.md`, *Difficulty*). The first 60 seconds
   have not been timed against this rule. That is a check for N4's forest.
2. **Forgiving jumps: met.** `config/movement.tres` already has
   `coyote_time = 0.1` and `jump_buffer_time = 0.12`, and so does
   `movement_strong.tres`.
3. **Heavy hits: partly met.** Hitstop exists (`HitStop`), but a kill holds
   for 60 ms (`hit_stop_kill = 0.06` in `config/sword.tres`), not 40.
   Shake exists (`Shake`) and decays, but its size is fixed per event
   (2 px on a kill, 1 px on an embed), because nothing takes damage in
   amounts. There is no off switch for shake yet. The pause menu has one
   for the storm's flashes, which is the natural home for it.
4. **Fair enemies: needs an audit.** Enemies have tells, but two boss
   warnings sit above the band: the generator at 0.8 s and Volta at 0.7 s
   (`config/enemies.tres`). Whether every attack has all three of wind-up,
   flash and sound is not yet checked.
5. **Readable rooms: with N5.** N5's proposed rules already say soft means
   far and the route is the brightest band on every screen. This rule
   adds leading lines toward the exit. N5 still waits on Matt's
   confirmation.
6. **No giveaways: met as far as checked.** No hint system exists.
7. **Gentle nudge: not built.**
8. **Fair luck: applies later.** Nothing in the game is random in a way
   that pays out. Randomness today is only looks and sound: arc shapes,
   bat flight phases, storm timing, sound pitch, and which death line you
   get. No drops, no crits, no ammo pickups and no stamina. The rule waits
   for the first random reward, if one ever arrives.
9. **HUD on the hero: conflicts with a built piece.** The game has no ammo
   or stamina bars, but it has a counter. `SwordCounter` draws your swords
   and the ward's flames top right, and `SPEC.md` calls the sword count the
   difficulty dial, which only works if you can see it. Moving it onto the
   hero is a design change, not a fix.

## Open for Matt

- **Rule 3's freeze:** keep the current 60 ms kill hitstop, or move it to
  40 ms? And what counts as a heavy hit when every hit is a kill?
- **Rule 4's band:** should the generator (0.8 s) and Volta (0.7 s) come
  down into 0.4 to 0.6 s, or are bosses an exception?
- **Rule 9:** keep the sword counter top right, move it onto the hero, or
  do both (on the hero while swords are out, top right always)?
