class_name MapData
## The village of Trapeang Chhuk and the district around it, as tile rectangles:
## the home village (north-west), the temple jungle across the river, the wide
## rice plain and the hamlet of Phum Tbong (south), the lake and its fishing
## village Kampong Prak (east), and the provincial road to Battambang (south-east).
## Edit the rectangles below to change the layout (x, y, width, height in tiles).

enum T { GRASS, PATH, WATER, PADDY, GARDEN, JUNGLE, TALL_GRASS, FOREST, SAND, BRIDGE, RUIN, PAVING }

const TILE := 16
const W := 112
const H := 72
const JUNGLE_X := 43                     # first jungle column (east of the river)
const SOLID: Array[int] = [T.WATER, T.FOREST, T.RUIN]

const PAINT := [
	# [type, x, y, w, h] — later entries paint over earlier ones
	[T.JUNGLE, 43, 0, 27, 40],
	# an Angkor-style temple ruin in the jungle: moat, sandstone platform, causeway
	[T.WATER, 48, 2, 14, 13],
	[T.PAVING, 49, 3, 12, 11],
	[T.PAVING, 54, 14, 2, 3],
	[T.WATER, 40, 0, 3, 72],              # the river
	[T.BRIDGE, 40, 18, 3, 2],
	[T.BRIDGE, 40, 56, 3, 2],             # the southern bridge on the provincial road
	[T.WATER, 22, 4, 5, 4],               # lotus pond
	[T.SAND, 13, 1, 7, 5],                # pagoda courtyard
	[T.PATH, 11, 10, 2, 9],               # Dara's yard → gate → main road
	[T.PATH, 1, 17, 39, 2],               # main road, west edge to the bridge
	[T.PATH, 20, 5, 2, 12],               # pagoda lane beside the yard, past the pond
	[T.PATH, 11, 19, 2, 3],               # down to the paddy
	[T.PATH, 30, 19, 2, 3],               # down to the market
	[T.PATH, 29, 6, 2, 11],               # to the neighbours' houses
	[T.PATH, 18, 30, 21, 2],              # lane along the southern houses
	[T.PATH, 30, 29, 2, 1],               # market → southern lane
	[T.SAND, 27, 22, 11, 7],              # market square
	[T.GARDEN, 15, 12, 4, 3],             # family vegetable garden (inside the fence)
	[T.PADDY, 4, 22, 13, 7],              # family rice paddy
	# --- the south: the wide rice plain (Srae Thom) and the hamlet of Phum Tbong
	[T.PATH, 23, 32, 2, 36],              # the south road, through the forest strip
	[T.PATH, 1, 56, 39, 2],               # the cross road to the southern bridge
	[T.PADDY, 10, 42, 11, 6],             # field for sale 1
	[T.PADDY, 27, 42, 11, 6],             # field for sale 2
	[T.PADDY, 3, 60, 18, 7],              # field for sale 3 (the big one)
	[T.PATH, 25, 63, 15, 2],              # Phum Tbong's lane
	# --- the east: jungle trail, the lake and the fishing village Kampong Prak
	[T.PATH, 43, 18, 2, 8],               # from the bridge into the jungle
	[T.PATH, 43, 24, 37, 2],              # jungle trail to the lake
	# (the lake and its shore are painted from LAKE)
	[T.PATH, 76, 26, 2, 30],              # lake road south to the provincial road
	# --- the south-east plain and the provincial road
	[T.PATH, 43, 56, 68, 2],              # the provincial road, east to Battambang
	[T.WATER, 50, 44, 7, 4],              # lotus marsh
	[T.TALL_GRASS, 60, 60, 6, 4],
	[T.TALL_GRASS, 90, 40, 5, 4],
	[T.FOREST, 88, 62, 23, 9],
	[T.FOREST, 43, 64, 12, 7],
	[T.TALL_GRASS, 44, 5, 3, 4],
	[T.TALL_GRASS, 52, 19, 6, 5],
	[T.TALL_GRASS, 44, 28, 4, 5],
	[T.FOREST, 58, 26, 3, 3],
	[T.FOREST, 0, 35, 40, 5],             # forest edge south of the paddy (boars come from here)
	[T.FOREST, 43, 38, 27, 2],            # the jungle's southern edge
	[T.FOREST, 0, 0, 112, 1],             # map border
	[T.FOREST, 0, 0, 1, 72],
	[T.FOREST, 111, 0, 1, 72],
	[T.FOREST, 0, 71, 112, 1],
]

