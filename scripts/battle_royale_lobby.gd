extends CanvasLayer

const SETTINGS_PATH := "user://vayron_settings.cfg"

var settings := {
	"graphics_scale": 0.8,
	"max_fps": 30,
	"master_volume": 80.0,
	"mode": "Solo"
}

var root_ui: Control
var lobby_ui: Control
var page_panel: PanelContainer
var page_content: VBoxContainer
var reopen_button: Button
var selected_mode := "Solo"
var mode_buttons: Dictionary = {}
var game_controls: Array[CanvasLayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_load_settings()
	selected_mode = str(settings.get("mode", "Solo"))
	_apply_settings()
	_set_game_hud_visible(false)
	_build_interface()


func _set_game_hud_visible(is_visible: bool) -> void:
	var character := get_tree().get_first_node_in_group("weather_test_controller")
	if character == null:
		return
	for node_name in ["ControlesVoo", "WeatherTestAdminPanel"]:
		var hud := character.get_node_or_null(node_name)
		if hud is CanvasLayer:
			hud.visible = is_visible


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
	get_viewport().scaling_3d_scale = clampf(float(settings.get("graphics_scale", 0.8)), 0.65, 1.0)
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

	# Mantém o cenário 3D visível atrás da interface, em vez de escondê-lo
	# dentro de um painel opaco.
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.012, 0.022, 0.038, 0.16)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(shade)

	lobby_ui = Control.new()
	lobby_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_ui.mouse_filter = Control.MOUSE_FILTER_PASS
	root_ui.add_child(lobby_ui)

	_build_header()
	_build_side_cards()
	_build_bottom_bar()
	_build_page_panel()
	_build_reopen_button()


