extends "res://tests/unit/unit_test.gd"

## A write that fails or stops part way keeps the old file.

const PATH: String = "user://unit_safe_file.json"
const NEW_PATH: String = PATH + SafeFile.NEW_SUFFIX


func _init() -> void:
	after_each()


func after_each() -> void:
	for path in [PATH, NEW_PATH]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)


func test_a_write_replaces_the_file() -> void:
	check(not SafeFile.exists(PATH), "nothing there at first")
	check(SafeFile.write(PATH, "a longer old text"), "the first write succeeds")
	check(SafeFile.write(PATH, "new"), "a second write succeeds")
	check_eq(SafeFile.read(PATH), "new", "the file holds only the new text")
	check(not FileAccess.file_exists(NEW_PATH), "nothing is left beside it")


func test_a_failed_write_keeps_the_old_file() -> void:
	SafeFile.write(PATH, "old")
	DirAccess.make_dir_absolute(NEW_PATH)  # so the new file cannot be made
	check(not SafeFile.write(PATH, "new"), "a write that cannot be done says so")
	check_eq(SafeFile.read(PATH), "old", "the old text is kept")


func test_a_write_cut_short_is_ignored() -> void:
	SafeFile.write(PATH, "old")
	_write_text(NEW_PATH, "ne")
	check_eq(SafeFile.read(PATH), "old", "the old text is read, not the half-written one")


func test_a_write_stopped_before_the_swap_is_read() -> void:
	_write_text(NEW_PATH, "new")
	check(SafeFile.exists(PATH), "the complete new file counts as there")
	check_eq(SafeFile.read(PATH), "new", "and is read")


func test_remove_leaves_nothing_to_read() -> void:
	SafeFile.write(PATH, "old")
	_write_text(NEW_PATH, "ne")
	SafeFile.remove(PATH)
	check(not SafeFile.exists(PATH), "both files are gone")


func _write_text(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
