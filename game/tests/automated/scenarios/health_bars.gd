extends "res://tests/automated/smoke_scenario.gd"

## What floats over a fight: a health bar over the hurt and nobody else,
## and damage numbers whose size tells an ordinary hit from a big one.

const BEAST: String = "res://resources/mobs/bramble_beast.tres"
const IMP: String = "res://resources/mobs/shadow_imp.tres"


func run() -> void:
	await _run_hurt_bars_scenario()
	await _run_bubble_scenario()
	await _run_campfire_scenario()
	await _run_boss_scenario()
	await _run_numbers_scenario()


## The bar comes with the first hit and goes when the hurt is healed.
func _run_hurt_bars_scenario() -> void:
	print("smoke: --- health bars on the hurt scenario ---")
	await _start_still_run()
	var fire: Vector3 = _campfire().global_position
	var beast: Mob = _still_mob(BEAST, fire + Vector3(8, 0, 8))
	var fence: Building = _spawn_building(&"wooden_fence", fire + Vector3(-7, 0, 5))
	await get_tree().process_frame
	for hero: Hero in [Party.player_hero(), Party.companion()]:
		_check(_bars_shown(hero) == 0, "%s unhurt: no bar, and no level" % hero.hero.id)
		hero.clear_invulnerability()
		hero.take_damage(5)
		_check(_bars_shown(hero) == 1, "%s's first hit brings the bar" % hero.hero.id)
		hero.heal(2)
		_check(_bars_shown(hero) == 1, "%s half healed: it stays" % hero.hero.id)
		hero.heal(hero.max_hp)
		_check(_bars_shown(hero) == 0, "%s healed: it goes" % hero.hero.id)
	_check(_bars_shown(beast) == 0, "an unhurt mob has no bar")
	beast.take_damage(1)
	_check(_bars_shown(beast) == 1, "its first hit brings the bar")
	_check(_bars_shown(fence) == 0, "a whole fence has no bar")
	fence.take_damage(5)
	_check(_bars_shown(fence) == 1, "a damaged one has")
	fence.repair(fence.get_max_hp())
	_check(_bars_shown(fence) == 0, "and none once repaired")


## A bubble makes room for the bar, and sits lower while there is none.
func _run_bubble_scenario() -> void:
	print("smoke: --- bubble over the bar scenario ---")
	await _start_still_run()
	var nela: Hero = Party.companion()
	var bubble: SpeechBubble = SpeechBubble.say(nela, "Hello!", 60.0)
	var bar_height: float = nela.health_bar().position.y
	_check(bubble.position.y < bar_height, "nobody hurt: the bubble sits where the bar would be, right over the head")
	nela.take_damage(1)
	_check(await _wait_until(func() -> bool: return bubble.position.y > bar_height, 2.0), "a hit: it moves up over the bar")
	nela.heal(nela.max_hp)
	_check(await _wait_until(func() -> bool: return bubble.position.y < bar_height, 2.0), "healed: it comes down again")


## The campfire's health is in the top strip alone.
func _run_campfire_scenario() -> void:
	print("smoke: --- campfire without a bar scenario ---")
	await _start_still_run()
	var fire: BaseCore = _campfire()
	_check(_bars_shown(fire) == 0, "no bar over the whole campfire")
	fire.take_damage(30)
	await get_tree().process_frame
	_check(_bars_shown(fire) == 0, "none over the damaged one either")
	_check(_strip_shows(fire), "the top strip shows its %d of %d HP" % [fire.current_hp, fire.max_hp])


## The Moon-Eater's health is the boss bar's, hurt or not.
func _run_boss_scenario() -> void:
	print("smoke: --- boss without a bar scenario ---")
	await _start_still_run()
	var boss: Mob = _still_mob("res://resources/mobs/moon_eater.tres", _campfire().global_position + Vector3(0, 0, 12))
	await get_tree().process_frame
	_check(_bars_shown(boss) == 0, "no bar over the Moon-Eater")
	boss.take_damage(10)
	_check(_bars_shown(boss) == 0, "nor once it is hurt")


## Ordinary hits put up small numbers; a signature move and the hit that
## finishes a mob put up big ones.
func _run_numbers_scenario() -> void:
	print("smoke: --- damage numbers scenario ---")
	await _start_still_run()
	var leo: Hero = Party.player_hero()
	var beast: Mob = _still_mob(BEAST, leo.global_position + Vector3(1.5, 0, 0))
	var visual: CharacterVisual = beast.get_node("Visual") as CharacterVisual
	_check(await _wait_until(func() -> bool: return not visual.is_in_action(), 10.0), "the beast has risen")
	beast.take_damage(1, leo)
	var ordinary: float = _number_height("-1")
	leo.set_physics_process(true)
	var before: int = beast.current_hp
	_press_space()
	_check(await _wait_until(func() -> bool: return beast.current_hp < before, 3.0), "the Big Whirl hits the beast")
	var signature: float = _number_height("-%d" % (before - beast.current_hp))
	_check(ordinary > 0.0 and signature > ordinary * 1.3,
		"a signature move's number is bigger than an ordinary hit's (%.2f and %.2f m)" % [signature, ordinary])
	var imp: Mob = _still_mob(IMP, leo.global_position + Vector3(6, 0, 6))
	imp.take_damage(imp.current_hp + 100)
	var finishing: float = _number_height("-%d" % (imp.max_hp() + 100))
	_check(is_equal_approx(finishing, signature), "and so is a finishing hit's (%.2f m)" % finishing)


## A fresh run with both heroes standing still: nobody heals, hits or
## gets hit but by the scenario.
func _start_still_run() -> void:
	await _start_fresh_run()
	for hero: Hero in [Party.player_hero(), Party.companion()]:
		hero.set_physics_process(false)


## How many health bars are to be seen over `body`.
func _bars_shown(body: Node3D) -> int:
	return body.find_children("*", "HealthBar3D", true, false).filter(
		func(bar: HealthBar3D) -> bool: return bar.is_visible_in_tree() and not bar.is_queued_for_deletion()).size()


## The height in metres of the floating number reading `text`, once it has
## popped in; 0 when there is none.
func _number_height(text: String) -> float:
	for node in get_tree().current_scene.find_children("*", "Label3D", true, false):
		var label: Label3D = node as Label3D
		if label.text == text and not label.is_queued_for_deletion():
			return label.font_size * label.pixel_size
	return 0.0
