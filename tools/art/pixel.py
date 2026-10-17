"""Tiny pixel-art canvas + PNG writer (standard library only).

Every sprite in the game is drawn with these helpers so the style stays
consistent: flat colour shapes, top-left light, then an automatic soft outline.
"""
import struct
import zlib


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(3)) + (c1[3],)


def darker(c, t=0.3):
    # warm darkening: pull towards deep plum-brown instead of black
    return mix(c, (61, 43, 46, 255), t)


def lighter(c, t=0.3):
    return mix(c, (255, 244, 220, 255), t)


class Canvas:
    def __init__(self, w, h, wrap=False):
        self.w, self.h, self.wrap = w, h, wrap
        self.p = [[None] * w for _ in range(h)]

    # --- primitives -------------------------------------------------------
    def px(self, x, y, c):
        if c is None:
            return
        x, y = int(x), int(y)
        if self.wrap:
            x %= self.w
            y %= self.h
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = c

    def get(self, x, y):
        if self.wrap:
            return self.p[y % self.h][x % self.w]
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.p[y][x]
        return None

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c)

    def ellipse(self, cx, cy, rx, ry, c):
        """Filled ellipse centred on (cx, cy) (may be .5 for even sizes)."""
        for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
                dx = (xx + 0.5 - cx) / rx
                dy = (yy + 0.5 - cy) / ry
                if dx * dx + dy * dy <= 1.0:
                    self.px(xx, yy, c)

    def line(self, x0, y0, x1, y1, c):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def poly(self, pts, c):
        """Filled polygon (even-odd scanline)."""
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            yc = y + 0.5
            xs = []
            for i in range(len(pts)):
                (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % len(pts)]
                if (y0 <= yc < y1) or (y1 <= yc < y0):
                    xs.append(x0 + (yc - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(round(xs[i])), int(round(xs[i + 1]))):
                    self.px(x, y, c)

    def stamp(self, rows, key, x, y, flip=False):
        """Draws a text pixel map: rows of characters looked up in `key` ('.' = skip)."""
        for j, row in enumerate(rows):
            if flip:
                row = row[::-1]
            for i, ch in enumerate(row):
                if ch != "." and ch != " ":
                    self.px(x + i, y + j, key[ch])

    def blit(self, other, x, y, flip=False):
        for j in range(other.h):
            for i in range(other.w):
                c = other.p[j][other.w - 1 - i if flip else i]
                if c is not None:
                    self.px(x + i, y + j, c)

    # --- finishing ----------------------------------------------------------
    def outline(self, color=None, sel=0.55, diagonal=False):
        """Adds a 1 px outline around opaque pixels. With color=None the outline
        is a darkened version of the neighbouring colour ("sel-out"), which reads
        softer and cosier than a flat black line."""
        adds = []
        nbrs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            nbrs += [(1, 1), (-1, -1), (1, -1), (-1, 1)]
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] is not None:
                    continue
                for dx, dy in nbrs:
                    n = self.get(x + dx, y + dy)
                    if n is not None and n[3] == 255:
                        adds.append((x, y, color if color else darker(n, sel)))
                        break
        for x, y, c in adds:
            self.p[y][x] = c

    def recolor(self, frm, to):
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] == frm:
                    self.p[y][x] = to


def save_png(path, canvases, cols=None):
    """Saves one canvas, or several frames as a sheet (row-major, `cols` per row)."""
    if isinstance(canvases, Canvas):
        canvases = [canvases]
    cols = cols or len(canvases)
    rows_n = (len(canvases) + cols - 1) // cols
    fw, fh = canvases[0].w, canvases[0].h
    W, H = fw * cols, fh * rows_n
    img = [[(0, 0, 0, 0)] * W for _ in range(H)]
    for k, c in enumerate(canvases):
        ox, oy = (k % cols) * fw, (k // cols) * fh
        for y in range(c.h):
            for x in range(c.w):
                if c.p[y][x] is not None:
                    img[oy + y][ox + x] = c.p[y][x]
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in img)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)
