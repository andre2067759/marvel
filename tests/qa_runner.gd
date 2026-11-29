extends Node

const CombatEngineScript = preload("res://scripts/combat_engine.gd")
const MainUIScript = preload("res://scripts/main.gd")

func _ready() -> void:
	var backdrop_script = load("res://scripts/nexus_backdrop.gd")
	if backdrop_script == null:
		_fail("Lo sfondo procedurale del Nexus non viene caricato.")
		return
	var backdrop_preview := ColorRect.new()
	backdrop_preview.set_script(backdrop_script)
	if not backdrop_preview.has_method("_draw"):
		_fail("Il renderer procedurale del Nexus non è inizializzato.")
		return
	backdrop_preview.free()
	var artwork_paths := [
		"res://assets/hero_nova.svg",
		"res://assets/void_archon.svg",
		"res://assets/rift_stalker.svg",
		"res://assets/star_oracle.svg",
		"res://assets/dimension_new_york.svg",
		"res://assets/dimension_asgard.svg",
		"res://assets/dimension_knowhere.svg",
		"res://assets/dimension_kunlun.svg",
		"res://assets/dimension_negative.svg",
		"res://assets/dimension_nexus.svg"
	]
	for artwork_path in artwork_paths:
		var artwork_resource: Resource = load(str(artwork_path))
		if not artwork_resource is Texture2D:
			_fail("Illustrazione non caricata correttamente: " + str(artwork_path))
			return
	var ui_probe = MainUIScript.new()
	if not ui_probe.has_method("_play_cinematic_art") or not ui_probe.has_method("_play_dimension_cinematic") or not ui_probe.has_method("_play_boss_cinematic"):
		_fail("Le sequenze cinematiche di prologo, portali e boss non sono disponibili.")
		return
