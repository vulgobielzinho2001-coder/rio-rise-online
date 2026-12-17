extends CanvasLayer

var player: CharacterBody3D
var world: Node
var money_label: Label
var inventory_label: Label
var message_label: Label
var mission_status_label: Label
var vehicle_status_label: Label
var shop_panel: PanelContainer
var vehicle_shop_panel: PanelContainer
var mobility_shop_panel: PanelContainer
var joystick_control: Control
var joystick_active := false
var joystick_touch := -1
var joystick_radius := 76.0
var minimap: Control
var full_map_overlay: Control
var full_map_view: Control
var career_panel: PanelContainer
var career_stats_label: Label
var daily_reward_button: Button
var bank_panel: PanelContainer
var bank_balance_label: Label
var bank_history_label: Label
var family_name_input: LineEdit
var family_status_label: Label
var camera_look_touch := -1
var clock_label: Label
var phone_panel: PanelContainer
var navigation_panel: PanelContainer
var navigation_status_label: Label
var territory_war_label: Label
var action_button_index := 0
var action_menu_panel: PanelContainer
var action_grid: GridContainer
var character_panel: PanelContainer

func _process(_delta: float) -> void:
    if not is_instance_valid(mission_status_label) or not is_instance_valid(world) or not is_instance_valid(player):
        return
    if is_instance_valid(clock_label):
        clock_label.text = "HORÁRIO: " + str(world.call("get_clock_text"))
    _update_navigation_status()
    if bool(world.get("npc_job_active")):
        var job_target: Vector3 = world.get("npc_job_target")
        var job_distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(job_target.x, job_target.z))
        mission_status_label.text = "TRABALHO: " + str(world.get("npc_job_name")) + " | " + str(roundi(job_distance)) + " m | R$ " + str(world.get("npc_job_reward"))
    elif bool(world.get("delivery_active")):
        var target: Vector3 = world.get("delivery_target")
        var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(target.x, target.z))
        var destination: String = world.call("get_delivery_destination_name")
        mission_status_label.text = "ENTREGA: " + destination + " | " + str(roundi(distance)) + " m"
    else:
        mission_status_label.text = "TRABALHOS: aproxime-se de um pedestre e abra AÇÕES"
    if is_instance_valid(vehicle_status_label):
        if player.vehicle_mode:
            var speed_kmh := roundi(Vector2(player.velocity.x, player.velocity.z).length() * 3.6)
            vehicle_status_label.text = "VEÍCULO: " + str(speed_kmh) + " km/h | COMB.: " + str(roundi(player.vehicle_fuel)) + "% | ESTADO: " + str(roundi(player.vehicle_health)) + "%"
        elif player.flight_mode:
            vehicle_status_label.text = "VOANDO: altitude " + str(roundi(player.global_position.y)) + " m"
        elif player.drone_mode and is_instance_valid(player.active_drone):
            vehicle_status_label.text = "DRONE: altitude " + str(roundi(player.active_drone.global_position.y)) + " m"
        else:
            vehicle_status_label.text = ""

func _ready() -> void:
    world = get_parent() as Node3D
    if is_instance_valid(world):
        player = world.get_node_or_null("Player") as CharacterBody3D
    _build_ui()
    RPNetwork.territory_war_changed.connect(_update_territory_war_hud)
    RPState.money_changed.connect(_update_money)
    RPState.inventory_changed.connect(_update_inventory)
    RPState.bank_changed.connect(_update_bank_display)
    RPState.family_changed.connect(_update_family_display)
    RPState.notification.connect(_show_message)
    _update_money(RPState.money)
    _update_inventory(RPState.inventory)
    _update_family_display(RPState.family_name, RPState.family_treasury)
    _update_territory_war_hud(RPNetwork.get_territory_war_state())

