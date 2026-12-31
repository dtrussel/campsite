extends Node

## BuildManager
##
## Autoload that owns build-mode state and the active placement ghost.
## On enter_build_mode a BuildGhost of the building follows the cursor
## and says whether it can go there. A click spends the resources via
## ResourceManager and spawns the real building. Stays in build mode
## after a placement so the player can drop several buildings in a row.
##
## Fences and walls snap to the ends of others (FenceSnap) and are drawn
## as a row with a drag (FenceLine): the row is placed when the button is
## let go, so a plain click places its one piece then.
##
## A placed building is a *blueprint* (see
## Building) that the hero walks over to and hammers up; XP comes when
## it is finished (`building_completed`). Clicking an unstarted
## blueprint in build mode takes it back with a full refund.

signal build_mode_entered(definition: BuildingDefinition)
signal build_mode_exited
## The player chose `definition` on the bar, but it is not on offer yet.
signal choice_refused(definition: BuildingDefinition, reason: String)
signal building_placed(building: Node)
signal building_completed(building: Node)
## A building stands here in place of the one it was upgraded from.
signal building_upgraded(building: Node)
signal blueprint_removed(building: Node)
## A building or blueprint is gone, for whatever reason.
signal building_removed(building: Node)
## A finished building stands somewhere else now.
signal building_moved(building: Node)
signal placement_validity_changed(is_valid: bool)

const BUILDINGS_DIR: String = "res://resources/buildings/"
const GROUND_GROUP: StringName = &"ground"
## How many buildings have a number key.
const NUMBER_KEYS: int = 10
const BUILD_XP_REWARD: int = 5
const WOOD_ID: StringName = &"wood"
const BUILDERS_KNACK: StringName = &"builders_knack"

var _definitions: Array[BuildingDefinition] = []
var _by_id: Dictionary = {}                  # StringName -> BuildingDefinition

var _active_definition: BuildingDefinition = null
var _ghost: BuildGhost = null
## The spot at another piece's end the ghost has snapped to, or null.
var _snapped: FenceSnap.Spot = null
## The row being drawn, or null; its ghosts after the first, and which of
## its pieces would be placed.
var _line: FenceLine = null
var _line_ghosts: Array[BuildGhost] = []
var _line_paid: Array[bool] = []
## The finished building the ghost stands for, or null for a new one.
var _move: BuildingMove = null
var _is_valid: bool = false
var _has_ground_hit: bool = false
var _cursor: Vector3 = Vector3.ZERO  # on the ground
var _ghost_yaw_degrees: float = 0.0  # kept between placements
## The party's Builder's Knack discount in Wood, or -1 when it must be
## worked out again. The HUD asks cost_of() for every building each
## frame, so it is cached; PerkManager.perks_changed (a card taken,
## perks restored, a reset, a hero leaving) clears it.
var _wood_off: int = -1


func _ready() -> void:
	_load_definitions()
	# PerkManager is the next autoload but one: connect once it is ready.
	_connect_perks.call_deferred()


func _connect_perks() -> void:
	if not PerkManager.perks_changed.is_connected(clear_cost_cache):
		PerkManager.perks_changed.connect(clear_cost_cache)


## Forgets the cached Wood discount (cost_of works it out again).
func clear_cost_cache() -> void:
	_wood_off = -1


## What `definition` costs now: its `cost`, less the party's perks. The
## Builder's Knack perk takes its `value` in Wood
## off, never below 0; an item that drops to 0 is left out. Spending,
## refunds, can-afford checks and the build bar all go through it.
func cost_of(definition: BuildingDefinition) -> Dictionary:
	if definition == null:
		return {}
	return less_perks(definition.cost)


## `price` as the party pays it. All that is built or upgraded is paid for
## through this.
func less_perks(price: Dictionary) -> Dictionary:
	var cost: Dictionary = price.duplicate()
	var wood_off: int = _wood_discount()
	if wood_off > 0:
		for key in cost.keys():
			if StringName(key) == WOOD_ID:
				var left: int = maxi(0, int(cost[key]) - wood_off)
				if left > 0:
					cost[key] = left
				else:
					cost.erase(key)
	return cost


func _wood_discount() -> int:
	if _wood_off < 0:
		_wood_off = _party_wood_discount()
	return _wood_off


func _party_wood_discount() -> int:
	var party: Array[Node] = get_tree().get_nodes_in_group("player")
	party.append_array(get_tree().get_nodes_in_group("companions"))
	for member in party:
		if PerkManager.has_flag(member, BUILDERS_KNACK):
			var perk: PerkDefinition = PerkManager.get_definition(BUILDERS_KNACK)
			return roundi(perk.value) if perk != null else 0
	return 0