func _panel_style(color: Color, border: Color = Color(0.25, 0.72, 0.96, 0.75), radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style


func _make_panel(parent: Control, anchors: Vector4, offsets: Vector4, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchors.x
	panel.anchor_top = anchors.y
	panel.anchor_right = anchors.z
	panel.anchor_bottom = anchors.w
	panel.offset_left = offsets.x
	panel.offset_top = offsets.y
	panel.offset_right = offsets.z
	panel.offset_bottom = offsets.w
	panel.add_theme_stylebox_override("panel", _panel_style(color))
	parent.add_child(panel)
	return panel


func _label(parent: Node, value: String, size: int, color: Color, centered := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(parent: Node, caption: String, callback: Callable, accent := false, min_height := 42) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14 if not accent else 18)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := _panel_style(Color(0.045, 0.10, 0.16, 0.96), Color(0.18, 0.52, 0.72, 0.8), 8)
	var hover := _panel_style(Color(0.08, 0.22, 0.32, 0.98), Color(0.35, 0.82, 1.0, 1.0), 8)
	var pressed := _panel_style(Color(0.12, 0.30, 0.42, 1.0), Color(0.55, 0.88, 1.0, 1.0), 8)
	if accent:
		normal = _panel_style(Color(0.78, 0.31, 0.08, 1.0), Color(1.0, 0.73, 0.30, 1.0), 10)
		hover = _panel_style(Color(0.96, 0.43, 0.10, 1.0), Color(1.0, 0.86, 0.50, 1.0), 10)
		pressed = _panel_style(Color(0.60, 0.22, 0.06, 1.0), Color(1.0, 0.73, 0.30, 1.0), 10)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _build_header() -> void:
	var header := _make_panel(lobby_ui, Vector4(0.025, 0.025, 0.975, 0.14), Vector4(0, 0, 0, 0), Color(0.018, 0.035, 0.055, 0.88))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	header.add_child(row)

	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 0)
	row.add_child(brand)
	_label(brand, "PERFUME SANTOS", 25, Color(0.90, 0.96, 1.0))
	_label(brand, "BATTLE ROYALE  •  TEMPORADA 01", 10, Color(0.35, 0.76, 0.98))

	var profile := VBoxContainer.new()
	profile.add_theme_constant_override("separation", 1)
	row.add_child(profile)
	_label(profile, "JOGADOR", 10, Color(0.55, 0.72, 0.84))
	_label(profile, "RECRUTA PERFUME", 14, Color.WHITE)

	var rank := VBoxContainer.new()
	rank.add_theme_constant_override("separation", 1)
	row.add_child(rank)
	_label(rank, "PATENTE", 10, Color(0.55, 0.72, 0.84))
	var progression := get_parent().get_node_or_null("BattleRoyaleProgression")
	var rank_name := "BRONZE"
	var points := 0
	if progression != null:
		var profile_data: Dictionary = progression.get_profile("local_player")
		rank_name = str(profile_data.get("rank_name", "Bronze")).to_upper()
		points = int(profile_data.get("rank_points", 0))
	_label(rank, rank_name + "  •  " + str(points) + " PTS", 14, Color(1.0, 0.78, 0.40))

	var settings_button := _button(row, "⚙", _show_settings_page, false, 42)
	settings_button.custom_minimum_size.x = 54
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_END


func _build_side_cards() -> void:
	var left := _make_panel(lobby_ui, Vector4(0.025, 0.22, 0.255, 0.70), Vector4(0, 0, 0, 0), Color(0.018, 0.035, 0.055, 0.78))
	var left_column := VBoxContainer.new()
	left_column.add_theme_constant_override("separation", 8)
	left.add_child(left_column)
	_label(left_column, "SUA JORNADA", 15, Color(0.38, 0.80, 1.0))
	_label(left_column, "ENTRE NA ARENA.", 20, Color.WHITE)
	_label(left_column, "Mostre sua habilidade, suba de patente e conquiste seu lugar no topo.", 12, Color(0.73, 0.82, 0.90))
	var line := HSeparator.new()
	left_column.add_child(line)
	_label(left_column, "TEMPORADA 01", 12, Color(1.0, 0.78, 0.40))
	_label(left_column, "Novos desafios estão chegando.", 11, Color(0.72, 0.81, 0.88))
	_button(left_column, "VER PATENTE", _show_rank_page, false, 38)

	var right := _make_panel(lobby_ui, Vector4(0.78, 0.22, 0.975, 0.70), Vector4(0, 0, 0, 0), Color(0.018, 0.035, 0.055, 0.78))
	var right_column := VBoxContainer.new()
	right_column.add_theme_constant_override("separation", 8)
	right.add_child(right_column)
	_label(right_column, "DESTAQUE", 15, Color(0.38, 0.80, 1.0))
	_label(right_column, "PERFUME SANTOS", 17, Color.WHITE)
	_label(right_column, "SOBREVIVA  •  EVOLUA  •  CONQUISTE", 10, Color(1.0, 0.78, 0.40))
	var divider := HSeparator.new()
	right_column.add_child(divider)
	_label(right_column, "CENTRAL DE EVENTOS", 12, Color.WHITE)
	_label(right_column, "Eventos e recompensas serão adicionados às próximas atualizações.", 11, Color(0.72, 0.81, 0.88))
	_label(right_column, "LOJA  •  COLEÇÃO  •  PERSONAGENS", 9, Color(0.40, 0.75, 0.91))


func _build_bottom_bar() -> void:
	var bottom := _make_panel(lobby_ui, Vector4(0.025, 0.76, 0.975, 0.97), Vector4(0, 0, 0, 0), Color(0.012, 0.026, 0.043, 0.94))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(row)

	var mode_box := VBoxContainer.new()
	mode_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_box.add_theme_constant_override("separation", 3)
	row.add_child(mode_box)
	_label(mode_box, "MODO DE JOGO", 10, Color(0.56, 0.74, 0.85))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 5)
	mode_box.add_child(modes)
	for mode_name in ["Solo", "Dupla", "Esquadrão"]:
		var mode_button := Button.new()
		mode_button.text = mode_name.to_upper()
		mode_button.toggle_mode = true
		mode_button.button_pressed = selected_mode == mode_name
		mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode_button.custom_minimum_size = Vector2(0, 38)
		mode_button.add_theme_font_size_override("font_size", 10)
		mode_button.add_theme_stylebox_override("normal", _panel_style(Color(0.045, 0.10, 0.16, 0.96), Color(0.18, 0.52, 0.72, 0.8), 7))
		mode_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.08, 0.28, 0.40, 1.0), Color(0.35, 0.82, 1.0, 1.0), 7))
		mode_button.pressed.connect(_select_mode.bind(mode_name))
		modes.add_child(mode_button)
		mode_buttons[mode_name] = mode_button

	var play_button := _button(row, "TREINO LOCAL", _start_local_training, true, 62)
	play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_button.custom_minimum_size.x = 170

	var online_button := _button(row, "JOGAR ONLINE", _show_online_status, false, 62)
	online_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	online_button.custom_minimum_size.x = 150

	var extras := VBoxContainer.new()
	extras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extras.add_theme_constant_override("separation", 4)
	row.add_child(extras)
	_label(extras, "ACESSO RÁPIDO", 10, Color(0.56, 0.74, 0.85))
	var extra_row := HBoxContainer.new()
	extra_row.add_theme_constant_override("separation", 5)
	extras.add_child(extra_row)
	_button(extra_row, "PATENTE", _show_rank_page, false, 36)
	_button(extra_row, "AJUSTES", _show_settings_page, false, 36)


