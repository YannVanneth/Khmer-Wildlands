extends Node2D
## Small flat details scattered over open ground so the tiles never look repeated: clumps
## of grass, tiny wildflowers, pink mimosa, pebbles and clover on the grass, pebbles and
## fallen leaves on the paths. Placed from a hash of the tile (the same in every game),
## drawn once per chunk under everything, and yellowed with the grass in the dry season.

const T := MapData.T
const FRAMES := 8
const GRASS_FRAMES := [0, 0, 1, 1, 2, 3, 4, 5]   # clumps and flowers come up most
const PATH_FRAMES := [6, 7]

var tiles: PackedByteArray
var area := Rect2i()
var _items: Array[Vector3] = []   # x, y, frame


func _ready() -> void:
	material = Atmosphere.season_material()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var t := tiles[y * MapData.W + x]
			var h := _hash(x, y, 1)
			var frame := -1
			if t == T.GRASS and h < 230:
				frame = GRASS_FRAMES[_hash(x, y, 2) % GRASS_FRAMES.size()]
			elif t == T.PATH and h < 90:
				frame = PATH_FRAMES[_hash(x, y, 2) % PATH_FRAMES.size()]
			if frame >= 0:
				_items.append(Vector3(x * MapData.TILE + _hash(x, y, 3) % 10 + 3, y * MapData.TILE + _hash(x, y, 4) % 8 + 10, frame))


static func _hash(x: int, y: int, salt: int) -> int:
	return posmod((x * 92837111) ^ (y * 689287499) ^ (salt * 283923481), 1000)


func _draw() -> void:
	for it in _items:
		Px.sprite(self, "objects/ground_detail", int(it.z), FRAMES, false, Vector2(it.x, it.y))
