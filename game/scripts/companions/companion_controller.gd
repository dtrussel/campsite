class_name Companion
extends Hero

## Companion
##
## Task-driven AI used by family / pet companions. Always present in
## the world; the player assigns tasks via hotkeys (see HUD hint).
## Mobs can hurt companions (health lives in Hero). When the player's hero
## is down, the companion leaves its task to help them up (Rescue), then
## goes back to it.
##
## The companion is a hero too (Nela, or Leo when the
## player plays Nela). Body, stats, speed, reach and fighting style come
## from the party's HeroDefinition; `definition` keeps the task tuning.
##
## Every task walks along the navigation mesh
## (NavSteer) instead of a straight line, and a watchdog re-paths,
## sidesteps or finally hops her free when she is pressed against a prop.

signal task_changed(new_task: int)

enum Task { IDLE, FOLLOW_PLAYER, GUARD_BASE, GATHER_NEAREST, REPAIR }

@export var definition: CompanionDefinition
@export var follow_distance: float = 2.5
## On Guard: how close to the campfire the companion waits, and how close
## to it a mob must come for them to go for it (m).
@export var guard_radius: float = 3.5
@export var detection_radius: float = 6.0
## The companion uses their signature move once it would hit this many mobs.
@export var signature_move_mobs: int = 2
## On Guard the companion runs out to that many mobs standing together,
## if they are within this distance (m) of the campfire and no mob is at it
## (within guard_radius).
@export var signature_move_sortie: float = 10.0

var current_task: int = Task.IDLE

@onready var _task_label: Label3D = $TaskLabel

var _player: Node3D = null
var _base_core: Node3D = null
## The building the Repair task chose to repair and was still repairing
## last frame: it carries on without a wood check until Hero reports
## anything but WORKING. Cleared whenever the repair breaks off (a
## blueprint, a new task, Down, a fresh run).
var _chosen_repair: Node3D = null
var move_speed: float = 4.8

const BANDAGE_HEAL: int = 25
## Re-path when the walk goal moves this far.
const NAV_RETARGET_DISTANCE: float = 0.5
## Moving slower than this share of move_speed counts as stuck.
const STUCK_PROGRESS_RATIO: float = 0.25
const STUCK_REPATH_SECONDS: float = 1.0
const STUCK_SNAP_SECONDS: float = 3.0
## Getting no closer to a downed hero for this long, the companion climbs
## over whatever is between them.
const RESCUE_STALL_SECONDS: float = 2.5
## This much nearer (m) counts as getting closer to them.
const RESCUE_PROGRESS: float = 0.25
## A climb goes at least this far (a fence, with room on both sides).
const CLIMB_DISTANCE: float = 1.5
## How much further on (m) each next landing spot is that a climb tries.
const CLIMB_STEP: float = 0.5
## With no open ground on the way, a climb ends this far (m) from its goal.
const CLIMB_GOAL_GAP: float = 0.6
## How often the companion looks for mobs to use the signature move on (s).
const BUNCH_SCAN_SECONDS: float = 0.1

var _agent: NavigationAgent3D = null
var _nav_goal: Vector3 = Vector3.INF
var _stuck_seconds: float = 0.0
var _detour_point: Vector3 = Vector3.ZERO
var _detour_remaining: float = 0.0
## On the way to a downed hero: the closest it has been to them (m), and
## how long it has got no closer (s). Fenced off from them, it climbs over.
var _rescue_closest: float = INF
var _rescue_stalled: float = 0.0
var _bunch_scan_in: float = 0.0
## The bunch to run out to on Guard, as last looked for: one of its mobs
## (perhaps freed since), or null.
var _sortie: Mob = null
## How often the watchdog had to hop the companion free (for tests).
var unstuck_count: int = 0


func _init() -> void:
	# The companion's health tuning (Hero holds the fields).
	max_hp = 40
	regen_per_second = 1.0
	hurt_invulnerability_seconds = 0.5
	# The companion's attack defaults (the definitions overwrite them).
	attack_damage = 0
	attack_cooldown_seconds = 0.6


func _enter_tree() -> void:
	# Before the Visual child's _ready builds the model.
	# An empty `hero` takes RunSession.config.companion().
	if hero == null:
		hero = RunSession.config.companion()
	if hero == null or is_in_group(HeroRoster.group_for(hero.id)):
		return
	add_to_group(HeroRoster.group_for(hero.id))
	stats = hero.stats
	HeroBody.apply(self, hero)


