"""UI kit: lacquer-and-gold panels with kbach ornaments, buttons, slots, the
palm-leaf manuscript panel, HUD icons and character portraits for dialogue."""
import math
from pixel import Canvas, darker, lighter, hexc
from palette import P, CLOTHES

SPIRAL = [   # kbach "snail shell" spiral for panel corners (g = gold, G = light gold)
    "..ggg...",
    ".g...g..",
    "g..G..g.",
    "g.G.g.g.",
    "g.g...g.",
    ".g.ggg..",
    "..g.....",
    "...gg...",
]


def _corner(c, x, y, flipx=False, flipy=False):
    for j, row in enumerate(SPIRAL[::-1] if flipy else SPIRAL):
        for i, ch in enumerate(row[::-1] if flipx else row):
            if ch != ".":
                c.px(x + i, y + j, P["gold_lt"] if ch == "G" else P["gold"])


def panel():
    """48x48 nine-slice: dark lacquer, double gold frame, spiral corners (margin 11)."""
    c = Canvas(48, 48)
    c.rect(0, 0, 48, 48, P["lacquer"])
    c.rect(2, 2, 44, 6, P["lacquer_lt"])          # soft light along the top
    c.rect(2, 2, 44, 1, lighter(P["lacquer_lt"], 0.1))
    for k, col in ((0, P["gold_dk"]), (1, P["gold"]), (2, P["lacquer_dk"])):
        c.rect(k, k, 48 - 2 * k, 1, col); c.rect(k, 47 - k, 48 - 2 * k, 1, col)
        c.rect(k, k, 1, 48 - 2 * k, col); c.rect(47 - k, k, 1, 48 - 2 * k, col)
    for k in (4,):   # thin inner line
        c.rect(k + 6, k, 48 - 2 * (k + 6), 1, P["gold_dk"]); c.rect(k + 6, 47 - k, 48 - 2 * (k + 6), 1, P["gold_dk"])
        c.rect(k, k + 6, 1, 48 - 2 * (k + 6), P["gold_dk"]); c.rect(47 - k, k + 6, 1, 48 - 2 * (k + 6), P["gold_dk"])
    _corner(c, 1, 1)
    _corner(c, 39, 1, flipx=True)
    _corner(c, 1, 39, flipy=True)
    _corner(c, 39, 39, flipx=True, flipy=True)
    return c


def leaf_panel():
    """Palm-leaf manuscript (sleuk rith) strip: cream leaf, ruled lines, binding holes (margin 8)."""
    c = Canvas(32, 24)
    c.rect(0, 1, 32, 22, P["palmleaf"])
    c.rect(0, 1, 32, 2, lighter(P["palmleaf"], 0.35))
    c.rect(0, 21, 32, 2, P["palmleaf_dk"])
    c.rect(0, 0, 32, 1, P["wood_dk"]); c.rect(0, 23, 32, 1, P["wood_dk"])
    c.rect(0, 0, 1, 24, P["wood_dk"]); c.rect(31, 0, 1, 24, P["wood_dk"])
    return c


def button(state):
    """32x16 nine-slice carved-wood button (margin 5)."""
    base = {"normal": P["wood"], "hover": P["wood_lt"], "pressed": P["wood_dk"], "disabled": P["stone_dk"]}[state]
    trim = P["gold"] if state != "disabled" else P["stone"]
    c = Canvas(32, 16)
    c.rect(1, 1, 30, 14, base)
    if state != "pressed":
        c.rect(2, 2, 28, 3, lighter(base, 0.18))
        c.rect(1, 13, 30, 2, darker(base, 0.25))
    else:
        c.rect(1, 1, 30, 2, darker(base, 0.25))
    c.rect(1, 0, 30, 1, trim); c.rect(1, 15, 30, 1, darker(trim, 0.4))
    c.rect(0, 1, 1, 14, trim); c.rect(31, 1, 1, 14, darker(trim, 0.3))
    return c


