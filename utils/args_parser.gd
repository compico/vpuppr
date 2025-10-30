extends RefCounted
class_name ArgsParser

var _args: Dictionary = {}

func _init(raw_args: Array) -> void:
	for arg in raw_args:
		if arg.begins_with("--"):
			var clean_arg = arg.substr(2, arg.length())
			var parts = clean_arg.split("=", false, 2)
			var key = parts[0]
			var value = true
			if parts.size() > 1:
				value = _convert(parts[1])
			_args[key] = value

func has_arg(key: String) -> bool:
	return _args.has(key)

func get_arg(key: String, default_value = null):
	return _args.get(key, default_value)

func set_arg(key: String, value) -> void:
	_args[key] = value

func remove_arg(key: String) -> void:
	_args.erase(key)

func get_bool(key: String, default_value: bool = false) -> bool:
	var v = _args.get(key, default_value)
	if typeof(v) == TYPE_BOOL:
		return v
	if typeof(v) == TYPE_STRING:
		return v.to_lower() in ["true", "1", "yes", "on"]
	return bool(v)

func get_int(key: String, default_value: int = 0) -> int:
	return int(_args.get(key, default_value))

func get_float(key: String, default_value: float = 0.0) -> float:
	return float(_args.get(key, default_value))

func keys() -> Array:
	return _args.keys()

func to_dict() -> Dictionary:
	return _args.duplicate(true)

# --- internal ---
func _convert(value: String):
	var lower = value.to_lower()
	if lower in ["true", "false"]:
		return lower == "true"
	elif value.is_valid_int():
		return int(value)
	elif value.is_valid_float():
		return float(value)
	return value
