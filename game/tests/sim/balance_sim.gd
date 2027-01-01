extends Node

## Balance simulation (a tuning aid, not a pass/fail test). Plays one
## run's nights unattended and prints how each went, then the run as one
## line of JSON. tools/balance_sim.sh plays many seeds at once and sums
## them up; use that for any number you mean to tune against.
##
##   godot --headless --fixed-fps 60 --path game \
##       res://tests/sim/balance_sim.tscn -- [options]
##
##   hero=leo|nela  who is played (default leo; the other is the sibling)
##   prepared       a modestly prepared camp (below); else nothing is built
##   campsite=ID    where: hollow_wood (default) or lakeshore, which is a run
##                  of 3 nights of no chapter; with endless, on either
##   walled         a camp of rank 2 with upgraded fences by night 3 (below)
##   upgraded       a camp that goes on growing after night 3 (below)
##   without=ID     the walled or upgraded camp without this upgrade (bramble_wall,
##                  wide_trap ...): what it is made from stays
##   seed=N         fixes everything random: the pushes' sides, the omens,
##                  loot, perks (1)
##   chapter=1|2    the chapter's rules and length (1)
##   endless        an endless run instead (Chapter 2's rules, the Moon
##                  Lantern lit, no Moon-Eater, no last night)
##   nights=N       another run length
##   last=N         stop after night N; a run that gets there counts as won
##   start=N        the first night played (1). Heroes start it at level 1
##   level=N        both heroes start at this level (1)
##   task=0-4       the sibling's task: idle, follow, guard, gather,
##                  repair (2, guard)
##   hold           the hero meets the mobs by the camp (within
##                  HOLD_RADIUS of the fire) instead of running out to them
##   idle           the weaker player: stays by the fire, only auto-fights
##                  and never presses Space
##   no_moves       the hero chases but never uses the signature move
##   no_beasts      no Bramble Beasts
##   omen=ID        this omen every night that can have one (swarm,
##                  thieves, stomping, dark), or none for no omens; by
##                  default the seed deals them as in the game
##   summary <file>...   play nothing: sum up the runs in these logs
##
## Prepared, at each nightfall (sim_prep.gd):
##   night 1   2 Wooden Fences (N, S), 1 torch
##   night 2   4 fences (one per lane), 2 torches
##   night 3+  camp rank 2 (raised that day, which heals the campfire),
##             4 fences, 1 Snap Trap (N), 2 torches, tool tier 1
## Walled, the same on night 1, then:
##   night 2   camp rank 2, 2 of the 4 fences are Reinforced Walls (N, S),
##             2 torches
##   night 3   4 Reinforced Walls, 1 Snap Trap, 2 torches, tool tier 1
##   night 4+  what the upgraded camp has a night later
## Upgraded, the same up to night 3, then:
##   night 4   camp rank 3 (heals the campfire again), 2 of the fences are
##             Reinforced Walls (N, S), the trap is a Wide Trap, 1 Watch Post
##   night 5   4 Reinforced Walls, the post is a Long Sling Post, 1 Glow
##             Lantern
##   night 6   2 of the walls are Bramble Walls, a second post, a Boulder
##             Sling Post, and the lantern is a Big Lantern
##   night 7+  4 Bramble Walls
## That is in Hollow Wood. Elsewhere the lanes are taken in the campsite's own
## order: at the Lakeshore S, E, W, and the fourth fence beside the one in
## the south.
## Torches and tools stay as they are, so only the camp makes the
## difference. It has no Gate: nobody has to walk out of this open camp.
## Each day whatever broke is built (and upgraded) again, buildings are
## mended and the trap refilled. The hero gets the XP for what is new, as
## in the game.
##
## The player: by default the hero chases the nearest mob, helps the
## sibling up when no mob is near, and uses the signature move as a person
## would (sim_reflex.gd): on a bunch of mobs, a moment after it formed.
##
## The clock: `--fixed-fps 60` steps the game 1/60 s a frame however long
## the frame takes, so it plays as fast as the machine can and a busy
## machine changes nothing but the wait. Night lengths are added up from
## the game's own frame steps.
##
## What it leaves out: days are skipped (both heroes heal to full, as 200
## s of regen would do, but nothing is gathered, eaten or repaired by
## hand and the campfire is mended only by a new camp rank), the prepared camp has no
## Crafting Table, the Moon Lantern gets no shards, and the hero never
## dodges, retreats or picks targets cleverly.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")
const Prep = preload("res://tests/sim/sim_prep.gd")
const Dice = preload("res://tests/sim/sim_dice.gd")
const Reflex = preload("res://tests/sim/sim_reflex.gd")
const Report = preload("res://tests/sim/sim_report.gd")
## Frames between the hero's looks for a new target (0.1 s).
const THINK_FRAMES: int = 6
## `hold`: how far from the fire a mob is met (m), and how far from it the
## player waits.
const HOLD_RADIUS: float = 8.0
const HOLD_WAIT: float = 2.5
## The weaker player walks back when drawn this far from the fire (m) and
## no mob is left there to fight.
const IDLE_RADIUS: float = 4.0
## The player helps a downed sibling when no mob is this close (m).
const RESCUE_CLEARANCE: float = 5.0
## Game seconds after which a night is given up as stuck (the Moon-Eater
## holds its night until it is calmed).
const NIGHT_LIMIT: float = 600.0
const OPTIONS: PackedStringArray = ["hero", "campsite", "prepared", "walled", "upgraded", "without", "seed", "chapter", "endless", "nights", "last", "start", "level", "task", "idle", "hold", "no_moves", "no_beasts", "omen"]
const TASKS: PackedStringArray = ["idle", "follow", "guard", "gather", "repair"]

