class_name Hero
extends CharacterBody3D

## Hero
##
## Everything Leo or Nela does whichever role they play.
## The two role scripts extend it and add only what differs:
## - the player's hero (`player_controller.gd`): input, pointer commands
##   and the hit feel.
## - the companion (`Companion`): the task AI and the stuck watchdog.
## A downed hero waits for the other one or for dawn (Rescue has the rules).
##
## Outside code talks to a hero through this interface only: never read
## a role's private fields by name.
##
## The script is split into sections, one per part of the hero:
## the shared Frame, Work sites, Health, Attack, Signature move,
## Signature tool, Progress, Saving, Gathering with the shared queries, and Look. The
## larger parts live in their own scripts, which Hero composes and
## answers for: HeroWork (working a site), HeroAttack (the cooldown and
## the contact frame), HeroSignatureMove (the signature move), HeroTool
## (the signature tool's tiers) and HeroLook (where the head turns).

## HP changed (a hit, a heal, regen, a level-up or a revive).
signal health_changed(current_hp: int, max_hp: int)
## The hero went down at 0 HP (true) or got back up (false).
signal down_changed(is_down: bool)

## The hero played in this role; each role fills an empty one from the
## party in `_enter_tree`.
@export var hero: HeroDefinition
@export var stats: CharacterStatsDefinition

@onready var _visual: CharacterVisual = $Visual

var _work: HeroWork = HeroWork.new(self)
var _attacks: HeroAttack = HeroAttack.new(self)
var _signature_move: HeroSignatureMove = HeroSignatureMove.new(self)
var _tool: HeroTool = HeroTool.new(self)
var _look: HeroLook = HeroLook.new(self)


# --- Frame ---------------------------------------------------------------
# The per-frame step both roles share. Hero ticks the attack cooldown,
# health and the repair tap interval; a Down hero stops its hammer beat
# and does nothing else. Otherwise the role takes its own step through
# one hook (`_role_step`: what it does this frame and how it moves its
# body), then Hero stops the hammer beat if no site was worked, and
# feeds the visual its speed and facing, and the gather facing and clip.
# `_role_step` is the only per-frame thing a role defines.

## Below this ground speed (m/s) the visual keeps its facing (or faces
## the node being gathered) instead of turning to the motion.
@export var face_motion_speed: float = 0.2

## The play speed of an action clip (x) for a hero with no definition:
## the clip's own speed.
const UNDEFINED_PLAY_SPEED: float = 1.0


func _physics_process(delta: float) -> void:
	_tick_attack(delta)
	_signature_move.tick(delta)
	_tick_health(delta)
	_work.tick(delta)
	if _down:
		_work.beat.stop(_visual)
		return
	_role_step(delta)
	if _work.worked_site() == null:
		_work.beat.stop(_visual)
	_feed_visual(delta)


## Role hook: the role's own step this frame, while the hero is up. It
## decides what the hero does and moves the body (move_and_slide) however
## the role moves it.
func _role_step(_delta: float) -> void:
	pass


## The visual's locomotion speed and facing: toward the motion, or toward
## the node being gathered, playing its own gather clip (chop, pick or
## gather) at the role's gather speed.
func _feed_visual(delta: float) -> void:
	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	_visual.set_locomotion(planar_speed)
	if planar_speed > face_motion_speed and not _visual.is_in_action():
		_visual.face(velocity, delta)
	elif is_gathering():
		var node: ResourceNode = gather_target()
		_visual.face(node.global_position - global_position, delta)
		if not _visual.is_in_action():
			_visual.play_action(node.gather_animation, _gather_anim_speed())


## The gather clip's play speed in this role (the hero's data).
func _gather_anim_speed() -> float:
	return hero.gather_speed(_is_companion_role()) if hero != null else UNDEFINED_PLAY_SPEED


# --- Work sites ----------------------------------------------------------
# A hero works a work site (GLOSSARY) the same way in either role
# (HeroWork). The role chooses the site and walks the hero into reach
# with its own walker; once `in_work_reach`, it calls `work_site` each
# frame and acts on the report.

