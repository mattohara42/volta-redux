# AUDITS.md: measuring the build, numbers only

Seven audits that hold up a mirror to the build. They come from a post Matt
shared on 2026-12-27, adapted to a keyboard platformer with almost no UI.

**The one rule: an audit reports numbers and never suggests a fix.** The
moment it says "consider adding", it stops being a measuring tape. Matt
reads the numbers and decides what, if anything, is a problem. Write a
result to `audits/YYYY-MM-DD-<name>.md` and link it from `HANDOFF.md`.

**How a run is made.** A session cannot play the game. Every audit runs on
a scripted route through a real build: a capture scenario
(`tools/dev.sh scenarios NAME`), `tools/dev.sh route`, or Godot's movie
writer (`HANDOFF.md`, *Traps*). Say which in the result, because a scripted
run moves like a bot, not like a new player. Never run the whole scenario
set on Matt's Mac (`CLAUDE.md`).

## 1. Prompt count

For the first 10 minutes, in 1-minute intervals, count the most on-screen
things at once that ask for input or attention: menu items, cards, prompts,
HUD elements. List them. Timeline and counts only.

## 2. Reading load

For the text shown in the first 1, 5 and 10 minutes: the exact word count,
the average sentence length, and the longest block a player reads before
they can act. Raw metrics only. (Today's text is the opening card, act
cards, death lines, the pause menu and the end card.)

## 3. UI consistency

Over the first 10 minutes, inventory every distinct visual style: box and
button shapes, corner treatments, font sizes and weights, shadow styles.
List them. No fixes. (`ART_DIRECTION.md` allows one font at three sizes.)

## 4. Text on screen at once

In main play, count the text visible at the same time (HUD numbers, labels,
cards, death lines) and the share of the screen it covers. Numbers only.

## 5. Motion and popup log

Over 10 minutes of menus and cards, log every transition, card or modal:
how long it takes to come in and go out, whether it blocks input while it
moves, and whether it uses the same motion as the others. The log only.

## 6. Colour and value separation

Across the game, name the dominant background, UI and gameplay colours, and
list every place where something you can touch has nearly the same
brightness as what is behind it. No new palette. (`ART_DIRECTION.md`,
*Contrast is a gameplay system*, and `GAMEPLAY.md`, rule 5.)

## 7. Dead air

In the first 5 minutes, timestamp every stretch over 10 s where the player
is neither pressing an action nor reading new text: waits on animations,
camera moves, transitions, cards. A timestamped table only.
