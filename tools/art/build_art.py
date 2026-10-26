"""Regenerates every PNG under art/ from code. Run from the project root:

    python3 tools/art/build_art.py

Then re-import in Godot (or `godot --headless --import`). Edit the palette in
palette.py and the shapes in the other modules; never hand-edit generated PNGs
(replace them with hand-drawn art instead, keeping sizes and frame layouts).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))

from pixel import Canvas, save_png  # noqa: E402
import characters  # noqa: E402
import icons  # noqa: E402
import objects  # noqa: E402
import tiles  # noqa: E402
import ui  # noqa: E402
from palette import P  # noqa: E402


def out(sub):
    d = os.path.join(ROOT, "art", sub)
    os.makedirs(d, exist_ok=True)
    return d


def main():
    tiles.build_all(save_png, out("tiles"))
    objects.build_all(save_png, out("objects"))
    objects.build_crops(save_png, out("crops"))
    icons.build_all(save_png, out("icons"))
    ui.build_all(save_png, out("ui"))
    save_png(os.path.join(ROOT, "icon.png"), ui.scaled(ui.app_icon(), 16))   # 1024x1024 app icon
    from palette import CHILDREN
    for who in characters.CLOTHES:
        save_png(os.path.join(out("characters"), f"{who}.png"), characters.sheet(who, child=who in CHILDREN), 5)
    save_png(os.path.join(out("characters"), "dara_child.png"), characters.sheet("dara", child=True), 5)
    save_png(os.path.join(out("characters"), "dara_silk.png"), characters.sheet("dara", krama=characters.SILK_KRAMA), 5)
    save_png(os.path.join(out("characters"), "dara_child_silk.png"),
             characters.sheet("dara", child=True, krama=characters.SILK_KRAMA), 5)
    # palette swatch for the style bible
    names = list(P)
    sw = Canvas(8 * 16, 8 * ((len(names) + 15) // 16))
    for i, n in enumerate(names):
        sw.rect((i % 16) * 8, (i // 16) * 8, 8, 8, P[n])
    save_png(os.path.join(ROOT, "docs", "palette.png"), sw)
    print("art generated in", os.path.join(ROOT, "art"))


if __name__ == "__main__":
    main()
