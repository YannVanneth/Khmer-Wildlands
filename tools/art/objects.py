"""World objects, animals and crops. Every canvas is bottom-anchored: the game
draws it centred horizontally with its last row on the object's ground point."""
import math
import random
from pixel import Canvas, darker, lighter
from palette import P


def finish(c, ink=False):
    c.outline(P["ink"] if ink else None)
    return c


# --- plants -------------------------------------------------------------------------

def tree(fruit=False):
    c = Canvas(32, 40)
    c.rect(14, 24, 4, 15, P["trunk"])
    c.rect(17, 24, 1, 15, P["trunk_dk"])
    c.rect(14, 24, 1, 15, lighter(P["trunk"], 0.2))
    c.px(13, 38, P["trunk"]); c.px(18, 38, P["trunk_dk"])            # root flare
    c.ellipse(16, 17, 13, 11, P["leaf_dk"])
    c.ellipse(15, 14.5, 11.5, 9.5, P["leaf"])
    c.ellipse(11, 10, 6, 4.5, P["leaf_lt"])
    c.ellipse(21, 13, 4, 3, P["leaf_lt"])
    for x, y in ((9, 8), (12, 7), (20, 11), (7, 12), (16, 9)):
        c.px(x, y, P["leaf_xl"])
    for x, y in ((8, 20), (14, 23), (22, 20), (25, 15)):
        c.px(x, y, darker(P["leaf_dk"], 0.2))
    if fruit:
        for x, y in ((10, 16), (19, 18), (23, 12), (14, 20)):
            c.px(x, y, P["orange"]); c.px(x, y - 1, P["yellow"])
    return finish(c)


def palm():
    """Sugar palm (thnot): tall ringed trunk and a round crown of fan leaves."""
    c = Canvas(26, 50)
    for y in range(14, 49):
        c.rect(12, y, 3, 1, P["trunk"] if y % 4 else P["trunk_dk"])
        c.px(12, y, lighter(P["trunk"], 0.15))
    c.rect(11, 47, 5, 2, P["trunk_dk"])
    # round crown made of overlapping fan leaves (sugar palm), lit from the top-left
    c.ellipse(13, 12, 11, 9, P["leaf_dk"])
    for i in range(10):
        a = math.tau * i / 10
        fx, fy = 13 + math.cos(a) * 7, 12 + math.sin(a) * 5.5
        c.ellipse(fx, fy, 4, 3, P["leaf"] if math.sin(a) > -0.2 else P["leaf_lt"])
        tx, ty = 13 + math.cos(a) * 12, 12 + math.sin(a) * 9.5
        c.line(int(fx), int(fy), int(round(tx)), int(round(ty)), P["leaf"])
    c.ellipse(10, 8, 4, 3, P["leaf_lt"])
    c.px(8, 6, P["leaf_xl"]); c.px(11, 5, P["leaf_xl"]); c.px(16, 7, P["leaf_xl"])
    return finish(c)


def bush(berries=None, flowers=None):
    c = Canvas(18, 16)
    c.ellipse(9, 10, 8, 5.5, P["leaf_dk"])
    c.ellipse(8, 8.5, 6.5, 4.5, P["leaf"])
    c.ellipse(6, 7, 3, 2, P["leaf_lt"])
    c.px(5, 6, P["leaf_xl"])
    if berries:
        for x, y in ((4, 10), (9, 7), (13, 10), (11, 12), (6, 13)):
            c.px(x, y, P[berries]); c.px(x, y - 1, lighter(P[berries], 0.35))
    if flowers:
        for x, y in ((5, 9), (10, 6), (13, 9), (8, 12)):
            c.px(x, y, P[flowers]); c.px(x + 1, y, P[flowers]); c.px(x, y - 1, P["white"])
    return finish(c)


def rock():
    c = Canvas(16, 12)
    c.ellipse(8, 7, 7, 4.5, P["stone_dk"])
    c.ellipse(7.5, 6, 6, 3.5, P["stone"])
    c.ellipse(6, 5, 3, 1.5, P["stone_lt"])
    c.px(11, 7, P["moss"]); c.px(12, 7, P["moss"]); c.px(12, 6, P["moss"])
    return finish(c)


def branches():
    c = Canvas(16, 10)
    c.line(2, 7, 13, 4, P["wood"])
    c.line(2, 8, 13, 5, P["wood_dk"])
    c.line(4, 3, 13, 8, P["wood_lt"])
    c.line(5, 3, 14, 8, P["wood"])
    c.px(8, 4, P["leaf"]); c.px(9, 3, P["leaf_lt"])
    return finish(c)


def fibre():
    c = Canvas(16, 16)
    r = random.Random(3)
    for i in range(9):
        x = 3 + i
        h = 6 + r.randrange(6)
        lean = r.choice((-1, 0, 1))
        c.line(x, 14, x + lean * 2, 14 - h, P["palmleaf"] if i % 2 else P["palmleaf_dk"])
        c.px(x + lean * 2, 14 - h, P["sand_lt"])
    c.rect(4, 13, 8, 2, P["palmleaf_dk"])
    return finish(c)


def bamboo():
    c = Canvas(26, 38)
    for x, top in ((6, 6), (12, 2), (18, 8)):
        c.rect(x, top, 3, 36 - top, P["bamboo"])
        c.rect(x + 2, top, 1, 36 - top, P["bamboo_dk"])
        c.rect(x, top, 1, 36 - top, P["bamboo_lt"])
        for y in range(top + 5, 36, 6):
            c.rect(x, y, 3, 1, P["bamboo_dk"])
    for x, y in ((4, 6), (11, 2), (16, 4), (21, 9), (9, 11), (19, 14)):
        c.ellipse(x, y, 3, 1.5, P["leaf"])
        c.px(x - 1, y - 1, P["leaf_lt"])
    return finish(c)


# --- buildings ------------------------------------------------------------------------

def _thatch_rows(c, top, bottom, base, dark, light, holes=False):
    """Layered thatch texture over whatever roof shape is already filled with `base`."""
    for y in range(top, bottom):
        for x in range(c.w):
            if c.get(x, y) != base:
                continue
            if (y - top) % 3 == 0 and (x * 7 + y) % 5 != 0:
                c.px(x, y, dark)
            elif (x + y) % 7 == 0 and x < c.w // 2:
                c.px(x, y, light)


def _finial(c, x, y, flip=False):
    """Carved goose-tail (hamsa) finial curling up from a roof end."""
    d = -1 if flip else 1
    for i, (dx, dy) in enumerate([(0, 0), (d, -1), (d, -2), (0, -3), (-d, -3)]):
        c.px(x + dx, y + dy, P["wood_dk"] if i < 3 else P["wood"])


def _under_house(c, stage, posts):
    """Life in the shade under the floor: krama hammock, clay jars, the loom."""
    if stage >= 1:   # hammock of blue-and-white krama between two posts
        a, b = posts[0] + 2, posts[1]
        for x in range(a, b):
            sag = int(round(4 * math.sin(math.pi * (x - a) / max(1, b - a))))
            c.px(x, 47 + sag, P["krama_blue"] if x % 2 == 0 else P["krama_lt"])
            c.px(x, 48 + sag, P["krama_blue"] if x % 2 else P["krama_lt"])
    for i, (x, r) in enumerate(((posts[2] + 5, 3.5), (posts[2] + 10, 2.5))):   # water jars
        c.ellipse(x, 59, r, r, P["clay"])
        c.rect(int(x - 1), int(59 - r - 1), 3, 1, P["clay_dk"])
        c.px(int(x - 1), int(58 - r / 2), lighter(P["clay"], 0.3))
    if stage >= 2:   # a simple frame loom
        lx = posts[1] + 4
        c.rect(lx, 50, 1, 11, P["wood_dk"]); c.rect(lx + 9, 50, 1, 11, P["wood_dk"])
        c.rect(lx, 50, 10, 1, P["wood"])
        for x in range(lx + 1, lx + 9, 2):
            c.line(x, 51, x, 57, P["cream"])
        c.rect(lx + 1, 55, 8, 2, P["krama_blue"])


