extends "res://tests/automated/smoke_scenario.gd"

## A Gate in a closed ring of fences: heroes walk through it in either
## role, mobs have to chew it down, thieves too.

## The ring's sides are three fences long and lie this far from its middle.
const SIDE: float = 2.4
const FENCE: float = 1.6
## Turned like this, the gap between two fences is too narrow for the
## navigation mesh.
const NARROW: float = PI * 0.25
## Each side covers the end of the next.
const SHIFT: float = 0.15
## Game seconds a walk round the ring may take.
const WALK_SECONDS: float = 12.0

var _middle: Vector3 = Vector3.ZERO
## How the ring is turned.
var _turn: float = 0.0
var _gate: Gate = null
## The fence right of the Gate.
var _beside: Building = null


func run() -> void:
	print("smoke: --- gate scenario ---")
	await _start_fresh_run()
	TimeManager.stop()
	_middle = _open_ground()
	await _build_ring(NARROW)
	await _check_player()
	await _check_companion()
	await _take_ring_down()
	# The Gate away from the campfire: a mob before it has the ring on its way.
	await _build_ring(atan2(_middle.x, _middle.z))
	await _check_mobs()
	await _take_ring_down()
	await _check_thief()
	await _check_thief_shut_in()
	await _check_thief_with_a_way_round()
	await _check_kept_like_a_fence()


## The middle of a clear patch with room for the ring and a walk round it.
func _open_ground() -> Vector3:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var room: CylinderShape3D = CylinderShape3D.new()
	room.radius = 4.6
	room.height = 1.0
	query.shape = room
	query.collision_mask = BuildGhost.BLOCKING_LAYERS & ~16  # the heroes move
	for ring in range(4, 16):
		for turn in 32:
			var at: Vector3 = Vector3(ring, 0, 0).rotated(Vector3.UP, turn * TAU / 32.0)
			query.transform = Transform3D(Basis(), at + Vector3(0, 0.6, 0))
			if get_viewport().find_world_3d().direct_space_state.intersect_shape(query).is_empty():
				return at
	_fail("there is open ground for a ring")
	return Vector3.ZERO


func _build_ring(turn: float) -> void:
	_turn = turn
	for hero: Hero in Party.heroes():
		hero.set_physics_process(false)
	Party.player_hero().global_position = _middle
	Party.companion().global_position = _middle + Vector3(0.8, 0, 0)
	var walls: Array[Vector3] = []
	for side in 4:
		for along in [-1, 0, 1]:
			var is_gate: bool = side == 0 and along == 0
			var piece: Building = _spawn_building(&"gate" if is_gate else &"wooden_fence", Vector3.ZERO)
			var turned: Basis = Basis(Vector3.UP, _turn + side * PI * 0.5)
			piece.global_transform = Transform3D(turned, _middle + turned * Vector3(along * FENCE + SHIFT, 0, SIDE))
			if is_gate:
				_gate = piece as Gate
			elif side == 0 and along == 1:
				_beside = piece
			elif along == 0:
				walls.append(piece.global_position)
	BuildManager.building_placed.emit(_gate)  # has the paths worked out again
	await _paths_avoid(walls)


func _take_ring_down() -> void:
	for piece in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		piece.queue_free()
	await _clear_staged_mobs()


# --- Heroes ------------------------------------------------------------------

func _check_player() -> void:
	var player: Hero = Party.player_hero()
	player.set_physics_process(true)
	_check(not _gate.is_open, "with nobody near, the gate is shut")
	player.call("command_move", _outside(1.2))
	_check(await _walks_through(player, _outside(1.2)), "sent by a click, the player's hero goes out through the gate")
	_check(await _wait_until(_leaf_ajar, 2.0), "it opened for them")
	player.call("command_move", _outside(3.5))
	_check(await _wait_until(func() -> bool: return not _gate.is_open and absf(_leaf().rotation.y) < 0.01, WALK_SECONDS),
		"and shuts behind them")
	player.call("command_move", _middle)
	_check(await _walks_through(player, _middle), "and back in the same way")
	var behind: Vector3 = _outside(-2.0 * SIDE - 1.2)
	player.call("command_move", behind)
	_check(await _walks_through(player, behind), "sent to the ring's far side, they go out through it and round")
	# The keys walk along the world's axes, so this goes through at a slant.
	var out: Vector3 = _gate.global_basis.z
	var is_sideways: bool = absf(out.x) > absf(out.z)
	var way: Vector3 = Vector3(signf(out.x), 0, 0) if is_sideways else Vector3(0, 0, signf(out.z))
	var key: StringName = {Vector3.RIGHT: &"move_right", Vector3.LEFT: &"move_left",
		Vector3.BACK: &"move_back", Vector3.FORWARD: &"move_forward"}[way]
	player.global_position = _gate.global_position - way * 1.1
	Input.action_press(key)
	_check(await _wait_until(func() -> bool: return _gate.to_local(player.global_position).z > 0.6, WALK_SECONDS),
		"the keys walk them through it too")
	Input.action_release(key)
	player.set_physics_process(false)


