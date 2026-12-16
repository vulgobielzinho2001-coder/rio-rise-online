extends CanvasLayer

const ACCOUNT_PATH := "user://rio_rise_accounts.json"
var panel: PanelContainer
var layout: VBoxContainer
var status_label: Label
var account_input: LineEdit
var password_input: LineEdit
var character_name_input: LineEdit
var style_option: OptionButton
var current_username := ""
var accounts: Dictionary = {}

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().paused = true
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    root.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(root)

    var backdrop := ColorRect.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.color = Color(0.015, 0.025, 0.045, 0.97)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(backdrop)

    panel = PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-205, -260)
    panel.custom_minimum_size = Vector2(410, 520)
    panel.size = Vector2(410, 520)
    panel.process_mode = Node.PROCESS_MODE_ALWAYS
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.035, 0.055, 0.08, 1.0)
    panel_style.border_color = Color(0.12, 0.48, 0.62, 1.0)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 22
    panel_style.content_margin_right = 22
    panel_style.content_margin_top = 20
    panel_style.content_margin_bottom = 20
    panel.add_theme_stylebox_override("panel", panel_style)
    root.add_child(panel)

    layout = VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    panel.add_child(layout)
    _show_account_screen()

func _show_account_screen() -> void:
    _clear_layout()
    _add_heading("RIO RISE ONLINE", "Entre ou crie sua conta para começar.")
    account_input = LineEdit.new()
    account_input.placeholder_text = "Usuário (3 a 18 letras, números ou _)"
    account_input.custom_minimum_size.y = 48
    layout.add_child(account_input)
    password_input = LineEdit.new()
    password_input.placeholder_text = "Senha (mínimo 6 caracteres)"
    password_input.secret = true
    password_input.custom_minimum_size.y = 48
    layout.add_child(password_input)
    _add_button("CRIAR CONTA", _register_account)
    _add_button("ENTRAR NA CONTA", _login_account)
    _add_status("Primeiro crie sua conta. Depois escolha o nome do personagem.")
    var note := Label.new()
    note.text = "Conta local deste aparelho • sem criação manual de servidor"
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size", 12)
    note.add_theme_color_override("font_color", Color(0.65, 0.72, 0.80))
    layout.add_child(note)

func _show_character_screen() -> void:
    _clear_layout()
    _add_heading("SEU PERSONAGEM", "Conta: " + current_username)
    var record: Dictionary = accounts.get(current_username, {})
    var character: Dictionary = record.get("character", {})
    if not character.is_empty():
        var current := Label.new()
        current.text = "Personagem salvo: " + str(character.get("name", ""))
        current.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        current.add_theme_font_size_override("font_size", 18)
        layout.add_child(current)
        _add_button("ENTRAR NA CIDADE", _enter_game)
        _add_button("EDITAR PERSONAGEM", _build_character_form)
    else:
        _build_character_form()
    _add_status("Depois de entrar, seu progresso fica salvo nesta conta.")

func _build_character_form() -> void:
    _clear_layout()
    _add_heading("CRIAR PERSONAGEM", "Escolha como seu personagem será identificado.")
    character_name_input = LineEdit.new()
    character_name_input.placeholder_text = "Nome do personagem (ex.: João Silva)"
    character_name_input.custom_minimum_size.y = 48
    var existing: Dictionary = accounts.get(current_username, {}).get("character", {})
    character_name_input.text = str(existing.get("name", ""))
    layout.add_child(character_name_input)
    style_option = OptionButton.new()
    style_option.custom_minimum_size.y = 46
    style_option.add_item("Estilo urbano")
    style_option.add_item("Estilo casual")
    style_option.add_item("Estilo social")
    var saved_style := str(existing.get("style", "Estilo casual"))
    for i in range(style_option.item_count):
        if style_option.get_item_text(i) == saved_style:
            style_option.select(i)
    layout.add_child(style_option)
    _add_button("SALVAR PERSONAGEM", _save_character)
    _add_button("VOLTAR", _show_character_screen)
    _add_status("O nome será usado para identificar seu personagem.")

func _register_account() -> void:
    var username := account_input.text.strip_edges().to_lower()
    var password := password_input.text
    if not _valid_username(username) or password.length() < 6 or password.length() > 64:
        _set_status("Usuário: 3-18 caracteres (letras, números, _). Senha: 6-64 caracteres.")
        return
    accounts = _load_accounts()
    if accounts.has(username):
        _set_status("Esse usuário já existe. Entre na conta.")
        return
    var salt := Crypto.new().generate_random_bytes(16).hex_encode()
    accounts[username] = {
        "salt": salt,
        "password_hash": (salt + password).sha256_text(),
        "character": {}
    }
    if not _save_accounts():
        _set_status("Não foi possível salvar a conta neste aparelho.")
        return
    current_username = username
    RPState.set_active_account(current_username)
    _show_character_screen()

func _login_account() -> void:
    var username := account_input.text.strip_edges().to_lower()
    var password := password_input.text
    accounts = _load_accounts()
    if not accounts.has(username):
        _set_status("Conta não encontrada neste aparelho. Crie uma conta primeiro.")
        return
    var record: Dictionary = accounts[username]
    var salt := str(record.get("salt", ""))
    if salt.is_empty() or str(record.get("password_hash", "")) != (salt + password).sha256_text():
        _set_status("Senha incorreta.")
        return
    current_username = username
    RPState.set_active_account(current_username)
    _show_character_screen()

func _save_character() -> void:
    var character_name := character_name_input.text.strip_edges()
    if character_name.length() < 3 or character_name.length() > 24:
        _set_status("O nome do personagem precisa ter de 3 a 24 caracteres.")
        return
    if not accounts.has(current_username):
        _set_status("Conta não encontrada. Entre novamente.")
        return
    var style_name := style_option.get_item_text(style_option.selected)
    accounts[current_username]["character"] = {"name": character_name, "style": style_name}
    if not _save_accounts():
        _set_status("Não foi possível salvar o personagem.")
        return
    _show_character_screen()

func _enter_game() -> void:
    var record: Dictionary = accounts.get(current_username, {})
    var character: Dictionary = record.get("character", {})
    if character.is_empty():
        _set_status("Crie seu personagem antes de entrar na cidade.")
        return
    RPState.set_active_account(current_username)
    RPState.character_name = str(character.get("name", ""))
    RPState.character_style = str(character.get("style", "Estilo casual"))
    RPState.save_game()
    visible = false
    get_tree().paused = false

func _valid_username(value: String) -> bool:
    if value.length() < 3 or value.length() > 18:
        return false
    for character in value:
        var code := character.unicode_at(0)
        if not ((code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 95):
            return false
    return true

func _load_accounts() -> Dictionary:
    if not FileAccess.file_exists(ACCOUNT_PATH):
        return {}
    var file := FileAccess.open(ACCOUNT_PATH, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _save_accounts() -> bool:
    var file := FileAccess.open(ACCOUNT_PATH, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(accounts))
    file.close()
    return true

func _clear_layout() -> void:
    for child in layout.get_children():
        child.queue_free()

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

func _add_button(caption: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 48
    button.focus_mode = Control.FOCUS_NONE
    button.pressed.connect(callback)
    layout.add_child(button)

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
