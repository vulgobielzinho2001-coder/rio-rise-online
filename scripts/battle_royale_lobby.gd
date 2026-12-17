extends CanvasLayer

const SETTINGS_PATH := "user://vayron_settings.cfg"

var settings := {
	"graphics_scale": 0.8,
	"max_fps": 30,
	"master_volume": 80.0,
	"mode": "Solo"
}

var root_ui: Control
var main_panel: PanelContainer
var page_content: VBoxContainer
var reopen_button: Button
var selected_mode := "Solo"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	selected_mode = str(settings.get("mode", "Solo"))
	_apply_settings()
	_build_interface()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		for key in settings.keys():
			settings[key] = config.get_value("settings", key, settings[key])


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in settings.keys():
		config.set_value("settings", key, settings[key])
	config.save(SETTINGS_PATH)


func _apply_settings() -> void:
	var scale_value := clampf(float(settings.get("graphics_scale", 0.8)), 0.65, 1.0)
	get_viewport().scaling_3d_scale = scale_value
	Engine.max_fps = int(settings.get("max_fps", 30))
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		var volume := clampf(float(settings.get("master_volume", 80.0)), 0.0, 100.0)
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(volume / 100.0, 0.001)))


func _build_interface() -> void:
	root_ui = Control.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ui)

	main_panel = PanelContainer.new()
	main_panel.anchor_left = 0.04
	main_panel.anchor_top = 0.045
	main_panel.anchor_right = 0.96
	main_panel.anchor_bottom = 0.955
	main_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.055, 0.085, 0.96)))
	root_ui.add_child(main_panel)

	var outer_margin := MarginContainer.new()
	outer_margin.add_theme_constant_override("margin_left", 18)
	outer_margin.add_theme_constant_override("margin_top", 14)
	outer_margin.add_theme_constant_override("margin_right", 18)
	outer_margin.add_theme_constant_override("margin_bottom", 14)
	main_panel.add_child(outer_margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	outer_margin.add_child(layout)

	var title := Label.new()
	title.text = "VAYRON ROYALE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "BATTLE ROYALE  •  SOBREVIVA. EVOLUA. CONQUISTE."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9))
	layout.add_child(subtitle)

	var separator := HSeparator.new()
	layout.add_child(separator)

	page_content = VBoxContainer.new()
	page_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation", 8)
	layout.add_child(page_content)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	layout.add_child(nav)
	_add_button(nav, "INÍCIO", _show_lobby_page, true)
	_add_button(nav, "PATENTE", _show_rank_page, false)
	_add_button(nav, "CONFIG.", _show_settings_page, false)

	reopen_button = Button.new()
	reopen_button.text = "ABRIR LOBBY"
	reopen_button.anchor_left = 1.0
	reopen_button.anchor_top = 1.0
	reopen_button.anchor_right = 1.0
	reopen_button.anchor_bottom = 1.0
	reopen_button.offset_left = -150
	reopen_button.offset_top = -58
	reopen_button.offset_right = -12
	reopen_button.offset_bottom = -12
	reopen_button.visible = false
	reopen_button.mouse_filter = Control.MOUSE_FILTER_STOP
	reopen_button.pressed.connect(_open_lobby)
	root_ui.add_child(reopen_button)

	_show_lobby_page()


func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.12, 0.48, 0.72, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _add_button(parent: Node, label_text: String, callback: Callable, emphasized: bool) -> Button:
	var button := Button.new()
	button.text = label_text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override("font_size", 14)
	if emphasized:
		button.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _clear_page() -> void:
	for child in page_content.get_children():
		child.queue_free()


func _add_heading(text_value: String) -> void:
	var heading := Label.new()
	heading.text = text_value
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	page_content.add_child(heading)


func _add_body_text(text_value: String) -> void:
	var body := Label.new()
	body.text = text_value
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", Color(0.75, 0.82, 0.9))
	page_content.add_child(body)


func _show_lobby_page() -> void:
	_clear_page()
	_add_heading("LOBBY PRINCIPAL")
	_add_body_text("Escolha seu estilo de partida. O mapa atual continua preservado enquanto os sistemas de partida são construídos.")
	var profile_box := PanelContainer.new()
	profile_box.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.11, 0.16, 0.95)))
	page_content.add_child(profile_box)
	var profile_row := HBoxContainer.new()
	profile_box.add_child(profile_row)
	var profile_label := Label.new()
	profile_label.text = "JOGADOR\nRecruta VAYRON"
	profile_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_row.add_child(profile_label)
	var rank_label := Label.new()
	var progression := get_parent().get_node_or_null("BattleRoyaleProgression")
