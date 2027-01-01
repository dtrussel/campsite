class_name Building
extends StaticBody3D

## Building
##
## Shared behaviour for any placed building (Wooden Fence, Watch Post,
## ...). Holds a BuildingDefinition and current HP. Phase 3 ships only
## the public surface (take_damage / repair / destroyed) so Phase 5
## (mobs) and Phase 4 (companion repair) can wire in without touching
## any building scene.
##
## Construction. BuildManager places a
## building as a *blueprint* (start_as_blueprint() before it enters the
## tree): a see-through blue ghost of the finished shape on a staked-out
## site with a pile of materials, and a progress bar. It
## does nothing yet. The hero (and the companion on its Repair task)
## walks over and hammers it up with add_build_progress(): the solid
## building rises inside the ghost from the bottom up while the pile
## shrinks, and complete_construction() then switches it on with a pop.
## Subclasses switch themselves on in _on_built(), not _ready().
## SiteLook draws all that. An Upgrade is worked up the same way, on a
## building that stands and works meanwhile.
##
## Saving: save_entry() is a building's line in the
## save file and rebuild() puts one back, with the legacy fallbacks;
## BuildingSaves lists them for the run session.

## Every placed building (not build-mode ghosts); the autosave lists them.
const BUILDINGS_GROUP: StringName = &"buildings"
## Buildings still waiting to be built, oldest first.
const BLUEPRINT_GROUP: StringName = &"blueprints"
## Share of max HP a fresh blueprint has; the rest comes as it is built.
const BLUEPRINT_START_HP: float = 0.2

## What a hero can do at a building: nothing, pick from it, use it (craft,
## ring), or hammer (build or repair).
enum Errand { NONE, GATHER, USE, REPAIR }

signal damaged(new_hp: int)
signal repaired(new_hp: int)
signal destroyed
signal construction_finished

@export var definition: BuildingDefinition

## Height of the overhead HP label; set per scene.
@export var hp_label_height: float = 1.6
## Hammer taps (Repair) restore this much HP each; 0 = not repairable
## (traps are rebuilt, not repaired).
@export var repair_per_tap: int = 12
## Ground the model stands on outside its footprint, x and z (the Watch
## Post's ladder): dressing makes way there too.
@export var ground_beyond_footprint: Rect2 = Rect2()
## Optional defensive behaviour (Watch Post): damage the nearest mob in
## range every interval. 0 damage disables it.
@export var auto_attack_damage: int = 0
@export var auto_attack_range: float = 5.0
@export var auto_attack_interval: float = 1.5
## Metres around the mob it aims at where its shot hits every other mob
## too; 0 = only that one.
@export var auto_attack_splash: float = 0.0

var _auto_attack_timer: float = 0.0

var current_hp: int = 0
var _hp_bar: HealthBar3D = null
## 0..1 while a blueprint, 1 once built.
var build_progress: float = 1.0
var _construction_damage: int = 0
## How a blueprint looks; null once built.
var _site_look: SiteLook = null
## The upgrade under way, or null. The building works on as it is.
var upgrade: Upgrade = null
## Work sites are built in this order, the lowest number first.
var site_number: int = 0
static var _last_site_number: int = 0
## Direct children switched off while a blueprint (lights, auras, rings).
var _parked: Array[Node3D] = []
## Set by start_as_blueprint() before the building enters the tree.
var _starts_as_blueprint: bool = false
var _start_progress: float = 0.0
## What was paid for it (a blueprint taken back refunds it all, a
## finished building half), if that is known.
var _paid_cost: Dictionary = {}
var _has_paid_cost: bool = false


func _ready() -> void:
	if definition != null:
		current_hp = definition.max_hp
	else:
		push_warning("Building '%s' has no definition" % name)
	# The build-mode ghost is a real instance; keep it inert.
	set_physics_process(false)
	if has_meta(&"build_ghost"):
		return
	add_to_group(BUILDINGS_GROUP)
	_hp_bar = HealthBar3D.attach(self, hp_label_height, "structure", 1.1)
	_hp_bar.hide_when_full = true
	_refresh_hp_label.call_deferred()
	if _starts_as_blueprint:
		_enter_blueprint(_start_progress)
	else:
		_on_built()
	add_child(Footprint.new(_ground_covered()))


