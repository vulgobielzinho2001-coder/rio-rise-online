extends Node
class_name BattleRoyaleSession

## Controla o fluxo local de sessao. Matchmaking online so pode ser habilitado
## quando existir um servidor autoritativo conectado e validado.

signal state_changed(previous_state: int, new_state: int)
signal status_changed(message: String)
signal mode_changed(mode: String)
signal inventory_changed(inventory: Dictionary)

const LOOT_INVENTORY_KEYS := {"ARMAS": "weapons", "MUNICAO": "ammo", "MANTIMENTOS": "supplies", "KIT MEDICO": "medkits", "FUZIL": "weapons", "SNIPER": "weapons", "ESPINGARDA": "weapons", "PISTOLA": "weapons", "RPG": "weapons", "GRANADA FUMACA": "throwables", "LANCA-FOGUETES": "heavy_weapons", "LANCA-MORTEIRO": "heavy_weapons"}
var inventory: Dictionary = {"weapons": 0, "heavy_weapons": 0, "throwables": 0, "ammo": 0, "supplies": 0, "medkits": 0}

enum State { LOBBY, PARTY, QUEUING, MATCH, RESULTS }

const MODE_SIZES := {"Solo": 1, "Dupla": 2, "Esquadrão": 4}

var state: State = State.LOBBY
var selected_mode := "Solo"
var session_status := "No lobby"
var online_backend_ready := false
var local_training_active := false
var party_members: Array[Dictionary] = []

func _ready() -> void:
	party_members = [{"id": "local_player", "name": "Você", "is_local": true, "ready": true}]
	_set_status("Lobby pronto. Conexão online ainda não configurada.")

func _on_loot_collected(_player: Node, loot_type: String, _pickup_id: int) -> void:
	var key: String = str(LOOT_INVENTORY_KEYS.get(loot_type, ""))
	if key.is_empty():
		return
	inventory[key] = int(inventory.get(key, 0)) + 1
	inventory_changed.emit(inventory.duplicate(true))

func get_inventory() -> Dictionary:
	return inventory.duplicate(true)

func set_mode(mode_name: String) -> bool:
	if not MODE_SIZES.has(mode_name) or state != State.LOBBY:
		return false
	selected_mode = mode_name
	mode_changed.emit(selected_mode)
	return true

func get_party_capacity() -> int:
	return int(MODE_SIZES.get(selected_mode, 1))

func get_party_snapshot() -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for member in party_members:
		snapshot.append(member.duplicate(true))
	return snapshot

func start_local_training() -> bool:
	if state != State.LOBBY and state != State.RESULTS:
		return false
	local_training_active = true
	_transition(State.MATCH)
	_set_status("Treino local iniciado. Sem jogadores online ou ranking competitivo.")
	return true

func request_online_match() -> bool:
	if not online_backend_ready:
		_set_status("Partidas online indisponíveis: servidor e matchmaking ainda não foram conectados.")
		return false
	if state != State.LOBBY:
		return false
	local_training_active = false
	_transition(State.QUEUING)
	_set_status("Conectando ao matchmaking...")
	return true

func finish_local_training() -> void:
	if state != State.MATCH or not local_training_active:
		return
	local_training_active = false
	_transition(State.RESULTS)
	_set_status("Treino local encerrado. Nenhum ponto competitivo foi concedido.")

func return_to_lobby() -> void:
	if state == State.MATCH and local_training_active:
		local_training_active = false
	if state == State.QUEUING and not online_backend_ready:
		return
	_transition(State.LOBBY)
	_set_status("Você voltou ao lobby.")

func _transition(next_state: State) -> void:
	if state == next_state:
		return
	var previous := state
	state = next_state
	state_changed.emit(previous, state)

func _set_status(message: String) -> void:
	session_status = message
	status_changed.emit(message)
