extends RefCounted
class_name GameState

const LEAGUE_PAIRS := {"ITA":"ITA2","ITA2":"ITA","ENG":"ENG2","ENG2":"ENG","ESP":"ESP2","ESP2":"ESP","GER":"GER2","GER2":"GER","FRA":"FRA2","FRA2":"FRA"}
const TOP_LEAGUES := ["ITA","ENG","ESP","GER","FRA"]

var manager_name: String = "Allenatore"
var season: String = "2026/27"
var week: int = 1
var club: Dictionary = {}
var league_id: String = "ITA"
var squad: Array = []
var starting_xi_ids: Array = []
var squads_by_club: Dictionary = {}
var clubs: Array = []
var paired_league_id: String = ""
var paired_clubs: Array = []
var paired_fixtures: Array = []
var paired_standings: Array = []
var world_clubs: Array = []
var cups: Dictionary = {}
var fixtures: Array = []
var standings: Array = []
var transfer_targets: Array = []
var academy_candidates: Array = []
var inbox: Array = []
var budget: int = 0
var wage_budget: int = 0
var wage_bill: int = 0
var club_balance: int = 0
var weekly_income: int = 0
var weekly_expenses: int = 0
var board_confidence: int = 78
var facility_level: int = 2
var stadium_capacity: int = 25000
var ticket_price: int = 28
var season_objective: String = "Salvezza"
var training_focus: String = "Equilibrato"
var formation: String = "4-3-3"
var mentality: String = "Equilibrata"
var play_style: String = "Possesso"
var current_match: Dictionary = {}
var last_result: Dictionary = {}
var history: Array = []
var rng := RandomNumberGenerator.new()

func start_career(new_manager_name: String, selected_club_id: String) -> void:
	rng.randomize()
	manager_name = new_manager_name.strip_edges() if not new_manager_name.strip_edges().is_empty() else "Allenatore"
	world_clubs = FootballDatabase.all_clubs().duplicate(true)
	club = _world_club_by_id(selected_club_id)
	if club.is_empty():
		club = _world_club_by_id("inter")
	if club.is_empty() and not world_clubs.is_empty():
		club = world_clubs[0]
	if club.is_empty():
		push_error("Football database contains no clubs.")
		return
	league_id = str(club.get("league_id","ITA"))
	clubs = _clubs_for_league(league_id)
	paired_league_id = str(LEAGUE_PAIRS.get(league_id,""))
	paired_clubs = _clubs_for_league(paired_league_id)
	season = "2026/27"
	week = 1
	squads_by_club.clear()
	var generated_data: Dictionary = FootballDatabase.load_generated_database()
	var external_rosters: Dictionary = generated_data.get("rosters",{})
	for team in world_clubs:
		var team_id: String = str(team.id)
		var external_players: Array = external_rosters.get(team_id,[])
		squads_by_club[team_id] = FootballDatabase.create_squad(team,rng,external_players)
	squad = squads_by_club[str(club.id)]
	_generate_academy_candidates()
	_build_cups()
	starting_xi_ids = _pick_initial_lineup_ids(squad)
	budget = int(club.get("budget",25000000))
	wage_budget = maxi(90000,int(budget/5))
	wage_bill = 0
	for player in squad:
		wage_bill += int(player.wage)
	club_balance = maxi(8000000,budget*4)
	board_confidence = 78
	facility_level = 2
	stadium_capacity = int(club.get("capacity",25000))
	if stadium_capacity < 1000:
		stadium_capacity = 25000
	ticket_price = clampi(18+int(club.get("rating",65))/4,18,55)
	season_objective = _objective_for_club(club)
	_refresh_financial_projection()
	fixtures = CompetitionManager.build_round_robin(_club_ids())
	standings = CompetitionManager.empty_table(clubs)
	var paired_ids: Array = []
	for team in paired_clubs:
		paired_ids.append(str(team.id))
	paired_fixtures = CompetitionManager.build_round_robin(paired_ids)
	paired_standings = CompetitionManager.empty_table(paired_clubs)
	transfer_targets = TransferMarket.generate_targets(squads_by_club,str(club.id),rng,72)
	inbox = [
		{"title":"Benvenuto al club","body":"La dirigenza ti affida la guida tecnica. Costruisci una squadra vincente.","date":"01/07/2026","read":false},
		{"title":"Obiettivi stagionali","body":"Raggiungi gli obiettivi concordati e gestisci il budget con attenzione.","date":"01/07/2026","read":false}
	]
	history.clear()
	last_result.clear()
	current_match.clear()

func _world_club_by_id(target_id: String) -> Dictionary:
	for team in world_clubs:
		if str(team.get("id","")) == target_id:
			return team
	return {}

func _clubs_for_league(target_league_id: String) -> Array:
	var result: Array = []
	if target_league_id.is_empty():
		return result
	for team in world_clubs:
		if str(team.get("league_id","")) == target_league_id:
			result.append(team)
	return result

func _season_round_limit() -> int:
	var active_rounds: int = maxi(0,(clubs.size()-1)*2)
	var paired_rounds: int = maxi(0,(paired_clubs.size()-1)*2)
	return maxi(active_rounds,paired_rounds)