func _build_page_panel() -> void:
	page_panel = _make_panel(root_ui, Vector4(0.24, 0.16, 0.76, 0.84), Vector4(0, 0, 0, 0), Color(0.015, 0.03, 0.05, 0.98))
	page_panel.visible = false
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	page_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var heading := Label.new()
	heading.text = "CENTRAL PERFUME SANTOS"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color(0.42, 0.82, 1.0))
	top.add_child(heading)
	_button(top, "FECHAR  ✕", _close_page, false, 36)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	page_content = VBoxContainer.new()
	page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation", 8)
	scroll.add_child(page_content)


func _build_reopen_button() -> void:
	reopen_button = _button(root_ui, "VOLTAR AO LOBBY", _open_lobby, false, 44)
	reopen_button.anchor_left = 1.0
	reopen_button.anchor_top = 1.0
	reopen_button.anchor_right = 1.0
	reopen_button.anchor_bottom = 1.0
	reopen_button.offset_left = -190
	reopen_button.offset_top = -62
	reopen_button.offset_right = -14
	reopen_button.offset_bottom = -14
	reopen_button.visible = false
	reopen_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _select_mode(mode_name: String) -> void:
	selected_mode = mode_name
	settings["mode"] = mode_name
	_save_settings()
	var session := get_parent().get_node_or_null("BattleRoyaleSession")
	if session != null:
		session.call("set_mode", mode_name)
	for key in mode_buttons.keys():
		var button: Button = mode_buttons[key]
		button.button_pressed = str(key) == selected_mode


func _clear_page() -> void:
	for child in page_content.get_children():
		child.queue_free()


func _add_page_text(value: String, size := 14, color := Color(0.78, 0.86, 0.93)) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	page_content.add_child(label)


func _show_rank_page() -> void:
	_clear_page()
	_add_page_text("PATENTE E PROGRESSÃO", 20, Color(0.42, 0.82, 1.0))
	var progression := get_parent().get_node_or_null("BattleRoyaleProgression")
	if progression == null:
		_add_page_text("Sistema de patente ainda não foi carregado.")
	else:
		var profile: Dictionary = progression.get_profile("local_player")
		_add_page_text("PATENTE ATUAL: " + str(profile.get("rank_name", "Bronze")).to_upper(), 17, Color(1.0, 0.78, 0.40))
		_add_page_text("PONTOS: " + str(profile.get("rank_points", 0)))
		_add_page_text("PARTIDAS: " + str(profile.get("matches", 0)))
		_add_page_text("VITÓRIAS: " + str(profile.get("wins", 0)))
		_add_page_text("ELIMINAÇÕES: " + str(profile.get("eliminations", 0)))
		_add_page_text("TOP 10: " + str(profile.get("top_ten", 0)))
		_add_page_text("FALTAM " + str(progression.get_points_to_next_rank(int(profile.get("rank_points", 0)))) + " PONTOS PARA A PRÓXIMA PATENTE")
	_add_page_text("A progressão atual é salva neste aparelho. Partidas online, temporadas sincronizadas e ranking global ainda dependem do servidor.")
	page_panel.visible = true


