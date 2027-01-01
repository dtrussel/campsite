extends "res://tests/automated/building_scenario.gd"

## What a Watch Post can become, one of two: a Long Sling Post, which
## reaches further, or a Boulder Sling Post, which hits a whole group.

const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const EAST: Vector3 = Vector3(16.0, 0, 0)
const WEST: Vector3 = Vector3(-16.0, 0, 0)
const IMP: String = "res://resources/mobs/shadow_imp.tres"
const LONG: String = "Long Sling Post"
const BOULDER: String = "Boulder Sling Post"


func run() -> void:
	await _run_card_scenario()
	await _run_reach_scenario()
	await _run_group_scenario()
	await _run_continue_scenario()


func _run_card_scenario() -> void:
	print("smoke: --- watch post: the choice on its card ---")
	await _start_fresh_run()
	_hold_heroes()
	_raise_rank(2)
	var post: Building = await _built(&"watch_post", NEAR, null)
	post.take_damage(10)
	await _skip_to_night()
	await _click(post, MOUSE_BUTTON_LEFT)
	_check(_action_button(LONG) != null and _action_button(LONG).disabled and _action_button(BOULDER) != null
		and _action_button(BOULDER).disabled and _label_on_screen(_card(), "Needs camp rank 3"),
		"at rank 2 the card lists both, and says they need rank 3")
	_check(_label_on_screen(_card(), "Reaches 8 m and hits harder") and _label_on_screen(_card(), "Hits a whole group, harder"),
		"with a line on what each does")
	# Stacked, the four would run off the screen.
	var left: Rect2 = _action_button(LONG).get_global_rect()
	var right: Rect2 = _action_button(BOULDER).get_global_rect()
	_check(left.position.y == right.position.y and left.end.x < right.position.x, "the two stand side by side")

	_raise_rank(3)
	_stock(post)
	await get_tree().process_frame
	_check(not _action_button(LONG).disabled and not _action_button(BOULDER).disabled, "at rank 3 either can be ordered")
	await _press_action(BOULDER)
	_check(post.upgrade != null and post.upgrade.option.becomes == &"boulder_sling_post", "the Boulder Sling Post is ordered")
	_check(_action_button(LONG) == null and _action_button(BOULDER) == null, "which takes both off the card")
	post.add_build_progress(99.0)
	await get_tree().process_frame
	post = _building_at(NEAR)
	await _click(post, MOUSE_BUTTON_LEFT)
	_check(_card().building == post and post.definition.id == &"boulder_sling_post" and _action_button(LONG) == null
		and _action_button("Dismantle") != null, "finished, it never offers the other")
	await _press_key(KEY_ESCAPE)


func _run_reach_scenario() -> void:
	print("smoke: --- watch post: the Long Sling Post's reach ---")
	await _start_fresh_run()
	_hold_heroes()
	var plain: Building = await _built(&"watch_post", WEST, null)
	await _upgraded(EAST, 0, &"long_sling_post")
	var by_plain: Mob = _still_mob(IMP, WEST + Vector3(0, 0, 7))
	var by_long: Mob = _still_mob(IMP, EAST + Vector3(0, 0, 7))
	var too_far: Mob = _still_mob(IMP, EAST + Vector3(0, 0, -8.5))
	_check(await _wait_until(func() -> bool: return not by_long.is_alive(), 20.0), "it brings down a mob 7 m off")
	_check(by_plain.current_hp == by_plain.max_hp(), "which a plain Watch Post does not hit")
	_check(too_far.current_hp == too_far.max_hp(), "8.5 m is too far for it too")
	var hit: Mob = _still_mob(IMP, EAST + Vector3(0, 0, 7))
	await _wait_until(func() -> bool: return hit.current_hp < hit.max_hp(), 5.0)
	_check(hit.current_hp == hit.max_hp() - 4, "its pebble does 4 damage (%d of %d HP left)" % [hit.current_hp, hit.max_hp()])
	by_plain.global_position = WEST + Vector3(0, 0, 4)
	_check(await _wait_until(func() -> bool: return by_plain.current_hp < by_plain.max_hp(), 5.0) and plain.is_standing(),
		"at 4 m the plain one does hit")