var _options: Dictionary = {}
var _player: Hero = null
var _companion: Companion = null
var _fire: BaseCore = null
var _built: Dictionary = {}  # spot -> Building
var _reflex: Reflex = null
## The hero's own view of what the signature move would hit.
var _move_view: HeroSignatureMove = null
var _planned: int = 0
var _arrived: int = 0
## Tonight's counts, by the names they have in the night's record.
var _counts: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] == "summary":
		print(Report.summary(_read_runs(args.slice(1))))
		get_tree().quit(0)
		return
	for arg in args:
		_options[arg.get_slice("=", 0)] = arg.get_slice("=", 1) if arg.contains("=") else "1"
	for option in _options.keys():
		if not OPTIONS.has(option):
			printerr("balance_sim: no option '%s' (they are listed in balance_sim.gd)" % option)
			get_tree().quit(1)
			return
	if _options.has("omen") and _options["omen"] != String(RunConfig.NO_OMEN) and Omens.get_omen(StringName(_options["omen"])) == null:
		printerr("balance_sim: no omen '%s'" % _options["omen"])
		get_tree().quit(1)
		return
	if _options.has("without") and not Prep.UPGRADED_FROM.has(StringName(_options["without"])):
		printerr("balance_sim: no upgrade '%s'" % _options["without"])
		get_tree().quit(1)
		return
	if Campsites.get_campsite(_campsite_id()) == null:
		printerr("balance_sim: no campsite '%s'" % _campsite_id())
		get_tree().quit(1)
		return
	if _options.has("chapter") and _campsite_id() != Campsites.HOLLOW_WOOD:
		printerr("balance_sim: the chapters are played in Hollow Wood only")
		get_tree().quit(1)
		return
	await _frames(2)
	if not is_equal_approx(get_process_delta_time(), 1.0 / 60.0):
		push_warning("balance_sim: without --fixed-fps 60 it plays in real time and is not repeatable")
	var run: Dictionary = await _play()
	print(Report.RUN_PREFIX + JSON.stringify(run))
	get_tree().quit(0)


func _option(name_: String, default: int) -> int:
	return int(_options.get(name_, default))


