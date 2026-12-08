## Which rules the sword obeys, as switches, so two rule sets can be played
## side by side in one room (the slice, `BUILD_PLAN.md`, S1).
##
## The design review of 2026-12-08 found that almost every use of the sword
## ended in losing it, so the safe play was not to throw. These are the three
## changes it proposed, each off in `config/sword_rules.tres` (the game as it
## was) and on in `config/sword_rules_sharp.tres`. F3 swaps them live in any
## debug build, the way Tab swaps the jump. Whichever wins goes into `SPEC.md`
## and the loser is deleted, so this file is meant to be short-lived.
class_name SwordRules
extends Resource

## Shown when F3 swaps, so you know which game you are feeling.
@export var rules_name: String = "unnamed"
## Why this set exists. Read by nobody, written for the next session.
@export_multiline var note: String = ""

## A returning sword kills what it passes through and keeps flying home.
## Off: "both die" on either leg, and only a recall survives a kill.
@export var return_cuts: bool = false
## A sword that hits stone or armour in flight clangs off and falls, to be
## picked up. Off: it is destroyed.
@export var stone_drops: bool = false
## The throw works mid-somersault, so a running jump can throw. Off: the
## flip locks the throw and the recall out (`Locomotion.can_throw`).
@export var throw_in_somersault: bool = false
## How fast a sword that clanged off stone is knocked back the way it came,
## px/s, before gravity and drag have it. Only used with `stone_drops`.
@export var clang_speed: float = 90.0
