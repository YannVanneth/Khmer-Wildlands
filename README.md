# Khmer Wildlands: Under the Protectorate

A 2D survival farming game set in a fictional Cambodian rice village in the 1920s.
This is the **MVP** described in `docs/Khmer-Wildlands-GDD.md` and
`docs/Khmer-Wildlands-Dev-Guide.pdf`: Prologue → a short Chapter 1 → a compressed
Chapter 2 that ends on the first tax day. The art is **cozy 2D pixel art**
(see `docs/style-bible.md`), generated from `tools/art/`. Sounds are still
synthesised placeholders.

**Music:** eight original pieces in a traditional Khmer style (roneat, khim, tro,
khloy, skor and chhing, synthesised by `tools/audio/build_music.py`): *Morning in
Trapeang Chhuk*, *Wind over the Paddy* and *Market Morning* by day, *Evening by the Lotus
Pond*, *Fireflies over the Paddy* and *Moon over the Lake* in the evening and on the title
screen, *Monsoon Afternoon* while a shower falls, and *Boats on the River* on festival days.
They are new compositions, not recordings of real songs. To use real recordings, put
licensed `.ogg`/`.wav` files in `audio/music/`, named `day_…`, `night_…`, `rain_…` or
`festival_…`; they join the playlist automatically. Volume: Menu → Music.

**Engine:** Godot 4.7 (GDScript), GL Compatibility renderer. Everyone on the team uses the same version.

## Run it

1. Open the folder in Godot 4.7 (Project Manager → Import → `project.godot`).
2. Press **F5**.

From a terminal: `godot --path .`

On launch the game plays the **Hexanine Team** splash animation, then a notice that
this is a test version that may contain bugs (`scripts/ui/splash.gd`; tap or press
any key to skip each step). Remove or shorten the notice for the public release.

## Controls

| Action | Keyboard | Phone |
|---|---|---|
| Move | WASD / arrows | joystick (left side of the screen) |
| Interact / use the held item | E, Space, Enter | **Act** |
| Change the held item | Q | **Tool** |
| Eat the best food you carry | F | **Eat** |
| Bag | I, Tab | Bag button |
| Craft | C | Craft button |
| Pause menu | Esc | Menu button |
| Camera zoom (1×–2.5×, default 1.5×) | mouse wheel, + / − | Menu → Camera zoom, or pinch |

Touch controls switch on automatically on touch screens. You can toggle them in the pause menu.

## What is in the game

**New in 0.3 — "The Living Land":** day-and-night light with lamp-lit windows and fireflies,
monsoon storms, cloud shadows, morning mist, wind in the trees, wildlife, fishing, friendships
and gifts, the sala request board, the Water Festival and Khmer New Year, three new crops,
ox-cart rides, new music and an epilogue. Details below.

- **A living world:** the light follows the day (sunrise rose, golden hour, blue hour, night).
  At night oil lamps light the windows and the yards, cooking fires glow under the houses at
  mealtimes and fireflies dance over the paddy. Clouds drift over the land and leave their
  shadows, mist lies over the water at dawn, plants sway with the wind, the dry season yellows
  the grass. Monsoon storms bring heavy slanting rain, lightning and thunder (and fallen branches
  to gather the next morning). Egrets wade in the paddy and fly off when Dara comes close;
  butterflies, dragonflies, flocks of birds, jumping fish and windblown leaves fill the scene.
  Menu → Settings → *Effects: Simple* turns the costly parts off for older phones.
- **Fishing:** hold the bamboo rod (Father's gift at 13; or bamboo + fibre; sold at the
  markets), face a pond, the river, the lake or the flooded paddy and cast. Strike when the
  float plunges, then hold the button to keep the gold zone on the fish until the catch meter
  fills. Twelve kinds of Cambodian fish bite by water, season and hour, from the little riel
  to the giant barb and the Mekong giant catfish of the lake. The **fish journal** (pause menu)
  records the biggest of each and hints where and when the others bite. Cook them into fish amok,
  sour soup, num banh chok, grilled fish and prahok.
- **Neighbours:** every neighbour has hearts of friendship that grow with a daily chat and
  gifts (each has loves, likes and dislikes; one gift a day). Give gifts when talking, or open
  the bag next to someone. New hearts raise the family's reputation, and at three hearts a
  neighbour brings a present. The **sala board** (by the village sala; at the town market in
  Battambang) has neighbours' requests each morning: bring what they need by the deadline for
  coins and goodwill. The pause menu's **Neighbours** page shows the hearts.