func _ready() -> void:
	add_to_group("companions")
	_agent = NavSteer.make_agent(self)
	_refresh_world_refs()
	_update_task_label()
	attack_damage = definition.attack_damage if definition != null else 0
	if definition != null:
		move_speed = definition.move_speed
		attack_range = definition.attack_range
		attack_cooldown_seconds = definition.attack_cooldown_seconds
	if hero != null:
		move_speed = hero.companion_move_speed
	_read_attack_tuning()
	_setup_progress()
	_attach_health_bar(2.2, 1.1)


# --- Health (the role's part; see Hero) ------------------------------

func _show_hurt(amount: int) -> void:
	Fx.flash(self)
	Fx.damage_number(self, amount, Color(1, 0.6, 0.4), current_hp == 0)
	AudioManager.play_sfx(hero.hurt_sfx if hero != null else &"sibling_hurt", global_position)


func _on_down_changed(down: bool) -> void:
	if down:
		cancel_gather()
		_chosen_repair = null
		PlaytestLog.write("companion_knocked_out day=%d" % TimeManager.day_number)
	_update_task_label()


## The task the companion is on now (a Task).
func get_task() -> int:
	return current_task


func set_task(task: int) -> void:
	if task == current_task:
		return
	cancel_gather()
	_chosen_repair = null
	current_task = task
	task_changed.emit(current_task)
	_update_task_label()


func _save_entry() -> Dictionary:
	var entry: Dictionary = super()
	entry["task"] = current_task
	return entry


func _load_entry(entry: Dictionary) -> void:
	super(entry)
	set_task(int(entry.get("task", Task.IDLE)))


## A fresh run's companion also starts idle.
func reset() -> void:
	super()
	_chosen_repair = null
	set_task(Task.IDLE)


## Whether a bandage would help: hurt, or down.
func needs_bandage() -> bool:
	return is_down() or current_hp < max_hp


## A bandage: +25 HP, or gets a downed companion up (with 25 HP).
## False when they do not need one.
func apply_bandage() -> bool:
	if not needs_bandage():
		return false
	if is_down():
		revive(BANDAGE_HEAL)
	else:
		heal(BANDAGE_HEAL)
	Fx.float_text(self, "+%d HP" % BANDAGE_HEAL, Color(0.5, 1, 0.5))
	Fx.burst(&"heal", global_position)
	AudioManager.play_sfx(&"bandage", global_position)
	return true


## The companion's step in Hero's shared frame: its task, walked with
## its own walker.
func _role_step(delta: float) -> void:
	if definition == null:
		return
	if _player == null or _base_core == null:
		_refresh_world_refs()
	_bunch_scan_in -= delta
	if _bunch_scan_in <= 0.0:
		_bunch_scan_in = BUNCH_SCAN_SECONDS
		_look_for_bunch()

	var fallen: Hero = Rescue.target_of(self)
	if fallen != null:
		_tick_rescue(fallen, delta)
		return
	_rescue_closest = INF
	match current_task:
		Task.IDLE:
			_tick_idle()
		Task.FOLLOW_PLAYER:
			_tick_follow_player()
		Task.GUARD_BASE:
			_tick_guard_base()
		Task.GATHER_NEAREST:
			_tick_gather_nearest()
		Task.REPAIR:
			_tick_repair(delta)


## Uses the companion's own signature move where it hits the most mobs,
## when that is enough of them: on any task, and while going to the
## player's hero and helping them up (it does not stop the rescue). When
## no aim is good enough, picks the bunch to run out to on Guard: none
## while a mob is at the campfire.
func _look_for_bunch() -> void:
	_sortie = null
	if not can_use_signature_move():
		return
	var aim: Mob = _signature_move.best_aim(signature_move_mobs)
	if aim != null:
		use_signature_move(aim.global_position)
	elif _base_core != null and nearest_mob(guard_radius, _base_core.global_position) == null:
		_sortie = _signature_move.bunch_near(_base_core.global_position, signature_move_sortie, signature_move_mobs)


## The player's hero is down: drop everything, run over and help them up.
## The task itself is kept, and goes on once they are up.
func _tick_rescue(fallen: Hero, delta: float) -> void:
	cancel_gather()
	_chosen_repair = null
	if Rescue.helping(self) != null:
		_stop()
		_help_up(fallen, delta)
		return
	_walk_to(fallen.global_position)
	var away: float = _flat_distance(fallen.global_position)
	if away < _rescue_closest - RESCUE_PROGRESS:
		_rescue_closest = away
		_rescue_stalled = 0.0
		return
	_rescue_stalled += delta
	if _rescue_stalled >= RESCUE_STALL_SECONDS:
		_climb_toward(fallen.global_position)
		_rescue_closest = INF
		_rescue_stalled = 0.0


