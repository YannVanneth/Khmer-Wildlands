class_name ResourceNode
extends Interactable
## A gatherable thing in the world. Depleted nodes grow back after some days;
## which nodes are depleted is saved in Progress by a unique id. In the jungle, wild
## bees' combs hang in some forest giants (smoke them out with a fibre torch, or get
## stung) and mushrooms come up on the floor the day it rains and the day after.

const KINDS := {
	&"branch": {"drop": &"wood", "amount": 1, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 1},
	&"stone": {"drop": &"stone", "amount": 1, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 2},
	&"fibre": {"drop": &"fibre", "amount": 2, "hits": 1, "tool": &"", "energy": 1.0, "respawn": 2},
	&"fruit": {"drop": &"wild_fruit", "amount": 2, "hits": 1, "tool": &"", "energy": 0.5, "respawn": 2},
	&"herb": {"drop": &"herb", "amount": 1, "hits": 1, "tool": &"", "energy": 0.5, "respawn": 3},
	&"tree": {"drop": &"wood", "amount": 3, "hits": 3, "tool": &"axe", "energy": 1.5, "respawn": 3},
	&"bamboo": {"drop": &"bamboo", "amount": 2, "hits": 2, "tool": &"axe", "energy": 1.5, "respawn": 3},
	&"honey": {"drop": &"wild_honey", "amount": 2, "hits": 1, "tool": &"", "energy": 3.0, "respawn": 6, "smoke": &"fibre"},
	&"mushroom": {"drop": &"mushroom", "amount": 2, "hits": 1, "tool": &"", "energy": 0.5, "respawn": 1, "after_rain": true},
}
const STING := 8.0   # health lost to the bees without smoke

var node_id: StringName
var kind: StringName
var cfg: Dictionary
var hits_left := 1
var _solid: StaticBody2D
var _fade := 0.0   # trees turn see-through while Dara is behind them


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
	if k == &"honey":   # the comb hangs high up: reach it from the foot of the tree
		add_hitbox(Vector2(18, 10))
		animated = true   # bees buzzing round it


func _ready() -> void:
	GameClock.day_started.connect(func(_d: int) -> void: refresh())
	refresh()


## Bees round a comb, trees fading for Dara (World switches it off while out of view).
func wants_process() -> bool:
	if animated:
		return true
	if not kind in [&"tree", &"bamboo"]:
		return false
	var w: World = Game.current.world if Game.current else null
	return _fade > 0.0 or (w != null and w.player != null and w.player.global_position.distance_squared_to(global_position) < 120.0 * 120.0)


func _process(delta: float) -> void:
	super(delta)
	if kind in [&"tree", &"bamboo"] and visible and Game.current and Game.current.world and Game.current.world.player:
		var p := Game.current.world.player.global_position - global_position
		var behind := absf(p.x) < 13.0 and p.y < -3.0 and p.y > -34.0
		var to := 1.0 if behind else 0.0
		if to != _fade:
			_fade = move_toward(_fade, to, delta * 4.0)
			queue_redraw()


func is_depleted() -> bool:
	return Progress.depleted.has(node_id)


## Mushrooms are up today: it rains today or rained yesterday.
static func mushrooms_up() -> bool:
	return Weather.rain_today or Weather.roll(GameClock.day - 1)[0]


## Not there to gather right now (taken, or mushrooms out of season).
func is_gone() -> bool:
	return is_depleted() or (cfg.get("after_rain", false) and not mushrooms_up())


func refresh() -> void:
	if is_depleted() and GameClock.day >= Progress.depleted[node_id]:
		Progress.depleted.erase(node_id)
		hits_left = cfg.hits
	var gone := is_gone()
	visible = not gone
	set_deferred("monitorable", not gone)
	if _solid:
		_solid.process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	queue_redraw()


func prompt() -> String:
	if is_gone():
		return ""
	if cfg.has("smoke"):
		return tr("PROMPT_HONEY") % Db.item_name(cfg.drop)
	var verb := "PROMPT_CHOP" if cfg.tool == &"axe" else "PROMPT_GATHER"
	return tr(verb) % Db.item_name(cfg.drop)


func interact(player: Node) -> void:
	if is_gone():
		return
	var game := Game.current
	if cfg.tool != &"" and not Inventory.has(cfg.tool):
		game.toast(tr("MSG_TOO_YOUNG_AXE") if Story.is_child() else tr("MSG_NEEDS_TOOL") % Db.item_name(cfg.tool))
		return
	if cfg.has("smoke"):   # a smoky torch of fibre calms the bees
		if not Inventory.remove(cfg.smoke):
			Survival.damage(STING, false)
			game.sfx(&"hurt")
			game.toast(tr("MSG_HONEY_STUNG"))
			if player is Player:
				player.shake(1.0, 0.3)
			return
		Fx.burst(get_parent(), global_position + Vector2(-12, -44), [Color(0.85, 0.84, 0.8, 0.8), Color(0.7, 0.7, 0.68, 0.7)],
			12, 14.0, 18.0, 1.2, 2.0)   # smoke drifting up round the comb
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
	if kind == &"honey":   # the comb under a branch, bees buzzing round it
		Px.sprite(self, "objects/bee_nest", 0, 1, false, Vector2(-12, -38))
		var t := Time.get_ticks_msec() / 1000.0
		for i in 5:
			var a := t * (2.0 + i * 0.4) + i * 1.7
			var p := Vector2(-12, -50) + Vector2(cos(a) * (7.0 + i), sin(a * 1.3) * 5.0)
			draw_rect(Rect2(p.round(), Vector2.ONE), Color("2f2328"))
		return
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
		&"tree": Px.sprite(self, "objects/tree", 0, 1, false, Vector2.ZERO, 1.0, Color(1, 1, 1, 1.0 - 0.55 * _fade))
		&"bamboo": Px.sprite(self, "objects/bamboo", 0, 1, false, Vector2.ZERO, 1.0, Color(1, 1, 1, 1.0 - 0.55 * _fade))
		&"mushroom": Px.sprite(self, "objects/mushrooms")
