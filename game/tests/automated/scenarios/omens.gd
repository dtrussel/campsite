extends "res://tests/automated/smoke_scenario.gd"

## Omens: what each one does to its night, and Continue keeping it.
## omen_banner.gd has how the player is told of it.

const OLD_SAVE_FIXTURE: String = "res://tests/fixtures/save_v2_day1.json"
const DARK_FACTOR: float = 0.75

var _spawner: MobSpawner = null
## Tonight's mobs in the order they came.
var _came: Array[Mob] = []


func run() -> void:
	print("smoke: --- omens scenario ---")
	await _check_mobs()
	await _check_dark_night()
	await _check_continue()
	await _close_main()


## Night 3 with each omen: which mobs come, the imps' HP, and the Glow
## Shards the imps leave.
func _check_mobs() -> void:
	await _play_wave(RunConfig.NO_OMEN)
	var plain_hp: int = _spawner.mob_definition.max_hp
	_check(_counts() == [28, 5, 1] and _imp_hp() == [plain_hp], "a night 3 with no omen: 28 imps, 5 beasts, 1 gremlin %s" % [_counts()])
	var plain_shards: int = await _shards_from_imps()
	await _play_wave(&"swarm")
	_check(_counts() == [45, 5, 1], "Swarm Night: 60%% more imps %s" % [_counts()])
	_check(_imp_hp() == [9] and plain_hp == 15, "each with 60%% of the HP (%s of %d)" % [_imp_hp(), plain_hp])
	var swarm_shards: int = await _shards_from_imps()
	_check(plain_shards > 0 and swarm_shards == plain_shards, "and they leave as many Glow Shards (%d, %d)" % [swarm_shards, plain_shards])
	await _play_wave(&"thieves")
	_check(_counts() == [28, 5, 4], "Thieves' Night: 3 more gremlins %s" % [_counts()])
	await _play_wave(&"stomping")
	_check(_counts() == [20, 7, 1] and _imp_hp() == [plain_hp], "Stomping Night: 2 more beasts, fewer imps %s" % [_counts()])


## Torches, Glow Lanterns and Big Lanterns reach less far through the night, those
## placed by day and those placed during it, and as far as ever at dawn.
func _check_dark_night() -> void:
	await _open_camp(RunConfig.NO_OMEN, 2)
	var plain_night: float = await _night_light()
	await _open_camp(&"dark", 2)
	var lantern: MoonLantern = MoonLantern.find(get_tree())
	lantern.restore(lantern.shards_for_max())
	var moon: Array = _moon_light(lantern)
	lantern.restore(0)  # its own ring would sting the staged imps
	var by_day: Dictionary = {"torch": _place_torch(Vector3(9, 0, 9)), "Glow Lantern": _place_lantern(Vector3(-9, 0, 9)),
		"Big Lantern": _place_lantern(Vector3(24, 0, 9), &"big_lantern")}
	var full: Dictionary = {}
	for name_ in by_day.keys():
		full[name_] = _measure(by_day[name_])
	var dark_night: float = await _night_light()
	_check(dark_night < plain_night * 0.8 and dark_night > plain_night * 0.4, "Dark Night: the world is darker, not black (%.2f of %.2f)" % [dark_night, plain_night])
	var at_night: Dictionary = {"torch": _place_torch(Vector3(9, 0, -9)), "Glow Lantern": _place_lantern(Vector3(-9, 0, -9)),
		"Big Lantern": _place_lantern(Vector3(24, 0, -9), &"big_lantern")}
	for name_ in by_day.keys():
		for lit in [[by_day, "placed by day"], [at_night, "placed at night"]]:
			var now: Array = _measure(lit[0][name_])
			_check(range(3).all(func(i: int) -> bool: return absf(now[i] - full[name_][i] * DARK_FACTOR) < 0.06),
				"Dark Night: a %s %s has 75%% of its reach, ring and light (%s of %s)" % [name_, lit[1], now, full[name_]])
			_check(await _is_mob_left_alone(lit[0][name_], full[name_][0] * 0.9), "an imp it reached by day is left alone")
			_check(not await _is_mob_left_alone(lit[0][name_], full[name_][0] * 0.4), "one close by is slowed and burnt")
	lantern.restore(lantern.shards_for_max())
	_check(_moon_light(lantern) == moon and moon[0] > 0.0, "the Moon Lantern shines as far as before (%s)" % [moon])
	# Dawn: back to normal, and the save holds the full reach.
	TimeManager.skip_phase()
	for name_ in by_day.keys():
		_check(_measure(by_day[name_]) == full[name_], "at dawn a %s reaches as far as ever (%s)" % [name_, _measure(by_day[name_])])
	var saved: Array = SaveManager.load_save().get("torches", [])
	_check(saved.size() == 2 and saved.all(func(entry: Dictionary) -> bool: return is_equal_approx(entry["radius"], full["torch"][0])),
		"the dawn's save has the torches' full reach (%s)" % [saved])
	for torch in _torch_places:
		torch.queue_free()
	_torch_places.clear()


## A save from before omens gets some, and keeps them from the next
## autosave on.
func _check_continue() -> void:
	var dealt: RunConfig = _config()
	dealt.omen_override = &""
	await _continue_from(SaveManager.parse(FileAccess.get_file_as_string(OLD_SAVE_FIXTURE)), dealt)
	var omens: Array = _omen_ids()
	_check(TimeManager.day_number == 2 and RunSession.omen_tonight() != null and not omens.has(&""), "an old save has omens (%s)" % [omens])
	await _skip_to_dawn(2)
	await _continue_from(SaveManager.load_save(), dealt)
	_check(TimeManager.day_number == 3 and _omen_ids() == omens and RunSession.omen_tonight().id == omens[1],
		"saved at dawn and continued, they are the same (%s)" % [_omen_ids()])


