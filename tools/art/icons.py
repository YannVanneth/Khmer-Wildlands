"""16x16 item icons (shown at 1x-2x in menus and in Dara's hand)."""
from pixel import Canvas, lighter, darker
from palette import P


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


ICONS = {
    "fish": fish, "grilled_fish": lambda: fish(True), "fish_trap": trap_icon, "samlor_korko": korko,
    "num_banh_chok": noodles, "prahok": prahok, "krama": krama,
    "wood": wood, "stone": stone, "fibre": fibre, "bamboo": bamboo, "wild_fruit": fruit, "egg": egg,
    "herb": herb, "water_spinach": spinach, "corn": corn, "roasted_corn": lambda: corn(True), "rice": rice,
    "bowl_of_rice": lambda: bowl("white", "cream"), "spinach_soup": lambda: bowl("leaf", "leaf_lt"),
    "rice_seed": lambda: seed_bag("rice_gold_dk"), "spinach_seed": lambda: seed_bag("leaf_dk"),
    "corn_seed": lambda: seed_bag("corn_dk"), "hoe": hoe, "axe": axe, "bucket": bucket,
    "rat_trap": rat_trap, "clapper": clapper,
}


def build_all(save, out):
    for name, fn in ICONS.items():
        save(f"{out}/{name}.png", fn())