if not ui_probe.has_method("_add_battle_stage") or not ui_probe.has_method("_battle_actor_card") or not ui_probe.has_method("_animate_battle_action") or not ui_probe.has_method("_execute_combat_action"):
		_fail("L'arena 2D o le animazioni di combattimento non sono disponibili.")
		return
	if not ui_probe.has_method("_power_fx_profile") or not ui_probe.has_method("_spawn_power_fx"):
		_fail("Gli effetti visivi specifici dei poteri non sono disponibili.")
		return
	var visual_powers := ["Energia cosmica","Telecinesi","Magia runica","Manipolazione temporale","Nanotecnologia","Forza primordiale","Controllo elementale","Telepatia","Guarigione","Manipolazione della realtà","Super velocità","Magnetismo","Elettrocinesi","Criocinesi","Invisibilità","Intangibilità","Teletrasporto","Controllo delle ombre","Assorbimento energetico","Clonazione"]
	for visual_power in visual_powers:
		var visual_profile: Array = ui_probe._power_fx_profile(str(visual_power))
		if visual_profile.size() != 2 or str(visual_profile[0]).is_empty() or not visual_profile[1] is Color:
			_fail("Effetto visivo non configurato per il potere: " + str(visual_power))
			return
	ui_probe.free()
	GameState.start_new_game("Achievement QA", "Esperimento", "Energia cosmica", "Normale")
	GameState.gain_xp(1200)
	if not GameState.achievements.has("Ascensione"):
		_fail("L'achievement di progressione non viene assegnato.")
		return
	GameState.unlock_achievement("QA unico")
	GameState.unlock_achievement("QA unico")
	var achievement_count: int = 0
	for achievement in GameState.achievements:
		if achievement == "QA unico":
			achievement_count += 1
	if achievement_count != 1:
		_fail("Gli achievement duplicati non vengono filtrati.")
		return
	GameState.start_new_game("QA Hero", "Erede mistico", "Magia runica", "Normale")
	var ui = MainUIScript.new()
	var engine = CombatEngineScript.new()
	ui._autosave_progress()
	if not GameState.slot_exists(9):
		_fail("Il checkpoint automatico non viene creato.")
		return
	var companion_catalog: Array = ui._load_character_catalog()
	if companion_catalog.size() < 6:
		_fail("Il catalogo dei compagni non contiene gli eroi previsti.")
		return
	var support_dialogue: Dictionary = ui._load_companion_dialogue("Supporto")
	if str(support_dialogue.get("high", "")).is_empty():
		_fail("I dialoghi del ruolo Supporto non vengono caricati.")
		return
	var power_branches: Array = ui._load_power_branches("Magia runica")
	if power_branches.size() != 5 or ui._load_power_branches("Super velocità").size() != 5:
		_fail("Gli alberi di potere non contengono cinque nodi specifici.")
		return
	var power_catalog_file := FileAccess.open("res://data/powers.json", FileAccess.READ)
	var power_catalog: Variant = JSON.parse_string(power_catalog_file.get_as_text()) if power_catalog_file != null else {}
	if power_catalog_file != null:
		power_catalog_file.close()
	if typeof(power_catalog) != TYPE_DICTIONARY or power_catalog.get("trees", []).size() != 20:
		_fail("Il catalogo non contiene venti archetipi di potere.")
		return
	if not GameState.player.skills.has("Sigillo runico"):
		_fail("L'albero della Magia runica non assegna la tecnica iniziale corretta.")
		return
	GameState.start_new_game("Power QA", "Mutazione", "Super velocità", "Normale")
	if not GameState.player.skills.has("Scatto supersonico"):
		_fail("L'albero della Super velocità non assegna la tecnica iniziale corretta.")
		return
	engine.begin(GameState.player, false)
	var speed_enemy_hp: int = int(engine.enemy.get("hp", 0))
	var speed_energy: int = int(GameState.player.get("energy", 0))
	engine.use_action("power")
	if int(engine.enemy.get("hp", 0)) >= speed_enemy_hp or int(GameState.player.get("energy", 0)) >= speed_energy:
		_fail("Il potere Super velocità non ha un effetto di combattimento.")
		return
	GameState.start_new_game("Power QA", "Mutazione", "Telecinesi", "Normale")
	if not GameState.player.skills.has("Impulso cinetico"):
		_fail("L'albero della Telecinesi non assegna la tecnica iniziale corretta.")
		return
	GameState.start_new_game("QA Hero", "Erede mistico", "Magia runica", "Normale")
	if GameState.active_companion_id != "spider_ally":
		_fail("Il compagno iniziale non viene assegnato come attivo.")
		return
	GameState.roster.append({"id":"qa_support","name":"Supporto QA","role":"Supporto","level":1,"loyalty":50,"bond":0,"hp":100})
	if not GameState.set_active_companion("qa_support") or GameState.active_companion_id != "qa_support":
		_fail("La selezione del compagno attivo non funziona.")
		return
	GameState.set_active_companion("spider_ally")
	if int(GameState.player.get("max_energy", 0)) != 80:
		_fail("L'origine mistica non applica il bonus energia.")
		return
	var base_attack: int = int(GameState.player.get("attack", 0))
	GameState.add_item("qa_blade", "Lama QA", "Raro", "weapon", 1, 0, 7, 0)
	if not GameState.equip_item("qa_blade"):
		_fail("Equipaggiamento arma non riuscito.")
		return
	if int(GameState.player.get("attack", 0)) != base_attack + 7:
		_fail("Il bonus attacco dell'arma non viene applicato.")
		return
	engine.begin(GameState.player, false)
	var enemy_hp_before: int = int(engine.enemy.get("hp", 0))
	var energy_before: int = int(GameState.player.get("energy", 0))
	engine.use_action("power")
	if int(engine.enemy.get("hp", 0)) >= enemy_hp_before:
		_fail("L'abilità speciale non danneggia il nemico.")
		return
	if int(GameState.player.get("energy", 0)) >= energy_before:
		_fail("L'abilità speciale non consuma energia.")
		return
	engine.begin(GameState.player, false)
	for combo_turn in range(4):
		engine.use_action("basic")
	if engine.combo < 4 or engine.finished:
		_fail("La combo non si carica correttamente.")
		return
	var enemy_hp_before_finisher: int = int(engine.enemy.get("hp", 0))
	var energy_before_finisher: int = int(GameState.player.get("energy", 0))
	engine.use_action("combo")
	if int(engine.enemy.get("hp", 0)) >= enemy_hp_before_finisher or engine.combo != 0 or int(GameState.player.get("energy", 0)) >= energy_before_finisher:
		_fail("Il finisher combo non applica danni, costo energia e reset.")
		return
	GameState.remove_item("medkit", 3)
	engine.begin(GameState.player, false)
	var enemy_hp_before_item: int = int(engine.enemy.get("hp", 0))
	engine.use_action("item")
	if int(engine.enemy.get("hp", 0)) != enemy_hp_before_item or engine.round_number != 1:
		_fail("Un oggetto non disponibile non deve consumare il turno.")
		return
	GameState.add_item("medkit", "Kit medico", "Comune", "consumable", 1, 45)
	GameState.player["hp"] = int(GameState.player["max_hp"])
	engine.use_action("item")
	if not GameState.inventory.any(func(item): return str(item.get("id", "")) == "medkit"):
		_fail("Il kit medico è stato consumato con la salute già al massimo.")
		return
	GameState.player["hp"] = int(GameState.player["max_hp"]) - 50
	var hp_before_heal: int = int(GameState.player["hp"])
	engine.use_action("item")
	if int(GameState.player["hp"]) <= hp_before_heal:
		_fail("Il kit medico non ripristina la salute.")
		return
	engine.begin(GameState.player, true)
	engine.enemy["hp"] = int(engine.enemy["max_hp"] * 0.60)
	engine._set_next_intent()
	if engine.boss_phase != 2:
		_fail("La seconda fase del boss non si attiva.")
		return
	engine.enemy["hp"] = int(engine.enemy["max_hp"] * 0.20)
	engine._set_next_intent()
	if engine.boss_phase != 3:
		_fail("La terza fase del boss non si attiva.")
		return
	if not GameState.save_slot(8):
		_fail("Salvataggio QA non riuscito.")
		return
	GameState.player["name"] = "QA Backup Snapshot"
	if not GameState.save_slot(8):
		_fail("Secondo salvataggio QA non riuscito.")
		return
	var corrupt_file := FileAccess.open("user://saves/slot_8.json", FileAccess.WRITE)
	if corrupt_file == null:
		_fail("Impossibile preparare il test di recupero backup.")
		return
	corrupt_file.store_string("{ file corrotto")
	corrupt_file.close()
	if not GameState.slot_exists(8):
		_fail("Uno slot con backup recuperabile non viene riconosciuto.")
		return
	GameState.player["name"] = "Dati modificati"
	if not GameState.load_slot(8):
		_fail("Recupero automatico dal backup non riuscito.")
		return
	if str(GameState.player.get("name", "")) != "QA Hero":
		_fail("Il backup non ripristina l'ultima partita valida.")
		return
	if GameState.active_companion_id != "spider_ally":
		_fail("Il salvataggio non ripristina il compagno attivo.")
		return
	var invalid_file := FileAccess.open("user://saves/slot_7.json", FileAccess.WRITE)
	if invalid_file == null:
		_fail("Impossibile preparare il test di salvataggio corrotto.")
		return
	invalid_file.store_string("non JSON")
	invalid_file.close()
	if GameState.load_slot(7):
		_fail("Un salvataggio corrotto senza backup è stato accettato.")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/slot_7.json"))
	GameState.start_new_game("Combat QA", "Esperimento", "Energia cosmica", "Normale")
	engine.begin(GameState.player, false)
	var combat_turns: int = 0
	while not engine.finished and combat_turns < 20:
		engine.use_action("basic")
		combat_turns += 1
	if not engine.finished or not bool(GameState.world_flags.get("dimensional_enemy_defeated", false)):
		_fail("La vittoria in combattimento non aggiorna la progressione.")
		return
	GameState.start_new_game("Hard QA", "Esperimento", "Forza primordiale", "Leggendaria")
	engine.begin(GameState.player, false)
	if int(engine.enemy.get("max_hp", 0)) <= 180:
		_fail("La difficoltà Leggendaria non aumenta la salute nemica.")
		return
	var dimension_enemies := [
		["New York — Terra-616", "Sentinella dimensionale", "quantum_shard"],
		["Asgard — I Nove Regni", "Predone del Bifrost", "bifrost_fragment"],
		["Knowhere — Orlo Cosmico", "Mercenario Kree", "kree_alloy"],
		["K'un-Lun — Dimensione Mistica", "Custode dell'Eco", "chi_essence"],
		["La Zona Negativa", "Predatore di Antimateria", "antimatter_core"],
		["Il Nexus del Vuoto", "Araldo del Vuoto", "void_residue"]
	]
	for dimension_enemy in dimension_enemies:
		GameState.current_dimension = str(dimension_enemy[0])
		engine.begin(GameState.player, false)
		if str(engine.enemy.get("name", "")) != str(dimension_enemy[1]):
			_fail("Il nemico specifico della dimensione non viene caricato: " + str(dimension_enemy[0]))
			return
		var drop_id: String = str(dimension_enemy[2])
		var drop_count_before: int = _count_item(drop_id)
		engine._finish(true)
		if _count_item(drop_id) != drop_count_before + 1:
			_fail("Il nemico dimensionale non assegna il materiale previsto: " + drop_id)
			return
	engine.begin(GameState.player, true)
	if str(engine.enemy.get("name", "")) != "ARCONTE DEL VUOTO":
		_fail("Il profilo del boss finale non viene caricato.")
		return
	var boss_drop_before: int = _count_item("void_residue")
	engine._finish(true)
	if _count_item("void_residue") != boss_drop_before + 2:
		_fail("Il boss finale non assegna il bottino leggendario.")
		return
	if not GameState.achievements.has("Arconte abbattuto"):
		_fail("La sconfitta del boss finale non assegna l'achievement.")
		return
	GameState.start_new_game("Defeat QA", "Esperimento", "Energia cosmica", "Normale")
	engine.begin(GameState.player, false)
	engine.enemy["attack"] = 1000
	var credits_before: int = GameState.credits
	engine.use_action("basic")
	if not engine.finished or int(GameState.player.get("hp", 0)) <= 0 or GameState.credits >= credits_before:
		_fail("Il recupero dopo la sconfitta non funziona.")
		return
	GameState.start_new_game("Role QA", "Esperimento", "Energia cosmica", "Normale")
	GameState.roster = [{"id":"qa_assault","name":"Assalto QA","role":"Assaltatore","level":2,"loyalty":100,"bond":0,"hp":100}]
	GameState.active_companion_id = "qa_assault"
	engine.begin(GameState.player, false)
	var enemy_hp_role: int = int(engine.enemy["hp"])
	for attempt in range(10):
		engine._companion_assist()
	if int(engine.enemy["hp"]) >= enemy_hp_role:
		_fail("Il ruolo Assaltatore non infligge danni.")
		return
	GameState.roster[0]["role"] = "Difensore"
	GameState.active_companion_id = "qa_assault"
	engine.begin(GameState.player, false)
	for attempt in range(10):
		engine._companion_assist()
	if not engine.defending:
		_fail("Il ruolo Difensore non attiva la guardia.")
		return
	GameState.roster[0]["role"] = "Supporto"
	GameState.player["hp"] = 20
	engine.begin(GameState.player, false)
	for attempt in range(10):
		engine._companion_assist()
	if int(GameState.player["hp"]) <= 20:
		_fail("Il ruolo Supporto non cura l'eroe.")
		return
	GameState.roster[0]["role"] = "Arcanista"
	GameState.player["energy"] = 0
	engine.begin(GameState.player, false)
	for attempt in range(10):
		engine._companion_assist()
	if int(GameState.player["energy"]) <= 0:
		_fail("Il ruolo Arcanista non ripristina energia.")
		return
	GameState.roster[0]["role"] = "Controllore"
	engine.begin(GameState.player, false)
	for attempt in range(10):
		engine._companion_assist()
	if engine.enemy_effects.is_empty():
		_fail("Il ruolo Controllore non applica lo stordimento.")
		return
	GameState.start_new_game("Rest QA", "Esperimento", "Energia cosmica", "Normale")
	GameState.credits = 100
	GameState.player["hp"] = 25
	GameState.player["energy"] = 5
	ui._build_shell()
	GameState.side_quests = []
	ui._accept_side_quest("lost_signal")
	if GameState.side_quests.size() != 1 or str(GameState.side_quests[0].get("status", "")) != "active":
		_fail("Accettazione dei contratti secondari non funzionante.")
		return
	GameState.world_flags["investigated_Asgard — I Nove Regni"] = true
	GameState.add_item("data_fragment", "Frammento dati", "Non comune", "material", 1)
	var credits_before_contract: int = GameState.credits
	ui._claim_side_quest("lost_signal")
	if str(GameState.side_quests[0].get("status", "")) != "completed" or GameState.credits <= credits_before_contract or not GameState.achievements.has("Agente del multiverso"):
		_fail("Completamento o ricompense dei contratti secondari non funzionanti.")
		return
	GameState.credits = 100
	GameState.player["hp"] = 25
	GameState.player["energy"] = 5
	ui._rest_at_refuge()
	if int(GameState.player["hp"]) != int(GameState.player["max_hp"]) or int(GameState.player["energy"]) != int(GameState.player["max_energy"]) or GameState.credits != 70:
		_fail("Il riposo al rifugio non ripristina le risorse o non addebita il costo.")
		return
	GameState.start_new_game("Craft QA", "Tecnologia aliena", "Nanotecnologia", "Normale")
	GameState.credits = 500
	GameState.add_item("kree_alloy", "Lega Kree", "Raro", "material", 2)
	GameState.add_item("bifrost_fragment", "Frammento del Bifrost", "Raro", "material", 1)
	GameState.add_item("chi_essence", "Essenza del Chi", "Epico", "material", 2)
	GameState.add_item("antimatter_core", "Nucleo di antimateria", "Epico", "material", 1)
	GameState.add_item("void_residue", "Residuo del Vuoto", "Leggendario", "material", 2)
	GameState.add_item("quantum_shard", "Scheggia quantica", "Non comune", "material", 2)
	ui._craft_recipe("riftsteel")
	if not GameState.has_item("riftsteel") or GameState.has_item("kree_alloy"):
		_fail("La forgiatura della Lama Riftsteel non consuma correttamente i materiali.")
		return
	ui._craft_recipe("aegis")
	if not GameState.has_item("aegis") or GameState.has_item("chi_essence"):
		_fail("La forgiatura della Corazza Aegis non funziona.")
		return
	ui._craft_recipe("void_seal")
	if not GameState.has_item("void_seal") or GameState.has_item("void_residue"):
		_fail("La creazione del Sigillo del Vuoto non funziona.")
		return
	if not GameState.achievements.has("Artigiano dimensionale"):
		_fail("La creazione di equipaggiamento non assegna l'achievement.")
		return
	print("QA PASS: poteri, campagna, sei dimensioni, loot, crafting, combo, compagni, cure, boss e salvataggi.")
	get_tree().quit(0)

func _count_item(item_id: String) -> int:
	for item in GameState.inventory:
		if str(item.get("id", "")) == item_id:
			return int(item.get("count", 1))
	return 0

func _fail(message: String) -> void:
	push_error("QA FAIL: " + message)
	get_tree().quit(1)
