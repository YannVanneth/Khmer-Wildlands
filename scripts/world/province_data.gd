extends RefCounted
## Battambang province, late 1920s: where the family moves for a better life.
## The same fields as MapData (same map size and tile types) so World, the alms
## round, pests and challenges can build either region. West bank: the family's
## new farm and big paddy. Across the Sangker river: the provincial town with
## shophouses, a market and a rice mill. South-east: the ruins of Wat Ek Phnom.

const T := MapData.T

const PAINT := [
	[T.WATER, 54, 0, 4, 72],              # the Sangker river
	[T.BRIDGE, 54, 20, 4, 2],
	[T.BRIDGE, 54, 50, 4, 2],
	# west bank: the family's new farm
	[T.PATH, 1, 20, 53, 2],               # the road along the west bank to the town bridge
	[T.PATH, 14, 14, 2, 6],               # yard → gate → road
	[T.PATH, 14, 22, 2, 3],               # down to the paddy
	[T.GARDEN, 18, 15, 4, 3],
	[T.WATER, 26, 9, 5, 4],               # the farm pond
	[T.PADDY, 4, 25, 30, 11],             # the family's big paddy
	[T.PATH, 36, 22, 2, 28],              # field lane
	[T.PATH, 19, 38, 18, 2],
	[T.PADDY, 4, 41, 14, 8],              # field for sale
	[T.PADDY, 22, 41, 12, 8],             # field for sale
	[T.TALL_GRASS, 40, 30, 6, 5],
	[T.TALL_GRASS, 44, 52, 7, 5],
	# east bank: Battambang town
	[T.SAND, 58, 15, 30, 5],              # packed earth in front of the shophouses
	[T.SAND, 58, 22, 30, 7],
	[T.PATH, 58, 20, 50, 2],              # the main street
	[T.SAND, 60, 2, 14, 7],               # pagoda courtyard
	[T.PATH, 66, 9, 2, 11],               # pagoda lane
	[T.SAND, 74, 23, 12, 8],              # market square
	[T.PATH, 66, 22, 2, 28],              # south lane to the lower bridge road
	[T.PATH, 58, 50, 9, 2],
	[T.SAND, 88, 22, 14, 5],              # the rice mill yard
	# south-east: Wat Ek Phnom, an Angkorian temple ruin in its moat
	[T.PATH, 100, 22, 2, 22],
	[T.WATER, 92, 46, 17, 17],
	[T.PAVING, 93, 47, 15, 15],
	[T.PAVING, 99, 44, 3, 3],             # causeway across the moat
	[T.TALL_GRASS, 70, 56, 8, 5],
	[T.FOREST, 62, 36, 14, 8],            # a wooded hill east of town
	[T.FOREST, 0, 62, 54, 9],             # the forest edge south of the fields (boars)
	[T.FOREST, 0, 0, 112, 1],
	[T.FOREST, 0, 0, 1, 72],
	[T.FOREST, 111, 0, 1, 72],
	[T.FOREST, 0, 71, 112, 1],
]

const FENCES := [
	["h", 6, 22, 7], ["v", 6, 8, 18], ["v", 22, 8, 18],
	["h", 6, 13, 19], ["h", 16, 22, 19],
]

const NODES := [
	["branch", 3, 10], ["branch", 25, 16], ["branch", 44, 24], ["branch", 2, 52], ["branch", 48, 40],
	["stone", 53, 12], ["stone", 53, 34], ["stone", 31, 14], ["stone", 59, 44],
	["fibre", 40, 12], ["fibre", 46, 36], ["fibre", 20, 52], ["fibre", 72, 58], ["fibre", 88, 40],
	["fruit", 3, 4], ["fruit", 46, 6], ["fruit", 84, 46],
	["tree", 4, 3], ["tree", 34, 4], ["tree", 47, 9], ["tree", 50, 30], ["tree", 39, 56], ["tree", 60, 60],
	["tree", 80, 64], ["tree", 88, 54], ["tree", 106, 8], ["tree", 76, 40],
	["bamboo", 45, 13], ["bamboo", 51, 44], ["bamboo", 78, 54],
	["herb", 42, 46], ["herb", 82, 58], ["herb", 110, 44],
]