## Hops over what is in the way (a closed ring of fences has no path
## through it): to the first open ground at least CLIMB_DISTANCE nearer
## to `goal`, or right beside it.
func _climb_toward(goal: Vector3) -> void:
	var from: Vector3 = global_position
	var away: float = _flat_distance(goal)
	var landing: Vector3 = Vector3(goal.x, from.y, goal.z) - _flat_direction(goal) * CLIMB_GOAL_GAP
	var step: float = CLIMB_DISTANCE
	while step < away:
		var spot: Vector3 = NavSteer.closest_point(_agent, from + _flat_direction(goal) * step)
		if Ground.distance(goal, spot) <= away - CLIMB_DISTANCE:
			landing = spot
			break
		step += CLIMB_STEP
	global_position = landing
	Fx.burst(&"step_dust", global_position)
	_nav_goal = Vector3.INF
	unstuck_count += 1


func _tick_idle() -> void:
	_stop()


func _tick_follow_player() -> void:
	if _player == null or _flat_distance(_player.global_position) <= follow_distance:
		_stop()
		return
	_walk_to(_player.global_position)


func _tick_guard_base() -> void:
	if _base_core == null:
		_stop()
		return
	if is_using_signature_move():
		_stop()
		return
	# First priority: a bunch of mobs near the camp, for the signature move
	# (_look_for_bunch uses it once they are in its area).
	if is_instance_valid(_sortie):
		_walk_to(_sortie.global_position)
		return
	# Second: kill nearby mobs.
	var mob: Node3D = nearest_mob(get_attack_range())
	if mob != null:
		_stop()
		if is_attack_ready():
			attack(mob)
		return
	# Third: go for the mob nearest the campfire. The leash is measured
	# from the fire to the mob, so they can walk round a fence to it.
	var threat: Node3D = nearest_mob(detection_radius, _base_core.global_position)
	if threat != null:
		_walk_to(threat.global_position)
	elif _flat_distance(_base_core.global_position) > guard_radius:
		_walk_to(_base_core.global_position)
	else:
		_stop()


func _tick_gather_nearest() -> void:
	# If we're currently gathering a node, wait for it; gather.gd's
	# Timer drives completion. The node calls ResourceManager.add()
	# itself and emits "gathered" — we just need to wait, then look
	# for the next nearest.
	if is_gathering():
		# Stand still while gathering.
		_stop()
		return

	var target: ResourceNode = _find_nearest_resource_node()
	if target == null:
		_stop()
		return
	# Begin gathering when adjacent.
	if _flat_distance(target.global_position) < 1.8:
		_stop()
		start_gather(target)
		return
	_walk_to(target.global_position)


## Builds waiting blueprints and upgrades first, then fixes the most
## damaged structure (the campfire first when it is low), fighting any
## imp that comes within reach. With nothing to do, or no wood left,
## the companion guards the camp instead. Hero works the site once the
## walker has the companion in reach.
func _tick_repair(delta: float) -> void:
	var mob: Node3D = nearest_mob(get_attack_range())
	var site: Building = BuildManager.next_build_site() if mob == null else null
	if site != null:
		_chosen_repair = null
		if not in_work_reach(site):
			_walk_to(site.global_position)
			return
		_stop()
		work_site(site, delta)
		return
	var target: Node3D = Repair.most_damaged(get_tree())
	# Wood is checked when choosing a building, not mid-repair: a repair
	# that runs out of wood ends with Hero's wood popup.
	var is_new_choice: bool = target != _chosen_repair
	_chosen_repair = null
	if mob != null or target == null or (is_new_choice and not ResourceManager.has(Repair.WOOD_ID, Repair.WOOD_PER_TAP)):
		_tick_guard_base()
		return
	if not in_work_reach(target):
		_walk_to(target.global_position)
		return
	_stop()
	# Out of wood, the wood check above sends the companion to guard from
	# the next frame.
	if work_site(target, delta) == WorkReport.WORKING:
		_chosen_repair = target


# --- Walking (nav paths and a stuck watchdog) -------------------------