def slot(selected):
    c = Canvas(20, 20)
    c.rect(0, 0, 20, 20, P["gold"] if selected else P["gold_dk"])
    c.rect(1, 1, 18, 18, P["lacquer_dk"])
    c.rect(2, 2, 16, 16, P["lacquer"] if not selected else P["lacquer_lt"])
    if selected:
        c.rect(1, 1, 18, 1, P["gold_lt"])
    return c


def divider():
    """Kbach divider: a lotus bud with flame scrolls to each side."""
    c = Canvas(96, 9)
    c.rect(4, 4, 88, 1, P["gold_dk"])
    for side in (-1, 1):
        for k in range(3):
            x = 48 + side * (10 + k * 10)
            c.px(x, 3, P["gold"]); c.px(x + side, 2, P["gold"]); c.px(x + 2 * side, 2, P["gold_lt"])
            c.px(x, 5, P["gold"]); c.px(x + side, 6, P["gold"])
    c.poly([(44, 4.5), (48, 0), (52, 4.5), (48, 9)], P["gold"])         # lotus bud
    c.poly([(46, 4.5), (48, 2), (50, 4.5), (48, 7)], P["gold_lt"])
    return c


def round_button(pressed=False, size=40):
    """Round lacquer button with a gold ring, for touch controls and HUD shortcuts."""
    c = Canvas(size, size)
    r = size / 2
    c.ellipse(r, r, r - 0.5, r - 0.5, P["gold_dk"])
    c.ellipse(r, r, r - 1.5, r - 1.5, P["gold"])
    c.ellipse(r, r, r - 3, r - 3, P["lacquer_dk"] if pressed else P["lacquer"])
    if not pressed:   # soft light on the upper-left
        c.ellipse(r - r * 0.25, r - r * 0.3, r * 0.45, r * 0.3, P["lacquer_lt"])
    return c


def ic_hand():
    c = Canvas(16, 16)   # open hand: "use / act"
    c.rect(4, 7, 8, 7, P["skin"])
    for i, x in enumerate((4, 6, 8, 10)):
        c.rect(x, 2 + (1 if i in (0, 3) else 0), 2, 6, P["skin"])
    c.line(12, 9, 14, 6, P["skin"]); c.px(13, 6, P["skin"])
    c.rect(4, 13, 8, 1, P["skin_sh"])
    c.outline(P["ink"]); return c


def ic_close():
    c = Canvas(12, 12)
    c.line(2, 2, 9, 9, P["cream"]); c.line(3, 2, 9, 8, P["cream"])
    c.line(9, 2, 2, 9, P["cream"]); c.line(9, 3, 3, 9, P["cream"])
    c.outline(P["ink"]); return c


def ic_swap():
    c = Canvas(16, 16)   # two arrows: "change held item"
    c.rect(3, 5, 9, 2, P["cream"]); c.poly([(11, 3), (14, 6), (11, 9)], P["cream"])
    c.rect(4, 10, 9, 2, P["gold_lt"]); c.poly([(5, 8), (2, 11), (5, 14)], P["gold_lt"])
    c.outline(P["ink"]); return c


# --- HUD icons (12x12) -------------------------------------------------------------

def _i():
    return Canvas(12, 12)


def ic_hunger():
    c = _i()
    c.ellipse(6, 4.5, 4, 2, P["white"]); c.px(4, 3, P["cream"])
    c.poly([(1, 5), (11, 5), (9, 10), (3, 10)], P["w2"]); c.rect(3, 6, 6, 1, P["w3"])
    c.outline(P["ink"]); return c


def ic_energy():
    c = _i()   # the sun: Dara's working day
    c.ellipse(6, 6, 3, 3, P["yellow"])
    for a in range(8):
        ang = a * math.pi / 4
        c.px(6 + int(round(math.cos(ang) * 5)), 6 + int(round(math.sin(ang) * 5)), P["orange"])
    c.outline(P["ink"]); return c


