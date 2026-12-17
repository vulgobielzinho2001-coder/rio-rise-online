extends Node
class_name SurvivalRPManager

## Fundação local dos sistemas de sobrevivência RP.
## A integração com contas, salvamento e multiplayer exige autoridade do servidor;
## este nó mantém as regras isoladas para não alterar o personagem de teste.

signal inventory_changed(player_id: String, inventory: Dictionary)
signal shelter_changed(player_id: String, shelter: Dictionary)
signal construction_progress(player_id: String, progress: float, required_hours: float)
signal backpack_dropped(owner_id: String, bag_id: int, expires_at_msec: int)
signal backpack_recovered(owner_id: String, bag_id: int)

const BACKPACK_RECOVERY_WINDOW_MSEC: int = 30 * 60 * 1000
const SOLO_CONSTRUCTION_HOURS: float = 48.0
const TEAM_CONSTRUCTION_HOURS: float = 24.0
const REQUIRED_CONSTRUCTION_WORK_HOURS: float = 48.0

const STARTER_RESOURCES: Dictionary = {
	"wood": 0,
	"stone": 0,
	"metal": 0,
	"cloth": 0
}

const BUILD_RECIPES: Dictionary = {
	"wood": {"wood": 120, "stone": 20},
	"stone": {"wood": 60, "stone": 160},
	"metal": {"stone": 80, "metal": 140}
}

const STRUCTURE_DURABILITY: Dictionary = {
	"wood": 100,
	"stone": 260,
	"metal": 520
}

var player_inventories: Dictionary = {}
var player_shelters: Dictionary = {}
var constructions: Dictionary = {}
var dropped_backpacks: Dictionary = {}
var _next_bag_id: int = 1


func register_player(player_id: String) -> void:
	if player_id.is_empty():
		return
	if not player_inventories.has(player_id):
		var inventory: Dictionary = STARTER_RESOURCES.duplicate(true)
		inventory["tent_kit"] = 1
		inventory["explosive_charge"] = 0
		player_inventories[player_id] = inventory
	if not player_shelters.has(player_id):
		player_shelters[player_id] = {"type": "none", "placed": false}
	_emit_inventory(player_id)


func get_inventory(player_id: String) -> Dictionary:
	register_player(player_id)
	return player_inventories[player_id].duplicate(true)


func add_resource(player_id: String, resource_name: String, amount: int) -> bool:
	if amount <= 0 or not STARTER_RESOURCES.has(resource_name):
		return false
	register_player(player_id)
	var inventory: Dictionary = player_inventories[player_id]
	inventory[resource_name] = int(inventory.get(resource_name, 0)) + amount
	_emit_inventory(player_id)
	return true


func place_starter_tent(player_id: String) -> bool:
	register_player(player_id)
	var inventory: Dictionary = player_inventories[player_id]
	var shelter: Dictionary = player_shelters[player_id]
	if bool(shelter.get("placed", false)) or int(inventory.get("tent_kit", 0)) < 1:
		return false
	inventory["tent_kit"] = int(inventory["tent_kit"]) - 1
	shelter["type"] = "white_tent"
	shelter["placed"] = true
	player_shelters[player_id] = shelter
	_emit_inventory(player_id)
	shelter_changed.emit(player_id, shelter.duplicate(true))
	return true


func start_base_construction(player_id: String, material_tier: String) -> bool:
	register_player(player_id)
	if not BUILD_RECIPES.has(material_tier) or constructions.has(player_id):
		return false
	var current_shelter: Dictionary = player_shelters[player_id]
	var current_type: String = str(current_shelter.get("type", "none"))
	var required_shelter: String = {"wood": "white_tent", "stone": "wood_base", "metal": "stone_base"}.get(material_tier, "")
	if current_type != required_shelter:
		return false
	var inventory: Dictionary = player_inventories[player_id]
	var recipe: Dictionary = BUILD_RECIPES[material_tier]
	for resource_name in recipe:
		if int(inventory.get(resource_name, 0)) < int(recipe[resource_name]):
			return false
	for resource_name in recipe:
		inventory[resource_name] = int(inventory[resource_name]) - int(recipe[resource_name])
	constructions[player_id] = {
		"tier": material_tier,
		"work_hours": 0.0,
		"workers": [],
		"completed": false
	}
	_emit_inventory(player_id)
	construction_progress.emit(player_id, 0.0, SOLO_CONSTRUCTION_HOURS)
	return true