## Walks along the nav path toward `goal`. If the companion barely moves
## for STUCK_REPATH_SECONDS it re-paths and sidesteps; after
## STUCK_SNAP_SECONDS it hops to open ground a little toward the goal.
func _walk_to(goal: Vector3) -> void:
	var delta: float = get_physics_process_delta_time()
	goal.y = global_position.y
	if goal.distance_to(_nav_goal) > NAV_RETARGET_DISTANCE or _agent.is_navigation_finished():
		_nav_goal = goal
		_agent.target_position = goal
	if _detour_remaining > 0.0:
		_detour_remaining -= delta
		if _flat_distance(_detour_point) < 0.3:
			_detour_remaining = 0.0
		velocity = _flat_direction(_detour_point) * move_speed
	else:
		velocity = NavSteer.velocity(_agent, self, goal, move_speed)
	var before: Vector3 = global_position
	move_and_slide()
	_check_stuck(goal, before, delta)


func _stop() -> void:
	velocity = Vector3.ZERO
	move_and_slide()
	_stuck_seconds = 0.0
	_detour_remaining = 0.0


func _check_stuck(goal: Vector3, before: Vector3, delta: float) -> void:
	var wanted: float = move_speed * delta
	var moved: float = Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if wanted <= 0.0 or moved >= wanted * STUCK_PROGRESS_RATIO:
		_stuck_seconds = maxf(0.0, _stuck_seconds - delta * 2.0)
		return
	_stuck_seconds += delta
	if _stuck_seconds >= STUCK_SNAP_SECONDS:
		var ahead: Vector3 = global_position + _flat_direction(goal) * 1.2
		global_position = NavSteer.closest_point(_agent, ahead)
		Fx.burst(&"step_dust", global_position)
		_stuck_seconds = 0.0
		_detour_remaining = 0.0
		_agent.target_position = goal
		unstuck_count += 1
	elif _stuck_seconds >= STUCK_REPATH_SECONDS and _detour_remaining <= 0.0:
		# Re-path, and sidestep off whatever we are pressed against.
		_agent.target_position = goal
		var side: Vector3 = _flat_direction(goal).cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		_detour_point = NavSteer.closest_point(_agent, global_position + side * 1.2)
		_detour_remaining = 0.8


func _flat_direction(point: Vector3) -> Vector3:
	var to: Vector3 = point - global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.001 else Vector3.FORWARD


# --- Attack (the role's part; see Hero) ------------------------------


func _show_attack(target: Node3D) -> void:
	_visual.face_instantly(target.global_position - global_position)
	_visual.play_action(&"attack", _attack_anim_speed())


## The companion's quick hit: it lands at the contact frame, with a sparkle.
func _swing(target: Node3D) -> void:
	_land_swing(target, &"sparkle")


# --- Progress (the role's part; see Hero) ----------------------------

func _show_level_up(level: int, quiet: bool) -> void:
	_hp_bar.set_level(level)
	if not quiet:
		Fx.float_text(self, "LEVEL UP!", Color(1.0, 0.85, 0.4), Fx.UNDER_BANNER)


func _find_nearest_resource_node() -> ResourceNode:
	# Resource nodes are on collision_layer 3 (1+2). Walk the scene
	# tree once; this is a prototype with few nodes, so no spatial
	# index needed.
	var best: ResourceNode = null
	var best_d_sq: float = INF
	var stack: Array = [get_tree().current_scene]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node == null:
			continue
		if node is ResourceNode and _can_gather(node as ResourceNode):
			var resource_node: ResourceNode = node as ResourceNode
			var d_sq: float = resource_node.global_position.distance_squared_to(global_position)
			if d_sq < best_d_sq:
				best_d_sq = d_sq
				best = resource_node
		for child in node.get_children():
			stack.append(child)
	return best


## A node worth walking to: gatherable, with room in the stash, and not
## being gathered by the other hero (she would stand there waiting).
func _can_gather(node: ResourceNode) -> bool:
	return node.is_gatherable and not node.is_stash_full() and not node.is_taken_by_other(self)


func _refresh_world_refs() -> void:
	if _player == null:
		var players: Array = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Node3D
	if _base_core == null:
		var bases: Array = get_tree().get_nodes_in_group("base_core")
		if not bases.is_empty():
			_base_core = bases[0] as Node3D


func _update_task_label() -> void:
	if _task_label != null:
		# The HUD task buttons show the task; the label only shows sleep.
		_task_label.text = "Zzz" if is_down() else ""
