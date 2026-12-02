extends RefCounted
class_name MatchEngine

static func team_strength(squad: Array) -> float:
	if squad.is_empty():
		return 60.0
	var ratings: Array[int] = []
	for player in squad:
		ratings.append(int(player.get("overall",60)))
	ratings.sort()
	var total: float = 0.0
	var starters: int = mini(11,ratings.size())
	for i in range(ratings.size()-starters,ratings.size()):
		total += float(ratings[i])
	return total / float(starters)

static func start_match(home_club: Dictionary, away_club: Dictionary, home_squad: Array, away_squad: Array, home_tactics: Dictionary, away_tactics: Dictionary, seed_value: int = 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	return {"home":home_club.duplicate(true),"away":away_club.duplicate(true),"home_squad":home_squad,"away_squad":away_squad,"home_tactics":home_tactics.duplicate(true),"away_tactics":away_tactics.duplicate(true),"minute":0,"home_goals":0,"away_goals":0,"home_shots":0,"away_shots":0,"home_possession":50,"events":[],"finished":false,"rng_seed":rng.seed,"rng_state":rng.state}

static func advance_minute(match_state: Dictionary) -> Dictionary:
	if bool(match_state.get("finished",false)):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(match_state.get("rng_seed",1))
	rng.state = int(match_state.get("rng_state",0))
	var minute: int = int(match_state.minute)+1
	match_state.minute = minute
	var home_strength: float = team_strength(match_state.home_squad)+3.0+_tactic_bonus(match_state.home_tactics)
	var away_strength: float = team_strength(match_state.away_squad)+_tactic_bonus(match_state.away_tactics)
	var chance: float = rng.randf()
	var home_probability: float = clampf(0.095+(home_strength-away_strength)*0.003,0.035,0.18)
	var away_probability: float = clampf(0.085+(away_strength-home_strength)*0.003,0.03,0.17)
	var event: Dictionary = {}
	if chance < home_probability:
		match_state.home_shots = int(match_state.home_shots)+1
		if rng.randf() < 0.19+maxf(0.0,home_strength-75.0)*0.003:
			match_state.home_goals = int(match_state.home_goals)+1
			var scorer: Dictionary = _select_scorer(match_state.home_squad,rng)
			if not scorer.is_empty():
				scorer["goals"] = int(scorer.get("goals",0))+1
			event = {"minute":minute,"type":"goal","team":"home","scorer_id":str(scorer.get("id","")),"scorer":str(scorer.get("name",match_state.home.name)),"text":"GOOOL! "+str(scorer.get("name",match_state.home.name))+" porta in vantaggio "+str(match_state.home.name)+"!"}
		else:
			event = {"minute":minute,"type":"shot","text":str(match_state.home.name)+" conclude: il portiere respinge!"}
	elif chance > 1.0-away_probability:
		match_state.away_shots = int(match_state.away_shots)+1
		if rng.randf() < 0.18+maxf(0.0,away_strength-75.0)*0.003:
			match_state.away_goals = int(match_state.away_goals)+1
			var scorer: Dictionary = _select_scorer(match_state.away_squad,rng)
			if not scorer.is_empty():
				scorer["goals"] = int(scorer.get("goals",0))+1
			event = {"minute":minute,"type":"goal","team":"away","scorer_id":str(scorer.get("id","")),"scorer":str(scorer.get("name",match_state.away.name)),"text":"RETE OSPITE! "+str(scorer.get("name",match_state.away.name))+" colpisce in contropiede!"}
		else:
			event = {"minute":minute,"type":"shot","text":str(match_state.away.name)+" va al tiro, conclusione fuori!"}
	elif chance > 0.78:
		event = {"minute":minute,"type":"moment","text":_neutral_comment(rng)}
	elif chance > 0.76:
		var is_home_card: bool = rng.randf() >= 0.5
		var card_squad: Array = match_state.home_squad if is_home_card else match_state.away_squad
		var card_team: Dictionary = match_state.home if is_home_card else match_state.away
		var booked: Dictionary = _select_carded_player(card_squad,rng)
		if not booked.is_empty():
			if rng.randf() < 0.06:
				booked["red_cards"] = int(booked.get("red_cards",0))+1
				booked["suspension_weeks"] = int(booked.get("suspension_weeks",0))+2
				event = {"minute":minute,"type":"red_card","team":"home" if is_home_card else "away","player":str(booked.get("name","")),"text":"CARTELLINO ROSSO! "+str(booked.get("name",""))+" lascia il campo per "+str(card_team.get("name",""))+"."}
			else:
				booked["yellow_cards"] = int(booked.get("yellow_cards",0))+1
				var suspended: bool = int(booked.get("yellow_cards",0)) >= 5
				if suspended:
					booked["suspension_weeks"] = maxi(2,int(booked.get("suspension_weeks",0)))
					booked["yellow_cards"] = 0
				event = {"minute":minute,"type":"yellow_card","team":"home" if is_home_card else "away","player":str(booked.get("name","")),"text":"AMMONIZIONE: "+str(booked.get("name",""))+" ("+str(card_team.get("name",""))+")."}
				if suspended:
					event["text"] += " Scatterà una giornata di squalifica."
	if minute == 45:
		event = {"minute":minute,"type":"break","text":"INTERVALLO. Le squadre rientrano negli spogliatoi."}
	if minute == 90:
		event = {"minute":minute,"type":"fulltime","text":"FISCHIO FINALE. La partita è terminata."}
	if not event.is_empty():
		match_state.events.append(event)
	match_state.home_possession = clampi(int(round(50.0+(home_strength-away_strength)*0.65+rng.randf_range(-6.0,6.0))),25,75)
	match_state.rng_state = rng.state
	if minute >= 90:
		match_state.finished = true
	return event

static func _select_carded_player(squad: Array,rng: RandomNumberGenerator) -> Dictionary:
	var candidates: Array = []
	for player in squad:
		if int(player.get("suspension_weeks",0)) > 0:
			continue
		if str(player.get("position","")) in ["DC","TD","TS","CDC"]:
			candidates.append(player)
	if candidates.is_empty():
		for player in squad:
			if int(player.get("suspension_weeks",0)) <= 0:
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
		bonus += 2.0
	elif mentality == "Difensiva":
		bonus -= 1.0
	var style: String = str(tactics.get("style","Possesso"))
	if style == "Pressing alto":
		bonus += 1.0
	elif style == "Contropiede":
		bonus += 0.5
	return bonus

static func _neutral_comment(rng: RandomNumberGenerator) -> String:
	var comments: Array[String] = ["Grande recupero a centrocampo, il pubblico si accende.","Fase di studio: le squadre cercano spazi tra le linee.","Cross dalla fascia, la difesa allontana di testa.","Contrasto duro ma regolare. Si continua a giocare.","Bellissima combinazione nello stretto, manca l'ultimo passaggio.","La pressione aumenta: entrambe le panchine sono in piedi."]
	return comments[rng.randi_range(0,comments.size()-1)]
