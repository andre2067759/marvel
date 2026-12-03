extends RefCounted
class_name MatchEngine

static func team_strength(squad: Array,fatigue_map: Dictionary = {}) -> float:
	if squad.is_empty():
		return 60.0
	var ratings: Array[float] = []
	for player in squad:
		var rating: float = float(player.get("overall",60))
		rating += (float(player.get("fitness",75))-75.0)*0.055
		rating += (float(player.get("morale",70))-70.0)*0.025
		rating -= float(fatigue_map.get(str(player.get("id","")),0.0))*0.20
		ratings.append(rating)
	ratings.sort()
	var starters: int = mini(11,ratings.size())
	var total: float = 0.0
	for i in range(ratings.size()-starters,ratings.size()):
		total += ratings[i]
	return total / float(starters)

static func start_match(home_club: Dictionary, away_club: Dictionary, home_squad: Array, away_squad: Array, home_tactics: Dictionary, away_tactics: Dictionary, seed_value: int = 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	return {"home":home_club.duplicate(true),"away":away_club.duplicate(true),"home_squad":home_squad,"away_squad":away_squad,"home_tactics":home_tactics.duplicate(true),"away_tactics":away_tactics.duplicate(true),"minute":0,"home_goals":0,"away_goals":0,"home_shots":0,"away_shots":0,"home_shots_on_target":0,"away_shots_on_target":0,"home_saves":0,"away_saves":0,"home_corners":0,"away_corners":0,"home_fouls":0,"away_fouls":0,"home_yellows":0,"away_yellows":0,"home_reds":0,"away_reds":0,"home_possession":50,"home_fatigue":{},"away_fatigue":{},"events":[],"finished":false,"rng_seed":rng.seed,"rng_state":rng.state}

static func advance_minute(match_state: Dictionary) -> Dictionary:
	if bool(match_state.get("finished",false)):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(match_state.get("rng_seed",1))
	rng.state = int(match_state.get("rng_state",0))
	var minute: int = int(match_state.minute)+1
	match_state.minute = minute
	var home_fatigue: Dictionary = match_state.get("home_fatigue",{})
	var away_fatigue: Dictionary = match_state.get("away_fatigue",{})
	for player in match_state.home_squad:
		var home_player_id: String = str(player.get("id",""))
		home_fatigue[home_player_id] = minf(90.0,float(home_fatigue.get(home_player_id,0.0))+0.16)
	for player in match_state.away_squad:
		var away_player_id: String = str(player.get("id",""))
		away_fatigue[away_player_id] = minf(90.0,float(away_fatigue.get(away_player_id,0.0))+0.16)
	match_state["home_fatigue"] = home_fatigue
	match_state["away_fatigue"] = away_fatigue

	var home_ai_event: Dictionary = _adapt_cpu_tactics(match_state,"home",minute)
	var away_ai_event: Dictionary = _adapt_cpu_tactics(match_state,"away",minute)
	var tactical_summaries: Array[String] = []
	if not home_ai_event.is_empty():
		match_state.events.append(home_ai_event)
		tactical_summaries.append(str(home_ai_event.get("text","")))
	if not away_ai_event.is_empty():
		match_state.events.append(away_ai_event)
		tactical_summaries.append(str(away_ai_event.get("text","")))
	var home_strength: float = team_strength(match_state.home_squad,home_fatigue)+3.0+_tactic_bonus(match_state.home_tactics)
	var away_strength: float = team_strength(match_state.away_squad,away_fatigue)+_tactic_bonus(match_state.away_tactics)
	var chance: float = rng.randf()
	var home_probability: float = clampf(0.095+(home_strength-away_strength)*0.003,0.035,0.18)
	var away_probability: float = clampf(0.085+(away_strength-home_strength)*0.003,0.03,0.17)
	var event: Dictionary = {}
	if chance < home_probability:
		event = _resolve_shot(match_state,true,rng,home_strength,away_strength)
	elif chance > 1.0-away_probability:
		event = _resolve_shot(match_state,false,rng,away_strength,home_strength)
	elif chance > 0.96:
		event = _resolve_foul(match_state,rng)
	elif chance > 0.93:
		event = _resolve_card(match_state,rng)
	elif chance > 0.78:
		event = {"minute":minute,"type":"moment","text":_tactical_comment(match_state,rng)}
	if minute == 45:
		event = {"minute":minute,"type":"break","text":"INTERVALLO. Le squadre rientrano negli spogliatoi."}
	if minute == 90:
		event = {"minute":minute,"type":"fulltime","text":"FISCHIO FINALE. La partita è terminata."}
	if not event.is_empty():
		match_state.events.append(event)
	if not tactical_summaries.is_empty():
		var tactical_text: String = " ".join(PackedStringArray(tactical_summaries))
		if event.is_empty():
			event = {"minute":minute,"type":"ai_tactical_adaptation","text":tactical_text}
		else:
			event["text"] = str(event.get("text",""))+"  ·  "+tactical_text
	match_state.home_possession = clampi(int(round(50.0+(home_strength-away_strength)*0.65+rng.randf_range(-6.0,6.0))),25,75)
	match_state.rng_state = rng.state
	if minute >= 90:
		match_state.finished = true
	return event

static func _resolve_shot(match_state: Dictionary,home_attacking: bool,rng: RandomNumberGenerator,attacking_strength: float,defending_strength: float) -> Dictionary:
	var attack_key: String = "home" if home_attacking else "away"
	var defend_key: String = "away" if home_attacking else "home"
	var attacking_squad: Array = match_state.home_squad if home_attacking else match_state.away_squad
	var defending_squad: Array = match_state.away_squad if home_attacking else match_state.home_squad
	var attacking_club: Dictionary = match_state.home if home_attacking else match_state.away
	var defending_club: Dictionary = match_state.away if home_attacking else match_state.home
	match_state[attack_key+"_shots"] = int(match_state.get(attack_key+"_shots",0))+1
	var attack_quality: float = _attacking_quality(attacking_squad)
	var keeper_quality: float = _keeper_quality(defending_squad)
	var accuracy: float = clampf(0.56+(attack_quality-70.0)*0.004-(keeper_quality-70.0)*0.002+(attacking_strength-defending_strength)*0.001,0.36,0.78)
	if rng.randf() < accuracy:
		match_state[attack_key+"_shots_on_target"] = int(match_state.get(attack_key+"_shots_on_target",0))+1
		var goal_probability: float = clampf(0.19+(attack_quality-70.0)*0.003+(attacking_strength-defending_strength)*0.001,0.10,0.34)
		if rng.randf() < goal_probability:
			match_state[attack_key+"_goals"] = int(match_state.get(attack_key+"_goals",0))+1
			var scorer: Dictionary = _select_scorer(attacking_squad,rng)
			if not scorer.is_empty():
				scorer["goals"] = int(scorer.get("goals",0))+1
			var assister: Dictionary = _select_assister(attacking_squad,str(scorer.get("id","")),rng)
			if not assister.is_empty():
				assister["assists"] = int(assister.get("assists",0))+1
			return {"minute":int(match_state.minute),"type":"goal","team":attack_key,"scorer_id":str(scorer.get("id","")),"scorer":str(scorer.get("name",attacking_club.get("name",""))),"assist_id":str(assister.get("id","")),"assist":str(assister.get("name","")),"text":"GOOOL! "+str(scorer.get("name",attacking_club.get("name","")))+" segna per "+str(attacking_club.get("name",""))+(" su assist di "+str(assister.get("name","")) if not assister.is_empty() else "")+"!"}
		match_state[defend_key+"_saves"] = int(match_state.get(defend_key+"_saves",0))+1
		if rng.randf() < 0.27:
			match_state[attack_key+"_corners"] = int(match_state.get(attack_key+"_corners",0))+1
			return {"minute":int(match_state.minute),"type":"corner","team":attack_key,"text":"Grande parata di "+str(defending_club.get("name",""))+"! Sarà calcio d'angolo per "+str(attacking_club.get("name",""))+"."}
		return {"minute":int(match_state.minute),"type":"save","team":defend_key,"text":"Conclusione nello specchio: il portiere di "+str(defending_club.get("name",""))+" respinge."}
	if rng.randf() < 0.12:
		match_state[attack_key+"_corners"] = int(match_state.get(attack_key+"_corners",0))+1
		return {"minute":int(match_state.minute),"type":"corner","team":attack_key,"text":"Deviazione della difesa: calcio d'angolo per "+str(attacking_club.get("name",""))+"."}
	return {"minute":int(match_state.minute),"type":"shot","team":attack_key,"text":str(attacking_club.get("name",""))+" conclude, ma il pallone termina fuori."}

static func _attacking_quality(squad: Array) -> float:
	var values: Array[int] = []
	for player in squad:
		var position: String = str(player.get("position",""))
		if position in ["ATT","AD","AS","CC"]:
			var attributes: Dictionary = player.get("attributes",{})
			values.append(int(attributes.get("shooting",player.get("overall",60))))
	if values.is_empty():
		for player in squad:
			values.append(int(player.get("overall",60)))
	values.sort()
	var count: int = mini(4,values.size())
	var total: float = 0.0
	for i in range(values.size()-count,values.size()):
		total += float(values[i])
	return total/float(maxi(1,count))

static func _select_assister(squad: Array,scorer_id: String,rng: RandomNumberGenerator) -> Dictionary:
	var candidates: Array = []
	var weights: Array[float] = []
	var total_weight: float = 0.0
	for player in squad:
		var player_id: String = str(player.get("id",""))
		if player_id == scorer_id:
			continue
		var position: String = str(player.get("position",""))
		var attributes: Dictionary = player.get("attributes",{})
		var weight: float = 1.0+float(attributes.get("passing",player.get("overall",60)))*0.04
		if position in ["CC","CDC","AD","AS"]:
			weight *= 1.45
		candidates.append(player)
		weights.append(weight)
		total_weight += weight
	if candidates.is_empty() or rng.randf() > 0.72:
		return {}
	var roll: float = rng.randf()*total_weight
	for i in range(candidates.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates.back()

static func _keeper_quality(squad: Array) -> float:
	for player in squad:
		if str(player.get("position","")) == "POR":
			return float(player.get("overall",65))
	return 65.0

static func _resolve_foul(match_state: Dictionary,rng: RandomNumberGenerator) -> Dictionary:
	var home_fouls: bool = rng.randf() < 0.5
	var team_key: String = "home" if home_fouls else "away"
	var club: Dictionary = match_state.home if home_fouls else match_state.away
	var squad: Array = match_state.home_squad if home_fouls else match_state.away_squad
	match_state[team_key+"_fouls"] = int(match_state.get(team_key+"_fouls",0))+1
	var player_name: String = str(club.get("name","La squadra"))
	if not squad.is_empty():
		var player: Dictionary = squad[rng.randi_range(0,squad.size()-1)]
		player_name = str(player.get("name",player_name))
	return {"minute":int(match_state.minute),"type":"foul","team":team_key,"text":"Fallo di "+player_name+" ("+str(club.get("name",""))+"). L'arbitro interrompe il gioco."}

static func _resolve_card(match_state: Dictionary,rng: RandomNumberGenerator) -> Dictionary:
	var is_home: bool = rng.randf() < 0.5
	var team_key: String = "home" if is_home else "away"
	var card_squad: Array = match_state.home_squad if is_home else match_state.away_squad
	var card_team: Dictionary = match_state.home if is_home else match_state.away
	var booked: Dictionary = _select_carded_player(card_squad,rng)
	if booked.is_empty():
		return {}
	if rng.randf() < 0.045:
		booked["red_cards"] = int(booked.get("red_cards",0))+1
		booked["suspension_weeks"] = maxi(2,int(booked.get("suspension_weeks",0))+2)
		match_state[team_key+"_reds"] = int(match_state.get(team_key+"_reds",0))+1
		var active_squad: Array = match_state.get(team_key+"_squad",[])
		active_squad.erase(booked)
		match_state[team_key+"_squad"] = active_squad
		return {"minute":int(match_state.minute),"type":"red_card","team":team_key,"player_id":str(booked.get("id","")),"player":str(booked.get("name","")),"text":"CARTELLINO ROSSO! "+str(booked.get("name",""))+" lascia il campo: "+str(card_team.get("name",""))+" resta in dieci."}
	booked["yellow_cards"] = int(booked.get("yellow_cards",0))+1
	match_state[team_key+"_yellows"] = int(match_state.get(team_key+"_yellows",0))+1
	var suspended: bool = int(booked.get("yellow_cards",0)) >= 5
	if suspended:
		booked["suspension_weeks"] = maxi(2,int(booked.get("suspension_weeks",0)))
		booked["yellow_cards"] = 0
	var text: String = "AMMONIZIONE: "+str(booked.get("name",""))+" ("+str(card_team.get("name",""))+")."
	if suspended:
		text += " Scatterà una giornata di squalifica."
	return {"minute":int(match_state.minute),"type":"yellow_card","team":team_key,"player_id":str(booked.get("id","")),"player":str(booked.get("name","")),"text":text}

static func _select_carded_player(squad: Array,rng: RandomNumberGenerator) -> Dictionary:
	var candidates: Array = []
	for player in squad:
		if int(player.get("suspension_weeks",0)) > 0 or int(player.get("red_cards",0)) > 0:
			continue
		if str(player.get("position","")) in ["DC","TD","TS","CDC"]:
			candidates.append(player)
	if candidates.is_empty():
		for player in squad:
			if int(player.get("suspension_weeks",0)) <= 0 and int(player.get("red_cards",0)) <= 0:
				candidates.append(player)
	if candidates.is_empty():
		return {}
	return candidates[rng.randi_range(0,candidates.size()-1)]

static func _select_scorer(squad: Array,rng: RandomNumberGenerator) -> Dictionary:
	if squad.is_empty():
		return {}
	var candidates: Array = []
	var weights: Array[float] = []
	var total_weight: float = 0.0
	for player in squad:
		var position: String = str(player.get("position",""))
		var weight: float = 1.0
		if position in ["ATT","AD","AS"]:
			weight = 5.0
		elif position in ["CC","CDC"]:
			weight = 2.0
		elif position in ["DC","TD","TS"]:
			weight = 0.8
		elif position == "POR":
			weight = 0.05
		weight += float(player.get("overall",60))*0.012
		candidates.append(player)
		weights.append(weight)
		total_weight += weight
	var roll: float = rng.randf()*total_weight
	for i in range(candidates.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return candidates[i]
	return candidates.back()

static func _tactic_bonus(tactics: Dictionary) -> float:
	var bonus: float = 0.0
	var mentality: String = str(tactics.get("mentality","Equilibrata"))
	if mentality == "Offensiva":
		bonus += 1.7
	elif mentality == "Difensiva":
		bonus -= 0.9
	var style: String = str(tactics.get("style","Possesso"))
	match style:
		"Pressing alto":
			bonus += 1.1
		"Contropiede":
			bonus += 0.65
		"Ampiezza":
			bonus += 0.45
		"Transizioni rapide":
			bonus += 0.8
		"Possesso":
			bonus += 0.35
	var chemistry: float = float(tactics.get("chemistry",50))
	var cohesion: float = float(tactics.get("cohesion",50))
	bonus += (chemistry-50.0)*0.018
	bonus += (cohesion-50.0)*0.012
	return bonus

static func _adapt_cpu_tactics(match_state: Dictionary,team_key: String,minute: int) -> Dictionary:
	if not [30,45,60,75].has(minute):
		return {}
	var user_club_id: String = str(match_state.get("user_club_id",""))
	var own_club: Dictionary = match_state.get(team_key,{})
	if not user_club_id.is_empty() and str(own_club.get("id","")) == user_club_id:
		return {}
	var checkpoints: Array = match_state.get("ai_checkpoints",[])
	var checkpoint: String = team_key+"_"+str(minute)
	if checkpoints.has(checkpoint):
		return {}
	checkpoints.append(checkpoint)
	match_state["ai_checkpoints"] = checkpoints
	var other_key: String = "away" if team_key == "home" else "home"
	var own_goals: int = int(match_state.get(team_key+"_goals",0))
	var other_goals: int = int(match_state.get(other_key+"_goals",0))
	var own_possession: int = int(match_state.get("home_possession",50))
	if team_key == "away":
		own_possession = 100-own_possession
	var tactics: Dictionary = match_state.get(team_key+"_tactics",{}).duplicate(true)
	var old_mentality: String = str(tactics.get("mentality","Equilibrata"))
	var old_style: String = str(tactics.get("style","Possesso"))
	var old_formation: String = str(tactics.get("formation","4-2-3-1"))
	var explanation: String = ""
	if own_goals < other_goals and minute >= 45:
		tactics["mentality"] = "Offensiva" if minute >= 60 else "Equilibrata"
		tactics["style"] = "Pressing alto" if minute >= 60 else "Ampiezza"
		if minute >= 60:
			tactics["formation"] = "4-3-3"
		explanation = "L'allenatore avversario aumenta il peso offensivo per cercare il pareggio."
	elif own_goals > other_goals and minute >= 60:
		tactics["mentality"] = "Difensiva"
		tactics["style"] = "Contropiede"
		tactics["formation"] = "4-1-4-1"
		explanation = "L'avversario protegge il vantaggio e prepara ripartenze."
	elif minute >= 45 and own_possession < 39:
		tactics["style"] = "Transizioni rapide"
		tactics["formation"] = "3-5-2" if old_formation != "3-5-2" else "4-2-3-1"
		explanation = "La squadra avversaria cerca di superare il pressing con transizioni rapide."
	elif minute >= 60 and own_goals == other_goals and own_possession > 60:
		tactics["style"] = "Ampiezza"
		tactics["mentality"] = "Offensiva"
		explanation = "L'avversario allarga il gioco per trovare spazio contro il blocco difensivo."
	if explanation.is_empty():
		return {}
	match_state[team_key+"_tactics"] = tactics
	return {"minute":minute,"type":"ai_tactical_adaptation","team":team_key,"old_formation":old_formation,"new_formation":str(tactics.get("formation",old_formation)),"old_mentality":old_mentality,"new_mentality":str(tactics.get("mentality",old_mentality)),"old_style":old_style,"new_style":str(tactics.get("style",old_style)),"text":"LETTURA TATTICA AVVERSARIA: "+explanation}

static func _tactical_comment(match_state: Dictionary,rng: RandomNumberGenerator) -> String:
	var team_key: String = "home" if rng.randf() < float(match_state.get("home_possession",50))/100.0 else "away"
	var club: Dictionary = match_state.get(team_key,{})
	var club_name: String = str(club.get("name","La squadra"))
	var tactics: Dictionary = match_state.get(team_key+"_tactics",{})
	var style: String = str(tactics.get("style","Possesso"))
	var comments: Array[String] = []
	match style:
		"Pressing alto":
			comments = [club_name+" aggredisce subito il portatore e riconquista palla nella meta campo avversaria.","La pressione di "+club_name+" costringe la difesa a un rinvio impreciso.",club_name+" accorcia le distanze e chiude le linee di passaggio."]
		"Contropiede","Transizioni rapide":
			comments = [club_name+" riparte con pochi tocchi e attacca lo spazio alle spalle della difesa.","Transizione veloce di "+club_name+": la squadra avversaria deve rincorrere.",club_name+" ribalta il fronte e prova a sorprendere la retroguardia."]
		"Ampiezza":
			comments = [club_name+" allarga il gioco sulle corsie e cerca il cross.","Cambio di campo preciso: "+club_name+" prova a creare superiorita laterale.","Gli esterni di "+club_name+" attaccano la profondita."]
		_:
			comments = [club_name+" mantiene il possesso e cerca un varco tra le linee.","Grande recupero a centrocampo, il pubblico si accende.","Fase di studio: le squadre cercano spazi tra le linee.","Bellissima combinazione nello stretto, manca il passaggio finale."]
	return comments[rng.randi_range(0,comments.size()-1)]
