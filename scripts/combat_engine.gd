extends RefCounted
class_name CombatEngine

signal combat_updated(state: Dictionary)
signal combat_finished(victory: bool)

var hero: Dictionary = {}
var enemy: Dictionary = {}
var round_number: int = 1
var combo: int = 0
var hero_effects: Array[Dictionary] = []
var enemy_effects: Array[Dictionary] = []
var boss_phase: int = 1
var defending: bool = false
var finished: bool = false
var log: Array[String] = []

func begin(player_data: Dictionary, boss: bool = false) -> void:
	hero = player_data
	var difficulty_multiplier: float = 1.0
	match str(player_data.get("difficulty", "Normale")):
		"Storia":
			difficulty_multiplier = 0.75
		"Eroica":
			difficulty_multiplier = 1.25
		"Leggendaria":
			difficulty_multiplier = 1.6
	var profile: Dictionary = _load_enemy_profile(boss)
	var enemy_hp: int = maxi(1, roundi(float(profile.get("hp", 180)) * difficulty_multiplier))
	var enemy_attack: int = maxi(1, roundi(float(profile.get("attack", 13)) * difficulty_multiplier))
	enemy = profile.duplicate(true)
	enemy["hp"] = enemy_hp
	enemy["max_hp"] = enemy_hp
	enemy["attack"] = enemy_attack
	enemy["boss"] = boss
	enemy["phase"] = 1
	enemy["turns_alive"] = 0
	enemy["intent"] = str(profile.get("intent", "Attacco rapido"))
	round_number = 1
	combo = 0
	boss_phase = 1
	defending = false
	finished = false
	hero_effects.clear()
	enemy_effects.clear()
	log.clear()
	log.append("Il combattimento ha inizio contro %s. Studia l'intenzione del nemico." % enemy.get("name", "Nemico"))
	combat_updated.emit(snapshot())

func _load_enemy_profile(boss: bool) -> Dictionary:
	var fallback: Dictionary = {"id":"earth_sentinel","name":"Sentinella dimensionale","hp":180,"attack":13,"defense":5,"intent":"Attacco rapido","special":"standard"}
	var file := FileAccess.open("res://data/enemies.json", FileAccess.READ)
	if file == null:
		return fallback
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return fallback
	if boss:
		var boss_profile: Variant = parsed.get("boss", {})
		return boss_profile.duplicate(true) if typeof(boss_profile) == TYPE_DICTIONARY and not boss_profile.is_empty() else fallback
	var enemies: Variant = parsed.get("enemies", [])
	if typeof(enemies) != TYPE_ARRAY:
		return fallback
	for candidate in enemies:
		if typeof(candidate) == TYPE_DICTIONARY and str(candidate.get("dimension", "")) == GameState.current_dimension:
			return candidate.duplicate(true)
	return fallback