func footprint_size() -> Vector3:
	return definition.footprint_size if definition != null else Vector3.ONE


## The ground dressing makes way on, in the building's own space.
func _ground_covered() -> Rect2:
	var size: Vector3 = footprint_size()
	var area: Rect2 = Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z)
	return area.merge(ground_beyond_footprint) if ground_beyond_footprint.has_area() else area


## Makes the building start as a blueprint `progress` (0..1) built, paid
## for with `paid` (a cost Dictionary; null when unknown, and a refund
## then falls back to BuildManager.cost_of). Call before it enters the
## tree.
func start_as_blueprint(progress: float = 0.0, paid: Variant = null) -> void:
	_starts_as_blueprint = true
	_start_progress = progress
	set_paid_cost(paid)


## Records what was paid for the building (null when unknown).
func set_paid_cost(paid: Variant) -> void:
	_has_paid_cost = paid is Dictionary
	_paid_cost = (paid as Dictionary).duplicate() if paid is Dictionary else {}


## Whether the building knows what was paid for it.
func has_paid_cost() -> bool:
	return _has_paid_cost


## What was paid for the building ({} when unknown: see has_paid_cost).
func paid_cost() -> Dictionary:
	return _paid_cost.duplicate()


## What the building counts as having cost: what was paid, or its
## definition's cost when that is unknown (an older save).
func total_paid() -> Dictionary:
	return paid_cost() if _has_paid_cost or definition == null else definition.cost.duplicate()


## The HP bar over the building (null for a build-mode ghost).
func health_bar() -> HealthBar3D:
	return _hp_bar


## The building's line in the save file: id, place, HP and construction
## progress, and what was paid for it (when known).
func save_entry() -> Dictionary:
	var p: Vector3 = global_position
	var entry: Dictionary = {
		"id": String(definition.id),
		"pos": [p.x, p.y, p.z],
		"yaw": global_rotation.y,
		"hp": current_hp,
		"progress": build_progress,
	}
	if _has_paid_cost:
		entry["paid"] = cost_entry(_paid_cost)
	if upgrade != null:
		entry["upgrade"] = upgrade.save_entry()
	return entry


## A cost as the save file has it, and back.
static func cost_entry(cost: Dictionary) -> Dictionary:
	var entry: Dictionary = {}
	for id in cost.keys():
		entry[String(id)] = int(cost[id])
	return entry


static func cost_from_entry(entry: Dictionary) -> Dictionary:
	var cost: Dictionary = {}
	for id in entry.keys():
		cost[StringName(id)] = int(entry[id])
	return cost


## Puts back the building `entry` (from save_entry) under `parent`, or
## null when its type is gone or it has no position. A blueprint gets its
## progress again (its HP follows from it). Older saves have no "paid": a
## blueprint's refund then falls back to BuildManager.cost_of, a finished
## building's to its definition's cost.
static func rebuild(entry: Dictionary, parent: Node) -> Building:
	if not entry.get("pos") is Array:
		return null
	var definition: BuildingDefinition = BuildManager.get_definition(StringName(str(entry.get("id", ""))))
	if definition == null or definition.get_scene() == null:
		return null
	var building: Building = definition.get_scene().instantiate() as Building
	var progress: float = float(entry.get("progress", 1.0))
	var paid: Variant = cost_from_entry(entry["paid"]) if entry.get("paid") is Dictionary else null
	building.set_paid_cost(paid)
	if progress < 1.0:
		building.start_as_blueprint(progress, paid)
	parent.add_child(building)
	var pos: Array = entry["pos"]
	building.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	building.global_rotation.y = float(entry.get("yaw", 0.0))
	if progress >= 1.0:
		building.current_hp = clampi(int(entry.get("hp", definition.max_hp)), 1, definition.max_hp)
		building._refresh_hp_label()
		if entry.get("upgrade") is Dictionary:
			Upgrade.resume(building, entry["upgrade"])
		building._load_entry(entry)
	return building


## What a finished building of its own kind reads from its line, once it is
## back in place (what it added in save_entry).
func _load_entry(_entry: Dictionary) -> void:
	pass


