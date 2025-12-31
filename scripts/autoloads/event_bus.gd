extends Node
## EventBus Autoload
## Central hub for game-wide signals to decouple systems

# Game flow events
signal game_started
signal game_ended
signal day_started(day_number: int)
signal day_ended(day_number: int)

# Job events
signal job_available(job_data: Dictionary)
signal job_accepted(job_data: Dictionary)
signal job_started(job_data: Dictionary)
signal job_completed(job_data: Dictionary, reward: int, rating: float)
signal job_failed(job_data: Dictionary, reason: String)
signal job_progress_updated(cleanliness: float)

# Cleaning events
signal stain_cleaned(stain_type: String, surface_type: String)
signal surface_fully_cleaned(surface_id: String)
signal cleaning_started(target: Node)
signal cleaning_stopped

# Chemistry events
signal chemical_mixed(result: Dictionary)
signal recipe_discovered(recipe_id: String)
signal dangerous_mix_attempted(ingredients: Array)

# Inventory events
signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)
signal item_used(item_id: String)
signal inventory_full

# Economy events
signal money_earned(amount: int, source: String)
signal money_spent(amount: int, item: String)
signal purchase_failed(reason: String)

# Progression events
signal xp_gained(branch: String, amount: int)
signal level_up(branch: String, new_level: int)
signal skill_unlocked(skill_id: String)
signal reputation_changed(rep_type: String, new_value: float)
signal achievement_unlocked(achievement_id: String)

# Player events
signal player_spawned(player: Node)
signal player_energy_changed(current: float, max_val: float)
signal player_rested
signal tool_equipped(tool_id: String)
signal tool_unequipped

# UI events
signal notification_requested(message: String, type: String)
signal dialog_requested(dialog_data: Dictionary)
signal ui_opened(ui_name: String)
signal ui_closed(ui_name: String)

# Location events
signal location_entered(location_id: String)
signal location_exited(location_id: String)
signal travel_started(destination: String)
signal travel_completed(destination: String)

# Time events
signal time_advanced(hours: float)
signal time_of_day_changed(period: String)  # morning, afternoon, evening, night