func use_action(action: String) -> void:
	if finished:
		return
	match action:
		"basic":
			var damage: int = maxi(1, int(hero.get("attack", 10)) + mini(combo, 5) * 2 - int(enemy.get("defense", 0)))
			_damage_enemy(damage)
			combo = mini(combo + 1, 8)
			log.push_front("Colpo preciso: %d danni. Combo x%d." % [damage, combo])
		"power":
			var power_name: String = str(hero.get("power", "Energia cosmica"))
			var energy_cost: int = 25 if power_name == "Manipolazione della realtà" else 18
			if int(hero.get("energy", 0)) < energy_cost:
				log.push_front("Energia insufficiente: servono %d punti." % energy_cost)
				combat_updated.emit(snapshot())
				return
			hero["energy"] = int(hero["energy"]) - energy_cost
			var multiplier: float = 2.0
			var bonus_damage: int = 12
			var stun_chance: float = 0.30
			var burn_damage: int = 0
			var heal_amount: int = 0
			var energy_refund: int = 0
			match power_name:
				"Energia cosmica":
					multiplier = 2.0
					bonus_damage = 12
				"Super velocità":
					multiplier = 1.9
					bonus_damage = 12
					stun_chance = 0.50
				"Magnetismo":
					multiplier = 1.8
					bonus_damage = 12
					stun_chance = 0.30
				"Elettrocinesi":
					multiplier = 1.7
					bonus_damage = 12
					energy_refund = 6
					burn_damage = 4
				"Criocinesi":
					multiplier = 1.6
					bonus_damage = 10
					stun_chance = 0.45
				"Invisibilità":
					multiplier = 1.4
					bonus_damage = 8
					stun_chance = 0.45
				"Intangibilità":
					multiplier = 1.3
					bonus_damage = 7
					heal_amount = 10
				"Teletrasporto":
					multiplier = 1.7
					bonus_damage = 10
					stun_chance = 0.35
				"Controllo delle ombre":
					multiplier = 1.9
					bonus_damage = 12
					burn_damage = 8
				"Assorbimento energetico":
					multiplier = 1.6
					bonus_damage = 10
					energy_refund = 12
				"Clonazione":
					multiplier = 1.8
					bonus_damage = 10
				"Telecinesi":
					multiplier = 1.7
					bonus_damage = 10
					stun_chance = 0.40
				"Magia runica":
					multiplier = 1.6
					bonus_damage = 10
					heal_amount = 18
				"Manipolazione temporale":
					multiplier = 1.5
					bonus_damage = 8
					stun_chance = 0.75
				"Nanotecnologia":
					multiplier = 1.6
					bonus_damage = 10
					energy_refund = 7
				"Forza primordiale":
					multiplier = 2.3
					bonus_damage = 15
					stun_chance = 0.10
				"Controllo elementale":
					multiplier = 1.8
					bonus_damage = 10
					burn_damage = 7
				"Telepatia":
					multiplier = 1.4
					bonus_damage = 8
					stun_chance = 0.60
				"Guarigione":
					multiplier = 1.2
					bonus_damage = 6
					heal_amount = 35
				"Manipolazione della realtà":
					multiplier = 2.6
					bonus_damage = 18
					stun_chance = 0.35
			var damage: int = maxi(1, roundi(float(int(hero.get("attack", 10))) * multiplier) + bonus_damage - int(enemy.get("defense", 0)))
			_damage_enemy(damage)
			if heal_amount > 0:
				hero["hp"] = mini(int(hero.get("max_hp", 100)), int(hero.get("hp", 0)) + heal_amount)
			if energy_refund > 0:
				hero["energy"] = mini(int(hero.get("max_energy", 60)), int(hero.get("energy", 0)) + energy_refund)
			if burn_damage > 0:
				_apply_effect(enemy_effects, "burn", "Bruciatura elementale", 2, burn_damage)
			if power_name in ["Invisibilità", "Intangibilità"]:
				defending = true
				log.push_front("La tua forma sfuggente riduce l'impatto del prossimo attacco.")
			combo = mini(combo + 2, 8)
			log.push_front("%s: %d danni." % [power_name, damage])
			if heal_amount > 0:
				log.push_front("Energia vitale recuperata: +%d salute." % heal_amount)
			if energy_refund > 0:
				log.push_front("Nanotecnologia: +%d energia recuperata." % energy_refund)
			if randf() < stun_chance:
				_apply_effect(enemy_effects, "stun", "Stordito", 1, 0)
				log.push_front("Il nemico è stordito e perderà il prossimo turno.")
		"combo":
			if combo < 4:
				log.push_front("Combo non carica: accumula almeno 4 punti.")
				combat_updated.emit(snapshot())
				return
			if int(hero.get("energy", 0)) < 12:
				log.push_front("Energia insufficiente: il finisher richiede 12 punti.")
				combat_updated.emit(snapshot())
				return
			hero["energy"] = int(hero["energy"]) - 12
			var finisher_multiplier: float = 1.65
			var finisher_bonus: int = combo * 4
			match str(hero.get("power", "")):
				"Super velocità", "Teletrasporto":
					finisher_multiplier = 1.9
				"Magnetismo", "Elettrocinesi":
					finisher_multiplier = 1.8
				"Controllo delle ombre":
					finisher_multiplier = 2.0
				"Clonazione":
					finisher_multiplier = 1.85
				"Invisibilità", "Intangibilità":
					finisher_multiplier = 1.5
				"Criocinesi":
					finisher_multiplier = 1.6
				"Assorbimento energetico":
					finisher_multiplier = 1.7
				"Forza primordiale":
					finisher_multiplier = 1.9
				"Manipolazione della realtà":
					finisher_multiplier = 2.1
				"Telecinesi", "Manipolazione temporale", "Telepatia":
					finisher_multiplier = 1.45
				"Guarigione", "Magia runica":
					finisher_multiplier = 1.35
			var finisher_damage: int = maxi(1, roundi(float(hero.get("attack", 10)) * finisher_multiplier) + finisher_bonus - int(enemy.get("defense", 0)))
			_damage_enemy(finisher_damage)
			var finisher_power: String = str(hero.get("power", ""))
			if finisher_power in ["Telecinesi", "Manipolazione temporale", "Telepatia", "Super velocità", "Criocinesi", "Teletrasporto"]:
				_apply_effect(enemy_effects, "stun", "Blocco da combo", 1, 0)
			elif finisher_power in ["Controllo elementale", "Controllo delle ombre", "Elettrocinesi"]:
				_apply_effect(enemy_effects, "burn", "Combustione da combo", 2, 9)
			elif finisher_power in ["Guarigione", "Magia runica", "Intangibilità"]:
				hero["hp"] = mini(int(hero.get("max_hp", 100)), int(hero.get("hp", 0)) + 20)
			elif finisher_power in ["Nanotecnologia", "Assorbimento energetico"]:
				hero["energy"] = mini(int(hero.get("max_energy", 60)), int(hero.get("energy", 0)) + 8)
			elif finisher_power == "Invisibilità":
				defending = true
			log.push_front("FINISHER %s: %d danni. La combo si azzera." % [finisher_power, finisher_damage])
			combo = 0
		"defend":
			defending = true
			hero["energy"] = mini(int(hero.get("max_energy", 60)), int(hero.get("energy", 0)) + 10)
			_apply_effect(hero_effects, "guard", "Guardia", 1, 0)
			log.push_front("Guardia attiva: il prossimo colpo sarà fortemente ridotto. +10 energia.")
		"item":
			if int(hero.get("hp", 0)) >= int(hero.get("max_hp", 100)):
				log.push_front("Salute già al massimo: conserva il kit medico.")
				combat_updated.emit(snapshot())
				return
			if not GameState.remove_item("medkit"):
				log.push_front("Nessun kit medico disponibile: il turno non viene consumato.")
				combat_updated.emit(snapshot())
				return
			var previous_hp: int = int(hero.get("hp", 0))
			hero["hp"] = mini(int(hero.get("max_hp", 100)), previous_hp + 45)
			log.push_front("Kit medico utilizzato: +%d salute." % (int(hero["hp"]) - previous_hp))
		_:
			log.push_front("Azione non riconosciuta.")
			combat_updated.emit(snapshot())
			return
	if int(enemy.get("hp", 0)) <= 0:
		_finish(true)
		return
	_tick_effects(hero_effects, true)
	if int(hero.get("hp", 0)) <= 0:
		_finish(false)
		return
	_companion_assist()
	if int(enemy.get("hp", 0)) <= 0:
		_finish(true)
		return
	_enemy_turn()
	if int(hero.get("hp", 0)) <= 0:
		_finish(false)
		return
	round_number += 1
	combat_updated.emit(snapshot())

