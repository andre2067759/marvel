extends Node

const SAVE_DIR := "user://saves"
const SAVE_VERSION := 3

var player: Dictionary = {}
var inventory: Array = []
var roster: Array = []
var active_companion_id: String = ""
var quests: Array = []
var side_quests: Array = []
var achievements: Array = []
var factions: Dictionary = {"Avengers": 0, "S.H.I.E.L.D.": 0, "Guardians": 0, "Hydra": 0}
var world_flags: Dictionary = {}
var story_log: Array = []
var credits: int = 250
var current_dimension: String = "New York — Terra-616"
var reputation: int = 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))

func _starting_skill_for_power(power_name: String) -> String:
	var file := FileAccess.open("res://data/powers.json", FileAccess.READ)
	if file == null:
		return "Impulso primordiale"
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return "Impulso primordiale"
	for tree in parsed.get("trees", []):
		if typeof(tree) == TYPE_DICTIONARY and str(tree.get("name", "")) == power_name:
			var branches: Variant = tree.get("branches", [])
			if typeof(branches) == TYPE_ARRAY and not branches.is_empty():
				return str(branches[0])
	return "Impulso primordiale"

func start_new_game(hero_name: String, origin: String, power: String, difficulty: String) -> void:
	player = {"name": hero_name.strip_edges() if not hero_name.strip_edges().is_empty() else "Nova",
		"origin": origin, "power": power, "difficulty": difficulty, "level": 1,
		"xp": 0, "xp_next": 100, "hp": 120, "max_hp": 120, "energy": 60,
		"max_energy": 60, "attack": 16, "defense": 8, "base_attack": 16, "base_defense": 8, "form_bonus_attack": 0, "equipment": {"weapon": {}, "armor": {}, "artifact": {}}, "talent_points": 0,
		"skills": [_starting_skill_for_power(power)], "evolution": 0, "form": "Normale",
		"relationship": {}, "rival": "", "faction": "Indipendente"}
	match origin:
		"Esperimento":
			player["max_hp"] += 15
			player["hp"] += 15
			player["base_attack"] += 2
			player["attack"] += 2
		"Erede mistico":
			player["max_energy"] += 20
			player["energy"] += 20
			player["base_defense"] += 2
			player["defense"] += 2
		"Tecnologia aliena":
			player["base_attack"] += 1
			player["attack"] += 1
			player["base_defense"] += 2
			player["defense"] += 2
			player["starting_credits_bonus"] = 50
		"Mutazione":
			player["max_hp"] += 30
			player["hp"] += 30
			player["base_defense"] += 1
			player["defense"] += 1
		"Variante temporale":
			player["max_energy"] += 10
			player["energy"] += 10
			player["base_attack"] += 2
			player["attack"] += 2
	inventory = [{"id":"medkit","name":"Kit medico","rarity":"Comune","type":"consumable","count":3,"power":45},
		{"id":"quantum_shard","name":"Scheggia quantica","rarity":"Raro","type":"material","count":2}]
	roster = [{"id":"spider_ally","name":"Ragno Cremisi","role":"Assaltatore","level":1,"loyalty":50,"bond":0,"hp":90}]
	active_companion_id = "spider_ally"
	quests = [{"id":"first_signal","name":"Un segnale dall'impossibile","description":"Indaga sull'anomalia energetica a Manhattan.","status":"active","step":0,"steps":["Raggiungi il punto d'impatto","Sconfiggi i droni dimensionali","Decidi a chi affidare il nucleo"]}]
	side_quests = []
	achievements.clear()
	story_log.clear()
	world_flags.clear()
	credits = 250 + int(player.get("starting_credits_bonus", 0))
	reputation = 0
	current_dimension = "New York — Terra-616"
	add_log("La frattura si apre sopra Manhattan. Il multiverso ti ha scelto.")
	add_log("Origine: %s. Potere: %s. Difficoltà: %s." % [origin, power, difficulty])

func add_log(message: String) -> void:
	story_log.push_front(message)
	if story_log.size() > 80:
		story_log.resize(80)

func add_item(item_id: String, item_name: String, rarity: String, kind: String, amount: int = 1, power: int = 0, attack_bonus: int = 0, defense_bonus: int = 0) -> void:
	for item in inventory:
		if item.get("id") == item_id:
			item["count"] = int(item.get("count", 1)) + amount
			return
	inventory.append({"id":item_id,"name":item_name,"rarity":rarity,"type":kind,"count":amount,"power":power,"attack_bonus":attack_bonus,"defense_bonus":defense_bonus})

func has_item(item_id: String, amount: int = 1) -> bool:
	for item in inventory:
		if str(item.get("id", "")) == item_id and int(item.get("count", 1)) >= amount:
			return true
	return false

