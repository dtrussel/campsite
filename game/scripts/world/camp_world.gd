class_name CampWorld
extends Node3D

## CampWorld
##
## The world a run is played in. Its scene holds what every campsite
## shares: the campfire, the heroes, the camera, the light, the ground,
## navigation and the mob spawner. set_up() makes it one campsite, before
## it enters the tree.

const SCENE: String = "res://scenes/world/TestWorld.tscn"

## The campsite in play.
var campsite: CampsiteDefinition = null


## Puts in what `site` has of its own: what can be gathered, its dressing
## and the lanes its mobs come from. Takes out the Moon Lantern where there
## is none.
func set_up(site: CampsiteDefinition) -> void:
	campsite = site
	($MobSpawner as MobSpawner).campsite = site
	if not site.has_moon_lantern:
		$MoonLantern.free()
	for path: String in site.resources:
		var scene: PackedScene = load(path) as PackedScene
		for place: Vector3 in site.resources[path]:
			var thing: Node3D = scene.instantiate() as Node3D
			thing.position = Vector3(place.x, 0.0, place.y)
			thing.rotation.y = deg_to_rad(place.z)
			$Resources.add_child(thing, true)
	var dressing: WorldDressing = WorldDressing.of(site)
	add_child(dressing)
	move_child(dressing, $PostFx.get_index() + 1)