func _companion_assist() -> void:
	if GameState.roster.is_empty():
		return
	var ally: Dictionary = {}
	for candidate in GameState.roster:
		if str(candidate.get("id", "")) == GameState.active_companion_id:
			ally = candidate
			break
	if ally.is_empty():
		ally = GameState.roster[0]
	var loyalty: int = int(ally.get("loyalty", 50))
	var assist_chance: float = clampf(0.35 + float(loyalty) / 250.0, 0.35, 0.75)
	if randf() > assist_chance:
		return
	var ally_name: String = str(ally.get("name", "Alleato"))
	var ally_level: int = int(ally.get("level", 1))
	match str(ally.get("role", "")):
		"Difensore":
			defending = true
			log.push_front("%s intercetta il colpo e prepara una guardia protettiva." % ally_name)
		"Supporto":
			var healing: int = 8 + ally_level * 3 + loyalty / 20
			hero["hp"] = mini(int(hero.get("max_hp", 100)), int(hero.get("hp", 0)) + healing)
			log.push_front("%s ti cura durante lo scontro." % ally_name)
		"Arcanista":
			var restored_energy: int = 5 + ally_level * 2
			hero["energy"] = mini(int(hero.get("max_energy", 60)), int(hero.get("energy", 0)) + restored_energy)
			log.push_front("%s ripristina %d energia." % [ally_name, restored_energy])
		"Controllore":
			_apply_effect(enemy_effects, "stun", "Interferenza dimensionale", 1, 0)
			log.push_front("%s interrompe la concentrazione del nemico." % ally_name)
		_:
			var ally_damage: int = maxi(2, 5 + ally_level * 2 + loyalty / 20)
			_damage_enemy(ally_damage)
			log.push_front("%s interviene e infligge %d danni." % [ally_name, ally_damage])

