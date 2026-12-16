class_name DataLoader
extends RefCounted

var config: Dictionary = {}
var decrees: Array = []
var decrees_by_id: Dictionary = {}
var expeditions: Dictionary = {}
var expeditions_by_id: Dictionary = {}
var supplies_by_id: Dictionary = {}
var sieges: Dictionary = {}
var events: Dictionary = {}

func load_all(base_path: String = "res://data/") -> bool:
	config = _read_json(base_path + "config.json")
	var dec_raw: Dictionary = _read_json(base_path + "decrees.json")
	decrees = dec_raw.get("decrees", [])
	decrees_by_id.clear()
	for d in decrees:
		decrees_by_id[d["id"]] = d

	expeditions = _read_json(base_path + "expeditions.json")
	expeditions_by_id.clear()
	for t in expeditions.get("targets", []):
		expeditions_by_id[t["id"]] = t
	supplies_by_id.clear()
	for s in expeditions.get("supplies", []):
		supplies_by_id[s["id"]] = s

	var siege_raw: Dictionary = _read_json(base_path + "sieges.json")
	sieges = siege_raw.get("sieges", {})

	var evt_raw: Dictionary = _read_json(base_path + "events.json")
	events = evt_raw.get("events", {})
	return not config.is_empty() and not decrees.is_empty()

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataLoader: Missing file " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("DataLoader: Cannot open " + path)
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DataLoader: Invalid JSON dictionary in " + path)
		return {}
	return parsed