## Bamboo fences, as runs of cells: ["h", x0, x1, y] or ["v", x, y0, y1] (inclusive).
## Dara's yard: cols 3–18, rows 7–15, with a gate onto the road at cols 11–12.
const FENCES := [
	["h", 2, 19, 6], ["v", 2, 7, 15], ["v", 19, 7, 15],
	["h", 2, 10, 16], ["h", 13, 19, 16],
]

## Resource nodes: [kind, tile x, tile y] — placed where they'd really be found:
## fallen branches under trees and at the yard's edge, stones by water, fibre in
## damp grass, fruit and herbs in the wild.
const NODES := [
	# Dara's yard and the village (child-reachable: prologue needs 3 wood and 2 stones)
	["branch", 5, 14], ["branch", 16, 15], ["branch", 2, 3], ["branch", 10, 3], ["branch", 36, 3],
	["branch", 22, 29], ["branch", 38, 34], ["branch", 24, 11], ["branch", 1, 21],
	["stone", 38, 10], ["stone", 38, 25], ["stone", 38, 14], ["stone", 23, 9], ["stone", 27, 8], ["stone", 25, 3],
	["fibre", 27, 6], ["fibre", 17, 21], ["fibre", 2, 24], ["fibre", 36, 29], ["fibre", 21, 20],
	["fruit", 37, 6], ["fruit", 2, 27], ["tree", 35, 2], ["tree", 11, 4], ["tree", 3, 4], ["tree", 39, 24], ["tree", 26, 21],
	# jungle
	["tree", 45, 4], ["tree", 45, 10], ["tree", 46, 2], ["tree", 62, 10], ["tree", 44, 15], ["tree", 57, 17],
	["tree", 61, 22], ["tree", 49, 31], ["tree", 55, 34], ["tree", 60, 34], ["tree", 46, 36],
	["bamboo", 45, 7], ["bamboo", 58, 18], ["bamboo", 45, 24], ["bamboo", 54, 28], ["bamboo", 61, 29],
	["herb", 47, 18], ["herb", 59, 31], ["herb", 51, 35], ["herb", 46, 14],
	["fruit", 56, 21], ["fruit", 46, 12], ["fibre", 49, 26], ["fibre", 62, 16], ["fibre", 50, 18],
	["stone", 53, 23], ["stone", 45, 33], ["stone", 62, 4],
	["tree", 66, 6], ["tree", 68, 14], ["tree", 66, 33], ["bamboo", 67, 20],
	# the south plain and Phum Tbong
	["branch", 2, 45], ["branch", 38, 52], ["branch", 13, 69], ["stone", 39, 44], ["stone", 39, 60],
	["fibre", 22, 52], ["fibre", 2, 55], ["fibre", 38, 59], ["fruit", 5, 44], ["tree", 2, 50],
	["tree", 36, 51], ["tree", 6, 54], ["herb", 16, 51],
	# the east and the lake
	["tree", 72, 4], ["tree", 74, 12], ["tree", 73, 33], ["tree", 95, 36], ["tree", 105, 38],
	["tree", 62, 66], ["tree", 85, 66], ["tree", 100, 60], ["bamboo", 71, 8], ["bamboo", 98, 44],
	["fruit", 74, 20], ["fruit", 104, 46], ["herb", 72, 30], ["herb", 80, 48], ["stone", 79, 30],
	["stone", 65, 50], ["fibre", 88, 46], ["fibre", 57, 49], ["fibre", 70, 62], ["branch", 90, 38],
	["branch", 66, 44],
]