## How `work_site` went this frame.
enum WorkReport {
	## Still at it.
	WORKING,
	## The blueprint is built (the hero cheers), or the building is whole.
	FINISHED,
	## A repair tap found no wood (the hero shows the wood popup).
	OUT_OF_WOOD,
	## There is nothing here to work any more (freed, already built, or
	## not damaged).
	GONE,
}

## How close to a blueprint's footprint edge either kid builds from (m):
## one reach for both roles.
@export var build_reach: float = 0.75
## How close to a damaged building either kid repairs from (m), plus the
## building's radius: one reach for both roles.
@export var repair_reach: float = 1.4


## True while `site` is still something to work: a blueprint not yet
## built, or a building that needs repair. Untyped, so a site freed
## since the role chose it (a role's stored target) is just false.
func can_work(site: Variant) -> bool:
	return HeroWork.can_work(site)


## True when the hero stands close enough to work `site`: for a
## blueprint, within `build_reach` of its footprint; for a damaged
## building, within `repair_reach` plus its radius.
func in_work_reach(site: Node3D) -> bool:
	return _work.in_reach(site)


## Works `site` for one frame (the hero should be in reach). A blueprint:
## advances the build with the hammer beat, facing the site, and cheers
## when it is finished. A damaged building: faces it and taps it at once
## on a new repair, then each tap interval while the repair goes on, with
## the hammer swing; with no wood for the tap, shows the wood popup.
## Down, or with nothing to work, it does nothing; during the signature
## move the work waits.
func work_site(site: Node3D, delta: float) -> WorkReport:
	if _down:
		return WorkReport.GONE
	if is_using_signature_move():
		return WorkReport.WORKING
	return _work.work(site, delta, _visual)



# --- Health --------------------------------------------------------------
# Hits, heals, regen, the invulnerability window and being down. The
# role decides what being down means (`_on_down_changed`) and how a hit
# looks and sounds (`_show_hurt`).

## Overwritten by the stats' base health. The role sets its own default.
@export var max_hp: int = 50
## HP regained per second outside the night.
@export var regen_per_second: float = 1.2
## After a hit, further hits are ignored this long, so a crowd of mobs
## cannot delete a hero in one frame.
@export var hurt_invulnerability_seconds: float = 0.6

var current_hp: int = 0
var _down: bool = false
## The bar over the head; the role attaches it in `_ready`.
var _hp_bar: HealthBar3D = null
var _invulnerable_remaining: float = 0.0
var _regen_accumulator: float = 0.0


## True from reaching 0 HP until `revive`.
func is_down() -> bool:
	return _down


## True while the window after a hit ignores further hits.
func is_invulnerable() -> bool:
	return _invulnerable_remaining > 0.0


## The health bar over the hero's head (null before `_ready`).
func health_bar() -> HealthBar3D:
	return _hp_bar


## Ignores hits for `seconds` from now (a rescue's grace).
func make_invulnerable(seconds: float) -> void:
	_invulnerable_remaining = maxf(_invulnerable_remaining, seconds)


## Ends the invulnerability window now (tests and scripted hits).
func clear_invulnerability() -> void:
	_invulnerable_remaining = 0.0


## Mobs call this. Damage-taken perks (Stand Firm) apply here, in both
## roles. Ignored while down or inside the invulnerability window.
func take_damage(amount: int, _source: Node = null) -> void:
	if amount <= 0 or _down or _invulnerable_remaining > 0.0:
		return
	_invulnerable_remaining = hurt_invulnerability_seconds
	amount = HeroHits.damage_taken(self, amount)
	current_hp = maxi(0, current_hp - amount)
	health_changed.emit(current_hp, max_hp)
	_show_hurt(amount)
	if current_hp == 0:
		_set_down(true)
	elif not _visual.is_in_action():
		_visual.play_action(&"hit", hero.hit_play_speed if hero != null else UNDEFINED_PLAY_SPEED)


