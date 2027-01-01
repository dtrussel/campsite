class_name HeroWork
extends RefCounted

## HeroWork
##
## How a hero works a work site (GLOSSARY), the same in either role (Hero
## composes one and answers for it: `can_work`, `in_work_reach`,
## `work_site`). The role chooses the site and walks the hero into reach
## with its own walker; once `in_reach`, Hero calls `work` each frame and
## the role acts on the report.
## Building a blueprint or an upgrade: the hammer beat in time with the build progress,
## facing the site, and the cheer when it is finished.
## Repairing a damaged building (Repair): the first tap at once, then a
## tap each tap interval while the repair goes on, the player's hero's
## `Repair.TAP_SECONDS`, the companion's from the hero data, with the
## hammer swing, and the wood popup when the wood runs out. A repair goes
## on while the hero works the same building every frame; a frame off it
## (another order, a fight, Down) and the next repair starts afresh.

## Seconds between repair taps for a hero with no definition: the shared
## repair rule's.
const UNDEFINED_REPAIR_TAP_SECONDS: float = Repair.TAP_SECONDS

## The hammering rhythm while a site is worked.
var beat: BuildBeat = BuildBeat.new()

var _hero: Hero = null
## The site worked this frame (set by `work`), or null.
var _worked_site: Node3D = null
## The site worked last frame, or null: a repair of the same building
## goes on, any other starts afresh.
var _last_worked_site: Node3D = null
## Seconds until the next repair tap may land.
var _repair_tap_remaining: float = 0.0


func _init(hero: Hero) -> void:
	_hero = hero


## True while `site` is still something to work: a blueprint or an
## upgrade to finish, or a building that needs repair. Untyped, so a site freed
## since the role chose it (a role's stored target) is just false.
static func can_work(site: Variant) -> bool:
	return _build_site_of(site) != null or _damaged_of(site) != null


## True when the hero stands close enough to work `site`: to build,
## within `build_reach` of its footprint; for a damaged
## building, within `repair_reach` plus its radius.
func in_reach(site: Node3D) -> bool:
	var building: Building = _build_site_of(site)
	if building != null:
		return building.distance_to_footprint(_hero.global_position) <= _hero.build_reach
	var damaged: Node3D = _damaged_of(site)
	return damaged != null \
		and _hero._flat_distance(damaged.global_position) <= _hero.repair_reach + Hero._node_radius(damaged)


## Works `site` for one frame (see `Hero.work_site`). The hero is up.
func work(site: Node3D, delta: float, visual: CharacterVisual) -> Hero.WorkReport:
	var building: Building = _build_site_of(site)
	if building == null:
		return _repair(_damaged_of(site), delta, visual)
	_worked_site = building
	if beat.tick(delta, visual, building):
		visual.face_instantly(building.global_position - _hero.global_position)
	if not building.add_build_progress(delta, _hero):
		return Hero.WorkReport.WORKING
	beat.stop(visual)
	var definition: HeroDefinition = _hero.hero
	visual.play_action(&"cheer", definition.cheer_play_speed if definition != null else Hero.UNDEFINED_PLAY_SPEED)
	return Hero.WorkReport.FINISHED


## The site worked this frame, or null.
func worked_site() -> Node3D:
	return _worked_site if is_instance_valid(_worked_site) else null


## Every physics frame, first: runs the repair tap interval and moves
## last frame's worked site aside.
func tick(delta: float) -> void:
	_repair_tap_remaining = maxf(0.0, _repair_tap_remaining - delta)
	_last_worked_site = _worked_site
	_worked_site = null


## Stops the work at once (going Down), not on the next frame.
func stop(visual: CharacterVisual) -> void:
	_worked_site = null
	beat.stop(visual)


## A frame of repairing `damaged` (null: nothing to repair).
func _repair(damaged: Node3D, delta: float, visual: CharacterVisual) -> Hero.WorkReport:
	if damaged == null:
		return Hero.WorkReport.GONE
	if damaged != _last_worked_site:
		# A new repair: its first tap lands at once.
		_repair_tap_remaining = 0.0
	_worked_site = damaged
	visual.face(damaged.global_position - _hero.global_position, delta)
	if _repair_tap_remaining > 0.0:
		return Hero.WorkReport.WORKING
	_repair_tap_remaining = _hero.hero.repair_tap_seconds(_hero._is_companion_role()) if _hero.hero != null \
		else UNDEFINED_REPAIR_TAP_SECONDS
	if not Repair.tap(damaged, _hero):
		Fx.icon_popup(_hero, Fx.icon("wood"), "", Color.WHITE, true)
		return Hero.WorkReport.OUT_OF_WOOD
	beat.swing(visual)
	return Hero.WorkReport.WORKING if Repair.needs_repair(damaged) else Hero.WorkReport.FINISHED


## `site` as a live building that needs repair, or null.
static func _damaged_of(site: Variant) -> Node3D:
	if not is_instance_valid(site) or not site is Node3D or not Repair.needs_repair(site):
		return null
	return site as Node3D


## `site` as a building to hammer up, or null (freed, or nothing to build).
static func _build_site_of(site: Variant) -> Building:
	if not is_instance_valid(site):
		return null
	var building: Building = site as Building
	if building == null or building.is_queued_for_deletion() or not building.is_build_site():
		return null
	return building