func _play() -> Dictionary:
	var seed_number: int = _option("seed", 1)
	var config: RunConfig = _run_config(seed_number)
	RunSession.reset(config)
	var main: Node = MAIN_SCENE.instantiate()
	main.get_node("TestWorld/Navigation").set("bake_on_thread", false)
	add_child(main)
	await _frames(2)
	(get_tree().get_first_node_in_group("controls_overlay") as Node).call("close")
	_player = Party.player_hero()
	_companion = Party.companion() as Companion
	_fire = get_tree().get_first_node_in_group("base_core") as BaseCore
	_reflex = Reflex.new(seed_number)
	_move_view = HeroSignatureMove.new(_player)
	Rescue.find(get_tree()).rescued.connect(func(hero: Hero) -> void: _count("hero_rescues" if hero == _player else "sibling_rescues"))
	BuildManager.building_upgraded.connect(_on_upgraded)
	ProgressionManager.xp_gained.connect(func(_hero: Node, amount: int, source: StringName) -> void:
		if source == &"kill":
			_count("kill_xp", amount))
	get_tree().node_added.connect(_on_node_added)
	_companion.set_task(_option("task", Companion.Task.GUARD_BASE))
	_start_at(_option("start", 1), _option("level", 1))
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	if _options.has("no_beasts"):
		spawner.heavy_definition = null
	spawner.wave_started.connect(func(_night: int, count: int) -> void:
		_planned = count
		_arrived = 0)
	spawner.mob_spawned.connect(func(mob: Node3D, _definition: MobDefinition) -> void:
		_arrived += 1
		if mob is BossController:
			Dice.watch(mob, seed_number, 3))
	Dice.watch(spawner, seed_number, 0)
	Dice.watch(_player, seed_number, 1)
	Dice.watch(_companion, seed_number, 2)
	_player.global_position = Vector3(1.5, 0, 1.5)

	var nights: Array[Dictionary] = []
	while GameManager.is_playing():
		if _camp_kind() != "unprepared":
			_prepare(TimeManager.day_number)
		await _frames(60)  # the paths take in the new fences
		var night: Dictionary = await _play_night()
		nights.append(night)
		print("sim: %s" % JSON.stringify(night))
		if TimeManager.is_night() and GameManager.is_playing():
			return _run_record(seed_number, nights, false, "Stuck: the night never ended.")
		if GameManager.is_playing() and TimeManager.day_number >= _option("last", 1000):
			return _run_record(seed_number, nights, true, "Stopped after night %d." % _option("last", 1000))
		while GameManager.is_playing() and TimeManager.current_phase == TimeManager.Phase.DAWN:
			await get_tree().process_frame
	return _run_record(seed_number, nights, GameManager.run_state == GameManager.RunState.WON, GameManager.end_reason)


func _run_config(seed_number: int) -> RunConfig:
	var config: RunConfig = null
	if _options.has("endless"):
		config = RunConfig.for_endless()
	elif _campsite_id() == Campsites.LAKESHORE:
		config = RunConfig.for_lakeshore()
	else:
		config = RunConfig.for_chapter(_option("chapter", 1))
	config.campsite_id = _campsite_id()
	config.nights_to_win = _option("nights", config.nights_to_win)
	config.set_party(StringName(_options.get("hero", "leo")))
	config.perk_seed = seed_number
	config.loot_seed = seed_number
	config.wave_seed = seed_number
	config.chest_seed = seed_number
	config.omen_seed = seed_number
	config.omen_override = StringName(_options.get("omen", ""))
	config.day_chest_day = 0
	# Level-ups take the first perk card at once; the picker never opens.
	config.perk_auto_pick_seconds = 0.0
	return config


func _campsite_id() -> StringName:
	return StringName(_options.get("campsite", Campsites.HOLLOW_WOOD))


## What its player builds.
func _camp_kind() -> String:
	for kind in ["walled", "upgraded", "prepared"]:
		if _options.has(kind):
			return kind
	return "unprepared"


func _run_record(seed_number: int, nights: Array[Dictionary], won: bool, reason: String) -> Dictionary:
	var run: RunConfig = RunSession.config
	var parts: PackedStringArray = [
		run.campsite().display_name,
		String(run.hero_id),
		_camp_kind(),
		"endless" if run.endless else "no chapter" if run.chapter == RunConfig.NO_CHAPTER else "chapter %d" % run.chapter,
		"sibling on %s" % TASKS[_companion.get_task()],
	]
	# Whatever else was changed belongs in the setup's name too.
	for option in ["nights", "last", "start", "level", "omen", "without"]:
		if _options.has(option):
			parts.append("%s=%s" % [option, _options[option]])
	for option in ["idle", "hold", "no_moves", "no_beasts"]:
		if _options.has(option):
			parts.append(option)
	return {"setup": ", ".join(parts), "seed": seed_number, "won": won, "reason": reason, "nights": nights}