## Heals `amount` HP, up to max. Not while down.
func heal(amount: int) -> void:
	if amount <= 0 or _down or current_hp >= max_hp:
		return
	current_hp = mini(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)


## Gets a downed hero back up with `hp` HP (at least 1, at most max).
func revive(hp: int) -> void:
	if not _down:
		return
	current_hp = clampi(hp, 1, max_hp)
	_set_down(false)
	health_changed.emit(current_hp, max_hp)


## Beside a downed hero, helping them up: stands facing `fallen` and
## works its hands (the gather clip). The Rescue counts the time.
func _help_up(fallen: Hero, delta: float) -> void:
	if is_using_signature_move():
		return
	_visual.face(fallen.global_position - global_position, delta)
	if not _visual.is_in_action():
		_visual.play_action(&"gather", _gather_anim_speed())


## The shared frame calls this every physics frame: it runs the
## invulnerability window and regen (none at night or while down).
func _tick_health(delta: float) -> void:
	_invulnerable_remaining = maxf(0.0, _invulnerable_remaining - delta)
	if _down or TimeManager.is_night() or current_hp >= max_hp:
		_regen_accumulator = 0.0
		return
	_regen_accumulator += regen_per_second * delta
	if _regen_accumulator >= 1.0:
		var whole: int = int(_regen_accumulator)
		_regen_accumulator -= whole
		heal(whole)


## The role calls this once in `_ready`: a hero health bar at `height`,
## seen while they are hurt and kept in step with `health_changed`.
func _attach_health_bar(height: float, width: float) -> void:
	_hp_bar = HealthBar3D.attach(self, height, "hero", width)
	_hp_bar.hide_when_full = true
	health_changed.connect(func(hp: int, max_value: int) -> void: _hp_bar.set_value(hp, max_value))
	_hp_bar.set_value(current_hp, max_hp)


func _set_down(value: bool) -> void:
	if _down == value:
		return
	_down = value
	if value:
		velocity = Vector3.ZERO
		_attacks.cancel_wind_up()
		_signature_move.cancel()
		# The work stops at once, not on the next frame (which a run
		# ending this frame pauses).
		_work.stop(_visual)
		_visual.play_final(&"death")
	else:
		_visual.unlock(&"getup")
	_on_down_changed(value)
	down_changed.emit(value)


## Role hook: the hit's feedback (flash, number, sound).
func _show_hurt(_amount: int) -> void:
	pass


## Role hook: what going down (or back up) means for this role, run
## before `down_changed` is emitted.
func _on_down_changed(_is_down: bool) -> void:
	pass


# --- Attack --------------------------------------------------------------
# Attacking a target, reach, readiness and damage. HeroAttack owns the
# cooldown, the wind-up to the contact frame and the melee vs pebble
# branch; HeroHits stays the perk math underneath (every hit goes
# through its strike()). The role adds the feel: `_show_attack` (the
# swing animation) and `_swing` (the player's hit puff, the companion's
# sparkle). Every hit that lands hit-stops the target's visual, and the
# attack's first hit the hero's (`on_attack_hit`); the game itself never
# slows for it.

## An attack at `target` started (the swing or the pebble follows at the
## contact frame).
signal attacked(target: Node3D)

## Damage per hit before perks. Set from the stats' base attack; level-
## ups and the signature tool add to it.
@export var attack_damage: int = 4
## Reach before perks, from the definition by role (`_read_attack_tuning`).
## Read `get_attack_range()` wherever the reach matters.
@export var attack_range: float = 2.0
## Seconds between attacks, from the definition by role.
@export var attack_cooldown_seconds: float = 0.65


## Attacks `target` now: starts the cooldown and the attack animation,
## then at its contact frame fires a pebble (a ranged hero) or swings
## (melee). It does not wait for the cooldown: callers check
## `is_attack_ready()` first. False if the hero is down or `target`
## cannot be hit.
func attack(target: Node3D) -> bool:
	if _down or target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
		return false
	_attacks.start(target, _visual)
	return true


## True while an attack waits for its contact frame (tests).
func is_winding_up() -> bool:
	return _attacks.is_winding_up()


