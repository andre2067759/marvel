extends RefCounted
class_name CompetitionManager

static func build_round_robin(club_ids: Array) -> Array:
	var teams: Array = club_ids.duplicate()
	if teams.size() < 2:
		return []
	if teams.size() % 2 == 1:
		teams.append("BYE")
	var count: int = teams.size()
	var rounds: Array = []
	var rotating: Array = teams.duplicate()
	for round_index in range(count - 1):
		var fixtures: Array = []
		for i in range(count / 2):
			var home: String = str(rotating[i])
			var away: String = str(rotating[count - 1 - i])
			if home != "BYE" and away != "BYE":
				fixtures.append({"home":away,"away":home} if round_index % 2 == 1 else {"home":home,"away":away})
		rounds.append(fixtures)
		var last: Variant = rotating.pop_back()
		rotating.insert(1,last)
	var full: Array = rounds.duplicate(true)
	for round_data in rounds:
		var reverse_round: Array = []
		for fixture in round_data:
			reverse_round.append({"home":fixture.away,"away":fixture.home})
		full.append(reverse_round)
	var result: Array = []
	for week_index in range(full.size()):
		for fixture in full[week_index]:
			result.append({"week":week_index+1,"home":fixture.home,"away":fixture.away,"played":false,"home_goals":-1,"away_goals":-1})
	return result

static func empty_table(clubs: Array) -> Array:
	var table: Array = []
	for club in clubs:
		table.append({"club_id":str(club.id),"club_name":str(club.name),"played":0,"won":0,"drawn":0,"lost":0,"gf":0,"ga":0,"gd":0,"points":0})
	return table

static func apply_result(table: Array, home_id: String, away_id: String, home_goals: int, away_goals: int) -> void:
	for row in table:
		if str(row.club_id) == home_id:
			_update_row(row,home_goals,away_goals)
		elif str(row.club_id) == away_id:
			_update_row(row,away_goals,home_goals)
	table.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.points) != int(b.points):
			return int(a.points) > int(b.points)
		if int(a.gd) != int(b.gd):
			return int(a.gd) > int(b.gd)
		return int(a.gf) > int(b.gf)
	)

static func _update_row(row: Dictionary, scored: int, conceded: int) -> void:
	row.played = int(row.played)+1
	row.gf = int(row.gf)+scored
	row.ga = int(row.ga)+conceded
	row.gd = int(row.gf)-int(row.ga)
	if scored > conceded:
		row.won = int(row.won)+1
		row.points = int(row.points)+3
	elif scored == conceded:
		row.drawn = int(row.drawn)+1
		row.points = int(row.points)+1
	else:
		row.lost = int(row.lost)+1