## Starts on day `first_night` with both heroes at `level`.
func _start_at(first_night: int, level: int) -> void:
	if first_night > 1:
		TimeManager.start_run(first_night)
	if level > 1:
		for hero in Party.heroes():
			ProgressionManager.award_xp(hero, hero.stats.xp_table[level - 1], &"sim")


## Skips to the night and plays it to its dawn, or to the run's end.
func _play_night() -> Dictionary:
	# A real day regenerates both heroes fully.
	for hero in Party.heroes():
		hero.heal(hero.max_hp)
	while not TimeManager.is_night():
		TimeManager.skip_phase()
	var number: int = TimeManager.day_number
	var omen: OmenDefinition = RunSession.omen_tonight()
	var seconds: float = 0.0
	var frame: int = 0
	_counts = {"hero_moves": 0, "sibling_moves": 0, "hero_rescues": 0, "sibling_rescues": 0, "kill_xp": 0, "shards": 0}
	var cooldowns: Dictionary = {}
	while TimeManager.is_night() and GameManager.is_playing() and seconds < NIGHT_LIMIT:
		if frame % THINK_FRAMES == 0:
			_command()
			if not _options.has("idle") and not _options.has("no_moves"):
				_use_move(THINK_FRAMES * get_process_delta_time())
		frame += 1
		await get_tree().process_frame
		for hero in Party.heroes():
			var cooldown: float = hero.get_signature_move_cooldown_ratio()
			if cooldown > float(cooldowns.get(hero, 0.0)):
				_count("hero_moves" if hero == _player else "sibling_moves")
			cooldowns[hero] = cooldown
		seconds += get_process_delta_time()
	var record: Dictionary = {
		"night": number, "omen": String(omen.id) if omen != null else "", "seconds": snappedf(seconds, 0.1), "dawned": not TimeManager.is_night(),
		"fire": _fire.current_hp, "hero": _player.current_hp, "sibling": _companion.current_hp,
		"level": ProgressionManager.get_level(_player), "planned": _planned, "arrived": _arrived,
	}
	record.merge(_counts)
	return record


func _count(what: String, amount: int = 1) -> void:
	_counts[what] = int(_counts.get(what, 0)) + amount


## A mob's loot falls (its item is set before it enters the tree).
func _on_node_added(node: Node) -> void:
	if node is ItemPickup and (node as ItemPickup).item_id == &"glow_shards":
		_count("shards", (node as ItemPickup).amount)


## Space, on a bunch of mobs.
func _use_move(delta: float) -> void:
	var target: Mob = _move_view.best_aim() if _player.can_use_signature_move() else null
	var spot: Vector3 = target.global_position if target != null else Vector3.ZERO
	var count: int = _move_view.mobs_in_area(_move_view.center_for(spot)).size() if target != null else 0
	if _reflex.step(delta, count, spot):
		_player.use_signature_move(_reflex.aim)


## What the player tells the hero to do now.
func _command() -> void:
	if _options.has("idle"):
		if not _player.call("has_command") and _from_fire(_player) > IDLE_RADIUS \
				and _player.nearest_mob(_player.call("auto_attack_radius")) == null:
			_walk_back(1.5)
		return
	# A downed sibling comes first, when no mob is near.
	var fallen: Hero = Rescue.target_of(_player)
	if fallen != null and _player.nearest_mob(RESCUE_CLEARANCE) == null:
		_player.call("command_rescue", fallen)
		return
	if _player.is_attacking() and _player.call("has_command"):
		return
	# The nearest mob, like a kid clicking it.
	var nearest: Node3D = _player.nearest_mob(INF)
	if _options.has("hold"):
		nearest = _nearest_by_the_camp()
	if nearest != null:
		_player.call("command_attack", nearest)
	elif _options.has("hold") and _from_fire(_player) > HOLD_WAIT + 1.0 and not _player.call("has_command"):
		_walk_back(HOLD_WAIT)