## The buildings on the build bar, in its order: all but those the profile
## has not unlocked. BuildOffer says which of them can be built yet.
func get_known_definitions() -> Array[BuildingDefinition]:
	return _definitions.filter(func(definition: BuildingDefinition) -> bool: return BuildingUnlocks.is_open(definition.id))


## Every building there is: also those not unlocked and those that only an
## upgrade makes.
func get_all_definitions() -> Array[BuildingDefinition]:
	var all: Array[BuildingDefinition] = []
	all.assign(_by_id.values())
	return all


func get_definition(id: StringName) -> BuildingDefinition:
	return _by_id.get(id, null) as BuildingDefinition


func get_active_definition() -> BuildingDefinition:
	return _active_definition


## Whether the chosen building can go where the ghost stands now.
func can_place_here() -> bool:
	return _is_valid


func is_in_build_mode() -> bool:
	return _ghost != null


func enter_build_mode(definition: BuildingDefinition) -> bool:
	return definition != null and BuildOffer.is_on(definition) and _show_ghost_of(definition)


func _show_ghost_of(definition: BuildingDefinition) -> bool:
	if definition.get_scene() == null:
		return false
	if is_in_build_mode():
		_destroy_ghost()
	_active_definition = definition
	if not _spawn_ghost(definition):
		_active_definition = null
		return false
	build_mode_entered.emit(definition)
	_update_validity(false, true)  # force initial emit
	return true


## Picks up a finished building: build mode with it as the ghost, until it
## is put down or the move is cancelled (exit_build_mode, nightfall). One
## that stands can be moved whether or not it is on offer now.
func start_move(building: Building) -> bool:
	if BuildingMove.reason_off(building) != "" or not _show_ghost_of(building.definition):
		return false
	_ghost_yaw_degrees = building.global_rotation_degrees.y
	_move = BuildingMove.new(building)
	return true


## Whether build mode is on for moving a building, not for a new one.
func is_moving() -> bool:
	return _move != null


func exit_build_mode() -> void:
	if not is_in_build_mode() and _active_definition == null:
		return
	_destroy_ghost()
	_active_definition = null
	build_mode_exited.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_playing() or Party.is_player_down():
		return
	if event.is_action_pressed("toggle_build_mode"):
		if is_in_build_mode():
			exit_build_mode()
		else:
			for definition in get_known_definitions():
				if enter_build_mode(definition):
					break
		return

	if not is_in_build_mode():
		return

	if event.is_action_pressed("rotate_building"):
		if _line == null:
			_ghost_yaw_degrees = fmod(_ghost_yaw_degrees + 90.0, 360.0)
		get_viewport().set_input_as_handled()
	elif _selected_number(event) > 0:
		_select_index(_selected_number(event) - 1)
	elif event.is_action_pressed("confirm_build"):
		if _active_definition.draws_lines and not is_moving():
			_begin_line()
		else:
			_try_confirm()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel_build") or event.is_action_pressed("pause"):
		if _line != null:
			_drop_line()
		else:
			exit_build_mode()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_in_build_mode():
		return
	if is_moving() and not _move.can_go_on():
		exit_build_mode()
		return
	_update_ghost_transform()
	if _line == null:
		_update_validity(_compute_validity(), false)
		return
	_lay_line()
	# Asked for, not waited for as an event: the button may be let go over
	# the HUD, or while the game is paused.
	if not Input.is_action_pressed("confirm_build"):
		_finish_line()


## Which building the number key pressed stands for, counted along the build
## bar: 1-9, then 10 for the 0 key. 0 when it is none of them.
func _selected_number(event: InputEvent) -> int:
	for n in range(1, NUMBER_KEYS + 1):
		if event.is_action_pressed("select_building_%d" % n):
			return n
	return 0


func _select_index(idx: int) -> void:
	var known: Array[BuildingDefinition] = get_known_definitions()
	if idx >= 0 and idx < known.size():
		choose(known[idx])


## The number key of the building at `idx` along the build bar: "1" to
## "9", then "0"; blank for the rest, which are by click only.
static func number_key(idx: int) -> String:
	return str((idx + 1) % 10) if idx < NUMBER_KEYS else ""


## The player picks `definition` in build mode, by its picture on the
## build bar or its number key. One not on offer yet leaves the choice as
## it was. Not during a move.
func choose(definition: BuildingDefinition) -> void:
	if not is_in_build_mode() or is_moving() or definition == _active_definition:
		return
	if BuildOffer.is_on(definition):
		enter_build_mode(definition)
	else:
		choice_refused.emit(definition, BuildOffer.reason_off(definition))


