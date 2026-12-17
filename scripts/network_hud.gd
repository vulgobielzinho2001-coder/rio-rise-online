extends CanvasLayer

const LOCAL_ACCOUNTS_PATH := "user://rio_rise_local_test_accounts.json"
var local_accounts: Dictionary = {}
var selected_account := ""
var root_control: Control
var panel: PanelContainer
var layout: VBoxContainer
var status_label: Label
var account_input: LineEdit
var character_input: LineEdit

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().paused = true
    _load_local_accounts()
    root_control = Control.new()
    root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_control.mouse_filter = Control.MOUSE_FILTER_STOP
    root_control.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(root_control)

    var backdrop := ColorRect.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.color = Color(0.015, 0.025, 0.045, 0.97)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    root_control.add_child(backdrop)

    panel = PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-205, -220)
    panel.custom_minimum_size = Vector2(410, 440)
    panel.size = Vector2(410, 440)
    panel.process_mode = Node.PROCESS_MODE_ALWAYS
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.055, 0.08, 1.0)
    style.border_color = Color(0.12, 0.48, 0.62, 1.0)
    style.set_border_width_all(2)
    style.set_corner_radius_all(18)
    style.content_margin_left = 22
    style.content_margin_right = 22
    style.content_margin_top = 20
    style.content_margin_bottom = 20
    panel.add_theme_stylebox_override("panel", style)
    root_control.add_child(panel)

    layout = VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    panel.add_child(layout)
    _show_account_screen()

func _load_local_accounts() -> void:
    local_accounts.clear()
    if not FileAccess.file_exists(LOCAL_ACCOUNTS_PATH):
        return
    var file := FileAccess.open(LOCAL_ACCOUNTS_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) == TYPE_DICTIONARY:
        local_accounts = parsed

func _save_local_accounts() -> bool:
    var file := FileAccess.open(LOCAL_ACCOUNTS_PATH, FileAccess.WRITE)
    if file == null:
        _set_status("Não foi possível salvar a conta neste aparelho.")
        return false
    file.store_string(JSON.stringify(local_accounts))
    file.close()
    return true

func _clear_layout() -> void:
    for child in layout.get_children():
        child.queue_free()
    status_label = null
    account_input = null
    character_input = null

func _show_account_screen() -> void:
    _clear_layout()
    _add_heading("RIO RISE ONLINE", "Entre como convidado ou acesse uma conta já existente.")
    var note := Label.new()
    note.text = "MODO DE TESTE OFFLINE\nOs dados ficam salvos somente neste aparelho. Login Google e multiplayer online ainda não estão ativos."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 13)
    note.add_theme_color_override("font_color", Color(0.85, 0.78, 0.55))
    layout.add_child(note)

    account_input = LineEdit.new()
    account_input.placeholder_text = "Nome da conta (3 a 18 letras/números)"
    account_input.custom_minimum_size.y = 48
    account_input.max_length = 18
    layout.add_child(account_input)

    var create_button := Button.new()
    create_button.text = "JOGAR COMO CONVIDADO"
    create_button.custom_minimum_size.y = 50
    create_button.pressed.connect(_enter_as_guest)
    layout.add_child(create_button)

    var login_button := Button.new()
    login_button.text = "ENTRAR EM CONTA EXISTENTE"
    login_button.custom_minimum_size.y = 46
    login_button.pressed.connect(_continue_local_account)
    layout.add_child(login_button)

    _add_status("A criação de contas está temporariamente desativada. Entre como convidado para criar seu personagem e jogar.")

func _enter_as_guest() -> void:
    # A criação de contas fica temporariamente fora da tela.
    # O modo convidado cria um perfil local simples para não bloquear a entrada no jogo.
    selected_account = "convidado_" + str(Time.get_unix_time_from_system())
    local_accounts[selected_account] = {"character_name": ""}
    if not _save_local_accounts():
        local_accounts.erase(selected_account)
        return
    _show_character_screen()

func _create_local_account() -> void:
    var account_name := account_input.text.strip_edges().to_lower() if is_instance_valid(account_input) else ""
    if account_name.length() < 3 or account_name.length() > 18:
        _set_status("A conta precisa ter de 3 a 18 caracteres.")
        return
    for character in account_name:
        var code := character.unicode_at(0)
        if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 122) or code == 95):
            _set_status("Use somente letras sem acento, números ou underline.")
            return
    if local_accounts.has(account_name):
        _set_status("Essa conta já existe neste aparelho. Use Entrar em conta existente.")
        return
    local_accounts[account_name] = {"character_name": ""}
    if not _save_local_accounts():
        local_accounts.erase(account_name)
        return
    selected_account = account_name
    _show_character_screen()

func _continue_local_account() -> void:
    var account_name := account_input.text.strip_edges().to_lower() if is_instance_valid(account_input) else ""
    if not local_accounts.has(account_name):
        _set_status("Conta não encontrada neste aparelho. Entre como convidado enquanto a criação de contas está desativada.")
        return
    selected_account = account_name
    var record: Dictionary = local_accounts.get(selected_account, {})
    if str(record.get("character_name", "")).is_empty():
        _show_character_screen()
    else:
        _enter_city(str(record.get("character_name", "")))

func _show_character_screen() -> void:
    _clear_layout()
    _add_heading("CRIAR PERSONAGEM", "Conta: " + selected_account)
    var note := Label.new()
    note.text = "Escolha o nome que aparecerá dentro da cidade."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(note)

    character_input = LineEdit.new()
    character_input.placeholder_text = "Nome do personagem (3 a 20 caracteres)"
    character_input.custom_minimum_size.y = 48
    character_input.max_length = 20
    layout.add_child(character_input)

    var create_button := Button.new()
    create_button.text = "CRIAR PERSONAGEM E ENTRAR"
    create_button.custom_minimum_size.y = 52
    create_button.pressed.connect(_create_character)
    layout.add_child(create_button)

    var back_button := Button.new()
    back_button.text = "VOLTAR"
    back_button.pressed.connect(_show_account_screen)
    layout.add_child(back_button)
    _add_status("A cidade será aberta depois que o personagem for criado.")

func _create_character() -> void:
    var name := character_input.text.strip_edges() if is_instance_valid(character_input) else ""
    if name.length() < 3 or name.length() > 20:
        _set_status("O nome do personagem precisa ter de 3 a 20 caracteres.")
        return
    if not local_accounts.has(selected_account):
        _set_status("Conta de teste não encontrada. Volte e crie a conta novamente.")
        return
    var record: Dictionary = local_accounts[selected_account]
    record["character_name"] = name
    local_accounts[selected_account] = record
    if not _save_local_accounts():
        return
    _enter_city(name)

func _enter_city(name: String) -> void:
    RPState.set_active_account(selected_account)
    RPState.character_name = name
    RPNetwork.player_name = name
    RPNetwork.network_status = "Modo de teste offline — " + name
    get_tree().paused = false
    queue_free()

func _add_heading(title_text: String, subtitle_text: String) -> void:
    var heading := Label.new()
    heading.text = title_text
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 25)
    heading.add_theme_color_override("font_color", Color(0.45, 0.86, 1.0))
    layout.add_child(heading)
    var subtitle := Label.new()
    subtitle.text = subtitle_text
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_font_size_override("font_size", 14)
    layout.add_child(subtitle)

func _add_status(message: String) -> void:
    status_label = Label.new()
    status_label.text = message
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", Color(0.72, 0.84, 0.92))
    layout.add_child(status_label)

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