func _check_companion() -> void:
	var player: Hero = Party.player_hero()
	var companion: Companion = Party.companion() as Companion
	player.global_position = _outside(4.0)
	companion.global_position = _middle
	companion.set_physics_process(true)
	companion.set_task(Companion.Task.FOLLOW_PLAYER)
	_check(await _walks_through(companion, player.global_position, companion.follow_distance + 0.2), "the companion follows them out through it")
	ResourceManager.add(&"wood", 5)
	var crate: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"storage_crate"), Transform3D(Basis(), _middle))
	companion.set_task(Companion.Task.REPAIR)
	_check(await _walks_through(companion, _middle, 2.0), "and goes in through it to build")
	_check(await _wait_until(func() -> bool: return crate.is_built(), WALK_SECONDS), "which they do")
	crate.queue_free()
	_gate.take_damage(20)
	_check(await _wait_until(func() -> bool: return _gate.current_hp == _gate.get_max_hp(), WALK_SECONDS),
		"on the same task they repair the gate")
	_check(companion.unstuck_count == 0, "and never had to climb over anything")
	companion.set_task(Companion.Task.IDLE)
	companion.set_physics_process(false)


## Whether `who` gets within `near` of `goal`, by way of the gate.
func _walks_through(who: Hero, goal: Vector3, near: float = 0.6) -> bool:
	var passed: Array[bool] = [false]
	# Looked at every physics tick: a long frame can hold the whole passage.
	var look: Callable = func() -> void:
		passed[0] = passed[0] or _gate.distance_to_footprint(who.global_position) < 0.25
	get_tree().physics_frame.connect(look)
	var arrived: bool = await _wait_until(func() -> bool:
		return Ground.distance(who.global_position, goal) <= near, WALK_SECONDS)
	get_tree().physics_frame.disconnect(look)
	return arrived and passed[0]


# --- Mobs --------------------------------------------------------------------

## The imps are after the campfire, and the ring is in their way.
func _check_mobs() -> void:
	Party.companion().global_position = -_middle
	Party.player_hero().global_position = -_middle + Vector3(1, 0, 0)
	var imp: MobDefinition = load("res://resources/mobs/shadow_imp.tres") as MobDefinition
	_spawn_mob(imp, _before(_beside))
	_check(await _wait_until(func() -> bool: return _beside.current_hp < _beside.get_max_hp(), WALK_SECONDS)
		and _gate.current_hp == _gate.get_max_hp(), "a mob before the next fence bites that and does not seek the gate")
	await _clear_staged_mobs()
	var mob: Mob = _spawn_mob(imp, _before(_gate))
	_check(await _wait_until(func() -> bool: return _gate.current_hp < _gate.get_max_hp(), WALK_SECONDS),
		"a mob before the gate bites it")
	_check(not _gate.is_open, "it stays shut for them")
	var got_in: Array[bool] = [false]
	var gate: Array = [weakref(_gate)]
	var is_down: bool = await _wait_until(func() -> bool:
		if gate[0].get_ref() == null or not (gate[0].get_ref() as Gate).is_standing():
			return true
		got_in[0] = got_in[0] or _is_inside(mob)
		return false, 60.0)
	_check(is_down and not got_in[0], "nobody gets in until it is chewed down")
	_check(await _wait_until(func() -> bool: return _is_inside(mob), WALK_SECONDS), "and then they do")
	await _clear_staged_mobs()


## A spot from where the straight way to the campfire meets `piece`.
func _before(piece: Building) -> Vector3:
	return piece.global_position + _campfire().global_position.direction_to(piece.global_position) * 1.4


func _is_inside(mob: Mob) -> bool:
	var at: Vector3 = (mob.global_position - _middle).rotated(Vector3.UP, -_turn)
	return maxf(absf(at.x), absf(at.z)) < SIDE - 0.3


# --- Thieves -----------------------------------------------------------------