\tif progression != null:
\t\tvar current_profile: Dictionary = progression.get_profile("local_player")
\t\trank_label.text = str(current_profile.get("rank_name", "Bronze")).to_upper() + "\\n" + str(current_profile.get("rank_points", 0)) + " PONTOS"
\telse:
\t\trank_label.text = "BRONZE\\nTEMPORADA 1"
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank_label.add_theme_color_override("font_color", Color(0.85, 0.68, 0.42))
	profile_row.add_child(rank_label)

	_add_heading("MODO DE JOGO")
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	page_content.add_child(modes)
	for mode_name in ["Solo", "Dupla", "Esquadrão"]:
		var mode_button := Button.new()
		mode_button.text = mode_name
		mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode_button.custom_minimum_size = Vector2(0, 44)
		mode_button.toggle_mode = true
		mode_button.button_pressed = selected_mode == mode_name
		mode_button.pressed.connect(_select_mode.bind(mode_name))
		modes.add_child(mode_button)

	_add_body_text("Partidas online, equipes e busca automática ainda não estão conectadas. Esta tela é a base do lobby; por enquanto você pode entrar no mapa preservado para explorar.")
	var enter_button := _add_button(page_content, "ENTRAR NO MAPA", _enter_map, true)
	enter_button.custom_minimum_size = Vector2(0, 54)
	var status := Label.new()
	status.text = "NOVA AURORA  •  VALE VERDE  •  EVENTOS CLIMÁTICOS PRESERVADOS"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 10)
	status.add_theme_color_override("font_color", Color(0.5, 0.75, 0.9))
	page_content.add_child(status)


func _select_mode(mode_name: String) -> void:
	selected_mode = mode_name
	settings["mode"] = mode_name
	_save_settings()
	_show_lobby_page()


func _show_rank_page() -> void:
	_clear_page()
	_add_heading("PATENTE E PROGRESSÃO")
	var progression := get_parent().get_node_or_null("BattleRoyaleProgression")
	if progression == null:
		_add_body_text("Sistema de patente ainda não foi carregado.")
		return
	var profile: Dictionary = progression.get_profile("local_player")
	_add_body_text("PATENTE ATUAL: " + str(profile.get("rank_name", "Bronze")))
	_add_body_text("PONTOS: " + str(profile.get("rank_points", 0)))
	_add_body_text("PARTIDAS: " + str(profile.get("matches", 0)))
	_add_body_text("VITÓRIAS: " + str(profile.get("wins", 0)))
	_add_body_text("ELIMINAÇÕES: " + str(profile.get("eliminations", 0)))
\t_add_body_text("TOP 10: " + str(profile.get("top_ten", 0)))
\t_add_body_text("FALTAM " + str(progression.get_points_to_next_rank(int(profile.get("rank_points", 0)))) + " PONTOS PARA A PRÓXIMA PATENTE")
	_add_body_text("A pontuação já tem uma base local. Resultado online, temporadas sincronizadas e ranking global dependem do futuro servidor.")


func _show_settings_page() -> void:
	_clear_page()
	_add_heading("CONFIGURAÇÕES")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 12)
	scroll.add_child(options)

	_add_setting_heading(options, "GRÁFICOS")
	_add_option(options, "Qualidade visual", ["Leve", "Padrão"], 0 if float(settings["graphics_scale"]) < 0.9 else 1, _on_graphics_selected)
	_add_option(options, "Limite de FPS", ["30 FPS", "60 FPS"], 0 if int(settings["max_fps"]) <= 30 else 1, _on_fps_selected)
	_add_setting_heading(options, "ÁUDIO")
	_add_slider(options, "Volume geral", 0.0, 100.0, float(settings["master_volume"]), _on_volume_changed)
	_add_body_to(options, "As opções gráficas e o volume geral são aplicados e salvos neste aparelho.")


func _add_setting_heading(parent: Node, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", Color(0.4, 0.78, 1.0))
	label.add_theme_font_size_override("font_size", 16)
	parent.add_child(label)


func _add_body_to(parent: Node, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.72, 0.8, 0.88))
	parent.add_child(label)


func _add_option(parent: Node, label_text: String, choices: Array, selected: int, callback: Callable) -> void:
	var row := VBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	row.add_child(label)
	var picker := OptionButton.new()
	for choice in choices:
		picker.add_item(str(choice))
	picker.select(clampi(selected, 0, choices.size() - 1))
	picker.item_selected.connect(callback)
	row.add_child(picker)


func _add_slider(parent: Node, label_text: String, min_value: float, max_value: float, current: float, callback: Callable) -> void:
	var row := VBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text + ": " + str(roundi(current)) + "%"
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 1.0
	slider.value = current
	slider.value_changed.connect(func(value: float) -> void:
		label.text = label_text + ": " + str(roundi(value)) + "%"
		callback.call(value)
	)
	row.add_child(slider)


func _on_graphics_selected(index: int) -> void:
	settings["graphics_scale"] = 0.8 if index == 0 else 1.0
	_apply_settings()
	_save_settings()


func _on_fps_selected(index: int) -> void:
	settings["max_fps"] = 30 if index == 0 else 60
	_apply_settings()
	_save_settings()


func _on_volume_changed(value: float) -> void:
	settings["master_volume"] = value
	_apply_settings()
	_save_settings()


func _enter_map() -> void:
	main_panel.visible = false
	reopen_button.visible = true


func _open_lobby() -> void:
	main_panel.visible = true
	reopen_button.visible = false
	_show_lobby_page()
