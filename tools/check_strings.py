"""Checks localization/strings.csv against the code:

    python3 tools/check_strings.py

- every UPPER_SNAKE key used in .gd/.tres files exists in the CSV
- English and Khmer have the same %d / %s placeholders
- no duplicate keys
Keys built at runtime (e.g. "DLG_MOTHER_C%d") are listed in DYNAMIC below.
"""
import csv
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
VILLAGERS = ("PHALLA", "SOK", "TA_MAO", "SREYMOM", "PICH", "BORA", "CHEA", "NARY", "RITH", "SAMNANG", "KOSAL",
             "CHANTHY", "KID_BOY", "KID_GIRL")
TRADERS = ("MEALEA", "SOPHEA", "LIM")   # villagers who run a stall (no small talk)
# Village.HEART_EVENTS: (villager, its list of [hearts, item, amount]); lines HEART_<ID>_<HEARTS>_1..3
HEART_EVENTS = re.findall(r'^\t&"(\w+)": (\[\[.*\]\]),$',
                          open(os.path.join(ROOT, "autoload", "village.gd"), encoding="utf-8").read(), re.M)
DYNAMIC = (
    [f"DLG_{n}_C{i}" for n in ("GRANDMA", "MOTHER", "FATHER") for i in range(4)]
    + [f"DLG_MOTHER_C1_{i}" for i in range(1, 5)] + [f"DLG_FATHER_HINT_{i}" for i in range(1, 4)]
    + [f"NPC_{n}" for n in ("GRANDMA", "MOTHER", "FATHER", "TRADER", "MEKHUM", "VANNAK")]
    + [f"NPC_{n}" for n in VILLAGERS + TRADERS]
    + [f"AREA_{a}" for a in ("VILLAGE", "JUNGLE", "TEMPLE", "PLAIN", "TBONG", "LAKE", "ROAD", "FARM", "TOWN", "EKPHNOM")]
    + [f"DLG_V_{n}_{a}" for n in VILLAGERS for a in ("CHILD", "YOUTH")]
    + [f"DLG_V_SMALLTALK_{i}" for i in range(1, 6)]
    + [f"DLG_V_{n}_FRIEND" for n in VILLAGERS + TRADERS]
    + [f"BUBBLE_WORK_{a}" for a in ("FARM", "FISH", "SELL", "STUDY", "EAT", "WATER", "HERD", "CHEER")]
    + [f"BUBBLE_KIDS_{i}" for i in (1, 2)] + [f"BUBBLE_HELLO_{i}" for i in (1, 2, 3)]
    + [f"{n}_{s}" for n in ("NOTE_VILLAGE", "NOTE_TAX", "NOTE_1916", "NOTE_RICE") for s in ("TITLE", "TELL", "BODY")]
    + [f"{n}_{s}" for n in ("NOTE_ANGKOR", "NOTE_EKPHNOM", "NOTE_BATTAMBANG") for s in ("TITLE", "BODY")]
    + [f"END_{s}" for s in ("COINS", "CORVEE", "BORROW", "CANNOT")]
    + [f"FISH_{f[:-5].upper()}_DESC" for f in sorted(os.listdir(os.path.join(ROOT, "data", "fish"))) if f.endswith(".tres")]
    + [f"WATER_{w}" for w in ("POND", "RIVER", "LAKE", "PADDY")]
    + [f"GIFT_{r}_{i}" for r in ("LOVE", "LIKE", "NICE", "DISLIKE") for i in (1, 2)]
    + [f"{k}_BUFF_{b}" for k in ("MSG", "UI") for b in ("STRONG", "SWIFT")]
    + [f"MSG_BOUGHT_{i}" for i in ("IRON_HOE", "FINE_ROD", "KEROSENE_LANTERN")] + ["NPC_HENG"]
    + [f"TALE_{i}_{s}" for i in range(1, 9) for s in ("TITLE", "BODY")]
    + [f"{k}_{f}{s}" for f in ("WATER_FESTIVAL", "NEW_YEAR") for k, s in (("CARD", "_TITLE"), ("CARD", "_TEXT"),
       ("NOTE", "_TITLE"), ("NOTE", "_BODY"), ("FESTIVAL", ""))]
    + [f"HEART_{n.upper()}_{h}_{i}" for n, hs in HEART_EVENTS for h in re.findall(r"\[(\d+), &", hs) for i in (1, 2, 3)]
    + [f"GUIDE_{g}{s}" for g in ("RICE", "FISHING", "TRAPS", "SUGAR", "HONEY", "MUSHROOMS", "FRIENDS", "REQUESTS",
       "SEL", "FESTIVALS", "PEDDLER", "CARTS", "FROGS") for s in ("", "_DESC")]
)
IGNORE_PREFIXES = ("NOTE_VILLAGE", "NOTE_TAX", "NOTE_1916", "NOTE_RICE", "NOTE_ANGKOR", "NOTE_EKPHNOM", "NOTE_BATTAMBANG",
                   "NOTE_WATER_FESTIVAL", "NOTE_NEW_YEAR")
NOT_KEYS = ("USER_CANCELED",)   # store plugin enum names read in autoload/store.gd


def main():
    rows = list(csv.reader(open(os.path.join(ROOT, "localization", "strings.csv"), encoding="utf-8")))[1:]
    keys = [r[0] for r in rows]
    problems = []
    dups = {k for k in keys if keys.count(k) > 1}
    if dups:
        problems.append(f"duplicate keys: {sorted(dups)}")
    for k, en, km in rows:
        if re.findall(r"%[ds%]", en) != re.findall(r"%[ds%]", km):
            problems.append(f"placeholder mismatch in {k}")
        if not km.strip():
            problems.append(f"missing Khmer text for {k}")
    used = set()
    for base, _, files in os.walk(ROOT):
        if "/." in base or "/tools" in base:
            continue
        for f in files:
            if f.endswith((".gd", ".tres")):
                used |= set(re.findall(r'"([A-Z][A-Z0-9]*_[A-Z0-9_]+)"', open(os.path.join(base, f), encoding="utf-8").read()))
    missing = sorted(k for k in (used | set(DYNAMIC)) - set(keys) if k not in IGNORE_PREFIXES and k not in NOT_KEYS)
    if missing:
        problems.append(f"keys used in code but missing from the CSV: {missing}")
    print(f"{len(rows)} strings checked")
    for p in problems:
        print("PROBLEM:", p)
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