## A planter with berries in the closed ring, and a gremlin before the gate.
func _check_thief() -> void:
	await _build_ring(atan2(_middle.x, _middle.z))
	var planter: BerryPlanter = _stocked_planter()
	_send_heroes_off()
	var thief: Mob = _thief(_gate.global_position + _gate.global_basis.z * 2.5)
	var bitten: Array[bool] = [false]
	_gate.damaged.connect(func(_hp: int) -> void: bitten[0] = true)
	_check(await _wait_until(func() -> bool: return bitten[0], 8.0), "a gremlin shut out by the gate bites it")
	_check(planter.berries() == 6, "and has not got at the berries yet")
	_check(await _wait_until(func() -> bool: return thief.loot_amount > 0, 40.0) and thief.loot_id == &"berries",
		"it goes on to the berries once it is through")
	_check(await _wait_until(func() -> bool: return not is_instance_valid(thief), 15.0), "and gets away by the same hole")
	await _take_ring_down()


## The hole is mended behind it.
func _check_thief_shut_in() -> void:
	await _build_ring(atan2(_middle.x, _middle.z))
	var hole: Transform3D = _gate.global_transform
	_gate.free()
	_stocked_planter()
	_send_heroes_off()
	var thief: Mob = _thief(hole.origin + hole.basis.z * 2.5)
	_check(await _wait_until(func() -> bool: return thief.loot_amount > 0, 10.0), "a gremlin takes the berries through a hole in the ring")
	var mended: Building = _spawn_building(&"wooden_fence", hole.origin)
	mended.global_transform = hole
	_check(await _wait_until(func() -> bool: return not is_instance_valid(thief), 60.0), "shut in with its loot, it bites its way out")
	await _take_ring_down()


## One fence, a little to the side of the way to the berries and back.
func _check_thief_with_a_way_round() -> void:
	_stocked_planter()
	_send_heroes_off()
	var from: Vector3 = _middle + Vector3(0, 0, 4.4)
	var fence: Building = _spawn_building(&"wooden_fence", _middle + Vector3(0.95, 0, 2.2))
	var thief: Mob = _thief(from)
	_check(await _wait_until(func() -> bool: return thief.loot_amount > 0, 15.0)
		and await _wait_until(func() -> bool: return not is_instance_valid(thief), 15.0), "a gremlin slips round a single fence, there and back")
	_check(fence.current_hp == fence.get_max_hp(), "and leaves it alone")
	await _take_ring_down()


func _stocked_planter() -> BerryPlanter:
	var planter: BerryPlanter = _spawn_building(&"berry_planter", _middle) as BerryPlanter
	planter.patch().set_berries(6)
	return planter


func _send_heroes_off() -> void:
	Party.companion().global_position = -_middle
	Party.player_hero().global_position = -_middle + Vector3(1, 0, 0)


func _thief(at: Vector3) -> Mob:
	return _spawn_mob(load("res://resources/mobs/mushroom_gremlin.tres") as MobDefinition, at)


# --- Like a fence ------------------------------------------------------------

func _check_kept_like_a_fence() -> void:
	var spot: Vector3 = _outside_of_old_gate()
	var pebble: MeshInstance3D = MeshInstance3D.new()
	pebble.mesh = SphereMesh.new()
	pebble.scale = Vector3.ONE * 0.1
	pebble.position = spot
	MakesWay.join(pebble)
	get_tree().current_scene.add_child(pebble)
	var gate: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"gate"),
		Transform3D(Basis(Vector3.UP, _turn), spot), {&"wood": 4})
	await _wait(0.1)
	_check(not pebble.visible, "dressing makes way under a gate")
	gate.complete_construction()
	gate.take_damage(15)
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	for hero: Hero in Party.heroes():
		hero.set_physics_process(false)
	var loaded: Array[Node] = get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP).filter(
		func(node: Node) -> bool: return node is Gate)
	_check(loaded.size() == 1 and loaded[0].current_hp == 25 and loaded[0].is_built()
		and Ground.distance(loaded[0].global_position, spot) < 0.01 and absf(loaded[0].global_rotation.y - _turn) < 0.01,
		"Continue brings the gate back where it was, with its 25 HP")
	if loaded.size() != 1:
		return
	var before: int = ResourceManager.get_count(&"wood")
	_check(Dismantle.dismantle(loaded[0]) and ResourceManager.get_count(&"wood") == before + 2,
		"dismantled, it gives back half its Wood")


# --- Helpers -----------------------------------------------------------------

## The spot `away` metres straight out from the gate.
func _outside(away: float) -> Vector3:
	return _gate.global_position + _gate.global_basis.z * away


func _outside_of_old_gate() -> Vector3:
	return _middle + Basis(Vector3.UP, _turn) * Vector3(SHIFT, 0, SIDE)


func _leaf() -> Node3D:
	return _gate.get_node("Visual/Leaf") as Node3D


func _leaf_ajar() -> bool:
	return _gate.is_open and absf(_leaf().rotation.y) > 0.5