## The damage of one hit now, before per-target perks (Twin Strike).
func get_attack_damage() -> int:
	return attack_damage


## The reach of an attack now: `attack_range` after perks (Eagle Eye).
## Use this, not `attack_range`, wherever the reach matters.
func get_attack_range() -> float:
	return attack_range * PerkManager.multiplier(self, &"attack_range")


## True when the cooldown has run out and the hero is up and not in the
## middle of the signature move.
func is_attack_ready() -> bool:
	return not _down and _attacks.cooldown_remaining <= 0.0 and not is_using_signature_move()


## How much of the cooldown is left: 1 just after an attack, 0 when ready.
func get_attack_cooldown_ratio() -> float:
	return clampf(_attacks.cooldown_remaining / maxf(attack_cooldown_seconds, 0.01), 0.0, 1.0)


## True while the hero is fighting: its last attack's cooldown is still
## running and the target is still there. The player's hero also counts
## an attack command (walking to the target included).
func is_attacking() -> bool:
	return _attacks.fight_target() != null


## HeroHits.strike calls this for every hit the hero lands (a swing, a
## Big Swing extra, a pebble, a Ricochet bounce), after the damage: the
## hit-stop on the target (which squashes), and on a melee hero for its
## attack's first hit only (a ranged hero stopped as it let go), and the
## tool's on-hit effects (HeroTool).
func on_attack_hit(target: Node, _damage: int) -> void:
	if hero == null or not hero.ranged:
		_stop_for_attack()
	var target_visual: CharacterVisual = target.get_node_or_null("Visual") as CharacterVisual
	if target_visual != null:
		target_visual.hit_stop(true)
	_tool.on_hit(target)


## The hero's hit-stop for the attack in flight, once per attack.
func _stop_for_attack() -> void:
	_attacks.stop_once(_visual)


## The attack clip's play speed in this role (the hero's data).
func _attack_anim_speed() -> float:
	return hero.attack_speed(_is_companion_role()) if hero != null else UNDEFINED_PLAY_SPEED


## Reads reach and cooldown from the definition for this role: the
## companion reads the `companion_` fields.
func _read_attack_tuning() -> void:
	if hero == null:
		return
	if _is_companion_role():
		attack_range = hero.companion_attack_range
		attack_cooldown_seconds = hero.companion_attack_cooldown
	else:
		attack_range = hero.attack_range
		attack_cooldown_seconds = hero.attack_cooldown


## The shared frame calls this every physics frame: it runs the attack
## cooldown and the tool's night light.
func _tick_attack(delta: float) -> void:
	_attacks.tick(delta)
	_update_tool_light()


## Lands a melee hit on `target`, and on Big Swing's extra mobs, each
## with a `burst` puff.
func _land_swing(target: Node3D, burst: StringName) -> void:
	var extra: Array[Node3D] = HeroHits.extra_targets(self, target, &"melee")
	HeroHits.strike(self, target, get_attack_damage())
	Fx.burst(burst, target.global_position + Vector3(0, 0.7, 0))
	for other in extra:
		HeroHits.strike(self, other, get_attack_damage())
		Fx.burst(burst, other.global_position + Vector3(0, 0.7, 0))


## True in the companion role (it reads the definition's `companion_`
## attack fields). Asks Party, so it holds once the role group is joined:
## the companion joins before it reads its tuning; the player's hero reads
## its tuning in `_enter_tree`, where any answer but COMPANION is right.
func _is_companion_role() -> bool:
	return Party.role_of(self) == Party.COMPANION


## Role hook: how the attack starts (the swing or shot animation, at
## `_attack_anim_speed()`, whose contact frame times the hit).
func _show_attack(_target: Node3D) -> void:
	_visual.play_action(&"attack", _attack_anim_speed())


## Role hook: a melee swing at `target`, at the contact frame with the
## target in reach. By default it just lands.
func _swing(target: Node3D) -> void:
	_land_swing(target, &"hit")


