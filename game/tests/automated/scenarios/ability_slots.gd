extends "res://tests/automated/smoke_scenario.gd"

## The HUD's ability slots light from what the player's hero says it can
## do now, so a slot is lit exactly when its key works.


func run() -> void:
	await _run_eat_slot_scenario()


## One berry is not a meal: the eat slot stays unlit until a second
## berry makes one, and shows the berry count either way.
func _run_eat_slot_scenario() -> void:
	print("smoke: --- ability slots scenario ---")
	await _start_fresh_run()
	var player: Hero = Party.player_hero()
	player.current_hp = player.max_hp - 30
	ResourceManager.reset()
	ResourceManager.add(&"berries", 1)
	var slot: HudWidgets.AbilitySlot = _slot_for_key("R")
	_check(slot != null, "the HUD has an eat slot (R)")
	if slot == null:
		return
	await _wait_until(func() -> bool: return slot.count_text == "1", 1.0)
	_check(not slot.enabled and slot.count_text == "1", "the eat slot is unlit with one berry, and shows it")
	ResourceManager.add(&"berries", 1)
	_check(await _wait_until(func() -> bool: return slot.enabled, 1.0) and slot.count_text == "2",
		"the eat slot lights with two berries, and shows them")


## The HUD's ability slot bound to `key`, found among the HUD's controls.
func _slot_for_key(key: String) -> HudWidgets.AbilitySlot:
	var hud: Node = _main.get_node_or_null("HUD")
	if hud == null:
		return null
	for node in hud.find_children("*", "Control", true, false):
		if node is HudWidgets.AbilitySlot and (node as HudWidgets.AbilitySlot).key_text == key:
			return node as HudWidgets.AbilitySlot
	return null
