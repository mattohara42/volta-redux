"""Act 2, level 1 (`levels/act2_caverns.beats`): writes `levels/act2_caverns.level`.

Kept so the layout can be read and changed as code; the .level file is what the
game loads. Run from the repo root: `python3 tools/act2_caverns_layout.py`.

The level snakes. Beats 1 to 8a run east across floors 5 to 3, the second half
drops off the well's top ledge to floor 3, runs on east (9 to 12), goes down the
flue (13), and comes back west under everything on floors 2 and 1 (14 to 19).
"""
import sys

W, H = 356, 48
g = [['#'] * W for _ in range(H)]


def fill(c0, c1, r0, r1, ch):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch


def put(c, r, ch):
    g[r][c] = ch


def slabs(c0, c1, r):
    """A line of falling slabs from c0 to c1 on row r: three cells each, two-cell
    gaps between, starting and ending with a gap (each run of `=` is one slab)."""
    c = c0 + 2
    while c + 2 <= c1:
        fill(c, c + 2, r, r, '=')
        c += 5


F5, F4, F3, F2, F1 = 14, 20, 26, 36, 42

# --- First half: beats 1 to 8a, floors 5 to 3, running east ---------------
# 1. The undercroft: floor 5, a timber beam under the rock roof.
fill(0, 29, 7, F5 - 1, '.')
fill(6, 24, 6, 6, 'w')
put(3, F5 - 1, 'B'); put(6, F5 - 1, '@')
# 2. The first ferry: lava too wide to jump, a basalt slab riding over it.
fill(30, 47, 7, 17, '.'); fill(30, 47, 18, 19, '~')
fill(30, 32, F5, F5, 'F')
# 3. The first slabs, over a dry pit (4. the vent at its foot).
fill(48, 51, 7, F5 - 1, '.')
fill(52, 63, 7, F5 - 1, '.')
fill(52, 63, F5, F4 - 1, '.')
slabs(52, 63, F5)
fill(52, 53, F5, F4 - 1, 'V')
fill(58, 63, 8, 11, 'S')
# far bank, then down to floor 4
fill(64, 67, 7, F5 - 1, '.')
fill(68, 75, 7, F4 - 1, '.')
fill(68, 68, F5, F4 - 1, 'H')  # the way back up to floor 5
# 5. The ferry under the bat.
fill(76, 95, 7, 21, '.'); fill(76, 95, 22, 23, '~')
fill(76, 78, F4, F4, 'G')
fill(83, 89, 14, 18, 'A')
fill(96, 101, 7, F4 - 1, '.'); put(98, F4 - 1, 'B')
# 6. The causeway: two lines of slabs over lava, a bat at body height.
fill(102, 117, 7, 21, '.'); fill(102, 117, 22, 23, '~')
slabs(101, 108, F4); fill(109, 110, F4, 23, '#'); slabs(110, 118, F4)
fill(112, 116, 16, 19, 'Q')
fill(118, 123, 7, F4 - 1, '.')
# 7. The low passage: the tide comes up over a stone floor, between raised
# rock refuges, and goes back under it.
fill(124, 131, 7, F3 - 1, '.'); put(127, F3 - 1, 'B')
fill(124, 124, F4, F3 - 1, 'H')  # the way back up to floor 4
fill(132, 171, 20, F3 - 1, '.')
for c0, c1 in [(142, 144), (156, 158)]:
    fill(c0, c1, F3 - 2, F3 - 1, '#')
put(132, F3 - 1, 'L'); put(171, F3 - 1, 'L')
fill(172, 179, 7, F3 - 1, '.')
# 8. The geyser well: a steam vent out of the rock beside the lava.
fill(180, 194, 7, F3 - 1, '.')
fill(186, 187, F5, F3 - 1, 'J')
fill(188, 189, F3 - 3, F3 - 1, 'T')
fill(190, 194, F3, F3 + 1, '~')
fill(188, 205, F5, F5 + 1, '#')
fill(195, 213, 7, F5 - 1, '.')
fill(194, 200, 8, 11, 'R')
# 8a. The sword graveyard, sealed in the roof; the portal is the way in.
fill(172, 185, 1, 5, '.')
fill(174, 175, 3, 5, 'U')
put(182, 5, 'c')
fill(178, 179, 1, 2, 'K'); fill(183, 184, 1, 2, 'M')

# --- Second half: beats 9 to 19 -------------------------------------------
# Off the well's top ledge and down to floor 3 east: a pit, and a ladder back.
fill(209, 213, F5, F3 - 1, '.')
fill(208, 208, F5, F3 - 1, 'H')
fill(209, 323, 18, F3 - 1, '.')  # the floor-3 run east
# 9. The scorpion's dock: a ferry over lava to a bank a scorpion walks, and a
# timber post behind it.
fill(220, 235, F3, F3 + 1, '~')
fill(220, 222, F3 - 1, F3 - 1, 'N')  # rides on the lava, a step up from the banks
fill(242, 243, F3 - 1, F3 - 1, 'P')
fill(251, 251, F3 - 3, F3 - 1, 'w')  # a jump high, and level with a throw from the ferry
put(239, F3 - 1, 'B')
# 10. The quick bridge: slabs that drop before a throw comes home, a bat at
# body height at the far end.
fill(254, 268, F3, F3 + 1, '~')
slabs(254, 270, F3)
fill(264, 270, F3 - 4, F3 - 1, '2')
# 11. The tide gallery: a longer passage, a bat over the middle refuge.
for c0, c1 in [(294, 296), (304, 306), (314, 316)]:
    fill(c0, c1, F3 - 2, F3 - 1, '#')