func _sorted_table_rows(source: Array) -> Array:
	var result: Array = source.duplicate(true)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.get("points",0)) != int(b.get("points",0)):
			return int(a.get("points",0)) > int(b.get("points",0))
		if int(a.get("gd",0)) != int(b.get("gd",0)):
			return int(a.get("gd",0)) > int(b.get("gd",0))
		if int(a.get("gf",0)) != int(b.get("gf",0)):
			return int(a.get("gf",0)) > int(b.get("gf",0))
		return str(a.get("club_id","")) < str(b.get("club_id",""))
	)
	return result

func _set_world_club_league(target_id: String,target_league_id: String) -> void:
	for i in range(world_clubs.size()):
		var team: Dictionary = world_clubs[i]
		if str(team.get("id","")) == target_id:
			team["league_id"] = target_league_id
			world_clubs[i] = team
			return

func _apply_promotions_relegations() -> void:
	if paired_league_id.is_empty():
		return
	var top_league_id: String = league_id if TOP_LEAGUES.has(league_id) else str(LEAGUE_PAIRS.get(league_id,""))
	var lower_league_id: String = str(LEAGUE_PAIRS.get(top_league_id,""))
	if top_league_id.is_empty() or lower_league_id.is_empty():
		return
	var top_table: Array = standings if league_id == top_league_id else paired_standings
	var lower_table: Array = standings if league_id == lower_league_id else paired_standings
	var sorted_top: Array = _sorted_table_rows(top_table)
	var sorted_lower: Array = _sorted_table_rows(lower_table)
	if sorted_top.size() < 4 or sorted_lower.size() < 2:
		return
	if int(sorted_top[0].get("played",0)) == 0 or int(sorted_lower[0].get("played",0)) == 0:
		return
	var relegated_rows: Array = sorted_top.slice(sorted_top.size()-2,sorted_top.size())
	var promoted_rows: Array = sorted_lower.slice(0,2)
	var promoted_names: Array[String] = []
	var relegated_names: Array[String] = []
	for row in promoted_rows:
		var team_id: String = str(row.get("club_id",""))
		var team_name: String = str(_world_club_by_id(team_id).get("name",team_id))
		_set_world_club_league(team_id,top_league_id)
		promoted_names.append(team_name)
	for row in relegated_rows:
		var team_id: String = str(row.get("club_id",""))
		var team_name: String = str(_world_club_by_id(team_id).get("name",team_id))
		_set_world_club_league(team_id,lower_league_id)
		relegated_names.append(team_name)
	var previous_club_league: String = league_id
	club = _world_club_by_id(str(club.get("id","")))
	league_id = str(club.get("league_id",league_id))
	clubs = _clubs_for_league(league_id)
	paired_league_id = str(LEAGUE_PAIRS.get(league_id,""))
	paired_clubs = _clubs_for_league(paired_league_id)
	_add_message(
		"Promozioni e retrocessioni",
		"Promosse in "+str(FootballDatabase.LEAGUES[top_league_id].name)+": "+", ".join(PackedStringArray(promoted_names))+". Retrocesse in "+str(FootballDatabase.LEAGUES[lower_league_id].name)+": "+", ".join(PackedStringArray(relegated_names))+"."
	)
	if previous_club_league != league_id:
		var destination_name: String = str(FootballDatabase.LEAGUES.get(league_id,{}).get("name",league_id))
		_add_message("Nuova categoria",str(club.get("name","Il club"))+" giocherà la prossima stagione in "+destination_name+".")

func _objective_for_club(team: Dictionary) -> String:
	var rating: int = int(team.get("rating",65))
	if rating >= 87:
		return "Lottare per il titolo"
	if rating >= 83:
		return "Qualificazione Champions"
	if rating >= 78:
		return "Qualificazione europea"
	if rating >= 73:
		return "Prima metà classifica"
	if rating >= 67:
		return "Metà classifica"
	return "Salvezza"

func _refresh_financial_projection() -> void:
	var reputation: int = int(club.get("rating",65))
	var sponsor_revenue: int = 45000+reputation*4200+facility_level*9000
	var broadcast_revenue: int = 38000+reputation*3600
	var fair_price: float = 24.0+float(reputation)*0.17
	var estimated_attendance: float = clampf(0.48-(float(ticket_price)-fair_price)*0.006,0.20,0.64)
	var matchday_average: int = int(float(stadium_capacity)*estimated_attendance*float(ticket_price)/2.0)
	weekly_income = sponsor_revenue+broadcast_revenue+matchday_average
	weekly_expenses = wage_bill+38000+facility_level*12500

func _process_finances() -> void:
	_refresh_financial_projection()
	var weekly_profit: int = weekly_income-weekly_expenses
	club_balance += weekly_profit
	if weekly_profit < 0:
		board_confidence = maxi(0,board_confidence-1)
	elif weekly_profit > 500000:
		board_confidence = mini(100,board_confidence+1)
	if club_balance < 0:
		board_confidence = maxi(0,board_confidence-3)
		_add_message("Allarme finanziario","La società è in rosso. Riduci i costi o realizza una cessione per riequilibrare il bilancio.")
	elif club_balance < 2000000:
		_add_message("Liquidità sotto controllo","La disponibilità di cassa è bassa: evita investimenti troppo onerosi.")