func remove_item(item_id: String, amount: int = 1) -> bool:
	for i in range(inventory.size()):
		if inventory[i].get("id") == item_id and int(inventory[i].get("count", 1)) >= amount:
			inventory[i]["count"] -= amount
			if inventory[i]["count"] <= 0:
				inventory.remove_at(i)
			return true
	return false

func equip_item(item_id: String) -> bool:
	if player.is_empty():
		return false
	for i in range(inventory.size()):
		var item: Dictionary = inventory[i]
		if str(item.get("id", "")) != item_id:
			continue
		var item_type: String = str(item.get("type", ""))
		var slot: String = ""
		if item_type == "weapon":
			slot = "weapon"
		elif item_type == "armor":
			slot = "armor"
		elif item_type == "artifact":
			slot = "artifact"
		if slot.is_empty():
			return false
		var equipment: Dictionary = player.get("equipment", {"weapon": {}, "armor": {}, "artifact": {}})
		var previous: Dictionary = equipment.get(slot, {})
		if not previous.is_empty():
			add_item(str(previous.get("id", "")), str(previous.get("name", "Equipaggiamento")), str(previous.get("rarity", "Comune")), str(previous.get("type", item_type)), 1, int(previous.get("power", 0)), int(previous.get("attack_bonus", 0)), int(previous.get("defense_bonus", 0)))
		equipment[slot] = item.duplicate(true)
		equipment[slot]["count"] = 1
		player["equipment"] = equipment
		if int(item.get("count", 1)) > 1:
			inventory[i]["count"] = int(inventory[i]["count"]) - 1
		else:
			inventory.remove_at(i)
		recalculate_equipment_stats()
		add_log("Equipaggiato: " + str(item.get("name", item_id)) + ".")
		return true
	return false

func _has_companion(companion_id: String) -> bool:
	for ally in roster:
		if str(ally.get("id", "")) == companion_id:
			return true
	return false

func set_active_companion(companion_id: String) -> bool:
	if not _has_companion(companion_id):
		return false
	active_companion_id = companion_id
	add_log("Compagno attivo: " + companion_id + ".")
	return true

func recalculate_equipment_stats() -> void:
	if player.is_empty():
		return
	var attack_value: int = int(player.get("base_attack", 16))
	var defense_value: int = int(player.get("base_defense", 8))
	var equipment: Dictionary = player.get("equipment", {})
	for slot in equipment.values():
		if slot is Dictionary:
			var slot_attack_bonus: int = int(slot.get("attack_bonus", 0))
			if str(slot.get("type", "")) == "artifact" and slot_attack_bonus == 0:
				slot_attack_bonus = int(slot.get("power", 0))
			attack_value += slot_attack_bonus
			defense_value += int(slot.get("defense_bonus", 0))
	attack_value += int(player.get("form_bonus_attack", 0))
	player["attack"] = attack_value
	player["defense"] = defense_value

func unlock_achievement(title: String) -> void:
	var clean_title: String = title.strip_edges()
	if clean_title.is_empty() or achievements.has(clean_title):
		return
	achievements.append(clean_title)
	add_log("Achievement sbloccato: " + clean_title + ".")

func gain_xp(amount: int) -> void:
	if player.is_empty(): return
	player["xp"] = int(player.get("xp", 0)) + amount
	while int(player["xp"]) >= int(player["xp_next"]):
		player["xp"] = int(player["xp"]) - int(player["xp_next"])
		player["level"] = int(player["level"]) + 1
		player["xp_next"] = int(player["xp_next"]) + 60
		player["max_hp"] = int(player["max_hp"]) + 12
		player["hp"] = int(player["max_hp"])
		player["max_energy"] = int(player["max_energy"]) + 5
		player["energy"] = int(player["max_energy"])
		player["base_attack"] = int(player.get("base_attack", player["attack"])) + 3
		player["attack"] = int(player["attack"]) + 3
		player["talent_points"] = int(player["talent_points"]) + 1
		add_log("LIVELLO %d raggiunto: +12 salute, +5 energia, +3 attacco, +1 talento." % player["level"])
		if int(player["level"]) >= 5:
			unlock_achievement("Ascensione")
		if int(player["level"]) >= 10:
			unlock_achievement("Forza leggendaria")