func _begin_line() -> void:
	_update_ghost_transform()
	if _has_ground_hit:
		_line = FenceLine.new(_cursor, _ghost.global_transform, _active_definition.footprint_size, _snapped)


## Shows the row from where the drag began to the cursor: green what will
## be placed, red what does not fit or cannot be paid for.
func _lay_line() -> void:
	var places: Array[Transform3D] = _line.places(_cursor, FenceSnap.standing(get_tree(), _active_definition.snap_family))
	while _line_ghosts.size() < places.size() - 1:
		_line_ghosts.append(_make_ghost(_active_definition))
	while _line_ghosts.size() > places.size() - 1:
		_line_ghosts.pop_back().queue_free()
	var ghosts: Array[BuildGhost] = [_ghost]
	ghosts.append_array(_line_ghosts)
	var fits: Array[bool] = []
	for i in ghosts.size():
		ghosts[i].visible = true
		ghosts[i].global_transform = places[i]
		fits.append(ghosts[i].blockers().is_empty())
	var cost: Dictionary = cost_of(_active_definition)
	var stash: Dictionary = {}
	for id in cost:
		stash[id] = ResourceManager.get_count(StringName(id))
	_line_paid = FenceLine.paid(fits, cost, stash)
	_update_validity(_line_paid.has(true), false)
	for i in ghosts.size():
		ghosts[i].show_valid(_line_paid[i])


func _finish_line() -> void:
	var places: Array[Transform3D] = [_ghost.global_transform]
	for ghost in _line_ghosts:
		places.append(ghost.global_transform)
	var is_placed: Array[bool] = _line_paid
	_drop_line()
	if places.size() == 1:
		_try_confirm()  # a click, which may take a blueprint back
		return
	for i in places.size():
		if is_placed[i]:
			_pay_and_place(places[i])
	_update_validity(_compute_validity(), true)


## Ends the drag and places nothing.
func _drop_line() -> void:
	_line = null
	_line_paid = []
	for ghost in _line_ghosts:
		ghost.queue_free()
	_line_ghosts.clear()


func _pay_and_place(where: Transform3D) -> void:
	var cost: Dictionary = cost_of(_active_definition)
	if get_tree().current_scene == null or not ResourceManager.spend_costs(cost):
		return
	# It refunds what was paid, even if the perks change before it is
	# taken back (the save keeps it too).
	place_blueprint(_active_definition, where, cost)


func _try_confirm() -> void:
	if is_moving():
		_put_down()
		return
	var unstarted: Building = _blueprint_under_ghost()
	if unstarted != null:
		remove_blueprint(unstarted)
		_update_validity(_compute_validity(), true)
		return
	if not _is_valid:
		return
	if _active_definition == null or _active_definition.get_scene() == null:
		return
	_pay_and_place(_ghost.global_transform if _ghost != null else Transform3D.IDENTITY)
	# Force a validity re-eval so the ghost flips to red if the cost can
	# no longer be afforded after spending.
	_update_validity(_compute_validity(), true)


func _put_down() -> void:
	if not _is_valid or not _move.can_go_on():
		return
	var building: Building = _move.building
	_move.put_down(_ghost.global_transform)
	building_moved.emit(building)
	exit_build_mode()


## The building the ghost may overlap and does not snap to, or null.
func _moved_building() -> Building:
	return _move.building if is_moving() else null


## Puts down a paid-for blueprint of `definition` at `where`. `paid` is
## the cost Dictionary paid for it, refunded if it is taken back; null
## refunds cost_of at that time.
func place_blueprint(definition: BuildingDefinition, where: Transform3D, paid: Variant = null) -> Building:
	var building: Building = definition.get_scene().instantiate() as Building
	building.start_as_blueprint(0.0, paid)
	get_tree().current_scene.add_child(building)
	building.global_transform = where
	building_placed.emit(building)
	AudioManager.play_sfx(&"stone_place", building.global_position)
	Fx.burst(&"dust", building.global_position)
	return building


## Takes back a blueprint nobody has started on, refunding its cost.
func remove_blueprint(building: Building) -> bool:
	if building == null or not building.is_blueprint() or building.build_progress > 0.0:
		return false
	if building.definition != null:
		var paid: Dictionary = building.paid_cost() if building.has_paid_cost() else cost_of(building.definition)
		for id in paid.keys():
			ResourceManager.add(StringName(id), int(paid[id]))
	Fx.burst(&"dust", building.global_position)
	AudioManager.play_sfx(&"ui_click")
	building.remove_from_group(Building.BLUEPRINT_GROUP)
	blueprint_removed.emit(building)
	building.queue_free()
	return true


