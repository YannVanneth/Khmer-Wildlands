extends Node2D
## Draws the ground from MapData with the tiles in res://art/tiles: 4 variants
## per type, soft transitions (grass fringes, forest canopy, shore foam, paddy
## dikes) and two-frame water. Two instances are used: a static one (drawn once)
## and an animated one that only redraws the water and flooded paddy tiles, which
## keeps cheap phones fast. Swap for a TileMapLayer + terrain set later if the
## artist prefers painting maps in the editor.

const T := MapData.T
const GRASSY: Array[int] = [T.GRASS, T.JUNGLE, T.TALL_GRASS]
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]   # N E S W
const SHEETS := {
	T.GRASS: "grass", T.PATH: "path", T.GARDEN: "garden", T.JUNGLE: "jungle",
	T.TALL_GRASS: "tall_grass", T.FOREST: "forest", T.SAND: "sand", T.BRIDGE: "bridge", T.RUIN: "ruin",
	T.PAVING: "paving",
}
const WATER_FRAME_SECONDS := 0.8

var tiles: PackedByteArray
var area := Rect2i(0, 0, MapData.W, MapData.H)   # the chunk of the map this layer draws
var pond_max_x: int = MapData.layout().POND_MAX_X
var animated := false          # true = only water/flooded paddy, redrawn each water frame
var _cells: Array[Vector2i] = []


func _ready() -> void:
	Weather.changed.connect(_rebuild)   # the paddy dries out in the dry season
	_rebuild()


func _is_animated_tile(t: int) -> bool:
	return t == T.WATER or (t == T.PADDY and Weather.is_wet())


func _rebuild() -> void:
	_cells.clear()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if _is_animated_tile(at(x, y)) == animated:
				_cells.append(Vector2i(x, y))
	queue_redraw()
var _frame := 0
var _t := 0.0


func _process(delta: float) -> void:
	if not animated:
		return
	if _cells.is_empty():
		return
	_t += delta
	if _t >= WATER_FRAME_SECONDS:
		_t = 0.0
		_frame = 1 - _frame
		queue_redraw()


func at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= MapData.W or y >= MapData.H:
		return T.FOREST
	return tiles[y * MapData.W + x]


func _draw() -> void:
	var s := MapData.TILE
	for cell in _cells:
		var x := cell.x
		var y := cell.y
		var t := at(x, y)
		var pos := Vector2(x * s, y * s)
		# variant 3 (flowers, pebbles) is rarer so the ground stays calm
		var h := (x * 73856093) ^ (y * 19349663)
		var v := 3 if posmod(h, 11) == 0 else posmod(h, 3)
		match t:
			T.WATER:
				_tile("tiles/pond" if x < pond_max_x else "tiles/water", pos, v + _frame * 4, 4)
			T.PADDY:
				if Weather.is_wet():
					_tile("tiles/paddy", pos, v + _frame * 4, 4)
				else:
					_tile("tiles/paddy_dry", pos, v, 1)
			_:
				_tile("tiles/" + SHEETS[t], pos, v, 1)
		for d in 4:
			var n := at(x + DIRS[d].x, y + DIRS[d].y)
			if n == t:
				continue
			if t == T.PADDY:
				_tile("tiles/edge_bund", pos, d, 1)
			elif t == T.WATER and n != T.BRIDGE:
				_tile("tiles/edge_foam", pos, d, 1)
			elif t in [T.PATH, T.SAND, T.GARDEN] and n in GRASSY:
				_tile("tiles/edge_grass", pos, d, 1)
			elif t == T.GRASS and n == T.JUNGLE:
				_tile("tiles/edge_jungle", pos, d, 1)
			if n == T.FOREST and t != T.RUIN:
				_tile("tiles/edge_canopy", pos, d, 1)
		if t == T.BRIDGE:   # hand rails along the river side
			if at(x, y - 1) == T.WATER:
				draw_rect(Rect2(pos, Vector2(s, 2)), Color("845537"))
			if at(x, y + 1) == T.WATER:
				draw_rect(Rect2(pos + Vector2(0, s - 2), Vector2(s, 2)), Color("845537"))


## Draws frame `i` of a 16-px tile sheet laid out with `rows` rows of 4 (or 1 row).
func _tile(path: String, pos: Vector2, i: int, rows: int) -> void:
	var t := Px.tex(path)
	var s := MapData.TILE
	var cols := t.get_width() / s
	draw_texture_rect_region(t, Rect2(pos, Vector2(s, s)), Rect2((i % cols) * s, (i / cols) * s, s, s))
