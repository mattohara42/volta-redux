# CLAUDE.md: Volta Redux

A 2D puzzle platformer in Godot 4, reimagining Datasoft's *Conan: Hall of Volta*
(1984). **Read `SPEC.md` first**: it is the source of truth for every design
decision, and its section *The sword is the game* is the one thing the whole
project hangs off. `BUILD_PLAN.md` defines milestone order, M0 to M16 in four
phases. `HANDOFF.md` is the state snapshot and is the first thing to read at the
start of a session.
**The rest of the docs**, each short enough to read in five minutes:
`BRIEF.md` (the one page: premise, core loop, non-goals), `GAMEPLAY.md`
(states, win and loss, screen flow, and Matt's nine rules of play; read it
before changing anything a player feels), `ART_DIRECTION.md` (the look and
UI motion), `TONE.md` (how the words sound), `LORE.md` (the story, Matt's
lines only), `ASSETS.md` (what exists, by folder), `BACKLOG.md` (ideas not
now) and `AUDITS.md` (numbers-only checks of the build).

This is a second attempt, in the same repo as the first. **The first was a
faithful Phaser 3 remake and it stalled one board into seven**, because the 1984
game is not good enough to copy. `SPEC.md` → *What changes from 1984, and why* is
the table that matters.

**That code is deleted from `main` and kept in history.** Do not resurrect it: it
is a different engine solving a different problem, and reading it will pull the
design back toward the trace. `assets/reference/` is the part worth keeping.

## Run and test

A native Godot 4.7.2 app: it opens a window, there is no URL and no web build.

```
tools/dev.sh import        # after a clone or a pull
tools/dev.sh play [scene]  # the game, from the save, or one scene
tools/dev.sh test          # headless assertions
tools/dev.sh route         # every exit, in order, to the ending
tools/dev.sh walkback      # every room can be walked back
tools/dev.sh scenarios NAME  # one capture scenario, by name
```

**Never run the whole scenario set on Matt's Mac** (Matt, 2026-12-22): it opens
dozens of Godot windows over whatever he is doing. CI runs it on every push.
Locally run `test`, `route` and `walkback`, which open no window, and take
screenshots one at a time. He often has the game open from this folder, so
work in a separate `git worktree`.

Controls and the playthrough steps are in `README.md` → *A playthrough, step by
step*. After a playtest, `python3 tools/play_log.py` sums up the log.

## Architecture rules

- **Godot 4, GDScript.** Not C#, not GDExtension, not a plugin-heavy setup. If a
  change seems to need a new addon, stop and discuss it first.
- **All tuning values live in `.tres` resources under `config/`.** Movement,
  the sword, hazards, each enemy. No magic numbers in a script, and no number
  that decides how the game feels living anywhere except one of those files.
  This is the rule that makes M14, the tuning pass, possible at all.
- **Pure functions go in `scripts/logic/`, which is where the tests reach
  them.** Anything that is really a rule (a trajectory, a threshold, a state
  transition table) belongs there rather than inside a node that a headless test
  cannot instantiate.
- **One `AnimationTree` state machine per character**, and the character script
  sets parameters on it. Never call `AnimationPlayer.play()` from gameplay code.
  Two things deciding what is on screen is how a rig gets stuck mid-throw.
- **The sword is one scene and one script.** Every behaviour it has (fly, return,
  catch, embed, recall, conduct) is a state in that one machine. The moment a
  second script starts special-casing sword behaviour for one room, the design
  has drifted.
- **Rooms are scenes, and a room never reaches into another room.** Act state
  lives in an autoload. A room that knows what room comes next cannot be tested
  or reordered.
- **Characters animate in pixel-art frames, objects move by transform**
  (`ANIMATION.md`). This replaced the cutout rig on 2026-09-26, with the switch
  to pixel art. Boiling between generated frames is the known risk: filmstrip
  every animated delivery before building on it.
- **`ART_DIRECTION.md` governs every visual choice**, including shaders,
  particles and UI. Coloured darks only, no neutral black or grey anywhere.
  Automate the check the way the last project did.
- **Atmosphere is code, not art.** Bubbling lava, arcs, sparks, heat haze: these
  are shaders and particle emitters. If one of them is being drawn as a PNG
  loop, that is a bug in the approach.