func _update_territory_war_hud(data: Dictionary) -> void:
    if not is_instance_valid(territory_war_label):
        return
    if bool(data.get("active", false)):
        var scores: Dictionary = data.get("scores", {})
        var rows: Array[String] = []
        for family in scores.keys():
            rows.append(str(family) + ": " + str(scores[family]))
        rows.sort()
        var board := "Disputa pelo território!"
        if not rows.is_empty():
            board = " | ".join(rows)
        territory_war_label.text = "GUERRA: " + str(data.get("name", "")) + " | " + str(data.get("minutes_left", 0)) + " min\n" + board
    else:
        territory_war_label.text = "GUERRAS: 10h • 12h • 14h • 16h • 18h • 20h • 22h"

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    territory_war_label = Label.new()
    territory_war_label.position = Vector2(22, 158)
    territory_war_label.custom_minimum_size = Vector2(320, 52)
    territory_war_label.add_theme_font_size_override("font_size", 15)
    territory_war_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.38))
    root.add_child(territory_war_label)

    clock_label = Label.new()
    clock_label.position = Vector2(22, 130)
    clock_label.add_theme_font_size_override("font_size", 17)
    clock_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.68))
    root.add_child(clock_label)

    money_label = Label.new()
    money_label.position = Vector2(22, 20)
    money_label.add_theme_font_size_override("font_size", 24)
    root.add_child(money_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(22, 52)
    inventory_label.add_theme_font_size_override("font_size", 18)
    root.add_child(inventory_label)

    mission_status_label = Label.new()
    mission_status_label.position = Vector2(22, 78)
    mission_status_label.add_theme_font_size_override("font_size", 16)
    mission_status_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62))
    mission_status_label.text = "Sem entrega ativa"
    root.add_child(mission_status_label)

    vehicle_status_label = Label.new()
    vehicle_status_label.position = Vector2(22, 102)
    vehicle_status_label.add_theme_font_size_override("font_size", 16)
    vehicle_status_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
    root.add_child(vehicle_status_label)

    message_label = Label.new()
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.position.y = 22
    message_label.add_theme_font_size_override("font_size", 22)
    root.add_child(message_label)

    joystick_control = Control.new()
    var joystick := joystick_control
    joystick.name = "TouchJoystick"
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.position = Vector2(24, -184)
    joystick.size = Vector2(160, 160)
    joystick.custom_minimum_size = Vector2(160, 160)
    joystick.mouse_filter = Control.MOUSE_FILTER_STOP
    joystick.set_script(load("res://scripts/virtual_joystick.gd"))
    joystick.gui_input.connect(_on_joystick_gui_input)
    root.add_child(joystick)

    var camera_look_area := Control.new()
    camera_look_area.name = "CameraLookArea"
    camera_look_area.anchor_left = 0.42
    camera_look_area.anchor_top = 0.0
    camera_look_area.anchor_right = 1.0
    camera_look_area.anchor_bottom = 1.0
    # A área de câmera só observa arrastos; não pode bloquear joystick nem controles.
    camera_look_area.mouse_filter = Control.MOUSE_FILTER_PASS
    camera_look_area.gui_input.connect(_on_camera_look_input)
    root.add_child(camera_look_area)

    action_menu_panel = PanelContainer.new()
    action_menu_panel.name = "ActionMenu"
    action_menu_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    action_menu_panel.position = Vector2(-310, -365)
    action_menu_panel.custom_minimum_size = Vector2(292, 335)
    action_menu_panel.size = Vector2(292, 335)
    action_menu_panel.visible = false
    action_menu_panel.z_index = 20
    var action_panel_style := StyleBoxFlat.new()
    action_panel_style.bg_color = Color(0.025, 0.045, 0.065, 0.96)
    action_panel_style.border_color = Color(0.20, 0.48, 0.56, 0.95)
    action_panel_style.set_border_width_all(2)
    action_panel_style.set_corner_radius_all(16)
    action_panel_style.content_margin_left = 10.0
    action_panel_style.content_margin_right = 10.0
    action_panel_style.content_margin_top = 10.0
    action_panel_style.content_margin_bottom = 10.0
    action_menu_panel.add_theme_stylebox_override("panel", action_panel_style)
    root.add_child(action_menu_panel)

    var action_layout := VBoxContainer.new()
    action_layout.add_theme_constant_override("separation", 8)
    action_menu_panel.add_child(action_layout)
    var action_heading := Label.new()
    action_heading.text = "AÇÕES DO PERSONAGEM"
    action_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    action_heading.add_theme_font_size_override("font_size", 18)
    action_layout.add_child(action_heading)
    var action_scroll := ScrollContainer.new()
    action_scroll.custom_minimum_size = Vector2(276, 275)
    action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    action_layout.add_child(action_scroll)
    action_grid = GridContainer.new()
    action_grid.columns = 2
    action_grid.add_theme_constant_override("h_separation", 7)
    action_grid.add_theme_constant_override("v_separation", 7)
    action_scroll.add_child(action_grid)

    var actions_button := Button.new()
    actions_button.text = "AÇÕES  ☰"
    actions_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    actions_button.position = Vector2(-132, -66)
    actions_button.custom_minimum_size = Vector2(120, 50)
    actions_button.size = Vector2(120, 50)
    actions_button.focus_mode = Control.FOCUS_NONE
    actions_button.z_index = 100
    actions_button.mouse_filter = Control.MOUSE_FILTER_STOP
    actions_button.focus_mode = Control.FOCUS_NONE
    actions_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    actions_button.pressed.connect(func(): action_menu_panel.visible = not action_menu_panel.visible)
    root.add_child(actions_button)

    _add_action_button(root, "CORRER", Vector2.ZERO, "run")
    _add_action_button(root, "PULAR", Vector2(-105, -205), "jump")
    _add_action_button(root, "LOJA", Vector2(-105, -105), "shop")
    _add_action_button(root, "VEÍCULOS", Vector2.ZERO, "vehicle_shop")
    _add_action_button(root, "LOJA DE MOTOS", Vector2.ZERO, "mobility_shop")
    _add_action_button(root, "ENTRAR / SAIR", Vector2(-250, -205), "enter")
    _add_action_button(root, "CARRO", Vector2(-250, -280), "car")
    _add_action_button(root, "DRONE", Vector2(-250, -355), "drone")
    _add_action_button(root, "VOAR", Vector2.ZERO, "flight")
    _add_action_button(root, "SUBIR", Vector2(-105, -280), "drone_up")
    _add_action_button(root, "DESCER", Vector2(-105, -355), "drone_down")
    _add_action_button(root, "MISSÃO / CANCELAR", Vector2(-105, -430), "mission")
    _add_action_button(root, "BANCO", Vector2(-250, -430), "bank")
    _add_action_button(root, "CELULAR", Vector2(-250, -505), "phone")
    _add_action_button(root, "ABASTECER", Vector2(-105, -505), "refuel")
    _add_action_button(root, "BUZINA", Vector2(-105, -580), "horn")
    _add_action_button(root, "ESTACIONAR", Vector2(-105, -805), "park")
    _add_action_button(root, "GARAGEM", Vector2(-250, -580), "garage")
    _add_action_button(root, "REPARAR", Vector2(-250, -655), "repair")
    _add_action_button(root, "COMPRAR CASA", Vector2(-105, -655), "home")
    _add_action_button(root, "CONVERSAR", Vector2(-105, -730), "talk")
    _add_action_button(root, "TRABALHO", Vector2(-250, -730), "job")
    _add_action_button(root, "PERSONAGEM", Vector2.ZERO, "character")
    _build_minimap(root)
    _build_shop(root)
    _build_vehicle_shop(root)
    _build_mobility_shop(root)
    _build_career(root)
    _build_bank(root)
    _build_phone(root)
    _build_navigation(root)
    _build_character_panel(root)