const DECOR := [
	# the farm: palms on the dikes, banana plants, jars
	["palm", 3, 25], ["palm", 19, 41], ["palm", 34, 48],
	["banana", 7, 9], ["banana", 21, 9], ["flowers", 16, 9], ["clay_jars", 20, 13], ["haystack", 38, 26],
	# west-bank neighbours
	["house_tiled", 30, 17], ["house_gable", 38, 17], ["house_hipped", 46, 17], ["buffalo_tied", 46, 12],
	["house_keung", 44, 30], ["granary_small", 48, 33], ["spirit_house", 25, 19], ["laundry", 41, 13],
	["palm", 50, 19], ["palm", 26, 4],
	# the town: pagoda, shophouses, market, rice mill
	["pagoda", 67, 7], ["flowers", 62, 8], ["flowers", 72, 8],
	["shophouse", 60.5, 19], ["shophouse", 64, 19], ["shophouse", 70, 19], ["shophouse", 73.5, 19],
	["shophouse", 77, 19], ["shophouse", 80.5, 19], ["shophouse", 84, 19],
	["shophouse", 61, 26], ["shophouse", 70.5, 26], ["shophouse", 89, 30], ["shophouse", 92.5, 30],
	["stall", 79, 25], ["fish_stall", 83, 29], ["pottery_mat", 76, 29], ["well", 80, 30],
	["rice_mill", 95, 19], ["haystack", 91, 25], ["mango_tree", 86, 24],
	["palm", 58, 15], ["palm", 99, 15], ["palm", 106, 24],
	["boat", 55, 8], ["boat", 56, 36], ["net_rack", 59, 32],
	# shade trees and kerosene lamps along the main street, an ox cart in from the farms
	["mango_tree", 64.6, 24.5], ["mango_tree", 59.2, 23.6],
	["street_lamp", 62, 22.2], ["street_lamp", 68.6, 22.2], ["street_lamp", 75, 22.2], ["street_lamp", 81, 22.2],
	["street_lamp", 87.2, 22.2], ["street_lamp", 93, 22.2], ["street_lamp", 99, 22.2], ["street_lamp", 104.4, 22.2],
	["ox_cart", 87.5, 27.5],
	# Wat Ek Phnom
	["temple", 100.5, 57], ["naga_head", 98, 45], ["naga_head", 103, 45], ["root_tree", 95, 50],
	["root_tree", 106, 50], ["ruins_stone", 94, 60], ["ruins_stone", 107, 59], ["lotus", 93, 64],
	["lotus", 109, 47],
]

const VILLAGERS := [
	["kosal", 34, 21, 18.0],    # the neighbour on the west-bank road
	["sophea", 77, 25, 6.0],    # market woman in town
	["lim", 92, 24, 5.0],       # the rice merchant at the mill
	["chanthy", 73.5, 22, 6.0], # the seamstress at her shophouse
	["kid_boy", 63, 12, 26.0],  # town children, at the pagoda school and at play
	["kid_girl", 72, 12, 26.0],
]

## Daily routines (see MapData.ROUTINES).
const ROUTINES := {
	&"kosal": [[6.0, 46, 13, "herd"], [9.0, 40, 24, "farm"], [11.0, 38, 18, "eat"], [13.0, 40, 24, "farm"],
		[17.0, 46, 13, "herd"], [18.0, 38, 18, "home"]],
	&"sophea": [[6.0, 77, 25, "sell"], [11.0, 77, 25, "eat"], [12.0, 77, 25, "sell"], [17.5, 61, 27, "home"]],
	&"lim": [[6.5, 92, 24, "sell"], [11.0, 92, 24, "eat"], [12.0, 92, 24, "sell"], [17.0, 95, 20, "home"]],
	&"chanthy": [[6.5, 73.5, 22, "weave"], [11.0, 73.5, 22, "eat"], [12.0, 73.5, 22, "weave"], [18.0, 70.5, 27, "home"]],
	&"kid_boy": [[7.0, 66, 10, "study"], [10.0, 63, 12, "play"], [11.5, 61, 27, "eat"], [13.0, 63, 12, "play"],
		[17.5, 61, 27, "home"]],
	&"kid_girl": [[7.0, 72, 12, "play"], [11.5, 70.5, 27, "eat"], [13.0, 72, 12, "play"], [17.5, 70.5, 27, "home"]],
}

const DOGS := [["black", 30, 18], ["tan", 71, 28]]
const CHICKENS := [[9, 17], [10, 18], [29, 18], [71, 29]]

const FIELDS := [
	[&"pfield_1", 4, 41, 14, 8, 400, 19, 44],
	[&"pfield_2", 22, 41, 12, 8, 350, 35, 44],
]