## Decorations: [kind, tile x, tile y]
const DECOR := [
	# sugar palms: along the paddy dikes (the classic Cambodian skyline; the family taps
	# those, see PROPS) and the roads
	["palm", 21, 3], ["palm", 34, 20], ["palm", 30, 33], ["palm", 39, 29],
	["palm", 24, 19], ["palm", 6, 19], ["palm", 38, 4],
	# Dara's yard: banana plants, flowers, jars
	["banana", 3, 8], ["banana", 18, 9], ["banana", 3, 15], ["flowers", 6, 12], ["flowers", 15, 10],
	["flowers", 9, 15], ["clay_jars", 5, 9],
	# landmarks
	["pagoda", 16, 5], ["sala", 27, 13], ["signpost", 38, 16], ["boat", 41, 8], ["boat", 41, 27],
	# neighbours and their yards
	["house_gable", 31, 9], ["house_hipped", 35, 14], ["haystack", 34, 10], ["banana", 38, 8],
	["flowers", 28, 11], ["clay_jars", 37, 12], ["flowers", 33, 15],
	# paddy edge
	["haystack", 19, 27], ["haystack", 20, 21], ["haystack", 1, 29],
	# market
	["fish_stall", 35, 23], ["pottery_mat", 35, 27], ["well", 28, 27],
	["mango_tree", 37, 20], ["flowers", 27, 21],
	# more village families: each house with its own yard
	["house_keung", 6, 5], ["laundry", 9, 2],                                    # north of Dara's yard
	["house_tiled", 31, 5], ["buffalo_tied", 34, 7], ["laundry", 27, 2],         # a better-off family
	["house_hut", 21, 34], ["clay_jars", 18, 33], ["laundry", 15, 33],           # southern lane
	["house_gable", 27, 34], ["flowers", 31, 32],
	["house_hipped", 34, 34], ["buffalo_tied", 37, 33], ["banana", 36, 31],
	["house_keung", 23, 25], ["granary_small", 26, 25], ["clay_jars", 21, 28],  # east of the paddy
	["house_gable", 25, 29],
	# village life of the 1920s
	["spirit_house", 23, 12],      # neak ta shrine near the big tree
	["net_rack", 39, 21],          # fishing nets drying by the river
	# the temple ruin across the river (fictional, inspired by Angkor Wat)
	["temple", 54.5, 11], ["naga_head", 53, 16], ["naga_head", 56, 16],
	["root_tree", 51, 13], ["root_tree", 59, 13], ["ruins_stone", 50, 6], ["ruins_stone", 60, 9],
	["ruins_stone", 57, 13],
	# the rice plain: sugar palms on the dikes, haystacks, a grazing buffalo
	["palm", 9, 42], ["palm", 9, 47], ["palm", 21, 42], ["palm", 26, 42], ["palm", 38, 41], ["palm", 38, 47],
	["palm", 2, 60], ["palm", 2, 66], ["palm", 21, 66], ["palm", 15, 58], ["palm", 30, 53], ["palm", 12, 55],
	["haystack", 8, 49], ["haystack", 26, 49], ["buffalo_tied", 14, 54],
	# Phum Tbong
	["house_keung", 27.5, 62], ["house_gable", 33, 62], ["house_hut", 37.5, 62],
	["house_hipped", 29, 69], ["house_hut", 36, 69], ["well", 32.5, 67], ["spirit_house", 26, 60],
	["clay_jars", 25.5, 66], ["banana", 39, 66], ["flowers", 31, 65], ["laundry", 34, 66],
	# Kampong Prak, the fishing village on stilts
	# (the houses stand on the flood plain: on the sand in the dry season, in the water in the wet)
	["house_stilt", 89, 6], ["house_stilt", 85.5, 10], ["house_stilt", 87.5, 22], ["house_stilt", 99, 28],
	["house_stilt", 104, 24], ["fish_stall", 82, 17], ["fish_rack", 81, 20], ["net_rack", 81, 9],
	["spirit_house", 79, 13], ["boat", 90, 10], ["boat", 98, 18], ["boat", 94, 23], ["boat", 87, 17],
	["lotus", 98, 26], ["lotus", 105, 9], ["clay_jars", 86, 31], ["laundry", 104, 31],
	["palm", 79, 4], ["palm", 79, 21], ["palm", 108, 33],
	# along the provincial road
	["sala", 60, 55], ["signpost", 78, 55], ["mango_tree", 48, 55],
	["palm", 55, 59], ["palm", 66, 55], ["palm", 72, 59], ["palm", 84, 55], ["palm", 92, 59], ["palm", 99, 59],
	["lotus", 51, 46], ["lotus", 55, 45],
]

