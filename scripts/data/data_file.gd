class_name DataFile
extends RefCounted


static func json(path: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_error("DataFile: cannot read " + path)
		return null
	return Lang.localize(parsed)