## Switches the building on (also right away for a building that was
## never a blueprint). Subclasses call super() and add their groups.
func _on_built() -> void:
	if repair_per_tap > 0:
		add_to_group(Repair.GROUP)
	set_physics_process(auto_attack_damage > 0)


## Neither destroyed nor taken down.
func is_standing() -> bool:
	return current_hp > 0 and not is_queued_for_deletion()


func is_built() -> bool:
	return build_progress >= 1.0


func is_blueprint() -> bool:
	return build_progress < 1.0


## Something to hammer up: a blueprint, or an upgrade under way.
func is_build_site() -> bool:
	return is_blueprint() or upgrade != null


## Whether it draws a mob at `point` to itself (a Scarecrow, a Berry
## Planter).
func draws_mob_at(_point: Vector3) -> bool:
	return false


## The nearest building of `group` that draws a mob at `point`, or null.
static func nearest_drawing(tree: SceneTree, group: StringName, point: Vector3) -> Building:
	var best: Building = null
	var best_d: float = INF
	for node in tree.get_nodes_in_group(group):
		var building: Building = node as Building
		var d: float = Ground.distance(building.global_position, point)
		if d < best_d and building.is_standing() and building.draws_mob_at(point):
			best_d = d
			best = building
	return best


# --- Under the pointer -------------------------------------------------------

## What a right-click on it would have a hero do now.
func errand() -> Errand:
	return Errand.REPAIR if is_build_site() or Repair.needs_repair(self) else Errand.NONE


## A right-click on it: sends `player` (PlayerController) on the errand, or
## says why not. False when there is none, and they just walk over.
func take_right_click(player: Node3D) -> bool:
	if is_build_site():
		player.command_build(self)
	elif Repair.needs_repair(self):
		player.command_repair(self)
	else:
		return false
	return true


## What a right-click does, as its card says it; "" for nothing.
func card_hint() -> String:
	if is_build_site():
		return "Right-click it to work on it"
	return "Right-click it to repair" if Repair.needs_repair(self) else ""


## Goes to the end of the line of sites waiting for a builder.
func join_site_queue() -> void:
	_last_site_number += 1
	site_number = _last_site_number


## Seconds of hammering it takes from blueprint to building.
func build_seconds() -> float:
	return maxf(definition.build_seconds if definition != null else 2.0, 0.1)


## Hammering: `seconds` of work by `builder`. True once it is finished; an
## upgraded building has then given way to the one it has become.
func add_build_progress(seconds: float, builder: Node = null) -> bool:
	if upgrade != null:
		return upgrade.work(seconds, builder)
	if is_built() or current_hp <= 0:
		return is_built()
	build_progress = minf(1.0, build_progress + seconds / build_seconds())
	_refresh_construction()
	if build_progress >= 1.0:
		complete_construction(builder)
	return is_built()


## Finishes a blueprint at once (the builder gets the build XP).
func complete_construction(builder: Node = null) -> void:
	if not _starts_as_blueprint and _parked.is_empty() and is_built():
		return
	build_progress = 1.0
	_starts_as_blueprint = false
	remove_from_group(BLUEPRINT_GROUP)
	current_hp = maxi(1, get_max_hp() - _construction_damage)
	_construction_damage = 0
	for child in _parked:
		if is_instance_valid(child):
			child.visible = true
			child.process_mode = Node.PROCESS_MODE_INHERIT
	_parked.clear()
	_refresh_hp_label()
	_on_built()
	if _site_look != null:
		_site_look.finish(self)
		_site_look = null
	BuildManager.on_construction_finished(self, builder)
	construction_finished.emit()


func _enter_blueprint(progress: float) -> void:
	build_progress = clampf(progress, 0.0, 0.999)
	add_to_group(BLUEPRINT_GROUP)
	join_site_queue()
	for child in get_children():
		var node: Node3D = child as Node3D
		if node == null or node.name == &"Visual" or child is CollisionShape3D:
			continue
		if node.visible or node.process_mode != Node.PROCESS_MODE_DISABLED:
			node.visible = false
			node.process_mode = Node.PROCESS_MODE_DISABLED
			_parked.append(node)
	_site_look = SiteLook.new(self, get_node("Visual") as Node3D, footprint_size(),
		definition.cost if definition != null else {}, hp_label_height + 0.3)
	_refresh_construction()
	# BuildManager and the save loader move the building after _ready.
	_refresh_construction.call_deferred()


