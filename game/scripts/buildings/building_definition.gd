class_name BuildingDefinition
extends Resource

## BuildingDefinition
##
## Typed data for one placeable building (Wooden Fence, Watch Post, ...).
## Stored as a .tres file under res://resources/buildings/. Loaded once
## at startup by BuildManager.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var cost: Dictionary = {}        # { &"wood": 4, &"stone": 2 }
## The share of what was paid that dismantling gives back.
@export_range(0.0, 1.0) var refund_share: float = 0.5
@export var max_hp: int = 50
@export var footprint_size: Vector3 = Vector3(1.0, 1.0, 1.0)
@export var ui_color: Color = Color.WHITE
@export var sort_order: int = 100        # lower comes first in the build bar
## The camp rank that opens it (BuildOffer).
@export_range(1, 3) var needs_camp_rank: int = 1
## Whether only one can stand or be under construction (BuildOffer).
@export var one_at_a_time: bool = false
## Whether the build bar offers it. Off for one that only an upgrade makes;
## its cost is then what it counts as worth when nobody knows what was paid.
@export var in_build_bar: bool = true
## What it can become where it stands. The card lists them all.
@export var upgrades: Array[UpgradeOption] = []
## Sound when placed (AudioLibrary id).
@export var place_sound: StringName = &"place"
## Seconds of hammering from blueprint to building.
@export var build_seconds: float = 3.0
## Picture for the build bar (number keys follow sort_order).
@export var icon: Texture2D = null
## Buildings of the same family line up end to end when placed
## (FenceSnap), the length along x; empty for one that stands alone.
@export var snap_family: StringName = &""
## Whether a drag places a row of it (FenceLine).
@export var draws_lines: bool = false


## Scenes are referenced by path (not PackedScene) because the scene
## itself embeds this definition; a direct reference would be cyclic
## and fail to load.
@export_file("*.tscn") var scene_path: String = ""

var _scene_cache: PackedScene = null


## Whether get_scene() answers without loading.
func is_loaded() -> bool:
	return _scene_cache != null


func get_scene() -> PackedScene:
	if _scene_cache == null and scene_path != "":
		_scene_cache = load(scene_path) as PackedScene
	return _scene_cache