func _show_settings_page() -> void:
	_clear_page()
	_add_page_text("CONFIGURAÇÕES DO JOGO", 20, Color(0.42, 0.82, 1.0))
	_add_page_text("GRÁFICOS", 14, Color(1.0, 0.78, 0.40))
	_add_option("Qualidade visual", ["Leve", "Padrão"], 0 if float(settings["graphics_scale"]) < 0.9 else 1, _on_graphics_selected)
	_add_option("Limite de FPS", ["30 FPS", "60 FPS"], 0 if int(settings["max_fps"]) <= 30 else 1, _on_fps_selected)
	_add_page_text("ÁUDIO", 14, Color(1.0, 0.78, 0.40))
	_add_slider("Volume geral", 0.0, 100.0, float(settings["master_volume"]), _on_volume_changed)
	_add_page_text("As opções gráficas e o volume são aplicados e salvos neste aparelho.")
	page_panel.visible = true


func _add_option(label_text: String, choices: Array, selected: int, callback: Callable) -> void:
	var row := VBoxContainer.new()
	page_content.add_child(row)
	_add_page_text(label_text, 13)
	var picker := OptionButton.new()
	for choice in choices:
		picker.add_item(str(choice))
	picker.select(clampi(selected, 0, choices.size() - 1))
	picker.item_selected.connect(callback)
	row.add_child(picker)


func _add_slider(label_text: String, min_value: float, max_value: float, current: float, callback: Callable) -> void:
	var label := Label.new()
	label.text = label_text + ": " + str(roundi(current)) + "%"
	page_content.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 1.0
	slider.value = current
	slider.value_changed.connect(func(value: float) -> void:
		label.text = label_text + ": " + str(roundi(value)) + "%"
		callback.call(value)
	)
	page_content.add_child(slider)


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


func _close_page() -> void:
	page_panel.visible = false


func _start_local_training() -> void:
	var session := get_parent().get_node_or_null("BattleRoyaleSession")
	if session == null or not bool(session.call("start_local_training")):
		_show_online_status()
		return
	_enter_map()


func _show_online_status() -> void:
	_clear_page()
	_add_page_text("PARTIDAS ONLINE", 20, Color(0.42, 0.82, 1.0))
	_add_page_text("O modo escolhido é: " + selected_mode.to_upper(), 15, Color(1.0, 0.78, 0.40))
	_add_page_text("O PERFUME SANTOS ainda não possui servidor autoritativo, contas conectadas, convites de equipe ou matchmaking implantado.")
	_add_page_text("Não vamos inventar jogadores, filas ou partidas. Essa etapa exige conectar e testar a infraestrutura online.")
	_add_page_text("Enquanto isso, TREINO LOCAL abre o mapa existente para testar movimentação e ambiente. O treino não concede pontos competitivos.")
	var session := get_parent().get_node_or_null("BattleRoyaleSession")
	if session != null:
		_add_page_text("STATUS: " + str(session.get("session_status")), 12, Color(0.45, 0.85, 0.68))
	page_panel.visible = true


func _enter_map() -> void:
	page_panel.visible = false
	lobby_ui.visible = false
	reopen_button.text = "VOLTAR AO LOBBY"
	reopen_button.visible = true
	_set_game_hud_visible(true)


func _open_lobby() -> void:
	var session := get_parent().get_node_or_null("BattleRoyaleSession")
	if session != null:
		session.call("return_to_lobby")
	lobby_ui.visible = true
	reopen_button.visible = false
	_set_game_hud_visible(false)
