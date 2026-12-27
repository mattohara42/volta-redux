# ART_DIRECTION.md: how it looks

> **Governs every visual choice**, including things drawn in code: shaders,
> particles, UI, the lava. Not only generated PNGs. Companion to `ANIMATION.md`.

## The anchor

**Pixel art lit by fire and by electricity.** Native-resolution sprites at the
game's own 640x360, every pixel placed on purpose, scaled up only by whole
numbers. This is a castle with a lava pit in it, so the register is dark and
dramatic, and specifically **not** the warm cozy register of the fishing game.

**Changed 2026-09-26, from painted to pixel.** The first direction was
painterly (visible brushwork, soft edges, art authored at 4x and filtered
down). It moved to pixel art so the Sprite Fusion API could become the
generator (`ART.md`). The rules below that are about light and readability
carried over unchanged, because they were never about brushwork.

The named reference, to argue against rather than to copy: **Mignola's
silhouettes**, where a figure is a shape first and detail second. At 40 px tall
that is not a style choice, it is the only thing that reads.

## The one rule everything else hangs off

**Every dark is a coloured dark. There is no neutral black and no neutral grey
anywhere.**

This is not a style preference carried over from the last project, it is
structural. Every light source in this game is coloured: firelight is amber,
lava is orange, the generator is cyan. A neutral black cannot receive coloured
light, so a scene painted with neutral darks goes muddy the instant a lava glow
falls across it, and the glow reads as a filter laid on top rather than as the
thing lighting the room.

Deep darks are **cold violet-blue** in stone and shadow, **warm umber** in wood
and leather. If a value is below about 15% luminance and its saturation is under
about 0.12, it is wrong. Automate this check the way the last project did.

## Palette

Descriptive first, because the generator responds to prose and not to hex. The
hex values are for the code side: shaders, UI, particles.

**Cold stone.** Everything not on fire. Blue-violet greys, damp and slightly
green in the moat, drier and more purple inside the castle.
`#3a3550` deep, `#565073` mid, `#7d7a99` lit.

**Firelight.** Braziers, torches, the hero's rim light. Amber going to
honey-cream at the source, never to white.
`#f0a63c` core, `#ffd98a` hot, `#a35a22` falloff.

**Lava.** The one saturated thing in the game and it should feel like it. A
deep clotted red crust with orange fissures and a yellow-white core where it
bubbles.
`#6b1f14` crust, `#d94f1e` flow, `#ffb64a` fissure, `#fff0c2` core.

**Steam.** A geyser's column, and the only pale thing in the game. Cool and
desaturated, because a geyser is the one hazard in the game that does not kill
you: the rule below reserves warm and saturated for what does, and a jet painted
in it would be a lie told at a glance. It must not be taken for the arc either,
which is cool but saturated and hard-edged where this is soft and low in chroma.
Lit from the lava it rises out of, so it keeps a little warmth at the vent and
loses it going up.
`#7e9bb0` body, `#cfe4ea` core.

**Spikes.** Iron, not rock. Warm and saturated, because the rule below says
anything that can kill you is, but held clearly under lava at the bright end:
lava is the one saturated thing in the game and a spike bed must not compete
with it. A dark warm body with a lit point, and the row of points carries the
reading before the hue does.
`#7a2434` iron, `#e0956f` tip.

**Electricity.** The only cool bright, and it belongs to Act 3 and to Volta.
Cyan going to white, thin and hard-edged against everything else being soft.
`#5fe0e8` arc, `#eafcff` core, `#2a6f8a` residue.