## A builder's hammer lands (BuildBeat).
func on_build_hit() -> void:
	if not is_inside_tree():
		return
	if upgrade != null:
		upgrade.hit()
	elif _site_look != null:
		_site_look.hit()


## Flat distance from `point` to the edge of the footprint (0 inside).
func distance_to_footprint(point: Vector3) -> float:
	var size: Vector3 = footprint_size()
	var local: Vector3 = global_transform.affine_inverse() * point
	return Vector2(maxf(absf(local.x) - size.x * 0.5, 0.0), maxf(absf(local.z) - size.z * 0.5, 0.0)).length()


## The look and the HP follow the progress.
func _refresh_construction() -> void:
	if _site_look != null:
		_site_look.show_progress(build_progress)
	if is_blueprint():
		var scaled: int = int(round(get_max_hp() * lerpf(BLUEPRINT_START_HP, 1.0, build_progress)))
		current_hp = maxi(1, scaled - _construction_damage)
		_refresh_hp_label()


func _physics_process(delta: float) -> void:
	_auto_attack_timer += delta
	if _auto_attack_timer < auto_attack_interval:
		return
	var target: Node3D = null
	var best: float = auto_attack_range
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Node3D = node as Node3D
		if mob == null:
			continue
		var d: float = mob.global_position.distance_to(global_position)
		if d < best:
			best = d
			target = mob
	if target != null:
		_auto_attack_timer = 0.0
		_shoot(target)


func _shoot(target: Node3D) -> void:
	if auto_attack_splash <= 0.0:
		target.take_damage(auto_attack_damage, self)
		return
	Fx.burst(&"stone", target.global_position)
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Node3D = node as Node3D
		if mob != null and mob.global_position.distance_to(target.global_position) <= auto_attack_splash:
			mob.take_damage(auto_attack_damage, self)


func take_damage(amount: int, _source: Node = null) -> void:
	if amount <= 0 or current_hp <= 0:
		return
	if is_blueprint():
		_construction_damage += amount
	current_hp = max(0, current_hp - amount)
	damaged.emit(current_hp)
	Fx.flash(self)
	if current_hp > 0:
		AudioManager.play_sfx(&"structure_hit", global_position)
	_refresh_hp_label()
	if current_hp == 0:
		Fx.burst(&"build", global_position + Vector3(0, 0.5, 0))
		destroyed.emit()
		PlaytestLog.write("building_destroyed id=%s day=%d" % [
			definition.id if definition != null else &"?", TimeManager.day_number
		])
		queue_free()


## Takes the building away without destroying it (dismantling).
func take_down() -> void:
	current_hp = 0  # whoever works on it or chews it lets go at once
	Fx.burst(&"dust", global_position)
	AudioManager.play_sfx(&"stone_place", global_position)
	queue_free()


func _exit_tree() -> void:
	# Not when the whole camp closes.
	if is_queued_for_deletion() and not has_meta(&"build_ghost"):
		BuildManager.building_removed.emit(self)


func _refresh_hp_label() -> void:
	if _hp_bar == null or definition == null:
		return
	_hp_bar.set_value(current_hp, definition.max_hp)


func get_max_hp() -> int:
	return definition.max_hp if definition != null else current_hp


func get_missing_hp() -> int:
	return maxi(0, get_max_hp() - current_hp) if current_hp > 0 else 0


## Damage it already had when it came to stand here (what it was upgraded
## from had taken it): never the last of its HP.
func set_missing_hp(missing: int) -> void:
	current_hp = maxi(1, get_max_hp() - missing)
	_refresh_hp_label()


func repair(amount: int) -> void:
	if amount <= 0 or definition == null:
		return
	if current_hp <= 0:
		return
	current_hp = min(definition.max_hp, current_hp + amount)
	repaired.emit(current_hp)
	_refresh_hp_label()
