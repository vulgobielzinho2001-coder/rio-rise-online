extends Node

signal status_changed(message: String)
signal chat_received(message: String)

const DEFAULT_PORT := 2456
const MAX_CLIENTS := 500
const POSITION_SEND_INTERVAL := 0.05
var player_name := "Jogador"
var peer_names: Dictionary = {}
var remote_players: Dictionary = {}
var peer_positions: Dictionary = {}
var server_profiles: Dictionary = {}
var active_deliveries: Dictionary = {}
var delivery_indices: Dictionary = {}
var active_jobs: Dictionary = {}
var account_names: Dictionary = {}
var account_database: Dictionary = {}
var home_owner_name := ""
const ACCOUNT_SAVE_PATH := "user://rp_accounts.json"
var send_timer := 0.0
var network_status := "Desconectado"
signal territory_war_changed(data: Dictionary)
const WAR_HOURS := [10, 12, 14, 16, 18, 20, 22]
const WAR_NAMES := ["Praça Central", "Bairro Norte", "Bairro Sul", "Distrito Leste", "Distrito Oeste", "Nova Aurora Norte", "Nova Aurora Sul"]
const WAR_POSITIONS := [Vector3(0, 0, 0), Vector3(70, 0, 30), Vector3(-65, 0, -28), Vector3(38, 0, 48), Vector3(-38, 0, 48), Vector3(-60, 0, 151), Vector3(60, 0, 151)]
var territory_war_state: Dictionary = {"active": false, "index": -1, "name": "", "position": Vector3.ZERO, "scores": {}, "minutes_left": 0}
var war_day := ""
var war_announced: Dictionary = {}
var war_score_timer := 0.0

func _ready() -> void:
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(name: String, port: int = DEFAULT_PORT) -> Error:
    player_name = _clean_name(name)
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_server(port, MAX_CLIENTS)
    if error != OK:
        _set_status("Não foi possível iniciar o servidor: " + error_string(error))
        return error
    multiplayer.multiplayer_peer = peer
    peer_names[1] = player_name
    var host_player := _get_local_player()
    if host_player != null:
        peer_positions[1] = {"position": host_player.global_position, "yaw": host_player.rotation.y}
    server_profiles[1] = _local_profile_snapshot()
    _load_account_database()
    _set_status("Servidor iniciado na porta " + str(port) + ". Aguardando jogadores.")
    return OK

func join_game(address: String, name: String, port: int = DEFAULT_PORT) -> Error:
    player_name = _clean_name(name)
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_client(address.strip_edges(), port)
    if error != OK:
        _set_status("Não foi possível conectar: " + error_string(error))
        return error
    multiplayer.multiplayer_peer = peer
    _set_status("Conectando a " + address.strip_edges() + "...")
    return OK

func disconnect_game() -> void:
    multiplayer.multiplayer_peer = null
    for peer_id in remote_players.keys():
        var avatar: Node = remote_players[peer_id]
        if is_instance_valid(avatar):
            avatar.queue_free()
    remote_players.clear()
    peer_names.clear()
    peer_positions.clear()
    server_profiles.clear()
    account_names.clear()
    active_deliveries.clear()
    delivery_indices.clear()
    active_jobs.clear()
    _set_status("Desconectado.")

func _process(delta: float) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _tick_territory_war(delta)
    send_timer += delta
    if send_timer < POSITION_SEND_INTERVAL:
        return
    send_timer = 0.0
    var local_player := _get_local_player()
    if local_player == null:
        return
    if multiplayer.is_server():
        peer_positions[1] = {"position": local_player.global_position, "yaw": local_player.rotation.y}
        rpc("sync_remote_player", 1, local_player.global_position, local_player.rotation.y)
        for peer_id in remote_players.keys():
            var remote: Node3D = remote_players[peer_id]
            peer_positions[int(peer_id)] = {"position": remote.position, "yaw": remote.rotation.y}
            rpc("sync_remote_player", int(peer_id), remote.position, remote.rotation.y)
            sync_remote_player(int(peer_id), remote.position, remote.rotation.y)
    else:
        rpc_id(1, "submit_player_position", local_player.global_position, local_player.rotation.y)