func _add_action_button(root: Control, caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    var short_caption := caption
    if action == "enter":
        short_caption = "ENTRAR"
    elif action == "mission":
        short_caption = "MISSÃO"
    elif action == "home":
        short_caption = "CASA"
    button.text = short_caption
    button.custom_minimum_size = Vector2(128, 42)
    button.size = Vector2(128, 42)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    action_button_index += 1
    button.add_theme_font_size_override("font_size", 12)
    button.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
    button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
    button.add_theme_color_override("font_pressed_color", Color(1.0, 0.86, 0.55))
    var normal_style := StyleBoxFlat.new()
    normal_style.bg_color = Color(0.035, 0.075, 0.12, 0.88)
    normal_style.border_color = Color(0.22, 0.62, 0.78, 0.95)
    normal_style.set_border_width_all(2)
    normal_style.set_corner_radius_all(10)
    normal_style.content_margin_left = 5.0
    normal_style.content_margin_right = 5.0
    normal_style.content_margin_top = 4.0
    normal_style.content_margin_bottom = 4.0
    var hover_style := normal_style.duplicate() as StyleBoxFlat
    hover_style.bg_color = Color(0.08, 0.20, 0.29, 0.96)
    var pressed_style := normal_style.duplicate() as StyleBoxFlat
    pressed_style.bg_color = Color(0.10, 0.34, 0.43, 1.0)
    button.add_theme_stylebox_override("normal", normal_style)
    button.add_theme_stylebox_override("hover", hover_style)
    button.add_theme_stylebox_override("pressed", pressed_style)
    button.add_theme_stylebox_override("focus", normal_style)
    if action == "run":
        button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        button.position = Vector2(190, -112)
        button.custom_minimum_size = Vector2(104, 48)
        button.size = Vector2(104, 48)
        button.z_index = 100
        root.add_child(button)
    elif action == "jump":
        button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        button.position = Vector2(-132, -126)
        button.custom_minimum_size = Vector2(104, 48)
        button.size = Vector2(104, 48)
        button.z_index = 100
        root.add_child(button)
    elif is_instance_valid(action_grid):
        action_grid.add_child(button)
    else:
        root.add_child(button)
    if action != "run" and action != "jump":
        button.pressed.connect(func():
            if is_instance_valid(action_menu_panel):
                action_menu_panel.visible = false
        )
    match action:
        "run":
            button.button_down.connect(_start_run)
            button.button_up.connect(_stop_run)
        "jump":
            button.pressed.connect(_jump)
        "shop":
            button.pressed.connect(_show_shop)
        "vehicle_shop":
            button.pressed.connect(_show_vehicle_shop)
        "mobility_shop":
            button.pressed.connect(_show_mobility_shop)
        "enter":
            button.pressed.connect(_toggle_shop_entry)
        "car":
            button.pressed.connect(_toggle_car)
        "drone":
            button.pressed.connect(_toggle_drone)
        "flight":
            button.pressed.connect(_toggle_flight)
        "drone_up":
            button.button_down.connect(func(): _set_drone_vertical(1.0))
            button.button_up.connect(func(): _set_drone_vertical(0.0))
        "drone_down":
            button.button_down.connect(func(): _set_drone_vertical(-1.0))
            button.button_up.connect(func(): _set_drone_vertical(0.0))
        "mission":
            button.pressed.connect(_start_mission)
        "bank":
            button.pressed.connect(_open_bank)
        "phone":
            button.pressed.connect(_toggle_phone)
        "refuel":
            button.pressed.connect(_refuel_vehicle)
        "horn":
            button.pressed.connect(_honk_vehicle)
        "park":
            button.pressed.connect(_park_vehicle)
        "garage":
            button.pressed.connect(_toggle_garage)
        "repair":
            button.pressed.connect(_repair_vehicle)
        "home":
            button.pressed.connect(_buy_home)
        "talk":
            button.pressed.connect(_talk_to_pedestrian)
        "job":
            button.pressed.connect(_start_pedestrian_job)
        "character":
            button.pressed.connect(_toggle_character_panel)

func _build_shop(root: Control) -> void:
    shop_panel = PanelContainer.new()
    shop_panel.set_anchors_preset(Control.PRESET_CENTER)
    shop_panel.position = Vector2(-165, -150)
    shop_panel.custom_minimum_size = Vector2(330, 300)
    shop_panel.visible = false
    root.add_child(shop_panel)

    var layout := VBoxContainer.new()
    shop_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "LOJA DE ELETRÔNICOS"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 20)
    layout.add_child(heading)

    _add_product_button(layout, "Celular básico — R$ 800", "celular_basico")
    _add_product_button(layout, "Caixa de som — R$ 1.200", "caixa_som")
    _add_product_button(layout, "Paredão — R$ 3.500", "paredao")
    _add_product_button(layout, "Drone de reconhecimento — R$ 4.500", "drone_recon")

    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): shop_panel.visible = false)
    layout.add_child(close_button)

func _build_vehicle_shop(root: Control) -> void:
    vehicle_shop_panel = PanelContainer.new()
    vehicle_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
    vehicle_shop_panel.position = Vector2(-180, -170)
    vehicle_shop_panel.custom_minimum_size = Vector2(360, 340)
    vehicle_shop_panel.visible = false
    vehicle_shop_panel.z_index = 30
    root.add_child(vehicle_shop_panel)
    var layout := VBoxContainer.new()
    vehicle_shop_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "CONCESSIONÁRIA — CARROS"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 20)
    layout.add_child(heading)
    _add_product_button(layout, "Carro popular — R$ 18.000", "carro_popular")
    _add_product_button(layout, "Sedã médio — R$ 32.000", "sedan_medio")
    _add_product_button(layout, "SUV de luxo — R$ 68.000", "suv_luxo")
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): vehicle_shop_panel.visible = false)
    layout.add_child(close_button)