func set_ticket_price(new_price: int) -> Dictionary:
	var price: int = clampi(new_price,10,100)
	var previous_price: int = ticket_price
	ticket_price = price
	_refresh_financial_projection()
	var fair_price: int = int(round(24.0+float(club.get("rating",65))*0.17))
	if price > fair_price*2:
		board_confidence = maxi(0,board_confidence-1)
		_add_message("Prezzi dei biglietti","I tifosi contestano il prezzo elevato dei biglietti.")
	elif price <= fair_price:
		board_confidence = mini(100,board_confidence+1)
	var result_message: String = "Prezzo medio dei biglietti aggiornato a "+_currency(price)+"."
	if price == previous_price:
		result_message = "Il prezzo dei biglietti è rimasto invariato."
	return {"status":"Prezzo aggiornato","message":result_message}

func upgrade_facilities() -> Dictionary:
	if facility_level >= 5:
		return {"status":"Livello massimo","message":"Il centro sportivo ha già raggiunto il livello massimo."}
	var cost: int = 1400000+facility_level*1250000
	if club_balance < cost:
		return {"status":"Fondi insufficienti","message":"Servono "+_currency(cost)+" per migliorare il centro sportivo."}
	club_balance -= cost
	facility_level += 1
	board_confidence = mini(100,board_confidence+2)
	_refresh_financial_projection()
	_add_message("Strutture migliorate","Il centro sportivo è salito al livello "+str(facility_level)+". Crescono qualità degli allenamenti e costi di gestione.")
	return {"status":"Upgrade completato","message":"Centro sportivo migliorato al livello "+str(facility_level)+". Investimento: "+_currency(cost)+"."}

func _generate_academy_candidates() -> void:
	academy_candidates.clear()
	for i in range(6):
		var player: Dictionary = FootballDatabase.generate_youth_player(club,rng,i)
		player.age = rng.randi_range(16,19)
		player.overall = clampi(int(club.get("rating",70))-rng.randi_range(23,36),46,66)
		player.potential = clampi(player.overall+rng.randi_range(16,30),player.overall,94)
		player.value = int(pow(maxf(10.0,float(player.overall-30)),2.0)*450.0)
		player.wage = rng.randi_range(1500,6500)
		player.contract_years = 0
		player.role = "Promessa"
		player.morale = rng.randi_range(70,95)
		player.fitness = 100
		player.id = str(club.id)+"_youth_"+str(rng.randi_range(100000,999999))
		academy_candidates.append(player)
	academy_candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.potential)>int(b.potential))

func sign_youth(player_id: String) -> Dictionary:
	if squad.size() >= 30:
		return {"status":"Rosa completa","message":"La prima squadra ha raggiunto il limite di 30 giocatori."}
	if maxi(0,wage_budget-wage_bill) < 1500:
		return {"status":"Budget ingaggi insufficiente","message":"Non c'è spazio salariale per promuovere il giovane."}
	for i in range(academy_candidates.size()):
		var player: Dictionary = academy_candidates[i]
		if str(player.id) == player_id:
			var promoted: Dictionary = player.duplicate(true)
			promoted.contract_years = 3
			promoted.role = "Giovane"
			squad.append(promoted)
			squads_by_club[str(club.id)] = squad
			wage_bill += int(promoted.wage)
			_refresh_financial_projection()
			academy_candidates.remove_at(i)
			_add_message("Promozione dal vivaio",str(promoted.name)+" entra in prima squadra.")
			return {"status":"Giovane promosso","message":str(promoted.name)+" è stato promosso in prima squadra."}
	return {"status":"Giocatore non trovato","message":"Il prospetto non è più disponibile."}

func _build_cups() -> void:
	var clubs_by_id: Dictionary = {}
	for team in world_clubs:
		clubs_by_id[str(team.id)] = team
	var domestic_ids: Array = []
	for team in clubs + paired_clubs:
		var team_id: String = str(team.id)
		if not domestic_ids.has(team_id):
			domestic_ids.append(team_id)
	cups.clear()
	var domestic_cup_names: Dictionary = {
		"ITA":"Coppa Italia","ITA2":"Coppa Italia",
		"ENG":"FA Cup","ENG2":"FA Cup",
		"ESP":"Copa del Rey","ESP2":"Copa del Rey",
		"GER":"DFB-Pokal","GER2":"DFB-Pokal",
		"FRA":"Coupe de France","FRA2":"Coupe de France"
	}
	cups["domestic"] = CupManager.create_cup("domestic",str(domestic_cup_names.get(league_id,"Coppa nazionale")),domestic_ids,rng)
	var ranked: Array = world_clubs.duplicate()
	ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("rating",60))>int(b.get("rating",60)))
	var european: Array = []
	for team in ranked:
		european.append(str(team.id))
	var champions: Array = european.slice(0,mini(20,european.size()))
	var europa: Array = european.slice(20,mini(40,european.size()))
	var conference: Array = european.slice(40,mini(60,european.size()))
	if not champions.has(str(club.id)) and not europa.has(str(club.id)) and not conference.has(str(club.id)):
		if conference.size() >= 20:
			conference.pop_back()
		conference.append(str(club.id))
	cups["champions"] = CupManager.create_cup("champions","UEFA Champions League",champions,rng)
	cups["europa"] = CupManager.create_cup("europa","UEFA Europa League",europa,rng)
	cups["conference"] = CupManager.create_cup("conference","UEFA Conference League",conference,rng)