put(284, F3 - 1, 'O'); put(323, F3 - 1, 'O')
fill(302, 308, 20, 23, '3')
# 12. The forge hall: a taller working, a brazier and a live coal.
fill(324, 353, 16, F3 - 1, '.')
put(328, F3 - 1, 'B'); put(340, F3 - 1, '1')
# 13. The flue: the way down is a geyser shaft that throws you back up.
fill(350, 351, F3, F1 - 1, 'X')
fill(340, 351, F1 - 4, F1 - 1, '.')  # its foot, a dry alcove beside the shaft
fill(350, 351, F1 - 4, F1 - 1, 'X')
# 14. The rising shaft: a tide that climbs past every refuge in it.
fill(331, 339, F2 + 1, F1 - 1, '.')
fill(331, 334, F1 - 3, F1 - 3, '#')        # a ledge
fill(331, 331, F2, F1 - 4, 'H')             # and a ladder to the top
fill(332, 339, F2 - 3, F2, '.')             # head room over the ledge, and the climber's hole
put(339, F2 + 1, 'Z'); put(331, F1 - 1, 'Z')  # the ladder's column too
fill(316, 331, F2 - 5, F2 - 1, '.')
put(322, F2 - 1, 'B')
# 15. The ferry gate: a lift down a lava shaft, its switch in the shaft's wall
# at riding height, the gate at its foot.
fill(313, 315, F2 - 5, F1, '.')
fill(313, 315, F1 + 1, F1 + 2, '~')
fill(313, 315, F2, F2, 'Y')
fill(316, 316, F2 + 2, F2 + 3, 'W')
fill(312, 312, F1 - 3, F1 - 1, 'D')
put(313, F2 + 1, 'I'); put(315, F1 - 2, 'I')
# 16. The roost over the slabs: slabs over lava to a ladder, a bat at its top.
fill(290, 311, F2 + 1, F1 - 1, '.')
fill(292, 305, F1, F1, '.'); fill(292, 305, F1 + 1, F1 + 2, '~')
slabs(290, 307, F1)
fill(291, 291, F2, F1 - 1, 'H')
fill(276, 291, F2 - 5, F2 - 1, '.')
fill(290, 290, F2, F2, '.')  # a hole the ladder's climber fits
put(287, F2 - 1, 'B')
fill(293, 298, F2 + 1, F2 + 3, '4')
# 17. The planks over the tide: planks that hold once, over a passage the
# tide floods, an ant on its ceiling. At the far wall a slot over a refuge,
# with a ladder in it: the way back up, which every room has to have.
fill(262, 275, F2 - 5, F2 - 1, '.')
for i, a in enumerate("abde"):
    fill(273 - 3 * i, 275 - 3 * i, F2, F2, a)
fill(261, 263, F2, F2, '.')
fill(244, 275, F2 + 1, F1 - 1, '.')
fill(244, 260, F2, F2, '.')                 # head room to jump the refuge from the west
fill(261, 264, F1 - 2, F1 - 1, '#')         # the refuge, clear of a high tide
fill(262, 262, F2, F1 - 3, 'H')             # and a ladder from it up through the slot
put(248, F1 - 1, '7'); put(275, F1 - 1, '7')
put(265, F2 + 1, '5'); put(274, F1 - 1, '5')
# 18. The high bank: a jet that throws you a storey short of the bank, against
# a timber face. Throw into it at the top of the jet, step off onto the shelf
# beside it, and jump to the sword: the jet holds you level with its top, a
# throw goes in a body's middle higher, so the shelf is where you jump from.
# You walk into the jet under the shelf.
fill(242, 244, F2 - 4, F1 - 1, '.')
fill(245, 247, F2 - 3, F1 - 1, '.')
fill(242, 244, F2 + 2, F2 + 2, '#')
fill(240, 241, F2, F1 - 1, '6')
fill(240, 241, F2 - 7, F2 - 1, '.')
fill(218, 241, F2 - 7, F2 - 5, '.')
fill(239, 239, F2 - 4, F2 + 1, 'w')
put(235, F2 - 5, 'B')
# 19. The lair stair: a long stair down to floor 1 and the way out.
for k in range(10):
    s = F2 - 3 + k
    fill(215 - 3 * k, 217 - 3 * k, s - 4, s - 1, '.')
fill(176, 187, F1 - 4, F1 - 1, '.')
put(179, F1 - 1, 'E')

things = """F lift travel=15,0
G lift travel=17,0
N lift travel=13,0
Y lift travel=0,6
V geyser
J geyser
X geyser
6 geyser
L tide
O tide
7 tide
Z tide climb
T portal to=U
U portal
P scorpion range=112
D gate
W switch opens=D
I eyeball
a slab holds=1
b slab holds=1
d slab holds=1
e slab holds=1
5 ant
S bat
A bat
Q bat
R bat
2 bat
3 bat
4 bat
K bat dormant
M bat dormant
c coal
1 coal"""

head = """# Act 2, level 1: the lava caverns, from the undercroft down to the lair
# door (`levels/act2_caverns.beats`). One level in place of today's mouth,
# geyser shaft, causeway and tide rooms (Matt, 2026-12-29: "one big level").
# It snakes: beats 1 to 8a run east over floors 5 to 3, 9 to 12 go on east on
# floor 3 from the well's top ledge, the flue (13) drops to floor 1, and 14 to
# 19 come back west under everything on floors 2 and 1.
# Written by `tools/act2_caverns_layout.py`; change it there.
size 16
"""
out = head + "[map]\n" + "\n".join("".join(r) for r in g) + "\n[things]\n" + things + "\n"
path = sys.argv[1] if len(sys.argv) > 1 else "levels/act2_caverns.level"
open(path, "w").write(out)
print("ok", W, H)
