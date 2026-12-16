class_name SaveManager
extends RefCounted

const SAVE_PATH: String = "user://border_milestone_save_v2.json"
const TMP_PATH: String = "user://border_milestone_save_v2.tmp"

func save_state(state: GameState, path: String = SAVE_PATH) -> bool:
	state.last_saved_unix = int(Time.get_unix_time_from_system())
	var payload: String = JSON.stringify(state.to_dict(), "\t")
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(payload)
	f.flush()
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	return dir.rename(tmp.get_file(), path.get_file()) == OK

func load_state(path: String = SAVE_PATH) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var st := GameState.new()
	st.from_dict(parsed)
	return st

func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)

func delete_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# Clock-rollback safe offline bonus: max(0, now - lastSaved), capped at 12h & 240 gold
func compute_and_apply_offline_bonus(state: GameState, config: Dictionary, now_unix: int = -1) -> Dictionary:
	if state.last_saved_unix <= 0:
		return { "hours": 0, "gold": 0, "shards": 0 }
	var current: int = now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var elapsed_sec: int = max(0, current - state.last_saved_unix)
	var hours: int = int(floor(float(elapsed_sec) / 3600.0))
	if hours <= 0:
		return { "hours": 0, "gold": 0, "shards": 0 }

	var max_h: int = int(config["economy"]["offlineMaxHours"])
	var capped_h: int = min(hours, max_h)
	var inner_pop: int = state.get_inner_pop(config)
	var hourly: int = min(int(config["economy"]["offlineHourlyGoldCap"]), 4 + int(floor(float(inner_pop) * 0.08)))
	var bonus_gold: int = capped_h * hourly
	var bonus_shards: int = int(floor(float(capped_h) / 4.0))

	state.gold += bonus_gold
	if bonus_shards > 0:
		state.add_mana_shards(bonus_shards, config)
	state.last_saved_unix = current
	return { "hours": capped_h, "gold": bonus_gold, "shards": bonus_shards }