def house(stage):
    """Family home: a phteah keung (two-tier "bonnet" roof) on tall stilts, 64x64.
    stage 0 = run-down … 3 = restored."""
    c = Canvas(64, 64)
    c.rect(8, 57, 48, 6, P["shadow"])
    posts = (10, 24, 38, 52)
    _under_house(c, stage, posts)
    for x in posts:
        c.rect(x, 39, 2, 24, P["wood_dk"])
        c.rect(x, 39, 1, 24, P["wood"])
    c.rect(6, 37, 52, 3, P["wood"])
    c.rect(6, 39, 52, 1, P["wood_dk"])
    # walls: wooden planks, later woven palm-leaf panels
    for x in range(10, 54):
        if stage >= 3:
            col = P["palmleaf"] if (x + x // 2) % 3 else P["palmleaf_dk"]
        elif stage >= 2:
            col = P["wood_lt"] if x % 4 == 0 else P["wood"]
        else:
            col = P["wood"] if x % 4 else P["wood_dk"]
        c.rect(x, 25, 1, 12, col)
    if stage >= 3:
        for y in range(27, 37, 3):
            for x in range(10 + (y % 2), 54, 3):
                c.px(x, y, P["palmleaf_dk"])
    if stage < 2:
        c.rect(13, 31, 2, 5, P["wood_xd"]); c.rect(47, 27, 2, 4, P["wood_xd"])
    for wx in (14, 42):   # shuttered windows
        c.rect(wx, 28, 8, 5, P["wood_xd"])
        c.rect(wx - 2, 28, 2, 5, P["wood_dk"]); c.rect(wx + 8, 28, 2, 5, P["wood_dk"])
        if stage >= 3:   # flower boxes
            c.rect(wx, 33, 8, 2, P["clay"])
            for fx in (wx + 1, wx + 4, wx + 6):
                c.px(fx, 32, P["pink"] if fx % 2 else P["yellow"])
    c.rect(28, 27, 8, 10, P["wood_xd"])
    c.rect(29, 28, 6, 9, P["wood_dk"])
    c.px(33, 32, P["gold"])
    # lower "skirt" roof, then the steep upper gable on top of it
    roof_base = P["thatch"] if stage >= 1 else P["thatch_dk"]
    c.poly([(1, 28), (11, 17), (53, 17), (63, 28)], roof_base)
    _thatch_rows(c, 17, 28, roof_base, P["thatch_dk"] if stage >= 1 else P["thatch_xd"], P["thatch_lt"])
    c.rect(1, 27, 62, 2, P["thatch_xd"])
    c.poly([(13, 19), (32, 2), (51, 19)], roof_base)
    _thatch_rows(c, 2, 19, roof_base, P["thatch_dk"] if stage >= 1 else P["thatch_xd"], P["thatch_lt"])
    c.rect(13, 18, 38, 1, P["thatch_xd"])
    # gable panel with sun-ray boards
    c.poly([(23, 17), (32, 8), (41, 17)], P["wood"] if stage >= 2 else P["wood_dk"])
    if stage >= 2:
        for x in (25, 28, 32, 36, 39):
            c.line(32, 9, x, 16, P["wood_lt"])
    _finial(c, 32, 2)
    _finial(c, 1, 27, True)
    _finial(c, 62, 27)
    if stage == 0:   # holes in the thatch
        c.ellipse(19, 23, 3, 2, P["wood_xd"]); c.ellipse(44, 22, 2.5, 2, P["wood_xd"]); c.ellipse(36, 12, 2, 1.5, P["wood_xd"])
    if stage >= 3:   # lantern by the door
        c.rect(37, 28, 2, 3, P["red"]); c.px(37, 31, P["fire_lt"])
    # ladder or stairs on the right
    if stage >= 2:
        for i in range(6):
            c.rect(56 + i // 2, 40 + i * 4, 5, 2, P["wood"])
            c.rect(56 + i // 2, 41 + i * 4, 5, 1, P["wood_dk"])
    else:
        c.rect(56, 40, 1, 23, P["wood_dk"]); c.rect(60, 40, 1, 23, P["wood_dk"])
        for i, y in enumerate(range(43, 62, 4)):
            if stage == 0 and i == 2:
                continue
            c.rect(56, y, 5, 1, P["wood"])
    return finish(c)


def house_gable():
    """Neighbour's phteah rông daol: a simple steep gabled roof."""
    c = Canvas(64, 62)
    c.rect(8, 55, 48, 6, P["shadow"])
    posts = (10, 26, 40, 52)
    _under_house(c, 1, posts)
    for x in posts:
        c.rect(x, 37, 2, 24, P["wood_dk"])
    c.rect(6, 35, 52, 3, P["wood"])
    for x in range(10, 54):
        c.rect(x, 24, 1, 11, P["wood_lt"] if x % 4 == 0 else P["wood"])
    c.rect(16, 27, 7, 5, P["wood_xd"]); c.rect(41, 27, 7, 5, P["wood_xd"])
    c.rect(29, 26, 7, 9, P["wood_dk"])
    c.poly([(3, 26), (32, 1), (61, 26)], P["palmleaf"])
    _thatch_rows(c, 1, 26, P["palmleaf"], P["palmleaf_dk"], P["sand_lt"])
    c.rect(3, 25, 58, 2, P["palmleaf_dk"])
    _finial(c, 32, 1)
    for i in range(5):
        c.rect(56, 38 + i * 5, 5, 1, P["wood"])
    c.rect(56, 37, 1, 24, P["wood_dk"]); c.rect(60, 37, 1, 24, P["wood_dk"])
    return finish(c)


def house_hipped():
    """Neighbour's phteah pét: a hipped roof, sloping on all four sides."""
    c = Canvas(64, 58)
    c.rect(8, 51, 48, 6, P["shadow"])
    posts = (10, 26, 40, 52)
    _under_house(c, 2, posts)
    for x in posts:
        c.rect(x, 33, 2, 24, P["wood_dk"])
    c.rect(6, 31, 52, 3, P["wood"])
    for x in range(10, 54):
        c.rect(x, 20, 1, 11, P["palmleaf"] if (x + x // 2) % 3 else P["palmleaf_dk"])
    c.rect(15, 23, 7, 5, P["wood_xd"]); c.rect(42, 23, 7, 5, P["wood_xd"])
    c.rect(29, 22, 7, 9, P["wood_dk"])
    c.poly([(2, 22), (18, 3), (46, 3), (62, 22)], P["thatch"])
    _thatch_rows(c, 3, 22, P["thatch"], P["thatch_dk"], P["thatch_lt"])
    c.rect(18, 3, 28, 1, P["thatch_xd"])
    c.rect(2, 21, 60, 2, P["thatch_xd"])
    for i in range(5):
        c.rect(56, 34 + i * 5, 5, 1, P["wood"])
    c.rect(56, 33, 1, 24, P["wood_dk"]); c.rect(60, 33, 1, 24, P["wood_dk"])
    return finish(c)


def ox_cart():
    """Khmer ox cart with tall spoked wheels, parked with sacks of rice."""
    c = Canvas(52, 32)
    c.rect(6, 29, 34, 2, P["shadow"])
    c.line(30, 15, 50, 9, P["wood_dk"]); c.line(30, 16, 50, 10, P["wood"])     # long draught pole
    c.rect(47, 9, 2, 9, P["wood_dk"])                                            # pole rest
    c.rect(6, 12, 28, 5, P["wood"]); c.rect(6, 16, 28, 1, P["wood_dk"])          # cart bed
    for x in range(6, 34, 4):
        c.rect(x, 9, 1, 4, P["wood_dk"])                                         # side rails
    c.rect(6, 9, 28, 1, P["wood_lt"])
    for x, col in ((12, "sand"), (20, "sand_lt"), (27, "sand")):                 # rice sacks
        c.ellipse(x, 9, 4, 3, P[col]); c.rect(x - 1, 6, 2, 1, P["krama_brown"])
    cx, cy, r = 17, 21, 9                                                        # big wheel
    for yy in range(cy - r - 1, cy + r + 2):        # rim: a ring, open inside
        for xx in range(cx - r - 1, cx + r + 2):
            d = math.hypot(xx + 0.5 - cx, yy + 0.5 - cy)
            if r - 1.6 <= d <= r:
                c.px(xx, yy, P["wood_dk"])
    for a in range(8):   # spokes
        ang = a * math.pi / 4
        c.line(cx, cy, cx + int(round(math.cos(ang) * (r - 1))), cy + int(round(math.sin(ang) * (r - 1))), P["wood"])
    c.ellipse(cx, cy, 1.6, 1.6, P["wood_xd"])
    return finish(c)


def pagoda():
    """Village pagoda (vihear): white walls, tiered orange and green tiled roofs with
    naga-like finials at the eaves and a slender spire. Shown respectfully as a landmark."""
    c = Canvas(96, 86)
    c.rect(6, 80, 84, 5, P["shadow"])
    c.rect(8, 72, 80, 9, P["stone"]); c.rect(8, 72, 80, 1, P["stone_lt"])        # raised base
    for i in range(4):                                                             # front steps
        c.rect(40 - i * 2, 74 + i * 2, 16 + i * 4, 2, P["stone_lt"] if i % 2 else P["stone"])
    c.rect(14, 48, 68, 24, P["plaster"])                                           # walls
    for x in (16, 30, 64, 78):                                                     # columns
        c.rect(x, 48, 3, 24, P["plaster_dk"]); c.rect(x, 48, 1, 24, P["white"])
    c.rect(42, 54, 12, 18, P["wood_xd"])                                           # door
    c.rect(41, 53, 14, 1, P["gold"]); c.rect(41, 53, 1, 19, P["gold"]); c.rect(54, 53, 1, 19, P["gold"])
    for wx in (21, 69):
        c.rect(wx, 56, 6, 9, P["wood_xd"]); c.rect(wx, 55, 6, 1, P["gold"])
    tiers = [((3, 50), (16, 38), (80, 38), (93, 50), "tile_orange", "tile_orange_dk"),
             ((13, 40), (24, 28), (72, 28), (83, 40), "tile_green", "tile_green_dk"),
             ((24, 30), (48, 9), (48, 9), (72, 30), "tile_orange", "tile_orange_dk")]
    for a, b, d, e, col, dk in tiers:
        c.poly([a, b, d, e], P[col])
        for y in range(int(b[1]) + 2, int(a[1]), 3):
            for x in range(c.w):
                if c.get(x, y) == P[col]:
                    c.px(x, y, P[dk])
        c.line(a[0], a[1], e[0], e[1], P["gold"])
        _naga_tip(c, a[0], a[1], True)
        _naga_tip(c, e[0], e[1], False)
    c.poly([(38, 28), (48, 16), (58, 28)], P["gold"])                              # gable ornament
    c.poly([(42, 27), (48, 20), (54, 27)], P["gold_dk"])
    c.rect(47, 1, 2, 9, P["gold"]); c.px(47, 0, P["gold_lt"])                       # spire
    return finish(c)


def _naga_tip(c, x, y, left):
    """Upswept gold eave tip (a stylised naga / flame)."""
    d = -1 if left else 1
    for i, (dx, dy) in enumerate([(0, 0), (d, -1), (d, -2), (d * 2, -3)]):
        c.px(x + dx, y + dy, P["gold"] if i < 3 else P["gold_lt"])


def clay_jars():
    """Kampong Chhnang-style earthenware: a big water jar and two small pots."""
    c = Canvas(26, 20)
    for x, r, lid in ((8, 6, True), (17, 4, False), (22, 3, True)):
        c.ellipse(x, 19 - r, r, r, P["clay"])
        c.rect(x - r // 2, 18 - 2 * r, r, 2, P["clay"])
        c.ellipse(x - r / 3, 18 - r, r / 3, r / 2, lighter(P["clay"], 0.25))
        c.rect(x - r // 2, 18 - 2 * r, r, 1, P["clay_dk"])
        if lid:
            c.rect(x - r // 2 - 1, 17 - 2 * r, r + 2, 1, P["wood_dk"])
    return finish(c)


def palm_ladder():
    """Sugar palm with the climber's bamboo pole-ladder tied to the trunk."""
    c = palm()
    for y in range(16, 49):
        c.px(16, y, P["bamboo_dk"] if y % 6 else P["bamboo"])
        if y % 5 == 0:
            c.px(17, y, P["bamboo"])   # foot stubs
    for y in (22, 34, 44):
        c.px(15, y, P["palmleaf_dk"])   # rope ties
    return c


def granary(trap):
    c = Canvas(32, 36)
    c.rect(4, 32, 24, 3, P["shadow"])
    for x in (7, 23):
        c.rect(x, 22, 2, 13, P["wood_dk"])
        c.rect(x - 1, 26, 4, 1, P["stone_lt"])   # rat guards on the posts
    c.rect(4, 12, 24, 11, P["wood"])
    for x in range(5, 27, 3):
        c.rect(x, 12, 1, 11, P["wood_dk"])
    c.rect(4, 21, 24, 2, P["wood_dk"])
    c.poly([(1, 13), (16, 1), (31, 13)], P["thatch"])
    for y in (5, 8, 11):
        for x in range(32):
            if c.get(x, y) == P["thatch"]:
                c.px(x, y, P["thatch_dk"])
    c.rect(1, 12, 30, 2, P["thatch_xd"])
    c.rect(13, 15, 6, 6, P["wood_xd"])
    if trap:
        c.rect(2, 31, 7, 4, P["wood_lt"]); c.rect(2, 31, 7, 1, P["stone_dk"]); c.px(8, 33, P["yellow"])
    return finish(c)


def campfire(f):
    c = Canvas(18, 18)
    for a in range(7):
        x = 9 + int(round(math.cos(a * math.tau / 7) * 6))
        y = 14 + int(round(math.sin(a * math.tau / 7) * 2.5))
        c.ellipse(x, y, 1.6, 1.3, P["stone"])
        c.px(x - 1, y - 1, P["stone_lt"])
    c.line(4, 14, 13, 12, P["wood_dk"]); c.line(5, 12, 14, 14, P["wood"])
    flick = [0, 1, -1][f]
    c.poly([(5, 13), (9 + flick, 3), (13, 13)], P["fire"])
    c.poly([(7, 13), (9 - flick, 6), (11, 13)], P["fire_lt"])
    c.px(9 + flick, 1 + f % 2, P["fire_lt"])
    return finish(c)


def coop():
    c = Canvas(32, 24)
    c.rect(4, 21, 24, 2, P["shadow"])
    c.rect(6, 17, 2, 6, P["wood_dk"]); c.rect(24, 17, 2, 6, P["wood_dk"])
    c.rect(5, 9, 22, 9, P["wood"])
    for x in range(6, 26, 3):
        c.rect(x, 9, 1, 9, P["wood_dk"])
    c.rect(13, 12, 6, 6, P["wood_xd"])
    c.poly([(2, 10), (16, 1), (30, 10)], P["thatch"])
    c.rect(2, 9, 28, 2, P["thatch_xd"])
    c.line(19, 18, 27, 22, P["wood_lt"])   # ramp
    for x in (8, 11, 22):
        c.px(x, 22, P["thatch_lt"])         # straw
    return finish(c)


def chicken(hen, f):
    c = Canvas(10, 10)
    body, dk = (P["hen"], P["hen_dk"]) if hen else (P["rooster"], P["rooster_dk"])
    y = 1 if f else 0
    c.ellipse(4.5, 6 + y, 3.5, 2.5, body)
    c.rect(1, 6 + y, 3, 2, dk)
    c.rect(6, 2 + y, 2, 4, body)
    c.px(6, 1 + y, P["comb"]); c.px(7, 1 + y, P["comb"])
    c.px(8, 3 + y, P["beak"]); c.px(7, 3 + y, P["eye"])
    if not hen:
        c.px(0, 4 + y, P["leaf_dk"]); c.px(1, 3 + y, P["leaf_dk"])
    c.px(4, 9, P["beak"]); c.px(6, 9, P["beak"])
    return finish(c, ink=True)


def water_jar(full):
    c = Canvas(16, 16)
    c.ellipse(8, 9.5, 6, 5.5, P["clay"])
    c.rect(4, 3, 8, 3, P["clay"])
    c.rect(4, 3, 8, 1, P["clay_dk"])
    c.ellipse(6, 8, 2, 3, lighter(P["clay"], 0.25))
    c.rect(10, 6, 2, 8, P["clay_dk"])
    if full:
        c.rect(5, 3, 6, 1, P["w3"])
    return finish(c)


def stall():
    c = Canvas(50, 40)
    c.rect(4, 37, 42, 2, P["shadow"])
    for x in (4, 44):
        c.rect(x, 8, 2, 31, P["wood_dk"])
    for i in range(7):   # striped awning
        c.rect(2 + i * 7, 3, 7, 7, P["krama"] if i % 2 == 0 else P["krama_lt"])
        c.rect(2 + i * 7, 10, 7, 1, darker(P["krama"] if i % 2 == 0 else P["krama_lt"], 0.2))
    for i in range(7):
        c.ellipse(5.5 + i * 7, 11, 3.5, 1.5, P["krama"] if i % 2 == 0 else P["krama_lt"])
    c.rect(3, 24, 44, 4, P["wood"])
    c.rect(3, 27, 44, 1, P["wood_dk"])
    c.rect(5, 28, 2, 10, P["wood_dk"]); c.rect(43, 28, 2, 10, P["wood_dk"])
    goods = [("rice_gold", "thatch_dk"), ("leaf_lt", "thatch_dk"), ("orange", "thatch_dk"), ("white", "thatch_dk"), ("yellow", "thatch_dk")]
    for i, (g, b) in enumerate(goods):   # baskets of produce
        x = 8 + i * 8
        c.rect(x - 3, 21, 7, 3, P[b])
        c.ellipse(x + 0.5, 20.5, 3, 2, P[g])
        c.px(x - 1, 19, lighter(P[g], 0.35))
    return finish(c)


def field_hut():
    c = Canvas(34, 34)
    c.rect(4, 31, 26, 2, P["shadow"])
    for x in (6, 26):
        c.rect(x, 15, 2, 18, P["wood_dk"])
    c.rect(4, 22, 26, 3, P["wood"])
    c.rect(4, 24, 26, 1, P["wood_dk"])
    c.line(8, 25, 6, 32, P["wood"]); c.line(10, 25, 8, 32, P["wood"])   # ladder
    c.poly([(1, 16), (17, 2), (33, 16)], P["thatch"])
    for y in (6, 9, 12, 15):
        for x in range(34):
            if c.get(x, y) == P["thatch"] and x % 4:
                c.px(x, y, P["thatch_dk"])
    c.rect(1, 15, 32, 2, P["thatch_xd"])
    return finish(c)


def fence(worn):
    c = Canvas(48, 16)
    for x in range(1, 47, 4):
        top = 2 + (x * 3) % 3
        if worn and x in (13, 29):
            continue
        c.rect(x, top, 2, 14 - top, P["bamboo"] if not worn else P["palmleaf"])
        c.px(x, top, P["bamboo_lt"])
        c.px(x + 1, top + 5, P["bamboo_dk"])
    for y in (6, 11):
        c.rect(0, y, 48 if not worn else 30, 1, P["bamboo_dk"])
    return finish(c)


def scarecrow():
    c = Canvas(20, 30)
    c.rect(9, 10, 2, 19, P["wood_dk"])
    c.rect(2, 13, 16, 2, P["wood"])
    c.rect(5, 12, 10, 8, P["purple"])
    c.rect(5, 19, 10, 1, darker(P["purple"], 0.25))
    c.px(3, 15, P["palmleaf"]); c.px(16, 15, P["palmleaf"]); c.px(2, 15, P["palmleaf"]); c.px(17, 15, P["palmleaf"])
    c.ellipse(10, 8, 3.5, 3, P["sand"])
    c.px(9, 8, P["eye"]); c.px(11, 8, P["eye"])
    c.poly([(3, 7), (10, 1), (17, 7)], P["thatch"])    # conical straw hat
    c.rect(4, 6, 12, 1, P["thatch_dk"])
    return finish(c)


def village_tree():
    c = Canvas(64, 60)
    c.rect(26, 56, 16, 3, P["shadow"])
    c.rect(28, 30, 7, 29, P["trunk"])
    c.rect(33, 30, 2, 29, P["trunk_dk"])
    c.line(27, 58, 23, 59, P["trunk"]); c.line(35, 58, 39, 59, P["trunk_dk"])
    c.ellipse(31, 22, 25, 18, P["leaf_dk"])
    c.ellipse(29, 19, 22, 15, P["leaf"])
    c.ellipse(20, 12, 10, 6, P["leaf_lt"])
    c.ellipse(40, 16, 7, 4, P["leaf_lt"])
    for x, y in ((14, 10), (18, 8), (24, 9), (38, 13), (12, 16)):
        c.px(x, y, P["leaf_xl"])
    # the mekhum's table and ledger
    c.rect(44, 49, 18, 3, P["wood"])
    c.rect(44, 51, 18, 1, P["wood_dk"])
    c.rect(45, 52, 2, 7, P["wood_dk"]); c.rect(59, 52, 2, 7, P["wood_dk"])
    c.rect(49, 47, 7, 2, P["white"]); c.px(52, 47, P["wood_dk"])
    return finish(c)


def ruins_stone():
    c = Canvas(16, 16)
    c.rect(1, 4, 14, 11, P["laterite"])
    c.rect(1, 4, 14, 1, lighter(P["laterite"], 0.2))
    c.rect(1, 9, 14, 1, P["laterite_dk"])
    c.rect(7, 5, 1, 4, P["laterite_dk"])
    c.rect(3, 10, 1, 5, P["laterite_dk"])
    c.rect(2, 3, 4, 1, P["moss"])
    return finish(c)


# --- animals --------------------------------------------------------------------------

def boar(f):
    c = Canvas(24, 16)
    y = 1 if f else 0
    c.ellipse(11, 9, 8, 4.5, P["black_pig"])
    c.ellipse(10, 7.5, 6, 2.5, P["pig_lt"])
    for x in range(5, 16, 2):
        c.px(x, 4, P["pig_dk"])   # bristly back
    c.rect(17, 6, 5, 5, P["black_pig"])
    c.rect(21, 8, 2, 2, P["pig_lt"])     # snout
    c.px(20, 10, P["white"]); c.px(20, 11, P["white"])   # tusk
    c.px(19, 7, P["eye"])
    c.px(17, 5, P["pig_dk"]); c.px(18, 4, P["pig_dk"])   # ear
    c.rect(5, 12 + y, 2, 3 - y, P["pig_dk"]); c.rect(15, 12 + (1 - y), 2, 3 - (1 - y), P["pig_dk"])
    c.rect(8, 12 + (1 - y), 2, 3 - (1 - y), P["black_pig"]); c.rect(12, 12 + y, 2, 3 - y, P["black_pig"])
    c.px(2, 7, P["pig_dk"]); c.px(3, 8, P["pig_dk"])   # tail
    return finish(c, ink=True)


def bird(f):
    c = Canvas(10, 8)
    c.ellipse(5, 5, 3, 2, P["feather"])
    c.px(7, 3, P["feather"]); c.px(8, 3, P["feather"]); c.px(8, 4, P["beak"]); c.px(7, 3, P["eye"])
    if f:
        c.line(2, 2, 5, 4, P["feather_dk"])
    else:
        c.line(2, 6, 5, 5, P["feather_dk"])
    c.px(5, 6, P["cream"])
    return finish(c, ink=True)


DOG_COATS = {   # Khmer village dogs: tan, black, and white with brown patches
    "tan": ("dog", "dog_dk", "cream"),
    "black": ("hair_hl", "hair", "grey"),
    "spotted": ("cream", "dog_dk", "dog"),
}


def dog(f, coat="tan", pose="stand"):
    """Village dog facing right. Frames: 0/1 walk (tail wag), pose 'sit' for idle, 'bark' with open mouth."""
    body, dark, belly = (P[k] for k in DOG_COATS[coat])
    c = Canvas(18, 14)
    if pose == "sit":
        c.ellipse(7, 9, 4, 4, body)
        c.rect(11, 3, 4, 5, body)
        c.rect(9, 10, 2, 3, dark); c.rect(4, 11, 4, 2, dark)
    else:
        c.ellipse(8, 8, 5.5, 3, body)
        c.rect(12, 3, 4, 5, body)
        lift = 1 if f else 0
        c.rect(4, 10 + lift, 2, 3 - lift, dark); c.rect(10, 11 - lift, 2, 2 + lift, dark)
        c.rect(6, 7, 6, 1, belly)
    hx = 11 if pose == "sit" else 12
    c.px(hx + 3, 5, P["eye"]); c.px(hx + 4, 4, P["eye"])
    c.px(hx, 2, dark); c.px(hx + 1, 2, dark)             # ear
    if pose == "bark":
        c.px(hx + 4, 7, P["red"]); c.px(hx + 4, 6, P["white"])
    if coat == "spotted":
        c.px(6, 7, dark); c.px(7, 8, dark); c.px(10, 7, dark)
    tail = (1, 4) if f else (1, 7)
    c.line(3, 7, tail[0], tail[1], body)
    return finish(c, ink=True)


# --- crops (16x24, 4 growth stages) ----------------------------------------------------

def crop(kind, stage):
    c = Canvas(16, 24)
    b = 22   # base row
    if stage == 0:
        for x, y in ((4, b - 1), (8, b - 3), (11, b), (6, b - 5)):
            c.px(x, y, P["soil_lt"] if kind != "rice" else P["leaf_lt"])
        return c
    if kind == "rice":
        clumps = [(3, b - 5), (8, b - 2), (12, b - 6), (6, b - 9)] if stage >= 2 else [(4, b - 3), (10, b - 1), (8, b - 6)]
        h = {1: 3, 2: 7, 3: 9}[stage]
        for x, y in clumps:
            for dx in (-1, 0, 1):
                c.line(x + dx, y, x + dx * 2, y - h, P["leaf"] if dx else P["leaf_lt"])
            if stage == 3:   # heavy golden panicles bending over
                for dx in (-1, 1):
                    tip = x + dx * 2
                    c.px(tip, y - h, P["rice_gold"])
                    c.px(tip + dx, y - h + 1, P["rice_gold"])
                    c.px(tip + dx, y - h + 2, P["rice_gold_dk"])
                    c.px(tip + dx * 2, y - h + 3, P["rice_gold_dk"])
                c.px(x, y - h - 1, P["rice_gold"])
    elif kind == "corn":
        h = {1: 4, 2: 11, 3: 19}[stage]
        c.rect(7, b - h, 2, h + 1, P["leaf_dk"] if stage > 1 else P["leaf"])
        for i in range(1, stage * 2 + 1):
            y = b - i * h // (stage * 2 + 1)
            side = 1 if i % 2 else -1
            c.line(8, y, 8 + side * 5, y - 3, P["leaf"])
            c.px(8 + side * 5, y - 3, P["leaf_lt"])
        if stage == 3:
            c.rect(9, b - 11, 2, 5, P["corn"]); c.px(9, b - 11, lighter(P["corn"], 0.4)); c.px(10, b - 7, P["corn_dk"])
            c.px(7, b - h - 1, P["thatch_lt"]); c.px(9, b - h - 1, P["thatch_lt"]); c.px(8, b - h - 2, P["thatch_lt"])
    elif kind == "cucumber":   # a vine climbing a little bamboo A-frame
        if stage >= 2:
            c.line(4, b, 8, b - 15, P["bamboo_dk"]); c.line(12, b, 8, b - 15, P["bamboo_dk"])
            c.line(5, b - 8, 11, b - 8, P["bamboo"])
        n = {1: 2, 2: 5, 3: 7}[stage]
        for i in range(n):
            x, y = (6, 9, 7, 10, 5, 11, 8)[i], b - 2 - i * 2
            c.ellipse(x, y, 2, 1.5, P["leaf"] if i % 2 else P["leaf_lt"])
        if stage == 3:
            for x, y in ((6, b - 6), (10, b - 9)):
                c.rect(x, y, 2, 4, P["leaf_dk"]); c.px(x, y, P["leaf_xl"])
    elif kind == "chili":   # a small bushy plant; red pods when ripe
        r = {1: 2, 2: 4, 3: 5}[stage]
        c.line(8, b, 8, b - r - 1, P["leaf_dk"])
        c.ellipse(8, b - r - 1, r, r * 0.8, P["leaf_dk"])
        c.ellipse(7.5, b - r - 2, r - 1, r * 0.6, P["leaf"])
        if stage == 3:
            for x, y in ((5, b - 5), (10, b - 4), (7, b - 8), (11, b - 7), (8, b - 3)):
                c.rect(x, y, 1, 2, P["red"])
    elif kind == "pumpkin":   # a sprawling vine with big leaves; the pumpkin sits on the ground
        n = {1: 1, 2: 3, 3: 4}[stage]
        for i, (x, y) in enumerate(((8, b - 2), (4, b - 3), (12, b - 4), (6, b - 7))[:n]):
            c.ellipse(x, y, 3, 2.2, P["leaf"] if i % 2 else P["leaf_lt"])
            c.px(x, y, P["leaf_dk"])
        if stage >= 2:
            c.line(2, b, 14, b - 2, P["leaf_dk"])
        if stage == 3:
            c.ellipse(10, b - 2, 4, 3, P["orange"]); c.line(10, b - 5, 10, b, P["clay"])
            c.px(8, b - 3, lighter(P["orange"], 0.35)); c.px(10, b - 6, P["leaf_dk"])
    else:   # water spinach
        if stage == 1:
            c.ellipse(6, b - 2, 2, 1.2, P["leaf"]); c.ellipse(10, b - 3, 2, 1.2, P["leaf_lt"])
            c.line(8, b, 8, b - 3, P["leaf_dk"])
        else:
            r = 4 if stage == 2 else 6
            c.ellipse(8, b - r, r + 1, r * 0.8, P["leaf_dk"])
            c.ellipse(7.5, b - r - 1, r, r * 0.65, P["leaf"] if stage == 2 else P["leaf_lt"])
            for x, y in ((5, b - r - 2), (10, b - r), (8, b - r - 3)):
                c.px(x, y, P["leaf_xl"])
            if stage == 3:
                c.px(4, b - r, P["leaf_xl"]); c.px(12, b - r - 2, P["leaf_xl"])
    return finish(c)


def shadow():
    c = Canvas(14, 5)
    c.ellipse(7, 2.5, 7, 2.5, P["shadow"])
    return c


def buffalo(f):
    """Water buffalo (krabei): heavy grey body, wide curved horns. Faces right."""
    c = Canvas(36, 24)
    y = 1 if f else 0
    c.ellipse(15, 13, 11, 6, P["buffalo"])
    c.ellipse(14, 11, 8, 3, P["buffalo_lt"])
    c.rect(24, 8, 7, 7, P["buffalo"])                  # head
    c.rect(29, 11, 3, 3, P["buffalo_lt"])              # muzzle
    c.px(27, 10, P["eye"])
    c.line(23, 7, 19, 4, P["horn"]); c.line(19, 4, 18, 6, P["horn"])   # swept-back horns
    c.line(26, 7, 30, 3, P["horn"]); c.line(30, 3, 32, 5, P["horn"])
    for x, lift in ((7, y), (12, 1 - y), (19, y), (23, 1 - y)):
        c.rect(x, 17 + lift, 3, 5 - lift, P["buffalo_dk"])
    c.line(4, 11, 2, 16, P["buffalo_dk"])                # tail
    c.px(2, 17, P["hair"])
    return finish(c, ink=True)


def elephant(f):
    c = Canvas(52, 40)
    y = 1 if f else 0
    c.ellipse(22, 20, 17, 12, P["elephant"])
    c.ellipse(20, 16, 12, 6, P["elephant_lt"])
    c.ellipse(38, 16, 8, 9, P["elephant"])             # head
    c.ellipse(34, 16, 5, 7, P["elephant_dk"])          # ear
    c.rect(43, 18, 3, 14, P["elephant"])               # trunk
    c.rect(43, 31, 4, 2, P["elephant_dk"])
    c.px(41, 14, P["eye"])
    c.line(41, 22, 45, 25, P["horn"])                  # tusk
    for x, lift in ((9, y), (16, 1 - y), (27, y), (33, 1 - y)):
        c.rect(x, 29 + lift, 5, 9 - lift, P["elephant_dk"])
    return finish(c, ink=True)


def fish_trap(caught):
    """Bamboo drum trap (lop): a woven cylinder lying in shallow water, with a float."""
    c = Canvas(16, 16)
    c.rect(1, 6, 13, 7, P["bamboo"])
    for x in range(2, 14, 2):
        c.rect(x, 6, 1, 7, P["bamboo_dk"])
    for y in (7, 10):
        c.rect(1, y, 13, 1, P["bamboo_lt"])
    c.ellipse(1.5, 9.5, 1.5, 3.5, P["wood_dk"])      # funnel mouth
    c.ellipse(13.5, 9.5, 1.5, 3.5, P["bamboo_dk"])
    c.rect(0, 11, 16, 4, P["w2"])                     # water covers the lower half
    c.rect(0, 11, 16, 1, P["w3"])
    c.px(14, 3, P["red"]); c.px(14, 2, P["white"]); c.line(14, 4, 13, 6, P["wood_dk"])   # float
    if caught:
        c.px(6, 8, P["fish_lt"]); c.px(7, 8, P["fish"]); c.px(8, 9, P["fish_lt"])
    return finish(c)


def flags():
    """String of festival flags for Khmer New Year."""
    c = Canvas(64, 16)
    c.line(0, 2, 63, 2, P["wood_dk"])
    cols = ["red", "yellow", "white", "leaf", "orange", "purple"]
    for i, x in enumerate(range(2, 62, 6)):
        col = P[cols[i % len(cols)]]
        c.poly([(x, 3), (x + 5, 3), (x + 2.5, 9)], col)
    return c


def bamboo_fence_h():
    """16px horizontal bamboo fence segment (tileable): posts, two rails, a few leaves."""
    c = Canvas(16, 16)
    for x in (1, 9):
        c.rect(x, 4, 2, 11, P["bamboo"]); c.px(x, 4, P["bamboo_lt"]); c.px(x + 1, 9, P["bamboo_dk"])
    for y in (7, 11):
        c.rect(0, y, 16, 1, P["bamboo_dk"]); c.rect(0, y - 1, 16, 1, P["bamboo"])
    c.px(5, 6, P["leaf"]); c.px(13, 10, P["leaf"])
    return finish(c)


def bamboo_fence_v():
    """16px vertical bamboo fence segment seen from above-side (tileable top to bottom)."""
    c = Canvas(16, 16)
    c.rect(7, 0, 2, 16, P["bamboo"]); c.rect(8, 0, 1, 16, P["bamboo_dk"])
    for y in (3, 11):
        c.rect(6, y, 4, 2, P["bamboo_lt"])
    return finish(c)


def banana():
    """Banana plant: soft green stem, broad leaves arching out, a hanging bunch."""
    c = Canvas(30, 34)
    c.rect(14, 15, 3, 19, P["leaf_dk"]); c.rect(14, 15, 1, 19, P["leaf"])
    tips = [(2, 9), (28, 8), (6, 1), (24, 0), (3, 17), (28, 16), (15, 0)]
    for i, (tx, ty) in enumerate(tips):
        bx, by = 15, 15
        mx, my = (bx + tx) / 2, (by + ty) / 2 - 2
        dx, dy = tx - bx, ty - by
        ln = max(1.0, math.hypot(dx, dy))
        px_, py_ = -dy / ln * 3.5, dx / ln * 3.5
        col = P["leaf_lt"] if ty < 6 else (P["leaf"] if i % 2 == 0 else P["leaf_xl"])
        c.poly([(bx, by), (mx + px_, my + py_), (tx, ty), (mx - px_, my - py_)], col)
        c.line(bx, by, int(tx), int(ty), P["leaf_dk"])
    c.ellipse(19, 22, 2.5, 3, P["leaf_dk"])
    for x, y in ((18, 21), (20, 22), (19, 24)):
        c.px(x, y, P["yellow"])
    c.px(19, 26, P["wood_xd"]); c.px(19, 27, P["clay_dk"])    # flower bud
    return finish(c)


def mango_tree():
    """Mango tree: dense dark crown with hanging fruit, thick trunk."""
    c = Canvas(34, 40)
    c.rect(15, 24, 5, 15, P["trunk"]); c.rect(19, 24, 1, 15, P["trunk_dk"])
    c.line(15, 27, 11, 23, P["trunk"]); c.line(19, 26, 24, 22, P["trunk_dk"])
    c.ellipse(17, 16, 15, 12, P["canopy_dk"])
    c.ellipse(15, 13, 12, 9, P["canopy"])
    c.ellipse(11, 9, 6, 4, P["canopy_lt"])
    for x, y in ((8, 18), (14, 21), (22, 19), (26, 13), (18, 10)):
        c.px(x, y, P["orange"]); c.px(x, y + 1, P["yellow"])
    return finish(c)


def flowers(kind):
    """Small flower clump for borders and yards."""
    c = Canvas(16, 10)
    cols = {0: ("pink", "white"), 1: ("yellow", "orange"), 2: ("purple", "white")}[kind]
    for i, (x, y) in enumerate(((3, 6), (7, 4), (11, 6), (5, 8), (10, 8))):
        c.line(x, y + 1, x, 9, P["leaf_dk"])
        c.px(x - 1, y, P[cols[0]]); c.px(x + 1, y, P[cols[0]]); c.px(x, y - 1, P[cols[0]]); c.px(x, y + 1, P[cols[0]])
        c.px(x, y, P[cols[1]])
    return finish(c)


def haystack():
    """Rice-straw stack (a common sight after harvest), built around a pole."""
    c = Canvas(26, 32)
    c.rect(12, 0, 2, 6, P["wood_dk"])
    c.poly([(2, 30), (6, 12), (13, 4), (20, 12), (24, 30)], P["thatch"])
    for y in range(8, 30, 3):
        for x in range(26):
            if c.get(x, y) == P["thatch"] and (x + y) % 4:
                c.px(x, y, P["thatch_dk"])
    c.ellipse(9, 14, 3, 5, P["thatch_lt"])
    c.rect(2, 29, 22, 2, P["thatch_xd"])
    return finish(c)


def signpost():
    c = Canvas(20, 26)
    c.rect(9, 8, 2, 18, P["wood_dk"])
    c.rect(2, 4, 16, 7, P["wood"]); c.rect(2, 4, 16, 1, P["wood_lt"])
    for x in range(4, 16, 3):   # carved Khmer-like letter strokes
        c.px(x, 6, P["wood_xd"]); c.px(x + 1, 7, P["wood_xd"]); c.px(x, 8, P["wood_xd"])
    return finish(c)


def sala():
    """Open rest pavilion (sala) with a small tiled roof, by the village tree."""
    c = Canvas(48, 40)
    c.rect(4, 36, 40, 3, P["shadow"])
    c.rect(4, 28, 40, 4, P["wood"]); c.rect(4, 31, 40, 1, P["wood_dk"])   # raised floor / bench
    for x in (5, 41):
        c.rect(x, 14, 2, 24, P["wood_dk"])
    c.rect(5, 32, 2, 6, P["wood_dk"]); c.rect(41, 32, 2, 6, P["wood_dk"])
    c.poly([(1, 16), (10, 6), (38, 6), (47, 16)], P["tile_orange"])
    for y in (8, 11, 14):
        for x in range(48):
            if c.get(x, y) == P["tile_orange"]:
                c.px(x, y, P["tile_orange_dk"])
    c.rect(1, 15, 46, 2, P["gold_dk"])
    _naga_tip(c, 1, 16, True); _naga_tip(c, 46, 16, False)
    return finish(c)


def well():
    c = Canvas(24, 30)
    c.ellipse(12, 24, 9, 5, P["stone_dk"]); c.ellipse(12, 22, 9, 4, P["stone"])
    c.ellipse(12, 22, 6, 2.5, P["w4"])
    for x in (3, 19):
        c.rect(x, 4, 2, 18, P["wood_dk"])
    c.rect(3, 4, 18, 2, P["wood"])
    c.line(12, 6, 12, 14, P["thatch_dk"]); c.rect(10, 14, 5, 4, P["wood"])   # rope and bucket
    return finish(c)


def fish_stall():
    """Fish seller's low table with baskets of river fish and a shade cloth."""
    c = Canvas(40, 32)
    c.rect(4, 29, 32, 2, P["shadow"])
    for x in (4, 34):
        c.rect(x, 6, 2, 25, P["wood_dk"])
    c.rect(2, 2, 36, 5, P["krama_blue"]); c.rect(2, 6, 36, 1, darker(P["krama_blue"], 0.3))
    for x in range(4, 38, 4):
        c.px(x, 4, P["krama_lt"])
    c.rect(3, 20, 34, 4, P["wood"]); c.rect(3, 23, 34, 1, P["wood_dk"])
    for x in (9, 20, 31):   # flat baskets of fish
        c.ellipse(x, 19, 5, 2.5, P["thatch_dk"])
        for k in range(3):
            c.rect(x - 3 + k * 2, 18, 2, 1, P["fish"]); c.px(x - 3 + k * 2, 17, P["fish_lt"])
    return finish(c)


def pottery_mat():
    """A woven mat with Kampong Chhnang pots for sale."""
    c = Canvas(40, 22)
    c.rect(2, 12, 36, 9, P["palmleaf"])
    for x in range(2, 38, 3):
        c.rect(x, 12, 1, 9, P["palmleaf_dk"])
    for x, r in ((9, 5), (19, 4), (28, 5), (35, 3)):
        c.ellipse(x, 16 - r, r, r, P["clay"])
        c.ellipse(x - r / 3, 15 - r, r / 3, r / 2, lighter(P["clay"], 0.25))
        c.rect(x - r // 2, 15 - 2 * r, r, 1, P["clay_dk"])
    return finish(c)


def boat():
    """Wooden river boat (touk) with a woven cover."""
    c = Canvas(40, 18)
    c.poly([(1, 8), (6, 14), (34, 14), (39, 8), (34, 11), (6, 11)], P["wood"])
    c.rect(6, 13, 28, 1, P["wood_dk"])
    c.poly([(14, 10), (16, 4), (26, 4), (28, 10)], P["palmleaf"])
    for x in range(16, 27, 2):
        c.px(x, 6, P["palmleaf_dk"])
    c.rect(0, 15, 40, 2, P["w3"])
    return finish(c)


def house_tiled():
    """A better-off family's hipped house with a fired-tile roof and plank walls."""
    c = Canvas(64, 58)
    c.rect(8, 51, 48, 6, P["shadow"])
    _under_house(c, 2, (10, 26, 40, 52))
    for x in (10, 26, 40, 52):
        c.rect(x, 33, 2, 24, P["wood_dk"])
    c.rect(6, 31, 52, 3, P["wood"])
    for x in range(10, 54):
        c.rect(x, 20, 1, 11, P["wood_lt"] if x % 4 == 0 else P["wood"])
    for wx in (15, 42):
        c.rect(wx, 23, 7, 5, P["wood_xd"]); c.rect(wx, 22, 7, 1, P["gold_dk"])
    c.rect(29, 22, 7, 9, P["wood_dk"])
    c.poly([(2, 22), (18, 3), (46, 3), (62, 22)], P["tile_orange"])
    for y in range(5, 22, 3):
        for x in range(64):
            if c.get(x, y) == P["tile_orange"]:
                c.px(x, y, P["tile_orange_dk"])
    c.rect(18, 3, 28, 1, P["gold_dk"]); c.rect(2, 21, 60, 2, P["tile_orange_dk"])
    _finial(c, 18, 3, True); _finial(c, 46, 3)
    for i in range(5):
        c.rect(56 + i // 2, 34 + i * 4, 5, 2, P["wood"])
    return finish(c)


def house_hut():
    """A poorer family's small hut on low stilts with palm-leaf walls."""
    c = Canvas(48, 44)
    c.rect(6, 39, 36, 4, P["shadow"])
    for x in (8, 22, 38):
        c.rect(x, 28, 2, 15, P["wood_dk"])
    c.rect(6, 26, 36, 3, P["wood"])
    for x in range(9, 40):
        c.rect(x, 15, 1, 11, P["palmleaf"] if (x + x // 2) % 3 else P["palmleaf_dk"])
    c.rect(20, 17, 7, 9, P["wood_dk"])
    c.poly([(2, 17), (24, 1), (46, 17)], P["palmleaf"])
    _thatch_rows(c, 1, 17, P["palmleaf"], P["palmleaf_dk"], P["sand_lt"])
    c.rect(2, 16, 44, 2, P["palmleaf_dk"])
    c.ellipse(36, 41, 3, 2.5, P["clay"])
    return finish(c)


def laundry():
    """Washing line between two posts: a blue krama and a sampot drying."""
    c = Canvas(36, 24)
    for x in (2, 32):
        c.rect(x, 4, 2, 20, P["wood_dk"])
    c.line(3, 5, 33, 5, P["wood_xd"])
    c.rect(7, 6, 9, 11, P["krama_blue"])
    for x in range(7, 16, 2):
        c.line(x, 6, x, 16, P["krama_lt"])
    for y in (8, 12):
        c.rect(7, y, 9, 1, P["krama_lt"])
    c.rect(19, 6, 9, 13, P["purple"])
    for y in range(7, 19, 3):
        for x in range(19 + (y % 2), 28, 3):
            c.px(x, y, darker(P["purple"], 0.25))
    return finish(c)


def _bud_tower(c, cx, base, height, width):
    """An Angkorian 'lotus-bud' tower (prasat): stacked tiers that swell, then taper to a point."""
    for i in range(height):
        t = i / height
        w = width * (1 - t ** 1.7) * (1 + 0.18 * math.sin(math.pi * t * 0.9))
        y = base - i
        x0, x1 = int(round(cx - w / 2)), int(round(cx + w / 2))
        col = P["sandstone"]
        if i % 4 == 0:
            col = P["sandstone_dk"]            # ring of each tier
        c.rect(x0, y, max(1, x1 - x0), 1, col)
        c.px(x0, y, P["sandstone_lt"])         # sunlit left edge
        if x1 - x0 > 3:
            c.px(x1 - 1, y, P["sandstone_xd"])
    c.px(cx, base - height, P["sandstone_dk"]); c.px(cx, base - height - 1, P["sandstone_dk"])


def temple():
    """An Angkor-style temple ruin (fictional, inspired by Angkor Wat): stepped terraces,
    a colonnaded gallery and five lotus-bud towers in a quincunx; weathered, mossy."""
    c = Canvas(160, 136)
    rnd = random.Random(12)
    # three stepped terraces
    for k, (w, y0, h) in enumerate(((156, 112, 22), (132, 96, 17), (108, 82, 15))):
        x0 = 80 - w // 2
        c.rect(x0, y0, w, h, P["laterite"] if k == 0 else P["sandstone_dk"])
        c.rect(x0, y0, w, 2, P["sandstone_lt"] if k else P["laterite"])
        for x in range(x0, x0 + w, 6):              # block joints
            c.rect(x, y0 + 3, 1, h - 3, P["laterite_dk"] if k == 0 else P["sandstone_xd"])
    # colonnaded gallery on the first terrace
    c.rect(14, 98, 132, 14, P["sandstone"])
    for x in range(18, 142, 7):
        c.rect(x, 101, 3, 11, P["sandstone_xd"])     # dark openings between columns
    c.rect(12, 95, 136, 3, P["sandstone_dk"])         # gallery roof
    # central stairways
    for i in range(10):
        c.rect(70 + i // 3, 134 - i * 5, 20 - (i // 3) * 2, 3, P["sandstone_lt"] if i % 2 else P["sandstone"])
    # five towers: two outer (behind), two inner, the tall central one
    _bud_tower(c, 30, 86, 30, 16)
    _bud_tower(c, 130, 86, 30, 16)
    _bud_tower(c, 52, 82, 42, 20)
    _bud_tower(c, 108, 82, 42, 20)
    _bud_tower(c, 80, 82, 72, 28)
    for x in (52, 80, 108):                           # dark doorways at the tower bases
        c.rect(x - 2, 76, 5, 6, P["sandstone_xd"])
    # weathering: moss and lichen, fallen blocks, roots
    for _ in range(70):
        x, y = rnd.randrange(8, 152), rnd.randrange(40, 132)
        if c.get(x, y) is not None:
            c.px(x, y, P["moss"] if rnd.random() < 0.6 else P["sandstone_xd"])
    for k in range(5):   # strangler-fig roots over the left corner
        x = 6 + k * 4
        c.line(x, 98, x + rnd.randrange(-3, 4), 134, P["trunk"])
        c.line(x + 1, 98, x + 2, 120, P["trunk_dk"])
    c.ellipse(14, 92, 12, 9, P["canopy_dk"]); c.ellipse(12, 89, 9, 6, P["canopy"])
    return finish(c)


def naga_head():
    """Naga balustrade end: a seven-headed serpent fan in sandstone, guarding a causeway."""
    c = Canvas(26, 30)
    c.rect(4, 24, 18, 6, P["sandstone_dk"])                       # body / base
    for i in range(7):                                             # fan of hooded heads
        a = math.pi * (1.1 + i * 0.13)
        hx = 13 + int(round(math.cos(a) * 9))
        hy = 16 + int(round(math.sin(a) * 9))
        c.line(13, 22, hx, hy, P["sandstone"])
        c.ellipse(hx, hy, 2, 2, P["sandstone_lt"] if i == 3 else P["sandstone"])
        c.px(hx, hy, P["sandstone_xd"])
    c.ellipse(13, 18, 5, 5, P["sandstone"])
    c.px(12, 18, P["sandstone_xd"]); c.px(15, 18, P["sandstone_xd"])
    rnd = random.Random(4)
    for _ in range(6):
        c.px(rnd.randrange(5, 21), rnd.randrange(10, 28), P["moss"])
    return finish(c)


def root_tree():
    """A silk-cotton (spung) tree whose roots spill over old stones."""
    c = Canvas(48, 56)
    c.rect(4, 44, 40, 10, P["sandstone_dk"]); c.rect(4, 44, 40, 2, P["sandstone"])
    for x in range(4, 44, 8):
        c.rect(x, 46, 1, 8, P["sandstone_xd"])
    for k, (x0, x1) in enumerate(((22, 4), (24, 12), (26, 36), (25, 44), (23, 30))):
        c.line(x0, 28, x1, 53, P["trunk"]); c.line(x0 + 1, 28, x1 + 1, 53, P["trunk_dk"])
    c.rect(20, 14, 8, 18, P["trunk"]); c.rect(26, 14, 2, 18, P["trunk_dk"])
    c.ellipse(24, 10, 20, 10, P["canopy_dk"]); c.ellipse(22, 8, 16, 7, P["canopy"])
    c.ellipse(16, 5, 7, 3, P["canopy_lt"])
    return finish(c)


def spirit_house():
    """A neak ta spirit shrine: a little house on a post, with incense and offerings."""
    c = Canvas(16, 30)
    c.rect(7, 14, 2, 16, P["wood_dk"])
    c.rect(2, 12, 12, 3, P["wood"])
    c.rect(3, 6, 10, 7, P["plaster"]); c.rect(6, 8, 4, 5, P["wood_xd"])
    c.poly([(1, 7), (8, 1), (15, 7)], P["tile_orange"])
    c.px(8, 0, P["gold"])
    c.px(4, 11, P["yellow"]); c.px(11, 11, P["pink"])          # flowers / fruit offerings
    c.px(6, 10, P["red"]); c.px(6, 9, P["white"])              # incense
    return finish(c)


def sugar_stove():
    """Palm-sugar boiling: a big wok on a clay stove, sap bubbling."""
    c = Canvas(30, 20)
    c.rect(4, 10, 22, 9, P["clay"]); c.rect(4, 10, 22, 2, P["clay_dk"])
    c.rect(11, 14, 8, 5, P["wood_xd"]); c.px(14, 16, P["fire"]); c.px(15, 15, P["fire_lt"])
    c.ellipse(15, 9, 12, 3, P["stone_dk"]); c.ellipse(15, 8.5, 10, 2, P["thatch_xd"])
    c.px(12, 8, P["thatch_lt"]); c.px(17, 8, P["thatch_lt"])
    c.rect(27, 4, 2, 15, P["bamboo"])                            # bamboo sap tubes
    c.rect(24, 6, 2, 13, P["bamboo_dk"])
    return finish(c)


def net_rack():
    """Fishing nets drying on bamboo poles by the river."""
    c = Canvas(32, 26)
    for x in (2, 29):
        c.rect(x, 2, 2, 24, P["bamboo_dk"])
    c.rect(2, 2, 29, 1, P["bamboo"])
    for x in range(4, 29, 3):                                    # the hanging net mesh
        c.line(x, 3, x + 1, 20, P["stone_dk"])
    for y in range(5, 21, 3):
        c.line(4, y, 28, y + 1, P["stone"])
    c.line(4, 20, 28, 21, P["stone_dk"])
    c.ellipse(16, 23, 6, 2, P["bamboo"])                       # a basket trap at the foot
    return finish(c)


def stele():
    """An inscribed sandstone stele: rows of old Khmer letters, weathered and mossy."""
    c = Canvas(18, 30)
    c.rect(1, 25, 16, 5, P["sandstone_dk"])
    c.rect(4, 4, 10, 22, P["sandstone"]); c.ellipse(9, 4.5, 5, 3, P["sandstone"])
    c.rect(4, 4, 1, 22, P["sandstone_lt"]); c.rect(13, 4, 1, 22, P["sandstone_xd"])
    for y in range(7, 24, 3):                  # carved lines of script
        for x in range(6, 12, 2):
            c.px(x, y, P["sandstone_xd"]); c.px(x + 1, y + 1, P["sandstone_xd"])
    c.px(5, 20, P["moss"]); c.px(12, 9, P["moss"]); c.px(11, 22, P["moss"])
    return finish(c)


def monkey(f, carrying=False):
    """Long-tailed macaque, facing right; frames 0/1 run; may carry stolen food."""
    c = Canvas(18, 16)
    fur, dk, face = P["feather"], P["feather_dk"], P["skin_sh"]
    y = 1 if f else 0
    c.ellipse(8, 9 - y, 5, 3.5, fur)
    c.ellipse(13, 6 - y, 3, 3, fur)
    c.rect(13, 6 - y, 3, 3, face)
    c.px(14, 6 - y, P["eye"]); c.px(16, 6 - y, P["eye"])
    c.line(3, 9 - y, 0, 4 - y, dk); c.px(0, 3 - y, dk)        # long tail
    c.rect(5, 12 - y + f, 2, 3 - f, dk); c.rect(10, 12 - y + (1 - f), 2, 3 - (1 - f), dk)
    if carrying:
        c.ellipse(15, 11 - y, 2.5, 2.5, P["orange"]); c.px(14, 10 - y, P["yellow"])
    return finish(c, ink=True)


def house_stilt():
    """A fisher family's house on tall stilts at the lake shore (the water rises in the wet season)."""
    c = Canvas(52, 60)
    c.rect(8, 56, 36, 3, P["shadow"])
    for x in (8, 18, 32, 42):                                       # tall posts
        c.rect(x, 30, 2, 29, P["wood_dk"]); c.px(x, 30, P["wood"])
    c.line(9, 40, 33, 54, P["wood_xd"]); c.line(33, 40, 9, 54, P["wood_xd"])   # cross bracing
    for i in range(6):                                              # ladder
        c.rect(44, 33 + i * 4, 6, 1, P["wood"])
    c.rect(44, 31, 1, 27, P["wood_dk"]); c.rect(49, 31, 1, 27, P["wood_dk"])
    c.rect(5, 28, 42, 3, P["wood"]); c.rect(5, 28, 42, 1, P["wood_lt"])
    for x in range(8, 44):                                          # woven bamboo walls
        c.rect(x, 16, 1, 12, P["palmleaf"] if (x // 2) % 2 else P["palmleaf_dk"])
    c.rect(22, 18, 8, 10, P["wood_dk"]); c.rect(12, 19, 6, 4, P["wood_xd"]); c.rect(35, 19, 6, 4, P["wood_xd"])
    c.poly([(1, 18), (26, 1), (51, 18)], P["thatch"])
    _thatch_rows(c, 1, 18, P["thatch"], P["thatch_dk"], P["thatch_lt"])
    c.rect(1, 17, 50, 2, P["thatch_dk"])
    _finial(c, 26, 1)
    for x in range(10, 30, 4):                                      # fish drying on the rail
        c.rect(x, 25, 2, 3, P["fish"]); c.px(x, 27, P["fish_dk"])
    return finish(c)


def land_sign():
    """A wooden stake with a paper notice: this rice field is for sale."""
    c = Canvas(16, 26)
    c.rect(7, 10, 2, 16, P["wood_dk"])
    c.rect(2, 2, 12, 10, P["wood"]); c.rect(3, 3, 10, 8, P["cream"])
    for y in (5, 7, 9):
        c.rect(4, y, 7 if y != 9 else 4, 1, P["ink"])
    c.rect(10, 8, 2, 2, P["red"])                                   # the commune seal
    return finish(c)


def milestone():
    """A colonial road milestone with a red cap: the provincial road to Battambang."""
    c = Canvas(18, 28)
    c.rect(2, 24, 14, 3, P["shadow"])
    c.rect(3, 9, 12, 16, P["plaster"]); c.rect(13, 9, 2, 16, P["stone"])
    c.ellipse(9, 9, 6, 5, P["red"]); c.rect(3, 9, 12, 2, P["red"])
    for x in (5, 7, 9, 11):
        c.rect(x, 14, 1, 2, P["ink"])
    c.rect(5, 18, 7, 1, P["ink"]); c.rect(6, 20, 5, 1, P["ink"])
    return finish(c)


def lotus():
    """Lotus pads and a pink flower, for marshes and lake edges (walk-through)."""
    c = Canvas(24, 12)
    for x, y, r in ((5, 8, 4), (14, 9, 5), (20, 6, 3)):
        c.ellipse(x, y, r, r * 0.55, P["leaf"]); c.px(x, y, P["leaf_dk"])
    c.ellipse(12, 5, 2.5, 3, P["lotus"]); c.px(12, 3, P["white"]); c.rect(12, 7, 1, 2, P["leaf_dk"])
    return c


def fish_rack():
    """Split fish drying on a bamboo rack in the sun, and a prahok jar."""
    c = Canvas(34, 22)
    for x in (2, 30):
        c.rect(x, 4, 2, 18, P["bamboo_dk"])
    c.rect(2, 5, 30, 1, P["bamboo"]); c.rect(2, 11, 30, 1, P["bamboo"])
    for x in range(5, 29, 4):
        c.rect(x, 6, 3, 4, P["fish"]); c.px(x + 1, 9, P["fish_dk"])
        c.rect(x + 1, 12, 2, 4, P["fish_dk"])
    c.ellipse(30, 18, 3.5, 4, P["clay"]); c.rect(28, 13, 5, 2, P["clay_dk"])
    return finish(c)


def shophouse(variant=0):
    """A 1920s provincial-town shophouse: plastered upper floor with shutters, tiled roof, open shop front."""
    c = Canvas(56, 56)
    wall = (P["plaster"], P["yellow"], P["cream"])[variant % 3]
    shut = (P["tile_green_dk"], P["krama_blue"], P["wood_dk"])[variant % 3]
    c.rect(2, 52, 52, 3, P["shadow"])
    c.rect(4, 14, 48, 39, wall); c.rect(48, 14, 4, 39, darker(wall, 0.12))
    c.rect(4, 30, 48, 2, P["stone"])                                # floor band
    for x in (8, 22, 36):                                           # shuttered windows
        c.rect(x, 18, 10, 9, shut); c.rect(x + 5, 18, 1, 9, darker(shut, 0.3))
        c.rect(x - 1, 17, 12, 1, P["stone"])
    c.rect(6, 34, 44, 18, P["wood_dk"])                             # open shop front
    c.rect(8, 36, 40, 2, P["wood_xd"])
    for x in range(9, 47, 7):
        c.rect(x, 44, 5, 3, (P["rice_gold"], P["clay"], P["leaf"], P["fish"])[(x // 7) % 4])
    c.rect(4, 32, 48, 2, P["red"]); c.rect(4, 32, 48, 1, P["orange"])   # awning
    c.poly([(0, 15), (8, 4), (48, 4), (56, 15)], P["tile_orange"])
    for y in range(6, 15, 3):
        c.rect(max(0, 8 - (y - 4)), y, 56 - 2 * max(0, 8 - (y - 4)), 1, P["tile_orange_dk"])
    return finish(c)


def rice_mill():
    """A town rice mill: a big tin-roofed shed with sacks stacked out front."""
    c = Canvas(72, 54)
    c.rect(4, 50, 64, 3, P["shadow"])
    c.rect(6, 18, 60, 33, P["wood"]); c.rect(6, 18, 60, 2, P["wood_lt"])
    for x in range(8, 64, 4):
        c.rect(x, 20, 1, 30, P["wood_dk"])
    c.rect(28, 30, 16, 21, P["wood_xd"])
    c.poly([(0, 20), (14, 4), (58, 4), (72, 20)], P["stone"])
    for x in range(2, 70, 3):
        c.rect(x, 6 if 14 <= x <= 58 else 12, 1, 14 if 14 <= x <= 58 else 8, P["stone_dk"])
    c.rect(56, 0, 6, 8, P["laterite"])                              # chimney
    for i, (x, y) in enumerate(((8, 44), (15, 44), (11, 39), (48, 44), (55, 44))):
        c.ellipse(x + 3, y + 3, 4, 3.5, P["cream"]); c.px(x + 3, y + 1, P["rice_gold_dk"])
    return finish(c)


def notice_board():
    """The sala board: palm-leaf notes tied to a plank under a little thatch roof,
    where neighbours leave word of what they need."""
    c = Canvas(30, 34)
    c.rect(4, 31, 22, 3, P["shadow"])
    c.rect(5, 12, 2, 21, P["wood_dk"]); c.rect(23, 12, 2, 21, P["wood_dk"])          # posts
    c.rect(5, 12, 1, 21, P["wood"]); c.rect(23, 12, 1, 21, P["wood"])
    c.rect(3, 12, 24, 13, P["wood"]); c.rect(3, 12, 24, 1, P["wood_lt"]); c.rect(3, 24, 24, 1, P["wood_dk"])
    for x in range(3, 27, 5):
        c.rect(x, 13, 1, 11, P["wood_dk"])
    for x, y, w, h in ((5, 14, 5, 7), (11, 15, 6, 5), (18, 14, 6, 8)):              # palm-leaf notes
        c.rect(x, y, w, h, P["palmleaf"]); c.rect(x, y, w, 1, lighter(P["palmleaf"], 0.3))
        for yy in range(y + 2, y + h - 1, 2):
            c.rect(x + 1, yy, w - 2, 1, P["palmleaf_dk"])
        c.px(x + w // 2, y, P["red"])                                              # a pin of red thread
    c.poly([(0, 13), (6, 4), (24, 4), (30, 13)], P["thatch"])
    _thatch_rows(c, 4, 13, P["thatch"], P["thatch_dk"], P["thatch_lt"])
    c.rect(0, 12, 30, 1, P["thatch_xd"])
    return finish(c)


def race_boat(f, team):
    """A festival racing boat seen from above, bow up: a long narrow hull with a painted
    naga-head prow and a double row of paddlers; frame 0/1 = paddles forward/back."""
    c = Canvas(18, 64)
    hull, trim, cloth = (("wood_dk", "gold", "krama_blue") if team == 0 else ("wood_xd", "tile_green", "krama"))
    c.poly([(9, 2), (13, 10), (13, 56), (9, 63), (5, 56), (5, 10)], P[hull])
    c.poly([(9, 4), (12, 11), (12, 55), (9, 61), (6, 55), (6, 11)], P["wood"])
    c.line(5, 10, 5, 56, P[trim]); c.line(13, 10, 13, 56, P[trim])
    c.ellipse(9, 4, 2, 3, P[trim]); c.px(9, 2, P["red"])                    # naga head at the prow
    c.rect(8, 58, 3, 4, P[trim])                                               # curled tail
    for i, y in enumerate(range(15, 54, 7)):
        for side in (-1, 1):
            c.rect(9 - 2 if side < 0 else 9 + 1, y, 2, 2, P["hair"])               # paddlers' heads
            c.px(9 - 2 if side < 0 else 10, y + 2, P[cloth])                        # krama on the shoulders
            dy = -3 if f == 0 else 3                                                 # paddles dipping forward / pulling back
            c.line(9 + side * 4, y + 1, 9 + side * 6, y + 1 + dy, P["wood_lt"])
            c.rect(9 + side * 6 - (1 if side < 0 else 0), y + 1 + dy, 2, 1, P["palmleaf"])   # paddle blade
    c.rect(8, 9, 2, 2, P["red"])                                               # the drummer at the front
    return finish(c)


def sand_stupa(built):
    """A sand mound heaped in the pagoda grounds at Khmer New Year; when finished it is
    shaped into a little stupa with a flag, flowers and incense."""
    c = Canvas(18, 22)
    c.ellipse(9, 19, 8, 3, P["sand_dk"])
    if not built:
        c.ellipse(9, 17, 6, 3.5, P["sand"]); c.ellipse(8, 16, 3, 1.5, P["sand_lt"])
        return finish(c)
    c.poly([(2, 19), (9, 7), (16, 19)], P["sand"])
    for y in (11, 15):
        for x in range(18):
            if c.get(x, y) == P["sand"]:
                c.px(x, y, P["sand_dk"])
    c.poly([(3, 19), (9, 8), (8, 19)], P["sand_lt"])
    c.line(9, 1, 9, 7, P["wood_dk"])                                           # flag pole
    for i, col in enumerate(("krama_blue", "yellow", "red", "white", "orange")):   # Buddhist flag
        c.rect(10, 1 + i, 4, 1, P[col])
    for x in (4, 14):
        c.px(x, 18, P["pink"]); c.px(x + 1, 18, P["yellow"])                   # flowers at the foot
    c.line(12, 14, 12, 17, P["clay"]); c.px(12, 13, P["fire"])                 # an incense stick
    return finish(c)


def peddler_goods():
    """The peddler's two baskets and carrying pole set down on a mat: cloth, pots, lamps."""
    c = Canvas(40, 18)
    c.rect(1, 14, 38, 3, P["palmleaf"]); c.rect(1, 14, 38, 1, P["palmleaf_dk"])
    for x in (9, 30):
        c.ellipse(x, 11, 7, 4, P["bamboo_dk"]); c.ellipse(x, 10, 6, 3, P["bamboo"])
        for k in range(-5, 6, 2):
            c.px(x + k, 12, P["bamboo_dk"])
    c.rect(5, 6, 4, 3, P["purple"]); c.rect(9, 6, 4, 3, P["krama_blue"]); c.px(6, 6, P["gold_lt"])       # cloth
    c.ellipse(27, 7, 2.5, 2.5, P["clay"]); c.ellipse(33, 7, 2, 2, P["gold_dk"])                            # a pot, a lamp
    c.px(33, 6, P["fire_lt"])
    c.line(2, 3, 38, 3, P["bamboo_dk"]); c.line(9, 3, 9, 6, P["wood_xd"]); c.line(30, 3, 30, 5, P["wood_xd"])
    return finish(c)


def lost_page():
    """A bundle of palm-leaf pages (sleuk rith) tied with red thread, lost in the grass."""
    c = Canvas(14, 9)
    for i, y in enumerate((2, 4, 6)):
        c.rect(1 + i, y, 11, 2, P["palmleaf"] if i % 2 == 0 else lighter(P["palmleaf"], 0.2))
        c.rect(1 + i, y + 1, 11, 1, P["palmleaf_dk"])
        for x in range(3 + i, 11 + i, 2):
            c.px(x, y, P["wood_dk"])                     # lines of writing
    c.rect(6, 2, 1, 6, P["red"])
    return finish(c)


# --- yard decorations (placed by the player on the yard spots) ---------------------------

def flower_pots():
    c = Canvas(20, 16)
    for x, col in ((5, "pink"), (14, "yellow")):
        c.poly([(x - 4, 9), (x + 4, 9), (x + 3, 15), (x - 3, 15)], P["clay"])
        c.rect(x - 4, 9, 9, 1, P["clay_dk"])
        c.ellipse(x, 6, 4, 3, P["leaf"]); c.ellipse(x - 1, 5, 2, 1.5, P["leaf_lt"])
        for dx, dy in ((-2, 5), (1, 4), (2, 7), (-1, 7)):
            c.px(x + dx, dy, P[col])
    return finish(c)


def hanging_lantern():
    c = Canvas(14, 30)
    c.rect(6, 4, 2, 26, P["bamboo_dk"]); c.rect(6, 4, 1, 26, P["bamboo"])        # bamboo post
    c.rect(6, 3, 6, 1, P["bamboo_dk"]); c.px(11, 4, P["wood_xd"])                 # arm
    c.ellipse(11, 9, 2.5, 3.5, P["red"]); c.ellipse(10.5, 8.5, 1.2, 2, P["orange"])   # paper lantern
    c.rect(10, 5, 3, 1, P["gold_dk"]); c.rect(10, 12, 3, 1, P["gold_dk"]); c.px(11, 13, P["yellow"])
    return finish(c)


def bench():
    c = Canvas(26, 14)
    c.rect(1, 6, 24, 3, P["bamboo"]); c.rect(1, 6, 24, 1, P["bamboo_lt"]); c.rect(1, 8, 24, 1, P["bamboo_dk"])
    for x in (3, 21):
        c.rect(x, 9, 2, 5, P["bamboo_dk"])
    c.rect(1, 2, 24, 2, P["bamboo"]); c.rect(1, 2, 24, 1, P["bamboo_lt"])          # backrest
    for x in (3, 21):
        c.rect(x, 2, 1, 5, P["bamboo_dk"])
    return finish(c)


def lotus_jar():
    c = Canvas(20, 20)
    c.ellipse(10, 13, 8, 6, P["clay"]); c.ellipse(8, 11, 3, 3, lighter(P["clay"], 0.25))
    c.ellipse(10, 8, 7, 2, P["clay_dk"]); c.ellipse(10, 8, 6, 1.5, P["w2"])         # water in the mouth
    c.ellipse(7, 8, 2, 1, P["leaf"]); c.ellipse(13, 8, 2, 1, P["leaf_lt"])          # pads
    c.line(10, 8, 10, 3, P["leaf_dk"]); c.ellipse(10, 2.5, 2, 2, P["lotus"]); c.px(10, 1, P["white"])
    return finish(c)


def bougainvillea():
    c = Canvas(24, 26)
    c.line(12, 25, 12, 14, P["trunk_dk"]); c.line(12, 14, 7, 9, P["trunk_dk"]); c.line(12, 14, 17, 8, P["trunk_dk"])
    c.ellipse(12, 10, 10, 8, P["leaf_dk"])
    for x, y in ((6, 7), (10, 4), (15, 5), (18, 9), (8, 12), (14, 12), (11, 8), (5, 11), (17, 13)):
        c.ellipse(x, y, 2, 1.6, P["pink"] if (x + y) % 3 else P["lotus"])
    c.px(10, 4, P["white"]); c.px(15, 5, P["white"])
    c.ellipse(12, 24, 5, 2, P["clay"])
    return finish(c)


def egret(f):
    """Great egret, the white heron of Cambodian rice fields, facing right:
    0 standing, 1 pecking at the water, 2-3 flying (wings up / down)."""
    c = Canvas(20, 20)
    W, Wd = P["white"], P["grey"]
    if f < 2:
        c.ellipse(9, 13, 4.5, 2.5, W)                        # body
        c.poly([(5, 12), (1, 15), (6, 14)], W)               # tail plumes
        c.px(8, 12, P["grey_hl"]); c.rect(7, 14, 4, 1, Wd)
        if f == 0:                                           # S-curved neck up
            for x, y in ((12, 11), (13, 10), (13, 9), (12, 8), (12, 7), (13, 6)):
                c.px(x, y, W)
            c.ellipse(14, 5, 1.5, 1.2, W)
        else:                                                # neck stretched down
            for x, y in ((13, 12), (14, 13), (15, 14), (16, 15)):
                c.px(x, y, W)
            c.ellipse(17, 16, 1.4, 1.2, W)
        finish(c, ink=True)
        if f == 0:
            c.line(16, 5, 19, 6, P["beak"]); c.px(14, 4, P["eye"])
        else:
            c.line(18, 17, 19, 19, P["beak"]); c.px(17, 16, P["eye"])
        c.line(8, 16, 8, 19, P["hair"]); c.line(10, 16, 11, 19, P["hair"])   # long dark legs
        return c
    c.ellipse(10, 11, 5, 2, W)                               # body in flight
    c.ellipse(15, 10, 1.6, 1.3, W)                           # head, neck tucked in
    if f == 2:
        c.poly([(8, 10), (12, 10), (15, 1), (10, 3)], W)     # wings up
        c.line(11, 4, 14, 2, Wd)
    else:
        c.poly([(7, 12), (12, 12), (12, 19), (6, 17)], Wd)   # wings down
    finish(c, ink=True)
    c.line(17, 10, 19, 11, P["beak"]); c.px(15, 10, P["eye"])
    c.line(4, 11, 1, 12, P["hair"])                          # legs trailing behind
    return c


# --- the jungle -------------------------------------------------------------------------

def jungle_tree(v):
    """A forest giant (a dipterocarp, chheuteal): a pale straight trunk standing on plank-like
    buttress roots, a high layered crown, and lianas hanging out of it. v: crown shape."""
    c = Canvas(64, 88)
    r = random.Random(53 + v * 29)
    top = 30
    c.rect(28, top, 8, 58, P["bark"])
    c.rect(28, top, 1, 58, P["bark_lt"]); c.rect(34, top, 2, 58, P["bark_dk"])
    # buttress roots: thin plank fins running out from the trunk to the ground
    for x0, x1, y0 in ((28, 15, 66), (36, 50, 64), (30, 23, 76), (34, 42, 75)):
        left = x1 < 32
        d = 1 if left else -1
        c.poly([(x0, y0), (x1, 87), (x1 + 4 * d, 88), (x0 + d, y0 + 9)], P["bark"] if left else P["bark_dk"])
        c.line(x0, y0, x1, 87, P["bark_lt"] if left else P["bark"])
    for _ in range(14):   # flaking bark and lichen
        x, y = r.randrange(29, 34), r.randrange(top + 6, 80)
        c.px(x, y, P["bark_dk"] if r.random() < 0.6 else P["stone_lt"])
    for y in range(top + 30, top + 40):
        c.px(29 + (y % 3), y, P["moss"])
    c.line(31, top + 8, 17, top - 2, P["trunk"]); c.line(32, top + 8, 18, top - 2, P["trunk_dk"])
    c.line(33, top + 6, 47, top - 4, P["trunk"]); c.line(34, top + 6, 48, top - 4, P["trunk_dk"])
    dk, md, lt = P["canopy_dk"], P["canopy"], P["canopy_lt"]
    if v == 0:   # a rounded crown of big leafy clumps, hanging low around the trunk
        for x, y, rx, ry in ((11, 25, 10, 9), (53, 24, 10, 9), (32, 20, 30, 15), (22, 33, 9, 5), (43, 32, 9, 5)):
            c.ellipse(x, y, rx, ry, dk)
        for x, y, rx, ry in ((13, 20, 11, 9), (50, 19, 12, 9), (31, 13, 15, 10), (22, 9, 9, 6), (42, 9, 9, 6),
                             (24, 26, 8, 5), (40, 25, 8, 5)):
            c.ellipse(x, y, rx, ry, md)
        for x, y, rx, ry in ((22, 6, 7, 3.5), (40, 7, 6, 3), (10, 15, 5, 3), (47, 14, 6, 3), (31, 11, 5, 2.5),
                             (21, 23, 4, 2)):
            c.ellipse(x, y, rx, ry, lt)
    else:        # a flat umbrella crown, spread wide above the others
        c.ellipse(32, 17, 31, 11, dk)
        for x, y, rx, ry in ((15, 16, 14, 8), (48, 15, 14, 8), (32, 11, 16, 8)):
            c.ellipse(x, y, rx, ry, md)
        for x, y, rx, ry in ((14, 12, 8, 3), (46, 11, 8, 3), (30, 7, 9, 3)):
            c.ellipse(x, y, rx, ry, lt)
    for _ in range(12):
        c.px(r.randrange(6, 58), r.randrange(3, 14), P["leaf_xl"])
    for _ in range(16):   # shadowed leaves under the crown
        x = r.randrange(4, 60)
        c.px(x, (35 if v == 0 else 26) - r.randrange(0, 4) - abs(x - 32) // 6, darker(dk, 0.25))
    # lianas hanging from the crown
    bottom = 31 if v == 0 else 25
    for x, n in (((8, 12), (19, 16), (45, 10), (55, 14)) if v == 0 else ((9, 12), (24, 24), (41, 18), (56, 10))):
        for y in range(bottom, bottom + n):
            c.px(x + (1 if (y // 5) % 2 else 0), y, P["leaf_dk"])
            if y % 4 == 0:
                c.px(x + (2 if (y // 4) % 2 else -1), y, P["leaf"])
    return finish(c)


def fern(v):
    """Jungle floor plants (walk-through): 0 a fern, 1 wild ginger with a red flower, 2 taro leaves."""
    c = Canvas(22, 18)
    if v == 0:
        for tx, ty in ((1, 9), (4, 3), (11, 1), (18, 3), (21, 9), (7, 13), (15, 13)):
            n = max(abs(tx - 11), abs(ty - 17))
            for i in range(1, n + 1):
                x = round(11 + (tx - 11) * i / n)
                y = round(17 + (ty - 17) * i / n + math.sin(i / n * math.pi) * -1.5)
                c.px(x, y, P["leaf_dk"])
                if i % 2 == 0 and i < n:   # leaflets either side of the stem
                    c.px(x - 1, y - 1, P["leaf"]); c.px(x + 1, y - 1, P["leaf_lt"] if ty < 6 else P["leaf"])
    elif v == 1:
        for x0, x1, y1 in ((9, 4, 2), (10, 9, 0), (12, 15, 1), (13, 19, 5), (8, 2, 7)):
            c.line(x0, 17, x1, y1, P["leaf"]); c.line(x0 + 1, 17, x1 + 1, y1 + 1, P["leaf_dk"])
            c.px(x1, y1, P["leaf_lt"])
        c.ellipse(15, 12, 2, 3, P["red"]); c.px(14, 10, P["pink"]); c.px(15, 13, P["krama"])
        c.line(15, 15, 15, 17, P["leaf_dk"])
    else:
        for cx, cy, s in ((6, 8, 5), (15, 6, 6), (12, 12, 4)):
            c.line(11, 17, cx, cy + s - 2, P["leaf_dk"])
            c.ellipse(cx, cy, s, s * 0.7, P["canopy"])
            c.ellipse(cx - 1, cy - 1, s * 0.5, s * 0.35, P["canopy_lt"])
            c.line(cx, cy - int(s * 0.6), cx, cy + int(s * 0.6), P["canopy_dk"])
    return finish(c)


def fallen_log():
    """A mossy fallen trunk with bracket fungus and a fern growing on it."""
    c = Canvas(36, 16)
    c.rect(2, 7, 30, 7, P["trunk"]); c.rect(2, 7, 30, 1, lighter(P["trunk"], 0.15)); c.rect(2, 13, 30, 1, P["trunk_dk"])
    for x in range(4, 30, 5):
        c.px(x, 10, P["trunk_dk"]); c.px(x + 2, 11, P["trunk_dk"])
    c.ellipse(32, 10.5, 3, 3.6, P["wood_lt"]); c.ellipse(32, 10.5, 1.6, 2, P["wood"]); c.px(32, 10, P["wood_dk"])
    for x in range(3, 26):   # moss along the top
        if (x * 7) % 5 < 3:
            c.px(x, 6, P["moss"]); c.px(x, 7, P["leaf"])
    for x in (9, 12, 21):   # bracket fungus
        c.rect(x, 11, 3, 1, P["cream"]); c.px(x + 1, 12, P["sand_dk"])
    for tx, ty in ((14, 0), (17, 1), (11, 2), (20, 3)):
        c.line(16, 6, tx, ty, P["leaf"])
    return finish(c)


def jungle_floor(v):
    """Flat clutter on the jungle floor, drawn under everything: 0 leaf litter, 1 mushrooms,
    2 a mossy stone, 3 a fern sprig, 4 roots, 5 a twig and leaves."""
    c = Canvas(16, 12)
    r = random.Random(7 + v * 13)
    if v in (0, 5):
        for _ in range(5 if v == 0 else 3):
            x, y = r.randrange(1, 14), r.randrange(2, 11)
            col = r.choice([P["litter"], P["litter_dk"], P["thatch_xd"], P["palmleaf_dk"]])
            c.rect(x, y, 2, 1, col); c.px(x + (1 if r.random() < 0.5 else 0), y - 1, col)
        if v == 5:
            c.line(2, 9, 13, 6, P["trunk_dk"]); c.px(6, 7, P["trunk_dk"]); c.px(5, 6, P["trunk_dk"])
        return c
    if v == 1:
        for x, y, s in ((5, 9, 2), (9, 10, 1), (11, 8, 1)):
            c.rect(x, y, 1, 3, P["cream"])
            c.ellipse(x + 0.5, y - 0.5, s + 0.5, 1.2, P["clay"])
            c.px(x, y - 1, P["cream"])
        return finish(c)
    if v == 2:
        c.ellipse(8, 8, 5, 3, P["stone_dk"]); c.ellipse(7, 7, 4, 2, P["stone"])
        c.ellipse(7, 6, 3.5, 1.2, P["moss"]); c.px(5, 6, P["leaf_lt"])
        return finish(c)
    if v == 3:
        for tx, ty in ((3, 4), (8, 2), (13, 4)):
            c.line(8, 11, tx, ty, P["leaf_dk"]); c.px(tx, ty, P["leaf"])
            c.px((8 + tx) // 2 - 1, (11 + ty) // 2, P["leaf"]); c.px((8 + tx) // 2 + 1, (11 + ty) // 2, P["leaf_lt"])
        return c
    for x0, y0, x1, y1 in ((0, 5, 7, 7), (7, 7, 15, 4), (7, 7, 10, 11)):
        c.line(x0, y0, x1, y1, P["trunk"]); c.line(x0, y0 + 1, x1, y1 + 1, P["trunk_dk"])
    return c


def ground_detail(v):
    """Flat detail scattered over open ground so the tiles never look repeated, drawn under
    everything: 0 a clump of grass, 1 tiny white and yellow flowers, 2 pink mimosa puffs
    (the touch-me-not that closes its leaves), 3 pebbles in the grass, 4 clover, 5 a dry
    tuft; on paths 6 pebbles, 7 a fallen leaf and a twig."""
    c = Canvas(16, 12)
    r = random.Random(91 + v * 7)
    if v == 0:
        for x in range(4, 13, 2):
            h = r.randrange(3, 7)
            c.line(x, 11, x + r.choice((-1, 0, 1)), 11 - h, P["g4"] if x % 4 else P["g2"])
            c.px(x, 11 - h, P["g3"])
    elif v == 1:
        for _ in range(5):
            x, y = r.randrange(2, 14), r.randrange(3, 11)
            c.px(x, y, P["white"] if r.random() < 0.6 else P["yellow"])
            c.px(x, y + 1, P["g4"])
    elif v == 2:
        for x0, y0 in ((4, 7), (10, 5), (12, 9)):
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1), (0, 0)):
                c.px(x0 + dx, y0 + dy, P["pink"] if (dx, dy) != (0, 0) else P["lotus"])
        for x0, y0, x1, y1 in ((2, 10, 7, 9), (8, 10, 13, 11)):   # the little fern-like leaves
            c.line(x0, y0, x1, y1, P["g4"])
            for x in range(x0, x1, 2):
                c.px(x, y0 - 1, P["g2"])
    elif v == 3:
        for x, y in ((5, 8), (8, 9), (10, 7)):
            c.rect(x, y, 2, 1, P["stone_dk"]); c.px(x, y - 1, P["stone_lt"])
    elif v == 4:
        for x0, y0 in ((4, 7), (9, 8), (7, 4), (12, 5)):
            for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0)):
                c.px(x0 + dx, y0 + dy, P["g4"] if dx else P["leaf_lt"])
    elif v == 5:
        for x in range(5, 12):
            c.line(8, 11, x + r.choice((-1, 0)), 11 - r.randrange(3, 6), P["thatch_dk"] if x % 2 else P["palmleaf_dk"])
    elif v == 6:
        for x, y in ((4, 6), (7, 8), (11, 5), (12, 9)):
            c.px(x, y, P["path_dk"]); c.px(x + 1, y, P["stone"]); c.px(x, y - 1, P["path_lt"])
    else:
        c.rect(5, 6, 3, 2, P["litter"]); c.px(8, 6, P["litter_dk"]); c.px(6, 5, P["litter"])
        c.line(9, 9, 13, 8, P["trunk_dk"])
    return c


def street_lamp():
    """A kerosene lamp in a glass box on a wooden post, lit at dusk along the town's main street."""
    c = Canvas(12, 34)
    c.rect(5, 9, 2, 24, P["wood_dk"]); c.rect(5, 9, 1, 24, P["wood"])
    c.rect(4, 31, 4, 3, P["wood_xd"]); c.rect(4, 31, 1, 3, P["wood_dk"])                # foot
    c.rect(3, 8, 6, 1, P["wood_xd"])                                                    # bracket
    c.rect(3, 2, 6, 6, P["lacquer"])                                                    # the lamp box
    c.rect(4, 3, 4, 4, P["cream"]); c.px(4, 3, P["white"]); c.px(6, 5, P["fire"])       # glass, wick
    c.rect(2, 1, 8, 1, P["lacquer_lt"]); c.rect(4, 0, 4, 1, P["lacquer"])               # little roof
    return finish(c)


def bee_nest():
    """A wild bees' comb hanging under a branch of a forest giant (giant honey bees build
    single open combs high in the tallest trees)."""
    c = Canvas(20, 24)
    c.line(0, 2, 19, 0, P["trunk_dk"]); c.line(0, 3, 19, 1, P["trunk"])          # the branch
    c.poly([(5, 3), (15, 2), (13, 16), (10, 22), (7, 16)], P["gold_dk"])          # the comb
    c.poly([(6, 4), (14, 3), (12, 15), (10, 20), (8, 15)], P["gold"])
    for y in range(5, 18, 3):   # wax cells
        for x in range(7 + (y // 3) % 2, 13, 2):
            c.px(x, y, P["thatch_xd"])
    c.px(8, 5, P["gold_lt"]); c.px(9, 8, P["gold_lt"])
    c.px(10, 21, P["fire"]); c.px(10, 22, P["fire"])                              # a drip of honey
    return finish(c)


def mushrooms():
    """Wild mushrooms come up on the jungle floor after rain."""
    c = Canvas(18, 12)
    for x, y, w in ((5, 6, 3), (11, 5, 4), (14, 8, 2), (8, 9, 2)):
        c.rect(x - 1, y, 2, 11 - y, P["cream"]); c.px(x - 1, y, P["sand_dk"])
        c.ellipse(x - 0.5, y - 0.5, w, 1.8, P["litter"])
        c.ellipse(x - 1, y - 1, w * 0.5, 0.9, P["thatch"])
    c.rect(2, 10, 14, 1, P["litter_dk"])
    return finish(c)


def duck(f):
    """A village duck facing right: 0/1 waddling, 2 swimming (only the body above water),
    3 flapping off in a fluster."""
    c = Canvas(12, 10)
    W, Wd = P["white"], P["grey"]
    y = 1 if f == 1 else 0
    if f == 2:
        c.ellipse(5.5, 7, 4.5, 2, W); c.rect(2, 8, 7, 1, Wd)
    else:
        c.ellipse(5.5, 6 - y, 4.5, 2.5, W); c.rect(2, 7 - y, 7, 1, Wd)
    hy = 3 if f != 2 else 4
    c.ellipse(9, hy - y, 1.8, 1.8, W)                               # head
    c.rect(10, hy - y, 2, 1, P["beak"]); c.px(9, hy - 1 - y, P["eye"])
    c.px(1, 5 - y if f != 2 else 6, W)                               # tail tip
    if f in (0, 1):   # orange feet stepping
        c.px(5 - y, 9, P["beak"]); c.px(7 + y, 9, P["beak"])
    if f == 3:        # wings up
        c.poly([(4, 5), (7, 5), (6, 1), (3, 2)], W); c.line(4, 2, 6, 2, Wd)
    return finish(c, ink=True)


def frog(f):
    """A paddy frog: 0 sitting (eyes catching the lantern light), 1 mid-hop."""
    c = Canvas(12, 10)
    G, Gd, Gl = P["leaf"], P["leaf_dk"], P["leaf_lt"]
    if f == 0:
        c.ellipse(6, 7, 4, 2.5, G); c.ellipse(5, 6, 2, 1.2, Gl)
        c.px(3, 5, Gd); c.px(8, 5, Gd)                                  # eye bumps
        c.px(3, 4, P["yellow"]); c.px(8, 4, P["yellow"])                # bright eyes
        c.rect(1, 8, 2, 1, Gd); c.rect(9, 8, 2, 1, Gd)                  # folded legs
    else:
        c.ellipse(6, 4, 3.5, 2, G); c.px(5, 3, Gl)
        c.px(3, 3, P["yellow"]); c.px(8, 3, P["yellow"])
        c.line(3, 6, 1, 9, Gd); c.line(9, 6, 11, 9, Gd)                 # legs kicking out
    return finish(c, ink=True)


def hornbill(f):
    """Great hornbill flying right, seen from above: broad black wings with a white bar, a
    white tail with a black band, and the big yellow casque on its bill.
    0 wings spread wide, 1 wings pulled in on the downstroke."""
    c = Canvas(30, 20)
    B, W = P["hair"], P["white"]
    span = 8 if f == 0 else 4
    for sgn in (-1, 1):
        c.poly([(10, 10), (17, 10), (18, 10 + sgn * (span + 1)), (11, 10 + sgn * span)], B)
        c.line(12, 10 + sgn * (span - 1), 17, 10 + sgn * span, W)   # the white wing bar
    c.ellipse(13, 10, 6, 2.5, B)                              # body
    c.poly([(7, 9), (1, 7), (1, 12), (7, 11)], W)             # long white tail
    c.rect(3, 8, 1, 4, B)                                     #   with its black band
    c.ellipse(20, 10, 2.5, 2, W)                              # pale neck
    c.ellipse(22, 10, 2, 1.8, B)
    c.poly([(23, 9), (29, 11), (23, 12)], P["yellow"])        # the bill
    c.rect(23, 8, 4, 1, P["gold"]); c.px(26, 9, P["gold"])    #   and casque
    c.px(22, 9, P["red"])                                     # red eye
    return finish(c, ink=True)


# --- night: lit windows ------------------------------------------------------------------
# Window and door openings of each building sprite: name -> (w, h, frames, [(x, y, w, h, kind)]),
# kind "w" = window, "d" = doorway. At night the game draws <name>_lit.png over the building,
# outside the darkness, so the openings glow like oil lamps are burning inside.
LIT = {
    "house": (64, 64, 4, [(14, 28, 8, 5, "w"), (42, 28, 8, 5, "w"), (37, 28, 2, 3, "w")]),
    "house_gable": (64, 62, 1, [(16, 27, 7, 5, "w"), (41, 27, 7, 5, "w")]),
    "house_hipped": (64, 58, 1, [(15, 23, 7, 5, "w"), (42, 23, 7, 5, "w")]),
    "house_tiled": (64, 58, 1, [(15, 23, 7, 5, "w"), (42, 23, 7, 5, "w")]),
    "house_hut": (48, 44, 1, [(21, 18, 5, 8, "d")]),
    "house_stilt": (52, 60, 1, [(12, 19, 6, 4, "w"), (35, 19, 6, 4, "w"), (23, 19, 6, 9, "d")]),
    "shophouse": (56, 56, 3, [(9, 19, 4, 7, "w"), (14, 19, 4, 7, "w"), (23, 19, 4, 7, "w"), (37, 19, 4, 7, "w"),
                              (42, 19, 4, 7, "w"), (8, 38, 40, 5, "d")]),
    "pagoda": (96, 86, 1, [(21, 56, 6, 9, "w"), (69, 56, 6, 9, "w"), (43, 55, 10, 17, "d")]),
    "street_lamp": (12, 34, 1, [(4, 3, 4, 4, "w")]),
}


def lit(w, h, rects):
    c = Canvas(w, h)
    for x, y, rw, rh, kind in rects:
        if kind == "d":   # a doorway left ajar: dimmer, oranger light
            c.rect(x, y, rw, rh, P["fire"]); c.rect(x, y, rw, 1, P["yellow"])
            continue
        c.rect(x, y, rw, rh, P["yellow"]); c.rect(x, y, rw, 1, P["fire_lt"])
        if rw >= 6:
            c.rect(x + rw // 2, y, 1, rh, P["fire"])   # window bar
    return c


def build_all(save, out):
    save(f"{out}/shadow.png", shadow())
    for name, (w, h, n, rects) in LIT.items():
        save(f"{out}/{name}_lit.png", [lit(w, h, rects) for _ in range(n)])
    save(f"{out}/buffalo.png", [buffalo(0), buffalo(1)])
    save(f"{out}/elephant.png", [elephant(0), elephant(1)])
    save(f"{out}/fish_trap.png", [fish_trap(False), fish_trap(True)])
    save(f"{out}/flags.png", flags())
    save(f"{out}/house_gable.png", house_gable())
    save(f"{out}/house_hipped.png", house_hipped())
    save(f"{out}/ox_cart.png", ox_cart())
    save(f"{out}/pagoda.png", pagoda())
    save(f"{out}/clay_jars.png", clay_jars())
    save(f"{out}/palm_ladder.png", palm_ladder())
    save(f"{out}/fence_h.png", bamboo_fence_h())
    save(f"{out}/fence_v.png", bamboo_fence_v())
    save(f"{out}/banana.png", banana())
    save(f"{out}/mango_tree.png", mango_tree())
    save(f"{out}/flowers.png", [flowers(k) for k in range(3)])
    save(f"{out}/haystack.png", haystack())
    save(f"{out}/signpost.png", signpost())
    save(f"{out}/sala.png", sala())
    save(f"{out}/well.png", well())
    save(f"{out}/fish_stall.png", fish_stall())
    save(f"{out}/pottery_mat.png", pottery_mat())
    save(f"{out}/boat.png", boat())
    save(f"{out}/tree.png", tree())
    save(f"{out}/palm.png", palm())
    save(f"{out}/bush_fruit.png", bush(berries="orange"))
    save(f"{out}/bush_herb.png", bush(flowers="purple"))
    save(f"{out}/rock.png", rock())
    save(f"{out}/branches.png", branches())
    save(f"{out}/fibre.png", fibre())
    save(f"{out}/bamboo.png", bamboo())
    save(f"{out}/house.png", [house(s) for s in range(4)])
    save(f"{out}/granary.png", [granary(False), granary(True)])
    save(f"{out}/campfire.png", [campfire(f) for f in range(3)])
    save(f"{out}/coop.png", coop())
    save(f"{out}/chicken.png", [chicken(True, 0), chicken(True, 1), chicken(False, 0), chicken(False, 1)])
    save(f"{out}/water_jar.png", [water_jar(False), water_jar(True)])
    save(f"{out}/stall.png", stall())
    save(f"{out}/field_hut.png", field_hut())
    save(f"{out}/fence.png", [fence(False), fence(True)])
    save(f"{out}/scarecrow.png", scarecrow())
    save(f"{out}/village_tree.png", village_tree())
    save(f"{out}/ruins_stone.png", ruins_stone())
    save(f"{out}/boar.png", [boar(0), boar(1)])
    save(f"{out}/bird.png", [bird(0), bird(1)])
    save(f"{out}/dog.png", [dog(0), dog(1)])
    for coat in DOG_COATS:   # village dogs: walk 0, walk 1, sit, bark
        save(f"{out}/dog_{coat}.png", [dog(0, coat), dog(1, coat), dog(0, coat, "sit"), dog(0, coat, "bark")])
    save(f"{out}/house_tiled.png", house_tiled())
    save(f"{out}/house_hut.png", house_hut())
    save(f"{out}/laundry.png", laundry())
    save(f"{out}/temple.png", temple())
    save(f"{out}/naga_head.png", naga_head())
    save(f"{out}/root_tree.png", root_tree())
    save(f"{out}/spirit_house.png", spirit_house())
    save(f"{out}/sugar_stove.png", sugar_stove())
    save(f"{out}/net_rack.png", net_rack())
    save(f"{out}/stele.png", stele())
    save(f"{out}/house_stilt.png", house_stilt())
    save(f"{out}/land_sign.png", land_sign())
    save(f"{out}/milestone.png", milestone())
    save(f"{out}/lotus.png", lotus())
    save(f"{out}/fish_rack.png", fish_rack())
    save(f"{out}/shophouse.png", [shophouse(v) for v in range(3)])
    save(f"{out}/rice_mill.png", rice_mill())
    save(f"{out}/monkey.png", [monkey(0), monkey(1), monkey(0, True), monkey(1, True)])
    save(f"{out}/egret.png", [egret(f) for f in range(4)])
    save(f"{out}/notice_board.png", notice_board())
    save(f"{out}/peddler_goods.png", peddler_goods())
    save(f"{out}/flower_pots.png", flower_pots())
    save(f"{out}/lost_page.png", lost_page())
    save(f"{out}/hanging_lantern.png", hanging_lantern())
    save(f"{out}/bench.png", bench())
    save(f"{out}/lotus_jar.png", lotus_jar())
    save(f"{out}/bougainvillea.png", bougainvillea())
    save(f"{out}/race_boat_a.png", [race_boat(0, 0), race_boat(1, 0)])
    save(f"{out}/race_boat_b.png", [race_boat(0, 1), race_boat(1, 1)])
    save(f"{out}/sand_stupa.png", [sand_stupa(False), sand_stupa(True)])
    save(f"{out}/jungle_tree.png", [jungle_tree(v) for v in range(2)])
    save(f"{out}/fern.png", [fern(v) for v in range(3)])
    save(f"{out}/fallen_log.png", fallen_log())
    save(f"{out}/jungle_floor.png", [jungle_floor(v) for v in range(6)])
    save(f"{out}/hornbill.png", [hornbill(f) for f in range(2)])
    save(f"{out}/duck.png", [duck(f) for f in range(4)])
    save(f"{out}/frog.png", [frog(f) for f in range(2)])
    save(f"{out}/ground_detail.png", [ground_detail(v) for v in range(8)])
    save(f"{out}/street_lamp.png", street_lamp())
    save(f"{out}/bee_nest.png", bee_nest())
    save(f"{out}/mushrooms.png", mushrooms())


def build_crops(save, out):
    for kind in ("rice", "corn", "water_spinach", "cucumber", "chili", "pumpkin"):
        save(f"{out}/{kind}.png", [crop(kind, s) for s in range(4)])
