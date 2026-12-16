extends CanvasLayer
var panel: PanelContainer
var layout: VBoxContainer
var status_label: Label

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
    root.add_child(panel)
    layout = VBoxContainer.new()
    layout.add_theme_constant_override("separation", 14)
    panel.add_child(layout)
    _show_google_screen()

func _show_google_screen() -> void:
    _clear_layout()
    _add_heading("RIO RISE ONLINE", "Entre com sua conta Google.")
    var button := Button.new()
    button.text = "CONTINUAR COM GOOGLE"
    button.custom_minimum_size.y = 54
    button.focus_mode = Control.FOCUS_NONE
    button.pressed.connect(_start_google_sign_in)
    layout.add_child(button)
    _add_status("A autenticação Google ainda depende da configuração do Firebase e do servidor seguro. Não existe cadastro por senha nesta tela.")
    var note := Label.new()
    note.text = "Fluxo: Google → criar personagem → entrar na cidade."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size", 13)
    layout.add_child(note)

func _start_google_sign_in() -> void:
    RPNetwork.begin_google_sign_in()
    _set_status(RPNetwork.network_status)

func _clear_layout() -> void:
    for child in layout.get_children(): child.queue_free()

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
    if is_instance_valid(status_label): status_label.text = message
