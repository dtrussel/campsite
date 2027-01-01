class_name BuildingUnlocks
extends RefCounted

## BuildingUnlocks
##
## The buildings a profile has to open first, each by winning a chapter
## or by a Camp Badge; every other building is open from the start. The
## list asks the profile each time, so nothing is stored for it: chapters
## won and badges earned before a building existed count, and deleting
## the profile locks it again. BuildManager leaves a building that is not
## open out of the build bar, and BuildOffer refuses it. One that already
## stands in a run is left alone.

const CHAPTER: StringName = &"chapter"
const BADGE: StringName = &"badge"

## Building id -> what opens it: {CHAPTER: number} or {BADGE: badge id}.
## Tests put their own entries in.
static var list: Dictionary = {
	&"scarecrow": {CHAPTER: 1},
	&"berry_planter": {BADGE: &"gatherer"},
	&"camp_bell": {CHAPTER: 2},
}


static func is_open(building: StringName) -> bool:
	if not list.has(building):
		return true
	var by: Dictionary = list[building]
	if by.has(CHAPTER):
		return Profile.has_beaten_chapter(int(by[CHAPTER]))
	return Profile.is_badge_earned(by.get(BADGE, &""))


## The buildings of the list the profile has opened, in list order.
static func opened() -> Array[StringName]:
	var out: Array[StringName] = []
	for building: StringName in list:
		if is_open(building):
			out.append(building)
	return out


## The buildings that `badge` tells of: those it opens, and, on the badge
## for winning a chapter, those the chapter opens.
static func told_by(badge: BadgeDefinition) -> Array[BuildingDefinition]:
	var out: Array[BuildingDefinition] = []
	for building: StringName in list:
		if _badge_of(building) == badge:
			out.append(BuildManager.get_definition(building))
	return out


## What is wrong with the list, for validate_project.gd: an unknown
## building, badge or chapter. Empty when sound.
static func problems() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for building: StringName in list:
		if BuildManager.get_definition(building) == null:
			out.append("lists unknown building '%s'" % building)
		if _badge_of(building) == null:
			out.append("opens '%s' by %s, which no badge stands for" % [building, list[building]])
	return out


## The badge on whose card the scrapbook says what opens `building`; null
## when the list names no real badge or chapter.
static func _badge_of(building: StringName) -> BadgeDefinition:
	var by: Dictionary = list[building]
	if not by.has(CHAPTER):
		return Badges.get_badge(by.get(BADGE, &""))
	for badge in Badges.definitions():
		if badge.condition == &"win" and badge.stat == &"" and badge.chapter > 0 and badge.chapter == int(by[CHAPTER]):
			return badge
	return null
