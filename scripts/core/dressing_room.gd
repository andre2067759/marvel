extends RefCounted
class_name DressingRoom

static func create_state(squad: Array) -> Dictionary:
	var leaders: Array[String] = []
	for player in squad:
		if int(player.get("overall",0)) >= 82:
			leaders.append(str(player.get("id","")))
	var captain_id: String = ""
	var best_leadership: int = -1
	for player in squad:
		var leadership: int = int(player.get("overall",60))+int(player.get("morale",65))/4
		if leadership > best_leadership:
			best_leadership = leadership
			captain_id = str(player.get("id",""))
	return {"chemistry":58,"mood":68,"cohesion":55,"leaders":leaders,"captain_id":captain_id,"last_event":"La squadra si sta conoscendo","events":[]}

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
		var unavailable: bool = int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0
		if is_starter:
			starter_count += 1
			morale += 1
			player["consecutive_bench_matches"] = 0
		elif unavailable:
			player["consecutive_bench_matches"] = 0
		else:
			player["consecutive_bench_matches"] = int(player.get("consecutive_bench_matches",0))+1
			if str(player.get("role","")) in ["Fondamentale","Importante"] and int(player.get("consecutive_bench_matches",0)) >= 2:
				morale -= 4
			elif str(player.get("role","")) == "Promessa" and int(player.get("age",25)) < 22:
				morale -= 1
		if wins > 0: morale += 3
		elif losses > 0: morale -= 3
		match str(player.get("personality","Professionista")):
			"Leader":
				if is_starter: morale += 1
			"Carismatico":
				if is_starter and wins > 0: morale += 1
			"Ambizioso":
				if wins > 0 and is_starter: morale += 1
			"Impulsivo":
				if losses > 0: morale -= 1
			"Riservato":
				if losses > 0 and not is_starter: morale -= 1
		if training_focus == "Recupero":
			morale += 1
		player["morale"] = clampi(morale,25,100)
		average_morale += float(player["morale"])
	average_morale /= float(maxi(1,squad.size()))
	var chemistry := int(state.get("chemistry",58))
	var cohesion := int(state.get("cohesion",55))
	var captain_id: String = str(state.get("captain_id",""))
	var captain_played: bool = starters.has(captain_id) and not captain_id.is_empty()
	var captain_personality: String = "Professionista"
	for squad_member in squad:
		if str(squad_member.get("id","")) == captain_id:
			captain_personality = str(squad_member.get("personality","Professionista"))
			break
	chemistry = clampi(chemistry + (2 if wins > 0 else -2 if losses > 0 else 0) + (1 if average_morale >= 75 else -1 if average_morale < 48 else 0),20,100)
	cohesion = clampi(cohesion + (1 if starter_count >= 10 else 0) + (1 if training_focus == "Tattica" else 0) + (2 if captain_played else -2) + (1 if captain_played and captain_personality in ["Leader","Carismatico"] else 0),20,100)
	var mood := clampi(int(round(average_morale*0.65+chemistry*0.35)),20,100)
	var event := "Lo spogliatoio è sereno e il gruppo lavora con fiducia."
	if losses > 0 and average_morale < 58:
		event = "Dopo la sconfitta emergono malumori: servono dialogo e risultati."
	elif wins > 0 and chemistry >= 65:
		event = "La vittoria rafforza il gruppo: cresce la fiducia reciproca."
	elif cohesion < 48:
		event = "La squadra fatica a trovare automatismi. Il lavoro tattico può aiutare."
	elif not captain_played:
		event = "Il capitano non ha guidato la squadra in campo: il gruppo perde un riferimento."
	else:
		for player in squad:
			if str(player.get("role","")) in ["Fondamentale","Importante"] and int(player.get("morale",65)) < 42:
				event = str(player.get("name","Un titolare"))+" è scontento del minutaggio: la situazione richiede attenzione."
				break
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
		"Duro": change = -2
		_: return {"status":"Discorso non valido","message":"Scegli un tono disponibile."}
	var total_change: int = 0
	var captain_id: String = str(state.get("captain_id",""))
	var average_morale: float = 0.0
	for player in squad:
		var morale: int = int(player.get("morale",65))
		var personality: String = str(player.get("personality","Professionista"))
		var individual_change: int = change
		match tone:
			"Motivazionale":
				if personality in ["Ambizioso","Carismatico"]: individual_change += 2
				elif personality == "Leader": individual_change += 1
			"Calmo":
				if personality in ["Riservato","Professionista"]: individual_change += 1
			"Esigente":
				if personality in ["Ambizioso","Leader"]: individual_change += 2
				elif personality == "Impulsivo": individual_change -= 1
			"Duro":
				if personality in ["Impulsivo","Riservato"]: individual_change -= 2
				elif personality == "Leader" and morale >= 70: individual_change += 1
		if str(player.get("id","")) == captain_id and tone == "Duro" and morale < 60:
			individual_change -= 1
		player["morale"] = clampi(morale+individual_change,20,100)
		total_change += individual_change
		average_morale += float(player["morale"])
	average_morale /= float(maxi(1,squad.size()))
	var average_change: float = float(total_change)/float(maxi(1,squad.size()))
	var mood: int = clampi(int(round(average_morale*0.65+float(state.get("chemistry",58))*0.35)),20,100)
	var chemistry: int = int(state.get("chemistry",58))
	var cohesion: int = int(state.get("cohesion",55))
	if tone == "Motivazionale": chemistry += 2
	elif tone == "Calmo": chemistry += 1
	elif tone == "Esigente": cohesion += 2
	elif tone == "Duro":
		if int(state.get("mood",60)) < 55: chemistry -= 3
		else: cohesion += 1
	state["mood"] = mood
	state["chemistry"] = clampi(chemistry,20,100)
	state["cohesion"] = clampi(cohesion,20,100)
	var reaction: String = "Il gruppo ha reagito in modo composto."
	if tone == "Motivazionale": reaction = "Il discorso accende ambizione e fiducia nei giocatori piu' ricettivi."
	elif tone == "Calmo": reaction = "Il tono rassicurante riduce la tensione e stabilizza il gruppo."
	elif tone == "Esigente": reaction = "I leader e i giocatori ambiziosi apprezzano la richiesta di responsabilita."
	elif tone == "Duro" and mood < 55: reaction = "Il discorso duro divide lo spogliatoio: serviranno risultati per ricucire."
	elif tone == "Duro": reaction = "Il gruppo piu' esperto reagisce alla richiesta di carattere."
	state["last_event"] = "Discorso "+tone.to_lower()+": "+reaction
	return {"status":"Discorso tenuto","message":str(state["last_event"]),"morale_change":snappedf(average_change,0.1),"mood":mood,"chemistry":state["chemistry"],"cohesion":state["cohesion"]}