func _run_group_scenario() -> void:
	print("smoke: --- watch post: the Boulder Sling Post hits a group ---")
	await _start_fresh_run()
	_hold_heroes()
	await _built(&"watch_post", WEST, null)
	await _upgraded(EAST, 1, &"boulder_sling_post")
	var beyond: Mob = _still_mob(IMP, EAST + Vector3(0, 0, -5.5))
	var west: Array[Mob] = _group(WEST)
	var east: Array[Mob] = _group(EAST)
	for mob in west + east:
		mob.current_hp = 1
	var xp: Array = Party.heroes().map(func(hero: Hero) -> int: return ProgressionManager.get_xp(hero))
	var kills: int = int(GameManager.stats[&"kills"])
	_check(await _wait_until(func() -> bool: return not east[0].is_alive() and not west[0].is_alive(), 5.0),
		"both posts hit the nearest mob of a group")
	_check(not east[1].is_alive() and not east[2].is_alive(), "the boulder hits those within 1.5 m of it too")
	_check(east[3].is_alive(), "but not one 2 m away")
	_check(west[1].is_alive() and west[2].is_alive(), "a plain Watch Post hits only the one")
	_check(int(GameManager.stats[&"kills"]) == kills + 4, "every one that fell counts as a kill")
	_check(Party.heroes().map(func(hero: Hero) -> int: return ProgressionManager.get_xp(hero)) == xp,
		"and none of them gives a hero XP, as with a Watch Post")
	_check(await _wait_until(func() -> bool: return not east[3].is_alive(), 5.0), "its next shot is at the one left over")
	_check(beyond.current_hp == beyond.max_hp(), "its reach is still 5 m")


func _run_continue_scenario() -> void:
	print("smoke: --- watch post: Continue keeps the choice ---")
	await _start_fresh_run()
	_hold_heroes()
	await _upgraded(EAST, 0, &"long_sling_post")
	await _upgraded(WEST, 1, &"boulder_sling_post")
	var under_way: Building = await _built(&"watch_post", NEAR, null)
	_stock(under_way)
	_check(Upgrade.order(under_way, under_way.definition.upgrades[1]), "a third is ordered")
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_check(_building_at(EAST).definition.id == &"long_sling_post" and _building_at(WEST).definition.id == &"boulder_sling_post",
		"both are what they had become")
	under_way = _building_at(NEAR)
	_check(under_way.definition.id == &"watch_post" and under_way.upgrade != null
		and under_way.upgrade.option.becomes == &"boulder_sling_post", "and the one under way becomes what was chosen")


# --- Helpers -----------------------------------------------------------------

## A Watch Post upgraded by its option number `choice`.
func _upgraded(where: Vector3, choice: int, becomes: StringName) -> Building:
	_raise_rank(3)
	var post: Building = await _built(&"watch_post", where, null)
	_stock(post)
	_check(Upgrade.order(post, post.definition.upgrades[choice]), "an upgrade is ordered")
	post.add_build_progress(99.0)
	await get_tree().process_frame
	post = _building_at(where)
	_check(post.definition.id == becomes, "a Watch Post becomes a %s" % post.definition.display_name)
	return post


## Enough for either upgrade.
func _stock(post: Building) -> void:
	for option in post.definition.upgrades:
		var cost: Dictionary = Upgrade.cost_of(post, option)
		for id in cost:
			ResourceManager.add(id, maxi(0, int(cost[id]) - ResourceManager.get_count(id)))


## Four still imps by a post at `post`: the nearest, two within 1.5 m of
## it, and one 2 m off it.
func _group(post: Vector3) -> Array[Mob]:
	var mobs: Array[Mob] = []
	for spot in [Vector3(0, 0, 2.5), Vector3(0, 0, 3.8), Vector3(1.3, 0, 2.5), Vector3(0, 0, 4.5)]:
		mobs.append(_still_mob(IMP, post + spot))
	return mobs