- **Festivals:** on the last day of each season. **Bon Om Touk, the Water Festival** (end of the
  wet season): Buddhist flags along the roads, the village gathers by the lake (the river in
  Battambang) for the boat race — Dara beats the skor drum and the paddlers pull on the beat —
  lotus lanterns float on the water at night and Grandmother shares ak ambok. **Khmer New Year**
  (end of the dry season): shape the sand stupas at the pagoda, pour water over the elders'
  hands for their blessing, play chol chhoung with the children; Mother wraps num ansom.
- **Ox carts** wait at the market, Phum Tbong, the lake road and the end of the provincial road
  (and in Battambang): 2 coins take Dara to any stop he has already found.
- **Uncle Heng the peddler** comes to the market every seventh day (not on festival days) with
  goods from the city: an iron hoe that turns three beds at once, a rattan rod that makes fish easier
  to land, a kerosene lantern that lights a wider circle at night, a silk krama every neighbour loves.
- **Good meals** give a buff for a few hours: *well fed* (work tires less) or *light-footed*
  (faster walking). **The family dog** trots after Dara. Villagers wear straw hats in the rain.
- The pause menu's **Calendar** shows the year: seasons, festivals, the peddler's days and tax day;
  each morning Grandmother reads the sky for tomorrow's rain or storm.
- **Working big fields:** from Chapter 2 the family buffalo waits by the paddy and ploughs every
  untilled paddy bed in one go (once a day); rice seedlings are transplanted three in a row; the
  **sickle** (market) cuts a row of three ripe plants. **Bamboo fish traps (lop)** set in a pond,
  the river or the lake hold a few fish each morning (up to three traps).
