class_name SafeFile
extends RefCounted

## SafeFile
##
## Text files a player must not lose (the run save, the profile). A
## write goes to a file beside the real one, which it replaces only once
## it is complete, so a crash or a full disk mid-write leaves the old
## contents. On Windows, Godot removes the old file just before the
## swap; if the game stops there, the complete new file is still beside
## it, and `read` takes that one.

const NEW_SUFFIX: String = ".new"


## Whether there is a file to read at `path`.
static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + NEW_SUFFIX)


## The text at `path`, or "" when there is none or it cannot be read.
static func read(path: String) -> String:
	var from: String = path if FileAccess.file_exists(path) else path + NEW_SUFFIX
	var file: FileAccess = FileAccess.open(from, FileAccess.READ) if FileAccess.file_exists(from) else null
	return file.get_as_text() if file != null else ""


## Replaces the file at `path` with `text`. False, with a warning, when
## it cannot be written; the old file is then kept.
static func write(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path + NEW_SUFFIX, FileAccess.WRITE)
	var error: Error = FileAccess.get_open_error()
	if file != null:
		file.store_string(text)
		file.close()
		# Godot 4.3 reports no error for a short write (a full disk), so
		# the size on disk is what tells.
		error = OK if _size(path + NEW_SUFFIX) == text.to_utf8_buffer().size() else ERR_FILE_CANT_WRITE
	if error == OK:
		error = DirAccess.rename_absolute(path + NEW_SUFFIX, path)
	if error != OK:
		push_warning("SafeFile: cannot write %s (%s)" % [path, error_string(error)])
	return error == OK


## Removes the file at `path`, and any unfinished write beside it.
static func remove(path: String) -> void:
	for each in [path, path + NEW_SUFFIX]:
		if FileAccess.file_exists(each):
			DirAccess.remove_absolute(each)


static func _size(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