func _nearest_by_the_camp() -> Node3D:
	var best: Node3D = null
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Node3D = node as Node3D
		if _from_fire(mob) <= HOLD_RADIUS and (best == null
				or _player.global_position.distance_to(mob.global_position) < _player.global_position.distance_to(best.global_position)):
			best = mob
	return best


func _from_fire(node: Node3D) -> float:
	var away: Vector3 = node.global_position - _fire.global_position
	return Vector2(away.x, away.z).length()


## Back toward the fire, to `distance` metres from it.
func _walk_back(distance: float) -> void:
	var away: Vector3 = _player.global_position - _fire.global_position
	away.y = 0.0
	_player.call("command_move", _fire.global_position + away.normalized() * distance)


## Brings the camp up to what its player has on `night`.
func _prepare(night: int) -> void:
	var camp: Dictionary = Prep.camp_for(night)
	match _camp_kind():
		"walled":
			camp = Prep.walled_camp_for(night)
		"upgraded":
			camp = Prep.upgraded_camp_for(night)
	for recipe in CraftingManager.get_recipes():
		if recipe.camp_rank > _fire.rank and recipe.camp_rank <= int(camp["camp_rank"]):
			_fire.raise_rank()
			_earn_recipe_xp(recipe.id)
	for group in Prep.GROUPS:
		var wanted: Dictionary = Prep.buildings(camp, group, RunSession.config.campsite())
		for spot in wanted.keys():
			_bring_up(spot, Prep.path_to(wanted[spot], StringName(_options.get("without", ""))))
	for building in _built.values():
		if not is_instance_valid(building):
			continue
		if building is SnapTrap:
			(building as SnapTrap).recharge()
		else:
			(building as Building).repair((building as Building).get_max_hp())
	for spot in Prep.TORCH_SPOTS.slice(0, camp["torches"]):
		var torch: Torch = Torch.SCENE.instantiate() as Torch
		get_tree().current_scene.add_child(torch)
		torch.global_position = spot
		torch.kindle(_player)
		_earn_recipe_xp(&"torch")
	if _player.tool_tier < int(camp["tool_tier"]):
		_player.set_tool_tier(camp["tool_tier"])
		_earn_recipe_xp(_player.hero.signature_tiers[0].recipe)


## Builds the first of `path` on `spot` if nothing stands there, and
## upgrades what does along the path to its end.
func _bring_up(spot: Vector3, path: Array[StringName]) -> void:
	if not is_instance_valid(_built.get(spot)):
		var across: float = PI / 2.0 if absf(spot.x) > absf(spot.z) else 0.0
		var where: Transform3D = Transform3D(Basis(Vector3.UP, across), spot)
		_built[spot] = BuildManager.place_blueprint(BuildManager.get_definition(path[0]), where, {})
		(_built[spot] as Building).complete_construction(_player)
	while (_built[spot] as Building).definition.id != path[-1]:
		var building: Building = _built[spot]
		var next: StringName = path[path.find(building.definition.id) + 1]
		for option in building.definition.upgrades:
			if option.becomes == next:
				Upgrade.new(building, option, {}).work(INF, _player)


## The better building takes the old one's place.
func _on_upgraded(building: Node) -> void:
	for spot in _built.keys():
		if (building as Node3D).global_position.distance_to(spot) < 0.1:
			_built[spot] = building


func _earn_recipe_xp(id: StringName) -> void:
	for recipe in CraftingManager.get_recipes():
		if recipe.id == id:
			ProgressionManager.award_xp(_player, recipe.xp_reward, &"craft")


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## The runs in the logs at `paths` (each line balance_sim.gd printed).
func _read_runs(paths: PackedStringArray) -> Array:
	var runs: Array = []
	for path in paths:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with(Report.RUN_PREFIX):
				runs.append(JSON.parse_string(line.trim_prefix(Report.RUN_PREFIX)))
	return runs