def ic_health():
    c = _i()
    c.ellipse(4, 5, 2.5, 2.5, P["red"]); c.ellipse(8, 5, 2.5, 2.5, P["red"])
    c.poly([(1.5, 5.5), (10.5, 5.5), (6, 10.5)], P["red"]); c.px(3, 4, P["pink"])
    c.outline(P["ink"]); return c


def ic_coin():
    c = _i()   # Indochina-era coin with a centre hole
    c.ellipse(6, 6, 5, 5, P["gold"]); c.ellipse(5, 5, 3, 3, P["gold_lt"])
    for (x, y) in ((5, 5), (6, 5), (5, 6), (6, 6)):
        c.p[y][x] = None
    c.outline(P["ink"]); return c


def ic_heart(full=True):
    c = _i()   # friendship hearts
    col = P["red"] if full else P["lacquer_lt"]
    c.stamp([".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."],
            {"X": col}, 1, 2)
    c.px(2, 3, P["pink"] if full else P["lacquer"]); c.px(3, 3, P["pink"] if full else P["lacquer"])
    c.outline(P["ink"]); return c


def ic_gift():
    c = _i()   # a gift wrapped in a krama, tied on top
    c.rect(2, 5, 8, 6, P["krama_blue"]); c.rect(2, 5, 8, 1, P["krama_lt"])
    for x in (4, 7):
        c.rect(x, 5, 1, 6, P["krama_lt"])
    c.ellipse(4.5, 3.5, 1.6, 1.4, P["krama_blue"]); c.ellipse(7.5, 3.5, 1.6, 1.4, P["krama_blue"])
    c.outline(P["ink"]); return c


def ic_board():
    c = _i()   # the sala board with palm-leaf notes
    c.rect(1, 2, 10, 7, P["wood"]); c.rect(1, 2, 10, 1, P["wood_lt"])
    c.rect(2, 3, 3, 4, P["palmleaf"]); c.rect(6, 4, 4, 3, P["palmleaf"]); c.px(3, 4, P["wood_dk"]); c.px(8, 5, P["wood_dk"])
    c.rect(2, 9, 1, 3, P["wood_dk"]); c.rect(9, 9, 1, 3, P["wood_dk"])
    c.outline(P["ink"]); return c


def ic_moon():
    c = _i()
    c.ellipse(6, 6, 4.5, 4.5, P["cream"])
    for y in range(12):
        for x in range(12):
            if (x + 0.5 - 8.5) ** 2 + (y + 0.5 - 4.5) ** 2 < 11:
                c.p[y][x] = None
    c.outline(P["ink"]); return c


def moon_phase(k):
    """The moon in 8 phases (0 new, 4 full); waxing lit on the right, waning on the left."""
    c = _i()
    lit_frac = (1 - __import__("math").cos(__import__("math").tau * k / 8)) / 2
    for y in range(12):
        for x in range(12):
            dx, dy = (x + 0.5 - 6) / 4.6, (y + 0.5 - 6) / 4.6
            if dx * dx + dy * dy > 1:
                continue
            half = (1 - dy * dy) ** 0.5            # the disc's half-width on this row
            edge = half * (1 - 2 * lit_frac)          # the terminator
            lit = dx > edge if k <= 4 else -dx > edge
            c.px(x, y, P["cream"] if lit else P["lacquer_lt"])
    c.outline(P["ink"]); return c


def ic_map():
    c = _i()   # a folded paper map with a red mark
    c.poly([(1, 2), (4, 1), (8, 2), (11, 1), (11, 10), (8, 11), (4, 10), (1, 11)], P["cream"])
    c.line(4, 1, 4, 10, P["sand_dk"]); c.line(8, 2, 8, 11, P["sand_dk"])
    c.line(2, 7, 6, 5, P["w2"]); c.px(9, 5, P["red"]); c.px(10, 5, P["red"]); c.px(9, 6, P["red"])
    c.outline(P["ink"]); return c