func _tick_territory_war(delta: float) -> void:
    # Agenda fixa no horário de Brasília (UTC-3), independente do fuso do servidor.
    var local_timestamp := int(Time.get_unix_time_from_system()) - 3 * 60 * 60
    var now := Time.get_datetime_dict_from_unix_time(local_timestamp)
    var today := str(now.year) + "-" + str(now.month) + "-" + str(now.day)
    if war_day != today:
        war_day = today
        war_announced.clear()
    var minute := int(now.hour) * 60 + int(now.minute)
    var idx := -1
    var warning := false
    for i in range(WAR_HOURS.size()):
        var start := int(WAR_HOURS[i]) * 60
        if minute >= start - 5 and minute < start:
            idx = i
            warning = true
            break
        if minute >= start and minute < start + 20:
            idx = i
            break
    if idx == -1:
        if bool(territory_war_state.get("active", false)):
            _finish_territory_war()
        return
    var key := today + "_" + str(idx)
    if warning:
        if not war_announced.has(key):
            war_announced[key] = true
            _broadcast_chat(0, "GUERRAS", "Em 5 minutos: guerra de território em " + WAR_NAMES[idx] + "!")
        return
    if not bool(territory_war_state.get("active", false)) or int(territory_war_state.get("index", -1)) != idx:
        territory_war_state = {"active": true, "index": idx, "name": WAR_NAMES[idx], "position": WAR_POSITIONS[idx], "scores": {}, "minutes_left": 20}
        _broadcast_chat(0, "GUERRAS", "GUERRA INICIADA em " + WAR_NAMES[idx] + "! Área marcada no mapa. A família com mais pontos vence!")
        _publish_territory_war()
    territory_war_state["minutes_left"] = maxi(0, 20 - (minute - int(WAR_HOURS[idx]) * 60))
    war_score_timer += delta
    if war_score_timer >= 5.0:
        war_score_timer = 0.0
        var scores: Dictionary = territory_war_state.get("scores", {}).duplicate(true)
        var center: Vector3 = territory_war_state.get("position", Vector3.ZERO)
        for peer_variant in peer_positions.keys():
            var pid := int(peer_variant)
            var profile: Dictionary = server_profiles.get(pid, {})
            var family := str(profile.get("family_name", "")).strip_edges()
            var pdata: Dictionary = peer_positions.get(pid, {})
            var pos: Vector3 = pdata.get("position", Vector3(9999, 0, 9999))
            if not family.is_empty() and Vector2(pos.x, pos.z).distance_to(Vector2(center.x, center.z)) <= 22.0:
                scores[family] = int(scores.get(family, 0)) + 1
        territory_war_state["scores"] = scores
        _publish_territory_war()

func _finish_territory_war() -> void:
    territory_war_state["active"] = false
    var scores: Dictionary = territory_war_state.get("scores", {})
    var winner := ""
    var winning_score := 0
    var tied := false
    for family_variant in scores.keys():
        var family_name := str(family_variant)
        var score := int(scores[family_variant])
        if score > winning_score:
            winner = family_name
            winning_score = score
            tied = false
        elif score == winning_score and score > 0:
            tied = true
    var result_text := "Guerra de território encerrada!"
    if winner.is_empty():
        result_text += " Nenhuma família pontuou."
    elif tied:
        result_text += " Empate entre famílias com " + str(winning_score) + " pontos."
        winner = "EMPATE"
    else:
        result_text += " Família vencedora: " + winner + " (" + str(winning_score) + " pontos)!"
    var world_data: Dictionary = account_database.get("_world", {})
    var history: Array = world_data.get("territory_war_history", [])
    history.push_front({
        "day": war_day,
        "territory": str(territory_war_state.get("name", "")),
        "winner": winner,
        "scores": scores.duplicate(true)
    })
    while history.size() > 30:
        history.pop_back()
    world_data["territory_war_history"] = history
    account_database["_world"] = world_data
    _save_account_database()
    _broadcast_chat(0, "GUERRAS", result_text)
    _publish_territory_war()

func _publish_territory_war() -> void:
    territory_war_changed.emit(territory_war_state.duplicate(true))
    if multiplayer.is_server():
        rpc("receive_territory_war", territory_war_state)

@rpc("authority", "call_remote", "reliable")
func receive_territory_war(data: Dictionary) -> void:
    territory_war_state = data.duplicate(true)
    territory_war_changed.emit(territory_war_state.duplicate(true))

func get_territory_war_state() -> Dictionary:
    return territory_war_state.duplicate(true)

func _get_local_player() -> Node3D:
    var scene := get_tree().current_scene
    if scene == null:
        return null
    return scene.get_node_or_null("Player") as Node3D

func _clean_name(value: String) -> String:
    var cleaned := value.strip_edges()
    if cleaned.is_empty():
        return "Jogador"
    return cleaned.substr(0, 18)

func _set_status(value: String) -> void:
    network_status = value
    status_changed.emit(value)

func _on_peer_connected(peer_id: int) -> void:
    if not multiplayer.is_server():
        return
    var connecting_ip: String = multiplayer.multiplayer_peer.get_peer_address(peer_id)
    if RPGovernance.is_ip_banned(connecting_ip):
        multiplayer.multiplayer_peer.disconnect_peer(peer_id)
        _set_status("Conexao recusada: IP bloqueado.")
        return
    # A conexão ENet ainda não significa que a conta foi autenticada.
    # Não criar avatares nem anunciar o jogador antes da validação Google no backend.
    peer_names[peer_id] = "Aguardando autenticação"
    peer_positions[peer_id] = {"position": Vector3.ZERO, "yaw": 0.0}
    _set_status("Conexão recebida. Aguardando autenticação da conta Google.")

func _on_peer_disconnected(peer_id: int) -> void:
    peer_names.erase(peer_id)
    if account_names.has(peer_id):
        _persist_peer_profile(peer_id)
        account_names.erase(peer_id)
    peer_positions.erase(peer_id)
    server_profiles.erase(peer_id)
    active_deliveries.erase(peer_id)
    delivery_indices.erase(peer_id)
    active_jobs.erase(peer_id)
    rpc("remove_remote_player", peer_id)
    _set_status("Jogador saiu. Conectados: " + str(peer_names.size()))

func _on_connected_to_server() -> void:
    _set_status("Conectado ao servidor. Seu ID: " + str(multiplayer.get_unique_id()))
    _set_status("Conectado ao servidor. Aguardando autenticação Google.")

func _on_connection_failed() -> void:
    _set_status("Falha na conexão. Confira o IP, a porta e o servidor.")
    disconnect_game()

