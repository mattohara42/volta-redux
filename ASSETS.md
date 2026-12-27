# ASSETS.md: what exists, by folder

The manifest, one row per folder, counted from the repo on 2026-12-27.
How each piece was made, and what is left to make, is in `ART.md`. Refresh
the counts when a batch lands: `find assets/art -type f ! -name '*.import'`.

Status words: **in build** means the game loads it. **Placeholder** means
it stands in until the real thing comes. **Raw** means generated but not
shipped. **Reference** is read-only source material, never shipped.

| Folder | Kind | Files | Holds | Status |
|---|---|---|---|---|
| `assets/art/hero/` | sprite sheets | 17, rig 5 | Lothar's thirteen states, idle, the sword | in build. The slash has no art yet: placeholder (`ART.md`, *The slash*) |
| `assets/art/enemies/` | sprite sheets | 18 | the six enemies, the chained and flying dragon, the generator | in build |
| `assets/art/bat/` | sprite sheet | 2, rig 3 | the bat and its flap | in build |
| `assets/art/portal/` | sprites | 6 | stump and stone portal frames | in build |
| `assets/art/forest/` | tiles, props, background | 2, plus 58 in ground, kit, props, tiles_px, trees | the forest | in build |
| `assets/art/act1/` | tiles, props, background | 5, plus 48 in kit, props, tiles, tiles_px, yard | the moat and the outer wall | in build |
| `assets/art/act2/` | tiles, props, background | 2, plus 24 | the lava caverns | in build |
| `assets/art/act3/` | tiles, props, background | 2, plus 14 | the generator | in build |
| `assets/art/act4/` | tiles, props, background | 2, plus 13 | the Hall of Volta | in build |
| `assets/audio/music/` | music, Ogg | 8 | four acts, the dragon, the generator, Volta, the flight | in build, rendered from code (`tools/synth/`) |
| `assets/audio/sfx/` | sound, WAV and Ogg | 36 | the sword's eight sounds and everything else | in build, rendered from code |
| `assets/fonts/` | font | 1 | Jersey 10, with its licence | in build |
| `assets/art_raw/` | raw deliveries | 677, plus 74 experiments | Sprite Fusion and Gemini output before picking and recolouring | raw |
| `assets/reference/` | screenshots | 53 | the 1984 game, four ports | reference, never shipped |

Lava, water, fire, arcs, sparks and glow are shaders and particles, not
files (`CLAUDE.md`: atmosphere is code).

## Still to make

`ART.md`, *What is left to generate*, holds the costed list (about 62
requests for everything, about 52 for the lean cut, estimated 2026-10-03).
The next art call blocked on Matt is the slash (`HANDOFF.md`).
