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
	if spot_id in [&"house", &"campfire"]:   # the family's lamps and cooking fire at night
		add_to_group(&"night_lights")
		var l := PointLight2D.new()
		l.texture = Atmosphere.light_texture()
		l.color = Color(1.0, 0.7, 0.4) if spot_id == &"house" else Color(1.0, 0.6, 0.3)
		l.texture_scale = 1.4 if spot_id == &"house" else 0.9
		l.position = Vector2(0, -10 if spot_id == &"house" else -4)
		l.enabled = false
		l.set_meta(&"base", 0.6 if spot_id == &"house" else 0.85)
		l.add_to_group(&"lamp_lights" if spot_id == &"house" else &"fire_lights")
		add_child(l)
	refresh()


func draw_windows(ci: CanvasItem, lamps: float) -> void:
	if spot_id == &"house":
		ci.draw_set_transform(global_position)
		Px.sprite(ci, "objects/house_lit", clampi(level(), 0, 3), 4, false, Vector2.ZERO, size.x / 64.0, Color(1, 1, 1, lamps))


func draw_halos(ci: CanvasItem, lamps: float, dark: float, halo: Texture2D) -> void:
	ci.draw_set_transform(global_position)
	if spot_id == &"house":
		for p in Px.lit_spots("objects/house_lit", 4, size.x / 64.0):
			ci.draw_texture_rect(halo, Rect2(p - Vector2(11, 9), Vector2(22, 18)), false, Color(1.0, 0.62, 0.3, 0.45 * lamps))
	elif is_built() and dark > 0.05:   # the campfire's warm halo, flickering
		var f := 0.85 + 0.15 * sin(_time * 13.0) + 0.05 * sin(_time * 31.0)
		ci.draw_texture_rect(halo, Rect2(-18, -24, 36, 30), false, Color(1.0, 0.5, 0.18, 0.7 * dark * f))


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