func _build_mobility_shop(root: Control) -> void:
    mobility_shop_panel = PanelContainer.new()
    mobility_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
    mobility_shop_panel.position = Vector2(-180, -190)
    mobility_shop_panel.custom_minimum_size = Vector2(360, 380)
    mobility_shop_panel.visible = false
    mobility_shop_panel.z_index = 30
    root.add_child(mobility_shop_panel)
    var layout := VBoxContainer.new()
    mobility_shop_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "MOTOS E MOBILIDADE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 20)
    layout.add_child(heading)
    _add_product_button(layout, "Moto esportiva — R$ 28.000", "moto_esportiva")
    _add_product_button(layout, "Moto urbana — R$ 16.000", "moto_urbana")
    _add_product_button(layout, "Bicicleta — R$ 1.800", "bicicleta")
    _add_product_button(layout, "Patinete elétrico — R$ 3.200", "patinete_eletrico")
    _add_product_button(layout, "Skate — R$ 900", "skateboard")
    _add_product_button(layout, "Patins — R$ 1.100", "patins")
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): mobility_shop_panel.visible = false)
    layout.add_child(close_button)


func _add_product_button(parent: VBoxContainer, caption: String, item_id: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 42
    button.pressed.connect(_buy_product.bind(item_id))
    parent.add_child(button)

func _input(event: InputEvent) -> void:
    if not is_instance_valid(joystick_control):
        return
    # Touches Android chegam em coordenadas do viewport. Convertemos para
    # coordenadas locais do analógico antes de calcular a direção.
    if event is InputEventScreenTouch:
        if event.pressed and joystick_touch == -1:
            var local_pos: Vector2 = joystick_control.get_global_transform_with_canvas().affine_inverse() * event.position
            if Rect2(Vector2.ZERO, joystick_control.size).has_point(local_pos):
                joystick_touch = event.index
                joystick_active = true
                _set_joystick(local_pos)
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_active = false
            if is_instance_valid(player):
                player.touch_direction = Vector2.ZERO
                player.set_drone_vertical(0.0)
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        var drag_local: Vector2 = joystick_control.get_global_transform_with_canvas().affine_inverse() * event.position
        _set_joystick(drag_local)

func _on_joystick_gui_input(event: InputEvent) -> void:
    # Toques Android são processados exclusivamente em _input(), que converte
    # as coordenadas do viewport para o espaço local do analógico. Isso evita
    # que o mesmo toque seja aplicado duas vezes com sistemas de coordenadas
    # diferentes entre _input() e gui_input().
    if event is InputEventScreenTouch or event is InputEventScreenDrag:
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        joystick_active = event.pressed
        if event.pressed:
            _set_joystick(event.position)
        elif is_instance_valid(player):
            player.touch_direction = Vector2.ZERO
            player.set_drone_vertical(0.0)
    elif event is InputEventMouseMotion and joystick_active:
        _set_joystick(event.position)

func _on_joystick_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and joystick_touch == -1:
            joystick_touch = event.index
            joystick_active = true
            _set_joystick(event.position)
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_active = false
            if is_instance_valid(player):
                player.touch_direction = Vector2.ZERO
                player.set_drone_vertical(0.0)
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        _set_joystick(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        joystick_active = event.pressed
        if not joystick_active and is_instance_valid(player):
            player.touch_direction = Vector2.ZERO
            player.set_drone_vertical(0.0)
    elif event is InputEventMouseMotion and joystick_active:
        _set_joystick(event.position)

func _set_joystick(local_position: Vector2) -> void:
    var delta := local_position - Vector2(80, 80)
    if is_instance_valid(player):
        player.touch_direction = Vector2(delta.x, delta.y).limit_length(joystick_radius) / joystick_radius
    if is_instance_valid(joystick_control):
        joystick_control.set("direction", player.touch_direction if is_instance_valid(player) else Vector2.ZERO)
        joystick_control.queue_redraw()

func _start_run() -> void:
    if is_instance_valid(player): player.touch_run = true

func _stop_run() -> void:
    if is_instance_valid(player): player.touch_run = false

func _jump() -> void:
    if is_instance_valid(player): player.touch_jump = true

func _show_shop() -> void:
    shop_panel.visible = not shop_panel.visible

func _show_vehicle_shop() -> void:
    if not is_instance_valid(player) or not is_instance_valid(world) or not bool(world.call("is_near_vehicle_dealership", player)):
        RPState.notification.emit("Vá até a concessionária de Nova Aurora para comprar carros.")
        return
    vehicle_shop_panel.visible = not vehicle_shop_panel.visible
    shop_panel.visible = false
    mobility_shop_panel.visible = false

func _show_mobility_shop() -> void:
    if not is_instance_valid(player) or not is_instance_valid(world) or not bool(world.call("is_near_mobility_shop", player)):
        RPState.notification.emit("Vá até a loja de motos e mobilidade de Nova Aurora.")
        return
    mobility_shop_panel.visible = not mobility_shop_panel.visible
    shop_panel.visible = false
    vehicle_shop_panel.visible = false

func _toggle_shop_entry() -> void:
    if is_instance_valid(player):
        if is_instance_valid(world): world.call("toggle_nearby_building", player)

func _buy_product(item_id: String) -> void:
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_economy_action("purchase", item_id, 0)
    else:
        RPState.purchase_item(item_id)
    _update_money(RPState.money)

func _update_money(amount: int) -> void:
    if is_instance_valid(money_label): money_label.text = "R$ " + str(amount)
    _update_career()

func _update_inventory(_items: Dictionary) -> void:
    if is_instance_valid(inventory_label):
        inventory_label.text = "Mochila: " + str(RPState.get_inventory_count()) + " | Entregas: " + str(RPState.deliveries_completed)
    if is_instance_valid(player) and not player.vehicle_mode and player.has_method("refresh_vehicle_model"):
        player.call("refresh_vehicle_model")

func _show_message(message: String) -> void:
    if is_instance_valid(message_label): message_label.text = message


func _toggle_car() -> void:
    if is_instance_valid(player):
        if is_instance_valid(world): world.call("toggle_car", player)

func _toggle_garage() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("toggle_garage", player)

func _start_pedestrian_job() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("start_pedestrian_job", player)

func _talk_to_pedestrian() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("talk_to_nearest_pedestrian", player)

func _buy_home() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("buy_home", player)

func _repair_vehicle() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("repair_vehicle", player)

func _honk_vehicle() -> void:
    if is_instance_valid(player):
        player.honk_vehicle()

func _park_vehicle() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("park_player_vehicle", player)

func _refuel_vehicle() -> void:
    if is_instance_valid(player) and is_instance_valid(world):
        world.call("refuel_vehicle", player)

func _toggle_drone() -> void:
    if is_instance_valid(player):
        player.toggle_drone()

func _toggle_flight() -> void:
    if is_instance_valid(player):
        player.toggle_flight()

func _set_drone_vertical(value: float) -> void:
    if is_instance_valid(player):
        player.set_drone_vertical(value)

func _start_mission() -> void:
    if not is_instance_valid(world):
        RPState.notification.emit("O mundo ainda não está disponível.")
        return
    world.call("start_delivery")

func _build_minimap(root: Control) -> void:
    minimap = Control.new()
    minimap.name = "MiniMap"
    minimap.set_script(load("res://scripts/minimap.gd"))
    minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    minimap.position = Vector2(-194, 18)
    minimap.custom_minimum_size = Vector2(176, 176)
    minimap.set("player", player)
    minimap.set("world", world)
    root.add_child(minimap)

    var open_map_button := Button.new()
    open_map_button.name = "OpenFullMap"
    open_map_button.text = "ABRIR MAPA"
    open_map_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    open_map_button.position = Vector2(-194, 198)
    open_map_button.custom_minimum_size = Vector2(176, 38)
    open_map_button.size = Vector2(176, 38)
    open_map_button.z_index = 100
    open_map_button.pressed.connect(func(): _toggle_full_map(true))
    root.add_child(open_map_button)

func _build_career(root: Control) -> void:
    var career_button := Button.new()
    career_button.text = "CARREIRA"
    career_button.custom_minimum_size = Vector2(112, 54)
    career_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
    career_button.position = Vector2(22, 88)
    career_button.pressed.connect(_toggle_career)
    root.add_child(career_button)

    career_panel = PanelContainer.new()
    career_panel.set_anchors_preset(Control.PRESET_CENTER)
    career_panel.position = Vector2(-170, -115)
    career_panel.custom_minimum_size = Vector2(340, 310)
    career_panel.visible = false
    root.add_child(career_panel)

    var layout := VBoxContainer.new()
    career_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "MINHA CARREIRA"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 22)
    layout.add_child(heading)

    career_stats_label = Label.new()
    career_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    career_stats_label.add_theme_font_size_override("font_size", 18)
    layout.add_child(career_stats_label)

    daily_reward_button = Button.new()
    daily_reward_button.text = "RESGATAR BÔNUS DIÁRIO"
    daily_reward_button.custom_minimum_size.y = 46
    daily_reward_button.pressed.connect(_claim_daily_reward)
    layout.add_child(daily_reward_button)

    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): career_panel.visible = false)
    layout.add_child(close_button)
    _update_career()

