class_name BuildSpot
extends Interactable
## A fixed place where one structure (or a chain of upgrades) can be built.
## Keeps building simple for the MVP: no free placement, no overlap checks.

var spot_id: StringName
var chain: Array[StringName] = []   # BuildingData ids, built in order
var size := Vector2(24, 24)
var _solid: StaticBody2D
var _solid_size := Vector2.ZERO


func setup(id: StringName, buildings: Array[StringName], at: Vector2, footprint: Vector2, solid := Vector2.ZERO) -> void:
	spot_id = id
	chain = buildings
	position = at
	size = footprint
	_solid_size = solid
	add_hitbox(footprint)
	if solid != Vector2.ZERO:
		_solid = add_solid(solid)


func _ready() -> void:
	Progress.changed.connect(refresh)
	animated = spot_id == &"campfire"
	refresh()


func level() -> int:
	return Progress.level(spot_id)


func is_built() -> bool:
	return level() >= 1


func next_building() -> BuildingData:
	if level() >= chain.size():
		return null
	return Db.building(chain[level()])


func current_building() -> BuildingData:
	return Db.building(chain[level() - 1]) if is_built() else null


func is_unlocked() -> bool:
	var b := next_building()
	return b != null and (b.unlocked_by_flag == &"" or Progress.has_flag(b.unlocked_by_flag))


func refresh() -> void:
	# Unbuilt spots stay hidden until the story unlocks them (the house is always there).
	var show := is_built() or is_unlocked() or spot_id == &"house"
	visible = show
	set_deferred("monitorable", show)
	if _solid:
		_solid.process_mode = Node.PROCESS_MODE_INHERIT if (is_built() or spot_id == &"house") else Node.PROCESS_MODE_DISABLED
	queue_redraw()


func can_afford(b: BuildingData) -> bool:
	return Inventory.has_all(b.cost) and Inventory.money >= b.money_cost


func build() -> bool:
	var b := next_building()
	if b == null or not is_unlocked() or not can_afford(b):
		return false
	Inventory.remove_all(b.cost)
	Inventory.spend(b.money_cost)
	Progress.set_level(spot_id, level() + 1, b.durability)
	Progress.set_flag(b.id)
	return true


## Defence against a night raid while Dara sleeps.
func defence() -> int:
	var b := current_building()
	return b.defence if b else 0


func prompt() -> String:
	if spot_id == &"house":
		return tr("PROMPT_HOUSE")
	if spot_id == &"granary" and is_built():
		return tr("PROMPT_GRANARY")
	if spot_id == &"campfire" and is_built():
		return tr("PROMPT_COOK")
	var b := next_building()
	if b and not is_built():
		return tr("PROMPT_BUILD") % tr(b.name_key)
	return tr(current_building().name_key) if is_built() else ""


func interact(_player: Node) -> void:
	Game.current.use_build_spot(self)


func _draw() -> void:
	var lvl := level()
	if spot_id == &"house":
		Px.stilt_house(self, lvl, size.x)
		return
	if lvl == 0:
		Px.build_marker(self, size, _time)
		return
	match chain[0]:
		&"campfire": Px.campfire(self, true, _time)
		&"granary": Px.granary(self, Progress.has_flag(&"rat_trap_set"))
		&"field_hut": Px.field_hut(self)
		&"fence": Px.fence(self, size.x, Progress.durability(spot_id))
		&"scarecrow": Px.scarecrow(self)


func _process(delta: float) -> void:
	super(delta)
	if not animated and not is_built() and visible and spot_id != &"house":
		_time += delta
		queue_redraw()
