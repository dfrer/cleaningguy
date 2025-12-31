extends Node
class_name Wallet
## Manages player money and transactions

signal money_changed(current: int, delta: int)
signal transaction_failed(reason: String)

## Current money amount
var current_money: int = 100  # Starting money

## Statistics
var lifetime_earned: int = 0
var lifetime_spent: int = 0


func _ready() -> void:
	pass


## Add money to wallet
func add_money(amount: int) -> void:
	if amount <= 0:
		return
	
	current_money += amount
	lifetime_earned += amount
	
	money_changed.emit(current_money, amount)
	EventBus.money_earned.emit(amount)


## Remove money from wallet
func remove_money(amount: int) -> bool:
	if amount <= 0:
		return true
	
	if not can_afford(amount):
		transaction_failed.emit("Not enough money")
		return false
	
	current_money -= amount
	lifetime_spent += amount
	
	money_changed.emit(current_money, -amount)
	EventBus.money_spent.emit(amount)
	return true


## Check if player can afford an amount
func can_afford(amount: int) -> bool:
	return current_money >= amount


## Get current balance
func get_balance() -> int:
	return current_money


## Get formatted money string
func get_formatted_balance() -> String:
	return "$%d" % current_money


## Transfer money (buy something)
func purchase(cost: int, item_name: String = "") -> bool:
	if not can_afford(cost):
		transaction_failed.emit("Cannot afford " + item_name)
		return false
	
	remove_money(cost)
	return true


## Receive payment (job reward)
func receive_payment(amount: int, source: String = "") -> void:
	add_money(amount)


## Get statistics
func get_stats() -> Dictionary:
	return {
		"current": current_money,
		"lifetime_earned": lifetime_earned,
		"lifetime_spent": lifetime_spent,
		"net_profit": lifetime_earned - lifetime_spent
	}


## Get save data
func get_save_data() -> Dictionary:
	return {
		"current_money": current_money,
		"lifetime_earned": lifetime_earned,
		"lifetime_spent": lifetime_spent
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	current_money = data.get("current_money", 100)
	lifetime_earned = data.get("lifetime_earned", 0)
	lifetime_spent = data.get("lifetime_spent", 0)
