class_name MapData
## The village of Trapeang Chhuk, the river and the jungle, as tile rectangles.
## Edit the rectangles below to change the layout (x, y, width, height in tiles).

enum T { GRASS, PATH, WATER, PADDY, GARDEN, JUNGLE, TALL_GRASS, FOREST, SAND, BRIDGE, RUIN }

const TILE := 16
const W := 64
const H := 40
const JUNGLE_X := 43                     # first jungle column (east of the river)
const SOLID: Array[int] = [T.WATER, T.FOREST, T.RUIN]

const PAINT := [
	# [type, x, y, w, h] — later entries paint over earlier ones
	[T.JUNGLE, 43, 0, 21, 40],
	[T.WATER, 40, 0, 3, 40],              # the river
	[T.BRIDGE, 40, 18, 3, 2],
	[T.WATER, 22, 4, 5, 4],               # lotus pond
	[T.PATH, 11, 10, 2, 9],               # house → main path
	[T.PATH, 11, 17, 29, 2],              # main path to the bridge
	[T.PATH, 30, 19, 2, 4],               # path to the market
	[T.PATH, 19, 10, 2, 7],               # path to the pond
	[T.PATH, 20, 8, 3, 2],
	[T.SAND, 13, 1, 7, 5],                # pagoda courtyard
	[T.PATH, 19, 6, 2, 4],                # path down from the pagoda
	[T.SAND, 27, 22, 11, 7],              # market square
	[T.GARDEN, 15, 12, 6, 3],             # family vegetable garden
	[T.PADDY, 4, 22, 13, 7],              # family rice paddy
	[T.TALL_GRASS, 46, 6, 5, 4],
	[T.TALL_GRASS, 52, 19, 6, 5],
	[T.TALL_GRASS, 44, 28, 4, 5],
	[T.TALL_GRASS, 56, 10, 4, 3],
	[T.FOREST, 50, 14, 3, 3],
	[T.FOREST, 58, 26, 3, 3],
	[T.RUIN, 57, 2, 2, 2],                # ruins teaser (a later update)
	[T.RUIN, 60, 2, 2, 3],
	[T.RUIN, 57, 5, 1, 1],
	[T.FOREST, 0, 35, 40, 5],             # forest edge south of the paddy (boars come from here)
	[T.FOREST, 0, 0, 64, 1],              # map border
	[T.FOREST, 0, 0, 1, 40],
	[T.FOREST, 63, 0, 1, 40],
	[T.FOREST, 43, 38, 21, 2],
]

## Resource nodes: [kind, tile x, tile y]
const NODES := [
	["branch", 17, 8], ["branch", 25, 10], ["branch", 14, 19], ["branch", 33, 15], ["branch", 5, 16], ["branch", 28, 13],
	["branch", 8, 15], ["stone", 38, 10], ["stone", 38, 25], ["stone", 37, 14], ["stone", 21, 9], ["stone", 27, 8],
	["fibre", 3, 16], ["fibre", 21, 19], ["fibre", 35, 30], ["fibre", 26, 20], ["fibre", 2, 30],
	["fruit", 36, 6], ["fruit", 2, 27], ["tree", 33, 4], ["tree", 11, 4], ["tree", 3, 4], ["tree", 36, 33], ["tree", 22, 32],
	# jungle
	["tree", 45, 4], ["tree", 48, 10], ["tree", 54, 5], ["tree", 60, 8], ["tree", 44, 15], ["tree", 57, 17],
	["tree", 61, 22], ["tree", 49, 31], ["tree", 55, 34], ["tree", 60, 34], ["tree", 46, 36],
	["bamboo", 52, 9], ["bamboo", 58, 14], ["bamboo", 45, 24], ["bamboo", 54, 28], ["bamboo", 61, 29],
	["herb", 47, 18], ["herb", 59, 31], ["herb", 51, 35], ["herb", 48, 8],
	["fruit", 56, 21], ["fruit", 46, 12], ["fibre", 49, 26], ["fibre", 61, 15], ["fibre", 53, 12],
	["stone", 53, 24], ["stone", 45, 33], ["stone", 59, 6],
]

## Decorations that only block movement: [kind, tile x, tile y]
const DECOR := [
	["palm", 3, 19], ["palm", 18, 20], ["palm", 21, 3], ["palm", 34, 20], ["palm", 37, 31], ["palm", 26, 31],
	["palm_ladder", 2, 9], ["palm", 20, 29], ["palm", 2, 33], ["house_gable", 31, 9], ["house_hipped", 35, 14],
	["pagoda", 16, 5], ["ox_cart", 33, 27], ["clay_jars", 36, 24], ["clay_jars", 5, 31],
]


static func paint() -> PackedByteArray:
	var tiles := PackedByteArray()
	tiles.resize(W * H)
	tiles.fill(T.GRASS)
	for p in PAINT:
		for y in range(p[2], p[2] + p[4]):
			for x in range(p[1], p[1] + p[3]):
				tiles[y * W + x] = p[0]
	return tiles


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) / 2.0


static func cell_bottom(x: float, y: float) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)