func _simulate_cup(cup_id: String,clubs_by_id: Dictionary) -> void:
	if not cups.has(cup_id):
		return
	var cup: Dictionary = cups[cup_id]
	if bool(cup.get("completed",false)):
		return
	var round_data: Dictionary = CupManager.simulate_next_round(cup,clubs_by_id,squads_by_club,rng)
	if round_data.is_empty():
		return
	cups[cup_id] = cup
	var matches: Array = round_data.get("matches",[])
	var user_participating: bool = false
	var user_result: String = ""
	for cup_match in matches:
		if str(cup_match.home) == str(club.id) or str(cup_cup_match.away) == str(club.id):
			user_participating = true
			var home_name: String = str(clubs_by_id.get(str(cup_match.home),{}).get("name",cup_match.home))
			var away_name: String = str(clubs_by_id.get(str(cup_match.away),{}).get("name",cup_match.away))
			user_result = home_name+" "+str(cup_match.home_goals)+" - "+str(cup_match.away_goals)+" "+away_name
	if user_participating:
		_add_message(str(cup.name)+" · "+str(round_data.round_name),user_result)
	elif bool(cup.get("completed",false)):
		var champion_name: String = str(clubs_by_id.get(str(cup.champion),{}).get("name",cup.champion))
		_add_message(str(cup.name)+" · Campione",champion_name+" conquista il trofeo.")

func _simulate_scheduled_cups() -> void:
	var clubs_by_id: Dictionary = {}
	for team in world_clubs:
		clubs_by_id[str(team.id)] = team
	if week % 6 == 2:
		_simulate_cup("domestic",clubs_by_id)
	if week % 4 == 0:
		_simulate_cup("champions",clubs_by_id)
		_simulate_cup("europa",clubs_by_id)
		_simulate_cup("conference",clubs_by_id)

func _pick_initial_lineup_ids(players: Array) -> Array:
	var required_positions: Array[String] = ["POR","TD","DC","DC","TS","CDC","CC","CC","AD","ATT","AS"]
	var selected: Array = []
	for position in required_positions:
		var best: Dictionary = {}
		for player in players:
			if selected.has(str(player.id)) or str(player.position) != position:
				continue
			if best.is_empty() or int(player.overall) > int(best.overall):
				best = player
		if best.is_empty():
			var target_group: String = FootballDatabase.position_group(position)
			for player in players:
				if selected.has(str(player.id)) or FootballDatabase.position_group(str(player.position)) != target_group:
					continue
				if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
					continue
				if best.is_empty() or int(player.overall) > int(best.overall):
					best = player
		if not best.is_empty():
			selected.append(str(best.id))
	return selected

func _best_eleven(players: Array) -> Array:
	var ids: Array = _pick_initial_lineup_ids(players)
	var result: Array = []
	for player_id in ids:
		for player in players:
			if str(player.id) == str(player_id):
				result.append(player)
				break
	return result

func _starting_players() -> Array:
	var result: Array = []
	var selected: Array = []
	for player_id in starting_xi_ids:
		for player in squad:
			if str(player.id) == str(player_id):
				if int(player.get("injury_weeks",0)) <= 0 and int(player.get("suspension_weeks",0)) <= 0:
					result.append(player)
					selected.append(str(player.id))
				break
	if result.size() < 11:
		var reserves: Array = squad.duplicate()
		reserves.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("overall",60))>int(b.get("overall",60)))
		for player in reserves:
			if result.size() >= 11:
				break
			if selected.has(str(player.id)) or int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
				continue
			result.append(player)
			selected.append(str(player.id))
	return result

func is_starter(player_id: String) -> bool:
	return starting_xi_ids.has(player_id)

func set_starting_xi(player_id: String) -> String:
	var candidate: Dictionary = {}
	for player in squad:
		if str(player.id) == player_id:
			candidate = player
			break
	if candidate.is_empty():
		return "Calciatore non trovato"
	if int(candidate.get("injury_weeks",0)) > 0:
		return "Il calciatore è infortunato e non è disponibile."
	if int(candidate.get("suspension_weeks",0)) > 0:
		return "Il calciatore è squalificato e non è disponibile."
	if starting_xi_ids.has(player_id):
		return "Il calciatore è già titolare. Promuovi un altro giocatore per cambiare l'undici."
	var candidate_group: String = FootballDatabase.position_group(str(candidate.position))
	var replacement_index: int = -1
	var weakest: int = 100
	for i in range(starting_xi_ids.size()):
		for player in squad:
			if str(player.id) == str(starting_xi_ids[i]) and FootballDatabase.position_group(str(player.position)) == candidate_group:
				if int(player.overall) < weakest:
					weakest = int(player.overall)
					replacement_index = i
	if replacement_index < 0:
		return "Non ci sono titolari dello stesso reparto da sostituire"
	var replaced_id: String = str(starting_xi_ids[replacement_index])
	starting_xi_ids[replacement_index] = player_id
	var replaced_name: String = "un titolare"
	for player in squad:
		if str(player.id) == replaced_id:
			replaced_name = str(player.name)
			break
	return str(candidate.name)+" titolare al posto di "+replaced_name