func _on_server_disconnected() -> void:
    disconnect_game()
    _set_status("O servidor encerrou a conexão.")

func _load_account_database() -> void:
    account_database.clear()
    if not FileAccess.file_exists(ACCOUNT_SAVE_PATH):
        return
    var file := FileAccess.open(ACCOUNT_SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) == TYPE_DICTIONARY:
        account_database = parsed
        var world_data: Dictionary = account_database.get("_world", {})
        home_owner_name = str(world_data.get("home_owner", ""))

func _save_account_database() -> bool:
    var file := FileAccess.open(ACCOUNT_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Não foi possível salvar as contas: " + error_string(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify(account_database))
    file.flush()
    var write_error := file.get_error()
    file.close()
    if write_error != OK:
        push_error("Falha ao gravar o banco de contas: " + error_string(write_error))
        return false
    return true

func _valid_account_name(value: String) -> bool:
    if value.length() < 3 or value.length() > 18:
        return false
    for character in value:
        var code := character.unicode_at(0)
        if not ((code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 95):
            return false
    return true

func begin_google_sign_in() -> void:
    _set_status("Google ainda nao configurado: falta Firebase e backend de validacao. Login por senha foi desativado.")

## Invocar apenas no servidor apos validar assinatura, issuer, audience e expiracao do ID token.
func accept_backend_verified_google_identity(peer_id: int, google_uid: String, display_name: String, profile: Dictionary) -> bool:
    if not multiplayer.is_server() or peer_id <= 1 or google_uid.is_empty() or not multiplayer.get_peers().has(peer_id): return false
    if RPGovernance.is_account_banned(google_uid):
        rpc_id(peer_id, "account_auth_result", false, "Conta suspensa.")
        return false
    if account_names.values().has(google_uid):
        rpc_id(peer_id, "account_auth_result", false, "Esta conta ja esta conectada.")
        return false
    var stored_record: Dictionary = account_database.get(google_uid, {})
    var profile_to_load: Dictionary = profile
    if profile_to_load.is_empty() and typeof(stored_record.get("profile", {})) == TYPE_DICTIONARY:
        profile_to_load = stored_record.get("profile", {})
    var safe_profile := _sanitize_profile(profile_to_load)
    account_database[google_uid] = {"profile": safe_profile.duplicate(true)}
    if not _save_account_database():
        rpc_id(peer_id, "account_auth_result", false, "Não foi possível salvar seu perfil. Tente novamente.")
        return false
    account_names[peer_id] = google_uid
    peer_names[peer_id] = _clean_name(display_name)
    server_profiles[peer_id] = safe_profile
    var local_player := _get_local_player()
    var spawn_position := local_player.global_position if local_player != null else Vector3.ZERO
    var spawn_yaw := local_player.rotation.y if local_player != null else 0.0
    peer_positions[peer_id] = {"position": spawn_position, "yaw": spawn_yaw}

    # Entrega ao novo jogador somente os personagens que já passaram pela autenticação.
    for existing_variant in account_names.keys():
        var existing_id := int(existing_variant)
        if existing_id == peer_id or not peer_names.has(existing_id):
            continue
        var existing_position: Dictionary = peer_positions.get(existing_id, {"position": Vector3.ZERO, "yaw": 0.0})
        rpc_id(peer_id, "spawn_remote_player", existing_id, str(peer_names[existing_id]), existing_position.get("position", Vector3.ZERO), float(existing_position.get("yaw", 0.0)))

    # Registra o novo personagem no servidor e anuncia-o aos clientes já autenticados.
    spawn_remote_player(peer_id, peer_names[peer_id], spawn_position, spawn_yaw)
    rpc("spawn_remote_player", peer_id, peer_names[peer_id], spawn_position, spawn_yaw)
    rpc_id(peer_id, "receive_economy_result", server_profiles[peer_id], "Perfil Google carregado.")
    rpc_id(peer_id, "account_auth_result", true, "Conta Google autenticada.")
    rpc_id(peer_id, "receive_player_roster", _build_roster())
    _set_status("Jogadores autenticados: " + str(account_names.size()))
    return true

@rpc("authority", "call_remote", "reliable")
func account_auth_result(success: bool, message: String) -> void:
    _set_status(message)
    if success:
        var local_player := _get_local_player()
        if local_player != null:
            rpc_id(1, "submit_player_position", local_player.global_position, local_player.rotation.y)

func _persist_peer_profile(peer_id: int) -> bool:
    if not multiplayer.is_server() or not server_profiles.has(peer_id):
        return false
    # O host usa o save local do RPState; contas remotas usam o banco do servidor.
    if peer_id == 1:
        return true
    if not account_names.has(peer_id) or not account_database.has(account_names[peer_id]):
        return false
    var uid := str(account_names[peer_id])
    var previous_record: Dictionary = account_database.get(uid, {}).duplicate(true)
    var record: Dictionary = previous_record.duplicate(true)
    record["profile"] = server_profiles[peer_id].duplicate(true)
    account_database[uid] = record
    if not _save_account_database():
        account_database[uid] = previous_record
        return false
    return true

@rpc("any_peer", "call_remote", "reliable")
func register_player(_requested_name: String) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not account_names.has(sender) or not peer_names.has(sender):
        return
    # O nome exibido vem do perfil validado pelo backend, nunca do UID nem
    # de um nome arbitrário enviado pelo cliente após a autenticação.
    rpc_id(sender, "receive_player_roster", _build_roster())
    _set_status("Jogadores autenticados: " + str(account_names.size()))

@rpc("any_peer", "call_remote", "unreliable_ordered")
func submit_player_position(position: Vector3, yaw: float) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not account_names.has(sender) or not _position_is_valid(position) or not is_finite(yaw):
        return
    peer_positions[sender] = {"position": position, "yaw": yaw}
    rpc("sync_remote_player", sender, position, yaw)

func _position_is_valid(position: Vector3) -> bool:
    return absf(position.x) < 500.0 and absf(position.z) < 500.0 and position.y > -20.0 and position.y < 200.0

@rpc("authority", "call_remote", "unreliable_ordered")
func sync_remote_player(peer_id: int, position: Vector3, yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if not remote_players.has(peer_id):
        spawn_remote_player(peer_id, "Jogador " + str(peer_id), position, yaw)
    var avatar: Node3D = remote_players[peer_id]
    avatar.position = avatar.position.lerp(position, 0.55)
    avatar.rotation.y = lerp_angle(avatar.rotation.y, yaw, 0.55)

@rpc("authority", "call_remote", "reliable")
func spawn_remote_player(peer_id: int, name: String, position: Vector3, yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id() or remote_players.has(peer_id):
        return
    var scene := get_tree().current_scene
    if scene == null:
        return
    var avatar := Node3D.new()
    avatar.name = "RemotePlayer_" + str(peer_id)
    avatar.position = position
    avatar.rotation.y = yaw
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.35
    capsule.height = 1.8
    body.mesh = capsule
    body.position.y = 0.9
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.18, 0.62, 0.95)
    body.material_override = material
    avatar.add_child(body)
    var label := Label3D.new()
    label.name = "NameLabel"
    label.text = name
    label.position.y = 2.1
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    avatar.add_child(label)
    scene.add_child(avatar)
    remote_players[peer_id] = avatar
    peer_names[peer_id] = name

@rpc("authority", "call_remote", "reliable")
func remove_remote_player(peer_id: int) -> void:
    if remote_players.has(peer_id):
        var avatar: Node = remote_players[peer_id]
        if is_instance_valid(avatar):
            avatar.queue_free()
        remote_players.erase(peer_id)
    peer_names.erase(peer_id)

func _build_roster() -> Array:
    var roster: Array = []
    for peer_variant in peer_names.keys():
        var peer_id := int(peer_variant)
        # O host e jogadores autenticados são visíveis; conexões pendentes ficam ocultas.
        if peer_id != 1 and not account_names.has(peer_id):
            continue
        var saved: Dictionary = peer_positions.get(peer_id, {"position": Vector3.ZERO, "yaw": 0.0})
        roster.append({"id": peer_id, "name": str(peer_names[peer_variant]), "position": saved.get("position", Vector3.ZERO), "yaw": float(saved.get("yaw", 0.0))})
    return roster

@rpc("authority", "call_remote", "reliable")
func receive_player_roster(roster: Array) -> void:
    for entry in roster:
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        spawn_remote_player(int(entry.get("id", 0)), str(entry.get("name", "Jogador")), entry.get("position", Vector3.ZERO), float(entry.get("yaw", 0.0)))

@rpc("authority", "call_remote", "reliable")
func update_remote_player_name(peer_id: int, name: String) -> void:
    peer_names[peer_id] = name
    if remote_players.has(peer_id):
        var avatar: Node3D = remote_players[peer_id]
        var label := avatar.get_node_or_null("NameLabel") as Label3D
        if label != null:
            label.text = name

func _local_profile_snapshot() -> Dictionary:
    return {
        "money": int(RPState.money),
        "bank_balance": int(RPState.bank_balance),
        "inventory": RPState.inventory.duplicate(true),
        "deliveries_completed": int(RPState.deliveries_completed),
        "delivery_earnings": int(RPState.delivery_earnings),
        "jobs_completed": int(RPState.jobs_completed),
        "job_earnings": int(RPState.job_earnings),
        "owns_home": bool(RPState.owns_home),
        "family_name": str(RPState.family_name),
        "family_treasury": int(RPState.family_treasury),
        "bank_transactions": RPState.bank_transactions.duplicate(true)
    }

func publish_profile_snapshot(profile: Dictionary) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        server_profiles[1] = _sanitize_profile(profile)

func _sanitize_profile(profile: Dictionary) -> Dictionary:
    var safe_inventory: Dictionary = {}
    var raw_inventory: Variant = profile.get("inventory", {})
    if typeof(raw_inventory) == TYPE_DICTIONARY:
        for item_id in raw_inventory.keys():
            if RPState.CATALOG.has(str(item_id)):
                safe_inventory[str(item_id)] = clampi(int(raw_inventory[item_id]), 0, 999)
    return {
        "money": clampi(int(profile.get("money", 0)), 0, 2000000000),
        "bank_balance": clampi(int(profile.get("bank_balance", 0)), 0, 2000000000),
        "inventory": safe_inventory,
        "deliveries_completed": clampi(int(profile.get("deliveries_completed", 0)), 0, 1000000),
        "delivery_earnings": clampi(int(profile.get("delivery_earnings", 0)), 0, 2000000000),
        "jobs_completed": clampi(int(profile.get("jobs_completed", 0)), 0, 1000000),
        "job_earnings": clampi(int(profile.get("job_earnings", 0)), 0, 2000000000),
        "owns_home": bool(profile.get("owns_home", false)),
        "family_name": str(profile.get("family_name", "")),
        "family_treasury": clampi(int(profile.get("family_treasury", 0)), 0, 2000000000),
        "bank_transactions": profile.get("bank_transactions", []).duplicate(true) if typeof(profile.get("bank_transactions", [])) == TYPE_ARRAY else []
    }

func request_economy_action(action: String, item_id: String = "", amount: int = 500) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _process_economy_action(1, action, item_id, amount)
    else:
        rpc_id(1, "submit_economy_action", action, item_id, amount)

@rpc("any_peer", "call_remote", "reliable")
func submit_economy_action(action: String, item_id: String, amount: int) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not account_names.has(sender) or not server_profiles.has(sender):
        return
    _process_economy_action(sender, action, item_id, amount)

func _process_economy_action(peer_id: int, action: String, item_id: String, amount: int) -> void:
    if not server_profiles.has(peer_id):
        return
    var profile: Dictionary = server_profiles[peer_id].duplicate(true)
    var wallet := int(profile.get("money", 0))
    var bank := int(profile.get("bank_balance", 0))
    var items: Dictionary = profile.get("inventory", {}).duplicate(true)
    var transactions: Array = profile.get("bank_transactions", []).duplicate(true)
    var message := "Operação inválida."
    var success := false
    var position_data: Dictionary = peer_positions.get(peer_id, {})
    var player_position: Vector3 = position_data.get("position", Vector3(9999, 0, 9999))
    if action == "purchase" and RPState.CATALOG.has(item_id):
        var product: Dictionary = RPState.CATALOG[item_id]
        var store := str(product.get("store", "electronics"))
        var store_position := Vector2(82.0, 68.0)
        var store_radius := 20.0
        var store_message := "Aproxime-se da loja de eletrônicos para comprar."
        if store == "dealership":
            store_position = Vector2(82.0, 130.0)
            store_radius = 22.0
            store_message = "Aproxime-se da concessionária para comprar veículos."
        elif store == "mobility":
            store_position = Vector2(82.0, 190.0)
            store_radius = 22.0
            store_message = "Aproxime-se da loja de motos e mobilidade para comprar."
        if Vector2(player_position.x, player_position.z).distance_to(store_position) > store_radius:
            message = store_message
        else:
            var price := int(product.get("price", 0))
            if int(items.get(item_id, 0)) >= 999:
                message = "Você já atingiu o limite desse produto na mochila."
            elif price > 0 and wallet >= price:
                wallet -= price
                items[item_id] = int(items.get(item_id, 0)) + 1
                message = str(product.get("name", item_id)) + " comprado!"
                success = true
            else:
                message = "Dinheiro insuficiente."
    elif action == "purchase_home":
        var world_data: Dictionary = account_database.get("_world", {})
        var current_owner := str(world_data.get("home_owner", ""))
        var username := str(account_names.get(peer_id, player_name if peer_id == 1 else ""))
        if bool(profile.get("owns_home", false)) or current_owner == username:
            message = "Você já é proprietário desta casa."
        elif not current_owner.is_empty():
            message = "Esta casa já tem proprietário: " + current_owner + "."
        elif Vector2(player_position.x, player_position.z).distance_to(Vector2(-82.0, 68.0)) > 7.0:
            message = "Aproxime-se da casa no bairro inicial para comprar."
        elif wallet < 12000:
            message = "Dinheiro insuficiente para comprar a casa (R$ 12.000)."
        else:
            wallet -= 12000
            profile["money"] = wallet
            profile["owns_home"] = true
            server_profiles[peer_id] = profile
            world_data["home_owner"] = username
            account_database["_world"] = world_data
            home_owner_name = username
            _save_account_database()
            rpc("receive_home_owner", home_owner_name)
            if peer_id == 1:
                receive_home_owner(home_owner_name)
            message = "Casa comprada por R$ 12.000! Proprietário: " + username + "."
            success = true
    elif (action == "deposit" or action == "withdraw") and Vector2(player_position.x, player_position.z).distance_to(Vector2(43.0, 112.6)) > 5.0:
        message = "Aproxime-se do caixa eletrônico para realizar a operação."
    elif action == "deposit" and amount > 0 and amount <= 1000000:
        if bank > 2000000000 - amount:
            message = "O saldo bancário atingiria o limite permitido."
        elif wallet >= amount:
            wallet -= amount
            bank += amount
            transactions.push_front({"type": "Depósito", "amount": amount, "balance": bank})
            message = "Depósito realizado: R$ " + str(amount)
            success = true
        else:
            message = "Saldo insuficiente para depósito."
    elif action == "withdraw" and amount > 0 and amount <= 1000000:
        if wallet > 2000000000 - amount:
            message = "A carteira atingiria o limite permitido."
        elif bank >= amount:
            bank -= amount
            wallet += amount
            transactions.push_front({"type": "Saque", "amount": amount, "balance": bank})
            message = "Saque realizado: R$ " + str(amount)
            success = true
        else:
            message = "Saldo bancário insuficiente."
    elif action == "transfer" and amount > 0 and amount <= 1000000:
        var recipient_peer := 0
        var recipient_name := item_id.strip_edges().to_lower()
        for candidate in peer_names.keys():
            var candidate_id := int(candidate)
            var candidate_name := str(account_names.get(candidate_id, player_name if candidate_id == 1 else peer_names[candidate])).to_lower()
            if candidate_name == recipient_name and candidate_id != peer_id and server_profiles.has(candidate_id):
                if candidate_id == 1 or account_names.has(candidate_id):
                    recipient_peer = candidate_id
                    break
        if recipient_peer == 0:
            message = "Jogador não encontrado ou está offline."
        elif bank < amount:
            message = "Saldo bancário insuficiente para a transferência."
        elif int(server_profiles[recipient_peer].get("bank_balance", 0)) > 2000000000 - amount:
            message = "O saldo bancário do destinatário atingiria o limite permitido."
        else:
            var recipient_profile: Dictionary = server_profiles[recipient_peer].duplicate(true)
            var recipient_bank := int(recipient_profile.get("bank_balance", 0))
            bank -= amount
            recipient_bank += amount
            transactions.push_front({"type": "Transferência enviada: " + recipient_name, "amount": amount, "balance": bank})
            var recipient_transactions: Array = recipient_profile.get("bank_transactions", []).duplicate(true)
            recipient_transactions.push_front({"type": "Transferência recebida: " + str(account_names.get(peer_id, player_name)), "amount": amount, "balance": recipient_bank})
            while recipient_transactions.size() > 10:
                recipient_transactions.pop_back()
            recipient_profile["bank_balance"] = recipient_bank
            recipient_profile["bank_transactions"] = recipient_transactions
            server_profiles[recipient_peer] = recipient_profile
            _persist_peer_profile(recipient_peer)
            var recipient_message := "Você recebeu R$ " + str(amount) + " de " + str(account_names.get(peer_id, player_name)) + "."
            if recipient_peer == 1:
                RPState.apply_network_profile(recipient_profile, recipient_message)
            else:
                rpc_id(recipient_peer, "receive_economy_result", recipient_profile, recipient_message)
            message = "Transferência enviada: R$ " + str(amount) + " para " + recipient_name + "."
            success = true
    elif action == "family_create" or action == "family_join":
        var family_label := item_id.strip_edges()
        var family_key := family_label.to_lower()
        var username := str(account_names.get(peer_id, player_name if peer_id == 1 else ""))
        var world_data: Dictionary = account_database.get("_world", {})
        var families: Dictionary = world_data.get("families", {})
        var current_family := str(profile.get("family_name", ""))
        if family_label.length() < 3 or family_label.length() > 20:
            message = "O nome da família deve ter de 3 a 20 caracteres."
        elif not current_family.is_empty():
            message = "Você já pertence à família " + current_family + "."
        elif action == "family_create" and families.has(family_key):
            message = "Já existe uma família com esse nome."
        elif action == "family_join" and not families.has(family_key):
            message = "Família não encontrada."
        else:
            var family: Dictionary = families.get(family_key, {})
            if action == "family_create":
                family = {"name": family_label, "leader": username, "members": [username], "treasury": 0}
                families[family_key] = family
            else:
                var members: Array = family.get("members", [])
                if members.has(username):
                    message = "Você já faz parte dessa família."
                else:
                    members.append(username)
                    family["members"] = members
                    families[family_key] = family
            if action == "family_create" or (action == "family_join" and family.get("members", []).has(username)):
                profile["family_name"] = str(family.get("name", family_label))
                profile["family_treasury"] = int(family.get("treasury", 0))
                world_data["families"] = families
                account_database["_world"] = world_data
                _save_account_database()
                message = "Você entrou na família " + str(family.get("name", family_label)) + "."
                success = true
    elif action == "family_deposit" or action == "family_withdraw":
        var username := str(account_names.get(peer_id, player_name if peer_id == 1 else ""))
        var family_label := str(profile.get("family_name", ""))
        var family_key := family_label.to_lower()
        var world_data: Dictionary = account_database.get("_world", {})
        var families: Dictionary = world_data.get("families", {})
        if family_label.is_empty() or not families.has(family_key):
            message = "Você não pertence a uma família."
        elif amount <= 0 or amount > 1000000:
            message = "Valor inválido. Limite: R$ 1.000.000."
        else:
            var family: Dictionary = families[family_key]
            var treasury := int(family.get("treasury", 0))
            if action == "family_deposit":
                if treasury > 2000000000 - amount:
                    message = "O cofre da família atingiria o limite permitido."
                elif bank < amount:
                    message = "Saldo bancário insuficiente para contribuir."
                else:
                    bank -= amount
                    family["treasury"] = treasury + amount
                    family["last_transaction"] = username + " depositou R$ " + str(amount)
                    message = "Contribuição de R$ " + str(amount) + " enviada ao cofre da família."
                    success = true
            elif str(family.get("leader", "")) != username:
                message = "Somente o líder pode retirar dinheiro do cofre nesta versão."
            elif wallet > 2000000000 - amount:
                message = "Sua carteira atingiria o limite permitido."
            elif treasury < amount:
                message = "A família não tem saldo suficiente no cofre."
            else:
                family["treasury"] = treasury - amount
                bank += amount
                family["last_transaction"] = username + " retirou R$ " + str(amount)
                message = "Retirada de R$ " + str(amount) + " do cofre da família."
                success = true
            if success:
                profile["family_treasury"] = int(family.get("treasury", 0))
                families[family_key] = family
                world_data["families"] = families
                account_database["_world"] = world_data
                _save_account_database()
    if success:
        while transactions.size() > 10:
            transactions.pop_back()
        profile["money"] = wallet
        profile["bank_balance"] = bank
        profile["inventory"] = items
        profile["bank_transactions"] = transactions
        server_profiles[peer_id] = profile
    _persist_peer_profile(peer_id)
    if peer_id == 1:
        RPState.apply_network_profile(profile, message)
    else:
        rpc_id(peer_id, "receive_economy_result", profile, message)

@rpc("authority", "call_remote", "reliable")
func receive_economy_result(profile: Dictionary, message: String) -> void:
    RPState.apply_network_profile(profile, message)

@rpc("authority", "call_remote", "reliable")
func receive_home_owner(owner_name: String) -> void:
    home_owner_name = owner_name
    var scene := get_tree().current_scene
    if scene != null:
        var sign := scene.get_node_or_null("HomeOwnerSign") as Label3D
        if sign != null:
            sign.text = "PROPRIETÁRIO: " + owner_name if not owner_name.is_empty() else "CASA À VENDA"

func request_home_purchase() -> void:
    request_economy_action("purchase_home")

func request_delivery_start() -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _start_delivery_for_peer(1)
    else:
        rpc_id(1, "submit_delivery_start")

@rpc("any_peer", "call_remote", "reliable")
func submit_delivery_start() -> void:
    if multiplayer.is_server():
        var sender := multiplayer.get_remote_sender_id()
        if account_names.has(sender):
            _start_delivery_for_peer(sender)

func _start_delivery_for_peer(peer_id: int) -> void:
    if not server_profiles.has(peer_id) or bool(active_deliveries.get(peer_id, false)):
        return
    if not delivery_indices.has(peer_id):
        delivery_indices[peer_id] = 0
    var targets: Array[Vector3] = [Vector3(70, 0, 30), Vector3(-65, 0, -28), Vector3(38, 0, 48), Vector3(-38, 0, 48), Vector3(-60, 0, 151), Vector3(60, 0, 174)]
    var index := int(delivery_indices[peer_id]) % targets.size()
    active_deliveries[peer_id] = true
    if peer_id == 1:
        var scene := get_tree().current_scene
        if scene != null and scene.has_method("apply_network_delivery_assignment"):
            scene.call("apply_network_delivery_assignment", index, targets[index])
    else:
        rpc_id(peer_id, "receive_delivery_assignment", index, targets[index])

@rpc("authority", "call_remote", "reliable")
func receive_delivery_assignment(index: int, target: Vector3) -> void:
    var scene := get_tree().current_scene
    if scene != null and scene.has_method("apply_network_delivery_assignment"):
        scene.call("apply_network_delivery_assignment", index, target)

func request_delivery_cancel() -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        active_deliveries[1] = false
    else:
        rpc_id(1, "submit_delivery_cancel")

@rpc("any_peer", "call_remote", "reliable")
func submit_delivery_cancel() -> void:
    if multiplayer.is_server():
        var sender := multiplayer.get_remote_sender_id()
        if account_names.has(sender):
            active_deliveries[sender] = false

func request_delivery_claim() -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _claim_delivery_for_peer(1)
    else:
        rpc_id(1, "submit_delivery_claim")

@rpc("any_peer", "call_remote", "reliable")
func submit_delivery_claim() -> void:
    if multiplayer.is_server():
        var sender := multiplayer.get_remote_sender_id()
        if account_names.has(sender):
            _claim_delivery_for_peer(sender)

func _claim_delivery_for_peer(peer_id: int) -> void:
    if not bool(active_deliveries.get(peer_id, false)) or not server_profiles.has(peer_id):
        return
    var targets: Array[Vector3] = [Vector3(70, 0, 30), Vector3(-65, 0, -28), Vector3(38, 0, 48), Vector3(-38, 0, 48), Vector3(-60, 0, 151), Vector3(60, 0, 174)]
    var index := int(delivery_indices.get(peer_id, 0)) % targets.size()
    var position_data: Dictionary = peer_positions.get(peer_id, {})
    var player_position: Vector3 = position_data.get("position", Vector3(9999, 0, 9999))
    if Vector2(player_position.x, player_position.z).distance_to(Vector2(targets[index].x, targets[index].z)) > 7.0:
        return
    var profile: Dictionary = server_profiles[peer_id].duplicate(true)
    var completed := int(profile.get("deliveries_completed", 0))
    var reward := 1350 if completed >= 30 else 1100 if completed >= 15 else 900 if completed >= 5 else 750
    profile["money"] = mini(2000000000, int(profile.get("money", 0)) + reward)
    profile["deliveries_completed"] = completed + 1
    profile["delivery_earnings"] = mini(2000000000, int(profile.get("delivery_earnings", 0)) + reward)
    var previous_profile: Dictionary = server_profiles[peer_id].duplicate(true)
    server_profiles[peer_id] = profile
    if not _persist_peer_profile(peer_id):
        server_profiles[peer_id] = previous_profile
        _set_status("Entrega não salva: recompensa não foi confirmada. Tente novamente.")
        return
    active_deliveries[peer_id] = false
    delivery_indices[peer_id] = (index + 1) % targets.size()
    _deliver_economy_result(peer_id, profile, "Entrega concluída! Você recebeu R$ " + str(reward) + ".")

func request_job_start(job_index: int) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _start_job_for_peer(1, job_index)
    else:
        rpc_id(1, "submit_job_start", job_index)

@rpc("any_peer", "call_remote", "reliable")
func submit_job_start(job_index: int) -> void:
    if multiplayer.is_server():
        var sender := multiplayer.get_remote_sender_id()
        if account_names.has(sender):
            _start_job_for_peer(sender, job_index)

func _start_job_for_peer(peer_id: int, job_index: int) -> void:
    if not server_profiles.has(peer_id) or job_index < 0 or job_index >= 12:
        return
    # Um jogador só pode manter um trabalho de pedestre ativo por vez.
    if active_jobs.has(peer_id):
        return
    active_jobs[peer_id] = job_index

func request_job_claim(job_index: int) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _claim_job_for_peer(1, job_index)
    else:
        rpc_id(1, "submit_job_claim", job_index)

@rpc("any_peer", "call_remote", "reliable")
func submit_job_claim(job_index: int) -> void:
    if multiplayer.is_server():
        var sender := multiplayer.get_remote_sender_id()
        if account_names.has(sender):
            _claim_job_for_peer(sender, job_index)

func _claim_job_for_peer(peer_id: int, job_index: int) -> void:
    if not server_profiles.has(peer_id) or int(active_jobs.get(peer_id, -1)) != job_index:
        return
    var targets: Array[Vector3] = [
        Vector3(70, 0, 30), Vector3(-65, 0, -28), Vector3(38, 0, 48),
        Vector3(-38, 0, 48), Vector3(-60, 0, 151), Vector3(60, 0, 174),
        Vector3(70, 0, 30), Vector3(-65, 0, -28), Vector3(38, 0, 48),
        Vector3(-38, 0, 48), Vector3(-60, 0, 151), Vector3(60, 0, 174)
    ]
    var rewards: Array[int] = [600, 650, 700, 650, 800, 850, 720, 900, 880, 760, 1050, 1100]
    var position_data: Dictionary = peer_positions.get(peer_id, {})
    var player_position: Vector3 = position_data.get("position", Vector3(9999, 0, 9999))
    if Vector2(player_position.x, player_position.z).distance_to(Vector2(targets[job_index].x, targets[job_index].z)) > 7.0:
        return
    var profile: Dictionary = server_profiles[peer_id].duplicate(true)
    var reward := rewards[job_index]
    profile["money"] = mini(2000000000, int(profile.get("money", 0)) + reward)
    profile["jobs_completed"] = clampi(int(profile.get("jobs_completed", 0)) + 1, 0, 1000000)
    profile["job_earnings"] = mini(2000000000, int(profile.get("job_earnings", 0)) + reward)
    var completed_jobs := int(profile["jobs_completed"])
    var career_rank := "Lenda do Trabalho" if completed_jobs >= 60 else "Especialista" if completed_jobs >= 30 else "Profissional" if completed_jobs >= 15 else "Trabalhador" if completed_jobs >= 5 else "Novato"
    var next_goal := 60 if completed_jobs >= 30 else 30 if completed_jobs >= 15 else 15 if completed_jobs >= 5 else 5
    var career_progress := "Nível máximo" if completed_jobs >= 60 else str(completed_jobs) + "/" + str(next_goal) + " serviços para o próximo nível"
    var previous_profile: Dictionary = server_profiles[peer_id].duplicate(true)
    server_profiles[peer_id] = profile
    if not _persist_peer_profile(peer_id):
        server_profiles[peer_id] = previous_profile
        _set_status("Trabalho não salvo: recompensa não foi confirmada. Tente novamente.")
        return
    active_jobs.erase(peer_id)
    _deliver_economy_result(peer_id, profile, "Trabalho concluído! Você recebeu R$ " + str(reward) + ". Carreira: " + career_rank + " — " + career_progress + ".")

func _deliver_economy_result(peer_id: int, profile: Dictionary, message: String) -> void:
    if peer_id == 1:
        RPState.apply_network_profile(profile, message)
    else:
        rpc_id(peer_id, "receive_economy_result", profile, message)

func get_connected_profile_count() -> int:
    return server_profiles.size()

func send_chat(message: String) -> void:
    var cleaned := message.strip_edges()
    if cleaned.is_empty():
        return
    cleaned = cleaned.substr(0, 180)
    if multiplayer.multiplayer_peer == null:
        chat_received.emit("[LOCAL] " + player_name + ": " + cleaned)
    elif multiplayer.is_server():
        _broadcast_chat(1, player_name, cleaned)
    else:
        rpc_id(1, "submit_chat_message", cleaned)

@rpc("any_peer", "call_remote", "reliable")
func submit_chat_message(message: String) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not account_names.has(sender):
        return
    var cleaned := message.strip_edges().substr(0, 180)
    if cleaned.is_empty():
        return
    _broadcast_chat(sender, str(peer_names.get(sender, "Jogador " + str(sender))), cleaned)

func _broadcast_chat(peer_id: int, name: String, message: String) -> void:
    var line := name + ": " + message
    chat_received.emit(line)
    if multiplayer.is_server():
        rpc("receive_chat_message", peer_id, name, message)

@rpc("authority", "call_remote", "reliable")
func receive_chat_message(_peer_id: int, name: String, message: String) -> void:
    chat_received.emit(name + ": " + message)
