extends "res://tests/unit/unit_test.gd"

## The player's hero answers whether it can eat, bandage the companion
## and plant a torch right now, and its actions refuse exactly when the
## answer is no (the HUD's eat, bandage and torch slots light from the
## same answers). Each test puts the real heroes in the tree with an
## empty stash, and takes them out after.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/PlayerBoy.tscn")
const COMPANION_SCENE: PackedScene = preload("res://scenes/companions/Sibling.tscn")

var player: Hero = null
var companion: Hero = null


func _init() -> void:
	ResourceManager.reset()
	RunSession.reset(RunConfig.for_chapter(1))
	# The unit-run scene: the root itself is busy readying it.
	var root: Node = (Engine.get_main_loop() as SceneTree).current_scene
	player = PLAYER_SCENE.instantiate() as Hero
	root.add_child(player)
	companion = COMPANION_SCENE.instantiate() as Hero
	root.add_child(companion)
	player.global_position = Vector3.ZERO
	companion.global_position = Vector3(1.0, 0.0, 0.0)
	player.current_hp = player.max_hp - 20


func after_each() -> void:
	for hero in [player, companion]:
		if hero != null:
			hero.get_parent().remove_child(hero)
			hero.free()
	ResourceManager.reset()
	RunSession.forget_last_run()


func test_eat_with_a_snack() -> void:
	ResourceManager.add(&"snack", 1)
	check(player.can_eat(), "a hurt hero with a snack can eat")
	player.try_eat_berries()
	check_eq(ResourceManager.get_count(&"snack"), 0, "eating takes the snack")


func test_eat_with_two_berries() -> void:
	ResourceManager.add(&"berries", 2)
	check(player.can_eat(), "a hurt hero with two berries can eat a meal")
	var before: int = player.current_hp
	player.try_eat_berries()
	check_eq(ResourceManager.get_count(&"berries"), 0, "the meal takes both berries")
	check(player.current_hp > before, "the meal heals")


func test_eat_with_one_berry() -> void:
	ResourceManager.add(&"berries", 1)
	check(not player.can_eat(), "one berry is not a meal")
	var before: int = player.current_hp
	player.try_eat_berries()
	check_eq(ResourceManager.get_count(&"berries"), 1, "the berry is kept")
	check_eq(player.current_hp, before, "nothing is eaten")


func test_eat_at_full_health() -> void:
	ResourceManager.add(&"snack", 1)
	player.current_hp = player.max_hp
	check(not player.can_eat(), "a hero at full health does not eat")
	player.try_eat_berries()
	check_eq(ResourceManager.get_count(&"snack"), 1, "the snack is kept")


func test_bandage_a_hurt_companion_in_reach() -> void:
	ResourceManager.add(&"bandage", 1)
	companion.current_hp = companion.max_hp - 30
	check(player.can_bandage(), "a hurt companion in reach can be bandaged")
	var before: int = companion.current_hp
	check(player.try_use_bandage(), "the bandage goes on")
	check_eq(ResourceManager.get_count(&"bandage"), 0, "bandaging takes the bandage")
	check(companion.current_hp > before, "the bandage heals the companion")


func test_bandage_a_whole_companion() -> void:
	ResourceManager.add(&"bandage", 1)
	companion.current_hp = companion.max_hp
	check(not player.can_bandage(), "a companion at full health needs no bandage")
	check(not player.try_use_bandage(), "the bandage is refused")
	check_eq(ResourceManager.get_count(&"bandage"), 1, "the bandage is kept")


func test_bandage_out_of_reach() -> void:
	ResourceManager.add(&"bandage", 1)
	companion.current_hp = companion.max_hp - 30
	companion.global_position = Vector3(10.0, 0.0, 0.0)
	check(not player.can_bandage(), "a hurt companion out of reach cannot be bandaged")
	check(not player.try_use_bandage(), "the bandage is refused")
	check_eq(ResourceManager.get_count(&"bandage"), 1, "the bandage is kept")
	check_eq(companion.current_hp, companion.max_hp - 30, "the companion is not healed")


func test_bandage_without_one() -> void:
	companion.current_hp = companion.max_hp - 30
	check(not player.can_bandage(), "no bandage, no bandaging")
	check(not player.try_use_bandage(), "the action is refused")
	check_eq(companion.current_hp, companion.max_hp - 30, "the companion is not healed")


func test_torch_with_one() -> void:
	ResourceManager.add(&"torch", 1)
	check(player.can_place_torch(), "a hero with a torch can plant it")
	player.try_place_torch()
	check_eq(ResourceManager.get_count(&"torch"), 0, "planting takes the torch")
	for torch in player.get_tree().get_nodes_in_group(Torch.GROUP):
		torch.get_parent().remove_child(torch)
		torch.free()


func test_torch_without_one() -> void:
	check(not player.can_place_torch(), "no torch, nothing to plant")
	var before: int = player.get_tree().get_nodes_in_group(Torch.GROUP).size()
	player.try_place_torch()
	check_eq(player.get_tree().get_nodes_in_group(Torch.GROUP).size(), before, "no torch is planted")
