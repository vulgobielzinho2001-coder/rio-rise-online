extends Node
## Governanca local do host; producao requer backend dedicado.
const DATA_PATH := "user://rio_rise_governance.json"
const AUDIT_PATH := "user://rio_rise_admin_audit.jsonl"
const VALID_ROLES := ["moderador", "administrador", "adm_geral"]
var data: Dictionary = {"roles": {}, "suspended_admins": {}, "banned_accounts": {}, "banned_ips": {}}
var founder_google_uid := ""

func _ready() -> void:
    founder_google_uid = str(ProjectSettings.get_setting("rio_rise/founder_google_uid", "")).strip_edges()
    _load_data()

func _load_data() -> void:
    if not FileAccess.file_exists(DATA_PATH): return
    var file := FileAccess.open(DATA_PATH, FileAccess.READ)
    if file == null: return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) == TYPE_DICTIONARY:
        data = parsed
        for key in ["roles", "suspended_admins", "banned_accounts", "banned_ips"]:
            if typeof(data.get(key, {})) != TYPE_DICTIONARY: data[key] = {}

func _save_data() -> bool:
    var file := FileAccess.open(DATA_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Falha ao salvar governanca: " + error_string(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify(data))
    file.close()
    return true

func role_for(uid: String) -> String:
    if not founder_google_uid.is_empty() and uid == founder_google_uid: return "adm_lider"
    if data.get("suspended_admins", {}).has(uid): return "jogador"
    return str(data.get("roles", {}).get(uid, "jogador"))

func is_founder(uid: String) -> bool:
    return not founder_google_uid.is_empty() and uid == founder_google_uid

func grant_role(actor_uid: String, target_uid: String, role: String) -> bool:
    if not is_founder(actor_uid) or target_uid.is_empty() or target_uid == founder_google_uid or role not in VALID_ROLES: return false
    data["suspended_admins"].erase(target_uid)
    data["roles"][target_uid] = role
    if not _save_data(): return false
    _audit(actor_uid, "grant_role", target_uid, {"role": role})
    return true

func revoke_role(actor_uid: String, target_uid: String, reason: String) -> bool:
    if not is_founder(actor_uid) or target_uid.is_empty() or target_uid == founder_google_uid or not data["roles"].has(target_uid): return false
    data["roles"].erase(target_uid)
    data["suspended_admins"].erase(target_uid)
    if not _save_data(): return false
    _audit(actor_uid, "revoke_role", target_uid, {"reason": reason})
    return true

func punish_admin(actor_uid: String, target_uid: String, action: String, reason: String) -> bool:
    if not is_founder(actor_uid) or target_uid.is_empty() or target_uid == founder_google_uid: return false
    if action == "rebaixar": return revoke_role(actor_uid, target_uid, reason)
    if action not in ["suspender", "remover"]: return false
    data["roles"].erase(target_uid)
    if action == "suspender":
        data["suspended_admins"][target_uid] = {"reason": reason, "by": actor_uid, "time": Time.get_unix_time_from_system()}
    else:
        data["suspended_admins"].erase(target_uid)
    if not _save_data(): return false
    _audit(actor_uid, action + "_admin", target_uid, {"reason": reason})
    return true

func ban_account(actor_uid: String, target_uid: String, reason: String, duration_seconds: int = 0) -> bool:
    if role_for(actor_uid) not in ["adm_lider", "adm_geral"] or target_uid.is_empty() or target_uid == founder_google_uid: return false
    data["banned_accounts"][target_uid] = {"reason": reason, "by": actor_uid, "time": Time.get_unix_time_from_system(), "duration": maxi(0, duration_seconds)}
    if not _save_data(): return false
    # Se a conta estiver online, aplica o banimento imediatamente.
    if multiplayer.multiplayer_peer != null and multiplayer.is_server():
        for peer_variant in RPNetwork.account_names.keys():
            var peer_id := int(peer_variant)
            if str(RPNetwork.account_names[peer_variant]) == target_uid:
                multiplayer.multiplayer_peer.disconnect_peer(peer_id)
    _audit(actor_uid, "ban_account", target_uid, {"reason": reason, "duration": duration_seconds})
    return true

func ban_ip(actor_uid: String, ip: String, reason: String, duration_seconds: int = 0) -> bool:
    if role_for(actor_uid) not in ["adm_lider", "adm_geral"] or ip.is_empty(): return false
    data["banned_ips"][ip] = {"reason": reason, "by": actor_uid, "time": Time.get_unix_time_from_system(), "duration": maxi(0, duration_seconds)}
    if not _save_data(): return false
    # Também encerra sessões atuais que usam o IP bloqueado.
    if multiplayer.multiplayer_peer != null and multiplayer.is_server():
        for peer_variant in RPNetwork.peer_names.keys():
            var peer_id := int(peer_variant)
            if peer_id <= 1:
                continue
            if multiplayer.multiplayer_peer.get_peer_address(peer_id) == ip:
                multiplayer.multiplayer_peer.disconnect_peer(peer_id)
    _audit(actor_uid, "ban_ip", ip, {"reason": reason, "duration": duration_seconds})
    return true

func is_account_banned(uid: String) -> bool:
    return _ban_is_active(data.get("banned_accounts", {}).get(uid, {}))

func is_ip_banned(ip: String) -> bool:
    return _ban_is_active(data.get("banned_ips", {}).get(ip, {}))

func _ban_is_active(record: Dictionary) -> bool:
    if record.is_empty(): return false
    var duration := int(record.get("duration", 0))
    return duration == 0 or Time.get_unix_time_from_system() < int(record.get("time", 0)) + duration

func audit_entries(limit: int = 100) -> Array:
    var entries: Array = []
    if not FileAccess.file_exists(AUDIT_PATH): return entries
    var file := FileAccess.open(AUDIT_PATH, FileAccess.READ)
    if file == null: return entries
    while not file.eof_reached():
        var parsed: Variant = JSON.parse_string(file.get_line())
        if typeof(parsed) == TYPE_DICTIONARY: entries.append(parsed)
    file.close()
    entries.reverse()
    return entries.slice(0, clampi(limit, 1, 500))

func _audit(actor_uid: String, action: String, target: String, details: Dictionary) -> void:
    var file := FileAccess.open(AUDIT_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(AUDIT_PATH) else FileAccess.WRITE)
    if file == null:
        push_error("Falha ao gravar auditoria administrativa.")
        return
    file.seek_end()
    file.store_line(JSON.stringify({"time": Time.get_unix_time_from_system(), "actor": actor_uid, "actor_role": role_for(actor_uid), "action": action, "target": target, "details": details}))
    file.close()
