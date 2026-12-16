extends CanvasLayer

var player: CharacterBody3D
var money_label: Label
var inventory_label: Label
var message_label: Label
var joystick_center := Vector2.ZERO
var joystick_active := false
var joystick_touch := -1
var joystick_radius := 76.0

func _ready() -> void:
    player = get_parent().get_node_or_null("Player")
    _build_ui()
    RPState.money_changed.connect(_update_money)
    RPState.inventory_changed.connect(_update_inventory)
    RPState.notification.connect(_show_message)
    _update_money(RPState.money)
    _update_inventory(RPState.inventory)

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    money_label = Label.new()
    money_label.position = Vector2(22, 20)
    money_label.add_theme_font_size_override("font_size", 24)
    root.add_child(money_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(22, 52)
    inventory_label.add_theme_font_size_override("font_size", 18)
    root.add_child(inventory_label)

    message_label = Label.new()
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.position.y = 22
    message_label.add_theme_font_size_override("font_size", 22)
    root.add_child(message_label)

    var joystick := Control.new()
    joystick.name = "TouchJoystick"
    joystick.position = Vector2(24, -184)
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.custom_minimum_size = Vector2(160, 160)
    joystick.mouse_filter = Control.MOUSE_FILTER_STOP
    joystick.gui_input.connect(_on_joystick_input)
    root.add_child(joystick)
    joystick.draw.connect(func(): _draw_joystick(joystick))

    _add_action_button(root, "CORRER", Vector2(-190, -120), "run")
    _add_action_button(root, "PULAR", Vector2(-105, -205), "jump")
    _add_action_button(root, "LOJA", Vector2(-105, -105), "shop")

func _add_action_button(root: Control, caption: String, offset: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(88, 64)
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.position = offset
    button.add_theme_font_size_override("font_size", 16)
    root.add_child(button)
    if action == "run":
        button.button_down.connect(func(): if is_instance_valid(player): player.touch_run = true)
        button.button_up.connect(func(): if is_instance_valid(player): player.touch_run = false)
    elif action == "jump":
        button.pressed.connect(func(): if is_instance_valid(player): player.touch_jump = true)
    else:
        button.pressed.connect(_show_shop)

func _on_joystick_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and joystick_touch == -1:
            joystick_touch = event.index
            joystick_active = true
            _set_joystick(event.position)
        elif not event.pressed and event.index == joystick_touch:
            joystick_touch = -1
            joystick_active = false
            if is_instance_valid(player): player.touch_direction = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        _set_joystick(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        joystick_active = event.pressed
        if not joystick_active and is_instance_valid(player):
            player.touch_direction = Vector2.ZERO
    elif event is InputEventMouseMotion and joystick_active:
        _set_joystick(event.position)

func _set_joystick(local_position: Vector2) -> void:
    var delta := local_position - Vector2(80, 80)
    if is_instance_valid(player):
        player.touch_direction = Vector2(delta.x, delta.y).limit_length(joystick_radius) / joystick_radius

func _draw_joystick(control: Control) -> void:
    control.draw_circle(Vector2(80, 80), joystick_radius, Color(0.05, 0.05, 0.05, 0.35))
    control.draw_circle(Vector2(80, 80) + (player.touch_direction * joystick_radius if is_instance_valid(player) else Vector2.ZERO), 30, Color(0.85, 0.85, 0.9, 0.75))

func _update_money(amount: int) -> void:
    if is_instance_valid(money_label): money_label.text = "R$ " + str(amount)

func _update_inventory(items: Dictionary) -> void:
    if is_instance_valid(inventory_label): inventory_label.text = "Itens na mochila: " + str(RPState.get_inventory_count())

func _show_message(message: String) -> void:
    message_label.text = message

func _show_shop() -> void:
    var first_item := "drone_recon"
    if RPState.purchase_item(first_item):
        _update_money(RPState.money)