func _claim_daily_reward() -> void:
    if multiplayer.multiplayer_peer != null:
        RPState.notification.emit("O bônus diário ficará disponível no modo offline nesta versão.")
        return
    RPState.claim_daily_reward()
    _update_career()

func _toggle_career() -> void:
    if is_instance_valid(career_panel):
        career_panel.visible = not career_panel.visible
        _update_career()

func _update_career() -> void:
    if not is_instance_valid(career_stats_label):
        return
    var deliveries: int = RPState.deliveries_completed
    var delivery_rank := "Novato"
    var next_delivery_rank := "Entregador"
    var next_delivery_goal := 1
    if deliveries >= 30:
        delivery_rank = "Lenda das Ruas"
        next_delivery_rank = "Nível máximo"
        next_delivery_goal = 30
    elif deliveries >= 15:
        delivery_rank = "Entregador Elite"
        next_delivery_rank = "Lenda das Ruas"
        next_delivery_goal = 30
    elif deliveries >= 5:
        delivery_rank = "Profissional"
        next_delivery_rank = "Entregador Elite"
        next_delivery_goal = 15
    elif deliveries >= 1:
        delivery_rank = "Entregador"
        next_delivery_rank = "Profissional"
        next_delivery_goal = 5
    var delivery_progress := "Classificação: " + delivery_rank
    if deliveries < 30:
        delivery_progress += "\nPróximo nível: " + next_delivery_rank + " (" + str(deliveries) + "/" + str(next_delivery_goal) + ")"
    else:
        delivery_progress += "\nVocê alcançou o nível máximo!"

    var service_rank: String = RPState.get_job_career_rank()
    var service_progress: String = RPState.get_job_career_progress()
    var daily_status := "Bônus diário: disponível — R$ " + str(RPState.get_daily_reward_amount()) if RPState.can_claim_daily_reward() else "Bônus diário: já resgatado hoje"
    career_stats_label.text = "CARREIRA DE ENTREGADOR\\n" + delivery_progress + "\\nEntregas concluídas: " + str(deliveries) + "\\nGanhos com entregas: R$ " + str(RPState.delivery_earnings) + "\\n\\nCARREIRA DE SERVIÇOS URBANOS\\nClassificação: " + service_rank + "\\n" + service_progress + "\\nServiços concluídos: " + str(RPState.jobs_completed) + "\\nGanhos com serviços: R$ " + str(RPState.job_earnings) + "\\n\\n" + daily_status + "\\nSequência: " + str(RPState.daily_reward_streak + 1 if RPState.daily_reward_last_claim != "" else 0) + "/7 dias | Total recebido: R$ " + str(RPState.daily_reward_total) + "\\n\\nSaldo atual: R$ " + str(RPState.money)
    if is_instance_valid(daily_reward_button):
        daily_reward_button.disabled = not RPState.can_claim_daily_reward() or multiplayer.multiplayer_peer != null
        daily_reward_button.text = "BÔNUS DISPONÍVEL" if RPState.can_claim_daily_reward() else "VOLTE AMANHÃ"