func _club_ids() -> Array:
	var ids: Array = []
	for team in clubs:
		ids.append(str(team.id))
	return ids

func next_fixture() -> Dictionary:
	for fixture in fixtures:
		if int(fixture.week) == week and not bool(fixture.played):
			if str(fixture.home) == str(club.id) or str(fixture.away) == str(club.id):
				return fixture
	return {}

func club_for_id(club_id: String) -> Dictionary:
	var current: Dictionary = _world_club_by_id(club_id)
	if not current.is_empty():
		return current
	return FootballDatabase.club_by_id(club_id)

func begin_match() -> bool:
	var fixture: Dictionary = next_fixture()
	if fixture.is_empty():
		return false
	var home_id: String = str(fixture.home)
	var away_id: String = str(fixture.away)
	var user_tactics: Dictionary = {"formation":formation,"mentality":mentality,"style":play_style}
	var cpu_tactics: Dictionary = {"formation":"4-2-3-1","mentality":"Equilibrata","style":"Possesso"}
	var home_tactics: Dictionary = user_tactics if home_id == str(club.id) else cpu_tactics
	var away_tactics: Dictionary = user_tactics if away_id == str(club.id) else cpu_tactics
	var home_players: Array = _starting_players() if home_id == str(club.id) else _best_eleven(squads_by_club.get(home_id,[]))
	var away_players: Array = _starting_players() if away_id == str(club.id) else _best_eleven(squads_by_club.get(away_id,[]))
	current_match = MatchEngine.start_match(
		club_for_id(home_id),club_for_id(away_id),
		home_players,away_players,home_tactics,away_tactics,rng.randi()
	)
	current_match["fixture_week"] = week
	current_match["user_club_id"] = str(club.id)
	current_match["user_is_home"] = home_id == str(club.id)
	return true

func finish_direct_match(home_goals: int,away_goals: int) -> bool:
	if current_match.is_empty() or bool(current_match.get("finished",false)):
		return false
	current_match["home_goals"] = maxi(0,home_goals)
	current_match["away_goals"] = maxi(0,away_goals)
	current_match["minute"] = 90
	current_match["finished"] = true
	current_match["direct_control"] = true
	_finish_user_match()
	return true

func advance_match_minute() -> Dictionary:
	if current_match.is_empty():
		return {}
	var event: Dictionary = MatchEngine.advance_minute(current_match)
	if bool(current_match.get("finished",false)):
		_finish_user_match()
	return event

func simulate_entire_week() -> void:
	for fixture in fixtures:
		if int(fixture.week) == week and not bool(fixture.played):
			var home_id: String = str(fixture.home)
			var away_id: String = str(fixture.away)
			var home_players: Array = _starting_players() if home_id == str(club.id) else _best_eleven(squads_by_club.get(home_id,[]))
			var away_players: Array = _starting_players() if away_id == str(club.id) else _best_eleven(squads_by_club.get(away_id,[]))
			var match_data: Dictionary = MatchEngine.start_match(
				club_for_id(home_id),club_for_id(away_id),
				home_players,away_players,
				{"mentality":"Equilibrata","style":"Possesso"},
				{"mentality":"Equilibrata","style":"Possesso"},rng.randi()
			)
			while not bool(match_data.finished):
				MatchEngine.advance_minute(match_data)
			fixture.home_goals = int(match_data.home_goals)
			fixture.away_goals = int(match_data.away_goals)
			fixture.played = true
			CompetitionManager.apply_result(standings,home_id,away_id,int(fixture.home_goals),int(fixture.away_goals))
	for fixture in paired_fixtures:
		if int(fixture.week) == week and not bool(fixture.played):
			var home_id: String = str(fixture.home)
			var away_id: String = str(fixture.away)
			var home_players: Array = _best_eleven(squads_by_club.get(home_id,[]))
			var away_players: Array = _best_eleven(squads_by_club.get(away_id,[]))
			var match_data: Dictionary = MatchEngine.start_match(
				club_for_id(home_id),club_for_id(away_id),
				home_players,away_players,
				{"mentality":"Equilibrata","style":"Possesso"},
				{"mentality":"Equilibrata","style":"Possesso"},rng.randi()
			)
			while not bool(match_data.finished):
				MatchEngine.advance_minute(match_data)
			fixture.home_goals = int(match_data.home_goals)
			fixture.away_goals = int(match_data.away_goals)
			fixture.played = true
			CompetitionManager.apply_result(paired_standings,home_id,away_id,int(fixture.home_goals),int(fixture.away_goals))
	_simulate_scheduled_cups()
	_process_finances()
	week += 1
	if week > _season_round_limit():
		_start_new_season()