# --- Signature move ------------------------------------------------------
# The hero's one strong move on a cooldown (HeroSignatureMove). The role
# only decides when to use it, and where to aim it.

## The hero's signature move, or null.
func signature_move() -> SignatureMove:
	return _signature_move.definition()


## True when the move works now: the hero has one, is up, and its
## cooldown has run out.
func can_use_signature_move() -> bool:
	return not _down and _signature_move.is_ready()


## Uses the signature move now, a thrown one at `aim` (pulled in to the
## hero's reach). It breaks off a gather, an attack in its
## wind-up and any work; it may hit nothing, and the cooldown runs all the
## same. False if it does not work now.
func use_signature_move(aim: Vector3 = global_position) -> bool:
	if not can_use_signature_move():
		return false
	cancel_gather()
	_attacks.give_way()
	_work.stop(_visual)
	_signature_move.start(_visual, aim)
	return true


## True while the hero is busy with the move: no attack, gather or work
## starts until it is over.
func is_using_signature_move() -> bool:
	return _signature_move.is_performing()


## How much of the move's cooldown is left: 1 just after it, 0 when ready.
func get_signature_move_cooldown_ratio() -> float:
	return _signature_move.cooldown_ratio()


# --- Signature tool ------------------------------------------------------
# The signature tool's tiers (HeroTool): their bonuses, the on-hit
# effects and the night light.

## The tier of the hero's signature tool (0: none yet), made at the
## Crafting Table one tier at a time, per run. Read-only outside: raise
## it with `set_tool_tier`. Save and crafting read it by name.
var tool_tier: int:
	get:
		return _tool.tier
## True once the hero owns tier 1 of their signature tool (Leo's Sturdy
## Stick, Nela's Slingshot).
var has_signature: bool:
	get:
		return _tool.tier > 0


## Gives the hero tier 1 of their signature tool (see `set_tool_tier`).
func apply_signature() -> void:
	set_tool_tier(1)


## Raises the signature tool to `tier`, adding each new tier's damage
## bonus and its range factor for this role (the companion reads
## `companion_range_factor`). A tier the hero already owns, or one past
## the hero's last, changes nothing. `quiet` skips the float text (a
## save being restored).
func set_tool_tier(tier: int, quiet: bool = false) -> void:
	_tool.raise_to(tier, quiet)
	_visual.show_tool_tier(_tool.tier)


## True if a tier the hero owns has `effect` (ToolTier.EFFECTS).
func has_tool_effect(effect: StringName) -> bool:
	return _tool.effect_tier(effect) != null


## The highest tier the hero owns that has `effect`, whose numbers the
## effect uses; null when no owned tier has it.
func tool_effect_tier(effect: StringName) -> ToolTier:
	return _tool.effect_tier(effect)


## The tier that `recipe_id` makes on this hero's tool path (1-based),
## or 0 if it is not one of this hero's tiers.
func tier_of_recipe(recipe_id: StringName) -> int:
	return hero.tier_of_recipe(recipe_id) if hero != null else 0


## How far the tool's night light reaches: further with a `bright_light`
## tier (the Blaze Stick); 0 without a light.
func get_tool_light_range() -> float:
	return _tool.light_range()


## True while the Ember Stick's personal light is lit.
func is_tool_light_on() -> bool:
	return _tool.is_light_on()


## The night light is on at night while the hero is up, with a
## `night_light` tier, and not inside a torch's light (it doesn't stack).
func _update_tool_light() -> void:
	_tool.update_light()


# --- Progress ------------------------------------------------------------
# Stats from the definition, the level-up stat bumps, then `leveled`.
# The perk manager listens to `leveled` (not ProgressionManager's raw
# level-up), so the picker always opens after the new HP is applied,
# whatever order the autoloads connected in.

## The hero reached `level`, its stat bumps already applied. Also fires
## while a save is restored (`RunSession.is_restoring()`).
signal leveled(level: int)


