extends "res://tests/automated/smoke_scenario.gd"

## smoke_run.gd
##
## End-to-end headless smoke test for the playtest loop. Plays every
## scenario script in scenarios/, in file-name order, each from a clean
## slate; each one instances the real Main scene and drives it. A new
## feature adds its own scenario script there and touches nothing here.
##
##   godot --headless --path game res://tests/automated/smoke_run.tscn [-- options]
##
## Options (after `--`):
##   --scenario <name>   play only scenarios/<name>.gd
##   --frame-stall <ms>  block for <ms> on every STALL_EVERY_FRAMES-th
##                       frame. The frame after it is long, as a hitch on
##                       a slow runner makes it: timers step before
##                       tweens, so a fixed _wait() racing a tween loses.
##
##   --shard <i>/<n>     play only every n-th script, starting at the i-th
##                       (1/3, 2/3 and 3/3 together play each one once), so
##                       tools/check.sh can play the parts side by side.
##
## Exits 0 on success, 1 on any failed check (or on timeout).

const SCENARIO_DIR: String = "res://tests/automated/scenarios"
const TIMEOUT_SECONDS: float = 300.0
const STALL_EVERY_FRAMES: int = 4

var _stall_ms: int = 0
var _shard: int = 1
var _shards: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var only: String = ""
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--frame-stall":
			_stall_ms = int(args[i + 1])
		elif args[i] == "--scenario":
			only = args[i + 1]
		elif args[i] == "--shard":
			_shard = int(args[i + 1].get_slice("/", 0))
			_shards = int(args[i + 1].get_slice("/", 1))
			if _shards < 1 or _shard < 1 or _shard > _shards:
				_fail("--shard %s is not i/n" % args[i + 1])
				_finish()
				return
	get_tree().create_timer(TIMEOUT_SECONDS, true, false, true).timeout.connect(func() -> void:
		_fail("timed out after %ds" % TIMEOUT_SECONDS)
		_finish()
	)
	# Never touch a real player's autosave.
	SaveManager.set_save_path(TEST_SAVE_PATH)
	Profile.set_path(TEST_PROFILE_PATH)
	# The smoke run plays a debug build, which unlocks every chapter.
	Profile.unlock_all_chapters = false
	var paths: PackedStringArray = _scenario_paths(only)
	if paths.is_empty():
		_fail("no scenario script in %s matches '%s'" % [SCENARIO_DIR, only])
	if _stall_ms > 0:
		print("smoke: stalling %d ms every %d frames" % [_stall_ms, STALL_EVERY_FRAMES])
	for path in paths:
		await _reset()
		print("smoke: === %s" % path.get_file())
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			_fail("%s loads" % path)
			continue
		var scenario: Node = script.new()
		add_child(scenario)
		await scenario.call("run")
	await _reset()
	_finish()


func _process(_delta: float) -> void:
	if _stall_ms > 0 and Engine.get_process_frames() % STALL_EVERY_FRAMES == 0:
		OS.delay_msec(_stall_ms)


## The scenario scripts, sorted by file name; only `only`.gd if
## given, and only this shard's.
func _scenario_paths(only: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for file in DirAccess.get_files_at(SCENARIO_DIR):
		if file.get_extension() == "gd" and (only == "" or file.get_basename() == only):
			paths.append(SCENARIO_DIR.path_join(file))
	paths.sort()
	var mine: PackedStringArray = PackedStringArray()
	for i in paths.size():
		if i % _shards == _shard - 1:
			mine.append(paths[i])
	return mine


## A clean slate for the next scenario script: no camp, nothing left on
## the test root, no save, a fresh profile and story, and the last run
## forgotten (Leo with Nela on a 3-night story run).
func _reset() -> void:
	await _close_main()
	for child in get_children():
		child.queue_free()
	await get_tree().process_frame
	# A won run's storybook is on the root, and would take the keys.
	for book in get_tree().get_nodes_in_group("story_book"):
		book.queue_free()
	SaveManager.delete_save()
	Profile.set_path(TEST_PROFILE_PATH)
	Profile.delete()
	StoryLibrary.forget_progress()
	RunSession.forget_last_run()


func _finish() -> void:
	Engine.time_scale = 1.0
	if _failures == 0:
		print("smoke: PASSED (%d frames, %d s)" % [Engine.get_process_frames(), Time.get_ticks_msec() / 1000])
		get_tree().quit(0)
	else:
		printerr("smoke: FAILED (%d)" % _failures)
		get_tree().quit(1)
