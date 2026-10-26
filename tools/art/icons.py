"""16x16 item icons (shown at 1x-2x in menus and in Dara's hand)."""
from pixel import Canvas, lighter, darker
from palette import P
import objects


def _c():
    return Canvas(16, 16)


def done(c):
    c.outline(P["ink"])
    return c


def wood():
    c = _c()
    c.rect(2, 6, 11, 5, P["wood"]); c.rect(2, 6, 11, 1, P["wood_lt"]); c.rect(2, 10, 11, 1, P["wood_dk"])
    c.ellipse(13, 8.5, 2, 2.5, P["wood_lt"]); c.px(13, 8, P["wood_dk"])
    c.px(6, 8, P["wood_dk"]); c.px(9, 9, P["wood_dk"])
    return done(c)


def stone():
    c = _c()
    c.ellipse(8, 9, 6, 4.5, P["stone_dk"]); c.ellipse(7.5, 8, 5, 3.5, P["stone"]); c.ellipse(6, 7, 2, 1.5, P["stone_lt"])
    return done(c)


def fibre():
    c = _c()
    for i, x in enumerate(range(4, 12)):
        c.line(x, 13, x + (i - 4) // 2, 2, P["palmleaf"] if i % 2 else P["palmleaf_dk"])
    c.rect(4, 8, 8, 2, P["krama"])
    return done(c)


def bamboo():
    c = _c()
    for x, top in ((4, 2), (9, 4)):
        c.rect(x, top, 3, 13 - top, P["bamboo"]); c.rect(x, top, 1, 13 - top, P["bamboo_lt"]); c.rect(x + 2, top, 1, 13 - top, P["bamboo_dk"])
        c.rect(x, top + 5, 3, 1, P["bamboo_dk"])
    return done(c)


def fruit():
    c = _c()
    c.ellipse(8, 9, 5, 4.5, P["orange"]); c.ellipse(7, 8, 3.5, 3, P["yellow"]); c.px(6, 7, P["white"])
    c.line(8, 4, 9, 2, P["wood_dk"]); c.px(10, 3, P["leaf"]); c.px(11, 3, P["leaf_lt"])
    return done(c)


def egg():
    c = _c()
    c.ellipse(8, 9, 4, 5, P["cream"]); c.px(6, 6, P["white"]); c.px(6, 7, P["white"])
    c.px(10, 11, darker(P["cream"], 0.15))
    return done(c)


def herb():
    c = _c()
    c.line(8, 14, 8, 4, P["leaf_dk"])
    for y, s in ((11, -1), (9, 1), (7, -1)):
        c.ellipse(8 + s * 3, y, 2.5, 1.5, P["leaf"])
    c.ellipse(8, 3.5, 2, 1.5, P["purple"]); c.px(8, 3, P["white"])
    return done(c)


def spinach():
    c = _c()
    for x in (6, 8, 10):
        c.line(8, 14, x, 6, P["leaf_dk"])
    c.ellipse(5, 6, 2.5, 3, P["leaf"]); c.ellipse(11, 6, 2.5, 3, P["leaf"]); c.ellipse(8, 4.5, 2.5, 3, P["leaf_lt"])
    c.rect(6, 11, 5, 1, P["krama"])
    return done(c)


def corn(roasted=False):
    c = _c()
    k, kd = (P["orange"], P["clay"]) if roasted else (P["corn"], P["corn_dk"])
    c.ellipse(8, 8, 3, 6, k)
    for y in range(4, 13, 2):
        c.px(7, y, kd); c.px(9, y + 1, kd)
    c.line(5, 14, 7, 9, P["leaf"]); c.line(11, 14, 9, 9, P["leaf_lt"])
    if roasted:
        c.px(8, 6, P["wood_xd"]); c.px(7, 10, P["wood_xd"])
    return done(c)


def rice():
    c = _c()   # a small sack of harvested paddy
    c.ellipse(8, 10, 5, 4.5, P["sand"]); c.rect(5, 4, 6, 4, P["sand"]); c.rect(5, 6, 6, 1, P["krama"])
    c.ellipse(8, 4, 3, 1.2, P["rice_gold"]); c.px(7, 3, lighter(P["rice_gold"], 0.4))
    c.px(10, 11, P["sand_dk"]); c.px(11, 9, P["sand_dk"])
    return done(c)


def bowl(fill, top):
    c = _c()
    c.ellipse(8, 7, 6, 2.5, P[fill]); c.ellipse(7, 6.5, 3, 1.2, P[top])
    c.poly([(2, 8), (14, 8), (11, 13), (5, 13)], P["w2"])
    c.rect(4, 9, 8, 1, P["w3"])
    c.rect(6, 13, 4, 1, P["w4"])
    return done(c)


def seed_bag(col):
    c = _c()
    c.ellipse(8, 10, 5, 4.5, P["sand_lt"]); c.rect(6, 4, 4, 3, P["sand_lt"]); c.rect(6, 6, 4, 1, P["wood_dk"])
    for x, y in ((6, 10), (9, 9), (8, 12), (10, 11)):
        c.px(x, y, P[col])
    return done(c)


def hoe():
    c = _c()
    c.line(3, 14, 11, 4, P["wood"]); c.line(4, 14, 12, 4, P["wood_dk"])
    c.rect(9, 2, 6, 2, P["wood_dk"])                                   # head bound to the handle
    c.rect(12, 4, 3, 5, P["stone"]); c.rect(12, 4, 1, 5, P["stone_lt"]); c.rect(12, 8, 3, 1, P["stone_dk"])   # flat blade
    return done(c)


def axe():
    c = _c()
    c.line(4, 14, 10, 3, P["wood"]); c.line(5, 14, 11, 3, P["wood_dk"])
    c.poly([(8, 2), (14, 1), (14, 8), (9, 6)], P["stone"]); c.line(13, 1, 13, 7, P["stone_lt"])
    return done(c)


def bucket():
    c = _c()
    c.poly([(3, 6), (13, 6), (12, 14), (4, 14)], P["wood"])
    for x in (5, 8, 11):
        c.line(x, 6, x, 13, P["wood_dk"])
    c.rect(3, 8, 10, 1, P["stone_dk"]); c.rect(4, 12, 8, 1, P["stone_dk"])
    c.rect(4, 6, 8, 1, P["w1"])
    c.line(3, 6, 8, 1, P["wood_xd"]); c.line(8, 1, 13, 6, P["wood_xd"])
    return done(c)


def rat_trap():
    c = _c()
    c.rect(2, 8, 12, 6, P["wood_lt"]); c.rect(2, 8, 12, 1, P["wood"]); c.rect(2, 13, 12, 1, P["wood_dk"])
    for x in range(3, 13, 2):
        c.px(x, 10, P["stone_dk"])
    c.line(3, 7, 12, 4, P["stone"]); c.px(10, 11, P["yellow"])
    return done(c)


def clapper():
    c = _c()
    c.rect(4, 3, 3, 11, P["bamboo"]); c.rect(9, 2, 3, 11, P["bamboo_lt"])
    c.rect(4, 8, 3, 1, P["bamboo_dk"]); c.rect(9, 7, 3, 1, P["bamboo_dk"])
    c.rect(5, 12, 6, 2, P["krama"])
    return done(c)


def fish(grilled=False):
    c = _c()
    body, dk = (P["clay"], P["clay_dk"]) if grilled else (P["fish"], P["fish_dk"])
    c.ellipse(7.5, 8, 5.5, 3, body)
    c.poly([(12, 8), (15, 5), (15, 11)], dk)
    c.px(4, 7, P["eye"]); c.rect(5, 9, 6, 1, dk)
    c.px(6, 6, P["fish_lt"] if not grilled else P["thatch_lt"])
    if grilled:
        c.line(1, 13, 14, 2, P["bamboo_dk"])          # skewer
        for x in (6, 9):
            c.line(x, 6, x + 1, 10, P["wood_xd"])
    return done(c)


def trap_icon():
    c = _c()
    c.poly([(3, 4), (12, 3), (14, 13), (5, 14)], P["bamboo_dk"])
    for k in range(4):
        c.line(4 + k * 2, 4, 6 + k * 2, 13, P["bamboo"])
    c.rect(11, 2, 2, 2, P["red"])
    return done(c)


def korko():
    c = bowl("leaf_dk", "leaf_lt")
    c.px(6, 6, P["corn"]); c.px(9, 7, P["fish_lt"]); c.px(8, 5, P["orange"])
    return c


def noodles():
    c = bowl("white", "yellow")
    for x in (5, 7, 9, 11):
        c.px(x, 6, P["cream"])
    c.px(8, 5, P["leaf"]); c.px(10, 6, P["leaf_lt"])
    return c


def prahok():
    c = _c()
    c.ellipse(8, 9.5, 5, 5, P["clay"]); c.rect(5, 3, 6, 3, P["clay"]); c.rect(5, 3, 6, 1, P["clay_dk"])
    c.rect(4, 2, 8, 1, P["wood_dk"])                     # lid
    c.ellipse(6.5, 8, 1.5, 2.5, lighter(P["clay"], 0.25))
    return done(c)


def krama():
    c = _c()
    c.poly([(2, 4), (14, 3), (13, 12), (3, 13)], P["krama"])
    for x in range(3, 14, 3):
        c.line(x, 3, x, 13, P["krama_lt"])
    for y in range(5, 13, 3):
        c.line(2, y, 14, y, P["krama_lt"])
    for x in range(4, 14, 2):
        c.px(x, 14, P["krama"])                          # fringe
    return done(c)


# --- fish and other catches (side view, head to the left) ---------------------------------

def _fish(length, depth, back, belly, tail="fork", barbels=False, stripes=None, dorsal=False, spot=None, y=8):
    """A side-view fish centred in the icon: body ellipse in two tones, tail, eye, fins."""
    c = _c()
    x0 = 8 - length / 2
    c.ellipse(8 - 1, y, length / 2, depth / 2, P[back] if isinstance(back, str) else back)
    c.ellipse(8 - 1, y + depth / 4, length / 2 - 1, depth / 4, P[belly] if isinstance(belly, str) else belly)
    tx = int(x0 + length - 1)
    bk = P[back] if isinstance(back, str) else back
    if tail == "fork":
        c.poly([(tx - 1, y), (tx + 3, y - 3), (tx + 2, y), (tx + 3, y + 3)], darker(bk, 0.15))
    else:
        c.ellipse(tx + 1, y, 2, depth / 2, darker(bk, 0.15))
    if dorsal:   # a long fin along the back
        c.rect(int(x0 + 3), int(y - depth / 2) - 1, int(length - 5), 1, darker(bk, 0.25))
    else:
        c.poly([(7, y - depth / 2), (10, y - depth / 2 - 2), (11, y - depth / 2)], darker(bk, 0.2))
    if stripes:
        for sx in range(int(x0 + 3), int(x0 + length - 2), 2):
            c.px(sx, y - 1, P[stripes]); c.px(sx + 1, y, P[stripes])
    if spot:
        c.px(tx - 2, y, P[spot])
    ex = int(x0 + 2)
    c.px(ex, int(y - 1), P["eye"]); c.px(ex - 1, int(y - 1), P["white"])
    if barbels:
        c.line(int(x0), int(y), int(x0) - 2, int(y) + 3, P["ink"]); c.line(int(x0), int(y) - 1, int(x0) - 3, int(y) - 2, P["ink"])
    c.px(int(x0 + 2), int(y - depth / 4), lighter(bk, 0.35))
    return done(c)


def eel():
    c = _c()
    pts = [(2, 11), (4, 9), (6, 8), (8, 9), (10, 11), (12, 11), (14, 9)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        c.line(x0, y0, x1, y1, P["thatch_xd"]); c.line(x0, y0 + 1, x1, y1 + 1, P["thatch_dk"])
    c.px(2, 10, P["eye"])
    return done(c)


def prawn():
    c = _c()   # giant river prawn: curled body, long blue claws reaching forward
    for i, (x, y, r) in enumerate(((11, 6, 2.4), (12, 8.5, 2.3), (12, 11, 2.1), (10.5, 12.8, 1.8), (8.5, 13.5, 1.5))):
        c.ellipse(x, y, r, r, P["w3"] if i % 2 else P["w2"])
    c.poly([(8, 13), (5, 12), (5, 15)], P["w4"])                       # tail fan
    c.line(9, 6, 3, 5, P["krama_blue"]); c.line(10, 7, 3, 9, P["krama_blue"])   # claws
    c.rect(1, 4, 2, 2, P["w4"]); c.rect(1, 9, 2, 2, P["w4"])
    c.line(10, 4, 6, 1, P["ink"])                                      # feeler
    c.px(10, 5, P["eye"])
    return done(c)


def rod():
    c = _c()
    c.line(2, 14, 13, 2, P["bamboo"]); c.line(3, 14, 14, 2, P["bamboo_dk"])
    for k in (5, 9):
        c.px(2 + k, 14 - k - 1, P["bamboo_lt"])
    c.line(14, 2, 14, 11, P["white"])                                  # the line
    c.rect(13, 11, 2, 2, P["red"])                                     # float
    c.rect(2, 12, 3, 2, P["krama_blue"])                               # grip wrapped in krama
    return done(c)


def amok():
    c = _c()   # fish amok steamed in a banana-leaf cup
    c.poly([(2, 7), (14, 7), (12, 14), (4, 14)], P["leaf"])
    for x in (4, 7, 10, 13):
        c.line(x, 7, x - 1, 13, P["leaf_dk"])
    c.ellipse(8, 7, 5.5, 2, P["corn"]); c.ellipse(7, 6.5, 3, 1, P["gold_lt"])
    c.px(9, 6, P["red"]); c.px(6, 7, P["leaf_lt"])                     # chilli and a leaf on top
    return done(c)


def machu():
    c = bowl("w3", "orange")   # samlor machu: a clear sour soup with fish
    c.px(6, 6, P["fish_lt"]); c.px(9, 6, P["leaf"]); c.px(10, 7, P["yellow"])
    return c


def sickle():
    c = _c()   # the rice sickle: a curved iron blade on a short wooden handle
    c.line(3, 14, 6, 10, P["wood"]); c.line(4, 14, 7, 10, P["wood_dk"])
    for i, (x, y) in enumerate(((7, 9), (8, 7), (9, 5), (10, 4), (12, 3), (13, 4), (14, 6))):
        c.px(x, y, P["stone_lt"] if i < 4 else P["stone"]); c.px(x, y + 1, P["stone_dk"])
    return done(c)


def iron_hoe():
    c = _c()
    c.line(3, 14, 11, 4, P["wood"]); c.line(4, 14, 12, 4, P["wood_dk"])
    c.rect(9, 2, 6, 2, P["stone_dk"])
    c.rect(12, 4, 3, 6, P["buffalo"]); c.rect(12, 4, 1, 6, P["buffalo_lt"]); c.rect(12, 9, 3, 1, P["buffalo_dk"])
    return done(c)


def fine_rod():
    c = _c()   # a springy rattan rod with a silk line
    c.line(2, 14, 13, 1, P["wood_lt"]); c.line(3, 14, 14, 1, P["wood"])
    for k in (3, 6, 9):
        c.px(2 + k, 14 - k - 1, P["wood_dk"])
    c.line(14, 1, 14, 11, P["gold_lt"])
    c.rect(13, 11, 2, 2, P["red"])
    c.rect(2, 12, 3, 2, P["krama_brown"])
    return done(c)


def kerosene_lantern():
    c = _c()
    c.rect(5, 3, 6, 2, P["gold_dk"]); c.line(6, 1, 9, 1, P["gold_dk"]); c.px(5, 2, P["gold_dk"]); c.px(10, 2, P["gold_dk"])
    c.ellipse(8, 9, 3.5, 4, P["fire_lt"]); c.ellipse(8, 9, 2, 2.5, P["yellow"]); c.px(8, 9, P["white"])
    c.line(4, 5, 4, 13, P["gold"]); c.line(11, 5, 11, 13, P["gold"])
    c.rect(4, 13, 8, 2, P["gold_dk"])
    return done(c)


def torch():
    c = _c()   # a chanlos: a stick wrapped in resin-soaked bark, burning at the top
    c.line(5, 14, 9, 7, P["wood_dk"]); c.line(6, 14, 10, 7, P["wood"])
    c.rect(8, 5, 4, 3, P["thatch_dk"]); c.line(8, 6, 11, 6, P["thatch_xd"])
    c.ellipse(10, 3, 2.5, 2.5, P["fire"]); c.ellipse(10, 3, 1.5, 1.5, P["fire_lt"]); c.px(10, 3, P["yellow"])
    return done(c)


def silk_krama():
    c = _c()
    c.poly([(2, 4), (14, 3), (13, 12), (3, 13)], P["purple"])
    for x in range(3, 14, 3):
        c.line(x, 3, x, 13, P["gold_lt"])
    c.line(2, 8, 14, 8, P["gold"])
    for x in range(4, 14, 2):
        c.px(x, 14, P["purple"])
    return done(c)


def carrying_pole():
    c = _c()   # a bamboo pole across the shoulders, a bucket hanging from each end
    c.line(1, 4, 14, 4, P["bamboo"]); c.line(1, 5, 14, 5, P["bamboo_dk"])
    for x in (2, 10):
        c.line(x + 1, 5, x + 1, 8, P["wood_xd"]); c.line(x + 3, 5, x + 3, 8, P["wood_xd"])
        c.poly([(x, 8), (x + 5, 8), (x + 4, 14), (x + 1, 14)], P["wood"])
        c.rect(x + 1, 8, 3, 1, P["w1"])
    return done(c)


def cucumber():
    c = _c()
    c.poly([(3, 11), (11, 3), (13, 5), (5, 13)], P["leaf_dk"])
    c.line(4, 11, 11, 4, P["leaf"]); c.px(6, 10, P["leaf_xl"]); c.px(9, 7, P["leaf_xl"])
    c.px(12, 3, P["yellow"])
    return done(c)


def chili():
    c = _c()
    for x0, y0, x1, y1 in ((4, 4, 9, 13), (8, 3, 12, 12)):
        c.line(x0, y0, x1, y1, P["red"]); c.line(x0 + 1, y0, x1 + 1, y1, P["red"])
        c.px(x0, y0 - 1, P["leaf"]); c.px(x0 + 1, y0 - 1, P["leaf_dk"])
    c.px(6, 7, P["pink"])
    return done(c)


def pumpkin():
    c = _c()
    c.ellipse(8, 9.5, 6, 4.5, P["orange"])
    for x in (5, 8, 11):
        c.line(x, 6, x, 13, P["clay"])
    c.ellipse(6, 8, 1.5, 1, lighter(P["orange"], 0.35))
    c.rect(7, 3, 2, 3, P["leaf_dk"]); c.px(9, 3, P["leaf"])
    return done(c)


def sankya():
    c = _c()   # sankya lapov: pumpkin filled with coconut-egg custard, steamed and sliced
    c.poly([(2, 12), (8, 3), (14, 12)], P["orange"])
    c.poly([(5, 11), (8, 6), (11, 11)], P["cream"])
    c.rect(2, 12, 13, 1, P["clay"]); c.px(8, 7, P["gold_lt"])
    c.ellipse(8, 13.5, 6, 1, P["leaf"])
    return done(c)


def ambok():
    c = _c()   # ambok: young rice, roasted and pounded flat, eaten at the Water Festival
    c.poly([(1, 9), (8, 4), (15, 9), (8, 14)], P["leaf"])                 # banana-leaf plate
    c.ellipse(8, 9, 5, 3, P["leaf_lt"])
    for x, y in ((5, 8), (7, 9), (9, 8), (11, 10), (6, 10), (10, 9), (8, 7)):
        c.px(x, y, P["leaf_xl"]); c.px(x + 1, y, P["bamboo_lt"])
    c.px(9, 10, P["cream"]); c.px(6, 9, P["cream"])                       # flakes of coconut
    return done(c)


def ansom():
    c = _c()   # num ansom: sticky rice wrapped in banana leaf and tied
    c.rect(3, 4, 10, 8, P["leaf"]); c.rect(3, 4, 10, 1, P["leaf_lt"]); c.rect(3, 11, 10, 1, P["leaf_dk"])
    c.ellipse(3, 8, 1.5, 4, P["leaf_dk"]); c.ellipse(13, 8, 1.5, 4, P["leaf_dk"])
    for x in (5, 8, 11):
        c.line(x, 4, x, 11, P["palmleaf"])                                 # bamboo string
    return done(c)


def pratip():
    c = _c()   # a little lotus float with a candle, set on the water at night
    c.ellipse(8, 13, 6, 1.8, P["w2"])
    for x0, h, col in ((2, 5, "pink"), (11, 5, "pink"), (4, 7, "lotus"), (9, 7, "lotus"), (6, 6, "white")):
        c.poly([(x0, 12), (x0 + 1.5, 12 - h), (x0 + 3, 12)], P[col])        # pointed petals
    c.rect(7, 4, 2, 4, P["cream"]); c.px(7, 2, P["fire_lt"]); c.px(7, 3, P["fire"]); c.px(8, 3, P["fire_lt"])
    return done(c)


def honey():
    c = _c()   # a piece of wild honeycomb on a leaf
    c.ellipse(8, 12, 6, 2, P["leaf"]); c.line(3, 12, 13, 12, P["leaf_dk"])
    c.poly([(4, 4), (12, 3), (13, 9), (9, 12), (4, 10)], P["gold"])
    for y in (5, 7, 9):
        for x in range(5 + (y // 2) % 2, 12, 2):
            c.px(x, y, P["gold_dk"])
    c.px(6, 4, P["gold_lt"]); c.px(10, 12, P["fire"]); c.px(10, 13, P["fire"])
    return done(c)


def mushroom():
    c = _c()
    for x, y, w in ((6, 7, 4), (11, 9, 3)):
        c.rect(x - 1, y, 2, 13 - y, P["cream"])
        c.ellipse(x - 0.5, y - 0.5, w, 2.2, P["litter"])
        c.ellipse(x - 1.5, y - 1.5, w * 0.5, 1, P["thatch"])
    return done(c)


def phsit():
    c = bowl("w3", "litter")   # samlor phsit: a clear soup of wild mushrooms and herbs
    c.px(6, 6, P["thatch"]); c.px(9, 7, P["litter_dk"]); c.px(10, 6, P["leaf"]); c.px(7, 7, P["leaf_lt"])
    return c


def palm_sap():
    c = _c()   # fresh sap in a bamboo tube, frothing at the top
    c.rect(5, 3, 6, 11, P["bamboo"]); c.rect(5, 3, 1, 11, P["bamboo_lt"]); c.rect(10, 3, 1, 11, P["bamboo_dk"])
    c.rect(5, 8, 6, 1, P["bamboo_dk"])
    c.ellipse(8, 3, 3, 1.2, P["cream"]); c.px(7, 2, P["white"])
    return done(c)


def palm_sugar():
    c = _c()   # round cakes of palm sugar on a palm leaf
    c.ellipse(8, 11, 7, 2.5, P["palmleaf"]); c.line(2, 11, 14, 11, P["palmleaf_dk"])
    for x, y in ((5, 8), (10, 8), (8, 5)):
        c.ellipse(x, y, 3, 2.2, P["litter"]); c.ellipse(x - 0.5, y - 0.5, 1.6, 1, P["thatch"])
    return done(c)


def plae_ai():
    c = _c()   # num plae ai: sticky-rice balls hiding melted palm sugar, with grated coconut
    c.ellipse(8, 11, 7, 2.5, P["leaf"]); c.line(2, 11, 14, 11, P["leaf_dk"])
    for x, y in ((5, 8), (10, 8), (8, 5)):
        c.ellipse(x, y, 2.6, 2.3, P["cream"]); c.px(x - 1, y - 1, P["white"]); c.px(x + 1, y, P["sand_dk"])
    return done(c)


def frog_icon():
    c = _c()
    c.ellipse(8, 10, 5, 3.5, P["leaf"]); c.ellipse(7, 9, 2.5, 1.5, P["leaf_lt"])
    c.px(5, 7, P["leaf_dk"]); c.px(11, 7, P["leaf_dk"]); c.px(5, 6, P["yellow"]); c.px(11, 6, P["yellow"])
    c.rect(2, 12, 3, 1, P["leaf_dk"]); c.rect(12, 12, 3, 1, P["leaf_dk"])
    return done(c)


def kang_kep():
    c = _c()   # kang kep ang: frogs stuffed with lemongrass paste, grilled on bamboo skewers
    c.line(2, 14, 14, 2, P["bamboo_dk"])
    for x, y in ((5, 10), (9, 6)):
        c.ellipse(x, y, 3, 2.2, P["wood"]); c.px(x - 1, y - 1, P["wood_lt"]); c.px(x + 1, y, P["wood_dk"])
    c.px(12, 11, P["leaf"]); c.px(13, 12, P["leaf_lt"])
    return done(c)


def from_object(build):
    """A yard decoration's icon: its world sprite fitted into 16x16."""
    def make():
        src = build()
        c = _c()
        sx, sy = max(1, (src.w + 15) // 16), max(1, (src.h + 15) // 16)
        k = max(sx, sy)
        ox, oy = (16 - src.w // k) // 2, 16 - src.h // k
        for y in range(0, src.h - src.h % k, k):
            for x in range(0, src.w - src.w % k, k):
                col = src.p[y][x]
                if col is not None:
                    c.px(ox + x // k, oy + y // k, col)
        return c
    return make


FISH = {
    "trey_riel": lambda: _fish(9, 4, "fish", "fish_lt", spot="ink"),
    "trey_kranh": lambda: _fish(10, 6, "leaf_dk", "palmleaf", tail="round", spot="ink"),
    "trey_chpin": lambda: _fish(11, 7, "stone", "fish_lt", stripes=None),
    "trey_ros": lambda: _fish(13, 5, "wood_xd", "stone_lt", tail="round", stripes="ink", dorsal=True),
    "trey_andaeng": lambda: _fish(13, 4, "trunk", "trunk_dk", tail="round", barbels=True, dorsal=True),
    "trey_kanchos": lambda: _fish(11, 4, "stone_dk", "stone_lt", barbels=True, stripes="ink"),
    "antong": eel,
    "bangkear": prawn,
    "trey_chhdau": lambda: _fish(14, 6, "buffalo_dk", "stone", tail="round", stripes="orange", dorsal=True),
    "trey_pra": lambda: _fish(13, 5, "buffalo", "fish_lt", barbels=True),
    "trey_kol_raing": lambda: _fish(13, 9, "stone_dk", "fish_lt", stripes=None),
    "trey_reach": lambda: _fish(14, 7, "buffalo_dk", "white", tail="fork"),
}


ICONS = {
    "fish": fish, "grilled_fish": lambda: fish(True), "fish_trap": trap_icon, "samlor_korko": korko,
    "num_banh_chok": noodles, "prahok": prahok, "krama": krama,
    "wood": wood, "stone": stone, "fibre": fibre, "bamboo": bamboo, "wild_fruit": fruit, "egg": egg,
    "herb": herb, "water_spinach": spinach, "corn": corn, "roasted_corn": lambda: corn(True), "rice": rice,
    "bowl_of_rice": lambda: bowl("white", "cream"), "spinach_soup": lambda: bowl("leaf", "leaf_lt"),
    "rice_seed": lambda: seed_bag("rice_gold_dk"), "spinach_seed": lambda: seed_bag("leaf_dk"),
    "corn_seed": lambda: seed_bag("corn_dk"), "hoe": hoe, "axe": axe, "bucket": bucket,
    "rat_trap": rat_trap, "clapper": clapper,
    "fishing_rod": rod, "fish_amok": amok, "samlor_machu": machu,
    "ambok": ambok, "num_ansom": ansom, "pratip": pratip,
    "flower_pots": from_object(objects.flower_pots), "hanging_lantern": from_object(objects.hanging_lantern),
    "bench": from_object(objects.bench), "lotus_jar": from_object(objects.lotus_jar),
    "bougainvillea": from_object(objects.bougainvillea),
    "carrying_pole": carrying_pole, "sickle": sickle, "iron_hoe": iron_hoe, "fine_rod": fine_rod,
    "kerosene_lantern": kerosene_lantern, "silk_krama": silk_krama, "torch": torch, "cucumber": cucumber, "chili": chili, "pumpkin": pumpkin, "sankya_lapov": sankya,
    "cucumber_seed": lambda: seed_bag("leaf"), "chili_seed": lambda: seed_bag("red"),
    "pumpkin_seed": lambda: seed_bag("orange"),
    "wild_honey": honey, "mushroom": mushroom, "samlor_phsit": phsit,
    "palm_sap": palm_sap, "palm_sugar": palm_sugar, "num_plae_ai": plae_ai,
    "ox_cart": from_object(objects.ox_cart),
    "frog": frog_icon, "kang_kep_ang": kang_kep,
    **FISH,
}


def build_all(save, out):
    for name, fn in ICONS.items():
        save(f"{out}/{name}.png", fn())