def ic_calendar():
    c = _i()   # a page with rings and a marked day
    c.rect(1, 2, 10, 9, P["cream"]); c.rect(1, 2, 10, 3, P["red"])
    c.px(3, 1, P["ink"]); c.px(8, 1, P["ink"])
    for y in (6, 8):
        for x in (3, 5, 7, 9):
            c.px(x, y, P["sand_dk"])
    c.px(7, 8, P["red"])
    c.outline(P["ink"]); return c


def ic_book():
    c = _i()   # a palm-leaf guide book, bound with cord
    c.rect(1, 3, 10, 7, P["palmleaf"]); c.rect(1, 3, 10, 1, P["palmleaf_dk"]); c.rect(1, 9, 10, 1, P["palmleaf_dk"])
    for y in (5, 7):
        c.line(3, y, 9, y, P["wood_dk"])
    c.px(6, 2, P["red"]); c.px(6, 10, P["red"])
    c.outline(P["ink"]); return c


def ic_camera():
    c = _i()   # a box camera
    c.rect(1, 3, 10, 7, P["lacquer_lt"]); c.rect(2, 2, 3, 1, P["lacquer_lt"])
    c.ellipse(6, 6.5, 2.6, 2.6, P["stone_dk"]); c.ellipse(6, 6.5, 1.4, 1.4, P["w4"]); c.px(5, 6, P["white"])
    c.px(9, 4, P["gold"])
    c.outline(P["ink"]); return c


def ic_gear():
    c = _i()   # a cog wheel
    import math as _m
    for k in range(8):
        a = _m.tau * k / 8
        c.rect(int(round(6 + _m.cos(a) * 4.5)) - 1, int(round(6 + _m.sin(a) * 4.5)) - 1, 2, 2, P["stone"])
    c.ellipse(6, 6, 3.6, 3.6, P["stone"]); c.ellipse(6, 6, 1.4, 1.4, P["lacquer"])
    c.px(4, 4, P["stone_lt"])
    c.outline(P["ink"]); return c


def ic_rain():
    c = _i()
    c.ellipse(6, 4, 4.5, 2.5, P["stone_lt"]); c.ellipse(4, 4, 2.5, 2.5, P["stone_lt"])
    for x in (3, 6, 9):
        c.px(x, 8, P["w1"]); c.px(x - 1, 10, P["w1"])
    c.outline(P["ink"]); return c


def ic_wet():
    c = _i()   # rice seedling and a drop: wet season
    c.line(5, 10, 5, 4, P["leaf"]); c.line(5, 6, 2, 3, P["leaf_lt"]); c.line(5, 7, 8, 4, P["leaf"])
    c.ellipse(9, 8, 1.6, 2, P["w1"])
    c.outline(P["ink"]); return c


def ic_dry():
    c = _i()   # golden stubble under a hot sun: dry season
    c.ellipse(8, 3.5, 2.5, 2.5, P["orange"])
    for x in (2, 4, 6):
        c.line(x, 10, x, 6, P["thatch"])
    c.outline(P["ink"]); return c


def ic_bag():
    c = _i()
    c.ellipse(6, 7.5, 4.5, 3.5, P["krama_blue"]); c.rect(4, 2, 4, 3, P["krama_blue"])
    c.rect(4, 4, 4, 1, P["krama_lt"]); c.px(5, 7, P["krama_lt"]); c.px(7, 8, P["krama_lt"])
    c.outline(P["ink"]); return c


def ic_craft():
    c = _i()   # hammer and chisel
    c.line(2, 10, 8, 4, P["wood"]); c.rect(7, 1, 4, 3, P["stone"])
    c.line(4, 2, 9, 9, P["stone_dk"])
    c.outline(P["ink"]); return c


def ic_menu():
    c = _i()   # lotus flower
    c.poly([(6, 1), (8, 6), (6, 9), (4, 6)], P["lotus"])
    c.poly([(1, 5), (5, 8), (6, 10), (3, 9)], P["pink"])
    c.poly([(11, 5), (7, 8), (6, 10), (9, 9)], P["pink"])
    c.rect(3, 10, 6, 1, P["leaf"])
    c.outline(P["ink"]); return c