## Villagers going about their day: [id, tile x, tile y, wander radius in px].
## They're out from 06:00 to 19:00 and greet Dara.
const VILLAGERS := [
	["phalla", 9, 5, 10.0],     # weaving under her house
	["sok", 20, 26, 22.0],      # farmer by the paddy and the haystack
	["ta_mao", 27, 14, 8.0],    # resting at the sala
	["sreymom", 29, 26, 14.0],  # drawing water at the well
	["pich", 22, 14, 30.0],     # children playing under the big tree
	["bora", 23, 16, 30.0],
	["chea", 17, 49, 24.0],     # old farmer looking over the plain
	["nary", 30, 66, 16.0],     # Phum Tbong, by the well
	["rith", 89, 15, 6.0],      # fishing off the pier
	["mealea", 80, 17, 4.0],    # the lake market
	["samnang", 82, 26, 20.0],  # the fisherman's boy
]

## Daily routines of the villagers: [from hour, tile x, tile y, activity]. The last entry
## is always "home" (they go inside); before the first one they are still at home.
## Activities: farm, water, sell, weave, mend, fish, herd, study, pray, play, rest, eat.
## Boys learned to read at the pagoda (wat) school; girls helped at home and at the well.
const ROUTINES := {
	&"phalla": [[6.0, 9, 5, "weave"], [11.0, 9, 4, "eat"], [13.0, 34, 26, "sell"], [16.5, 9, 5, "weave"],
		[18.5, 9, 4, "home"]],
	&"sok": [[6.0, 21, 25, "farm"], [11.0, 20, 33, "eat"], [13.0, 21, 24, "farm"], [16.5, 27, 14, "rest"],
		[18.0, 20, 33, "home"]],
	&"ta_mao": [[6.0, 20, 5, "pray"], [8.0, 27, 14, "rest"], [11.0, 25, 30, "eat"], [13.0, 27, 14, "rest"],
		[17.0, 23, 13, "pray"], [18.5, 25, 30, "home"]],
	&"sreymom": [[6.0, 28, 28, "water"], [8.0, 29, 32, "farm"], [11.0, 27, 33, "eat"], [13.0, 33, 25, "sell"],
		[16.0, 28, 28, "water"], [18.0, 27, 33, "home"]],
	&"pich": [[6.0, 29, 28, "water"], [9.0, 22, 15, "play"], [11.0, 27, 33, "eat"], [13.0, 22, 15, "play"],
		[17.0, 29, 28, "water"], [17.75, 27, 33, "home"]],
	&"bora": [[6.0, 19, 4, "study"], [10.0, 23, 16, "play"], [11.0, 34, 33, "eat"], [13.0, 23, 16, "play"],
		[16.0, 36, 32, "herd"], [18.0, 34, 33, "home"]],
	&"chea": [[6.0, 15, 53, "herd"], [9.0, 5, 52, "farm"], [11.0, 27, 63, "eat"], [13.0, 15, 53, "herd"],
		[17.0, 26, 61, "pray"], [18.0, 27, 63, "home"]],
	&"nary": [[6.0, 32, 68, "water"], [8.0, 33, 63, "weave"], [11.0, 33, 63, "eat"], [13.0, 35, 59, "farm"],
		[16.5, 32, 68, "water"], [18.0, 33, 63, "home"]],
	&"rith": [[6.0, 90, 15, "fish"], [11.0, 81, 12, "eat"], [13.0, 81, 10, "mend"], [15.5, 91, 14, "fish"],
		[18.0, 81, 12, "home"]],
	&"mealea": [[6.0, 80, 17, "sell"], [17.5, 81, 7, "home"]],
	&"samnang": [[6.0, 82, 26, "play"], [11.0, 81, 12, "eat"], [13.0, 88, 15, "fish"], [17.0, 82, 26, "play"],
		[18.0, 81, 12, "home"]],
}