func _evaluate_season_objective() -> void:
	var sorted_table: Array = _sorted_table_rows(standings)
	if sorted_table.is_empty():
		return
	var user_position: int = -1
	var games_played: int = 0
	for i in range(sorted_table.size()):
		var row: Dictionary = sorted_table[i]
		if str(row.get("club_id","")) == str(club.get("id","")):
			user_position = i+1
			games_played = int(row.get("played",0))
			break
	if user_position < 1 or games_played == 0:
		return
	var team_count: int = sorted_table.size()
	var objective_met: bool = false
	match season_objective:
		"Lottare per il titolo":
			objective_met = user_position <= 2
		"Qualificazione Champions":
			objective_met = user_position <= 4
		"Qualificazione europea":
			objective_met = user_position <= 6
		"Prima metà classifica":
			objective_met = user_position <= int(ceil(float(team_count)*0.5))
		"Metà classifica":
			objective_met = user_position <= int(ceil(float(team_count)*0.7))
		"Salvezza":
			objective_met = user_position <= maxi(1,team_count-3)
	var confidence_change: int = 10 if objective_met else -12
	if user_position == 1:
		confidence_change += 5
	board_confidence = clampi(board_confidence+confidence_change,0,100)
	var financial_reward: int = 1250000 if objective_met else 0
	if user_position == 1:
		financial_reward += 1750000
	club_balance += financial_reward
	var result_text: String = "OBIETTIVO RAGGIUNTO" if objective_met else "OBIETTIVO NON RAGGIUNTO"
	var message: String = "Hai chiuso al "+str(user_position)+"° posto su "+str(team_count)+". "+result_text+". Fiducia dirigenza: "+str(board_confidence)+"%."
	if financial_reward > 0:
		message += " Premio societario: "+_currency(financial_reward)+"."
	_add_message("Valutazione di fine stagione",message)
	if board_confidence <= 20:
		_add_message("Ultimatum della dirigenza","La fiducia è scesa sotto il 20%. La prossima stagione sarà decisiva per il tuo futuro.")

func _start_new_season() -> void:
	var previous: String = season
	_evaluate_season_objective()
	if week > _season_round_limit():
		_apply_promotions_relegations()
	var year_parts: PackedStringArray = season.split("/")
	var next_year: int = int(year_parts[0])+1
	season = str(next_year)+"/"+str((next_year+1)%100).pad_zeros(2)
	week = 1
	var club_lookup: Dictionary = {}
	for team in world_clubs:
		club_lookup[str(team.id)] = team
	for team_id in squads_by_club.keys():
		var team_squad: Array = squads_by_club[team_id]
		for index in range(team_squad.size()-1,-1,-1):
			var player: Dictionary = team_squad[index]
			player.age = int(player.get("age",20))+1
			player.fitness = mini(100,int(player.get("fitness",80))+15)
			player.contract_years = maxi(0,int(player.get("contract_years",2))-1)
			if int(player.age) < 24 and int(player.overall) < int(player.potential) and rng.randf() < 0.2:
				player.overall = mini(int(player.potential),int(player.overall)+1)
			if int(player.age) >= 37 and rng.randf() < 0.22:
				if str(team_id) == str(club.id):
					_add_message("Ritiro",str(player.name)+" ha deciso di ritirarsi dal calcio giocato.")
				team_squad.remove_at(index)
				continue
			if int(player.contract_years) <= 1 and str(team_id) == str(club.id):
				_add_message("Contratto in scadenza",str(player.name)+" ha ancora "+str(player.contract_years)+" stagione/i di contratto.")
		while team_squad.size() < 22:
			var team_data: Dictionary = club_lookup.get(str(team_id),club)
			var youth: Dictionary = FootballDatabase.generate_youth_player(team_data,rng,team_squad.size())
			youth.age = rng.randi_range(16,19)
			youth.overall = clampi(int(team_data.get("rating",65))-rng.randi_range(22,34),48,69)
			youth.potential = clampi(youth.overall+rng.randi_range(14,26),youth.overall,94)
			youth.value = int(pow(maxf(10.0,float(youth.overall-35)),2.2)*400.0)
			youth.role = "Giovane"
			youth.contract_years = 3
			youth.id = str(team_id)+"_academy_"+str(rng.randi_range(100000,999999))
			team_squad.append(youth)
		squads_by_club[team_id] = team_squad
	club = _world_club_by_id(str(club.get("id","")))
	league_id = str(club.get("league_id",league_id))
	clubs = _clubs_for_league(league_id)
	paired_league_id = str(LEAGUE_PAIRS.get(league_id,""))
	paired_clubs = _clubs_for_league(paired_league_id)
	squad = squads_by_club[str(club.id)]
	fixtures = CompetitionManager.build_round_robin(_club_ids())
	standings = CompetitionManager.empty_table(clubs)
	var paired_ids: Array = []
	for team in paired_clubs:
		paired_ids.append(str(team.id))
	paired_fixtures = CompetitionManager.build_round_robin(paired_ids)
	paired_standings = CompetitionManager.empty_table(paired_clubs)
	_build_cups()
	transfer_targets = TransferMarket.generate_targets(squads_by_club,str(club.id),rng,72)
	_add_message("Nuova stagione","La stagione "+previous+" è terminata. È iniziata "+season+". Rose, classifiche e calendari sono stati aggiornati con promozioni, retrocessioni, ritiri e crescita dei giovani.")