def ic_scroll():
    c = _i()
    c.rect(2, 3, 8, 6, P["palmleaf"]); c.rect(3, 5, 6, 1, P["palmleaf_dk"]); c.rect(3, 7, 4, 1, P["palmleaf_dk"])
    c.rect(1, 2, 1, 8, P["wood_dk"]); c.rect(10, 2, 1, 8, P["wood_dk"])
    c.outline(P["ink"]); return c


# --- portraits (40x40 busts) -----------------------------------------------------------

PORTRAIT = {   # hair style, extra, hair colour key
    "dara": ("short", None), "dara_child": ("short", None), "grandma": ("bun", "wrinkles"),
    "mother": ("bun", None), "father": ("short", "wrap"), "trader": ("bun", "earrings"),
    "mekhum": ("short", "cap"), "vannak": ("short", None), "ta_mao": ("short", "beard"),
    "chanthy": ("bun", "flower"), "kid_boy": ("short", None), "kid_girl": ("long", None),
    "phalla": ("bun", "earrings"), "sok": ("short", "wrap"), "sreymom": ("bun", None), "pich": ("long", "flower"),
    "bora": ("short", None), "monk": ("shaved", None),
    "chea": ("short", "beard"), "nary": ("bun", None), "rith": ("short", "wrap"), "mealea": ("bun", "earrings"),
    "samnang": ("short", None),
    "kosal": ("short", "wrap"), "sophea": ("bun", "earrings"), "lim": ("short", "cap"),
    "heng": ("short", "wrap"),
}
GREY = {"grandma", "ta_mao", "chea"}
KRAMA_NECK = {"dara": "krama_blue", "father": "krama_brown", "ta_mao": "krama_blue", "dara_child": "krama_blue",
              "sok": "krama_blue", "bora": "krama_blue", "chea": "krama_brown", "rith": "krama_blue",
              "samnang": "krama_blue"}