func _damage_enemy(amount: int) -> void:
	enemy["hp"] = maxi(0, int(enemy.get("hp", 0)) - amount)

func _apply_effect(target: Array[Dictionary], effect_id: String, effect_name: String, turns: int, damage: int) -> void:
	for effect in target:
		if str(effect.get("id", "")) == effect_id:
			effect["turns"] = maxi(int(effect.get("turns", 0)), turns)
			return
	target.append({"id": effect_id, "name": effect_name, "turns": turns, "damage": damage})

func _tick_effects(target: Array[Dictionary], is_hero: bool) -> void:
	for i in range(target.size() - 1, -1, -1):
		var effect: Dictionary = target[i]
		var damage: int = int(effect.get("damage", 0))
		if damage > 0:
			if is_hero:
				hero["hp"] = maxi(0, int(hero.get("hp", 0)) - damage)
			else:
				enemy["hp"] = maxi(0, int(enemy.get("hp", 0)) - damage)
			log.push_front("%s: %d danni." % [effect.get("name", "Effetto"), damage])
		effect["turns"] = int(effect.get("turns", 1)) - 1
		if int(effect["turns"]) <= 0:
			target.remove_at(i)

func _enemy_turn() -> void:
	if not enemy_effects.is_empty():
		var stunned: bool = false
		for effect in enemy_effects:
			if effect.get("id") == "stun":
				stunned = true
		_tick_effects(enemy_effects, false)
		if int(enemy.get("hp", 0)) <= 0:
			_finish(true)
			return
		if stunned:
			log.push_front("Il nemico perde il turno per lo stordimento.")
			_set_next_intent()
			return
	var intent: String = str(enemy.get("intent", "Attacco rapido"))
	var damage: int = int(enemy.get("attack", 10))
	match intent:
		"Attacco pesante":
			damage = int(round(float(damage) * 1.45))
		"Onda dimensionale":
			damage = int(round(float(damage) * 1.2))
		"Annientamento":
			damage = int(round(float(damage) * 1.8))
	if defending:
		damage = int(round(float(damage) * 0.25))
	else:
		damage = maxi(1, damage - int(hero.get("defense", 0)))
	hero["hp"] = maxi(0, int(hero.get("hp", 0)) - damage)
	defending = false
	log.push_front("%s usa %s: %d danni." % [enemy.get("name", "Nemico"), intent, damage])
	var enemy_special: String = str(enemy.get("special", "standard"))
	if enemy_special == "drain" and randf() < 0.45:
		hero["energy"] = maxi(0, int(hero.get("energy", 0)) - 6)
		log.push_front("Il nemico prosciuga 6 punti energia.")
	elif enemy_special in ["burn", "void"] and randf() < (0.18 if bool(enemy.get("boss", false)) else 0.25):
		_apply_effect(hero_effects, "burn", "Bruciatura dimensionale", 2, 5)
		log.push_front("L'energia ostile ti brucia: 5 danni per 2 turni.")
	_set_next_intent()