## The role calls this once in `_ready`: sets max HP and attack damage
## from the stats, fills HP and registers with ProgressionManager.
func _setup_progress() -> void:
	if stats != null:
		max_hp = stats.base_max_health
		attack_damage = stats.base_attack_damage
	current_hp = max_hp
	ProgressionManager.register_character(self, stats)
	if not ProgressionManager.level_up.is_connected(_on_progression_level_up):
		ProgressionManager.level_up.connect(_on_progression_level_up)
	PerkManager.watch(self)


func _on_progression_level_up(character: Node, level: int) -> void:
	if character != self or stats == null:
		return
	attack_damage += stats.attack_damage_per_level
	max_hp += stats.max_health_per_level
	if not _down:  # a downed hero stays at 0 HP
		current_hp = mini(max_hp, current_hp + stats.max_health_per_level)
	health_changed.emit(current_hp, max_hp)
	leveled.emit(level)
	_show_level_up(level, RunSession.is_restoring())


## Role hook: the level-up's feedback, after `leveled` (so the perk
## picker is already open). `quiet` while a save is restored.
func _show_level_up(_level: int, _quiet: bool) -> void:
	pass


# --- Saving --------------------------------------------------------------
# A saving system. The hero's entry in the save file
# is "player" for the player's hero and "sibling" for the companion
# (their names before hero select). The hero writes its own part of it;
# ProgressionManager and PerkManager write its XP and perks there too.

## Saves from before hero select name the signature tool by the role's
## old hero: Leo's stick (the player) and Nela's slingshot (the sibling).
## Saves from before tool tiers hold `signature: true`. Both load as
## tier 1; today's saves hold the tier as `tier`.
const LEGACY_SIGNATURE_KEYS: Dictionary = {"player": "stick", "sibling": "slingshot"}


## The key of this hero's entry in the save file, by role.
func save_key() -> String:
	return "sibling" if _is_companion_role() else "player"


## {save_key(): the hero's own part of its entry}.
func save_state() -> Dictionary:
	return {save_key(): _save_entry()}


## Takes back the hero's own part of its saved entry (missing keys keep
## a fresh hero's values).
func load_state(data: Dictionary) -> void:
	var entry: Variant = data.get(save_key(), {})
	if entry is Dictionary:
		_load_entry(entry)


## A fresh run's hero, set quietly (no `down_changed`): the base stats
## (level-up bumps gone), no signature tool tier, up at full HP, and
## registered with ProgressionManager again at level 1 (it runs after
## ProgressionManager's reset). `health_changed` still updates the bars.
func reset() -> void:
	_tool.clear()
	_visual.show_tool_tier(0)
	_attacks.reset()
	_signature_move.reset()
	if stats != null:
		max_hp = stats.base_max_health
		attack_damage = stats.base_attack_damage
	current_hp = max_hp
	_invulnerable_remaining = 0.0
	_regen_accumulator = 0.0
	if _down:
		_down = false
		_visual.unlock()
		_on_down_changed(false)
	ProgressionManager.register_character(self, stats)
	health_changed.emit(current_hp, max_hp)


## The role adds its own keys (the companion's task).
func _save_entry() -> Dictionary:
	return {"tier": tool_tier}


## The role reads its own keys after calling this.
func _load_entry(entry: Dictionary) -> void:
	var legacy: String = LEGACY_SIGNATURE_KEYS.get(save_key(), "")
	var tier: int = int(entry.get("tier", 1 if bool(entry.get("signature", entry.get(legacy, false))) else 0))
	set_tool_tier(tier, RunSession.is_restoring())


# --- Gathering and shared queries ----------------------------------------
# One gather path for both roles: start on a resource node, cancel, ask
# whether it is running, and hear when it finished. The node's own timer
# runs the gather; the role decides how it looks (`_on_gather_started`).

## The hero finished gathering `node` (the node paid out).
signal gather_finished(node: ResourceNode)

var _gather_node: ResourceNode = null


