class_name HeroTool
extends RefCounted

## HeroTool
##
## A hero's signature tool (Leo's stick, Nela's slingshot), made at the
## Crafting Table one tier at a time, per run (Hero composes one and
## answers for it: `tool_tier`, `set_tool_tier`, `tool_effect_tier` and
## the rest). It owns the tier, adds each tier's damage bonus and range
## factor to the hero, the tiers' on-hit effects (the burn and its
## splash, the glow), and the night light.
## Settled: the signature's float text lasts 2.8 s in both roles (the
## companion's was 2.7 s).

## The tier the hero owns (0: none yet).
var tier: int = 0

var _hero: Hero = null
## The small personal light an owned `night_light` tier gives at night.
var _light: OmniLight3D = null


func _init(hero: Hero) -> void:
	_hero = hero


## Raises the tool to `to_tier`, adding each new tier's damage bonus and
## its range factor for this role. A tier the hero already owns, or one
## past the hero's last, changes nothing. `quiet` skips the float text.
func raise_to(to_tier: int, quiet: bool) -> void:
	var definition: HeroDefinition = _hero.hero
	if definition == null:
		return
	to_tier = mini(to_tier, definition.tier_count())
	if to_tier <= tier:
		return
	for n in range(tier + 1, to_tier + 1):
		var step: ToolTier = definition.tier(n)
		_hero.attack_damage += step.damage_bonus
		_hero.attack_range *= _range_factor_of(step)
	tier = to_tier
	update_light()
	if not quiet:
		Fx.float_text(_hero, "%s!" % definition.tier(to_tier).label.to_upper(), Color(1.0, 0.85, 0.4), 2.8)
		Fx.burst(&"level_up", _hero.global_position)


## Takes the tiers' range factors back off and drops to no tool (a fresh
## run; the damage is reset from the stats by Hero).
func clear() -> void:
	if tier > 0 and _hero.hero != null:
		for n in range(1, tier + 1):
			var factor: float = _range_factor_of(_hero.hero.tier(n))
			if factor > 0.0:
				_hero.attack_range /= factor
		tier = 0
		update_light()


## The highest tier the hero owns that has `effect`, or null.
func effect_tier(effect: StringName) -> ToolTier:
	var definition: HeroDefinition = _hero.hero
	if definition == null:
		return null
	for n in range(tier, 0, -1):
		if definition.tier(n).effects.has(effect):
			return definition.tier(n)
	return null


## How far the night light reaches: further with a `bright_light` tier
## (the Blaze Stick); 0 without a light.
func light_range() -> float:
	var light: ToolTier = effect_tier(&"bright_light")
	if light == null:
		light = effect_tier(&"night_light")
	return light.light_range if light != null else 0.0


## True while the personal light is lit.
func is_light_on() -> bool:
	return _light != null and _light.visible


## The tool's on-hit effects on `target`: the Glow Sling's glow, the
## Ember Stick's burn and the Blaze Stick's splash onto the mobs beside it.
func on_hit(target: Node) -> void:
	var glow: ToolTier = effect_tier(&"glow_hit")
	if glow != null:
		GlowMark.light(target, glow)
	var burn: ToolTier = effect_tier(&"burn")
	if burn != null:
		Burn.ignite(target, burn)
		var splash: ToolTier = effect_tier(&"burn_splash")
		if splash != null and target is Node3D:
			Burn.splash(target as Node3D, splash.burn_splash_radius, burn)


## The night light is on at night while the hero is up, with a
## `night_light` tier, and not inside a torch's light (it doesn't stack).
func update_light() -> void:
	var lit: bool = effect_tier(&"night_light") != null and TimeManager.is_night() and not _hero.is_down() \
		and not _near_torch()
	if lit and _light == null:
		_light = OmniLight3D.new()
		_light.name = "ToolLight"
		_light.light_color = Color(1.0, 0.62, 0.3)
		_light.light_energy = 1.2
		_light.position = Vector3(0, 1.1, 0)
		_hero.add_child(_light)
	if _light != null:
		_light.visible = lit
		_light.omni_range = light_range()


## A tier's range factor for this role (the companion reads
## `companion_range_factor`).
func _range_factor_of(step: ToolTier) -> float:
	return step.companion_range_factor if _hero._is_companion_role() else step.range_factor


func _near_torch() -> bool:
	if not _hero.is_inside_tree():
		return false
	for torch in _hero.get_tree().get_nodes_in_group(Torch.GROUP):
		if (torch as Torch).affects(_hero.global_position):
			return true
	return false