- **The family yard** has six spots for decorations from the market — flower pots, paper lanterns
  that glow at night, a bamboo bench, a lotus jar, bougainvillea (they go onto the carts when the
  family moves). **Eight lost palm-leaf pages** are hidden around both regions; each holds a village
  tale (the game's own folk-style stories, marked as such in the notes). Bubbles on the water show
  where fish are feeding: cast there for a quicker, bigger bite.
- More life: children fly kites (khleng ek) on dry-season afternoons, fishermen paddle across the
  lake, the rice mill's chimney smokes all day. At three hearts, neighbours share something
  personal — Rith and Samnang know where the giants of the lake bite.
- **The deep jungle:** forest giants on buttress roots hung with lianas, ferns, wild ginger and
  taro, mossy logs; dappled shade with flecks of sun, slanting sun shafts, big jungle butterflies,
  great hornbills whooshing over, cicadas and the calls of gibbons. **Wild honey** hangs in bees'
  combs in some giants (bring fibre for a smoky torch, or get stung), and **mushrooms** come up on
  the jungle floor on rainy days (mushroom soup). Tall scenery fades when Dara walks behind it.
- **Palm sugar:** hang bamboo tubes on the family's sugar palms round the paddy, climb up each
  morning for the sap and boil it at the sugar stove (best in the dry season); make num plae ai.
- **The moon and holy days:** a 28-day moon (the Water Festival is always at the full moon);
  moonlit nights are brighter and silvery. On *thngai sel* neighbours take offerings to the pagoda
  and alms bring more merit.
- **Showers and the lake:** rain falls in a window — a wet morning, the monsoon's afternoon
  downpour, a storm after midday — with clouds gathering before it, puddles and muddy footprints
  after, and a rainbow when the sun comes out; neighbours run home to shelter from thunderstorms.
  The lake has a natural shore and a **flood pulse**: it swells round the stilt houses in the wet
  season and draws back to sand flats in the dry. Fishing boats go out at night with lanterns.
- **Heart events:** at two and four hearts, Sok, Phalla, Sreymom, Ta Mao, Rith and Pich share a
  story of their lives and a keepsake (a little heart over their head means one is waiting). Pet
  the family dog; village ducks forage in the paddy and scatter if Dara runs at them.
- The pause menu's **Field guide** explains what there is to do through the year.
- **An epilogue** when the family's new life in Battambang is complete, then life goals: every
  fish, a best friend, the boat race, twenty requests and the New Year stupas.

- **Story:** Prologue "Small Hands" (age 8 chores), Chapter 1 "The Long Road" (Father away
  on corvée), Chapter 2 "The Buffalo and the Night" (age 13: axe, hoe, jungle, boars,
  tax). Tax day ends the demo with four outcomes: pay in coins, pay and work corvée,
  borrow from Neang Kim, or cannot pay (confiscation, then debt). Free play continues afterwards.
- **Saving up for a better life (after tax day):** buy the three rice fields for sale on
  the Srae Thom plain (150 / 220 / 350 coins), build the tiled-roof house, earn a good
  name (reputation 10), clear all debt and save 500 coins. Then the milestone at the end of
  the provincial road offers the move to **Battambang province** (300 coins for the ox carts).
- **Battambang:** a second region: the family's new farm and big paddy on the west bank of
  the Sangker, the town across the river (market, shophouses, Towkay Lim's rice mill, which
  pays 1.5× for rice), more fields to buy, and the Angkorian ruins of Ek Phnom.
- **Exploring:** the home district is 112×72 tiles: the village, the temple jungle, the rice
  plain and the hamlet of Phum Tbong, the lake village Kampong Prak (its market sells prahok and
  grilled fish and pays more for rice), and the provincial road. New places are named when you
  first reach them; the pause menu has a **Map** with the explored areas and the family goals.
- **Everyday troubles:** escaped hens to catch (no eggs until they're back), monkeys that
  snatch food in the jungle (scare them and pick it up), a stray buffalo blocking the road,
  muddy roads in the rain, dry-season midday heat, leeches in the flooded paddy. Villagers
  greet Dara with speech bubbles; adults shoo off dogs that chase a child.
- **Village life:** every background villager has a daily routine (`ROUTINES` in the
  layouts): out of the house at dawn, along the roads to work (hoeing, fetching water, selling
  at the market, weaving, fishing off the pier, mending nets, herding the buffalo, the boys'
  lessons at the pagoda), home to eat at midday, back to work, and indoors at dusk. They
  walk with A* pathfinding (`World.nav`) that prefers the roads.
- **Farming:** till, plant, water, grow, harvest. Water spinach and cucumber take 3 days,
  chili 5 (and keeps bearing every 2 days), corn 6, pumpkin 7, rice 8. Rice only grows in the
  flooded paddy, which waters itself. Garden beds need the bucket — or, once Dara can make one,
  two buckets on a bamboo carrying pole (10 waterings).
- **Survival:** hunger, energy, health. If health hits 0, Dara faints: he wakes at home
  the next morning and loses 25 % of what he carried (the granary is safe).
- **Gathering:** branches, stones, fibre, wild fruit, herbs, trees and bamboo (axe).
  Nodes grow back after a few days. Snakes hide in the jungle's tall grass.
- **Crafting & cooking:** axe, hoe, rat trap, bamboo clapper, fishing rod, carrying pole, lotus
  lantern; at the cooking fire: rice, soups, roasted corn, grilled fish, fish amok, samlor machu,
  samlor korko, num banh chok and pumpkin custard (sankya lapov).
- **Building:** fixed build spots. Cooking fire; family house with 3 repair stages;
  field hut; 3 bamboo fences; scarecrow. Fences wear out.
- **Threats (no combat):** birds eat crops by day, rats raid the granary every night
  until a trap is set, boars raid at night. At 19:00 you choose to keep watch (scare the
  boars yourself) or sleep (damage = threat − defence).
- **Market:** buy seeds, sell produce, repay debt (it grows 10 % every 14 days).
- **Save:** three save slots (`user://save_1.json` … `save_3.json`). Autosaves every morning and when Android pauses the app.
- **Languages:** English and Khmer (Noto Sans Khmer), switchable on the title screen and in the pause menu.
- **History notes:** Grandmother tells a story each evening, which unlocks a page that
  separates documented history from the game's fiction.

## Branches and releases

```
feature/*  ──PR──▶  dev  ──merge──▶  test  ──merge──▶  release
                    │                │                 │
                 tests only     test build (APK/IPA)   public release v<version>
```

| Branch | Use it for | What GitHub Actions does |
|---|---|---|
| `dev` | Daily work. Small changes can go straight in; bigger ones on a `feature/<name>` branch with a pull request into `dev`. | Runs the tests (`ci.yml`). |
| `test` | A version you want people to play-test. Merge `dev` into it. | Tests, then builds Android + iOS and replaces the **"test-build"** pre-release with the new files (`build-release.yml`). |
| `release` | What players get. Merge `test` into it once testers are happy. | Tests, builds, and publishes **v&lt;version&gt;** from `config/version` in `project.godot`. If that version already exists nothing is built, so bump the version first. |
| `master` | The old default branch; kept in step with `release`. | — |

A release, step by step:

```sh
git switch dev      && git pull                     # work, commit, push
git switch test     && git merge dev && git push    # → test build for testers
# testers OK? bump config/version in project.godot (e.g. 0.3.0) on dev, merge dev → test again, then:
git switch release  && git merge test && git push   # → release v0.3.0
git switch master   && git merge release && git push
```

Hotfix: branch `hotfix/<name>` from `release`, merge it into `release` (with a version bump) and back into `dev`.

Without signing secrets you get a debug-signed APK and an unsigned iOS `.ipa` (re-sign it with
AltStore/Sideloadly) plus the Xcode project; the secrets for real signing are listed at the top of
`.github/workflows/build-release.yml`. A tag push (`v1.2.3`) or **Actions → Build & Release → Run workflow**
also publishes a release.

## Tests

```sh
godot --headless --import                    # first time / after adding files
godot --headless res://tests/parse_all.tscn  # every script compiles
godot --headless res://tests/smoke_test.tscn # plays prologue → tax day, save/load, fainting
```

The smoke test checks about 140 rules (chores, story transitions, growth, raids,
fences, tax options, save round-trip, faint penalty, challenges, fishing, friendships and
requests, both festivals, new crops and seasons, ox carts, buying fields, the move to
Battambang and the epilogue). It exits with a non-zero code on failure.

Screenshots and a frame-time check, with the real game:

```sh
godot --path . res://tools/shots/shots.tscn -- /tmp/shots [title village_noon night_village …]
godot --path . res://tools/shots/bench.tscn
```

## Project layout

```
autoload/      global state: Db, GameClock, Inventory, Survival, FarmState, Weather, Progress, Story,
               Village (friendships, requests, festivals), Settings, SaveManager, Music
data/          items, crops, recipes, buildings, fish, villagers as .tres resources (all balance numbers live here)
scripts/types  ItemData, CropData, RecipeData, BuildingData, FishData, VillagerData
scripts/world  map layouts (MapData = home district, ProvinceData = Battambang), ground & farm
               drawing, pests/night raids, alms round, challenges, World; the look of the
               world: DayLight, Atmosphere (tint, clouds, mist, rain, lightning), NightGlow,
               Wildlife, Festival
scripts/objects resource nodes, build spots, NPCs, props, boar, bird, egret
scripts/player Dara's controller
scripts/ui     HUD, dialogue, menus, touch controls, title, theme, reel bar, drum bar
scripts/systems crafting & trading rules, fishing, the boat race, chol chhoung
shaders/       wind sway, water glints, cloud shadows, mist, dry-season grass
scripts/game.gd the running game: input → actions, conversations, story events
localization/  strings.csv (keys, en, km)
tests/         parse check + smoke test
art/          pixel-art PNGs (generated by tools/art/build_art.py)
tools/art/    the art generator: palette, characters, tiles, objects, icons
audio/music/  background music (day_* / night_* / rain_* / festival_* playlists)
tools/audio/  the music generator
docs/          GDD, Dev Guide, style bible, palette, licence log
```

## Decisions made while building (change freely)

- Defaults from Dev Guide §1: 1920s setting, Khmer + English, "faint and wake at home",
  tax deadline as the MVP goal.
- Stretch mode is `canvas_items` (not `viewport`) at a 480×270 base. Text stays sharp on
  phones and pixel shapes still scale cleanly.
- The ground is drawn from `MapData` rectangles with the tile art (variants, edge
  transitions, animated water), not a `TileMapLayer`. Swap `ground_layer.gd` for a
  TileMapLayer + terrain set if you want to paint maps in the editor; `FarmState` already works by tile cell.
- Scenes are built in code (`World`, `Game`) so there is nothing to merge in `.tscn` files.
  Split them into scenes when the artist starts placing real sprites.
- Corvée in Chapter 2 is 5 days or 40 coins, on top of a 100-coin head tax (guide §2.5).
  Tax day is 14 days after Chapter 2 starts. The mekhum reminds you 7 days before.
- Festivals, fishing, buffalo ploughing and story Chapters 3–5 are not implemented yet
  (guide §2.9). The ruins near the village are fictional; Ek Phnom is real but its place on the map is simplified.
- Regions: both layouts share one map size and the same fields (`PAINT`, `DECOR`, `SPOTS`,
  `PROPS`, `ALMS_ROUTE`…). `MapData.layout()` picks one from the `moved_province` flag, so the
  region is saved with `Progress`. Moving reloads `scenes/main.tscn`.

## Before a public release

- Khmer text is a **first draft**: have a native speaker review every line.
- Check every history note and story fact with a historian (guide §2.2).
- Replace the placeholder sounds, polish the art by hand where you like, and keep `docs/licence-log.md` complete.
- Set your real `package/unique_name` in `export_presets.cfg`, install the Android
  export templates + SDK (guide §6), and test on a low-end phone.
