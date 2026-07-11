extends Node

const CROP_ROTROOT: String = "rotroot"
const CROP_MOON_MELON: String = "moon_melon"
const CROP_BONE_BERRY: String = "bone_berry"
const ZOMBIE_FARMHAND: String = "farmhand"
const ZOMBIE_SPRINTER: String = "sprinter"
const ZOMBIE_BRUTE: String = "brute"
const STARTING_COINS: int = 10
const STARTING_ROTROOT_STORAGE: int = 2
const STARTING_FARMHANDS: int = 1
const CROP_ORDER: Array[String] = [CROP_ROTROOT, CROP_MOON_MELON, CROP_BONE_BERRY]
const ZOMBIE_ORDER: Array[String] = [ZOMBIE_FARMHAND, ZOMBIE_SPRINTER, ZOMBIE_BRUTE]
const CROP_DATA: Dictionary = {
	"rotroot": {
		"display_name": "Rotroot",
		"growth_time": 8.0,
		"harvest_value": 3,
		"seed_cost": 2,
		"starting_seeds": 5,
	},
	"moon_melon": {
		"display_name": "Moon Melon",
		"growth_time": 15.0,
		"harvest_value": 8,
		"seed_cost": 5,
		"starting_seeds": 3,
	},
	"bone_berry": {
		"display_name": "Bone Berry",
		"growth_time": 25.0,
		"harvest_value": 15,
		"seed_cost": 10,
		"starting_seeds": 1,
	},
}
const ZOMBIE_DATA: Dictionary = {
	"farmhand": {
		"display_name": "Farmhand Zombie",
		"short_name": "Farmhand",
		"count_name": "Farmhands",
		"coin_cost": 10,
		"crop_cost_id": CROP_ROTROOT,
		"crop_cost": 2,
		"health": 4,
		"damage": 1,
		"move_speed": 125.0,
		"attack_cooldown": 0.7,
	},
	"sprinter": {
		"display_name": "Sprinter Zombie",
		"short_name": "Sprinter",
		"count_name": "Sprinters",
		"coin_cost": 15,
		"crop_cost_id": CROP_MOON_MELON,
		"crop_cost": 1,
		"health": 2,
		"damage": 1,
		"move_speed": 185.0,
		"attack_cooldown": 0.4,
	},
	"brute": {
		"display_name": "Brute Zombie",
		"short_name": "Brute",
		"count_name": "Brutes",
		"coin_cost": 25,
		"crop_cost_id": CROP_BONE_BERRY,
		"crop_cost": 1,
		"health": 8,
		"damage": 2,
		"move_speed": 80.0,
		"attack_cooldown": 1.1,
	},
}

var coins: int = 0
var selected_crop_id: String = CROP_ROTROOT
var selected_zombie_id: String = ZOMBIE_FARMHAND
var seed_counts: Dictionary = {}
var harvested_crop_counts: Dictionary = {}
var zombie_counts: Dictionary = {}
var farm_plot_states: Dictionary = {}
var selected_destination_id: String = ""
var selected_squad: Dictionary = {}
var active_raid_squad: Dictionary = {}
var raid_in_progress: bool = false


func _ready() -> void:
	reset_new_game()


func reset_new_game() -> void:
	coins = STARTING_COINS
	selected_crop_id = CROP_ROTROOT
	selected_zombie_id = ZOMBIE_FARMHAND
	_reset_seed_counts()
	_reset_harvested_crop_counts()
	_reset_zombie_counts()
	clear_all_farm_plots()
	selected_destination_id = ""
	reset_selected_squad()
	clear_active_raid()


func get_plot_key(grid_position: Vector2i) -> String:
	return "%d,%d" % [grid_position.x, grid_position.y]


func plant_farm_plot(grid_position: Vector2i, crop_id: String, growth_time: float) -> bool:
	if crop_id == "" or growth_time <= 0.0:
		return false

	var plot_key: String = get_plot_key(grid_position)
	if farm_plot_states.has(plot_key):
		return false

	farm_plot_states[plot_key] = {
		"crop_id": crop_id,
		"planted_at_unix_time": float(Time.get_unix_time_from_system()),
		"growth_time": growth_time,
	}
	return true


