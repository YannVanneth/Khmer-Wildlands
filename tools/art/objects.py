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


def dog(f):
    c = Canvas(18, 14)
    c.ellipse(8, 8, 5.5, 3, P["dog"])
    c.rect(12, 3, 4, 5, P["dog"])
    c.px(15, 6, P["eye"]); c.px(16, 5, P["eye"])
    c.px(12, 2, P["dog_dk"]); c.px(13, 2, P["dog_dk"])
    c.rect(4, 10, 2, 3, P["dog_dk"]); c.rect(10, 10, 2, 3, P["dog_dk"])
    c.rect(6, 7, 6, 1, P["cream"])
    tail = (1, 4) if f else (1, 7)
    c.line(3, 7, tail[0], tail[1], P["dog"])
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


def build_all(save, out):
    save(f"{out}/shadow.png", shadow())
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


def build_crops(save, out):
    for kind in ("rice", "corn", "water_spinach"):
        save(f"{out}/{kind}.png", [crop(kind, s) for s in range(4)])
