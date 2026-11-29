extends RefCounted
class_name CombatEngine

signal combat_updated(state: Dictionary)
signal combat_finished(victory: bool)

var hero: Dictionary
var enemy: Dictionary
var round_number := 1
var combo := 0
var hero_effects: Array[Dictionary] = []
var enemy_effects: Array[Dictionary] = []
var boss_phase := 1
var defending := false
var finished := false
var log: Array[String] = []

func begin(player_data: Dictionary, boss: bool = false) -> void:
	hero = player_data
	enemy = {"name":"Sentinella dimensionale" if not boss else "ARCONTE DEL VUOTO",
		"hp":180 if not boss else 520,"max_hp":180 if not boss else 520,
		"attack":13 if not boss else 22,"defense":5 if not boss else 10,
		"boss":boss,"phase":1,"intent":"attacco"}
	round_number = 1
	combo = 0
	boss_phase = 1
	defending = false
	finished = false
	log.clear()
	log.append("Il combattimento ha inizio.")
	combat_updated.emit(snapshot())

func use_action(action: String) -> void:
	if finished: return
	match action:
		"basic":
			var damage := maxi(1, int(hero.get("attack", 10)) + combo * 2 - int(enemy.get("defense", 0)))
			enemy["hp"] = maxi(0, int(enemy["hp"]) - damage)
			combo += 1
			log.push_front("Colpo preciso: %d danni. Combo x%d." % [damage, combo])
		"power":
			if int(hero.get("energy", 0)) < 18:
				log.push_front("Energia insufficiente.")
				combat_updated.emit(snapshot())
				return
			hero["energy"] = int(hero["energy"]) - 18
			var damage := maxi(1, int(hero.get("attack", 10)) * 2 + 12 - int(enemy.get("defense", 0)))
			enemy["hp"] = maxi(0, int(enemy["hp"]) - damage)
			combo += 2
			log.push_front("Tecnica speciale: %d danni. La combo sale a x%d." % [damage, combo])
			if randf() < 0.28:
				enemy_effects.append({"id":"stun","name":"Stordito","turns":1})
				log.push_front("Il nemico è stordito!")
		"defend":
			defending = true
			hero["energy"] = mini(int(hero.get("max_energy", 60)), int(hero.get("energy", 0)) + 8)
			log.push_front("Posizione difensiva: danni ridotti e +8 energia.")
		"item":
			if GameState.remove_item("medkit"):
				hero["hp"] = mini(int(hero.get("max_hp", 100)), int(hero.get("hp", 0)) + 45)
				log.push_front("Kit medico utilizzato: +45 salute.")
			else:
				log.push_front("Nessun kit medico disponibile.")
	if int(enemy["hp"]) <= 0:
		_finish(true)
		return
	_enemy_turn()
	if int(hero.get("hp", 0)) <= 0:
		_finish(false)
		return
	round_number += 1
	combat_updated.emit(snapshot())

func _enemy_turn() -> void:
	for i in range(enemy_effects.size() - 1, -1, -1):
		if enemy_effects[i]["id"] == "stun":
			log.push_front("Il nemico perde il turno per lo stordimento.")
			enemy_effects[i]["turns"] -= 1
			if enemy_effects[i]["turns"] <= 0: enemy_effects.remove_at(i)
			return
	var hp_ratio := float(enemy["hp"]) / float(enemy["max_hp"])
	if bool(enemy["boss"]) and hp_ratio < 0.66 and boss_phase == 1:
		boss_phase = 2
		enemy["attack"] = int(enemy["attack"]) + 8
		enemy["intent"] = "area"
		log.push_front("FASE 2 — L'Arconte frantuma il campo di battaglia!")
	elif bool(enemy["boss"]) and hp_ratio < 0.30 and boss_phase == 2:
		boss_phase = 3
		enemy["attack"] = int(enemy["attack"]) + 10
		enemy["intent"] = "ultimate"
		log.push_front("FASE 3 — Il Vuoto divora ogni luce!")
	var damage := int(enemy["attack"])
	if enemy["intent"] == "ultimate": damage = int(damage * 1.7)
	elif enemy["intent"] == "area": damage = int(damage * 1.25)
	if defending: damage = int(damage * 0.35)
	else: damage = maxi(1, damage - int(hero.get("defense", 0)))
	hero["hp"] = maxi(0, int(hero.get("hp", 0)) - damage)
	defending = false
	log.push_front("%s colpisce: %d danni." % [enemy["name"], damage])
	enemy["intent"] = "attacco"

func _finish(victory: bool) -> void:
	finished = true
	if victory:
		log.push_front("VITTORIA! Ricompense ottenute.")
		GameState.gain_xp(90 if bool(enemy["boss"]) else 45)
		GameState.credits += 120 if bool(enemy["boss"]) else 45
		GameState.reputation += 5
	else:
		log.push_front("Sconfitta. La frattura ti respinge.")
	combat_finished.emit(victory)
	combat_updated.emit(snapshot())

func snapshot() -> Dictionary:
	return {"hero":hero,"enemy":enemy,"round":round_number,"combo":combo,
		"hero_effects":hero_effects,"enemy_effects":enemy_effects,"phase":boss_phase,
		"finished":finished,"log":log}
