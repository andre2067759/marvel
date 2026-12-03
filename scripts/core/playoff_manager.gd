extends RefCounted
class_name PlayoffManager

static func run_promotion_playoff(sorted_table: Array, clubs_by_id: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if sorted_table.size() < 6:
		return {"winner":"","participants":[],"matches":[],"reason":"Numero di squadre insufficiente"}
	var participants: Array = []
	for index in range(2,6):
		participants.append(str(sorted_table[index].get("club_id","")))
	var semi_a := _two_leg_tie(participants[0],participants[3],clubs_by_id,sorted_table,rng)
	var semi_b := _two_leg_tie(participants[1],participants[2],clubs_by_id,sorted_table,rng)
	var final := _one_leg_tie(str(semi_a.winner),str(semi_b.winner),clubs_by_id,sorted_table,rng)
	return {"winner":str(final.winner),"participants":participants,"matches":[semi_a,semi_b,final],"reason":"Vincitore playoff promozione"}

static func _two_leg_tie(home_id: String, away_id: String, clubs: Dictionary, table: Array, rng: RandomNumberGenerator) -> Dictionary:
	var first := _simulate_leg(home_id,away_id,clubs,table,rng)
	var second := _simulate_leg(away_id,home_id,clubs,table,rng)
	var home_total: int = int(first.home_goals)+int(second.away_goals)
	var away_total: int = int(first.away_goals)+int(second.home_goals)
	var decided_by: String = "aggregate"
	if home_total == away_total:
		decided_by = "extra_time"
		for minute in range(30):
			if rng.randf() < 0.012: home_total += 1
			if rng.randf() < 0.012: away_total += 1
		if home_total == away_total:
			decided_by = "penalties"
	var winner := home_id if home_total > away_total else away_id if away_total > home_total else _strength_winner(home_id,away_id,clubs,table,rng)
	return {"home":home_id,"away":away_id,"home_aggregate":home_total,"away_aggregate":away_total,"winner":winner,"legs":[first,second],"decided_by":decided_by}

static func _one_leg_tie(home_id: String, away_id: String, clubs: Dictionary, table: Array, rng: RandomNumberGenerator) -> Dictionary:
	var match_data := _simulate_leg(home_id,away_id,clubs,table,rng)
	var home_goals: int = int(match_data.home_goals)
	var away_goals: int = int(match_data.away_goals)
	var decided_by: String = "90_minutes"
	if home_goals == away_goals:
		decided_by = "extra_time"
		for minute in range(30):
			if rng.randf() < 0.012: home_goals += 1
			if rng.randf() < 0.012: away_goals += 1
		if home_goals == away_goals:
			decided_by = "penalties"
	var winner := home_id if home_goals > away_goals else away_id if away_goals > home_goals else _strength_winner(home_id,away_id,clubs,table,rng)
	return {"home":home_id,"away":away_id,"home_goals":home_goals,"away_goals":away_goals,"winner":winner,"decided_by":decided_by,"regulation_home_goals":match_data.home_goals,"regulation_away_goals":match_data.away_goals}

static func _simulate_leg(home_id: String, away_id: String, clubs: Dictionary, table: Array, rng: RandomNumberGenerator) -> Dictionary:
	var home := _rating(home_id,clubs,table)
	var away := _rating(away_id,clubs,table)
	var advantage := (home-away)*0.035+0.12
	var home_goals := 0
	var away_goals := 0
	for minute in range(90):
		if rng.randf() < clampf(0.018+advantage*0.004,0.008,0.04): home_goals += 1
		if rng.randf() < clampf(0.018-advantage*0.004,0.008,0.04): away_goals += 1
	return {"home":home_id,"away":away_id,"home_goals":home_goals,"away_goals":away_goals}

static func _rating(club_id: String, clubs: Dictionary, table: Array) -> float:
	var rating := float(clubs.get(club_id,{}).get("rating",65))
	for row in table:
		if str(row.get("club_id","")) == club_id:
			rating += float(row.get("points",0))*0.08
			break
	return rating

static func _strength_winner(home_id: String, away_id: String, clubs: Dictionary, table: Array, rng: RandomNumberGenerator) -> String:
	return home_id if rng.randf() < clampf(0.5+(_rating(home_id,clubs,table)-_rating(away_id,clubs,table))*0.012,0.2,0.8) else away_id
