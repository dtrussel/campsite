class_name BerryPlanter
extends Building

## BerryPlanter
##
## Grows berries in the camp. Once built it has a BerryPatch, which the
## heroes gather from as from a bush; as many berries show on it as have
## grown. A thief goes for one with berries before the stash.

const GROUP: StringName = &"berry_planters"

@export var patch_scene: PackedScene

var _patch: BerryPatch = null

@onready var _berries: Node3D = $Visual/Berries


func _ready() -> void:
	_show_berries(0)
	super()


func _on_built() -> void:
	super()
	add_to_group(GROUP)
	# Not in the scene: a ghost or a blueprint has nothing to gather.
	_patch = patch_scene.instantiate() as BerryPatch
	_patch.berries_changed.connect(_show_berries)
	add_child(_patch)
	BuildManager.building_moved.connect(_on_building_moved)


## What the heroes gather from; null until it is built.
func patch() -> BerryPatch:
	return _patch


func berries() -> int:
	return _patch.berries if _patch != null else 0


## Whether a click means its berries: there are some, and the stash has
## room. If not, a damaged planter is repaired.
func is_ripe_for_picking() -> bool:
	return berries() > 0 and not _patch.is_stash_full()


func errand() -> Errand:
	return Errand.GATHER if is_ripe_for_picking() else super()


func take_right_click(player: Node3D) -> bool:
	if not is_ripe_for_picking():
		return super(player)
	player.command_gather(_patch)
	return true


func card_hint() -> String:
	return "Right-click it to pick %d Berries" % berries() if is_ripe_for_picking() else super()


## The nearest standing planter with berries on it, or null.
static func tempting(tree: SceneTree, point: Vector3) -> BerryPlanter:
	var best: BerryPlanter = null
	var best_d: float = INF
	for node in tree.get_nodes_in_group(GROUP):
		var planter: BerryPlanter = node as BerryPlanter
		var d: float = Ground.distance(planter.global_position, point)
		if planter.is_standing() and planter.berries() > 0 and d < best_d:
			best_d = d
			best = planter
	return best


func save_entry() -> Dictionary:
	var entry: Dictionary = super()
	entry["berries"] = berries()
	return entry


func _load_entry(entry: Dictionary) -> void:
	_patch.set_berries(int(entry.get("berries", 0)))


func _show_berries(count: int) -> void:
	for i in _berries.get_child_count():
		(_berries.get_child(i) as Node3D).visible = i < count


func _on_building_moved(building: Building) -> void:
	if building == self:
		_patch.stop_picking()