func _build_bank(root: Control) -> void:
    bank_panel = PanelContainer.new()
    bank_panel.set_anchors_preset(Control.PRESET_CENTER)
    bank_panel.position = Vector2(-160, -105)
    bank_panel.custom_minimum_size = Vector2(320, 360)
    bank_panel.visible = false
    root.add_child(bank_panel)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(320, 350)
    bank_panel.add_child(scroll)
    var layout := VBoxContainer.new()
    scroll.add_child(layout)
    var heading := Label.new()
    heading.text = "BANCO NOVA AURORA"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 20)
    layout.add_child(heading)
    bank_balance_label = Label.new()
    bank_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(bank_balance_label)
    bank_history_label = Label.new()
    bank_history_label.text = "Movimentações recentes: nenhuma"
    bank_history_label.add_theme_font_size_override("font_size", 14)
    bank_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(bank_history_label)
    _update_bank_display(RPState.bank_balance, RPState.bank_transactions)
    var deposit := Button.new()
    deposit.text = "DEPOSITAR R$ 500"
    deposit.pressed.connect(_bank_deposit)
    layout.add_child(deposit)
    var withdraw := Button.new()
    withdraw.text = "SACAR R$ 500"
    withdraw.pressed.connect(_bank_withdraw)
    layout.add_child(withdraw)
    var family_heading := Label.new()
    family_heading.text = "FAMÍLIAS — COFRE COMPARTILHADO"
    family_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(family_heading)
    family_status_label = Label.new()
    family_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    family_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(family_status_label)
    family_name_input = LineEdit.new()
    family_name_input.placeholder_text = "Nome da família (3 a 20 caracteres)"
    layout.add_child(family_name_input)
    var create_family := Button.new()
    create_family.text = "CRIAR FAMÍLIA"
    create_family.pressed.connect(func(): _family_action("family_create"))
    layout.add_child(create_family)
    var join_family := Button.new()
    join_family.text = "ENTRAR EM FAMÍLIA"
    join_family.pressed.connect(func(): _family_action("family_join"))
    layout.add_child(join_family)
    var deposit_family := Button.new()
    deposit_family.text = "DEPOSITAR R$ 500 NO COFRE"
    deposit_family.pressed.connect(func(): _family_action("family_deposit"))
    layout.add_child(deposit_family)
    var withdraw_family := Button.new()
    withdraw_family.text = "RETIRAR R$ 500 DO COFRE (LÍDER)"
    withdraw_family.pressed.connect(func(): _family_action("family_withdraw"))
    layout.add_child(withdraw_family)
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): bank_panel.visible = false)
    layout.add_child(close_button)

func _update_family_display(name: String, treasury: int) -> void:
    if not is_instance_valid(family_status_label):
        return
    if name.is_empty():
        family_status_label.text = "Você ainda não pertence a uma família."
    else:
        family_status_label.text = "Família: " + name + "\nCofre: R$ " + str(treasury)

func _family_action(action: String) -> void:
    if multiplayer.multiplayer_peer == null:
        RPState.notification.emit("Conecte-se ao multiplayer para usar famílias.")
        return
    var family_label := family_name_input.text.strip_edges() if is_instance_valid(family_name_input) else ""
    if (action == "family_create" or action == "family_join") and family_label.is_empty():
        RPState.notification.emit("Digite o nome da família.")
        return
    RPNetwork.request_economy_action(action, family_label, 500)

func _open_bank() -> void:
    if not is_instance_valid(player) or not is_instance_valid(world):
        return
    if world.call("is_near_bank", player):
        bank_panel.visible = true
    else:
        RPState.notification.emit("O banco fica em Nova Aurora. Procure o caixa eletrônico.")

func _bank_deposit() -> void:
    if not is_instance_valid(player) or not is_instance_valid(world) or not world.call("is_near_bank", player):
        RPState.notification.emit("Vá até o caixa eletrônico de Nova Aurora.")
        return
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_economy_action("deposit", "", 500)
    else:
        world.call("bank_deposit", player)
    _refresh_bank_balance()

func _bank_withdraw() -> void:
    if not is_instance_valid(player) or not is_instance_valid(world) or not world.call("is_near_bank", player):
        RPState.notification.emit("Vá até o caixa eletrônico de Nova Aurora.")
        return
    if multiplayer.multiplayer_peer != null:
        RPNetwork.request_economy_action("withdraw", "", 500)
    else:
        world.call("bank_withdraw", player)
    _refresh_bank_balance()

func _refresh_bank_balance() -> void:
    if not is_instance_valid(bank_panel):
        return
    _update_bank_display(RPState.bank_balance, RPState.bank_transactions)