func get_farm_plot_state(grid_position: Vector2i) -> Dictionary:
	var plot_key: String = get_plot_key(grid_position)
	var plot_state: Variant = farm_plot_states.get(plot_key, {})
	if not plot_state is Dictionary:
		return {}

	return (plot_state as Dictionary).duplicate(true)


func clear_farm_plot(grid_position: Vector2i) -> void:
	farm_plot_states.erase(get_plot_key(grid_position))


func clear_all_farm_plots() -> void:
	farm_plot_states.clear()


func reset_selected_squad() -> void:
	selected_squad.clear()
	for zombie_id in ZOMBIE_ORDER:
		selected_squad[zombie_id] = 0


func get_selected_squad_count(zombie_id: String) -> int:
	return int(selected_squad.get(zombie_id, 0))


func get_total_selected_squad_size() -> int:
	var total_size: int = 0
	for zombie_id in ZOMBIE_ORDER:
		total_size += get_selected_squad_count(zombie_id)
	return total_size


func can_add_to_squad(zombie_id: String, maximum_size: int = 5) -> bool:
	if not ZOMBIE_ORDER.has(zombie_id):
		return false

	if get_total_selected_squad_size() >= maximum_size:
		return false

	return get_selected_squad_count(zombie_id) < get_zombie_count(zombie_id)


func add_to_squad(zombie_id: String, maximum_size: int = 5) -> bool:
	if not can_add_to_squad(zombie_id, maximum_size):
		return false

	selected_squad[zombie_id] = get_selected_squad_count(zombie_id) + 1
	return true


func remove_from_squad(zombie_id: String) -> bool:
	var selected_count: int = get_selected_squad_count(zombie_id)
	if selected_count <= 0:
		return false

	selected_squad[zombie_id] = selected_count - 1
	return true


func can_begin_selected_raid() -> bool:
	if raid_in_progress:
		return false

	if selected_destination_id != "abandoned_market":
		return false

	var squad_size: int = get_total_selected_squad_size()
	if squad_size < 1 or squad_size > 5:
		return false

	for zombie_id in ZOMBIE_ORDER:
		var selected_count: int = get_selected_squad_count(zombie_id)
		if selected_count < 0:
			return false

		if selected_count > get_zombie_count(zombie_id):
			return false

	return true


func begin_selected_raid() -> bool:
	if not can_begin_selected_raid():
		return false

	var deployed_squad: Dictionary = {}
	for zombie_id in ZOMBIE_ORDER:
		deployed_squad[zombie_id] = get_selected_squad_count(zombie_id)

	for zombie_id in ZOMBIE_ORDER:
		var selected_count: int = int(deployed_squad.get(zombie_id, 0))
		if selected_count > get_zombie_count(zombie_id):
			return false

	active_raid_squad.clear()
	for zombie_id in ZOMBIE_ORDER:
		var deployed_count: int = int(deployed_squad.get(zombie_id, 0))
		active_raid_squad[zombie_id] = deployed_count
		if deployed_count > 0:
			zombie_counts[zombie_id] = get_zombie_count(zombie_id) - deployed_count

	raid_in_progress = true
	reset_selected_squad()
	return true


func finish_active_raid() -> void:
	clear_active_raid()
	selected_destination_id = ""


func clear_active_raid() -> void:
	active_raid_squad.clear()
	for zombie_id in ZOMBIE_ORDER:
		active_raid_squad[zombie_id] = 0
	raid_in_progress = false


func get_seed_count(crop_id: String) -> int:
	return int(seed_counts.get(crop_id, 0))


func get_harvested_crop_count(crop_id: String) -> int:
	return int(harvested_crop_counts.get(crop_id, 0))


func get_zombie_count(zombie_id: String) -> int:
	return int(zombie_counts.get(zombie_id, 0))


func get_crop_display_name(crop_id: String) -> String:
	return str(CROP_DATA[crop_id]["display_name"])


func get_crop_growth_time(crop_id: String) -> float:
	return float(CROP_DATA[crop_id]["growth_time"])


func get_crop_harvest_value(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["harvest_value"])


