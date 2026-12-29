"""Act 2, level 1, first half (beats 1 to 8a of levels/act2_caverns.beats): writes levels/act2_caverns.level. Kept so the layout can be read and changed as code; the .level file is what the game loads."""
W, H = 212, 48
g = [['#'] * W for _ in range(H)]
def fill(c0, c1, r0, r1, ch):
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            g[r][c] = ch
def put(c, r, ch): g[r][c] = ch
F5, F4, F3 = 14, 20, 26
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
fill(52, 63, F5 + 1, F4 - 1, '.')
fill(52, 53, F5, F5, '.')
fill(54, 63, F5, F5, '=')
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
fill(102, 108, F4, F4, '='); fill(109, 110, F4, 23, '#'); fill(111, 117, F4, F4, '=')
fill(112, 116, 16, 19, 'Q')
fill(118, 123, 7, F4 - 1, '.')
# 7. The low passage: the tide, between rock refuges.
fill(124, 131, 7, F3 - 1, '.'); put(127, F3 - 1, 'B')
fill(124, 124, F4, F3 - 1, 'H')  # the way back up to floor 4
fill(132, 171, 22, 25, '.')
for c0, c1 in [(132, 141), (145, 155), (159, 171)]:
    fill(c0, c1, F3, F3 + 1, '.')
put(132, F3 + 1, 'L'); put(171, F3 + 1, 'L')
fill(172, 179, 7, F3 - 1, '.')
# 8. The geyser well: a steam vent out of the rock beside the lava.
fill(180, 194, 7, F3 - 1, '.')
fill(186, 187, F5, F3 - 1, 'J')
fill(188, 189, F3 - 3, F3 - 1, 'T')
fill(190, 194, F3, F3 + 1, '~')
fill(188, 205, F5, F5 + 1, '#')
fill(195, 207, 7, F5 - 1, '.')
fill(194, 200, 8, 11, 'R')
put(204, F5 - 1, 'E')
# 8a. The sword graveyard, sealed in the roof; the portal is the way in.
fill(172, 185, 1, 5, '.')
fill(174, 175, 3, 5, 'U')
put(182, 5, 'c')
fill(178, 179, 1, 2, 'K'); fill(183, 184, 1, 2, 'M')
things = """F lift travel=15,0
G lift travel=17,0
V geyser
J geyser
L tide
T portal to=U
U portal
S bat
A bat
Q bat
R bat
K bat dormant
M bat dormant
c coal"""
head = """# Act 2, level 1: the lava caverns, from the undercroft down to the lair
# door (`levels/act2_caverns.beats`). One level in place of today's mouth,
# geyser shaft, causeway and tide rooms (Matt, 2026-12-29: "one big level").
# Built in two halves: this is the first, beats 1 to 8a, floors 5 to 3. The
# second half, beats 9 to 19, joins on at the well's top ledge.
size 16
"""
out = head + "[map]\n" + "\n".join("".join(r) for r in g) + "\n[things]\n" + things + "\n"
open("/home/claude/vr-2/levels/act2_caverns.level", "w").write(out)
print("ok", W, H)