- **`assets/reference/` is read-only source material, never shipped art.** It is
  53 screenshots of somebody else's 1984 game. Look at it for what a board
  contained and what an enemy was. Nothing in it is traced, ripped or loaded by
  the game, and no file in it is edited.

## Design decisions already made (don't relitigate)

- **Three swords, never lost** (Matt, 2026-12-27; it was "three, cap five").
  At most three are out in the world: an empty-handed throw sends the oldest
  home. Ten was the original's number and it is why no single throw mattered
  there.
- **The sword returns to where you are now**, not to where you threw from. This
  is what makes moving during a throw a decision.
- **Lava, spikes and live metal kill outright. An enemy breaks your ward first**
  (Matt, 2026-12-22, `SPEC.md` → *Difficulty*). Dying stays cheap: under one
  second to moving again, swords and ward restored, at the last brazier.
- **No health bar beyond the ward, no difficulty modes, no mobile controls** in v1. See
  `SPEC.md` → *Non-goals*.
- **The two bosses cannot be beaten by throwing.** A game with one verb needs its
  bosses to ask what else that verb does.
- **The caged creature is a dragon, visible from Act 1.** It is the Act 2
  mini-boss, chained rather than killed, and freed with current in Act 4. The
  ending only lands if you have been walking past it for an hour. (Changed from
  a bird on 2026-09-28, `LEVELS.md`.)

## Workflow

- **Read `HANDOFF.md` first.** It is a state snapshot and a set of pointers:
  active milestone, its done-when, the next action, and what is blocked on a
  human. **At the end of every session, update its Status block** (the table at
  the top), then the rest where it moved, and **keep it cheap**: rewrite it,
  never append; a resolved thread becomes one line or disappears; never restate
  another doc, link it; no session narrative, which is what `git log` is for.
- **State which milestone is active and its done-when at the start of every
  session.** Work exactly one at a time.
- Mid-build ideas go to `BACKLOG.md`, never into the current milestone.
- **`git fetch` before branching**, and branch from `origin/main` rather than
  local `main`. Re-branch after every squash-merge.
- **Build and test through `tools/dev.sh`** (*Run and test*, above).
  It finds Godot on macOS and Linux, and it is what CI runs, so a command that
  works there works here. `README.md` has the detail.
- **`GEMINI_NOTES.md` is required reading before writing any art prompt.**
  Art now comes from the Sprite Fusion API (`ART.md`), so treat its findings as
  hypotheses until each is tried there.
- **Give any prompt for Matt to paste (Gemini, Sprite Fusion) in a fenced code
  block**, never as a quote, so it copies in one click.
- **`SPRITE_FUSION_API_KEY` lives in the environment, never in the repo.** Not
  in a file, a commit, a log line, a URL or a test fixture.
- **An assertion proves the code ran, not that the picture is right, so draw the
  thing you measured.** The last project shipped four bugs past green assertions
  and every one was obvious the moment something was rendered. When a number
  describes a position, a colour or a shape, render it before believing it. In
  Godot that means a screenshot from a real running build, not the editor
  viewport.
- **Verify feel by playing, not by reasoning about it.** Every done-when in
  Phase 1 of `BUILD_PLAN.md` is a feel criterion, and feel criteria cannot be
  discharged by a passing test.
- **In a pipeline tool, the destructive mode is the flag.** Make the path that
  destroys work the one you have to ask for, and let the tool refuse when nobody
  asked.
- Surface code smells as separate issues. Don't refactor unrelated code.
- If a requirement is ambiguous: for structural questions, ask. For small
  reversible details, pick the most reasonable option and record the assumption
  in the commit or PR.
- **Open PRs ready for review, not as drafts, and enable auto-merge (squash)**
  rather than merging. GitHub merges the moment CI is green, nobody waits on
  it, and a red PR stays open with its failure in view instead of landing on
  `main` (#208). Do not merge by hand over a red or pending CI.

## House style

**No em-dashes, anywhere.** Use a period, a comma, a colon or parentheses, or
restructure the sentence. Docs, code comments, commit messages, PR bodies and
any string a player reads. Put a test on it early; it is much cheaper than the
1,619-replacement pass the last project needed.

## The user

Prefers the simplest solution that fits, explicit uncertainty flagging, and being
offered better long-term alternatives when they exist. Ask before assuming, on
anything structural. This is a personal project and the point is that it is good,
not that it is finished.
