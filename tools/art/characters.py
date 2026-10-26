"""Chibi villagers: 16x28 frames, feet on row 26, 4 walk frames x 3 directions, and a
fifth frame per row standing with the eyes shut (a blink)
(rows: down, up, side-facing-right; the game flips side frames for left)."""
from pixel import Canvas, hexc
from palette import P, CLOTHES

FRAME_W, FRAME_H, FEET = 16, 28, 26

FACE_KEY = {"s": P["skin"], "S": P["skin_sh"], "e": P["eye"], "b": P["blush"]}

# 10x11 head maps; the face sits on rows 2..10 (rows 0-1 are for buns/caps).
HEADS = {
    ("short", "down"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhsshhsshh",
        "hssssssssh", "ssessssesS", "sbssssssbS", ".sssssssS."],
    ("short", "up"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhhhhhhhhh",
        "hhhhhhhhhh", "hhhhhhhhhh", ".hhhhhhhh.", "..sssssS.."],
    ("short", "side"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhhhhhssss",
        "hhhhssssss", "hhhsssseSs", ".hhssssbs.", "..sssssS.."],
    ("long", "down"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhsshhsshh",
        "hssssssssh", "hsessssesh", "hbssssssbh", ".hsssssSh."],
    ("long", "up"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhhhhhhhhh",
        "hhhhhhhhhh", "hhhhhhhhhh", "hhhhhhhhhh", ".hhhhhhhh."],
    ("long", "side"): ["..........", "..........",
        "..hhhhhh..", ".hHHhhhhh.", "hHhhhhhhhh", "hhhhhhhhhh", "hhhhhhssss",
        "hhhhssssss", "hhhsssseSs", "hhhssssbs.", ".hhssssS.."],
}

HEADS[("shaved", "down")] = ["..........", "..........",
    "..SSSSSS..", ".SssssssS.", "SssssssssS", "ssssssssss", "ssssssssss",
    "ssssssssss", "ssessssesS", "ssssssssSS", ".sssssssS."]
HEADS[("shaved", "up")] = ["..........", "..........",
    "..SSSSSS..", ".SssssssS.", "SssssssssS", "ssssssssss", "ssssssssss",
    "ssssssssss", "ssssssssss", ".ssssssss.", "..sssssS.."]
HEADS[("shaved", "side")] = ["..........", "..........",
    "..SSSSSS..", ".SssssssS.", "SssssssssS", "ssssssssss", "ssssssssss",
    "ssssssssss", "sssssseSss", ".ssssssss.", "..sssssS.."]

BUN = {"down": ["...hhhh...", "..hHhhhh.."], "up": ["...hhhh...", "..hHhhhh.."], "side": ["..hhhh....", ".hHhhh...."]}
WRAP = ["..rRrRrR..", ".RrRrRrRr.", "rRrRrRrRrR"]
CAP = ["..cccccc..", ".cccccccc.", "CCCCCCCCCC"]

STYLE = {
    "dara": ("short", None), "vannak": ("short", None), "father": ("short", "wrap"),
    "mekhum": ("short", "cap"), "mother": ("long", "bun"), "trader": ("long", "bun"),
    "grandma": ("long", "bun"),
    "ta_mao": ("short", None), "chanthy": ("long", "bun"), "kid_boy": ("short", None), "kid_girl": ("long", None),
    "phalla": ("long", "bun"), "sok": ("short", "wrap"), "sreymom": ("long", "bun"), "pich": ("long", None),
    "bora": ("short", None), "monk": ("shaved", None),
    "chea": ("short", "wrap"), "nary": ("long", "bun"), "rith": ("short", "wrap"), "mealea": ("long", "bun"),
    "samnang": ("short", None),
    "kosal": ("short", "wrap"), "sophea": ("long", "bun"), "lim": ("short", "cap"),
    "heng": ("short", "wrap"),
}
GREY_HAIR = {"grandma", "ta_mao", "chea"}
# Krama colours per person: blue-and-white for most villagers, madder brown for Father.
KRAMA = {"dara": "krama_blue", "father": "krama_brown", "ta_mao": "krama_blue", "kid_boy": "krama_blue",
         "sok": "krama_blue", "bora": "krama_blue", "chea": "krama_brown", "rith": "krama_blue",
         "samnang": "krama_blue", "heng": "krama_brown"}
SASH = {"mother": "krama_blue", "chanthy": "krama_brown", "phalla": "krama_blue", "sreymom": "krama_brown", "nary": "krama_blue", "mealea": "krama_brown"}
SAMPOT = {"grandma", "mother", "trader", "chanthy", "kid_girl", "phalla", "sreymom", "pich", "nary", "mealea", "sophea"}   # patterned cloth
JACKET = {"mekhum"}                                              # official's buttoned jacket


