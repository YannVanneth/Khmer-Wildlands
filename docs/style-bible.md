# Style bible — cozy pixel art

Khmer Wildlands uses **cozy 2D pixel art**: a warm, calm, hand-made look for a
gentle farming life, even when the story deals with hard times. Compare every new
asset against this page and the sprites already in `art/`.

![palette](palette.png)

## Rules

| Decision | Rule |
|---|---|
| Tile size | 16 × 16 px; every ground type has 4 variants (variant 3 = rare detail such as flowers or pebbles) |
| Characters | 16 × 28 frames, chibi proportions: 10 px head, short body, feet on row 26. 4 walk frames × 3 directions (down, up, side-right; the game mirrors for left) |
| Child Dara | Same head, shorter body (`dara_child.png`) |
| Icons | 16 × 16, shown at 1× in menus, ½× in Dara's hand |
| Palette | Only the colours in `tools/art/palette.py` (≈100 named colours): paddy greens, river blues, earth, thatch gold, saffron, krama red |
| Outline | 1 px. Characters, animals and icons: warm dark plum-brown `#3d2b2e`, never pure black. Scenery uses "sel-out": a darker shade of the neighbouring colour, which is softer |
| Light | From the top-left. Highlights on upper-left surfaces, darker shade on the right and bottom |
| Shading | Flat colours, at most 2–3 shades per material, no dithering, no anti-aliasing |
| Shadows | Soft translucent ellipse under people, animals and buildings (`objects/shadow.png`) |
| Mood | Rounded shapes, small cosy details (flower boxes, lotus pads, straw), gentle 2-frame animations (water, fire, chickens) |
| Anchor | Every sprite is drawn bottom-centred on its ground point; keep that when replacing a sprite |

## Culture notes (from research, October 2026)

These choices come from the sources listed below. They are a starting point, so
have Cambodian reviewers check them before release.

- **Houses** are named by roof form: *phteah keung* (two-tier "bonnet" roof — Dara's
  family home), *phteah rông daol* (gabled) and *phteah pét* (hipped) for the neighbours.
  Carved finials sit at the ends of the roof ridge. Houses stand on stilts (up to ~3 m);
  the shaded space underneath is used for work, livestock, hammocks and the loom.
- **Krama**: classic checks are blue-and-white or red-and-white. Villagers mostly wear
  **blue-and-white** (Father a muted brown) because the red-and-white gingham is linked to
  the Khmer Rouge era for many Cambodians. The krama doubles as scarf, sash, head-wrap,
  belt and baby hammock — all of which appear in the art.
- **Clothes**: rural people wore the wrapped **sampot**, often in printed patterned cloth.
  By the 1920s the *sampot chang kben* with a formal jacket was mainly worn by officials,
  so only the mekhum wears a buttoned jacket. Women's hairstyles of the 1920s are not
  well documented in what we found — check old photographs before final art.
- **Kbach** (Khmer ornament): basic shapes are the spiral snail shell, the goose (hamsa)
  tail, the flame and the lotus petal. The UI uses spirals in panel corners, a lotus bud
  and flame scrolls on dividers, and goose-tail finials on roofs.
- **Village life**: ox carts with tall spoked wheels, sugar palms climbed with a bamboo
  pole-ladder, Kampong Chhnang paddle-and-anvil pottery (water jars), bamboo drum fish
  traps (*lop*), metal-tipped wooden ploughs pulled by draft animals, hand sickles.
- **Pagoda**: a rectangular vihear with tiered, brightly tiled roofs and roof ornaments.
  It is shown as a respectful landmark only; any religious scene needs review.
- **Morning alms round (bindabat)**: monks in saffron robes walk the village at dawn
  with alms bowls; families offer rice. Shown quietly, monks never joke or banter.
- **Neak ta spirit shrine**: a small house-shaped shrine with offerings near the big tree.
- **Village economy of the period**: palm-sugar boiling under the sugar palms, fishing
  nets and bamboo traps by the river, rice granaries beside houses, ox carts, looms.
