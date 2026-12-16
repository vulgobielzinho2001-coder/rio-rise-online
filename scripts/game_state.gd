extends Node

signal money_changed(amount: int)
signal inventory_changed(items: Dictionary)
signal notification(message: String)

const SAVE_PATH := "user://rp_save.json"
const CATALOG := {
    "celular_basico": {"name": "Celular básico", "price": 800},
    "caixa_som": {"name": "Caixa de som", "price": 1200},
    "paredao": {"name": "Paredão", "price": 3500},
    "drone_recon": {"name": "Drone de reconhecimento", "price": 4500}
}

var money: int = 5000
var inventory: Dictionary = {}
var deliveries_completed: int = 0
var delivery_earnings: int = 0
var bank_balance: int = 0

func _ready() -> void:
    load_game()

func add_money(amount: int) -> void:
    if amount <= 0:
        return
    money += amount
    money_changed.emit(money)
    save_game()

func complete_delivery(reward: int = 750) -> void:
    if reward <= 0:
        return
    deliveries_completed += 1
    delivery_earnings += reward
    add_money(reward)

func deposit_money(amount: int) -> bool:
    if amount <= 0 or money < amount:
        notification.emit("Saldo insuficiente para depósito.")
        return false
    money -= amount
    bank_balance += amount
    money_changed.emit(money)
    notification.emit("Depósito realizado: R$ " + str(amount))
    save_game()
    return true

func withdraw_money(amount: int) -> bool:
    if amount <= 0 or bank_balance < amount:
        notification.emit("Saldo bancário insuficiente.")
        return false
    bank_balance -= amount
    money += amount
    money_changed.emit(money)
    notification.emit("Saque realizado: R$ " + str(amount))
    save_game()
    return true

func purchase_item(item_id: String) -> bool:
    if not CATALOG.has(item_id):
        notification.emit("Produto não encontrado.")
        return false
    var item: Dictionary = CATALOG[item_id]
    var price: int = int(item["price"])
    if money < price:
        notification.emit("Dinheiro insuficiente.")
        return false
    money -= price
    inventory[item_id] = int(inventory.get(item_id, 0)) + 1
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
    notification.emit(str(item["name"]) + " comprado!")
    save_game()
    return true

func get_inventory_count() -> int:
    var total := 0
    for amount in inventory.values():
        total += int(amount)
    return total

func save_game() -> void:
    var data := {"money": money, "inventory": inventory, "deliveries_completed": deliveries_completed, "delivery_earnings": delivery_earnings, "bank_balance": bank_balance}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Não foi possível salvar o progresso.")
        return
    file.store_string(JSON.stringify(data))
    file.close()

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    money = maxi(0, int(parsed.get("money", money)))
    deliveries_completed = maxi(0, int(parsed.get("deliveries_completed", 0)))
    delivery_earnings = maxi(0, int(parsed.get("delivery_earnings", 0)))
    bank_balance = maxi(0, int(parsed.get("bank_balance", 0)))
    var saved_inventory: Variant = parsed.get("inventory", {})
    if typeof(saved_inventory) == TYPE_DICTIONARY:
        inventory = saved_inventory
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
