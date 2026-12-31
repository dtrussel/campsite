class_name Upgrade
extends RefCounted

## Upgrade
##
## A finished building on its way to becoming a better one, hammered up in
## place like a blueprint (Building.upgrade). Until it is finished the
## building stands, works and takes damage as it is; then the new one takes
## its place, with the damage it had and all that was paid for both. It can
## be ordered at any time of day, and taken back until work starts. Lost
## with the building.

enum Stage { NONE, WAITING, STARTED }

## Buildings being upgraded, among the sites the heroes build.
const GROUP: StringName = &"upgrading"
const UNDER_WAY: String = "Being upgraded"
const NOT_BUILT: String = "Not finished yet"
const TOO_DEAR: String = "You need more for it"
const WORK_STARTED: String = "Work has started"
## The new shape stands a little out from the old one, so that surfaces
## they share do not flicker.
const SHAPE_SCALE: float = 1.02

var option: UpgradeOption = null
var progress: float = 0.0
var _building: Building = null
var _paid: Dictionary = {}
var _shape: Node3D = null
var _look: SiteLook = null


## What `upgrade_option` costs for `building` now, perks included.
static func cost_of(building: Building, upgrade_option: UpgradeOption) -> Dictionary:
	return BuildManager.less_perks(upgrade_option.cost_from(building.definition))


## Why `building` cannot get `upgrade_option` now, or "" when it can.
static func reason_off(building: Building, upgrade_option: UpgradeOption) -> String:
	if not building.is_standing() or not building.is_built():
		return NOT_BUILT
	if building.upgrade != null:
		return UNDER_WAY
	var rank: String = BuildOffer.rank_reason(upgrade_option.needs_camp_rank)
	if rank != "":
		return rank
	return "" if ResourceManager.can_afford(cost_of(building, upgrade_option)) else TOO_DEAR


## Pays for `upgrade_option` and makes `building` a work site.
static func order(building: Building, upgrade_option: UpgradeOption) -> bool:
	if reason_off(building, upgrade_option) != "":
		return false
	var cost: Dictionary = cost_of(building, upgrade_option)
	ResourceManager.spend_costs(cost)
	Upgrade.new(building, upgrade_option, cost)
	Fx.burst(&"dust", building.global_position)
	AudioManager.play_sfx(&"stone_place", building.global_position)
	PlaytestLog.write("upgrade_ordered id=%s to=%s day=%d" % [building.definition.id, upgrade_option.becomes, TimeManager.day_number])
	return true


## Puts back an upgrade from save_entry(). One that is no longer in the
## data is dropped, and the building stays as it is.
static func resume(building: Building, entry: Dictionary) -> void:
	for candidate in building.definition.upgrades:
		if String(candidate.becomes) == str(entry.get("to", "")):
			var paid_before: Dictionary = entry["paid"] if entry.get("paid") is Dictionary else {}
			var under_way: Upgrade = Upgrade.new(building, candidate, Building.cost_from_entry(paid_before))
			under_way._advance_to(clampf(float(entry.get("progress", 0.0)), 0.0, 0.999))
			return


static func stage_of(building: Building) -> Stage:
	if building.upgrade == null:
		return Stage.NONE
	return Stage.STARTED if building.upgrade.progress > 0.0 else Stage.WAITING


## Starts it on `building`, which stands where it belongs in the tree.
func _init(building: Building, upgrade_option: UpgradeOption, cost: Dictionary) -> void:
	option = upgrade_option
	_building = building
	_paid = cost
	building.upgrade = self
	building.add_to_group(GROUP)
	building.join_site_queue()
	var result: BuildingDefinition = option.result()
	var model: Building = result.get_scene().instantiate() as Building
	_shape = model.get_node("Visual") as Node3D
	model.remove_child(_shape)
	_shape.owner = null
	_shape.name = &"UpgradeShape"
	_shape.scale *= SHAPE_SCALE
	building.add_child(_shape)
	_look = SiteLook.new(building, _shape, result.footprint_size, cost,
		maxf(building.hp_label_height, model.hp_label_height) + 0.3)
	model.free()
	_advance_to(0.0)


## What was paid for the upgrade alone.
func paid() -> Dictionary:
	return _paid


func save_entry() -> Dictionary:
	return {"to": String(option.becomes), "progress": progress, "paid": Building.cost_entry(_paid)}


## `seconds` of hammering by `builder`; true once it is finished, and the
## old building gone.
func work(seconds: float, builder: Node) -> bool:
	if not _building.is_standing():
		return false
	_advance_to(progress + seconds / maxf(option.result().build_seconds, 0.1))
	if progress < 1.0:
		return false
	_finish(builder)
	return true


## A builder's hammer lands on it.
func hit() -> void:
	_look.hit()


## Why it cannot be taken back now, or "" when it can.
func reason_not_taken_back() -> String:
	return WORK_STARTED if progress > 0.0 else ""


## Gives back all that was paid for it and leaves the building as it was.
func take_back() -> bool:
	if reason_not_taken_back() != "" or _building.upgrade != self or not _building.is_standing():
		return false
	for id in _paid:
		ResourceManager.add(id, int(_paid[id]))
	_look.clear()
	_shape.queue_free()
	_building.remove_from_group(GROUP)
	_building.upgrade = null
	Fx.burst(&"dust", _building.global_position)
	PlaytestLog.write("upgrade_taken_back id=%s day=%d" % [_building.definition.id, TimeManager.day_number])
	return true


func _advance_to(to: float) -> void:
	progress = minf(1.0, to)
	_look.show_progress(progress)


func _finish(builder: Node) -> void:
	var better: Building = option.result().get_scene().instantiate() as Building
	better.set_paid_cost(_sum(_building.total_paid(), _paid))
	better.transform = _building.transform
	# In place before the old one goes, so the dressing stays hidden.
	_building.get_parent().add_child(better)
	better.set_missing_hp(_building.get_missing_hp())
	_look.finish(better)
	PlaytestLog.write("upgrade_finished id=%s day=%d" % [option.becomes, TimeManager.day_number])
	_building.current_hp = 0  # whoever works on it or chews it lets go at once
	_building.queue_free()
	BuildManager.on_upgrade_finished(better, builder)


static func _sum(a: Dictionary, b: Dictionary) -> Dictionary:
	var total: Dictionary = a.duplicate()
	for id in b:
		total[id] = int(total.get(id, 0)) + int(b[id])
	return total
