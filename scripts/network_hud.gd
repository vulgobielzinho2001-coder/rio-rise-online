extends CanvasLayer

var panel: PanelContainer
var status_label: Label
var chat_log: RichTextLabel
var name_input: LineEdit
var address_input: LineEdit
var chat_input: LineEdit
var password_input: LineEdit
var account_input: LineEdit

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)
    var open_button := Button.new()
    open_button.text = "ONLINE"
    open_button.position = Vector2(22, 158)
    open_button.custom_minimum_size = Vector2(112, 48)
    open_button.pressed.connect(_toggle_panel)
    root.add_child(open_button)
    panel = PanelContainer.new()
    panel.position = Vector2(22, 212)
    panel.custom_minimum_size = Vector2(330, 390)
    panel.visible = false
    root.add_child(panel)
    var layout := VBoxContainer.new()
    panel.add_child(layout)
    var heading := Label.new()
    heading.text = "RIO RISE ONLINE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(heading)
    status_label = Label.new()
    status_label.text = RPNetwork.network_status
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(status_label)
    name_input = LineEdit.new()
    name_input.placeholder_text = "Nome do jogador"
    name_input.text = "Jogador"
    layout.add_child(name_input)
    account_input = LineEdit.new()
    account_input.placeholder_text = "Usuário da conta (3-18 letras/números/_)"
    layout.add_child(account_input)
    password_input = LineEdit.new()
    password_input.placeholder_text = "Senha (mínimo 6 caracteres)"
    password_input.secret = true
    layout.add_child(password_input)
    address_input = LineEdit.new()
    address_input.placeholder_text = "IP do servidor"
    address_input.text = "127.0.0.1"
    layout.add_child(address_input)
    var host_button := Button.new()
    host_button.text = "CRIAR SERVIDOR"
    host_button.pressed.connect(_host)
    layout.add_child(host_button)
    var join_button := Button.new()
    join_button.text = "CONECTAR"
    join_button.pressed.connect(_join)
    layout.add_child(join_button)
    var login_button := Button.new()
    login_button.text = "ENTRAR NA CONTA"
    login_button.pressed.connect(func(): RPNetwork.request_account_auth("login", account_input.text, password_input.text))
    layout.add_child(login_button)
    var register_button := Button.new()
    register_button.text = "CRIAR CONTA"
    register_button.pressed.connect(func(): RPNetwork.request_account_auth("register", account_input.text, password_input.text))
    layout.add_child(register_button)
    var disconnect_button := Button.new()
    disconnect_button.text = "DESCONECTAR"
    disconnect_button.pressed.connect(RPNetwork.disconnect_game)
    layout.add_child(disconnect_button)
    var chat_title := Label.new()
    chat_title.text = "CHAT ONLINE"
    layout.add_child(chat_title)
    chat_log = RichTextLabel.new()
    chat_log.custom_minimum_size = Vector2(300, 105)
    chat_log.scroll_following = true
    layout.add_child(chat_log)
    chat_input = LineEdit.new()
    chat_input.placeholder_text = "Escreva uma mensagem..."
    chat_input.text_submitted.connect(_send_chat)
    layout.add_child(chat_input)
    var send_button := Button.new()
    send_button.text = "ENVIAR MENSAGEM"
    send_button.pressed.connect(func(): _send_chat(chat_input.text))
    layout.add_child(send_button)
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): panel.visible = false)
    layout.add_child(close_button)
    RPNetwork.status_changed.connect(_on_status_changed)
    RPNetwork.chat_received.connect(_on_chat_received)

func _toggle_panel() -> void:
    panel.visible = not panel.visible

func _host() -> void:
    RPNetwork.host_game(name_input.text)

func _join() -> void:
    RPNetwork.join_game(address_input.text, name_input.text)

func _send_chat(message: String) -> void:
    RPNetwork.send_chat(message)
    chat_input.clear()

func _on_status_changed(message: String) -> void:
    status_label.text = message

func _on_chat_received(message: String) -> void:
    chat_log.append_text(message + "\n")