func save_slot(slot: int) -> bool:
	if slot < 1 or slot > 9 or player.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var path: String = "%s/slot_%d.json" % [SAVE_DIR, slot]
	var temp_path: String = path + ".tmp"
	var backup_path: String = path + ".bak"
	var payload := {"version":SAVE_VERSION,"player":player,"inventory":inventory,"roster":roster,
		"quests":quests,"side_quests":side_quests,"achievements":achievements,"factions":factions,"world_flags":world_flags,"active_companion_id":active_companion_id,
		"story_log":story_log,"credits":credits,"dimension":current_dimension,"reputation":reputation}
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()
	var absolute_path: String = ProjectSettings.globalize_path(path)
	var absolute_temp: String = ProjectSettings.globalize_path(temp_path)
	var absolute_backup: String = ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(path):
		if not _read_save_payload(path).is_empty():
			if FileAccess.file_exists(backup_path):
				DirAccess.remove_absolute(absolute_backup)
			if DirAccess.copy_absolute(absolute_path, absolute_backup) != OK:
				DirAccess.remove_absolute(absolute_temp)
				return false
		if DirAccess.remove_absolute(absolute_path) != OK:
			DirAccess.remove_absolute(absolute_temp)
			return false
	var rename_error: int = DirAccess.rename_absolute(absolute_temp, absolute_path)
	if rename_error != OK:
		DirAccess.remove_absolute(absolute_temp)
		if FileAccess.file_exists(backup_path):
			DirAccess.copy_absolute(absolute_backup, absolute_path)
		return false
	return true

func _read_save_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var version: int = int(parsed.get("version", 0))
	if version < 1 or version > SAVE_VERSION:
		return {}
	var saved_player: Variant = parsed.get("player", {})
	if typeof(saved_player) != TYPE_DICTIONARY or saved_player.is_empty():
		return {}
	for required_key in ["name", "level", "hp", "max_hp", "energy", "max_energy", "attack", "defense"]:
		if not saved_player.has(required_key):
			return {}
	for numeric_key in ["level", "hp", "max_hp", "energy", "max_energy", "attack", "defense"]:
		var numeric_value: Variant = saved_player[numeric_key]
		if typeof(numeric_value) != TYPE_INT and typeof(numeric_value) != TYPE_FLOAT:
			return {}
	if str(saved_player.get("name", "")).strip_edges().is_empty():
		return {}
	if int(saved_player["level"]) < 1 or int(saved_player["max_hp"]) < 1 or int(saved_player["hp"]) < 0 or int(saved_player["hp"]) > int(saved_player["max_hp"]):
		return {}
	if int(saved_player["max_energy"]) < 0 or int(saved_player["energy"]) < 0 or int(saved_player["energy"]) > int(saved_player["max_energy"]):
		return {}
	for array_key in ["inventory", "roster", "quests", "side_quests", "achievements", "story_log"]:
		if typeof(parsed.get(array_key, [])) != TYPE_ARRAY:
			return {}
	for dictionary_array_key in ["inventory", "roster", "quests", "side_quests"]:
		for entry in parsed.get(dictionary_array_key, []):
			if typeof(entry) != TYPE_DICTIONARY:
				return {}
	for string_array_key in ["achievements", "story_log"]:
		for entry in parsed.get(string_array_key, []):
			if typeof(entry) != TYPE_STRING:
				return {}
	if typeof(parsed.get("factions", {})) != TYPE_DICTIONARY or typeof(parsed.get("world_flags", {})) != TYPE_DICTIONARY:
		return {}
	if saved_player.has("skills") and typeof(saved_player["skills"]) != TYPE_ARRAY:
		return {}
	if parsed.has("active_companion_id") and typeof(parsed["active_companion_id"]) != TYPE_STRING:
		return {}
	return parsed

func load_slot(slot: int) -> bool:
	if slot < 1 or slot > 9:
		return false
	var path: String = "%s/slot_%d.json" % [SAVE_DIR, slot]
	var parsed: Dictionary = _read_save_payload(path)
	if parsed.is_empty():
		parsed = _read_save_payload(path + ".bak")
	if parsed.is_empty():
		return false
	player = parsed.get("player", {})
	if player.is_empty():
		return false
	var saved_skills: Array = player.get("skills", [])
	var starting_skill: String = _starting_skill_for_power(str(player.get("power", "")))
	if not saved_skills.has(starting_skill):
		saved_skills.append(starting_skill)
	player["skills"] = saved_skills
	inventory = parsed.get("inventory", [])
	roster = parsed.get("roster", [])
	quests = parsed.get("quests", [])
	side_quests = parsed.get("side_quests", [])
	achievements = parsed.get("achievements", [])
	factions = {"Avengers": 0, "S.H.I.E.L.D.": 0, "Guardians": 0, "Hydra": 0}
	for faction_name in parsed.get("factions", {}):
		factions[faction_name] = int(parsed["factions"][faction_name])
	world_flags = parsed.get("world_flags", {})
	active_companion_id = str(parsed.get("active_companion_id", ""))
	if not _has_companion(active_companion_id):
		active_companion_id = str(roster[0].get("id", "")) if not roster.is_empty() else ""
	story_log = parsed.get("story_log", [])
	credits = maxi(0, int(parsed.get("credits", 0)))
	current_dimension = str(parsed.get("dimension", "New York — Terra-616"))
	reputation = int(parsed.get("reputation", 0))
	recalculate_equipment_stats()
	return true

func slot_exists(slot: int) -> bool:
	if slot < 1 or slot > 9:
		return false
	var path: String = "%s/slot_%d.json" % [SAVE_DIR, slot]
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")