func _finish_user_match() -> void:
	var fixture: Dictionary = next_fixture()
	if fixture.is_empty():
		return
	var home_id: String = str(fixture.home)
	var away_id: String = str(fixture.away)
	fixture.home_goals = int(current_match.home_goals)
	fixture.away_goals = int(current_match.away_goals)
	fixture.played = true
	CompetitionManager.apply_result(standings,home_id,away_id,int(fixture.home_goals),int(fixture.away_goals))
	last_result = {"home":club_for_id(home_id).name,"away":club_for_id(away_id).name,"home_goals":fixture.home_goals,"away_goals":fixture.away_goals,"week":week}
	history.append(last_result.duplicate(true))
	_add_message("Risultato partita",str(last_result.home)+" "+str(last_result.home_goals)+" - "+str(last_result.away_goals)+" "+str(last_result.away))
	var user_goals: int = int(current_match.get("home_goals",0)) if home_id == str(club.id) else int(current_match.get("away_goals",0))
	var opponent_goals: int = int(current_match.get("away_goals",0)) if home_id == str(club.id) else int(current_match.get("home_goals",0))
	if user_goals > opponent_goals:
		board_confidence = mini(100,board_confidence+2)
	elif user_goals == opponent_goals:
		board_confidence = mini(100,board_confidence+1)
	else:
		board_confidence = maxi(0,board_confidence-3)
	var actual_starters: Array = []
	var user_team_squad: Array = current_match.get("home_squad",[]) if bool(current_match.get("user_is_home",true)) else current_match.get("away_squad",[])
	for starter in user_team_squad:
		actual_starters.append(str(starter.get("id","")))
	for player in squad:
		var played: bool = actual_starters.has(str(player.id))
		var fatigue: int = rng.randi_range(7,16) if played else rng.randi_range(1,4)
		player.fitness = maxi(45,int(player.fitness)-fatigue)
		if played:
			player.appearances = int(player.appearances)+1
			if int(player.get("injury_weeks",0)) <= 0 and rng.randf() < 0.025:
				player.injury_weeks = rng.randi_range(1,4)
				_add_message("Infortunio",str(player.name)+" ha riportato un infortunio. Rientro previsto tra "+str(player.injury_weeks)+" settimane.")
		player.morale = clampi(int(player.morale)+(3 if played and int(player.overall)>80 else 1),35,99)

func make_transfer_offer(player_id: String,offer: int,weekly_wage: int) -> Dictionary:
	for i in range(transfer_targets.size()):
		var player: Dictionary = transfer_targets[i]
		if str(player.id) == player_id:
			if not TransferMarket.can_afford(budget,offer,weekly_wage,maxi(0,wage_budget-wage_bill)):
				return {"status":"Budget insufficiente"}
			if offer > club_balance:
				return {"status":"Liquidità insufficiente","message":"La società non dispone della liquidità necessaria per completare questa operazione."}
			var negotiation: Dictionary = TransferMarket.negotiate_offer(player,offer)
			if str(negotiation.status) == "Accettata":
				var signed: Dictionary = player.duplicate(true)
				var seller_id: String = str(player.get("seller_club_id",""))
				if squads_by_club.has(seller_id):
					var seller_squad: Array = squads_by_club[seller_id]
					for seller_index in range(seller_squad.size()-1,-1,-1):
						if str(seller_squad[seller_index].id) == player_id:
							seller_squad.remove_at(seller_index)
							break
				signed["wage"] = weekly_wage
				signed["role"] = "Nuovo acquisto"
				squad.append(signed)
				squads_by_club[str(club.id)] = squad
				budget -= offer
				club_balance -= offer
				wage_bill += weekly_wage
				_refresh_financial_projection()
				transfer_targets.remove_at(i)
				_add_message("Nuovo acquisto",str(signed.name)+" ha firmato per il club.")
				negotiation["status"] = "Trasferimento concluso"
			return negotiation
	return {"status":"Giocatore non disponibile"}

func renew_contract(player_id: String,new_weekly_wage: int,years: int) -> Dictionary:
	for player in squad:
		if str(player.id) == player_id:
			var current_wage: int = int(player.get("wage",0))
			var minimum_offer: int = int(float(current_wage)*1.03)
			if new_weekly_wage < minimum_offer:
				return {"status":"Offerta rifiutata","message":str(player.name)+" chiede almeno "+_currency(minimum_offer)+" a settimana."}
			if new_weekly_wage > current_wage+maxi(2500,current_wage/2):
				return {"status":"Offerta eccessiva","message":"La richiesta supera il margine di crescita salariale previsto."}
			if new_weekly_wage > wage_budget-(wage_bill-current_wage):
				return {"status":"Budget ingaggi insufficiente","message":"Il monte ingaggi non può sostenere questa proposta."}
			player.wage = new_weekly_wage
			player.contract_years = clampi(years,1,5)
			player.morale = mini(100,int(player.morale)+8)
			wage_bill += new_weekly_wage-current_wage
			_refresh_financial_projection()
			_add_message("Rinnovo firmato",str(player.name)+" ha rinnovato per "+str(player.contract_years)+" stagioni.")
			return {"status":"Rinnovo accettato","message":str(player.name)+" ha firmato il nuovo contratto."}
	return {"status":"Calciatore non trovato","message":"Il calciatore non è più nella rosa."}