## Starts gathering `node` now (the hero should be next to it). Any other
## gather is cancelled first. False if the node won't have the hero: it
## is depleted, someone else is on it, or the stash is full; or the hero
## is in the middle of the signature move.
func start_gather(node: ResourceNode) -> bool:
	if node == null or not is_instance_valid(node) or _down or is_using_signature_move():
		return false
	if node == gather_target():
		return true
	cancel_gather()
	if not node.begin_gather(self):
		return false
	_gather_node = node
	if not node.gathered.is_connected(_on_gather_node_gathered):
		node.gathered.connect(_on_gather_node_gathered)
	_on_gather_started(node)
	return true


## Stops the current gather, if any; the node gives nothing for it.
func cancel_gather() -> void:
	var node: ResourceNode = _gather_node
	_gather_node = null
	if node == null or not is_instance_valid(node):
		return
	if node.gathered.is_connected(_on_gather_node_gathered):
		node.gathered.disconnect(_on_gather_node_gathered)
	node.cancel_gather(self)


## True while a gather runs on a node that still exists.
func is_gathering() -> bool:
	return _gather_node != null and is_instance_valid(_gather_node)


## The node being gathered, or null.
func gather_target() -> ResourceNode:
	return _gather_node if is_gathering() else null


func _on_gather_node_gathered(actor: Node, _id: StringName, _amount: int) -> void:
	if actor != self:
		return
	var node: ResourceNode = _gather_node
	if is_instance_valid(node) and node.gathered.is_connected(_on_gather_node_gathered):
		node.gathered.disconnect(_on_gather_node_gathered)
	_gather_node = null
	gather_finished.emit(node)


## Role hook: how starting a gather on `node` looks.
func _on_gather_started(_node: ResourceNode) -> void:
	pass


## The nearest mob within `within` metres (straight-line) of `from` (the
## hero, unless given), or null.
func nearest_mob(within: float, from: Vector3 = global_position) -> Node3D:
	var best: Node3D = null
	var best_d_sq: float = within * within
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Node3D = node as Node3D
		if mob == null or not is_instance_valid(mob):
			continue
		var d_sq: float = mob.global_position.distance_squared_to(from)
		if d_sq < best_d_sq:
			best_d_sq = d_sq
			best = mob
	return best


## Distance to `point` on the ground plane (height ignored).
func _flat_distance(point: Vector3) -> float:
	return Ground.distance(point, global_position)


## How far `node`'s collision reaches out from its centre, for "close
## enough to gather, repair or use". Settled drift (hero-core): a node
## without a cylinder, sphere or box shape counts as 0.4 m, the player's
## old value (the companion used 0.5).
static func _node_radius(node: Node3D) -> float:
	var shape: CollisionShape3D = node.get_node_or_null("Collision") as CollisionShape3D
	if shape != null and shape.shape is CylinderShape3D:
		return (shape.shape as CylinderShape3D).radius
	if shape != null and shape.shape is SphereShape3D:
		return (shape.shape as SphereShape3D).radius
	if shape != null and shape.shape is BoxShape3D:
		var box: Vector3 = (shape.shape as BoxShape3D).size
		return maxf(box.x, box.z) * 0.5
	return 0.4


# --- Look ----------------------------------------------------------------
# What the hero's head turns toward (HeroLook), picked every frame in
# both roles. In `_process`, not the role's physics tick, so it follows a
# hero whose AI is held still.

## Below this ground speed (m/s), with nothing to fight or work on, the
## hero counts as idle for the look.
@export var look_idle_speed: float = 0.2
## Idle at night, the hero looks for mobs to watch this often (s), not
## every frame; between looks it keeps the last list (freed mobs are
## skipped).
@export var look_mob_scan_seconds: float = 0.25


func _process(delta: float) -> void:
	if _visual == null:
		return
	_look.tick(delta, _visual)


## The mob the hero is fighting, or null: its last attack's target while
## the cooldown runs. The player's hero also counts its attack command.
func _fight_target() -> Node3D:
	return _attacks.fight_target()


## What the hero is working on, or null: the site it worked this frame
## (a blueprint or a building it repairs), else the node it gathers.
func _work_target() -> Node3D:
	var site: Node3D = _work.worked_site()
	return site if site != null else gather_target()
