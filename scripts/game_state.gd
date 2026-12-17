extends Node

signal money_changed(amount: int)
signal inventory_changed(items: Dictionary)
signal bank_changed(balance: int, transactions: Array)
signal family_changed(name: String, treasury: int)
signal notification(message: String)

var save_path := "user://rp_save.json"
var active_account := ""
var character_name := ""
var character_style := "Estilo casual"
var character_gender := "male"

func set_character_gender(value: String) -> void:
    character_gender = "female" if value.to_lower() == "female" else "male"
    save_game()
const MAX_CURRENCY := 2000000000
const MAX_ITEM_COUNT := 999
const CATALOG := {
    "celular_basico": {"name": "Celular básico", "price": 800, "store": "electronics"},
    "caixa_som": {"name": "Caixa de som", "price": 1200, "store": "electronics"},
    "paredao": {"name": "Paredão", "price": 3500, "store": "electronics"},
    "drone_recon": {"name": "Drone de reconhecimento", "price": 4500, "store": "electronics"},
    "carro_popular": {"name": "Carro popular", "price": 18000, "store": "dealership", "model": "hatchback_popular", "vehicle": true, "speed": 14.0},
    "sedan_medio": {"name": "Sedã médio", "price": 32000, "store": "dealership", "model": "sedan_medio", "vehicle": true, "speed": 16.0},
    "suv_luxo": {"name": "SUV de luxo", "price": 68000, "store": "dealership", "model": "suv_luxo", "vehicle": true, "speed": 15.0},
    "moto_esportiva": {"name": "Moto esportiva", "price": 28000, "store": "mobility", "model": "moto_esportiva", "vehicle": true, "speed": 20.0},
    "moto_urbana": {"name": "Moto urbana", "price": 16000, "store": "mobility", "model": "moto_urbana", "vehicle": true, "speed": 16.0},
    "bicicleta": {"name": "Bicicleta", "price": 1800, "store": "mobility", "model": "bicicleta", "vehicle": true, "speed": 7.0},
    "patinete_eletrico": {"name": "Patinete elétrico", "price": 3200, "store": "mobility", "model": "patinete_eletrico", "vehicle": true, "speed": 10.0},
    "skateboard": {"name": "Skate", "price": 900, "store": "mobility", "model": "skateboard", "vehicle": true, "speed": 8.0},
    "patins": {"name": "Patins", "price": 1100, "store": "mobility", "model": "patins", "vehicle": true, "speed": 22.2}
}

var money: int = 5000
var inventory: Dictionary = {}
var deliveries_completed: int = 0
var delivery_earnings: int = 0
var jobs_completed: int = 0
var job_earnings: int = 0
var daily_reward_last_claim := ""
var daily_reward_streak: int = 0
var daily_reward_total: int = 0
var bank_balance: int = 0
var bank_transactions: Array = []
var parked_car_position := Vector3(0, 0, 4)
var player_position := Vector3(0, 1, 0)
var vehicle_fuel: float = 100.0
var vehicle_health: float = 100.0
var garage_car_stored := false
var owns_home := false
var family_name := ""
var family_treasury := 0

func _ready() -> void:
    load_game()


func set_active_account(username: String) -> void:
    active_account = username.strip_edges().to_lower()
    save_path = "user://rp_save_" + active_account + ".json"
    money = 5000
    inventory.clear()
    deliveries_completed = 0
    delivery_earnings = 0
    jobs_completed = 0
    job_earnings = 0
    daily_reward_last_claim = ""
    daily_reward_streak = 0
    daily_reward_total = 0
    bank_balance = 0
    bank_transactions.clear()
    parked_car_position = Vector3(0, 0, 4)
    player_position = Vector3(0, 1, 0)
    vehicle_fuel = 100.0
    vehicle_health = 100.0
    garage_car_stored = false
    owns_home = false
    family_name = ""
    family_treasury = 0
    load_game()
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
    bank_changed.emit(bank_balance, bank_transactions.duplicate(true))
    family_changed.emit(family_name, family_treasury)