## Village dogs: [coat, tile x, tile y] near the house they belong to.
const DOGS := [["tan", 23, 33], ["black", 32, 33], ["spotted", 33, 8], ["tan", 31, 66], ["spotted", 87, 33]]

## Chickens pecking around yards: [tile x, tile y].
const CHICKENS := [[5, 13], [6, 14], [3, 12], [19, 33], [23, 32], [33, 6], [28, 66], [29, 67], [36, 66],
	[85, 33]]

## Rice fields Dara's family can buy with their savings:
## [id, x, y, w, h (the PADDY rect above), price in coins, sign tile x, sign tile y].
const FIELDS := [
	[&"field_1", 10, 42, 11, 6, 150, 22, 45],
	[&"field_2", 27, 42, 11, 6, 220, 25, 45],
	[&"field_3", 3, 60, 18, 7, 350, 22, 61],
]
## Named places: discovering one shows a toast and marks it on the map.
## [id (also the AREA_<ID> string key), x, y, w, h]
const AREAS := [
	[&"village", 1, 1, 39, 34],
	[&"temple", 48, 2, 14, 15],
	[&"jungle", 43, 0, 27, 38],
	[&"plain", 1, 40, 39, 16],
	[&"tbong", 25, 58, 15, 13],
	[&"lake", 78, 2, 33, 32],
	[&"road", 43, 52, 68, 8],
]
## The lake: a natural shoreline that swells over its banks in the wet season (the flood
## pulse of the Tonle Sap) and draws back in the dry season, leaving sand flats where the
## stilt houses stand. A cell is water while its distance in the (wobbly) ellipse is under
## `wet` (wet season) or `dry`; a sandy shore rings it out to `shore`. The pier crosses it.
const LAKE := {"center": Vector2(97.0, 15.5), "radii": Vector2(13.6, 14.2), "dry": 0.8, "wet": 1.0, "shore": 1.22,
	"bounds": Rect2i(78, 1, 33, 33), "pier": Rect2i(82, 14, 10, 2)}