func _update_bank_display(balance: int, transactions: Array) -> void:
    if is_instance_valid(bank_balance_label):
        bank_balance_label.text = "Saldo bancário: R$ " + str(balance)
    if not is_instance_valid(bank_history_label):
        return
    if transactions.is_empty():
        bank_history_label.text = "Movimentações recentes: nenhuma"
        return
    var rows: PackedStringArray = ["ÚLTIMAS MOVIMENTAÇÕES"]
    for transaction in transactions:
        rows.append(str(transaction.get("type", "Operação")) + ": R$ " + str(transaction.get("amount", 0)) + " | saldo: R$ " + str(transaction.get("balance", 0)))
    bank_history_label.text = "\n".join(rows)


func _build_phone(root: Control) -> void:
    phone_panel = PanelContainer.new()
    phone_panel.name = "PhoneApps"
    phone_panel.set_anchors_preset(Control.PRESET_CENTER)
    phone_panel.position = Vector2(-155, -190)
    phone_panel.custom_minimum_size = Vector2(310, 380)
    phone_panel.visible = false
    root.add_child(phone_panel)

    var layout := VBoxContainer.new()
    phone_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "CELULAR"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 24)
    layout.add_child(heading)

    var description := Label.new()
    description.text = "Aplicativos disponíveis"
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(description)

    _add_phone_app(layout, "MAPA", _phone_open_map)
    _add_phone_app(layout, "GPS / NAVEGAÇÃO", _phone_open_navigation)
    _add_phone_app(layout, "MINHA CARREIRA", _phone_open_career)
    _add_phone_app(layout, "BANCO", _phone_open_bank)
    _add_phone_app(layout, "LOJA DE ELETRÔNICOS", _phone_open_shop)

    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.pressed.connect(func(): phone_panel.visible = false)
    layout.add_child(close_button)

func _add_phone_app(parent: VBoxContainer, caption: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 48
    button.pressed.connect(callback)
    parent.add_child(button)

func _toggle_phone() -> void:
    if not RPState.inventory.has("celular_basico") or int(RPState.inventory.get("celular_basico", 0)) <= 0:
        RPState.notification.emit("Compre um celular na loja de eletrônicos para usar os aplicativos.")
        return
    phone_panel.visible = not phone_panel.visible

func _phone_close() -> void:
    if is_instance_valid(phone_panel):
        phone_panel.visible = false

func _phone_open_map() -> void:
    _phone_close()
    _toggle_full_map(true)

func _toggle_full_map(show_map: bool = true) -> void:
    if show_map:
        if is_instance_valid(minimap):
            minimap.visible = false
        if not is_instance_valid(full_map_overlay):
            full_map_overlay = Control.new()
            full_map_overlay.name = "FullWorldMap"
            full_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            full_map_overlay.z_index = 300
            add_child(full_map_overlay)
            full_map_view = Control.new()
            full_map_view.name = "FullMapCanvas"
            full_map_view.set_script(load("res://scripts/minimap.gd"))
            full_map_view.set("full_map_mode", true)
            full_map_view.set("player", player)
            full_map_view.set("world", world)
            full_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            full_map_overlay.add_child(full_map_view)
            var controls := HBoxContainer.new()
            controls.set_anchors_preset(Control.PRESET_TOP_RIGHT)
            controls.position = Vector2(-300, 16)
            controls.size = Vector2(286, 52)
            controls.add_theme_constant_override("separation", 6)
            full_map_overlay.add_child(controls)
            var zoom_in_button := Button.new()
            zoom_in_button.text = "+"
            zoom_in_button.custom_minimum_size = Vector2(52, 48)
            zoom_in_button.pressed.connect(func(): full_map_view.call("zoom_in"))
            controls.add_child(zoom_in_button)
            var zoom_out_button := Button.new()
            zoom_out_button.text = "−"
            zoom_out_button.custom_minimum_size = Vector2(52, 48)
            zoom_out_button.pressed.connect(func(): full_map_view.call("zoom_out"))
            controls.add_child(zoom_out_button)
            var locate_button := Button.new()
            locate_button.text = "MINHA POSIÇÃO"
            locate_button.custom_minimum_size = Vector2(112, 48)
            locate_button.pressed.connect(func(): full_map_view.call("center_on_player"))
            controls.add_child(locate_button)
            var close_button := Button.new()
            close_button.text = "FECHAR"
            close_button.custom_minimum_size = Vector2(70, 48)
            close_button.pressed.connect(func(): _toggle_full_map(false))
            controls.add_child(close_button)
        full_map_overlay.visible = true
    elif is_instance_valid(full_map_overlay):
        full_map_overlay.visible = false

func _phone_open_career() -> void:
    _phone_close()
    _toggle_career()

func _phone_open_bank() -> void:
    _phone_close()
    _open_bank()

func _phone_open_shop() -> void:
    _phone_close()
    _show_shop()


func _build_navigation(root: Control) -> void:
    navigation_panel = PanelContainer.new()
    navigation_panel.name = "NavigationApp"
    navigation_panel.set_anchors_preset(Control.PRESET_CENTER)
    navigation_panel.position = Vector2(-165, -190)
    navigation_panel.custom_minimum_size = Vector2(330, 380)
    navigation_panel.visible = false
    root.add_child(navigation_panel)

    var layout := VBoxContainer.new()
    navigation_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "GPS — RIO RISE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 22)
    layout.add_child(heading)

    navigation_status_label = Label.new()
    navigation_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    navigation_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    navigation_status_label.custom_minimum_size.y = 90
    layout.add_child(navigation_status_label)

    var points_heading := Label.new()
    points_heading.text = "DESTINOS RÁPIDOS"
    points_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(points_heading)

    _add_gps_destination_button(layout, "LOJA DE ELETRÔNICOS", "Loja de eletrônicos", Vector3(82, 0, 78))
    _add_gps_destination_button(layout, "MINHA CASA", "Minha casa", Vector3(-82, 0, 78))
    _add_gps_destination_button(layout, "BANCO NOVA AURORA", "Banco Nova Aurora", Vector3(43, 0, 112.6))
    _add_gps_destination_button(layout, "PRAÇA DE NOVA AURORA", "Praça de Nova Aurora", Vector3(61, 0, 151))
    _add_gps_destination_button(layout, "POSTO DE COMBUSTÍVEL", "Posto de Nova Aurora", Vector3(-49, 0, 116))
    _add_gps_destination_button(layout, "GARAGEM RP", "Garagem RP", Vector3(75, 0, 112))

    var clear_button := Button.new()
    clear_button.text = "LIMPAR DESTINO"
    clear_button.pressed.connect(func():
        if is_instance_valid(world):
            world.call("clear_navigation_target")
        _update_navigation_status()
    )
    layout.add_child(clear_button)

    var map_button := Button.new()
    map_button.text = "ABRIR MAPA COMPLETO"
    map_button.pressed.connect(func():
        navigation_panel.visible = false
        _toggle_full_map(true)
    )
    layout.add_child(map_button)

    var close_button := Button.new()
    close_button.text = "FECHAR GPS"
    close_button.pressed.connect(func(): navigation_panel.visible = false)
    layout.add_child(close_button)
    _update_navigation_status()


func _add_gps_destination_button(parent: VBoxContainer, caption: String, target_name: String, target_position: Vector3) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 40
    button.pressed.connect(func():
        if is_instance_valid(world):
            world.call("set_navigation_target", target_name, target_position)
        _update_navigation_status()
    )
    parent.add_child(button)

func _update_navigation_status() -> void:
    if not is_instance_valid(navigation_status_label):
        return
    if not is_instance_valid(world) or not is_instance_valid(player):
        navigation_status_label.text = "Localizando jogador..."
        return
    var target := Vector3.ZERO
    var destination := ""
    if bool(world.get("navigation_active")):
        target = world.get("navigation_target")
        destination = str(world.get("navigation_target_name"))
    elif bool(world.get("npc_job_active")):
        target = world.get("npc_job_target")
        destination = str(world.get("npc_job_name"))
    elif bool(world.get("delivery_active")):
        target = world.get("delivery_target")
        destination = str(world.call("get_delivery_destination_name"))
    else:
        navigation_status_label.text = "Nenhum destino definido. Escolha um ponto de interesse ou aceite uma entrega."
        return
    var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(target.x, target.z))
    var direction := Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
    var heading := "Norte" if absf(direction.y) > absf(direction.x) and direction.y < 0 else "Sul" if absf(direction.y) > absf(direction.x) else "Leste" if direction.x > 0 else "Oeste"
    navigation_status_label.text = "DESTINO: " + destination + "\nDISTÂNCIA: " + str(roundi(distance)) + " metros\nDIREÇÃO GERAL: " + heading + "\nA rota aparece destacada no minimapa."