func _set_next_intent() -> void:
	enemy["turns_alive"] = int(enemy.get("turns_alive", 0)) + 1
	var hp_ratio: float = float(enemy.get("hp", 0)) / maxf(1.0, float(enemy.get("max_hp", 1)))
	if bool(enemy.get("boss", false)) and hp_ratio < 0.66 and boss_phase == 1:
		boss_phase = 2
		enemy["attack"] = int(enemy.get("attack", 0)) + 8
		log.push_front("FASE 2 — L'Arconte frantuma il campo di battaglia!")
	elif bool(enemy.get("boss", false)) and hp_ratio < 0.30 and boss_phase == 2:
		boss_phase = 3
		enemy["attack"] = int(enemy.get("attack", 0)) + 10
		log.push_front("FASE 3 — Il Vuoto divora ogni luce!")
	if boss_phase >= 3 and bool(enemy.get("boss", false)):
		enemy["intent"] = "Annientamento"
	elif boss_phase == 2 and bool(enemy.get("boss", false)):
		enemy["intent"] = "Onda dimensionale" if int(enemy["turns_alive"]) % 2 == 0 else "Attacco pesante"
	else:
		enemy["intent"] = "Attacco pesante" if int(enemy["turns_alive"]) % 3 == 2 else "Attacco rapido"

func _finish(victory: bool) -> void:
	if finished:
		return
	finished = true
	if victory:
		log.push_front("VITTORIA! Ricompense ottenute.")
		if bool(enemy.get("boss", false)):
			GameState.world_flags["arconte_defeated"] = true
			GameState.unlock_achievement("Arconte abbattuto")
		else:
			GameState.world_flags["dimensional_enemy_defeated"] = true
			GameState.unlock_achievement("Primo scontro")
		GameState.gain_xp(90 if bool(enemy.get("boss", false)) else 45)
		GameState.credits += 120 if bool(enemy.get("boss", false)) else 45
		GameState.reputation += 5
		var drop: Dictionary = {}
		match str(enemy.get("id", "")):
			"earth_sentinel":
				drop = {"id":"quantum_shard","name":"Scheggia quantica","rarity":"Non comune","amount":1}
			"bifrost_raider":
				drop = {"id":"bifrost_fragment","name":"Frammento del Bifrost","rarity":"Raro","amount":1}
			"kree_mercenary":
				drop = {"id":"kree_alloy","name":"Lega Kree","rarity":"Raro","amount":1}
			"echo_guardian":
				drop = {"id":"chi_essence","name":"Essenza del Chi","rarity":"Epico","amount":1}
			"antimatter_hunter":
				drop = {"id":"antimatter_core","name":"Nucleo di antimateria","rarity":"Epico","amount":1}
			"void_herald":
				drop = {"id":"void_residue","name":"Residuo del Vuoto","rarity":"Leggendario","amount":1}
			"void_archon":
				drop = {"id":"void_residue","name":"Residuo del Vuoto","rarity":"Leggendario","amount":2}
		if not drop.is_empty():
			GameState.add_item(str(drop["id"]), str(drop["name"]), str(drop["rarity"]), "material", int(drop["amount"]))
			log.push_front("Materiali recuperati: %s ×%d." % [drop["name"], drop["amount"]])
	else:
		log.push_front("SCONFITTA. La frattura ti respinge.")
		hero["hp"] = maxi(1, int(round(float(hero.get("max_hp", 100)) * 0.25)))
		hero["energy"] = int(float(hero.get("energy", 0)) / 2.0)
		GameState.credits = maxi(0, GameState.credits - 20)
		GameState.add_log("Sconfitta in combattimento: recuperi al rifugio con il 25% della salute e perdi 20 crediti.")
	combat_finished.emit(victory)
	combat_updated.emit(snapshot())

func snapshot() -> Dictionary:
	return {
		"hero": hero,
		"enemy": enemy,
		"round": round_number,
		"combo": combo,
		"hero_effects": hero_effects,
		"enemy_effects": enemy_effects,
		"phase": boss_phase,
		"finished": finished,
		"log": log
	}
