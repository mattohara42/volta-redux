# GAMEPLAY.md: the rules of play

The small rulebook: how the hero moves between states, how you lose and
win, how the screens connect, and nine rules for how the game treats the
player. Matt agreed the nine on 2026-12-27. They are checks for a playtest
and a review, so most carry a number. Any number here is a target that belongs in `config/`, never in a
script (`CLAUDE.md`, *Architecture rules*).

`SPEC.md` is still the source of truth. Where a rule here and the spec
disagree, the spec wins until Matt rules, and the disagreement goes under
*Open for Matt* below. This doc changes no code by itself. Bringing the
build in line with a rule is its own piece of work, on a milestone or in
`BACKLOG.md`.

## States of the hero

The hero is always in one of these (`Locomotion.State` in
`scripts/logic/locomotion.gd`): idle, run, jump, fall, land, throw, catch,
climb, climb still, somersault, dive, dive land, and die. Dying beats every
other state. Catch beats throw, and both beat being in the air. A jump that
starts moving is a somersault, and a long fall is a dive.

Around a death there are three phases (`DeathClock`): dying (0.25 s),
recovering at the brazier with controls dead (0.15 s), then yours again.

## Losing and winning

- **No lives and no game over.** A death puts you at the last lit brazier
  with your swords restored, in under a second (`config/death.tres`).
  Enemies killed since that brazier come back.
- **Lava, spikes and live metal kill outright.** An enemy breaks the ward
  first: one touch by default (`ward_hits`), up to three with live coals
  (`ward_most`). After a hit, nothing can hit you for 1 s.
- **Swords:** a set of three, never lost (Matt, 2026-12-27). One in hand
  can be thrown, and one out can come back. At most three are out in the
  world: throw with an empty hand and the oldest one out flies home as the
  new one goes. A sword burnt by current comes back to the hand. Chests
  give no swords: in Act 1 four stand beside a live coal.
- **You win** when Volta falls: current frees the dragon's chains, the
  dragon finishes him, and you ride it out. Then the end card shows the
  run's deaths and time.

## How the screens connect

Launch, then the save's room (or the forest for a new game) with the
opening card over it, live from the first frame. Then room to room through
exits, an act card between acts, and the ending flight, end card and a new
game after Act 4. Escape or Start opens the pause menu over any room: go
on, restart the room, volume, lightning brightness, new game (asks twice),
and quit. There is no title screen and no level select.

## The rules

1. **Teach through the level.** No text tutorials. The first 60 seconds
   make you run and jump before anything can hurt you, and early falls cost
   seconds, not lives.
2. **Forgiving jumps.** 100 ms of coyote time and a 120 ms jump buffer,
   both as dials.
3. **Heavy hits.** A 40 ms freeze on heavy hits and 60 ms on a kill, plus
   a decaying screen shake scaled to damage, with an off switch.
4. **Fair enemies.** Every regular enemy attack gets a 0.4 to 0.6 s
   warning, with a wind-up, a colour flash and a sound. Bosses may warn
   longer.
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
   floating on screen. The sword counter moves onto the hero (Matt,
   2026-12-27), and shows only when it changes: a throw, a catch, a
   recall, the ward or a gem. Then it fades. Always on was too
   distracting (Matt, 2026-12-27).

## Where the build stands (checked 2026-12-27)

1. **Teach through the level: met for the forest** (2026-12-29). There
   are no tutorial popups. The only words on screen are the opening and act
   cards (`OpeningCard`), which fade as soon as you move, and the death line
   (`DeathMessages`), which is flavour, not instruction. The forest's
   clearing now runs into a course of runs and jumps (a ditch, a ledge, a
   wide ditch, a stump) before the first sleeper, and a fall into a ditch
   costs a jump out, not a life. A capture scenario walks it with no death.
2. **Forgiving jumps: met.** `config/movement.tres` already has
   `coyote_time = 0.1` and `jump_buffer_time = 0.12`, and so does
   `movement_strong.tres`.
3. **Heavy hits: met** (2026-12-29). A kill holds 60 ms
   (`hit_stop_kill`); an enemy breaking a flame of your ward is the heavy
   hit, 40 ms (`hit_stop_heavy`), with a shake that grows with every flame
   already gone (`shake_ward`, `shake_ward_per_loss` in
   `config/sword.tres`). The pause menu's SHAKE row scales every shake, and
   at nothing the camera never moves (`ShakeSetting`).
4. **Fair enemies: met for wake-ups and hunts** (2026-12-29). A sleeper
   that is woken, and a scorpion that has just seen you, rattle
   (`AudioConfig.warn`), flash hot twice under a light of their own, and
   hold still for `warning_time` (0.5 s, `config/enemies.tres`) before they
   come. A woken sleeper always finishes waking, so the warning always means
   what it says. A bat already flying is a moving hazard with no single
   attack to warn of; its path is its tell. The two bosses warn longer, as
   the rule allows: the generator at 0.8 s and Volta at 0.7 s.
5. **Readable rooms: partly met** (2026-12-29). Every walkable lip has a
   floor of light (`route_floor`), ladders and vines are drawn again faintly
   over the dark (`TouchLift`), and every enemy's shape and the hero's are
   too (`Echo`), so what you can touch parts from the dark behind it while
   the dark itself stays. Numbers in `audits/2026-12-29-plateau.md`. Leading
   lines toward the exit wait on N5.
6. **No giveaways: met as far as checked.** No hint system exists.
7. **Gentle nudge: built** (2026-12-29, `Nudge`, `NudgeRules`). After
   20 s without getting 48 px closer than ever to the room's next objective
   (the nearest unlit brazier on the way to the exit, else the exit), a soft
   ring of firelight swells and fades over it, or at the screen's edge on the
   way to it. A death or a new objective starts the clock again. Every number
   is in `config/atmosphere.tres` (*Nudge*).
8. **Fair luck: applies later.** Nothing in the game is random in a way
   that pays out. Randomness today is only looks and sound: arc shapes,
   bat flight phases, storm timing, sound pitch, and which death line you
   get. No drops, no crits, no ammo pickups and no stamina. The rule waits
   for the first random reward, if one ever arrives.
9. **HUD on the hero: built, fading version not yet played.** The game has
   no ammo or stamina bars, but it has a counter. `SwordCounter` draws your
   swords and the ward's flames in one row over the hero's head, with Act
   4's gems above (`HudLayout`). Matt played it always on and found it too
   distracting, so it now shows for 1 s after any change and fades over
   0.5 s (`counter_show_seconds`, `counter_fade_seconds` in
   `config/sword.tres`). The ward's flames fade with it while the ward is
   whole. A broken ward's cold wick stays lit, because the next touch
   kills. With swords never lost there is nothing to keep count of between
   changes.

## Open for Matt

- **Rule 3 and rule 4 were written to match the build** (2026-12-27, on
  Matt's "widen"): 60 ms on a kill, and bosses allowed a longer warning.
  Either can still change.