const AREAS := [
	[&"farm", 1, 1, 53, 50],
	[&"town", 58, 1, 50, 32],
	[&"ekphnom", 90, 43, 21, 22],
]

const WATERS := [[&"pond", 26, 9, 5, 4], [&"pond", 92, 46, 17, 17]]
## Festivals (see MapData.FESTIVAL): the boat race runs up the Sangker river between the bridges.
const FESTIVAL := {
	"flags": [[58, 19.5, 107, 19.5], [1, 19.5, 53, 19.5], [66.5, 9, 66.5, 19]],
	"race": [Vector2(55, 47), Vector2(55, 24), Vector2(57, 47), Vector2(57, 24)],
	"race_spot": Vector2(59.5, 46),
	"crowd": Vector2(60, 36),
	"lanterns": Rect2(54, 22, 4, 27),
	"float_spot": Vector2(59.5, 49.5),
	"stupas": [Vector2(61, 4), Vector2(62.5, 6.5), Vector2(72.5, 4), Vector2(71.5, 6.5), Vector2(61.5, 8.5)],
	"gather": Vector2(68, 11),
	"sel": Vector2(64.5, 8.6),   # where neighbours bring offerings on the holy days,
	"sel_dir": Vector2.UP,   #   facing the pagoda
}   # the farm pond, Ek Phnom's moat
const CART_STOPS := [[&"farm", 8, 23], [&"town", 103, 25]]
const PAGES := [[7, 102, 51], [8, 63, 46]]
const YARD := [Vector2(7.8, 10.8), Vector2(15.6, 12.5), Vector2(10.6, 17.1), Vector2(6.9, 14.7), Vector2(16.7, 10.0),
	Vector2(17.1, 17.7)]
const HOME := Vector2(14, 15)
const BARRIERS := []
const POND_MAX_X := 40
const POND := Vector2(28, 13)
const STALL := Vector2(-100, -100)        # Neang Kim's stall stayed in the old village
const FENCE_LINE_Y := 37
const BOAR_Y := 62
const SPOTS := [
	[&"house", [&"house_1", &"house_2", &"house_3"], 11.5, 12, Vector2(64, 56), Vector2(60, 12)],
	[&"granary", [&"granary"], 19, 12, Vector2(26, 30), Vector2(22, 8)],
	[&"campfire", [&"campfire"], 16, 16, Vector2(16, 12), Vector2.ZERO],
	[&"field_hut", [&"field_hut"], 36.5, 33, Vector2(28, 28), Vector2(22, 6)],
	[&"scarecrow", [&"scarecrow"], 25, 23, Vector2(16, 24), Vector2.ZERO],
	[&"fence_0", [&"fence"], 6, 37, Vector2(46, 12), Vector2.ZERO],
	[&"fence_1", [&"fence"], 10, 37, Vector2(46, 12), Vector2.ZERO],
	[&"fence_2", [&"fence"], 14, 37, Vector2(46, 12), Vector2.ZERO],
	[&"fence_3", [&"fence"], 22, 37, Vector2(46, 12), Vector2.ZERO],
	[&"fence_4", [&"fence"], 26, 37, Vector2(46, 12), Vector2.ZERO],
	[&"fence_5", [&"fence"], 30, 37, Vector2(46, 12), Vector2.ZERO],
]
const PROPS := [["coop", 8, 17], ["water_jar", 8.5, 13], ["stele_ekphnom", 97.5, 48], ["notice_board", 83.5, 24], ["family_buffalo", 2.5, 24],
	["sugar_palm", 3, 31], ["sugar_palm", 34, 25], ["sugar_palm", 34, 35], ["sugar_palm", 2, 16], ["sugar_stove", 39, 23.5]]
const NPC_SPOTS := {
	&"grandma": Vector2(9, 14), &"mother": Vector2(19, 15), &"father": Vector2(13, 15),
	&"heng": Vector2(75, 25.5),
}
const ALMS_ROUTE := [
	[67, 9], [67, 20], [56, 20], [40, 20, 5.0], [30, 20, 5.0], [15, 20, 7.0], [30, 20], [56, 20],
	[67, 20], [72, 20, 5.0], [80, 20, 5.0], [67, 20], [67, 9],
]
const HEN_SPOTS := [Vector2(8, 22), Vector2(20, 23), Vector2(26, 18), Vector2(31, 23)]
const BUFFALO_ROAD := [24, 50, 20]
const BUFFALO_HOME := Vector2(46, 12)