func _currency(value: int) -> String:
	return "€ "+str(value)

func change_training_focus(focus: String) -> void:
	training_focus = focus
	for player in squad:
		if focus == "Recupero":
			player.fitness = mini(100,int(player.fitness)+5)
		elif focus == "Tecnica":
			player.sharpness = mini(100,int(player.sharpness)+3)
		elif focus == "Tattica":
			player.morale = mini(100,int(player.morale)+1)

func train_week() -> void:
	change_training_focus(training_focus)
	for player in squad:
		if int(player.get("injury_weeks",0)) > 0:
			player.injury_weeks = maxi(0,int(player.injury_weeks)-1)
			if training_focus == "Recupero":
				player.injury_weeks = maxi(0,int(player.injury_weeks)-1)
			continue
		if int(player.get("suspension_weeks",0)) > 0:
			player.suspension_weeks = maxi(0,int(player.suspension_weeks)-1)
		if int(player.age) < 24 and int(player.overall) < int(player.potential) and training_focus != "Recupero":
			if rng.randf() < 0.12:
				player.overall = mini(int(player.potential),int(player.overall)+1)

func save_dict() -> Dictionary:
	return {
		"manager_name":manager_name,"season":season,"week":week,"club_id":club.get("id","inter"),"league_id":league_id,
		"paired_league_id":paired_league_id,"paired_clubs":paired_clubs,"paired_fixtures":paired_fixtures,"paired_standings":paired_standings,
		"squad":squad,"starting_xi_ids":starting_xi_ids,"squads_by_club":squads_by_club,"world_clubs":world_clubs,"cups":cups,"fixtures":fixtures,"standings":standings,
		"budget":budget,"wage_budget":wage_budget,"wage_bill":wage_bill,
		"club_balance":club_balance,"weekly_income":weekly_income,"weekly_expenses":weekly_expenses,
		"board_confidence":board_confidence,"facility_level":facility_level,
		"stadium_capacity":stadium_capacity,"ticket_price":ticket_price,"season_objective":season_objective,
		"formation":formation,
		"mentality":mentality,"play_style":play_style,"training_focus":training_focus,
		"transfer_targets":transfer_targets,"academy_candidates":academy_candidates,"inbox":inbox,"history":history
	}

func load_dict(data: Dictionary) -> bool:
	var club_id: String = str(data.get("club_id",""))
	world_clubs = data.get("world_clubs",FootballDatabase.all_clubs())
	club = _world_club_by_id(club_id)
	if club.is_empty():
		club = FootballDatabase.club_by_id(club_id)
	if club.is_empty():
		return false
	manager_name = str(data.get("manager_name","Allenatore"))
	season = str(data.get("season","2026/27"))
	week = int(data.get("week",1))
	league_id = str(data.get("league_id",club.get("league_id","ITA")))
	club = _world_club_by_id(club_id)
	if club.is_empty():
		club = FootballDatabase.club_by_id(club_id)
	league_id = str(club.get("league_id",league_id))
	clubs = _clubs_for_league(league_id)
	paired_league_id = str(data.get("paired_league_id",LEAGUE_PAIRS.get(league_id,"")))
	paired_clubs = _clubs_for_league(paired_league_id)
	cups = data.get("cups",{})
	squad = data.get("squad",[])
	starting_xi_ids = data.get("starting_xi_ids",_pick_initial_lineup_ids(squad))
	squads_by_club = data.get("squads_by_club",{})
	fixtures = data.get("fixtures",[])
	standings = data.get("standings",[])
	paired_fixtures = data.get("paired_fixtures",[])
	paired_standings = data.get("paired_standings",[])
	if paired_fixtures.is_empty() and not paired_clubs.is_empty():
		var paired_ids: Array = []
		for team in paired_clubs:
			paired_ids.append(str(team.id))
		paired_fixtures = CompetitionManager.build_round_robin(paired_ids)
		paired_standings = CompetitionManager.empty_table(paired_clubs)
	budget = int(data.get("budget",0))
	wage_budget = int(data.get("wage_budget",0))
	wage_bill = int(data.get("wage_bill",0))
	club_balance = int(data.get("club_balance",maxi(8000000,budget*4)))
	weekly_income = int(data.get("weekly_income",0))
	weekly_expenses = int(data.get("weekly_expenses",wage_bill))
	board_confidence = int(data.get("board_confidence",78))
	facility_level = int(data.get("facility_level",2))
	stadium_capacity = int(data.get("stadium_capacity",club.get("capacity",25000)))
	ticket_price = int(data.get("ticket_price",28))
	season_objective = str(data.get("season_objective",_objective_for_club(club)))
	_refresh_financial_projection()
	formation = str(data.get("formation","4-3-3"))
	mentality = str(data.get("mentality","Equilibrata"))
	play_style = str(data.get("play_style","Possesso"))
	training_focus = str(data.get("training_focus","Equilibrato"))
	transfer_targets = data.get("transfer_targets",[])
	academy_candidates = data.get("academy_candidates",[])
	inbox = data.get("inbox",[])
	history = data.get("history",[])
	return true

func _add_message(title: String,body: String) -> void:
	inbox.push_front({"title":title,"body":body,"date":"Settimana "+str(week),"read":false})
