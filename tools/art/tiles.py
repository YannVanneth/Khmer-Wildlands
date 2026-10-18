"""Ground tiles (16x16, seamless) and edge overlays. Each type has 4 variants
so large areas don't look tiled. Water and paddy have 2 animation frames."""
import random
from pixel import Canvas
from palette import P

T = 16


def _rng(name, v):
    return random.Random(sum(map(ord, name)) * 101 + v * 7919)


def tuft(c, x, y, dark, light):
    c.px(x, y, dark); c.px(x + 2, y, dark)
    c.px(x + 1, y - 1, dark); c.px(x + 1, y - 2, light)
    c.px(x, y - 1, light)


def grass(v, base="g1", dk="g2", lt="g3", deep="g4", flowers=True):
    r = _rng("grass" + base, v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P[base])
    for _ in range(2):   # a few soft lighter blades
        c.px(r.randrange(T), r.randrange(T), P[lt])
    for _ in range(1 + v % 2):
        tuft(c, r.randrange(T), r.randrange(2, T), P[dk], P[lt])
    if flowers and v == 3:
        fx, fy = r.randrange(2, 13), r.randrange(2, 13)
        col = r.choice([P["pink"], P["yellow"], P["white"]])
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            c.px(fx + dx, fy + dy, col)
        c.px(fx, fy, P["yellow"] if col != P["yellow"] else P["orange"])
    return c


def jungle(v):
    """Jungle floor: darker grass with fallen leaves and the odd seedling."""
    c = grass(v, "j1", "j2", "j3", "j4", False)
    r = _rng("jungle_litter", v)
    for _ in range(2 + v % 2):
        x, y = r.randrange(T), r.randrange(T)
        col = r.choice([P["litter"], P["litter_dk"], P["j4"]])
        c.px(x, y, col); c.px(x + 1, y, col)
    if v == 3:
        x, y = r.randrange(2, 13), r.randrange(4, 14)
        c.px(x, y, P["j4"]); c.px(x - 1, y - 1, P["j3"]); c.px(x + 1, y - 1, P["j3"])
    return c


def speckled(name, base, dk, lt, v, pebbles=True):
    r = _rng(name, v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P[base])
    for _ in range(3):
        c.px(r.randrange(T), r.randrange(T), P[dk])
    for _ in range(2):
        c.px(r.randrange(T), r.randrange(T), P[lt])
    if pebbles and v in (1, 2):
        x, y = r.randrange(1, 14), r.randrange(1, 14)
        c.rect(x, y, 2, 1, P["stone_dk"]); c.px(x, y - 1, P["stone_lt"]); c.px(x + 1, y - 1, P["stone"])
    return c


def water(v, f, base="w1", dk="w2", lt="w3", lily=False):
    r = _rng("water" + base, v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P[base])
    for _ in range(3):
        c.px(r.randrange(T), r.randrange(T), P[dk])
    for i in range(2):
        x, y = r.randrange(T), r.randrange(T)
        x += f * 2 * (1 if i == 0 else -1)
        c.rect(x, y, 3, 1, P[lt])
        c.px(x + 1, y + 1, P[dk])
    if lily and v in (1, 3):
        x, y = r.randrange(3, 12), r.randrange(3, 12)
        c.ellipse(x, y, 3, 2, P["leaf"])
        c.px(x, y - 1, P["leaf_lt"]); c.px(x + 1, y, P[base])
        if v == 3:
            c.px(x - 1, y - 1, P["lotus"]); c.px(x - 1, y - 2, P["pink"]); c.px(x - 2, y - 1, P["pink"])
    return c


def paddy(v, f):
    c = water(v, f, "paddy", "paddy_dk", "paddy_lt")
    r = _rng("paddy", v)
    for _ in range(2):   # a few stray rice stems in the field water
        x, y = r.randrange(T), r.randrange(3, T)
        c.px(x, y, P["leaf_dk"]); c.px(x, y - 1, P["leaf"])
    return c


def paddy_dry(v):
    """Dry-season paddy: pale cracked mud with rice stubble."""
    r = _rng("paddydry", v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P["soil_lt"])
    for _ in range(3):   # cracks
        x, y = r.randrange(T), r.randrange(T)
        for k in range(r.randrange(3, 6)):
            c.px(x, y, P["soil_dk"])
            x += r.choice((-1, 0, 1)); y += r.choice((0, 1))
    for _ in range(3):   # stubble
        x, y = r.randrange(T), r.randrange(2, T)
        c.px(x, y, P["thatch_dk"]); c.px(x, y - 1, P["thatch"])
    return c