## What kind of water each pool is, for fishing: [kind, x, y, w, h]. Water tiles outside
## these rectangles are the river; the flooded paddy is "paddy" in the wet season.
const WATERS := [
	[&"pond", 22, 4, 5, 4],      # the lotus pond by the pagoda
	[&"pond", 48, 2, 14, 13],    # the temple moat
	[&"pond", 50, 44, 7, 4],     # the lotus marsh by the road
	[&"lake", 78, 1, 33, 33],
]
## The festivals (see Festival), in tiles: Buddhist flags strung along the roads [x0, y0, x1, y1];
## the Water Festival boat race on the lake (lane A start/finish, lane B start/finish), the race
## drum on the shore, where the crowd watches, the water where lanterns float at night and where
## Dara sets his own; the New Year sand stupas at the pagoda and where the village gathers.
const FESTIVAL := {
	"flags": [[2, 16.5, 39, 16.5], [20.5, 4, 20.5, 16], [27, 21.3, 38, 21.3], [80.5, 4, 80.5, 30]],
	"race": [Vector2(92, 12), Vector2(108, 12), Vector2(92, 16), Vector2(108, 16)],
	"race_spot": Vector2(81, 13.3),
	"crowd": Vector2(80, 11.5),
	"lanterns": Rect2(86, 4, 23, 24),
	"float_spot": Vector2(90.5, 14.6),
	"stupas": [Vector2(23, 2), Vector2(25, 1.5), Vector2(27, 2), Vector2(24, 3.3), Vector2(26, 3.3)],
	"gather": Vector2(24, 11),
	"sel": Vector2(22.0, 1.6),   # where neighbours bring offerings on the holy days,
	"sel_dir": Vector2.LEFT,   #   facing the pagoda
}
## Lost palm-leaf pages hidden around the district, each with a village tale: [number, x, y].
const PAGES := [[1, 58, 4], [2, 57.5, 46], [3, 63, 31], [4, 23, 69], [5, 107, 30], [6, 64, 58]]
## Spots in the family yard where Dara can set out a decoration (tile positions).
const YARD := [Vector2(4.3, 10.8), Vector2(7.1, 14.3), Vector2(7.9, 12.4), Vector2(13.2, 14.4), Vector2(13.9, 12.6),
	Vector2(2.9, 10.2)]
## Ox carts that take Dara between places he has found, for a small fare: [area, x, y].
const CART_STOPS := [[&"village", 32, 28], [&"tbong", 36, 55], [&"lake", 78.5, 27], [&"road", 103, 54]]
const PROVINCE_SIGN := Vector2(108, 55)   # the milestone at the end of the provincial road

# --- anchors every layout defines (see ProvinceData for the other region) ---------------
const HOME := Vector2(11, 11)             # in front of the family house; dogs leave the yard alone
const BARRIERS := [Vector2(40, 19), Vector2(40, 57)]   # children may not cross these bridges
const POND_MAX_X := 37                    # water west of this column uses the still-pond tiles
const POND := Vector2(24, 8)              # where Dara fills the bucket
const STALL := Vector2(31, 23)
const FENCE_LINE_Y := 31
const BOAR_Y := 35                        # boars come out of the forest on this row
## Build spots: [id, upgrade chain, tile x, tile y, size, solid footprint]
const SPOTS := [
	[&"house", [&"house_1", &"house_2", &"house_3"], 9.5, 9, Vector2(64, 56), Vector2(60, 12)],
	[&"granary", [&"granary"], 14, 9, Vector2(26, 30), Vector2(22, 8)],
	[&"campfire", [&"campfire"], 13, 11, Vector2(16, 12), Vector2.ZERO],
	[&"field_hut", [&"field_hut"], 18.5, 24, Vector2(28, 28), Vector2(22, 6)],
	[&"scarecrow", [&"scarecrow"], 10, 20, Vector2(16, 24), Vector2.ZERO],
	[&"fence_0", [&"fence"], 5, 31, Vector2(46, 12), Vector2.ZERO],
	[&"fence_1", [&"fence"], 9, 31, Vector2(46, 12), Vector2.ZERO],
	[&"fence_2", [&"fence"], 13, 31, Vector2(46, 12), Vector2.ZERO],
]
## Story props: [kind, tile x, tile y]
const PROPS := [["coop", 4, 13], ["water_jar", 6.5, 10], ["tax_table", 24, 15], ["stele", 53, 13],
	["province_sign", 108, 55], ["notice_board", 32, 16], ["family_buffalo", 14.6, 20.6],
	# the family's sugar palms round the paddy, and the stove where the sap is boiled down
	["sugar_palm", 3, 22], ["sugar_palm", 3, 26], ["sugar_palm", 17, 22], ["sugar_palm", 17, 28],
	["sugar_palm", 7, 30], ["sugar_palm", 15, 30], ["sugar_palm", 1, 12], ["sugar_stove", 16, 31]]