def portrait(who, happy=False):
    """A villager's head and shoulders for the dialogue box; `happy`: smiling eyes and a grin."""
    c = Canvas(40, 40)
    cl = CLOTHES["dara" if who == "dara_child" else who]
    shirt, shirt_sh = hexc(cl[0]), hexc(cl[1])
    hair = P["grey"] if who in GREY else P["hair"]
    hair_hl = P["grey_hl"] if who in GREY else P["hair_hl"]
    style, extra = PORTRAIT[who]
    child = who in ("dara_child", "kid_boy", "kid_girl", "pich", "bora", "samnang")
    hx, hy, rx, ry = 20, 19 if not child else 21, 9 if not child else 9.5, 10 if not child else 9.5
    # shoulders and clothes
    c.ellipse(20, 40, 16, 9, shirt)
    c.ellipse(26, 41, 9, 7, shirt_sh)
    if who in KRAMA_NECK:
        for x in range(9, 32):
            c.px(x, 32 + (1 if 13 < x < 27 else 0), P[KRAMA_NECK[who]] if x % 2 == 0 else P["krama_lt"])
            c.px(x, 33 + (1 if 13 < x < 27 else 0), P[KRAMA_NECK[who]] if x % 2 else P["krama_lt"])
    if extra == "cap":
        for y in range(33, 40, 2):
            c.px(20, y, P["gold"])
    c.rect(17, 27, 6, 5, P["skin_sh"])                      # neck
    # back hair (long styles)
    if style in ("bun", "long"):
        c.ellipse(hx, hy + 2, rx + 1.5, ry + 1, hair)
    # face
    c.ellipse(hx, hy, rx, ry, P["skin"])
    for y in range(40):
        for x in range(40):
            if c.p[y][x] == P["skin"] and x > hx + 4 and (x - hx) ** 2 / rx ** 2 + (y - hy) ** 2 / ry ** 2 > 0.55:
                c.p[y][x] = P["skin_sh"]                     # shade on the right cheek
    c.px(hx - rx, hy + 1, P["skin_sh"]); c.px(hx + rx - 1, hy + 1, P["skin_sh"])   # ears
    # eyes, brows, nose, mouth, blush
    ey = hy + 1
    for ex in (hx - 4, hx + 3):
        if happy:   # eyes creased shut in a smile
            c.px(ex - 1, ey + 1, P["eye"]); c.px(ex, ey, P["eye"]); c.px(ex + 1, ey, P["eye"]); c.px(ex + 2, ey + 1, P["eye"])
        else:
            c.rect(ex, ey, 2, 2, P["eye"]); c.px(ex, ey, P["white"])
        c.rect(ex - 1, ey - 2 - (1 if happy else 0), 3, 1, hair if who not in GREY else P["grey_hl"])
    c.px(hx, ey + 3, P["skin_sh"])
    if happy:   # a wide grin, rosier cheeks
        c.rect(hx - 2, ey + 5, 5, 1, darker(P["blush"], 0.35)); c.px(hx - 3, ey + 4, darker(P["blush"], 0.35))
        c.px(hx + 3, ey + 4, darker(P["blush"], 0.35)); c.rect(hx - 1, ey + 6, 3, 1, P["blush"])
        c.rect(hx - 7, ey + 3, 3, 1, P["blush"]); c.rect(hx + 5, ey + 3, 3, 1, P["blush"])
    else:
        c.rect(hx - 1, ey + 5, 3, 1, darker(P["blush"], 0.2))
        c.rect(hx - 7, ey + 3, 2, 1, P["blush"]); c.rect(hx + 5, ey + 3, 2, 1, P["blush"])
    # hair on top (a monk's head is shaved: just a faint shadow)
    top = hy - ry
    if style == "shaved":
        c.ellipse(hx, top + 4, rx - 0.5, 4, P["skin_sh"])
        c.ellipse(hx - 2, top + 3, 3, 1.5, P["skin"])
        c.outline(P["ink"])
        return c
    c.ellipse(hx, top + 4, rx + 0.5, 5, hair)
    c.ellipse(hx - 3, top + 2, 4, 2, hair_hl)
    for x in range(int(hx - rx) + 1, int(hx + rx)):     # fringe
        if x % 3 != 1:
            c.px(x, int(top + 8), hair)
    if style == "bun":
        c.ellipse(hx, top - 1, 4, 3, hair); c.px(hx - 1, top - 2, hair_hl)
    if extra == "wrap":   # krama head-wrap
        for y in range(int(top), int(top) + 5):
            for x in range(int(hx - rx), int(hx + rx) + 1):
                if c.get(x, y) in (hair, hair_hl):
                    c.px(x, y, P["krama_brown"] if (x + y) % 2 else P["krama_lt"])
    if extra == "cap":
        c.rect(int(hx - rx), int(top), int(2 * rx) + 1, 5, hexc("2c3550"))
        c.rect(int(hx - rx), int(top) + 4, int(2 * rx) + 1, 1, P["gold"])
    if extra == "wrinkles":
        c.px(hx - 6, ey + 1, P["skin_sh"]); c.px(hx + 6, ey + 1, P["skin_sh"]); c.px(hx - 2, ey + 6, P["skin_sh"])
    if extra == "beard":
        for x in range(hx - 3, hx + 4, 2):
            c.px(x, ey + 7, P["grey_hl"])
    if extra == "earrings":
        c.px(int(hx - rx), hy + 3, P["gold"]); c.px(int(hx + rx) - 1, hy + 3, P["gold"])
    if extra == "flower":
        c.ellipse(hx + 6, top + 2, 2, 2, P["pink"]); c.px(hx + 6, int(top) + 2, P["yellow"])
    c.outline(P["ink"])
    return c