def frame(who, direction, f, child=False, blink=False, krama=None):
    c = Canvas(FRAME_W, FRAME_H)
    shirt, shirt_sh, low, low_sh = (hexc(x) for x in CLOTHES[who])
    hair, hair_hl = (P["grey"], P["grey_hl"]) if who in GREY_HAIR else (P["hair"], P["hair_hl"])
    wrap = P[krama[0] if krama else KRAMA.get(who, "krama_brown")]
    wrap_lt = P[krama[1] if krama else "krama_lt"]
    key = dict(FACE_KEY, h=hair, H=hair_hl, r=wrap, R=wrap_lt, c=hexc("2c3550"), C=P["saffron"])
    if blink:
        key["e"] = P["skin_sh"]   # eyelids
    leg_h, low_h, shirt_h = (3, 3, 4) if child else (4, 5, 5)
    legs_top = FEET - leg_h + 1
    low_top = legs_top - low_h
    shirt_top = low_top - shirt_h
    head_top = shirt_top - 11
    bob = 1 if f in (1, 3) else 0          # a little bounce while walking
    lift_l = 1 if f == 1 else 0
    lift_r = 1 if f == 3 else 0
    legc = P["skin_sh"]
    if direction in ("down", "up"):
        c.rect(5, legs_top - bob, 2, leg_h - lift_l + bob, legc)
        c.rect(9, legs_top - bob, 2, leg_h - lift_r + bob, legc)
        c.rect(4, low_top - bob, 8, low_h, low)
        c.rect(11, low_top - bob, 1, low_h, low_sh)
        if who in SAMPOT:   # printed sampot cloth: small repeating motif + front fold
            for yy in range(low_top - bob, low_top - bob + low_h):
                for xx in range(4, 11):
                    if (xx + 2 * yy) % 4 == 0:
                        c.px(xx, yy, low_sh)
            c.rect(7, low_top - bob + 1, 1, low_h - 1, low_sh)
        else:               # men's wrapped sampot / kben: a pulled-through fold
            c.rect(8, low_top - bob, 1, low_h, low_sh)
        if who in JACKET:   # gold buttons down the jacket
            for k in range(shirt_h):
                c.px(8, shirt_top - bob + k, P["gold"] if k % 2 == 0 else shirt_sh)
        if who in SASH:     # krama over the shoulder, across the chest
            for k in range(shirt_h + 1):
                c.px(5 + k, shirt_top - bob + k, P[SASH[who]] if k % 2 == 0 else P["krama_lt"])
        c.rect(4, shirt_top - bob, 8, shirt_h, shirt)
        c.rect(11, shirt_top - bob, 1, shirt_h, shirt_sh)
        c.rect(4, low_top - bob - 1, 8, 1, shirt_sh)
        swing = {1: 1, 3: -1}.get(f, 0)
        for ax, s in ((3, swing), (12, -swing)):
            c.rect(ax, shirt_top - bob + 1 + s, 1, 1, shirt if ax == 3 else shirt_sh)
            c.rect(ax, shirt_top - bob + 2 + s, 1, shirt_h - 1, P["skin"] if ax == 3 else P["skin_sh"])
        if direction == "down" and who not in KRAMA:
            c.rect(7, shirt_top - bob, 2, 1, P["skin"])        # neckline
    else:  # side, facing right
        fwd = {1: 2, 3: -2}.get(f, 0)
        c.rect(6 - fwd // 2, legs_top - bob, 2, leg_h + bob, legc)
        c.rect(8 + fwd // 2, legs_top - bob, 2, leg_h + bob, P["skin"])
        c.rect(5, low_top - bob, 6, low_h, low)
        c.rect(5, low_top - bob, 1, low_h, low_sh)
        c.rect(5, shirt_top - bob, 6, shirt_h, shirt)
        c.rect(5, low_top - bob - 1, 6, 1, shirt_sh)
        arm = {1: 1, 3: -1}.get(f, 0)
        c.rect(7 + arm, shirt_top - bob + 1, 2, 1, shirt_sh)
        c.rect(7 + arm, shirt_top - bob + 2, 2, shirt_h - 1, P["skin"])
        c.rect(6 + arm, shirt_top - bob + 1, 1, shirt_h, shirt_sh)          # the arm's shaded edge
        c.px(8 + arm, shirt_top - bob + shirt_h, P["skin_sh"])              # the hand
    if who in KRAMA:   # checked krama scarf around the neck
        kc, kl = wrap, wrap_lt
        w0, w1 = (4, 12) if direction != "side" else (5, 11)
        for x in range(w0, w1):
            c.px(x, shirt_top - bob, kc if x % 2 == 0 else kl)
        if direction == "down":
            c.px(10, shirt_top - bob + 1, kc)
            c.px(10, shirt_top - bob + 2, kl)
            c.px(10, shirt_top - bob + 3, kc)
    hair_style, extra = STYLE[who]
    head = list(HEADS[(hair_style, direction)])
    if extra == "bun":
        head[0:2] = BUN[direction]
    elif extra == "wrap":
        head[2:5] = WRAP
    elif extra == "cap":
        head[2:5] = CAP
    if who == "monk":   # robe over the left shoulder, right shoulder bare, alms bowl held in front
        if direction == "down":
            c.rect(9, shirt_top - bob, 3, 2, P["skin"])
            c.line(4, low_top - bob + 2, 10, shirt_top - bob + 1, shirt_sh)
            c.ellipse(8, low_top - bob - 0.5, 3, 2, P["lacquer_dk"])
            c.rect(6, low_top - bob - 2, 5, 1, P["lacquer_lt"])
        elif direction == "side":
            c.ellipse(11, low_top - bob - 0.5, 2.5, 2, P["lacquer_dk"])
    c.stamp(head, key, 3, head_top - bob)
    c.outline(P["ink"])
    return c


# The supporter pack's silk krama for Dara: purple silk with gold checks, like the peddler's.
SILK_KRAMA = ("purple", "gold_lt")


def sheet(who, child=False, krama=None):
    frames = []
    for d in ("down", "up", "side"):
        for f in range(4):
            frames.append(frame(who, d, f, child, krama=krama))
        frames.append(frame(who, d, 0, child, blink=True, krama=krama))
    return frames