## Where the family and story NPCs stand: id -> tile (x, y) of their feet.
const NPC_SPOTS := {
	&"grandma": Vector2(7, 11), &"mother": Vector2(17, 10), &"father": Vector2(9, 11),
	&"trader": Vector2(28, 24), &"mekhum": Vector2(26, 16), &"vannak": Vector2(33, 21),
	&"heng": Vector2(33.5, 25.5),   # the peddler, every seventh day
}
## The monks' alms round: waypoints in tiles; a third value pauses there (seconds) at a household.
const ALMS_ROUTE := [
	[20, 6], [20, 16], [12, 17, 7.0], [20, 17], [29, 17, 5.0], [30, 17], [30, 22, 5.0],
	[30, 30], [22, 30, 6.0], [30, 30], [30, 17], [20, 17], [20, 6],
]
const HEN_SPOTS := [Vector2(6, 18), Vector2(15, 20), Vector2(9, 21), Vector2(18, 18)]
const BUFFALO_ROAD := [14, 36, 18]        # stray buffaloes stand on this road: x from, x to, row
const BUFFALO_HOME := Vector2(34, 7)      # where the neighbours' buffalo is usually tied

const ProvinceData := preload("res://scripts/world/province_data.gd")


## The map being played: the home district, or Battambang after the family moves.
static func layout() -> Script:
	return ProvinceData if in_province() else load("res://scripts/world/map_data.gd")


static func in_province() -> bool:
	return Progress.has_flag(&"moved_province")


## The field (from FIELDS) that contains `cell`, or an empty array.
static func field_at(cell: Vector2i) -> Array:
	for f in layout().FIELDS:
		if Rect2i(f[1], f[2], f[3], f[4]).has_point(cell):
			return f
	return []


## The map's tiles. The lake (if the layout has one) follows the season: `wet` -1 = now.
static func paint(wet := -1) -> PackedByteArray:
	var tiles := PackedByteArray()
	tiles.resize(W * H)
	tiles.fill(T.GRASS)
	var L := layout()
	for p in L.PAINT:
		for y in range(p[2], p[2] + p[4]):
			for x in range(p[1], p[1] + p[3]):
				tiles[y * W + x] = p[0]
	if L.get_script_constant_map().has("LAKE"):
		_paint_lake(tiles, L.LAKE, Weather.is_wet() if wet < 0 else wet == 1)
	return tiles


## How far `cell` is from the lake's middle, in its wobbly ellipse (1 = the wet-season shore).
static func lake_d(lake: Dictionary, x: int, y: int) -> float:
	var c: Vector2 = lake.center
	var r: Vector2 = lake.radii
	var dx := (x + 0.5 - c.x) / r.x
	var dy := (y + 0.5 - c.y) / r.y
	var th := atan2(dy, dx)
	var wob := 1.0 + 0.07 * sin(3.0 * th + 1.0) + 0.045 * sin(5.0 * th + 2.3) + 0.03 * sin(8.0 * th + 0.4)
	return Vector2(dx, dy).length() * wob


static func _paint_lake(tiles: PackedByteArray, lake: Dictionary, wet: bool) -> void:
	var b: Rect2i = lake.bounds
	var line: float = lake.wet if wet else lake.dry
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			var i := y * W + x
			if tiles[i] == T.FOREST:   # the map's edge
				continue
			var d := lake_d(lake, x, y)
			if d < line:
				tiles[i] = T.WATER
			elif d < lake.shore and tiles[i] == T.GRASS:
				tiles[i] = T.SAND
	var pier: Rect2i = lake.pier
	for y in range(pier.position.y, pier.end.y):
		for x in range(pier.position.x, pier.end.x):
			tiles[y * W + x] = T.BRIDGE


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) / 2.0


static func cell_bottom(x: float, y: float) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)
