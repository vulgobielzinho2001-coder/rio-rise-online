extends Node
class_name BattleRoyaleProgression

## Progressao local de Battle Royale. A validacao de resultados e a persistencia
## definitivas deverao ser feitas pelo servidor quando o multiplayer existir.

signal profile_changed(player_id: String, profile: Dictionary)
signal match_recorded(player_id: String, points_gained: int, new_total: int, rank_name: String)

const RANKS: Array[Dictionary] = [
	{"name": "Bronze", "minimum": 0},
	{"name": "Prata", "minimum": 300},
	{"name": "Ouro", "minimum": 800},
	{"name": "Platina", "minimum": 1500},
	{"name": "Diamante", "minimum": 2400},
	{"name": "Mestre", "minimum": 3500},
	{"name": "Lenda", "minimum": 4800}
]

const PLACEMENT_POINTS: Dictionary = {
	1: 35, 2: 28, 3: 24, 4: 20, 5: 17,
	6: 14, 7: 12, 8: 10, 9: 8, 10: 6
}

const POINTS_PER_ELIMINATION: int = 2
const SURVIVAL_BONUS_INTERVAL_SECONDS: int = 300
const MAX_SURVIVAL_BONUS: int = 10
const SAVE_PATH := "user://vayron_battle_royale_profiles.cfg"

var profiles: Dictionary = {}


func _ready() -> void:
	_load_profiles()


func _load_profiles() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var saved_profiles: Variant = config.get_value("profiles", "data", {})
	if saved_profiles is Dictionary:
		profiles = saved_profiles.duplicate(true)


func _save_profiles() -> void:
	var config := ConfigFile.new()
	config.set_value("profiles", "data", profiles)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Nao foi possivel salvar a progressao Battle Royale: %s" % error_string(error))


func register_player(player_id: String) -> void:
	if player_id.is_empty() or profiles.has(player_id):
		return
	profiles[player_id] = {
		"season_id": "season_1",
		"rank_points": 0,
		"rank_name": "Bronze",
		"matches": 0,
		"wins": 0,
		"top_ten": 0,
		"eliminations": 0
	}
	_save_profiles()
	_emit_profile(player_id)


func get_profile(player_id: String) -> Dictionary:
	register_player(player_id)
	return profiles[player_id].duplicate(true)


func get_rank_for_points(points: int) -> String:
	var selected_rank := "Bronze"
	for rank_data in RANKS:
		if points >= int(rank_data["minimum"]):
			selected_rank = str(rank_data["name"])
		else:
			break
	return selected_rank


func get_points_to_next_rank(points: int) -> int:
	for rank_data in RANKS:
		var threshold := int(rank_data["minimum"])
		if points < threshold:
			return threshold - points
	return 0


func record_match_result(
	player_id: String,
	placement: int,
	eliminations: int,
	survived_seconds: int,
	season_id: String = "season_1"
) -> int:
	if player_id.is_empty() or placement < 1 or eliminations < 0 or survived_seconds < 0:
		return 0
	register_player(player_id)
	var profile: Dictionary = profiles[player_id]
	if str(profile.get("season_id", "")) != season_id:
		profile = _new_season_profile(season_id)
	var placement_points := int(PLACEMENT_POINTS.get(placement, 0))
	var elimination_points := eliminations * POINTS_PER_ELIMINATION
	var survival_bonus := mini(
		MAX_SURVIVAL_BONUS,
		floori(float(survived_seconds) / float(SURVIVAL_BONUS_INTERVAL_SECONDS))
	)
	var points_gained := maxi(-10, placement_points + elimination_points + survival_bonus - 5)
	profile["season_id"] = season_id
	profile["rank_points"] = maxi(0, int(profile.get("rank_points", 0)) + points_gained)
	profile["rank_name"] = get_rank_for_points(int(profile["rank_points"]))
	profile["matches"] = int(profile.get("matches", 0)) + 1
	profile["eliminations"] = int(profile.get("eliminations", 0)) + eliminations
	if placement == 1:
		profile["wins"] = int(profile.get("wins", 0)) + 1
	if placement <= 10:
		profile["top_ten"] = int(profile.get("top_ten", 0)) + 1
	profiles[player_id] = profile
	_save_profiles()
	_emit_profile(player_id)
	match_recorded.emit(
		player_id,
		points_gained,
		int(profile["rank_points"]),
		str(profile["rank_name"])
	)
	return points_gained


func _new_season_profile(season_id: String) -> Dictionary:
	return {
		"season_id": season_id,
		"rank_points": 0,
		"rank_name": "Bronze",
		"matches": 0,
		"wins": 0,
		"top_ten": 0,
		"eliminations": 0
	}


func _emit_profile(player_id: String) -> void:
	if profiles.has(player_id):
		profile_changed.emit(player_id, profiles[player_id].duplicate(true))