## The blueprint or upgrade that has waited longest (the hero's next job).
func next_build_site() -> Building:
	var oldest: Building = null
	for group in [Building.BLUEPRINT_GROUP, Upgrade.GROUP]:
		for node in get_tree().get_nodes_in_group(group):
			var building: Building = node as Building
			if building != null and building.is_standing() and (oldest == null or building.site_number < oldest.site_number):
				oldest = building
	return oldest


## Called by Building.complete_construction(): the builder (or the
## player) gets the build XP.
func on_construction_finished(building: Building, builder: Node) -> void:
	_award_build_xp(builder, &"build")
	building_completed.emit(building)


## Called by Upgrade: `building` has become what it was upgraded to. Its XP
## has a source of its own, since only new buildings count as built.
func on_upgrade_finished(building: Building, builder: Node) -> void:
	_award_build_xp(builder, &"upgrade")
	building_upgraded.emit(building)


func _award_build_xp(builder: Node, source: StringName) -> void:
	var earner: Node = builder
	if earner == null:
		var players: Array = get_tree().get_nodes_in_group("player")
		earner = players[0] if not players.is_empty() else null
	if earner != null:
		ProgressionManager.award_xp(earner, BUILD_XP_REWARD, source)


func _blueprint_under_ghost() -> Building:
	if _ghost == null or not _has_ground_hit:
		return null
	for body in _ghost.blockers():
		var building: Building = body as Building
		if building != null and is_instance_valid(building) and building.is_blueprint() and building.build_progress <= 0.0:
			return building
	return null


func _spawn_ghost(definition: BuildingDefinition) -> bool:
	if get_tree().current_scene == null:
		return false
	_ghost = _make_ghost(definition)
	return true


func _make_ghost(definition: BuildingDefinition) -> BuildGhost:
	var ghost: BuildGhost = BuildGhost.new(definition)
	get_tree().current_scene.add_child(ghost)
	return ghost


func _destroy_ghost() -> void:
	if is_moving():
		_move.end()
		_move = null
	_drop_line()
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_snapped = null
	_has_ground_hit = false
	_is_valid = false


func _update_ghost_transform() -> void:
	if _ghost == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		_ghost.visible = false
		_has_ground_hit = false
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var direction: Vector3 = camera.project_ray_normal(mouse_pos)
	var space: PhysicsDirectSpaceState3D = _ghost.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin, origin + direction * 200.0
	)
	query.collision_mask = 1  # ground layer only
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty() or not (hit.collider is Node):
		_ghost.visible = false
		_has_ground_hit = false
		return
	var collider: Node = hit.collider
	if not collider.is_in_group(GROUND_GROUP):
		# The raycast hit something on layer 1 that isn't the ground
		# (e.g. the player). Treat as no ground hit so the ghost hides.
		_ghost.visible = false
		_has_ground_hit = false
		return
	_cursor = hit.position
	_has_ground_hit = true
	if _line != null:
		return  # _lay_line puts the row's ghosts in place
	_ghost.visible = true
	var yaw: float = deg_to_rad(_ghost_yaw_degrees)
	_snapped = FenceSnap.find(_cursor, yaw, _active_definition.footprint_size,
		FenceSnap.standing(get_tree(), _active_definition.snap_family, _moved_building()))
	_ghost.global_transform = _snapped.place if _snapped != null else Transform3D(Basis(Vector3.UP, yaw), _cursor)


func _compute_validity() -> bool:
	if not _has_ground_hit:
		return false
	if _active_definition == null:
		return false
	if not is_moving() and not (BuildOffer.is_on(_active_definition) and ResourceManager.can_afford(cost_of(_active_definition))):
		return false
	return _ghost != null and _ghost.blockers(_moved_building()).is_empty()


func _update_validity(is_valid: bool, force: bool) -> void:
	if not force and is_valid == _is_valid:
		return
	_is_valid = is_valid
	if _ghost != null:
		_ghost.show_valid(is_valid)
	placement_validity_changed.emit(is_valid)


func _load_definitions() -> void:
	_definitions.clear()
	_by_id.clear()
	for loaded in DefinitionLoader.load_all(BUILDINGS_DIR):
		var def: BuildingDefinition = loaded as BuildingDefinition
		if def == null:
			push_warning("BuildManager: %s is not a BuildingDefinition" % loaded.resource_path)
		elif def.id == &"":
			push_warning("BuildManager: %s has empty id; skipping" % loaded.resource_path)
		elif def.get_scene() == null:
			push_warning("BuildManager: %s has no scene; skipping" % loaded.resource_path)
		else:
			if def.in_build_bar:
				_definitions.append(def)
			_by_id[def.id] = def
	_definitions.sort_custom(_compare_definitions)


func _compare_definitions(a: BuildingDefinition, b: BuildingDefinition) -> bool:
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return a.display_name < b.display_name
