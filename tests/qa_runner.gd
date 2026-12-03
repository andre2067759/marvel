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
	if not _check(clubs.size() >= 198,"Expected at least 198 club identities across ten divisions, found %d" % clubs.size()):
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
	if not _check(state.paired_league_id == "ITA2" and state.paired_standings.size() == 20,"Serie B should be linked to the Serie A career"):
		return
	if not _check(state.paired_fixtures.size() == 380,"Parallel Serie B calendar should contain 380 fixtures"):
		return
	if not _check(state.squads_by_club.size() >= 198,"World squad database was not built for all ten divisions"):
		return
	if not _check(not state.transfer_targets.is_empty(),"Transfer market did not generate scouting targets"):
		return
	var watched_target_id: String = str(state.transfer_targets[0].get("id",""))
	var watch_result: Dictionary = state.toggle_scouting_watch(watched_target_id)
	if not _check(str(watch_result.get("status","")) == "Osservato" and state.is_scouting_player(watched_target_id),"Could not add a market target to the scouting watchlist"):
		return
	var scouting_snapshot: Dictionary = state.save_dict()
	var scouting_restore := GameState.new()
	if not _check(scouting_restore.load_dict(scouting_snapshot) and scouting_restore.is_scouting_player(watched_target_id),"Scouting watchlist was not preserved in a career save"):
		return
	var unwatch_result: Dictionary = state.toggle_scouting_watch(watched_target_id)
	if not _check(str(unwatch_result.get("status","")) == "Rimosso" and not state.is_scouting_player(watched_target_id),"Could not remove a player from the scouting watchlist"):
		return
	state.toggle_scouting_watch(watched_target_id)
	print("[QA] Scouting watchlist, toggling and save/load persistence passed.")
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
	var trainee: Dictionary = {}
	for candidate in state.squad:
		if str(candidate.get("position","")) != "POR":
			trainee = candidate
			break
	if not _check(not trainee.is_empty(),"No outfield player was available for individual development QA"):
		return
	var trainee_id: String = str(trainee.get("id",""))
	var trainee_fitness_before: int = int(trainee.get("fitness",80))
	var trainee_sharpness_before: int = int(trainee.get("sharpness",70))
	var trainee_morale_before: int = int(trainee.get("morale",65))
	state.change_training_focus("Tecnica")
	if not _check(int(trainee.get("fitness",80)) == trainee_fitness_before and int(trainee.get("sharpness",70)) == trainee_sharpness_before and int(trainee.get("morale",65)) == trainee_morale_before,"Selecting a weekly training plan granted an immediate stat boost"):
		return
	var trainee_attributes: Dictionary = trainee.get("attributes",{})
	var pace_before: int = int(trainee_attributes.get("pace",60))
	trainee_attributes["pace"] = mini(90,pace_before)
	pace_before = int(trainee_attributes["pace"])
	trainee["attributes"] = trainee_attributes
	trainee["age"] = 20
	trainee["potential"] = maxi(int(trainee.get("potential",0)),int(trainee.get("overall",60))+12)
	trainee["injury_weeks"] = 0
	trainee["suspension_weeks"] = 0
	trainee["development_progress"] = 99.0
	var individual_plan: Dictionary = state.set_player_development_focus(trainee_id,"Velocità")
	if not _check(str(individual_plan.get("status","")) == "Piano aggiornato","Could not assign an individual player development plan"):
		return
	var invalid_keeper_plan: Dictionary = state.set_player_development_focus(trainee_id,"Portiere")
	if not _check(str(invalid_keeper_plan.get("status","")) == "Ruolo incompatibile","A non-goalkeeper accepted specialist goalkeeper training"):
		return
	state.train_week()
	if not _check(int(trainee.get("attributes",{}).get("pace",0)) == pace_before+1,"Weekly individual training did not improve the assigned attribute"):
		return
	if not _check(str(trainee.get("development_focus","")) == "Velocità","Individual development plan was not stored on the player"):
		return
	var training_snapshot: Dictionary = state.save_dict()
	var training_restore := GameState.new()
	if not _check(training_restore.load_dict(training_snapshot),"Career save/load failed immediately after player training"):
		return
	var restored_training_player: Dictionary = {}
	for restored_player in training_restore.squad:
		if str(restored_player.get("id","")) == trainee_id:
			restored_training_player = restored_player
			break
	if not _check(str(restored_training_player.get("development_focus","")) == "Velocità" and float(restored_training_player.get("development_progress",0.0)) < 100.0,"Saving immediately after training lost the player's individual plan or progress"):
		return
	print("[QA] Weekly and individual player development plans passed.")
	print("[QA] Career, contracts, youth academy and starting XI passed.")
	print("[QA] Procedural player portraits and squad filters...")
	var portrait := PlayerPortrait.new()
	portrait.setup(state.squad[0],state.club,Vector2(92,162))
	portrait.position = Vector2(8,8)
	root.add_child(portrait)
	var crest := ClubCrest.new()
	crest.setup(state.club,82)
	crest.position = Vector2(112,8)
	root.add_child(crest)
	await process_frame
	if not _check(is_instance_valid(portrait) and portrait.custom_minimum_size == Vector2(92,162),"Procedural player portrait did not initialise"):
		return
	if not _check(is_instance_valid(crest) and crest.custom_minimum_size == Vector2(82,82),"Procedural club crest did not initialise"):
		return
	var main_script: Script = load("res://scripts/main.gd")
	if not _check(main_script != null and main_script.can_instantiate(),"Main user interface script could not be instantiated"):
		return
	var test_ui: Variant = main_script.new()
	test_ui.game = state
	var test_grid := GridContainer.new()
	var count_label := Label.new()
	var expected_goalkeepers: int = 0
	for player in state.squad:
		if FootballDatabase.position_group(str(player.get("position",""))) == "Portieri":
			expected_goalkeepers += 1
	test_ui._refresh_squad_grid(test_grid,count_label,"Portieri","","Valutazione")
	if not _check(test_grid.get_child_count() == expected_goalkeepers,"Goalkeeper roster filter count mismatch"):
		return
	var market_ui: Variant = main_script.new()
	market_ui.game = state
	market_ui.content_box = VBoxContainer.new()
	market_ui.add_child(market_ui.content_box)
	root.add_child(market_ui)
	market_ui._show_market()
	if not _check(market_ui.content_box.get_child_count() >= 5 and market_ui.content_box.get_child(4).get_child_count() > 0,"Market search and scouting screen did not create its filtered player cards"):
		return
	market_ui.queue_free()
	for card in test_grid.get_children():
		var card_player_id: String = str(card.get_meta("player_id",""))
		var matched_player: Dictionary = {}
		for player in state.squad:
			if str(player.get("id","")) == card_player_id:
				matched_player = player
				break
		if not _check(not matched_player.is_empty() and FootballDatabase.position_group(str(matched_player.get("position",""))) == "Portieri","Goalkeeper filter returned a player from another position"):
			return
	var search_grid := GridContainer.new()
	var search_count := Label.new()
	var known_name: String = str(state.squad[0].get("name",""))
	var expected_search_results: int = 0
	for player in state.squad:
		if str(player.get("name","")).to_lower().contains(known_name.to_lower()):
			expected_search_results += 1
	test_ui._refresh_squad_grid(search_grid,search_count,"Tutti",known_name,"Potenziale")
	if not _check(search_grid.get_child_count() == expected_search_results,"Player name search returned an unexpected number of cards"):
		return
	for card in search_grid.get_children():
		if not _check(str(card.get_meta("player_id","")) != "","Search result card is missing its player identity"):
			return
	search_grid.queue_free()
	test_grid.queue_free()
	test_ui.queue_free()
	portrait.queue_free()
	crest.queue_free()
	print("[QA] Player portraits, club crests, role filters and name search passed.")
	var bench_candidate: Dictionary = {}
	for player in state.squad:
		if state.is_starter(str(player.get("id",""))):
			continue
		var candidate_group: String = FootballDatabase.position_group(str(player.get("position","")))
		var group_has_starter: bool = false
		for starter in state._starting_players():
			if FootballDatabase.position_group(str(starter.get("position",""))) == candidate_group:
				group_has_starter = true
				break
		if group_has_starter:
			bench_candidate = player
			break
	if not _check(not bench_candidate.is_empty(),"No same-position reserve was available to test tactical substitutions"):
		return
	var bench_result: String = state.set_starting_xi(str(bench_candidate.get("id","")))
	if not _check(bench_result.contains("titolare al posto di") and state.starting_xi_ids.size() == 11,"Bench substitution did not replace a same-position starter"):
		return
	print("[QA] Bench-to-starting-XI substitution passed.")
	if not _check(state.begin_match(),"Could not start the first user match"):
		return
	var user_side: String = "home" if bool(state.current_match.get("user_is_home",true)) else "away"
	var active_before: Array = state.current_match.get(user_side+"_squad",[])
	var bench_before: Array = state.current_match.get(user_side+"_bench",[])
	if not _check(active_before.size() == 11 and bench_before.size() >= 5,"A full matchday XI and five eligible substitutes should be available"):
		return
	for substitution_index in range(5):
		var active_now: Array = state.current_match.get(user_side+"_squad",[])
		var bench_now: Array = state.current_match.get(user_side+"_bench",[])
		var outgoing_player: Dictionary = active_now[substitution_index]
		var incoming_player: Dictionary = bench_now[0]
		var change: Dictionary = state.make_match_substitution(str(outgoing_player.get("id","")),str(incoming_player.get("id","")))
		if not _check(str(change.get("status","")) == "Cambio effettuato","In-match substitution failed: "+str(change)):
			return
	var active_after: Array = state.current_match.get(user_side+"_squad",[])
	if not _check(active_after.size() == 11 and int(state.current_match.get("substitutions_used",0)) == 5,"Substitutions must preserve eleven players and enforce the five-change limit"):
		return
	if not _check(state.current_match.get("substitution_windows_used",[]).size() == 1,"Multiple changes at the same stoppage must use only one window"):
		return
	var rejected_change: Dictionary = state.make_match_substitution(str(active_after[0].get("id","")),str(state.current_match.get(user_side+"_bench",[])[0].get("id","")))
	if not _check(str(rejected_change.get("status","")) == "Cambi esauriti","The match engine accepted a sixth substitution"):
		return
	var tactical_update: Dictionary = state.apply_match_tactics("4-2-3-1","Offensiva","Pressing alto")
	if not _check(str(tactical_update.get("status","")) == "Tattiche aggiornate" and str(state.current_match.get(user_side+"_tactics",{}).get("formation","")) == "4-2-3-1","Live tactical instructions were not applied to the active match"):
		return
	var mid_match_snapshot: Dictionary = state.save_dict()
	var resumed_match_state := GameState.new()
	if not _check(resumed_match_state.load_dict(mid_match_snapshot) and not resumed_match_state.current_match.is_empty(),"Saving and loading during a live match did not preserve the match state"):
		return
	for minute in range(90):
		state.advance_match_minute()
	if not _check(bool(state.current_match.get("finished",false)),"Live match did not finish after 90 minutes"):
		return
	if not _check(not state.last_result.is_empty(),"Full-time result was not recorded"):
		return
	var live_match: Dictionary = state.current_match
	for key in ["home_shots","away_shots","home_shots_on_target","away_shots_on_target","home_saves","away_saves","home_corners","away_corners","home_fouls","away_fouls","home_yellows","away_yellows","home_reds","away_reds"]:
		if not _check(live_match.has(key) and int(live_match.get(key,0)) >= 0,"Live match statistics field is missing or negative: "+key):
			return
	if not _check(int(live_match.home_shots_on_target) <= int(live_match.home_shots) and int(live_match.away_shots_on_target) <= int(live_match.away_shots),"Shots on target cannot exceed total shots"):
		return
	if not _check(int(live_match.home_saves) == int(live_match.away_shots_on_target)-int(live_match.away_goals) and int(live_match.away_saves) == int(live_match.home_shots_on_target)-int(live_match.home_goals),"Goalkeeper saves do not reconcile with shots on target and goals"):
		return
	var goals: int = 0
	for player in state.squad:
		goals += int(player.get("goals",0))
	if not _check(goals <= int(state.last_result.home_goals)+int(state.last_result.away_goals),"Player goals exceed match goals"):
		return
	var players_with_appearances: int = 0
	for player in state.squad:
		if int(player.get("appearances",0)) > 0:
			players_with_appearances += 1
			if not _check(float(player.get("last_rating",0.0)) >= 3.0 and float(player.get("last_rating",0.0)) <= 10.0,"Player match rating is outside the 3.0–10.0 range"):
				return
			if not _check(float(player.get("average_rating",0.0)) > 0.0,"Season average rating was not stored"):
				return
	if not _check(players_with_appearances >= 16,"Initial starters and substitutes were not all credited with appearances"):
		return
	if not _check(state.current_match.get(user_side+"_fatigue",{}).size() >= 11,"Progressive match fatigue was not recorded"):
		return
	var first_probe: Dictionary = state.squad[0]
	var second_probe: Dictionary = state.squad[1]
	var original_first_goals: int = int(first_probe.get("goals",0))
	var original_second_goals: int = int(second_probe.get("goals",0))
	var original_first_assists: int = int(first_probe.get("assists",0))
	var original_second_assists: int = int(second_probe.get("assists",0))
	var original_first_rating: float = float(first_probe.get("average_rating",0.0))
	var original_second_rating: float = float(second_probe.get("average_rating",0.0))
	var original_first_appearances: int = int(first_probe.get("appearances",0))
	var original_second_appearances: int = int(second_probe.get("appearances",0))
	first_probe["appearances"] = maxi(1,original_first_appearances)
	second_probe["appearances"] = maxi(1,original_second_appearances)
	first_probe["goals"] = 2
	second_probe["goals"] = 8
	first_probe["assists"] = 7
	second_probe["assists"] = 1
	first_probe["average_rating"] = 6.4
	second_probe["average_rating"] = 8.7
	var goal_leaders: Array = state.player_leaderboard("goals",10,1)
	var assist_leaders: Array = state.player_leaderboard("assists",10,1)
	var rating_leaders: Array = state.player_leaderboard("average_rating",10,1)
	if not _check(not goal_leaders.is_empty() and str(goal_leaders[0].get("id","")) == str(second_probe.get("id","")),"Top scorer leaderboard sorting failed"):
		return
	if not _check(not assist_leaders.is_empty() and str(assist_leaders[0].get("id","")) == str(first_probe.get("id","")),"Assist leaderboard sorting failed"):
		return
	if not _check(not rating_leaders.is_empty() and str(rating_leaders[0].get("id","")) == str(second_probe.get("id","")),"Average rating leaderboard sorting failed"):
		return
	if not _check(state.player_leaderboard("invalid_stat",10,0).is_empty(),"Unsupported leaderboard statistic should return no rows"):
		return
	first_probe["goals"] = original_first_goals
	second_probe["goals"] = original_second_goals
	first_probe["assists"] = original_first_assists
	second_probe["assists"] = original_second_assists
	first_probe["average_rating"] = original_first_rating
	second_probe["average_rating"] = original_second_rating
	first_probe["appearances"] = original_first_appearances
	second_probe["appearances"] = original_second_appearances
	var stats_script: Script = load("res://scripts/main.gd")
	var stats_ui: Variant = stats_script.new()
	stats_ui.game = state
	stats_ui.content_box = VBoxContainer.new()
	stats_ui.add_child(stats_ui.content_box)
	root.add_child(stats_ui)
	stats_ui._show_statistics()
	if not _check(stats_ui.content_box.get_child_count() >= 4,"Statistics and history screen did not create its panels"):
		return
	stats_ui.queue_free()
	print("[QA] Player leaderboards and statistics screen passed.")
	print("[QA] Live match, substitutions, tactical changes, fatigue, player ratings and save/resume passed.")
	state.current_match.clear()
	state.simulate_entire_week()
	var parallel_matches_played: int = 0
	for parallel_row in state.paired_standings:
		parallel_matches_played += int(parallel_row.get("played",0))
	if not _check(parallel_matches_played > 0,"The linked second division was not simulated in parallel"):
		return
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
	pitch.size = Vector2(700,390)
	var formation_points: Array[Vector2] = pitch._formation_points()
	var first_marker := Vector2(8.0+(pitch.size.x-16.0)*formation_points[0].x,8.0+(pitch.size.y-16.0)*formation_points[0].y)
	var second_marker := Vector2(8.0+(pitch.size.x-16.0)*formation_points[1].x,8.0+(pitch.size.y-16.0)*formation_points[1].y)
	var first_id: String = str(tactical_lineup[0].get("id",""))
	var second_id: String = str(tactical_lineup[1].get("id",""))
	var swap_result: Dictionary = {"ids":[]}
	pitch.lineup_swapped.connect(func(ids: Array): swap_result["ids"] = ids.duplicate())
	if not _check(pitch._hit_test_marker(first_marker) == 0 and pitch._hit_test_marker(second_marker) == 1,"Tactical board marker hit testing returned the wrong player positions"):
		pitch.queue_free()
		return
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
	var swapped_ids: Array = swap_result.get("ids",[])
	if not _check(pitch.lineup_players.size() == 11 and str(pitch.lineup_players[0].get("id","")) == second_id and str(pitch.lineup_players[1].get("id","")) == first_id,"Drag gesture did not exchange the two pitch players"):
		pitch.queue_free()
		return
	if not _check(swapped_ids.size() == 11,"Dragging players on the pitch did not emit an updated starting XI"):
		pitch.queue_free()
		return
	if not _check(str(swapped_ids[0]) == second_id and str(swapped_ids[1]) == first_id,"Drag-and-swap did not exchange the selected players"):
		pitch.queue_free()
		return
	pitch.queue_free()
	print("[QA] Formation layouts and drag-and-swap passed.")
	print("[QA] 3D formation placement...")
	var match_world_script: Script = load("res://scripts/match/match_world_3d.gd")
	if not _check(match_world_script != null and match_world_script.can_instantiate(),"3D match world script could not be instantiated"):
		return
	var match_world: Variant = match_world_script.new()
	for formation_name in ["4-3-3","4-2-3-1","3-5-2","3-4-3","4-4-2","4-1-4-1"]:
		var world_positions: Array[Vector3] = match_world._formation_positions(formation_name)
		if not _check(world_positions.size() == 11,"3D formation did not place exactly 11 players: "+formation_name):
			return
	for slot in range(11):
		var home_node := Node3D.new()
		var away_node := Node3D.new()
		match_world.add_child(home_node)
		match_world.add_child(away_node)
		match_world.players.append({"node":home_node,"base":Vector3.ZERO,"team":"home"})
		match_world.players.append({"node":away_node,"base":Vector3.ZERO,"team":"away"})
	match_world._apply_3d_formation("away","4-3-3")
	var away_positions: Array[Vector3] = match_world._formation_positions("4-3-3")
	for slot in range(11):
		var away_entry: Dictionary = match_world.players[slot*2+1]
		var expected_position: Vector3 = Vector3(-away_positions[slot].x,0,-away_positions[slot].z)
		if not _check(away_entry.get("base",Vector3.ZERO).is_equal_approx(expected_position),"3D CPU tactical formation did not mirror the away team"):
			match_world.free()
			return
	match_world.match_data = {
		"home":{"id":"qa_cpu","name":"CPU","rating":80},
		"away":{"id":"qa_user","name":"User","rating":70},
		"home_tactics":{"formation":"4-2-3-1","mentality":"Equilibrata","style":"Possesso"},
		"away_tactics":{"formation":"4-3-3","mentality":"Equilibrata","style":"Possesso"}
	}
	match_world.user_club_id = "qa_user"
	match_world.home_score = 0
	match_world.away_score = 1
	match_world.match_clock = 60.0
	match_world._adapt_3d_opponents()
	if not _check(str(match_world.match_data.home_tactics.get("formation","")) == "4-3-3" and str(match_world.match_data.home_tactics.get("mentality","")) == "Offensiva","Playable 3D CPU did not adapt its formation while trailing"):
		match_world.free()
		return
	match_world.free()
	print("[QA] 3D formation placement and live CPU tactical adaptation passed.")
	print("[QA] Automatic promotion and relegation in both career tiers...")
	_seed_promotion_tables(state.standings,state.paired_standings,str(state.club.get("id","")))
	var expected_promoted: Array = state._sorted_table_rows(state.paired_standings).slice(0,2)
	var expected_relegated: Array = state._sorted_table_rows(state.standings).slice(state.standings.size()-3,state.standings.size())
	state._apply_promotions_relegations()
	for row in expected_promoted:
		var promoted_club: Dictionary = state._world_club_by_id(str(row.get("club_id","")))
		if not _check(str(promoted_club.get("league_id","")) == "ITA","Second-tier club was not promoted to Serie A"):
			return
	for row in expected_relegated:
		var relegated_club: Dictionary = state._world_club_by_id(str(row.get("club_id","")))
		if not _check(str(relegated_club.get("league_id","")) == "ITA2","Bottom Serie A club was not relegated to Serie B"):
			return
	if not _check(state.league_id == "ITA","The top-flight manager changed division unexpectedly"):
		return
	if not _check(not state.last_playoff.is_empty() and state.last_playoff.get("matches",[]).size() == 3,"Promotion playoff report was not stored in the career"):
		return
	var stored_playoff_winner: String = str(state.last_playoff.get("winner",""))
	if not _check(str(state._world_club_by_id(stored_playoff_winner).get("league_id","")) == "ITA","Playoff winner was not promoted to the top division"):
		return
	var playoff_save: Dictionary = state.save_dict()
	var playoff_restore := GameState.new()
	if not _check(playoff_restore.load_dict(playoff_save) and str(playoff_restore.last_playoff.get("winner","")) == stored_playoff_winner,"Playoff bracket and winner were not preserved in the career save"):
		return
	var lower_league_clubs: Array = FootballDatabase.clubs_for_league("ITA2")
	if not _check(not lower_league_clubs.is_empty(),"No base Serie B clubs were available for the promotion scenario"):
		return
	var lower_club_id: String = str(lower_league_clubs[0].get("id",""))
	state.start_career("QA Lower Division Manager",lower_club_id)
	if not _check(state.league_id == "ITA2","The promotion scenario did not start in Serie B"):
		return
	_seed_promotion_tables(state.standings,state.paired_standings,str(state.club.get("id","")))
	var confidence_before_review: int = state.board_confidence
	var balance_before_review: int = state.club_balance
	state._evaluate_season_objective()
	if not _check(state.board_confidence > confidence_before_review,"Meeting the season objective did not improve board confidence"):
		return
	if not _check(state.club_balance > balance_before_review,"Meeting the season objective did not award the club a financial bonus"):
		return
	state._apply_promotions_relegations()
	if not _check(state.league_id == "ITA","A lower-division manager winning promotion did not move to Serie A"):
		return
	print("[QA] Promotion and relegation passed in both directions.")
	print("[QA] Club finance and facilities...")
	if not _check(state.weekly_income > 0 and state.weekly_expenses > 0,"Weekly financial projections were not calculated"):
		return
	if not _check(state.club_balance > 0,"Club started with no liquid cash"):
		return
	var initial_price: int = state.ticket_price
	var price_update: Dictionary = state.set_ticket_price(10)
	if not _check(str(price_update.get("status","")) == "Prezzo aggiornato" and state.ticket_price == 10,"Ticket pricing control did not update the club price"):
		return
	state.set_ticket_price(initial_price)
	var initial_facility_level: int = state.facility_level
	var initial_cash: int = state.club_balance
	var upgrade: Dictionary = state.upgrade_facilities()
	if not _check(str(upgrade.get("status","")) == "Upgrade completato","Facility upgrade failed: "+str(upgrade)):
		return
	if not _check(state.facility_level == initial_facility_level+1,"Facility level did not increase"):
		return
	if not _check(state.club_balance < initial_cash,"Facility upgrade did not deduct cash from the club"):
		return
	print("[QA] Saving and restoring a full career...")
	var career_snapshot: Dictionary = state.save_dict()
	if not _check(SaveManager.save_game(career_snapshot),"Could not write a local career save"):
		return
	var restored_state := GameState.new()
	var loaded_save: Dictionary = SaveManager.load_game()
	if not _check(not loaded_save.is_empty(),"Career save file could not be read"):
		return
	if not _check(restored_state.load_dict(loaded_save),"Career snapshot could not be restored"):
		return
	if not _check(str(restored_state.club.get("id","")) == str(state.club.get("id","")),"Save/load changed the active club"):
		return
	if not _check(restored_state.league_id == state.league_id,"Save/load changed the current division"):
		return
	if not _check(restored_state.paired_standings.size() == state.paired_standings.size(),"Save/load lost the paired division table"):
		return
	if not _check(restored_state.starting_xi_ids == state.starting_xi_ids,"Save/load changed the starting XI"):
		return
	if not _check(restored_state.fixtures.size() == state.fixtures.size(),"Save/load lost the league calendar"):
		return
	if not _check(restored_state.club_balance == state.club_balance,"Save/load lost club cash"):
		return
	if not _check(restored_state.facility_level == state.facility_level,"Save/load lost facility upgrades"):
		return
	if not _check(restored_state.weekly_income == state.weekly_income and restored_state.weekly_expenses == state.weekly_expenses,"Save/load lost financial projections"):
		return
	print("[QA] Full career save/load and financial persistence passed.")
	print("[QA] Adaptive opponent tactical AI...")
	var ai_rng := RandomNumberGenerator.new()
	ai_rng.seed = 12345
	var ai_squad: Array = state._best_eleven(state.squads_by_club.get("milan",[]))
	var ai_plan: Dictionary = OpponentAI.prepare(state.club_for_id("milan"),ai_squad,{"style":"Possesso","mentality":"Offensiva"},false,2,ai_rng)
	if not _check(["4-2-3-1","4-3-3","4-4-2","3-5-2","4-1-4-1","3-4-3"].has(str(ai_plan.get("formation",""))),"Opponent AI returned an invalid formation"): return
	if not _check(str(ai_plan.get("style","")) == "Contropiede" and str(ai_plan.get("mentality","")) == "Difensiva","Opponent AI did not adapt to manager tactics"): return
	print("[QA] Dressing room morale, chemistry and team talks...")
	var room: Dictionary = DressingRoom.create_state(state.squad)
	room = DressingRoom.weekly_update(state.squad,state.starting_xi_ids,{"user_goals":2,"opponent_goals":0,"week":1},"Tattica",room,ai_rng)
	if not _check(int(room.get("chemistry",0)) > 58 and int(room.get("mood",0)) > 0,"Dressing room did not react to a win"): return
	var talk: Dictionary = DressingRoom.team_talk(state.squad,"Motivazionale",room)
	if not _check(str(talk.get("status","")) == "Discorso tenuto","Team talk did not apply"): return
	print("[QA] Two-stage transfer negotiation...")
	var negotiation_player: Dictionary = state.transfer_targets[0].duplicate(true)
	var session: Dictionary = TransferNegotiations.open_session(negotiation_player,int(negotiation_player.get("asking_price",1000000)),int(negotiation_player.get("wage",1000))*2,"Importante",4,250000,5000)
	if not _check(int(session.get("contract_years",0)) == 4 and int(session.get("signing_bonus",0)) == 250000 and int(session.get("appearance_bonus",0)) == 5000,"Transfer session did not store contract terms and bonuses"): return
	var club_reply: Dictionary = TransferNegotiations.club_response(session,negotiation_player,ai_rng)
	if not _check(str(club_reply.get("status","")) == "Accordo tra club","Transfer negotiation club stage failed"): return
	session = club_reply.get("session",session)
	var player_reply: Dictionary = TransferNegotiations.player_response(session,negotiation_player,ai_rng)
	if not _check(["Accettata","Richiesta del giocatore"].has(str(player_reply.get("status",""))),"Transfer negotiation player stage failed"): return
	print("[QA] Promotion playoff bracket...")
	var playoff_table: Array = []
	var playoff_clubs: Dictionary = {}
	for i in range(8):
		var playoff_id: String = "playoff_"+str(i)
		playoff_table.append({"club_id":playoff_id,"points":100-i,"played":38})
		playoff_clubs[playoff_id] = {"id":playoff_id,"name":"Playoff "+str(i),"rating":65+i}
	var playoff: Dictionary = PlayoffManager.run_promotion_playoff(playoff_table,playoff_clubs,ai_rng)
	if not _check(not str(playoff.get("winner","")).is_empty() and playoff.get("matches",[]).size() == 3,"Promotion playoff bracket did not resolve a winner"): return
	if not _check(playoff.get("participants",[]).size() == 4,"Promotion playoff did not include positions 3 to 6"): return
	print("[QA] New opponent AI, dressing room, transfer negotiation and playoff systems passed.")
	print("[QA] Adaptive in-match opponent decision and manager immunity...")
	var tactical_probe: Dictionary = MatchEngine.start_match({"id":"qa_user","name":"User","rating":70},{"id":"qa_cpu","name":"CPU","rating":72},state._starting_players(),state._best_eleven(state.squads_by_club.get("milan",[])),{"formation":"4-3-3","mentality":"Equilibrata","style":"Possesso"},{"formation":"4-2-3-1","mentality":"Equilibrata","style":"Possesso"},98765)
	tactical_probe["user_club_id"] = "qa_user"
	tactical_probe["home_goals"] = 1
	var user_tactics_before: Dictionary = tactical_probe.home_tactics.duplicate(true)
	var ai_change: Dictionary = MatchEngine._adapt_cpu_tactics(tactical_probe,"away",60)
	if not _check(str(ai_change.get("type","")) == "ai_tactical_adaptation","CPU opponent did not adapt its tactics when trailing"): return
	if not _check(str(tactical_probe.away_tactics.get("mentality","")) == "Offensiva" and str(tactical_probe.away_tactics.get("style","")) == "Pressing alto","Trailing CPU did not switch to attacking tactics"): return
	if not _check(tactical_probe.home_tactics == user_tactics_before,"Opponent AI modified the human manager tactical instructions"): return
	if not _check(MatchEngine._tactic_bonus({"chemistry":90,"cohesion":90}) > MatchEngine._tactic_bonus({"chemistry":50,"cohesion":50}),"Dressing-room chemistry does not affect match strength"): return
	print("[QA] Captain appointment and squad role promises...")
	var captain_candidate: Dictionary = state.squad[0]
	var captain_change: Dictionary = state.appoint_captain(str(captain_candidate.get("id","")))
	if not _check(str(captain_change.get("status","")) == "Capitano nominato" and str(state.dressing_room.get("captain_id","")) == str(captain_candidate.get("id","")),"Captain appointment did not update squad leadership"): return
	var role_change: Dictionary = state.set_player_squad_role(str(captain_candidate.get("id","")),"Fondamentale")
	if not _check(str(role_change.get("status","")) == "Ruolo aggiornato" and str(captain_candidate.get("role","")) == "Fondamentale","Squad role promise did not update player role"): return
	var leadership_snapshot: Dictionary = state.save_dict()
	var leadership_restore := GameState.new()
	if not _check(leadership_restore.load_dict(leadership_snapshot) and str(leadership_restore.dressing_room.get("captain_id","")) == str(captain_candidate.get("id","")),"Captain appointment was not saved"): return
	if not _check(str(leadership_restore.squad[0].get("role","")) == "Fondamentale","Squad role promise was not saved"): return
	print("[QA] Adaptive match AI, captaincy, role promises and chemistry passed.")
	print("[QA] Personality-driven locker room and playing-time dissatisfaction...")
	var personality_squad: Array = [{"id":"qa_ambitious","name":"Ambizioso QA","personality":"Ambizioso","morale":50,"overall":70},{"id":"qa_impulsive","name":"Impulsivo QA","personality":"Impulsivo","morale":50,"overall":70}]
	var personality_room: Dictionary = {"mood":55,"chemistry":50,"cohesion":50,"captain_id":"qa_ambitious"}
	var personality_talk: Dictionary = DressingRoom.team_talk(personality_squad,"Motivazionale",personality_room)
	if not _check(str(personality_talk.get("status","")) == "Discorso tenuto","Personality-aware team talk failed"): return
	if not _check(int(personality_squad[0].get("morale",0)) > int(personality_squad[1].get("morale",0)),"Ambitious player did not react differently to a motivational talk"): return
	var unhappy_squad: Array = [{"id":"qa_unhappy","name":"Scontento QA","personality":"Professionista","role":"Fondamentale","morale":80,"appearances":40,"consecutive_bench_matches":1}]
	var unhappy_room: Dictionary = DressingRoom.create_state(unhappy_squad)
	DressingRoom.weekly_update(unhappy_squad,[],{},"Equilibrato",unhappy_room,ai_rng)
	if not _check(int(unhappy_squad[0].get("consecutive_bench_matches",0)) == 2 and int(unhappy_squad[0].get("morale",100)) < 80,"Important player dissatisfaction did not track repeated benching"): return
	print("[QA] Locker room personalities and playing-time satisfaction passed.")
	print("FOOTBALL DYNASTY QA PASSED — 10 divisions, 198 clubs, career, parallel leagues, contracts, youth, lineups, match engine, direct match, cups, season rollover, promotion/relegation, board objectives, interactive tactics board, 3D formations, bench substitutions, player portraits, club crests, squad filters, club finances, facilities and career save/load.")
	quit(0)

func _seed_promotion_tables(top_table: Array,lower_table: Array,user_club_id: String) -> void:
	for i in range(top_table.size()):
		var row: Dictionary = top_table[i]
		row["played"] = 38
		row["points"] = 100-i
		row["gd"] = 100-i
		row["gf"] = 100-i
		if str(row.get("club_id","")) == user_club_id:
			row["points"] = 10000
			row["gd"] = 10000
			row["gf"] = 10000
	for i in range(lower_table.size()):
		var row: Dictionary = lower_table[i]
		row["played"] = 38
		row["points"] = 100-i
		row["gd"] = 100-i
		row["gf"] = 100-i