func _phone_open_navigation() -> void:
    _phone_close()
    navigation_panel.visible = true
    _update_navigation_status()

func _on_camera_look_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and camera_look_touch == -1:
            camera_look_touch = event.index
        elif not event.pressed and event.index == camera_look_touch:
            camera_look_touch = -1
    elif event is InputEventScreenDrag and event.index == camera_look_touch:
        if is_instance_valid(player):
            player.apply_camera_drag(event.relative)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        camera_look_touch = 0 if event.pressed else -1
    elif event is InputEventMouseMotion and camera_look_touch == 0 and is_instance_valid(player):
        player.apply_camera_drag(event.relative)


func _build_character_panel(root: Control) -> void:
    character_panel = PanelContainer.new()
    character_panel.name = "CharacterSelection"
    character_panel.set_anchors_preset(Control.PRESET_CENTER)
    character_panel.position = Vector2(-155, -105)
    character_panel.custom_minimum_size = Vector2(310, 210)
    character_panel.size = Vector2(310, 210)
    character_panel.visible = false
    character_panel.z_index = 120
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.045, 0.065, 0.98)
    style.border_color = Color(0.20, 0.62, 0.78, 1.0)
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.content_margin_left = 14.0
    style.content_margin_right = 14.0
    style.content_margin_top = 12.0
    style.content_margin_bottom = 12.0
    character_panel.add_theme_stylebox_override("panel", style)
    root.add_child(character_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    character_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "ESCOLHER PERSONAGEM"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 17)
    layout.add_child(heading)
    var male_button := Button.new()
    male_button.text = "PERSONAGEM MASCULINO"
    male_button.custom_minimum_size = Vector2(270, 42)
    male_button.pressed.connect(func(): _set_character_gender("male"))
    layout.add_child(male_button)
    var female_button := Button.new()
    female_button.text = "PERSONAGEM FEMININO"
    female_button.custom_minimum_size = Vector2(270, 42)
    female_button.pressed.connect(func(): _set_character_gender("female"))
    layout.add_child(female_button)
    var close_button := Button.new()
    close_button.text = "FECHAR"
    close_button.custom_minimum_size = Vector2(270, 36)
    close_button.pressed.connect(func(): character_panel.visible = false)
    layout.add_child(close_button)

func _toggle_character_panel() -> void:
    if is_instance_valid(character_panel):
        character_panel.visible = not character_panel.visible

func _set_character_gender(value: String) -> void:
    RPState.set_character_gender(value)
    if is_instance_valid(player):
        player.call("refresh_character_model")
    if is_instance_valid(character_panel):
        character_panel.visible = false
    RPState.notification.emit("Personagem atualizado.")