def garden(v):
    c = speckled("garden", "soil", "soil_dk", "soil_lt", v, pebbles=False)
    r = _rng("gardengrass", v)
    for _ in range(2):
        tuft(c, r.randrange(T), r.randrange(3, T), P["g2"], P["g3"])
    return c


def tall_grass(v):
    r = _rng("tall", v)
    c = grass(v, "j1", "j2", "j3", "j4", flowers=False)
    for _ in range(7):
        x, y = r.randrange(T), r.randrange(4, T)
        h = r.randrange(4, 7)
        c.line(x, y, x + r.choice((-1, 0, 1)), y - h, P["j3"] if r.random() < 0.5 else P["leaf_xl"])
        c.px(x, y, P["j4"])
    return c


def forest(v):
    """Dense canopy seen from above: overlapping round crowns, tileable."""
    r = _rng("forest", v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P["canopy_dk"])
    for (x, y) in [(4, 4), (12, 3), (8, 10), (0, 11), (14, 13)]:
        x += r.randrange(-1, 2); y += r.randrange(-1, 2)
        c.ellipse(x, y, 5, 4.5, P["canopy"])
        c.ellipse(x - 1, y - 1, 3, 2.5, P["canopy_lt"])
        c.px(x - 2, y - 2, P["leaf_xl"])
    for _ in range(3):
        c.px(r.randrange(T), r.randrange(T), P["canopy_dk"])
    return c


def bridge(v):
    c = Canvas(T, T, wrap=True)
    for x in range(0, T, 4):   # boards run across the river
        c.rect(x, 0, 4, T, P["wood"])
        c.rect(x, 0, 1, T, P["wood_lt"])
        c.rect(x + 3, 0, 1, T, P["wood_dk"])
    r = _rng("bridge", v)
    c.px(r.randrange(T), r.randrange(T), P["wood_xd"])
    c.px(1 + 4 * (v % 4), 3, P["wood_xd"]); c.px(1 + 4 * (v % 4), 12, P["wood_xd"])   # pegs
    return c


def ruin(v):
    r = _rng("ruin", v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P["laterite"])
    for y in (0, 8):
        c.rect(0, y, T, 1, P["laterite_dk"])
    for x in ((0, 8), (4, 12))[0]:
        c.rect(x + (0 if v % 2 else 4), 1, 1, 7, P["laterite_dk"])
        c.rect(x + 4, 9, 1, 7, P["laterite_dk"])
    for _ in range(8):   # pitted laterite
        c.px(r.randrange(T), r.randrange(T), P["laterite_dk"])
    for _ in range(3):
        x, y = r.randrange(T), r.randrange(T)
        c.rect(x, y, 2, 1, P["moss"])
    c.rect(0, 1, T, 1, P["sand_lt"])
    return c


def paving(v):
    """Weathered sandstone slabs of an old temple platform and causeway."""
    r = _rng("paving", v)
    c = Canvas(T, T, wrap=True)
    c.rect(0, 0, T, T, P["sandstone"])
    off = 0 if v % 2 else 4
    c.rect(0, 7, T, 1, P["sandstone_dk"]); c.rect(0, 15, T, 1, P["sandstone_dk"])
    c.rect(off + 3, 0, 1, 7, P["sandstone_dk"]); c.rect((off + 11) % T, 8, 1, 7, P["sandstone_dk"])
    for _ in range(4):
        c.px(r.randrange(T), r.randrange(T), P["sandstone_lt"])
    for _ in range(2 + v):
        c.px(r.randrange(T), r.randrange(T), P["moss"])
    return c


# --- edge overlays (transparent; drawn on a tile on the side facing a neighbour) ---
# order: N, E, S, W

def _rotations(make):
    out = []
    base = make()          # drawn for the NORTH edge
    for k in range(4):
        c = Canvas(T, T)
        for y in range(T):
            for x in range(T):
                if k == 0:
                    sx, sy = x, y
                elif k == 1:   # east: rotate north 90° clockwise
                    sx, sy = y, T - 1 - x
                elif k == 2:
                    sx, sy = T - 1 - x, T - 1 - y
                else:
                    sx, sy = T - 1 - y, x
                c.p[y][x] = base.p[sy][sx]
        out.append(c)
    return out


