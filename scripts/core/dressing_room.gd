extends RefCounted
class_name DressingRoom

static func create_state(squad: Array) -> Dictionary:
	var leaders: Array[String] = []
	for player in squad:
		if int(player.get("overall",0)) >= 82:
			leaders.append(str(player.get("id","")))
	return {"chemistry":58,"mood":68,"cohesion":55,"leaders":leaders,"last_event":"La squadra si sta conoscendo","events":[]}

static func weekly_update(squad: Array, starters: Array, result: Dictionary, training_focus: String, state: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var wins := 0
	var losses := 0
	var goals_for := int(result.get("user_goals",0))
	var goals_against := int(result.get("opponent_goals",0))
	if not result.is_empty():
		if goals_for > goals_against: wins = 1
		elif goals_for < goals_against: losses = 1
	var starter_count := 0
	var average_morale := 0.0
	for player in squad:
		var player_id := str(player.get("id",""))
		var is_starter := starters.has(player_id)
		var morale := int(player.get("morale",65))
		if is_starter:
			starter_count += 1
			morale += 1
		elif str(player.get("role","")) in ["Fondamentale","Importante"] and int(player.get("appearances",0)) < 3:
			morale -= 2
		if wins > 0: morale += 3
		elif losses > 0: morale -= 3
		if training_focus == "Recupero":
			morale += 1
		player["morale"] = clampi(morale,25,100)
		average_morale += float(player["morale"])
	average_morale /= float(maxi(1,squad.size()))
	var chemistry := int(state.get("chemistry",58))
	var cohesion := int(state.get("cohesion",55))
	chemistry = clampi(chemistry + (2 if wins > 0 else -2 if losses > 0 else 0) + (1 if average_morale >= 75 else -1 if average_morale < 48 else 0),20,100)
	cohesion = clampi(cohesion + (1 if starter_count >= 10 else 0) + (1 if training_focus == "Tattica" else 0),20,100)
	var mood := clampi(int(round(average_morale*0.65+chemistry*0.35)),20,100)
	var event := "Lo spogliatoio è sereno e il gruppo lavora con fiducia."
	if losses > 0 and average_morale < 58:
		event = "Dopo la sconfitta emergono malumori: servono dialogo e risultati."
	elif wins > 0 and chemistry >= 65:
		event = "La vittoria rafforza il gruppo: cresce la fiducia reciproca."
	elif cohesion < 48:
		event = "La squadra fatica a trovare automatismi. Il lavoro tattico può aiutare."
	state["chemistry"] = chemistry
	state["cohesion"] = cohesion
	state["mood"] = mood
	state["last_event"] = event
	var events: Array = state.get("events",[])
	events.push_front({"week":int(result.get("week",0)),"text":event,"chemistry":chemistry,"mood":mood})
	while events.size() > 12: events.pop_back()
	state["events"] = events
	return state

static func team_talk(squad: Array, tone: String, state: Dictionary) -> Dictionary:
	var change := 0
	match tone:
		"Motivazionale": change = 5
		"Calmo": change = 2
		"Esigente": change = 1
		" duro": change = -2
		_: return {"status":"Discorso non valido","message":"Scegli un tono disponibile."}
	for player in squad:
		var morale := int(player.get("morale",65))
		if tone == "Esigente" and int(player.get("overall",60)) >= 80:
			morale += 2
		else:
			morale += change
		player["morale"] = clampi(morale,20,100)
	state["mood"] = clampi(int(state.get("mood",60))+change,20,100)
	state["last_event"] = "Discorso "+tone.to_lower()+": il gruppo ha reagito."
	return {"status":"Discorso tenuto","message":str(state["last_event"])}
