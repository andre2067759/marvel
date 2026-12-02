extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	print("[QA] Checking club database...")
	var clubs: Array = FootballDatabase.all_clubs()
	assert(clubs.size() == 96, "Expected 96 club identities, found %d" % clubs.size())
	for league_id in FootballDatabase.LEAGUES.keys():
		var league_clubs: Array = FootballDatabase.clubs_for_league(str(league_id))
		var expected: int = int(FootballDatabase.LEAGUES[league_id].teams)
		assert(league_clubs.size() == expected, "League club count mismatch for "+str(league_id))
		var ids: Array = []
		for club in league_clubs:
			ids.append(str(club.id))
		var fixtures: Array = CompetitionManager.build_round_robin(ids)
		var expected_rounds: int = (expected-1)*2
		assert(fixtures.size() == expected*(expected-1), "Incorrect fixture count for "+str(league_id))
		var weeks: Dictionary = {}
		for fixture in fixtures:
			var week_key: String = str(fixture.week)
			weeks[week_key] = int(weeks.get(week_key,0))+1
		assert(weeks.size() == expected_rounds, "Incorrect round count for "+str(league_id))
	print("[QA] Database and schedules passed.")
	var state := GameState.new()
	state.start_career("QA Manager","inter")
	assert(state.squad.size() == 22, "Career squad should contain 22 players")
	assert(state.standings.size() == 20, "Serie A should contain 20 clubs")
	assert(state.fixtures.size() == 380, "Serie A should contain 380 fixtures")
	print("[QA] Career initialization passed.")
	assert(state.begin_match(), "Could not start the first user match")
	for minute in range(90):
		state.advance_match_minute()
	assert(bool(state.current_match.finished), "Live match did not finish after 90 minutes")
	assert(not state.last_result.is_empty(), "Full-time result was not recorded")
	var player: Dictionary = state.squad[0]
	assert(int(player.overall) > 0, "Generated player is missing an overall rating")
	assert(player.has("attributes"), "Generated player is missing detailed attributes")
	print("[QA] 90-minute match passed.")
	print("FOOTBALL DYNASTY QA PASSED — 96 clubs, 5 leagues, schedules, career, and 90-minute match.")
	quit(0)
