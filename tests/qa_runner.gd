extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool,message: String) -> bool:
	if not condition:
		push_error("[QA FAILED] "+message)
		quit(1)
		return false
	return true

func _run() -> void:
	print("[QA] Checking club database...")
	var clubs: Array = FootballDatabase.all_clubs()
	if not _check(clubs.size() >= 96,"Expected at least 96 club identities, found %d" % clubs.size()):
		return
	for league_id in FootballDatabase.LEAGUES.keys():
		var league_clubs: Array = FootballDatabase.clubs_for_league(str(league_id))
		var expected: int = int(FootballDatabase.LEAGUES[league_id].teams)
		if not _check(league_clubs.size() == expected,"League club count mismatch for "+str(league_id)+": "+str(league_clubs.size())):
			return
		var ids: Array = []
		for club in league_clubs:
			ids.append(str(club.id))
		var fixtures: Array = CompetitionManager.build_round_robin(ids)
		if not _check(fixtures.size() == expected*(expected-1),"Incorrect fixture count for "+str(league_id)):
			return
		var weeks: Dictionary = {}
		for fixture in fixtures:
			var week_key: String = str(fixture.week)
			weeks[week_key] = int(weeks.get(week_key,0))+1
		if not _check(weeks.size() == (expected-1)*2,"Incorrect round count for "+str(league_id)):
			return
	print("[QA] Club database and league schedules passed.")
	var state := GameState.new()
	state.start_career("QA Manager","inter")
	if not _check(state.squad.size() == 22,"Career squad should contain 22 players"):
		return
	if not _check(state.standings.size() == 20,"Serie A should contain 20 clubs"):
		return
	if not _check(state.fixtures.size() == 380,"Serie A should contain 380 fixtures"):
		return
	if not _check(state.squads_by_club.size() >= 96,"World squad database was not built"):
		return
	if not _check(state.starting_xi_ids.size() == 11,"Starting XI should contain exactly 11 players"):
		return
	if not _check(state.academy_candidates.size() == 6,"Youth academy should generate six prospects"):
		return
	var first_player: Dictionary = state.squad[0]
	var renewal: Dictionary = state.renew_contract(str(first_player.id),int(float(first_player.wage)*1.1),3)
	if not _check(str(renewal.get("status","")) == "Rinnovo accettato","Contract renewal failed: "+str(renewal)):
		return
	var youth_id: String = str(state.academy_candidates[0].id)
	var promotion: Dictionary = state.sign_youth(youth_id)
	if not _check(str(promotion.get("status","")) == "Giovane promosso","Youth promotion failed: "+str(promotion)):
		return
	if not _check(state.squad.size() == 23,"Promoted youth was not added to the first-team squad"):
		return
	print("[QA] Career, contracts, youth academy and starting XI passed.")
	if not _check(state.begin_match(),"Could not start the first user match"):
		return
	for minute in range(90):
		state.advance_match_minute()
	if not _check(bool(state.current_match.get("finished",false)),"Live match did not finish after 90 minutes"):
		return
	if not _check(not state.last_result.is_empty(),"Full-time result was not recorded"):
		return
	var goals: int = 0
	for player in state.squad:
		goals += int(player.get("goals",0))
	if not _check(goals <= int(state.last_result.home_goals)+int(state.last_result.away_goals),"Player goals exceed match goals"):
		return
	print("[QA] Live match, score, and player statistics passed.")
	state.current_match.clear()
	state.simulate_entire_week()
	if not _check(state.begin_match(),"Could not start the second league fixture"):
		return
	if not _check(state.finish_direct_match(2,1),"Direct 3D match result was not accepted"):
		return
	if not _check(int(state.last_result.home_goals)+int(state.last_result.away_goals) == 3,"Direct match score was not recorded"):
		return
	print("[QA] Direct match result registration passed.")
	var cup_ids: Array = ["inter","milan","juventus","napoli","roma","lazio","atalanta","bologna"]
	var cup := CupManager.create_cup("qa_cup","QA Cup",cup_ids,state.rng)
	var clubs_by_id: Dictionary = {}
	for club in state.world_clubs:
		clubs_by_id[str(club.id)] = club
	var cup_round: Dictionary = CupManager.simulate_next_round(cup,clubs_by_id,state.squads_by_club,state.rng)
	if not _check(cup_round.has("matches") and cup_round.matches.size() == 4,"Knockout cup round did not generate four matches"):
		return
	if not _check(cup.teams.size() == 4,"Knockout cup did not advance four teams"):
		return
	print("[QA] Knockout cup engine passed.")
	var old_season: String = state.season
	state._start_new_season()
	if not _check(state.season != old_season and state.week == 1,"Season rollover did not reset the league"):
		return
	if not _check(state.cups.size() == 4,"Cup competitions were not refreshed for the new season"):
		return
	print("[QA] Season rollover and cup refresh passed.")
	print("[QA] Interactive tactics board...")
	var pitch := FootballPitch.new()
	pitch.size = Vector2(700,390)
	root.add_child(pitch)
	var tactical_lineup: Array = state._starting_players()
	var club_colour := Color.from_string(str(state.club.get("primary","#20A56B")),Color("#20A56B"))
	for formation_name in ["4-3-3","4-2-3-1","3-5-2","3-4-3","4-4-2","4-1-4-1"]:
		pitch.set_lineup(tactical_lineup,formation_name,str(state.club.get("short","CLUB")),club_colour)
		if not _check(pitch._formation_points().size() == 11,"Tactical formation did not create exactly 11 positions: "+formation_name):
			pitch.queue_free()
			return
	pitch.set_lineup(tactical_lineup,"4-3-3",str(state.club.get("short","CLUB")),club_colour)
	await process_frame
	var formation_points: Array[Vector2] = pitch._formation_points()
	var first_marker := Vector2(8.0+(pitch.size.x-16.0)*formation_points[0].x,8.0+(pitch.size.y-16.0)*formation_points[0].y)
	var second_marker := Vector2(8.0+(pitch.size.x-16.0)*formation_points[1].x,8.0+(pitch.size.y-16.0)*formation_points[1].y)
	var first_id: String = str(tactical_lineup[0].get("id",""))
	var second_id: String = str(tactical_lineup[1].get("id",""))
	var swapped_ids: Array = []
	pitch.lineup_swapped.connect(func(ids: Array): swapped_ids = ids.duplicate())
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = first_marker
	pitch._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = second_marker
	pitch._gui_input(release)
	if not _check(swapped_ids.size() == 11,"Dragging players on the pitch did not emit an updated starting XI"):
		pitch.queue_free()
		return
	if not _check(str(swapped_ids[0]) == second_id and str(swapped_ids[1]) == first_id,"Drag-and-swap did not exchange the selected players"):
		pitch.queue_free()
		return
	pitch.queue_free()
	print("[QA] Formation layouts and drag-and-swap passed.")
	print("FOOTBALL DYNASTY QA PASSED — clubs, 5 leagues, career, contracts, youth, lineups, match engine, direct match, cups, season rollover and interactive tactics board.")
	quit(0)