**The storm is Volta's too** (Matt, 2026-10-24). Lightning over the outer
wall in Act 1, and through the hall's windows in Act 4, is his electricity
seen from a long way off: foreshadowing, so it uses his colour rather than
breaking the rule. The flash over everything is the arc's core, `#eafcff`,
never a pure white, and a bolt is only ever drawn where the sky shows
(Act 4's windows). Rain is cold stone, `#7d7a99`, under the room's dark.

**Indoors is darker than outdoors, and rain stays out** (Matt, 2026-12-22).
Under a roof the act's ambient drops and torches, braziers and windows are what
you see by, so a room is pools of warm and cold with dark between them. A
castle window is code (`StormWindow`): night, rain and Volta's lightning.

**Gold.** Gems, keys, the sword's edge, anything the player collects or uses.
Reserved. If it is gold, it is interactive.
`#e8c25a` face, `#a37c26` shade.

## Contrast is a gameplay system, not a look

In a game where one hazard kills you instantly, **readability is a rule and not
an aesthetic**. Two hard constraints:

1. **Silhouette first.** The hero, every enemy, and every interactive object must
   be identifiable as a black shape on a white field. Test it: render the room,
   threshold it, and look. If two things become one shape, one of them changes.
2. **Backgrounds lose.** Backgrounds are darker and less saturated than anything
   the player can touch. A background element may never be as bright as a
   brazier or as saturated as lava. When a room looks flat because the background
   is receding correctly, the fix is more depth in the background, never more
   brightness.

**Anything that can kill you is warm and saturated. Anything you can stand on is
cold and matte.** A player should be able to answer "can I touch that" from
colour alone, at speed, in peripheral vision.

3. **A mechanism reads as a mechanism before it is used.** Gold is reserved for
   what the player interacts with, and that reservation buys nothing if the gold
   only arrives once the thing has been operated. A switch, a brazier, a gem
   holder: each has to say what it wants while the player is still deciding, not
   confirm it afterwards. Shape carries as much of this as colour, so a
   mechanism gets a silhouette that names the verb: a slot takes a blade.

   Found by playing. M2's switch was a brown box that turned gold once a sword
   was in it, and the person who built the room could not find it.

## Outline and edge

**Outlines are allowed, and they are coloured.** A pixel-art outline is a
line of darks, so it obeys the one rule above: violet-blue or umber, never a
neutral black. Prefer a selective outline (darker on the shadow side, lighter
or broken where the light falls) over a uniform one. Where a shape will not
separate from its background, the first fix is still a **rim light from the
nearest real light source**. The outline is the second.

## Scale and resolution

Design resolution 640x360, rendered at **integer multiples only**, so the game
is playable at 1280x720 and 1920x1080 with every pixel a clean square. Art is
authored at **1x**: one art pixel is one design pixel. A full-screen background
is 640x360 of art, painted and then pixelated rather than drawn at 1x, which
leaves it softer than the sprites in front of it on purpose (`ART.md`, *Four
layers*).

**The hero is 34 to 40 px tall, drawn on Sprite Fusion's 32 canvas**
(decided 2026-09-28, Matt delegating the call). The exact number is whatever
the first size-32 delivery measures, and `config/world.tres`'s `hero_height`
and everything tuned against it then move to match. Why this band, measured
in the M5 room from a real build
(`assets/art_raw/_experiments/hero_size_compare.png`):

- **The room is the puzzle.** The 1984 hero was tiny because monitors were,
  but the thing worth keeping is a small man in a big, dangerous hall, reading
  the whole room before committing. At 34 to 40 px the screen is 9 to 10.6
  heroes tall and shows three or four jump tiers at once.
- **The whole throw fits on screen.** The sword reaches 5 hero heights out and
  returns from up to 7.5. At 54 to 60 px (the size-64 canvas) that round trip
  spans most of the screen, and a puzzle built on where the sword lands
  cannot hide the landing.
- **Smaller than 34 loses the verb.** At 28 px the throw and catch poses have
  too few pixels to read, and those two poses are the game.

**Shape: chunky, not realistic.** About five heads tall, broad shoulders,
large hands and an oversized sword, so the silhouette carries the pose at
this size. The sword is the most important shape on screen and should read
before his face does. Mignola's rule from the anchor, applied to pixels.

**Import with the filter off.** Nearest-neighbour, no mipmaps, and no sprite
drawn at a fractional scale or a sub-pixel position. `ART.md` has the import
settings and when they change over.

**The one exception is rotation.** The sword in flight is one sprite, rotated
(`ANIMATION.md`), and a rotated pixel sprite will shimmer. At the sword's size
it may be fine. Check it in a screenshot before believing either way.

## Lettering

**One pixel font, Jersey 10, for every word a player reads** (decided
2026-10-24, Matt delegating the call): the cards, the pause menu, the death
lines. Godot's own font was smooth and drawn at window resolution, so every
word on screen sat on top of the art rather than in it. A blackletter was
tried for the title and lost: its capital V reads as an I.

It is drawn on a 10 px grid, so it is set at **10, 20 or 40 px only**, with
smoothing off, which keeps its pixels the same squares as the art's
(`scripts/lettering.gd`, and a test on every size). The game's name and THE
END are 40, everything else 20. Words in a card are capitals; a sentence a
player reads (a tally) is set as a sentence. Under the letters is a shadow one
font pixel down and right in a coloured dark. The debug panel keeps Godot's
font, because it is an instrument.

## UI motion

As built on 2026-12-27, not yet a rule. `AUDITS.md` 5 measures it.

- **The opening card** fades in place over the live room. It holds 4 s if
  nobody moves, goes over 1.2 s, and goes at once on the first input
  (`scripts/opening_card.gd`).
- **The act card** pauses the room, fades its words in over
  0.45 s (`card_cover_seconds`, `config/atmosphere.tres`), and holds 2.5 s
  (`complete_card_seconds`). After the last act the end card waits for a
  press.
- **A death line** flies in over 0.2 s, settles over 0.15 s, stays 2.2 s,
  and grows as it fades over its last 0.45 s, while you are already
  running (`config/death.tres`).
- **The pause menu** appears and goes at once, with no motion.
- **The sword counter** rides over the hero's head, a row of swords then
  the ward's flames, 3 px above his frame and on whole pixels
  (`GAMEPLAY.md` rule 9, `scripts/logic/hud_layout.gd`). The newest sword
  still jumps when one comes home.

`GAMEPLAY.md` rule 5 (readable rooms) belongs with *Contrast is a gameplay
system* above and with N5 in `BUILD_PLAN.md`.

## What this direction forbids

- Pure black and pure white, anywhere, including UI text and particle cores.
- Neutral greys in shadow.
- A neutral black outline, on anything.
- Mixed pixel scales: a sprite scaled by a non-integer, or two sprites at
  different pixel sizes on one screen.
- Bloom as a substitute for drawn light. A little is fine. Reaching for it to
  make a scene read means the values are wrong.
- Screen shake on anything except the generator boss, lava impacts and a
  sword's hits (a kill, a bite into wood or metal: Matt, 2026-12-08, with the
  slice). It is a spice and this game has a lot of impacts, so a sword's kick
  stays at one or two pixels (`config/sword.tres`, *Feel*).
- Any UI element that competes with gold. Gold means interactive and nothing else
  gets to use it.