func add_money(amount: int) -> void:
    if amount <= 0:
        return
    money = mini(MAX_CURRENCY, money + amount)
    money_changed.emit(money)
    save_game()

func spend_money(amount: int) -> bool:
    if amount <= 0 or money < amount:
        notification.emit("Saldo insuficiente.")
        return false
    money -= amount
    money_changed.emit(money)
    save_game()
    return true

func get_delivery_reward() -> int:
    if deliveries_completed >= 30:
        return 1350
    if deliveries_completed >= 15:
        return 1100
    if deliveries_completed >= 5:
        return 900
    return 750

func complete_delivery(reward: int = -1) -> int:
    var final_reward := get_delivery_reward() if reward < 0 else reward
    if final_reward <= 0:
        return 0
    deliveries_completed += 1
    delivery_earnings += final_reward
    add_money(final_reward)
    return final_reward

func get_job_career_rank() -> String:
    if jobs_completed >= 60:
        return "Lenda do Trabalho"
    if jobs_completed >= 30:
        return "Especialista"
    if jobs_completed >= 15:
        return "Profissional"
    if jobs_completed >= 5:
        return "Trabalhador"
    return "Novato"

func get_job_career_progress() -> String:
    if jobs_completed >= 60:
        return "Nível máximo"
    var next_goal := 5 if jobs_completed < 5 else 15 if jobs_completed < 15 else 30 if jobs_completed < 30 else 60
    return str(jobs_completed) + "/" + str(next_goal) + " serviços para o próximo nível"

func complete_pedestrian_job(reward: int) -> String:
    if reward <= 0:
        return get_job_career_rank()
    jobs_completed = mini(1000000, jobs_completed + 1)
    job_earnings = mini(MAX_CURRENCY, job_earnings + reward)
    add_money(reward)
    return get_job_career_rank() + " — " + get_job_career_progress()

func get_daily_reward_amount() -> int:
    return mini(2000, 500 + maxi(0, daily_reward_streak) * 250)

func can_claim_daily_reward() -> bool:
    return daily_reward_last_claim != Time.get_date_string_from_system()

func claim_daily_reward() -> int:
    var today := Time.get_date_string_from_system()
    if daily_reward_last_claim == today:
        notification.emit("Bônus diário já resgatado. Volte amanhã!")
        return 0
    var yesterday_dict := Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_system() - 86400)
    var yesterday := "%04d-%02d-%02d" % [int(yesterday_dict.year), int(yesterday_dict.month), int(yesterday_dict.day)]
    daily_reward_streak = mini(6, daily_reward_streak + 1) if daily_reward_last_claim == yesterday else 0
    var reward := get_daily_reward_amount()
    if money > MAX_CURRENCY - reward:
        notification.emit("Não há espaço suficiente na carteira para receber o bônus.")
        return 0
    daily_reward_last_claim = today
    daily_reward_total = mini(MAX_CURRENCY, daily_reward_total + reward)
    add_money(reward)
    notification.emit("Bônus diário recebido: R$ " + str(reward) + "! Sequência: " + str(daily_reward_streak + 1) + "/7 dias.")
    return reward

func deposit_money(amount: int) -> bool:
    if amount <= 0 or money < amount:
        notification.emit("Saldo insuficiente para depósito.")
        return false
    if bank_balance > MAX_CURRENCY - amount:
        notification.emit("O saldo bancário atingiu o limite permitido.")
        return false
    money -= amount
    bank_balance += amount
    _record_bank_transaction("Depósito", amount)
    money_changed.emit(money)
    bank_changed.emit(bank_balance, bank_transactions.duplicate(true))
    notification.emit("Depósito realizado: R$ " + str(amount))
    save_game()
    return true