def app_icon():
    """64x64 launcher icon: Dara's portrait on a lacquer tile with a gold kbach frame and rice stalks."""
    c = Canvas(64, 64)
    for y in range(64):
        for x in range(64):
            # rounded square: cut the corners
            dx, dy = min(x, 63 - x), min(y, 63 - y)
            if dx + dy < 6:
                continue
            c.px(x, y, P["lacquer"])
    for i in range(2, 62):
        for (x, y) in ((i, 2), (i, 61), (2, i), (61, i)):
            if min(x, 63 - x) + min(y, 63 - y) >= 7:
                c.px(x, y, P["gold"])
    for y in range(5, 40):                                             # dusk sky
        c.rect(4, y, 56, 1, P["lacquer_lt"] if y > 22 else P["lacquer"])
    c.ellipse(46, 14, 5, 5, P["gold"])                                 # the setting sun
    for cx, top, half in ((32, 7, 7), (19, 15, 5), (45, 15, 5)):       # Angkor-style towers
        for y in range(top, 40):
            w = min(half, 1 + (y - top) // 2)
            c.rect(cx - w, y, 2 * w + 1, 1, P["sandstone_dk"] if (y - top) % 4 == 3 else P["sandstone"])
    c.rect(10, 34, 44, 6, P["sandstone_dk"])
    for y in range(40, 60):
        c.rect(4, y, 56, 1, P["paddy"] if y % 2 else P["paddy_dk"])   # flooded paddy at the bottom
    for x in (8, 13, 50, 55):                                          # rice stalks
        c.rect(x, 30, 1, 14, P["leaf"])
        c.ellipse(x + 1, 30, 1.5, 2.5, P["rice_gold"])
    p = portrait("dara")
    for y in range(p.h):
        for x in range(p.w):
            if p.p[y][x] is not None:
                c.px(12 + x, 18 + y, p.p[y][x])
    c.outline(P["ink"])
    return c


def scaled(c, s):
    """Nearest-neighbour upscale, so launchers get crisp pixels instead of blur."""
    big = Canvas(c.w * s, c.h * s)
    for y in range(c.h):
        for x in range(c.w):
            if c.p[y][x] is not None:
                big.rect(x * s, y * s, s, s, c.p[y][x])
    return big


def build_all(save, out):
    save(f"{out}/panel.png", panel())
    save(f"{out}/leaf_panel.png", leaf_panel())
    for st in ("normal", "hover", "pressed", "disabled"):
        save(f"{out}/button_{st}.png", button(st))
    save(f"{out}/slot.png", slot(False))
    save(f"{out}/slot_selected.png", slot(True))
    save(f"{out}/divider.png", divider())
    save(f"{out}/round.png", round_button(False))
    save(f"{out}/round_pressed.png", round_button(True))
    save(f"{out}/icon_hand.png", ic_hand())
    save(f"{out}/icon_swap.png", ic_swap())
    save(f"{out}/icon_close.png", ic_close())
    for name, fn in [("hunger", ic_hunger), ("energy", ic_energy), ("health", ic_health), ("coin", ic_coin),
                     ("moon", ic_moon), ("rain", ic_rain), ("wet", ic_wet), ("dry", ic_dry), ("bag", ic_bag),
                     ("craft", ic_craft), ("menu", ic_menu), ("scroll", ic_scroll), ("heart", ic_heart),
                     ("heart_empty", lambda: ic_heart(False)), ("gift", ic_gift), ("board", ic_board),
                     ("map", ic_map), ("calendar", ic_calendar), ("book", ic_book), ("camera", ic_camera),
                     ("gear", ic_gear)]:
        save(f"{out}/icon_{name}.png", fn())
    for k in range(8):
        save(f"{out}/moon_{k}.png", moon_phase(k))
    for who in PORTRAIT:
        save(f"{out}/portrait_{who}.png", portrait(who))
        save(f"{out}/portrait_{who}_happy.png", portrait(who, happy=True))