func get_crop_seed_cost(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["seed_cost"])


func get_crop_starting_seeds(crop_id: String) -> int:
	return int(CROP_DATA[crop_id]["starting_seeds"])


func get_zombie_display_name(zombie_id: String) -> String:
	return str(ZOMBIE_DATA[zombie_id]["display_name"])


func get_zombie_short_name(zombie_id: String) -> String:
	return str(ZOMBIE_DATA[zombie_id]["short_name"])


func get_zombie_count_name(zombie_id: String) -> String:
	return str(ZOMBIE_DATA[zombie_id]["count_name"])


func get_zombie_coin_cost(zombie_id: String) -> int:
	return int(ZOMBIE_DATA[zombie_id]["coin_cost"])


func get_zombie_crop_cost_id(zombie_id: String) -> String:
	return str(ZOMBIE_DATA[zombie_id]["crop_cost_id"])


func get_zombie_crop_cost(zombie_id: String) -> int:
	return int(ZOMBIE_DATA[zombie_id]["crop_cost"])


func get_zombie_health(zombie_id: String) -> int:
	return int(ZOMBIE_DATA[zombie_id]["health"])


func get_zombie_damage(zombie_id: String) -> int:
	return int(ZOMBIE_DATA[zombie_id]["damage"])


func get_zombie_move_speed(zombie_id: String) -> float:
	return float(ZOMBIE_DATA[zombie_id]["move_speed"])


func get_zombie_attack_cooldown(zombie_id: String) -> float:
	return float(ZOMBIE_DATA[zombie_id]["attack_cooldown"])


func spend_seed(crop_id: String, amount: int = 1) -> bool:
	if get_seed_count(crop_id) < amount:
		return false

	seed_counts[crop_id] = get_seed_count(crop_id) - amount
	return true


func buy_seed(crop_id: String) -> bool:
	var seed_cost: int = get_crop_seed_cost(crop_id)
	if coins < seed_cost:
		return false

	coins -= seed_cost
	seed_counts[crop_id] = get_seed_count(crop_id) + 1
	return true


func harvest_crop(crop_id: String) -> void:
	coins += get_crop_harvest_value(crop_id)
	harvested_crop_counts[crop_id] = get_harvested_crop_count(crop_id) + 1


func can_raise_zombie(zombie_id: String) -> bool:
	var crop_cost_id: String = get_zombie_crop_cost_id(zombie_id)
	return coins >= get_zombie_coin_cost(zombie_id) and get_harvested_crop_count(crop_cost_id) >= get_zombie_crop_cost(zombie_id)


func raise_zombie(zombie_id: String) -> bool:
	if not can_raise_zombie(zombie_id):
		return false

	var crop_cost_id: String = get_zombie_crop_cost_id(zombie_id)
	coins -= get_zombie_coin_cost(zombie_id)
	harvested_crop_counts[crop_cost_id] = get_harvested_crop_count(crop_cost_id) - get_zombie_crop_cost(zombie_id)
	zombie_counts[zombie_id] = get_zombie_count(zombie_id) + 1
	return true


func remove_stored_zombie(zombie_id: String) -> bool:
	if get_zombie_count(zombie_id) <= 0:
		return false

	zombie_counts[zombie_id] = get_zombie_count(zombie_id) - 1
	return true


func restore_zombie(zombie_id: String) -> void:
	zombie_counts[zombie_id] = get_zombie_count(zombie_id) + 1


func _reset_seed_counts() -> void:
	seed_counts.clear()
	for crop_id in CROP_ORDER:
		seed_counts[crop_id] = get_crop_starting_seeds(crop_id)


func _reset_harvested_crop_counts() -> void:
	harvested_crop_counts.clear()
	for crop_id in CROP_ORDER:
		harvested_crop_counts[crop_id] = 0
	harvested_crop_counts[CROP_ROTROOT] = STARTING_ROTROOT_STORAGE


func _reset_zombie_counts() -> void:
	zombie_counts.clear()
	for zombie_id in ZOMBIE_ORDER:
		zombie_counts[zombie_id] = 0
	zombie_counts[ZOMBIE_FARMHAND] = STARTING_FARMHANDS