func withdraw_money(amount: int) -> bool:
    if amount <= 0 or bank_balance < amount:
        notification.emit("Saldo bancário insuficiente.")
        return false
    if money > MAX_CURRENCY - amount:
        notification.emit("A carteira atingiu o limite permitido.")
        return false
    bank_balance -= amount
    money += amount
    _record_bank_transaction("Saque", amount)
    money_changed.emit(money)
    bank_changed.emit(bank_balance, bank_transactions.duplicate(true))
    notification.emit("Saque realizado: R$ " + str(amount))
    save_game()
    return true

func _record_bank_transaction(kind: String, amount: int) -> void:
    bank_transactions.push_front({"type": kind, "amount": amount, "balance": bank_balance})
    while bank_transactions.size() > 10:
        bank_transactions.pop_back()

func purchase_item(item_id: String) -> bool:
    if not CATALOG.has(item_id):
        notification.emit("Produto não encontrado.")
        return false
    var item: Dictionary = CATALOG[item_id]
    var price: int = int(item["price"])
    if money < price:
        notification.emit("Dinheiro insuficiente.")
        return false
    if int(inventory.get(item_id, 0)) >= MAX_ITEM_COUNT:
        notification.emit("Você já atingiu o limite desse item na mochila.")
        return false
    money -= price
    inventory[item_id] = int(inventory.get(item_id, 0)) + 1
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
    bank_changed.emit(bank_balance, bank_transactions.duplicate(true))
    notification.emit(str(item["name"]) + " comprado!")
    save_game()
    return true

func apply_network_profile(profile: Dictionary, message: String = "") -> void:
    money = clampi(int(profile.get("money", money)), 0, MAX_CURRENCY)
    bank_balance = clampi(int(profile.get("bank_balance", bank_balance)), 0, MAX_CURRENCY)
    var incoming_inventory: Variant = profile.get("inventory", inventory)
    if typeof(incoming_inventory) == TYPE_DICTIONARY:
        inventory.clear()
        for item_id in incoming_inventory.keys():
            if CATALOG.has(str(item_id)):
                var count := clampi(int(incoming_inventory[item_id]), 0, MAX_ITEM_COUNT)
                if count > 0:
                    inventory[str(item_id)] = count
    var incoming_transactions: Variant = profile.get("bank_transactions", bank_transactions)
    if typeof(incoming_transactions) == TYPE_ARRAY:
        bank_transactions = incoming_transactions.duplicate(true)
        while bank_transactions.size() > 10:
            bank_transactions.pop_back()
    deliveries_completed = maxi(0, int(profile.get("deliveries_completed", deliveries_completed)))
    delivery_earnings = maxi(0, int(profile.get("delivery_earnings", delivery_earnings)))
    jobs_completed = clampi(int(profile.get("jobs_completed", jobs_completed)), 0, 1000000)
    job_earnings = clampi(int(profile.get("job_earnings", job_earnings)), 0, MAX_CURRENCY)
    owns_home = bool(profile.get("owns_home", owns_home))
    family_name = str(profile.get("family_name", family_name))
    family_treasury = maxi(0, int(profile.get("family_treasury", family_treasury)))
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
    bank_changed.emit(bank_balance, bank_transactions.duplicate(true))
    family_changed.emit(family_name, family_treasury)
    if not message.is_empty():
        notification.emit(message)
    save_game()

func get_inventory_count() -> int:
    var total := 0
    for amount in inventory.values():
        total += int(amount)
    return total

