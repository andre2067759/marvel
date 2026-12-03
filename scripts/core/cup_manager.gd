extends RefCounted
class_name CupManager

static func create_cup(cup_id: String,cup_name: String,participants: Array,rng: RandomNumberGenerator) -> Dictionary:
	var teams: Array = participants.duplicate()
	teams.shuffle()
	return {
		"id":cup_id,
		"name":cup_name,
		"teams":teams,
		"round":1,
		"round_name":"Turno preliminare",
		"history":[],
		"champion":"",
		"completed":false
	}

static func simulate_next_round(cup: Dictionary,clubs_by_id: Dictionary,squads_by_id: Dictionary,rng: RandomNumberGenerator) -> Dictionary:
	if bool(cup.get("completed",false)):
		return {}
	var teams: Array = cup.get("teams",[]).duplicate()
	if teams.size() <= 1:
		cup["completed"] = true
		cup["champion"] = str(teams[0]) if not teams.is_empty() else ""
		return {"champion":cup.get("champion",""),"round":int(cup.get("round",1)),"matches":[]}
	teams.shuffle()
	var winners: Array = []
	var matches: Array = []
	var bye_team: String = ""
	if teams.size()%2 == 1:
		bye_team = str(teams.pop_back())
		winners.append(bye_team)
	for i in range(0,teams.size(),2):
		var home_id: String = str(teams[i])
		var away_id: String = str(teams[i+1])
		var home_club: Dictionary = clubs_by_id.get(home_id,{"id":home_id,"name":home_id,"rating":65})
		var away_club: Dictionary = clubs_by_id.get(away_id,{"id":away_id,"name":away_id,"rating":65})
		var home_squad: Array = _best_eleven(squads_by_id.get(home_id,[]))
		var away_squad: Array = _best_eleven(squads_by_id.get(away_id,[]))
		var home_reference: Dictionary = {"mentality":"Equilibrata","style":"Contropiede"}
		var home_tactics: Dictionary = OpponentAI.prepare(home_club,home_squad,home_reference,true,0,rng)
		var away_tactics: Dictionary = OpponentAI.prepare(away_club,away_squad,home_tactics,false,0,rng)
		var match_state: Dictionary = MatchEngine.start_match(
			home_club,away_club,home_squad,away_squad,home_tactics,away_tactics,rng.randi()
		)
		while not bool(match_state.finished):
			MatchEngine.advance_minute(match_state)
		var home_goals: int = int(match_state.home_goals)
		var away_goals: int = int(match_state.away_goals)
		var winner_id: String = home_id if home_goals > away_goals else away_id if away_goals > home_goals else (home_id if rng.randf() >= 0.5 else away_id)
		winners.append(winner_id)
		matches.append({
			"home":home_id,"away":away_id,"home_goals":home_goals,"away_goals":away_goals,
			"winner":winner_id,"decided_by_penalties":home_goals==away_goals
		})
	if winners.size() == 1:
		cup["completed"] = true
		cup["champion"] = str(winners[0])
	var round_data := {
		"round":int(cup.get("round",1)),
		"round_name":_round_name(winners.size()),
		"matches":matches,
		"bye_team":bye_team,
		"winners":winners.duplicate()
	}
	cup["history"].append(round_data)
	cup["teams"] = winners
	cup["round"] = int(cup.get("round",1))+1
	cup["round_name"] = _round_name(winners.size())
	if bool(cup.completed):
		round_data["champion"] = str(cup.champion)
	return round_data

static func _best_eleven(squad: Array) -> Array:
	var result: Array = []
	if squad.is_empty():
		return result
	var required: Array[String] = ["POR","TD","DC","DC","TS","CDC","CC","CC","AD","ATT","AS"]
	var used: Array = []
	for position in required:
		var chosen: Dictionary = {}
		for player in squad:
			if used.has(str(player.id)) or str(player.position) != position:
				continue
			if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
				continue
			if chosen.is_empty() or int(player.get("overall",60))>int(chosen.get("overall",60)):
				chosen = player
		if chosen.is_empty():
			var group: String = FootballDatabase.position_group(position)
			for player in squad:
				if used.has(str(player.id)) or FootballDatabase.position_group(str(player.position)) != group:
					continue
				if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
					continue
				if chosen.is_empty() or int(player.get("overall",60))>int(chosen.get("overall",60)):
					chosen = player
		if not chosen.is_empty():
			used.append(str(chosen.id))
			result.append(chosen)
	if result.size() < mini(11,squad.size()):
		var sorted: Array = squad.duplicate()
		sorted.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("overall",60))>int(b.get("overall",60)))
		for player in sorted:
			if result.size() >= 11:
				break
			if not used.has(str(player.id)):
				result.append(player)
	return result

static func _round_name(remaining: int) -> String:
	if remaining <= 1:
		return "Finale"
	if remaining == 2:
		return "Finale"
	if remaining <= 4:
		return "Semifinali"
	if remaining <= 8:
		return "Quarti di finale"
	if remaining <= 16:
		return "Ottavi di finale"
	if remaining <= 32:
		return "Sedicesimi di finale"
	return "Turno preliminare"
