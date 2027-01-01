class_name CampBell
extends Building

## CampBell
##
## A hero rings it by hand, once a night: the mobs around it are stunned
## for a moment, but not the Moon-Eater. The player's hero rings it
## (PlayerController: E beside it, or a right-click); the companion does
## not.
##
## Which night it was last rung on is one of the run's stats, not the
## bell's own, so another bell put up the same night is no readier.

const GROUP: StringName = &"camp_bells"
## The run stat with the night it was last rung on.
const RUNG_STAT: StringName = &"bell_rung_night"
const BY_NIGHT_ONLY: String = "By night only"
const ALREADY_RUNG: String = "Already rung tonight"
## The brass once it has been rung.
const _SPENT_TINT: Color = Color(0.42, 0.44, 0.5)
const _SWING_SECONDS: float = 1.8
const _SWING_RADIANS: float = 0.6
const _WAVE_SECONDS: float = 0.6

@export var stun_radius: float = 8.0
@export var stun_seconds: float = 3.0
## How far from its footprint a hero can ring it.
@export var ring_reach: float = 1.3

var _shine: CPUParticles3D = null
var _prompt: Label3D = null
var _swing: Tween = null

@onready var _bell: Node3D = $Visual/Bell


## The bell a hero at `point` can reach, or null.
static func in_reach_of(tree: SceneTree, point: Vector3) -> CampBell:
	for node in tree.get_nodes_in_group(GROUP):
		var bell: CampBell = node as CampBell
		if bell.is_standing() and bell.in_reach(point):
			return bell
	return null


static func is_rung_tonight() -> bool:
	return TimeManager.is_night() and int(GameManager.stats.get(RUNG_STAT, 0)) == TimeManager.day_number


func _on_built() -> void:
	super()
	add_to_group(GROUP)
	_add_shine()
	_add_prompt()
	TimeManager.phase_changed.connect(func(_phase: int) -> void: _refresh_look())
	_refresh_look()
	# Again once the look of a building site has come off it.
	_refresh_look.call_deferred()
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	var player: Hero = Party.player_hero()
	_prompt.visible = player != null and not player.is_down() and in_reach(player.global_position) and reason_off() == ""


func in_reach(point: Vector3) -> bool:
	return distance_to_footprint(point) <= ring_reach


## Why it cannot be rung now, or "" when it can.
func reason_off() -> String:
	if not TimeManager.is_night():
		return BY_NIGHT_ONLY
	return ALREADY_RUNG if is_rung_tonight() else ""


## Rings it. When it cannot be rung now it says why instead, and this is
## false.
func ring() -> bool:
	var reason: String = reason_off()
	if reason != "":
		Fx.float_text(self, reason, UiKit.COLOR_EMBER, hp_label_height)
		return false
	GameManager.set_stat(RUNG_STAT, TimeManager.day_number)
	var stunned: int = 0
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Mob = node as Mob
		if mob == null or Ground.distance(mob.global_position, global_position) > stun_radius:
			continue
		mob.stun(stun_seconds)
		if mob.is_stunned():
			Dazed.put_on(mob)
			stunned += 1
	_show_ringing()
	_refresh_look()
	PlaytestLog.write("bell_rung stunned=%d day=%d" % [stunned, TimeManager.day_number])
	return true


## Whether it shows that it can be rung this night (or the next).
func looks_ready() -> bool:
	return _shine != null and _shine.emitting


func errand() -> Errand:
	var kind: Errand = super()
	return Errand.USE if kind == Errand.NONE and reason_off() == "" else kind


func take_right_click(player: Node3D) -> bool:
	if not super(player):
		player.command_ring(self)
	return true


# --- Look --------------------------------------------------------------------

func card_hint() -> String:
	var reason: String = reason_off()
	var hint: String = super()
	if hint != "":
		return "Right-click it to repair, or E beside it to ring it" if reason == "" and not is_build_site() else hint
	if reason == BY_NIGHT_ONLY:
		return "Ring it by night, once a night"
	if reason != "":
		return reason
	return "Right-click it to ring it (E beside it)"


## Bright and glinting until it is rung, then dull.
func _refresh_look() -> void:
	var ready: bool = not is_rung_tonight()
	_shine.emitting = ready
	_bell.set_meta(Stylize.TINT_META, Color.WHITE if ready else _SPENT_TINT)
	Stylize.apply(_bell)


func _show_ringing() -> void:
	AudioManager.play_sfx(&"camp_bell", global_position)
	Fx.shake(0.12)
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(func(t: float) -> void:
		_bell.rotation.x = sin(t * TAU * 3.0) * _SWING_RADIANS * (1.0 - t), 0.0, 1.0, _SWING_SECONDS)
	var wave: MeshInstance3D = Fx.ground_ring(stun_radius, 0.12, Color(UiKit.COLOR_GOLD_LIGHT, 0.6))
	get_tree().current_scene.add_child(wave)
	wave.global_position = global_position + Vector3(0, 0.08, 0)
	wave.scale = Vector3(0.1, 0.05, 0.1)
	var tween: Tween = wave.create_tween()
	tween.tween_property(wave, "scale", Vector3(1.0, 0.05, 1.0), _WAVE_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(wave.material_override, "albedo_color:a", 0.0, _WAVE_SECONDS)
	tween.tween_callback(wave.queue_free)


func _add_shine() -> void:
	_shine = Fx.star_particles(Color(1.0, 0.88, 0.5), 7, 1.1, 0.42)
	_shine.position = _bell.position + Vector3(0, -0.35, 0)
	_shine.scale_amount_min = 0.12
	_shine.scale_amount_max = 0.26
	add_child(_shine)


func _add_prompt() -> void:
	_prompt = Label3D.new()
	_prompt.text = "E  Ring the bell"
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.no_depth_test = true
	_prompt.font_size = 40
	_prompt.outline_size = 10
	_prompt.modulate = UiKit.COLOR_GOLD_LIGHT
	_prompt.position = Vector3(0, hp_label_height + 0.3, 0)
	_prompt.visible = false
	add_child(_prompt)
