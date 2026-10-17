class_name ResourceNode
extends Interactable
## A gatherable thing in the world. Depleted nodes grow back after some days;
## which nodes are depleted is saved in Progress by a unique id.

const KINDS := {
	&"branch": {"drop": &"wood", "amount": 1, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 1},
	&"stone": {"drop": &"stone", "amount": 1, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 2},
	&"fibre": {"drop": &"fibre", "amount": 2, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 2},
	&"fruit": {"drop": &"wild_fruit", "amount": 2, "hits": 1, "tool": &"", "energy": 0.5, "respawn": 2},
	&"herb": {"drop": &"herb", "amount": 1, "hits": 1, "tool": &"", "energy": 0.5, "respawn": 3},
	&"tree": {"drop": &"wood", "amount": 3, "hits": 3, "tool": &"axe", "energy": 1.5, "respawn": 3},
	&"bamboo": {"drop": &"bamboo", "amount": 2, "hits": 2, "tool": &"axe", "energy": 1.5, "respawn": 3},
}

var node_id: StringName
var kind: StringName
var cfg: Dictionary
var hits_left := 1
var _solid: StaticBody2D


func setup(k: StringName, cell: Vector2i) -> void:
	kind = k
	cfg = KINDS[k]
	node_id = StringName("%s_%d_%d" % [k, cell.x, cell.y])
	position = MapData.cell_bottom(cell.x, cell.y)
	hits_left = cfg.hits
	add_hitbox(Vector2(14, 14))
	if k in [&"tree", &"bamboo"]:
		_solid = add_solid(Vector2(8, 5))
	if k in [&"tree", &"bamboo", &"fruit", &"herb", &"fibre"]:
		material = Atmosphere.sway_material()   # leaves move in the wind
	if k == &"tree":
		add_to_group(&"leafy")   # strong wind blows leaves off it


func _ready() -> void:
	GameClock.day_started.connect(func(_d: int) -> void: refresh())
	refresh()


func is_depleted() -> bool:
	return Progress.depleted.has(node_id)


func refresh() -> void:
	if is_depleted() and GameClock.day >= Progress.depleted[node_id]:
		Progress.depleted.erase(node_id)
		hits_left = cfg.hits
	var gone := is_depleted()
	visible = not gone
	set_deferred("monitorable", not gone)
	if _solid:
		_solid.process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	queue_redraw()


func prompt() -> String:
	if is_depleted():
		return ""
	var verb := "PROMPT_CHOP" if cfg.tool == &"axe" else "PROMPT_GATHER"
	return tr(verb) % Db.item_name(cfg.drop)


func interact(player: Node) -> void:
	if is_depleted():
		return
	var game := Game.current
	if cfg.tool != &"" and not Inventory.has(cfg.tool):
		game.toast(tr("MSG_TOO_YOUNG_AXE") if Story.is_child() else tr("MSG_NEEDS_TOOL") % Db.item_name(cfg.tool))
		return
	Survival.spend_energy(cfg.energy)
	hits_left -= 1
	shake()
	if player is Player:
		player.act(&"swing" if cfg.tool == &"axe" else &"pick")
	game.sfx(&"chop" if cfg.tool == &"axe" else &"pick")
	if cfg.tool == &"axe":
		Fx.chips(get_parent(), global_position + Vector2(0, -8))
	else:
		Fx.burst(get_parent(), global_position + Vector2(0, -4), [Color("8dc06a"), Color("5f9a4e"), Color("dcbc8c")], 5, 30.0, 25.0, 0.4)
	if hits_left > 0:
		return
	Inventory.add(cfg.drop, cfg.amount)
	Progress.add_count(StringName("gathered_" + String(cfg.drop)), cfg.amount)
	game.gained(cfg.drop, cfg.amount)
	Progress.depleted[node_id] = GameClock.day + cfg.respawn
	refresh()


func _draw() -> void:
	match kind:   # soft shadows first (the sun is in the top-left)
		&"tree": Px.shadow(self, 24, 5.0, 3)
		&"bamboo": Px.shadow(self, 14, 4.0, 2)
		&"fruit", &"herb": Px.shadow(self, 16, 4.0, 1)
	match kind:
		&"branch": Px.sprite(self, "objects/branches")
		&"stone": Px.sprite(self, "objects/rock")
		&"fibre": Px.sprite(self, "objects/fibre")
		&"fruit": Px.sprite(self, "objects/bush_fruit")
		&"herb": Px.sprite(self, "objects/bush_herb")
		&"tree": Px.sprite(self, "objects/tree")
		&"bamboo": Px.sprite(self, "objects/bamboo")
