class_name Campsites
extends RefCounted

## Campsites
##
## Every CampsiteDefinition under res://resources/campsites/. Which one a
## run is played on is the run config's to say (RunConfig.campsite); the
## title and hero select always show Hollow Wood.

const CAMPSITES_DIR: String = "res://resources/campsites/"
const HOLLOW_WOOD: StringName = &"hollow_wood"
const LAKESHORE: StringName = &"lakeshore"

static var _all: Array[CampsiteDefinition] = []


static func all() -> Array[CampsiteDefinition]:
	if _all.is_empty():
		for res in DefinitionLoader.load_all(CAMPSITES_DIR):
			if res is CampsiteDefinition:
				_all.append(res as CampsiteDefinition)
	return _all


## The campsite with `id`, or null.
static func get_campsite(id: StringName) -> CampsiteDefinition:
	for campsite in all():
		if campsite.id == id:
			return campsite
	return null


static func hollow_wood() -> CampsiteDefinition:
	return get_campsite(HOLLOW_WOOD)
