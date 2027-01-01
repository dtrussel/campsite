class_name BuildingMove
extends RefCounted

## BuildingMove
##
## A finished building on its way to another spot. It is the same building
## all along, so it keeps its HP, a trap's snaps, its upgrades and what
## was paid for it. Until it is put down it stands and works where it was,
## drawn as a pale outline; BuildManager has the ghost it is aimed with.

static var _outline: ShaderMaterial = null

var building: Building = null
## The outlined meshes -> the material override each had.
var _overrides: Dictionary = {}


## Why `target` cannot be moved now, or "" when it can: as for Dismantle.
static func reason_off(target: Building) -> String:
	return Dismantle.reason_off(target)


func _init(target: Building) -> void:
	building = target
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = SiteLook.GHOST_SHADER
	var visual: Node = building.get_node_or_null(^"Visual")
	if visual == null:
		return
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		# Not the effect cards (flames), as in PointerCommands.
		if mesh.get_meta(&"stylized", "") != "skip":
			_overrides[mesh] = mesh.material_override
			mesh.material_override = _outline


## False once night has fallen or the building is gone.
func can_go_on() -> bool:
	return is_instance_valid(building) and reason_off(building) == ""


func put_down(where: Transform3D) -> void:
	Fx.burst(&"dust", building.global_position)
	building.global_transform = where
	Fx.burst(&"dust", building.global_position)
	AudioManager.play_sfx(&"stone_place", building.global_position)
	PlaytestLog.write("building_moved id=%s day=%d" % [building.definition.id, TimeManager.day_number])


## Gives the building its own look back, wherever it stands.
func end() -> void:
	for mesh in _overrides:
		if is_instance_valid(mesh):
			(mesh as MeshInstance3D).material_override = _overrides[mesh]
	_overrides.clear()