func _omen_ids() -> Array:
	return [2, 3, 4, 5].map(func(night: int) -> StringName:
		var omen: OmenDefinition = RunSession.config.omen_on(night)
		return omen.id if omen != null else &"")


var _torch_places: Array[Node3D] = []


## A torch that burns on past the next dawn (as Ember Heart's do).
func _place_torch(at: Vector3) -> Torch:
	var torch: Torch = Torch.SCENE.instantiate() as Torch
	torch.dawns_to_burn = 2
	get_tree().current_scene.add_child(torch)
	torch.global_position = at
	_torch_places.append(torch)
	return torch


## A lantern building's aura (a Torch).
func _place_lantern(at: Vector3, id: StringName = &"glow_lantern") -> Torch:
	var building: Building = _spawn_building(id, at)
	_torch_places.append(building)
	return building.get_node("Aura") as Torch


## The light of the sky and the moon once night has fully fallen.
func _night_light() -> float:
	_skip_to_night()
	var scene: Node = get_tree().current_scene
	var lighting: Node = scene.find_child("WorldLighting", true, false)
	_check(await _wait_until(func() -> bool: return not lighting.call("is_blending"), 10.0), "night has fully fallen")
	var sky: WorldEnvironment = scene.find_children("*", "WorldEnvironment", true, false).back() as WorldEnvironment
	var moon: DirectionalLight3D = scene.find_children("*", "DirectionalLight3D", true, false).back() as DirectionalLight3D
	return sky.environment.ambient_light_energy + moon.light_energy


## How far `torch` reaches mobs, how far its ring is drawn and how far its
## light shines, in metres.
func _measure(torch: Torch) -> Array[float]:
	var reach: float = 0.0
	while torch.affects(torch.global_position + Vector3(reach + 0.05, 0, 0)):
		reach += 0.05
	var root: Node = torch if torch.has_node("Fire") else torch.get_parent()
	var ring: MeshInstance3D = root.get_node("Radius") as MeshInstance3D
	var light: OmniLight3D = root.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	return [snappedf(reach, 0.01), snappedf((ring.mesh as CylinderMesh).top_radius * ring.scale.x, 0.01), snappedf(light.omni_range, 0.01)]


## Whether an imp `away` metres from `torch` is neither slowed nor burnt
## in the time a torch takes to burn twice.
func _is_mob_left_alone(torch: Torch, away: float) -> bool:
	var imp: Mob = _spawn_mob(_spawner.mob_definition, torch.global_position + Vector3(away, 0, 0))
	imp.set_physics_process(false)
	var slowed: bool = float(imp.call("_torch_slow_factor")) < 1.0
	var burnt: bool = await _wait_until(func() -> bool: return imp.current_hp < imp.max_hp(), torch.burn_interval_seconds * 2.0)
	imp.remove_from_group("mobs")
	imp.queue_free()
	_check(slowed == burnt, "it slows the imps it burns")
	return not slowed and not burnt


func _moon_light(lantern: MoonLantern) -> Array:
	var light: OmniLight3D = lantern.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	return [lantern.radius(), light.omni_range]


## A fresh run with `omen` on every night that can have one.
func _start(omen: StringName) -> void:
	await _close_main()
	await _clear_staged_mobs()
	var config: RunConfig = _config()
	config.omen_override = omen
	await _start_fresh_run(config)
	_spawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner


## The camp on day `day` under `omen`, before its night. The heroes stand
## still, and no mob comes until a check asks for one.
func _open_camp(omen: StringName, day: int = 3) -> void:
	await _start(omen)
	for hero in Party.heroes():
		hero.set_physics_process(false)
	_came.clear()
	_spawner.mob_spawned.connect(func(mob: Node3D, _definition: MobDefinition) -> void:
		mob.set_physics_process(false)  # held where it rose
		_came.append(mob as Mob))
	TimeManager.day_number = day


## Night 3 under `omen`, its whole wave let onto the field at once.
func _play_wave(omen: StringName) -> void:
	await _open_camp(omen)
	_spawner.first_push_seconds = 0.1
	_spawner.push_gap_seconds = PackedFloat32Array([0.1])
	_spawner.mob_interval_seconds = 0.0
	_spawner.mob_cap = 99
	_skip_to_night()
	var planned: int = _spawner.build_wave(3).size()
	_check(await _wait_until(func() -> bool: return _came.size() == planned, 60.0), "%s: its %d mobs come" % [omen, planned])


## The imps, beasts and gremlins that came.
func _counts() -> Array:
	return [_spawner.mob_definition, _spawner.heavy_definition, _spawner.sneak_definition].map(func(kind: MobDefinition) -> int:
		return _came.filter(func(mob: Mob) -> bool: return mob.definition == kind).size())


## The different max HPs of the imps that came.
func _imp_hp() -> Array:
	var found: Dictionary = {}
	for mob in _came:
		if mob.definition == _spawner.mob_definition:
			found[mob.max_hp()] = true
	return found.keys()


## Beats the night's imps and counts the Glow Shards they leave.
func _shards_from_imps() -> int:
	var left: Array[int] = [0]
	var count: Callable = func(node: Node) -> void:
		if node is ItemPickup and (node as ItemPickup).item_id == &"glow_shards":
			left[0] += 1
	get_tree().node_added.connect(count)
	for mob in _came:
		if mob.definition == _spawner.mob_definition:
			mob.take_damage(99999, null)
	get_tree().node_added.disconnect(count)
	await get_tree().process_frame
	return left[0]
