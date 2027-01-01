extends "res://tests/unit/unit_test.gd"

## Which buildings a profile has opened, and what the list may name.

var _list: Dictionary = BuildingUnlocks.list


func _init() -> void:
	Profile.use_memory()


func after_each() -> void:
	BuildingUnlocks.list = _list
	Profile.use_memory()


func test_a_fresh_profile_has_no_scarecrow() -> void:
	check(not BuildingUnlocks.is_open(&"scarecrow"), "the Scarecrow is locked")
	check(not _known().has(&"scarecrow"), "and not on the build bar")
	check_eq(BuildOffer.reason_off(BuildManager.get_definition(&"scarecrow")), BuildOffer.NOT_OPEN, "nor can it be built")
	check(BuildingUnlocks.is_open(&"wooden_fence"), "a building not on the list is open to all")


func test_winning_chapter_1_opens_it_until_the_profile_is_deleted() -> void:
	Profile.record_chapter_won(1)
	check_eq(BuildingUnlocks.opened(), [&"scarecrow"] as Array[StringName], "a won profile has it")
	check_eq(_known().back(), &"scarecrow", "last on the build bar, so no number key moves")
	check_eq(BuildOffer.reason_off(BuildManager.get_definition(&"scarecrow")), "Needs camp rank 2", "from camp rank 2 on")
	Profile.delete()
	check(not BuildingUnlocks.is_open(&"scarecrow"), "deleting the profile locks it again")


func test_winning_chapter_2_opens_the_camp_bell() -> void:
	Profile.record_chapter_won(1)
	check(not BuildingUnlocks.is_open(&"camp_bell"), "Chapter 1 does not open it")
	Profile.record_chapter_won(2)
	check(BuildingUnlocks.is_open(&"camp_bell"), "Chapter 2 does")


func test_the_second_chapter_is_not_the_first() -> void:
	BuildingUnlocks.list = {&"watch_post": {BuildingUnlocks.CHAPTER: 2}}
	Profile.record_chapter_won(1)
	check(not BuildingUnlocks.is_open(&"watch_post"), "winning Chapter 1 does not open what Chapter 2 does")
	Profile.record_chapter_won(2)
	check(BuildingUnlocks.is_open(&"watch_post"), "winning Chapter 2 does")


func test_a_badge_can_open_one() -> void:
	BuildingUnlocks.list = {&"watch_post": {BuildingUnlocks.BADGE: &"gatherer"}}
	check(not _known().has(&"watch_post"), "locked without the badge")
	Profile.grant_badge_for_tests(&"gatherer")
	check(_known().has(&"watch_post"), "open with it")


func test_the_gatherer_badge_opens_the_berry_planter() -> void:
	check(not BuildingUnlocks.is_open(&"berry_planter"), "locked without the badge")
	Profile.grant_badge_for_tests(&"gatherer")
	check(BuildingUnlocks.is_open(&"berry_planter"), "open with it")
	check_eq(BuildOffer.reason_off(BuildManager.get_definition(&"berry_planter")), "Needs camp rank 2", "from camp rank 2 on")
	check(StartingPerks.unlocked().has(&"quick_hands"), "and the badge still gives Quick Hands")


func test_the_badge_tells_of_it() -> void:
	BuildingUnlocks.list = {&"scarecrow": {BuildingUnlocks.CHAPTER: 1}, &"watch_post": {BuildingUnlocks.BADGE: &"gatherer"}}
	check_eq(_told_by(&"chapter_1"), [&"scarecrow"], "the chapter's badge tells what the chapter opens")
	check_eq(_told_by(&"gatherer"), [&"watch_post"], "a badge tells what it opens")
	check_eq(_told_by(&"fire_keeper"), [], "another badge for a win tells of none")


func test_the_real_list_is_sound() -> void:
	check_eq(BuildingUnlocks.problems().size(), 0, "no problems")


func test_problems_name_what_is_unknown() -> void:
	_check_problem({&"scarecow": {BuildingUnlocks.CHAPTER: 1}}, "an unknown building")
	_check_problem({&"scarecrow": {BuildingUnlocks.CHAPTER: 3}}, "an unknown chapter")
	_check_problem({&"scarecrow": {BuildingUnlocks.CHAPTER: 0}}, "chapter 0")
	_check_problem({&"scarecrow": {BuildingUnlocks.BADGE: &"gathrer"}}, "an unknown badge")
	_check_problem({&"scarecrow": {}}, "nothing that opens it")


func _check_problem(list: Dictionary, what: String) -> void:
	BuildingUnlocks.list = list
	check_eq(BuildingUnlocks.problems().size(), 1, "%s is a problem" % what)


func _known() -> Array:
	return BuildManager.get_known_definitions().map(_id_of)


func _told_by(badge: StringName) -> Array:
	return BuildingUnlocks.told_by(Badges.get_badge(badge)).map(_id_of)


func _id_of(definition: BuildingDefinition) -> StringName:
	return definition.id