def edge_grass():
    def make():
        r = random.Random(5)
        c = Canvas(T, T)
        for x in range(T):
            d = 1 + (r.random() < 0.5) + (x % 5 == 0)
            for y in range(d):
                c.px(x, y, P["g1"])
            c.px(x, d, P["g2"])
        for x in (2, 7, 12):
            c.px(x, 3, P["g2"]); c.px(x, 2, P["g3"])
        return c
    return _rotations(make)


def edge_jungle():
    """Where the jungle floor meets open grass: darker jungle grass reaching out in a ragged,
    dithered fringe (drawn on the grass tile, towards the jungle)."""
    def make():
        r = random.Random(9)
        c = Canvas(T, T)
        for x in range(T):
            d = 2 + (r.random() < 0.6) + (x % 6 == 0) * 2
            for y in range(d):
                c.px(x, y, P["j1"] if y < d - 1 else P["j2"])
            if (x + d) % 2 == 0:
                c.px(x, d, P["j1"])
                if x % 3 == 0:
                    c.px(x, d + 2, P["j2"])
        for x in (3, 9, 14):
            c.px(x, 1, P["litter"])
        return c
    return _rotations(make)


def edge_foam():
    def make():
        c = Canvas(T, T)
        for x in range(T):
            c.px(x, 0, P["w3"])
            if x % 3 != 1:
                c.px(x, 1, P["w3"])
            if x % 4 == 0:
                c.px(x, 2, P["w3"])
        return c
    return _rotations(make)


def edge_canopy():
    """Forest canopy hanging over a neighbouring tile, with its shadow."""
    def make():
        c = Canvas(T, T)
        for x in range(T):
            d = 3 + (1 if x % 6 in (2, 3) else 0) - (1 if x % 7 == 0 else 0)
            for y in range(d):
                c.px(x, y, P["canopy"])
            c.px(x, d, P["shadow"]); c.px(x, d + 1, P["shadow"])
        for x in (3, 10):
            c.px(x, 1, P["canopy_lt"])
        return c
    return _rotations(make)


def edge_bund():
    """Earth dike around the paddy."""
    def make():
        c = Canvas(T, T)
        c.rect(0, 0, T, 2, P["bund"])
        for x in range(0, T, 3):
            c.px(x, 0, P["path_lt"])
        c.rect(0, 2, T, 1, P["paddy_dk"])
        return c
    return _rotations(make)


# --- farm soil (drawn by the farm layer) ---

def soil(kind):
    c = Canvas(T, T)
    if kind == "paddy":
        base, dk, lt = P["paddy_dk"], P["wet_dk"], P["paddy"]
    else:
        base, dk, lt = (P["wet"], P["wet_dk"], P["wet_lt"]) if kind == "wet" else (P["soil_dk"], P["wet"], P["soil"])
    c.rect(1, 1, 14, 14, base)
    for y in (3, 7, 11):   # furrows
        c.rect(2, y, 12, 1, dk)
        c.rect(2, y + 1, 12, 1, lt)
    if kind == "paddy":
        c.rect(1, 1, 14, 14, base)
        for y in (4, 10):
            c.rect(3, y, 4, 1, lt)
            c.rect(9, y + 2, 4, 1, lt)
    return c


def build_all(save, out):
    for name, fn in [("grass", lambda v: grass(v)), ("jungle", jungle),
                     ("path", lambda v: speckled("path", "path", "path_dk", "path_lt", v)),
                     ("sand", lambda v: speckled("sand", "sand", "sand_dk", "sand_lt", v)),
                     ("garden", garden), ("tall_grass", tall_grass), ("forest", forest),
                     ("bridge", bridge), ("ruin", ruin), ("paving", paving)]:
        save(f"{out}/{name}.png", [fn(v) for v in range(4)])
    save(f"{out}/water.png", [water(v, f, lily=False) for f in range(2) for v in range(4)], 4)
    save(f"{out}/pond.png", [water(v, f, lily=True) for f in range(2) for v in range(4)], 4)
    save(f"{out}/paddy.png", [paddy(v, f) for f in range(2) for v in range(4)], 4)
    save(f"{out}/paddy_dry.png", [paddy_dry(v) for v in range(4)])
    save(f"{out}/edge_grass.png", edge_grass())
    save(f"{out}/edge_jungle.png", edge_jungle())
    save(f"{out}/edge_foam.png", edge_foam())
    save(f"{out}/edge_canopy.png", edge_canopy())
    save(f"{out}/edge_bund.png", edge_bund())
    save(f"{out}/soil.png", [soil("dry"), soil("wet"), soil("paddy")])