func contribute_construction_work(owner_id: String, worker_id: String, game_hours: float) -> bool:
	if game_hours <= 0.0 or not constructions.has(owner_id) or worker_id.is_empty():
		return false
	var project: Dictionary = constructions[owner_id]
	if bool(project.get("completed", false)):
		return false
	var workers: Array = project.get("workers", [])
	if not workers.has(worker_id):
		workers.append(worker_id)
	project["workers"] = workers
	# Cada pessoa contribui com horas de trabalho; duas pessoas ativas
	# conseguem concluir em 24 horas de jogo, uma pessoa em 48.
	project["work_hours"] = minf(
		REQUIRED_CONSTRUCTION_WORK_HOURS,
		float(project.get("work_hours", 0.0)) + game_hours
	)
	var estimated_hours: float = TEAM_CONSTRUCTION_HOURS if workers.size() >= 2 else SOLO_CONSTRUCTION_HOURS
	var normalized_progress: float = minf(1.0, float(project["work_hours"]) / REQUIRED_CONSTRUCTION_WORK_HOURS)
	if normalized_progress >= 1.0:
		project["completed"] = true
		var shelter: Dictionary = player_shelters[owner_id]
		shelter["type"] = str(project["tier"]) + "_base"
		shelter["placed"] = true
		player_shelters[owner_id] = shelter
		shelter_changed.emit(owner_id, shelter.duplicate(true))
	constructions[owner_id] = project
	construction_progress.emit(owner_id, normalized_progress, estimated_hours)
	return true


func get_structure_durability(material_tier: String) -> int:
	return int(STRUCTURE_DURABILITY.get(material_tier, 0))


func can_use_raid_charge(player_id: String) -> bool:
	register_player(player_id)
	return int(player_inventories[player_id].get("explosive_charge", 0)) > 0


func drop_backpack_on_defeat(player_id: String) -> int:
	register_player(player_id)
	var inventory: Dictionary = player_inventories[player_id]
	var dropped_items: Dictionary = inventory.duplicate(true)
	dropped_items["tent_kit"] = int(dropped_items.get("tent_kit", 0))
	var has_items: bool = false
	for item_name in dropped_items:
		if int(dropped_items[item_name]) > 0:
			has_items = true
			break
	if not has_items:
		return -1
	var bag_id: int = _next_bag_id
	_next_bag_id += 1
	var expires_at: int = Time.get_ticks_msec() + BACKPACK_RECOVERY_WINDOW_MSEC
	dropped_backpacks[bag_id] = {
		"owner_id": player_id,
		"items": dropped_items,
		"expires_at_msec": expires_at
	}
	for item_name in inventory:
		inventory[item_name] = 0
	_emit_inventory(player_id)
	backpack_dropped.emit(player_id, bag_id, expires_at)
	return bag_id


func recover_backpack(player_id: String, bag_id: int) -> bool:
	if not dropped_backpacks.has(bag_id):
		return false
	var bag: Dictionary = dropped_backpacks[bag_id]
	if str(bag.get("owner_id", "")) != player_id:
		return false
	if Time.get_ticks_msec() > int(bag.get("expires_at_msec", 0)):
		dropped_backpacks.erase(bag_id)
		return false
	register_player(player_id)
	var inventory: Dictionary = player_inventories[player_id]
	var items: Dictionary = bag.get("items", {})
	for item_name in items:
		inventory[item_name] = int(inventory.get(item_name, 0)) + int(items[item_name])
	dropped_backpacks.erase(bag_id)
	_emit_inventory(player_id)
	backpack_recovered.emit(player_id, bag_id)
	return true


func cleanup_expired_backpacks() -> void:
	var now: int = Time.get_ticks_msec()
	for bag_id in dropped_backpacks.keys():
		var bag: Dictionary = dropped_backpacks[bag_id]
		if now > int(bag.get("expires_at_msec", 0)):
			dropped_backpacks.erase(bag_id)


func _emit_inventory(player_id: String) -> void:
	if player_inventories.has(player_id):
		inventory_changed.emit(player_id, player_inventories[player_id].duplicate(true))