- **Temple ruin**: an Angkor-*style* ruin (lotus-bud towers in a quincunx, galleries,
  moat, causeway with naga balustrades, strangler-fig roots) — fictional and placed
  near a fictional village, *not* Angkor Wat itself (which is in Siem Reap). In the
  1920s French archaeologists (EFEO, from 1908) were clearing and restoring Angkor.
- **Village dogs** bark at small children wandering alone; nobody is ever hurt.

Sources: [Rural Khmer house](https://en.wikipedia.org/wiki/Rural_Khmer_house) ·
[Traditional Khmer housing](https://en.wikipedia.org/wiki/Traditional_Khmer_housing) ·
[Sampot](https://en.wikipedia.org/wiki/Sampot) ·
[Krama (UNESCO ICH, 2024)](https://ich.unesco.org/en/RL/cultural-practices-and-expressions-linked-to-krama-a-traditional-woven-textile-in-cambodia-02115) ·
[The Cambodian krama scarf](https://abusonadustyroad.com/the-cambodian-krama-scarf-the-story-behind-this-iconic-scarf) ·
[Kbach](https://en.wikipedia.org/wiki/Kbach) ·
[Kbach: A Study of Khmer Ornament](https://aaa.org.hk/en/collections/search/library/kbach-a-study-of-khmer-ornament) ·
[FAO: Cambodian fishing techniques](https://www.fao.org/fishery/static/AqBiodCD/Cambodia/Techniques/techniques.pdf) ·
[Khmer economy (farming tools)](https://www.everyculture.com/East-Southeast-Asia/Khmer-Economy.html) ·
[Kompong Chhnang village life](https://cdn.expeditions.com/expedition-stories/daily-expedition-reports/kompong-tralach-and-andong-russei-kompong-chhnang-province-cambodia) ·
[Wat Moha Leap](https://www.cambodgemag.com/en/post/cambodia-culture-wat-moha-leap-a-marvel-of-buddhist-architecture)

## UI kit

`tools/art/ui.py` makes the interface art in `art/ui/`: lacquer-and-gold nine-slice
panels with kbach spiral corners, carved-wood buttons, item slots, the palm-leaf
manuscript (sleuk rith) panel for objectives, a kbach divider, 12 px HUD icons
(the coin has a centre hole like Indochina-era coins) and 40×40 portraits for dialogue.

## Where the art comes from

All current art is generated by code in `tools/art/` (no AI image tools, no third-party assets):

```sh
python3 tools/art/build_art.py      # rewrites art/**/*.png
godot --headless --import           # re-import into Godot
```

- `palette.py` — colours and each villager's clothes
- `characters.py` — head pixel maps and body layout for every villager
- `tiles.py` — ground tiles, edge overlays (grass fringe, canopy, foam, paddy dike), farm soil
- `objects.py` — trees, buildings, animals, crops
- `icons.py` — item icons

An artist can replace any PNG with a hand-drawn one in Aseprite or Pixelorama. Keep the
same file name, size and frame layout, and the game picks it up with no code changes.
Once a PNG is hand-drawn, stop regenerating that file: remove its line from `build_art.py`.

## Expansion: the district and Battambang (check before release)

- **Kampong Prak** (fictional) follows the stilt-house fishing villages of the Tonle Sap lake,
  where houses stand on tall posts above the wet-season water; prahok (fermented fish paste)
  and dried fish are their trade goods.
- **Battambang**: under Siamese rule until the Franco-Siamese treaty of 1907 returned it to
  Cambodia (French protectorate); known as the country's leading rice-growing province. Town
  shophouses with tiled roofs and shutters, and rice mills often run by Chinese-Khmer merchants
  ("towkay"), fit the late-colonial period.
- **Prasat Ek Phnom**: an 11th-century Angkorian temple near Battambang town. Its map position
  is simplified in the game.
- Both history notes (`NOTE_BATTAMBANG`, `NOTE_EKPHNOM`) must be checked against reliable
  sources before release, like the other `Story.NOTE_FACTS`.
