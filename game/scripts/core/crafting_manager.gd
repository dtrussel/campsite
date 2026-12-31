extends Node

## CraftingManager
##
## Autoload that owns the recipe list and the craft action. Loads
## every CraftingRecipe under res://resources/recipes/ at startup.
## Spending and granting go through ResourceManager; XP goes through
## ProgressionManager, credited to whoever crafted.

signal crafted(recipe: CraftingRecipe, crafter: Node)

const RECIPES_DIR: String = "res://resources/recipes/"

## True only while craft() is adding the output, so listeners can tell
## crafted items apart from gathered ones.
var is_crafting: bool = false

var _recipes: Array[CraftingRecipe] = []


func _ready() -> void:
	for loaded in DefinitionLoader.load_all(RECIPES_DIR):
		var recipe: CraftingRecipe = loaded as CraftingRecipe
		if recipe == null or recipe.id == &"":
			push_warning("CraftingManager: skipping invalid recipe %s" % loaded.resource_path)
			continue
		_recipes.append(recipe)
	_recipes.sort_custom(func(a: CraftingRecipe, b: CraftingRecipe) -> bool:
		return a.sort_order < b.sort_order
	)


## Saving system (RunSession): back to a fresh run, no craft in
## progress.
func reset() -> void:
	is_crafting = false


## Saving system: nothing of crafting is saved (a craft never spans a
## save).
func save_state() -> Dictionary:
	return {}


## Saving system: nothing to load.
func load_state(_data: Dictionary) -> void:
	pass


func get_recipes() -> Array[CraftingRecipe]:
	return _recipes


## Whether the crafting panel lists `recipe` now. A tool tier is listed
## while it is the next one for a hero in the camp, so an owned tier is
## off the list, and so with camp ranks; every other recipe always is on
## it.
func is_offered(recipe: CraftingRecipe) -> bool:
	if recipe == null:
		return false
	if recipe.effect == CraftingRecipe.EFFECT_CAMP_RANK:
		return recipe.camp_rank == BuildOffer.camp_rank() + 1
	if recipe.effect != CraftingRecipe.EFFECT_TOOL_TIER:
		return true
	var holder: Hero = _tier_owner(recipe.id)
	return holder != null and holder.tool_tier == holder.tier_of_recipe(recipe.id) - 1


## Why a listed `recipe` cannot be made at this time of day, whatever the
## stash holds, or "". Raising the camp rank heals the campfire fully, so
## it cannot be kept for a bad night.
func reason_off(recipe: CraftingRecipe) -> String:
	if recipe.effect == CraftingRecipe.EFFECT_CAMP_RANK and not TimeManager.is_daytime():
		return TimeManager.BY_DAY_ONLY
	return ""


func can_craft(recipe: CraftingRecipe) -> bool:
	if recipe == null or not ResourceManager.can_afford(recipe.inputs) or reason_off(recipe) != "" or not _effect_possible(recipe):
		return false
	if recipe.output_id != &"" and ResourceManager.room_for(recipe.output_id) < recipe.output_amount:
		return false
	return recipe.station != CraftingRecipe.STATION_TABLE or has_table()


## Whether a Crafting Table stands in the camp (unlocks table recipes).
func has_table() -> bool:
	return not get_tree().get_nodes_in_group(CraftingTable.GROUP).is_empty()


func craft(recipe: CraftingRecipe, crafter: Node) -> bool:
	if not can_craft(recipe):
		return false
	if not ResourceManager.spend_costs(recipe.inputs):
		return false
	if recipe.effect != &"":
		_apply_effect(recipe)
	if recipe.output_id != &"":
		is_crafting = true
		ResourceManager.add(recipe.output_id, recipe.output_amount)
		is_crafting = false
	if crafter != null:
		ProgressionManager.award_xp(crafter, recipe.xp_reward, &"craft")
	GameManager.record(&"crafted", recipe.output_amount)
	PlaytestLog.write("crafted id=%s day=%d" % [recipe.id, TimeManager.day_number])
	AudioManager.play_sfx(&"craft")
	crafted.emit(recipe, crafter)
	return true


func _campfire() -> BaseCore:
	return get_tree().get_first_node_in_group("base_core") as BaseCore


## Whether an effect recipe can do anything right now (no wasted wood on
## a full campfire, a tool tier or camp rank only as the next).
func _effect_possible(recipe: CraftingRecipe) -> bool:
	match recipe.effect:
		&"":
			return true
		&"feed_fire":
			var fire: BaseCore = _campfire()
			return fire != null and fire.get_missing_hp() > 0
		CraftingRecipe.EFFECT_CAMP_RANK:
			var fire: BaseCore = _campfire()
			return fire != null and not fire.is_destroyed and is_offered(recipe)
		CraftingRecipe.EFFECT_TOOL_TIER:
			# A hero's next tool tier, whichever role the hero plays.
			var holder: Hero = _tier_owner(recipe.id)
			return holder != null and holder.tool_tier == holder.tier_of_recipe(recipe.id) - 1
		&"trap_refill":
			for trap in get_tree().get_nodes_in_group(SnapTrap.GROUP):
				if (trap as SnapTrap).needs_refill():
					return true
			return false
	return false


## The hero in the camp one of whose tool tiers `recipe_id` makes.
func _tier_owner(recipe_id: StringName) -> Hero:
	for hero in HeroRoster.all():
		if hero.tier_of_recipe(recipe_id) > 0:
			var node: Hero = HeroRoster.node_for(get_tree(), hero.id) as Hero
			return node if node != null and node.hero != null else null
	return null


func _apply_effect(recipe: CraftingRecipe) -> void:
	var effect: StringName = recipe.effect
	match effect:
		CraftingRecipe.EFFECT_TOOL_TIER:
			var holder: Hero = _tier_owner(recipe.id)
			holder.set_tool_tier(holder.tier_of_recipe(recipe.id))
			return
		&"trap_refill":
			for trap in get_tree().get_nodes_in_group(SnapTrap.GROUP):
				(trap as SnapTrap).recharge()
			return
	var fire: BaseCore = _campfire()
	if fire == null:
		return
	match effect:
		&"feed_fire":
			fire.repair(fire.repair_per_tap)
			Fx.burst(&"repair", fire.global_position + Vector3(0, 0.8, 0))
			Fx.float_text(fire, "+%d" % fire.repair_per_tap, Color(0.55, 1.0, 0.6), 1.8)
			GameManager.record(&"repairs")
		CraftingRecipe.EFFECT_CAMP_RANK:
			fire.raise_rank()