func save_game() -> void:
    var data := {"money": money, "inventory": inventory, "deliveries_completed": deliveries_completed, "delivery_earnings": delivery_earnings, "jobs_completed": jobs_completed, "job_earnings": job_earnings, "daily_reward_last_claim": daily_reward_last_claim, "daily_reward_streak": daily_reward_streak, "daily_reward_total": daily_reward_total, "bank_balance": bank_balance, "bank_transactions": bank_transactions, "parked_car_position": [parked_car_position.x, parked_car_position.y, parked_car_position.z], "player_position": [player_position.x, player_position.y, player_position.z], "vehicle_fuel": vehicle_fuel, "vehicle_health": vehicle_health, "garage_car_stored": garage_car_stored, "owns_home": owns_home, "family_name": family_name, "family_treasury": family_treasury, "character_gender": character_gender}
    var file := FileAccess.open(save_path, FileAccess.WRITE)
    if file == null:
        push_warning("Não foi possível salvar o progresso.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    if is_instance_valid(RPNetwork):
        RPNetwork.publish_profile_snapshot({
            "money": money,
            "bank_balance": bank_balance,
            "inventory": inventory.duplicate(true),
            "deliveries_completed": deliveries_completed,
            "delivery_earnings": delivery_earnings,
            "jobs_completed": jobs_completed,
            "job_earnings": job_earnings,
            "owns_home": owns_home,
            "family_name": family_name,
            "family_treasury": family_treasury
        })

func load_game() -> void:
    if not FileAccess.file_exists(save_path):
        return
    var file := FileAccess.open(save_path, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    money = clampi(int(parsed.get("money", money)), 0, MAX_CURRENCY)
    vehicle_fuel = clampf(float(parsed.get("vehicle_fuel", 100.0)), 0.0, 100.0)
    vehicle_health = clampf(float(parsed.get("vehicle_health", 100.0)), 0.0, 100.0)
    garage_car_stored = bool(parsed.get("garage_car_stored", false))
    owns_home = bool(parsed.get("owns_home", false))
    family_name = str(parsed.get("family_name", ""))
    family_treasury = clampi(int(parsed.get("family_treasury", 0)), 0, MAX_CURRENCY)
    character_gender = "female" if str(parsed.get("character_gender", "male")) == "female" else "male"
    deliveries_completed = maxi(0, int(parsed.get("deliveries_completed", 0)))
    delivery_earnings = maxi(0, int(parsed.get("delivery_earnings", 0)))
    jobs_completed = clampi(int(parsed.get("jobs_completed", 0)), 0, 1000000)
    job_earnings = clampi(int(parsed.get("job_earnings", 0)), 0, MAX_CURRENCY)
    daily_reward_last_claim = str(parsed.get("daily_reward_last_claim", ""))
    daily_reward_streak = clampi(int(parsed.get("daily_reward_streak", 0)), 0, 6)
    daily_reward_total = clampi(int(parsed.get("daily_reward_total", 0)), 0, MAX_CURRENCY)
    bank_balance = clampi(int(parsed.get("bank_balance", 0)), 0, MAX_CURRENCY)
    var saved_transactions: Variant = parsed.get("bank_transactions", [])
    if typeof(saved_transactions) == TYPE_ARRAY:
        bank_transactions = saved_transactions.duplicate(true)
        while bank_transactions.size() > 10:
            bank_transactions.pop_back()
    var saved_player_position: Variant = parsed.get("player_position", [0, 1, 0])
    if typeof(saved_player_position) == TYPE_ARRAY and saved_player_position.size() == 3:
        player_position = Vector3(float(saved_player_position[0]), float(saved_player_position[1]), float(saved_player_position[2]))
    var saved_car_position: Variant = parsed.get("parked_car_position", [0, 0, 4])
    if typeof(saved_car_position) == TYPE_ARRAY and saved_car_position.size() == 3:
        parked_car_position = Vector3(float(saved_car_position[0]), float(saved_car_position[1]), float(saved_car_position[2]))
    var saved_inventory: Variant = parsed.get("inventory", {})
    if typeof(saved_inventory) == TYPE_DICTIONARY:
        inventory.clear()
        for item_id in saved_inventory.keys():
            if CATALOG.has(str(item_id)):
                var count := clampi(int(saved_inventory[item_id]), 0, MAX_ITEM_COUNT)
                if count > 0:
                    inventory[str(item_id)] = count
    money_changed.emit(money)
    inventory_changed.emit(inventory.duplicate(true))
