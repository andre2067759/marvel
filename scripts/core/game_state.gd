extends RefCounted
class_name GameState

const LEAGUE_PAIRS := {"ITA":"ITA2","ITA2":"ITA","ENG":"ENG2","ENG2":"ENG","ESP":"ESP2","ESP2":"ESP","GER":"GER2","GER2":"GER","FRA":"FRA2","FRA2":"FRA"}
const TOP_LEAGUES := ["ITA","ENG","ESP","GER","FRA"]
const DEVELOPMENT_FOCI := ["Equilibrato","Velocità","Finalizzazione","Regia","Dribbling","Difesa","Fisico","Portiere"]
const TRAINING_FOCI := ["Equilibrato","Recupero","Tecnica","Tattica"]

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
var scouting_watchlist: Array = []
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
var dressing_room: Dictionary = {}
var transfer_sessions: Dictionary = {}
var opponent_reports: Array = []
var last_playoff: Dictionary = {}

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
	dressing_room = DressingRoom.create_state(squad)
	transfer_sessions.clear()
	opponent_reports.clear()
	last_playoff.clear()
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
	scouting_watchlist.clear()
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
	if sorted_top.size() < 4 or sorted_lower.size() < 6:
		return
	if int(sorted_top[0].get("played",0)) == 0 or int(sorted_lower[0].get("played",0)) == 0:
		return
	var relegated_rows: Array = sorted_top.slice(sorted_top.size()-3,sorted_top.size())
	var promoted_rows: Array = sorted_lower.slice(0,2)
	var clubs_by_id: Dictionary = {}
	for world_team in world_clubs:
		clubs_by_id[str(world_team.get("id",""))] = world_team
	var playoff: Dictionary = PlayoffManager.run_promotion_playoff(sorted_lower,clubs_by_id,rng)
	last_playoff = playoff.duplicate(true)
	var playoff_winner: String = str(playoff.get("winner",""))
	if not playoff_winner.is_empty():
		var already_promoted := false
		for promoted_row in promoted_rows:
			if str(promoted_row.get("club_id","")) == playoff_winner:
				already_promoted = true
		if not already_promoted:
			promoted_rows.append({"club_id":playoff_winner})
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
	if not playoff_winner.is_empty():
		var playoff_club_name: String = str(_world_club_by_id(playoff_winner).get("name",playoff_winner))
		var playoff_lines: Array[String] = []
		for playoff_match in playoff.get("matches",[]):
			var playoff_home: String = str(clubs_by_id.get(str(playoff_match.get("home","")),{}).get("name","Casa"))
			var playoff_away: String = str(clubs_by_id.get(str(playoff_match.get("away","")),{}).get("name","Trasferta"))
			var score_line: String = str(playoff_match.get("home_goals",playoff_match.get("home_aggregate",0)))+" - "+str(playoff_match.get("away_goals",playoff_match.get("away_aggregate",0)))
			playoff_lines.append(playoff_home+" "+score_line+" "+playoff_away)
		var playoff_summary: String = " ".join(PackedStringArray(playoff_lines))
		_add_message("Playoff promozione",playoff_club_name+" conquista la terza promozione. "+playoff_summary)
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
		if str(cup_match.home) == str(club.id) or str(cup_match.away) == str(club.id):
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

func player_leaderboard(statistic: String,limit: int = 10,minimum_appearances: int = 1) -> Array:
	var allowed: Array[String] = ["goals","assists","average_rating","appearances"]
	if not allowed.has(statistic) or limit <= 0:
		return []
	var candidates: Array = []
	for player in squad:
		var appearances: int = int(player.get("appearances",0))
		if appearances < maxi(0,minimum_appearances):
			continue
		if statistic == "average_rating" and appearances <= 0:
			continue
		candidates.append(player.duplicate(true))
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var a_value: float = float(a.get(statistic,0.0))
		var b_value: float = float(b.get(statistic,0.0))
		if not is_equal_approx(a_value,b_value):
			return a_value > b_value
		if int(a.get("appearances",0)) != int(b.get("appearances",0)):
			return int(a.get("appearances",0)) > int(b.get("appearances",0))
		return str(a.get("name","")) < str(b.get("name",""))
	)
	return candidates.slice(0,mini(limit,candidates.size()))

func club_for_id(club_id: String) -> Dictionary:
	var current: Dictionary = _world_club_by_id(club_id)
	if not current.is_empty():
		return current
	return FootballDatabase.club_by_id(club_id)

func _available_bench() -> Array:
	var result: Array = []
	for player in squad:
		var player_id: String = str(player.get("id",""))
		if starting_xi_ids.has(player_id):
			continue
		if int(player.get("injury_weeks",0)) > 0 or int(player.get("suspension_weeks",0)) > 0:
			continue
		result.append(player)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return int(a.get("overall",60)) > int(b.get("overall",60))
	)
	return result

func _club_recent_form(target_club_id: String) -> int:
	var completed: Array = []
	for fixture in fixtures:
		if bool(fixture.get("played",false)) and (str(fixture.get("home","")) == target_club_id or str(fixture.get("away","")) == target_club_id):
			completed.append(fixture)
	for fixture in paired_fixtures:
		if bool(fixture.get("played",false)) and (str(fixture.get("home","")) == target_club_id or str(fixture.get("away","")) == target_club_id):
			completed.append(fixture)
	completed.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.get("week",0)) > int(b.get("week",0)))
	var points: int = 0
	var matches_count: int = mini(5,completed.size())
	for index in range(matches_count):
		var fixture: Dictionary = completed[index]
		var is_home: bool = str(fixture.get("home","")) == target_club_id
		var goals_for: int = int(fixture.get("home_goals",0)) if is_home else int(fixture.get("away_goals",0))
		var goals_against: int = int(fixture.get("away_goals",0)) if is_home else int(fixture.get("home_goals",0))
		if goals_for > goals_against: points += 3
		elif goals_for == goals_against: points += 1
	if matches_count == 0:
		return 0
	return int(round(float(points)/float(matches_count)))
func begin_match() -> bool:
	if not current_match.is_empty() and not bool(current_match.get("finished",false)):
		return true
	var fixture: Dictionary = next_fixture()
	if fixture.is_empty():
		return false
	var home_id: String = str(fixture.home)
	var away_id: String = str(fixture.away)
	var user_tactics: Dictionary = {"formation":formation,"mentality":mentality,"style":play_style,"chemistry":int(dressing_room.get("chemistry",58)),"cohesion":int(dressing_room.get("cohesion",55))}
	var opponent_id: String = away_id if home_id == str(club.id) else home_id
	var opponent_club: Dictionary = club_for_id(opponent_id)
	var opponent_squad: Array = _best_eleven(squads_by_club.get(opponent_id,[]))
	var cpu_tactics: Dictionary = OpponentAI.prepare(opponent_club,opponent_squad,user_tactics,home_id == opponent_id,_club_recent_form(opponent_id),rng)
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
	current_match["opponent_tactics"] = cpu_tactics.duplicate(true)
	opponent_reports.push_front({"week":week,"club":opponent_club.get("name","Avversario"),"tactics":cpu_tactics.duplicate(true),"recent_form":_club_recent_form(opponent_id)})
	while opponent_reports.size() > 12:
		opponent_reports.pop_back()
	current_match["home_bench"] = _available_bench() if home_id == str(club.id) else []
	current_match["away_bench"] = _available_bench() if away_id == str(club.id) else []
	var selected_ids: Array = []
	var user_starting_players: Array = home_players if home_id == str(club.id) else away_players
	for player in user_starting_players:
		selected_ids.append(str(player.get("id","")))
	current_match["players_used_ids"] = selected_ids
	current_match["subbed_in_ids"] = []
	current_match["substitutions"] = []
	current_match["substitutions_used"] = 0
	current_match["substitution_windows_used"] = []
	return true

func make_match_substitution(outgoing_id: String,incoming_id: String) -> Dictionary:
	if current_match.is_empty() or bool(current_match.get("finished",false)):
		return {"status":"Partita non disponibile","message":"Non puoi effettuare cambi fuori da una partita in corso."}
	if int(current_match.get("substitutions_used",0)) >= 5:
		return {"status":"Cambi esauriti","message":"Hai già utilizzato tutti e cinque i cambi disponibili."}
	var team_key: String = "home" if bool(current_match.get("user_is_home",true)) else "away"
	var active: Array = current_match.get(team_key+"_squad",[])
	var bench: Array = current_match.get(team_key+"_bench",[])
	var outgoing_index: int = -1
	var incoming_index: int = -1
	var outgoing: Dictionary = {}
	var incoming: Dictionary = {}
	for i in range(active.size()):
		if str(active[i].get("id","")) == outgoing_id:
			outgoing_index = i
			outgoing = active[i]
			break
	for i in range(bench.size()):
		if str(bench[i].get("id","")) == incoming_id:
			incoming_index = i
			incoming = bench[i]
			break
	if outgoing_index < 0:
		return {"status":"Titolare non trovato","message":"Il calciatore da sostituire non è più in campo."}
	if incoming_index < 0:
		return {"status":"Riserva non disponibile","message":"Il calciatore scelto non è nella panchina disponibile."}
	if int(incoming.get("injury_weeks",0)) > 0 or int(incoming.get("suspension_weeks",0)) > 0:
		return {"status":"Giocatore indisponibile","message":"La riserva scelta non è disponibile per la partita."}
	var minute: int = int(current_match.get("minute",0))
	var window_key: String = "primo_tempo" if minute <= 45 else "inizio_ripresa" if minute <= 60 else "finale"
	var windows: Array = current_match.get("substitution_windows_used",[])
	if not windows.has(window_key) and windows.size() >= 3:
		return {"status":"Finestre esaurite","message":"Hai già utilizzato tutte e tre le finestre per effettuare sostituzioni."}
	active[outgoing_index] = incoming
	bench.remove_at(incoming_index)
	current_match[team_key+"_squad"] = active
	current_match[team_key+"_bench"] = bench
	current_match["substitutions_used"] = int(current_match.get("substitutions_used",0))+1
	if not windows.has(window_key):
		windows.append(window_key)
	current_match["substitution_windows_used"] = windows
	var used_ids: Array = current_match.get("players_used_ids",[])
	if not used_ids.has(incoming_id):
		used_ids.append(incoming_id)
	current_match["players_used_ids"] = used_ids
	var subbed_ids: Array = current_match.get("subbed_in_ids",[])
	subbed_ids.append(incoming_id)
	current_match["subbed_in_ids"] = subbed_ids
	var event: Dictionary = {
		"minute":minute,"type":"substitution","team":team_key,
		"player_out":str(outgoing.get("name","")),"player_in":str(incoming.get("name","")),
		"player_out_id":outgoing_id,"player_in_id":incoming_id,
		"text":"CAMBIO "+str(minute)+"': "+str(incoming.get("name",""))+" prende il posto di "+str(outgoing.get("name",""))+"."
	}
	current_match["events"].append(event)
	var substitutions: Array = current_match.get("substitutions",[])
	substitutions.append(event.duplicate(true))
	current_match["substitutions"] = substitutions
	return {
		"status":"Cambio effettuato",
		"message":str(incoming.get("name",""))+" entra al posto di "+str(outgoing.get("name",""))+".",
		"team_key":team_key,"outgoing_index":outgoing_index,
		"incoming_player":incoming,"substitutions_used":int(current_match.substitutions_used)
	}

func apply_match_tactics(new_formation: String,new_mentality: String,new_style: String) -> Dictionary:
	if current_match.is_empty() or bool(current_match.get("finished",false)):
		return {"status":"Partita non disponibile","message":"Le istruzioni tattiche si possono cambiare solo durante una partita."}
	var valid_formations: Array[String] = ["4-3-3","4-2-3-1","3-5-2","3-4-3","4-4-2","4-1-4-1"]
	var valid_mentalities: Array[String] = ["Difensiva","Equilibrata","Offensiva"]
	var valid_styles: Array[String] = ["Possesso","Pressing alto","Contropiede","Ampiezza","Transizioni rapide"]
	if not valid_formations.has(new_formation) or not valid_mentalities.has(new_mentality) or not valid_styles.has(new_style):
		return {"status":"Istruzioni non valide","message":"Una o più istruzioni tattiche non sono riconosciute."}
	var team_key: String = "home" if bool(current_match.get("user_is_home",true)) else "away"
	current_match[team_key+"_tactics"] = {"formation":new_formation,"mentality":new_mentality,"style":new_style}
	formation = new_formation
	mentality = new_mentality
	play_style = new_style
	var event: Dictionary = {
		"minute":int(current_match.get("minute",0)),"type":"tactical_change","team":team_key,
		"text":"CAMBIO TATTICO: "+new_formation+" · "+new_mentality+" · "+new_style+"."
	}
	current_match["events"].append(event)
	return {"status":"Tattiche aggiornate","message":event.text}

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
			var away_base: Dictionary = {"mentality":"Equilibrata","style":"Contropiede"}
			var home_tactics: Dictionary = OpponentAI.prepare(club_for_id(home_id),home_players,away_base,true,_club_recent_form(home_id),rng)
			var away_tactics: Dictionary = OpponentAI.prepare(club_for_id(away_id),away_players,home_tactics,false,_club_recent_form(away_id),rng)
			var match_data: Dictionary = MatchEngine.start_match(
				club_for_id(home_id),club_for_id(away_id),
				home_players,away_players,home_tactics,away_tactics,rng.randi()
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
			var home_base: Dictionary = {"mentality":"Equilibrata","style":"Possesso"}
			var away_base: Dictionary = {"mentality":"Equilibrata","style":"Contropiede"}
			var home_tactics: Dictionary = OpponentAI.prepare(club_for_id(home_id),home_players,away_base,true,rng.randi_range(-2,2),rng)
			var away_tactics: Dictionary = OpponentAI.prepare(club_for_id(away_id),away_players,home_tactics,false,rng.randi_range(-2,2),rng)
			var match_data: Dictionary = MatchEngine.start_match(
				club_for_id(home_id),club_for_id(away_id),
				home_players,away_players,home_tactics,away_tactics,rng.randi()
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
	var current_captain_id: String = str(dressing_room.get("captain_id",""))
	var captain_still_registered: bool = false
	for squad_player in squad:
		if str(squad_player.get("id","")) == current_captain_id:
			captain_still_registered = true
			break
	if not captain_still_registered and not squad.is_empty():
		var leadership_defaults: Dictionary = DressingRoom.create_state(squad)
		dressing_room["captain_id"] = str(leadership_defaults.get("captain_id",""))
		var new_captain_name: String = "un nuovo leader"
		for squad_player in squad:
			if str(squad_player.get("id","")) == str(dressing_room.get("captain_id","")):
				new_captain_name = str(squad_player.get("name","un nuovo leader"))
				break
		_add_message("Nuovo capitano",new_captain_name+" assume la fascia dopo i cambiamenti della rosa.")
	fixtures = CompetitionManager.build_round_robin(_club_ids())
	standings = CompetitionManager.empty_table(clubs)
	var paired_ids: Array = []
	for team in paired_clubs:
		paired_ids.append(str(team.id))
	paired_fixtures = CompetitionManager.build_round_robin(paired_ids)
	paired_standings = CompetitionManager.empty_table(paired_clubs)
	_build_cups()
	transfer_targets = TransferMarket.generate_targets(squads_by_club,str(club.id),rng,72)
	_prune_scouting_watchlist()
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
	last_result = {
		"home":club_for_id(home_id).name,"away":club_for_id(away_id).name,
		"home_goals":fixture.home_goals,"away_goals":fixture.away_goals,"week":week
	}
	history.append(last_result.duplicate(true))
	_add_message("Risultato partita",str(last_result.home)+" "+str(last_result.home_goals)+" - "+str(last_result.away_goals)+" "+str(last_result.away))
	var room_user_goals: int = int(last_result.home_goals) if bool(current_match.get("user_is_home",true)) else int(last_result.away_goals)
	var room_opponent_goals: int = int(last_result.away_goals) if bool(current_match.get("user_is_home",true)) else int(last_result.home_goals)
	var room_players_used: Array = current_match.get("players_used_ids",[])
	if room_players_used.is_empty():
		var room_team_key: String = "home" if bool(current_match.get("user_is_home",true)) else "away"
		for active_player in current_match.get(room_team_key+"_squad",[]):
			room_players_used.append(str(active_player.get("id","")))
	dressing_room = DressingRoom.weekly_update(squad,room_players_used,{"user_goals":room_user_goals,"opponent_goals":room_opponent_goals,"week":week},training_focus,dressing_room,rng)
	_add_message("Spogliatoio",str(dressing_room.get("last_event","")))

	var user_is_home: bool = bool(current_match.get("user_is_home",true))
	var user_key: String = "home" if user_is_home else "away"
	var opponent_key: String = "away" if user_is_home else "home"
	var user_goals: int = int(current_match.get(user_key+"_goals",0))
	var opponent_goals: int = int(current_match.get(opponent_key+"_goals",0))
	if user_goals > opponent_goals:
		board_confidence = mini(100,board_confidence+2)
	elif user_goals == opponent_goals:
		board_confidence = mini(100,board_confidence+1)
	else:
		board_confidence = maxi(0,board_confidence-3)
	var actual_ids: Array = current_match.get("players_used_ids",[])
	if actual_ids.is_empty():
		var active_players: Array = current_match.get(user_key+"_squad",[])
		for active_player in active_players:
			actual_ids.append(str(active_player.get("id","")))
	var subbed_in_ids: Array = current_match.get("subbed_in_ids",[])
	var match_events: Array = current_match.get("events",[])
	for player in squad:
		var player_id: String = str(player.get("id",""))
		var played: bool = actual_ids.has(player_id)
		if played:
			var rating: float = 6.0
			if user_goals > opponent_goals:
				rating += 0.25
			elif user_goals < opponent_goals:
				rating -= 0.25
			for event in match_events:
				if str(event.get("scorer_id","")) == player_id:
					rating += 0.9
				if str(event.get("assist_id","")) == player_id:
					rating += 0.45
				if str(event.get("player_id","")) == player_id:
					if str(event.get("type","")) == "yellow_card":
						rating -= 0.35
					elif str(event.get("type","")) == "red_card":
						rating -= 1.6
			if str(player.get("position","")) == "POR" and int(current_match.get(user_key+"_saves",0)) >= 4:
				rating += minf(0.8,float(current_match.get(user_key+"_saves",0))*0.12)
			if opponent_goals == 0 and str(player.get("position","")) in ["POR","DC","TD","TS"]:
				rating += 0.25
			rating = clampf(rating,3.0,10.0)
			var previous_appearances: int = int(player.get("appearances",0))
			var previous_total: float = float(player.get("rating_total",float(player.get("average_rating",0.0))*float(previous_appearances)))
			player["appearances"] = previous_appearances+1
			player["matches_played"] = previous_appearances+1
			player["last_rating"] = snappedf(rating,0.1)
			player["rating_total"] = previous_total+rating
			player["average_rating"] = snappedf((previous_total+rating)/float(previous_appearances+1),0.01)
			var fatigue: int = rng.randi_range(5,9) if subbed_in_ids.has(player_id) else rng.randi_range(8,16)
			player["fitness"] = maxi(38,int(player.get("fitness",80))-fatigue)
			if int(player.get("injury_weeks",0)) <= 0 and rng.randf() < 0.015+float(100-int(player.get("fitness",80)))*0.0005:
				player["injury_weeks"] = rng.randi_range(1,4)
				_add_message("Infortunio",str(player.get("name","Un calciatore"))+" ha riportato un infortunio. Rientro previsto tra "+str(player.injury_weeks)+" settimane.")
			if rating >= 7.0:
				player["morale"] = clampi(int(player.get("morale",65))+3,35,100)
			elif rating < 5.5:
				player["morale"] = clampi(int(player.get("morale",65))-3,35,100)
		else:
			player["fitness"] = mini(100,int(player.get("fitness",80))+rng.randi_range(1,4))
			player["morale"] = clampi(int(player.get("morale",65))+1,35,100)

	var appearance_bonus_paid: int = 0
	for player in squad:
		if actual_ids.has(str(player.get("id",""))):
			appearance_bonus_paid += int(player.get("appearance_bonus",0))
	if appearance_bonus_paid > 0:
		club_balance -= appearance_bonus_paid
		_add_message("Bonus presenze liquidati","La società ha pagato "+_currency(appearance_bonus_paid)+" di bonus legati alle presenze della partita.")

func is_scouting_player(player_id: String) -> bool:
	return scouting_watchlist.has(player_id)

func toggle_scouting_watch(player_id: String) -> Dictionary:
	var available: bool = false
	for player in transfer_targets:
		if str(player.get("id","")) == player_id:
			available = true
			break
	if not available:
		return {"status":"Giocatore non disponibile","message":"Questo calciatore non è più presente nel mercato."}
	if scouting_watchlist.has(player_id):
		scouting_watchlist.erase(player_id)
		_add_message("Osservazione rimossa","Un calciatore è stato rimosso dalla lista degli osservati.")
		return {"status":"Rimosso","message":"Calciatore rimosso dalla lista degli osservati."}
	if scouting_watchlist.size() >= 24:
		return {"status":"Lista piena","message":"Puoi seguire al massimo 24 calciatori contemporaneamente."}
	scouting_watchlist.append(player_id)
	_add_message("Nuovo obiettivo osservato","Un calciatore è stato aggiunto alla tua lista degli osservati.")
	return {"status":"Osservato","message":"Calciatore aggiunto alla lista degli osservati."}

func _prune_scouting_watchlist() -> void:
	var available_ids: Array[String] = []
	for player in transfer_targets:
		available_ids.append(str(player.get("id","")))
	for index in range(scouting_watchlist.size()-1,-1,-1):
		if not available_ids.has(str(scouting_watchlist[index])):
			scouting_watchlist.remove_at(index)

func make_transfer_offer(player_id: String,offer: int,weekly_wage: int) -> Dictionary:
	for i in range(transfer_targets.size()):
		var player: Dictionary = transfer_targets[i]
		if str(player.get("id","")) != player_id:
			continue
		if not TransferMarket.can_afford(budget,offer,weekly_wage,maxi(0,wage_budget-wage_bill)):
			return {"status":"Budget insufficiente"}
		if offer > club_balance:
			return {"status":"Liquidità insufficiente","message":"La società non dispone della liquidità necessaria per completare questa operazione."}
		var negotiation: Dictionary = TransferMarket.negotiate_offer(player,offer)
		if str(negotiation.get("status","")) == "Controproposta":
			var counter: int = int(negotiation.get("counter_offer",player.get("asking_price",player.get("value",0))))
			player["asking_price"] = counter
			transfer_targets[i] = player
			negotiation["message"] = "La società venditrice chiede "+_currency(counter)+". Puoi ripresentare l'offerta."
			return negotiation
		if str(negotiation.get("status","")) == "Da valutare":
			var counter: int = maxi(offer+1,int(float(player.get("asking_price",player.get("value",0)))*0.96))
			player["asking_price"] = counter
			transfer_targets[i] = player
			negotiation["status"] = "Controproposta"
			negotiation["counter_offer"] = counter
			negotiation["message"] = "Il club non accetta la cifra, ma propone un accordo a "+_currency(counter)+"."
			return negotiation
		if str(negotiation.get("status","")) == "Accettata":
			var signed: Dictionary = player.duplicate(true)
			var seller_id: String = str(player.get("seller_club_id",""))
			if squads_by_club.has(seller_id):
				var seller_squad: Array = squads_by_club[seller_id]
				for seller_index in range(seller_squad.size()-1,-1,-1):
					if str(seller_squad[seller_index].get("id","")) == player_id:
						seller_squad.remove_at(seller_index)
						break
				squads_by_club[seller_id] = seller_squad
			signed["wage"] = weekly_wage
			signed["role"] = "Nuovo acquisto"
			squad.append(signed)
			squads_by_club[str(club.id)] = squad
			budget -= offer
			club_balance -= offer
			wage_bill += weekly_wage
			_refresh_financial_projection()
			transfer_targets.remove_at(i)
			scouting_watchlist.erase(player_id)
			_add_message("Nuovo acquisto",str(signed.get("name","Il giocatore"))+" ha firmato per il club.")
			negotiation["status"] = "Trasferimento concluso"
			negotiation["message"] = str(signed.get("name","Il giocatore"))+" è ufficialmente un nuovo calciatore del club."
			return negotiation
		return negotiation
	return {"status":"Giocatore non disponibile"}

func appoint_captain(player_id: String) -> Dictionary:
	for player in squad:
		if str(player.get("id","")) == player_id:
			dressing_room["captain_id"] = player_id
			dressing_room["last_event"] = str(player.get("name","Il capitano"))+" è stato nominato capitano della squadra."
			_add_message("Nuovo capitano",str(dressing_room["last_event"]))
			return {"status":"Capitano nominato","message":str(dressing_room["last_event"])}
	return {"status":"Calciatore non trovato","message":"Il calciatore selezionato non è nella rosa."}

func set_player_squad_role(player_id: String,new_role: String) -> Dictionary:
	var valid_roles: Array[String] = ["Fondamentale","Importante","Promessa","Rotazione","Sporadico"]
	if not valid_roles.has(new_role):
		return {"status":"Ruolo non valido","message":"Il ruolo promesso non è disponibile."}
	for player in squad:
		if str(player.get("id","")) == player_id:
			player["role"] = new_role
			player["morale"] = clampi(int(player.get("morale",65))+2,20,100)
			_add_message("Ruolo in rosa aggiornato",str(player.get("name","Il calciatore"))+" ha ricevuto il ruolo: "+new_role+".")
			return {"status":"Ruolo aggiornato","message":"Ruolo concordato con "+str(player.get("name","Il calciatore"))+"."}
	return {"status":"Calciatore non trovato","message":"Il calciatore non è nella rosa."}
func give_team_talk(tone: String) -> Dictionary:
	var result: Dictionary = DressingRoom.team_talk(squad,tone,dressing_room)
	if str(result.get("status","")) == "Discorso tenuto":
		_add_message("Discorso alla squadra",str(result.get("message","")))
	return result

func start_transfer_negotiation(player_id: String,offer: int,weekly_wage: int,role: String,years: int = 3,signing_bonus: int = 0,appearance_bonus: int = 0) -> Dictionary:
	if squad.size() >= 30:
		return {"status":"Rosa completa","message":"La prima squadra ha raggiunto il limite di 30 calciatori."}
	for player in transfer_targets:
		if str(player.get("id","")) != player_id:
			continue
		var total_offer: int = offer+maxi(0,signing_bonus)
		if not TransferMarket.can_afford(budget,total_offer,weekly_wage,maxi(0,wage_budget-wage_bill)) or total_offer > club_balance:
			return {"status":"Budget insufficiente","message":"La cifra complessiva, inclusi i bonus, supera budget o liquidità disponibili."}
		var session: Dictionary = TransferNegotiations.open_session(player,offer,weekly_wage,role,years,signing_bonus,appearance_bonus)
		var response: Dictionary = TransferNegotiations.club_response(session,player,rng)
		transfer_sessions[player_id] = response.get("session",session)
		return response
	return {"status":"Giocatore non disponibile","message":"Il calciatore non è più sul mercato."}

func respond_transfer_negotiation(player_id: String,accept: bool,weekly_wage: int = -1,role: String = "",revised_offer: int = -1,contract_years: int = -1,signing_bonus: int = -1,appearance_bonus: int = -1) -> Dictionary:
	if not transfer_sessions.has(player_id):
		return {"status":"Nessuna trattativa","message":"Non esiste una trattativa aperta per questo calciatore."}
	var session: Dictionary = transfer_sessions[player_id]
	if not accept:
		transfer_sessions.erase(player_id)
		return {"status":"Trattativa interrotta","message":"Hai interrotto la trattativa."}
	var player: Dictionary = {}
	for target in transfer_targets:
		if str(target.get("id","")) == player_id:
			player = target
			break
	if player.is_empty():
		transfer_sessions.erase(player_id)
		return {"status":"Giocatore non disponibile","message":"Il calciatore non è più disponibile."}
	if revised_offer >= 0:
		session["club_offer"] = revised_offer
	if weekly_wage >= 0:
		session["weekly_wage"] = weekly_wage
	if not role.is_empty():
		session["role"] = role
	if contract_years > 0:
		session["contract_years"] = clampi(contract_years,1,5)
	if signing_bonus >= 0:
		session["signing_bonus"] = signing_bonus
	if appearance_bonus >= 0:
		session["appearance_bonus"] = appearance_bonus
	if str(session.get("stage","")) == "club":
		var club_response: Dictionary = TransferNegotiations.club_response(session,player,rng)
		transfer_sessions[player_id] = club_response.get("session",session)
		return club_response
	var total_offer: int = int(session.get("club_offer",0))+int(session.get("signing_bonus",0))
	if not TransferMarket.can_afford(budget,total_offer,int(session.get("weekly_wage",0)),maxi(0,wage_budget-wage_bill)) or total_offer > club_balance:
		return {"status":"Budget insufficiente","message":"La cifra complessiva, inclusi i bonus, supera budget o liquidità disponibili."}
	var response: Dictionary = TransferNegotiations.player_response(session,player,rng)
	session = response.get("session",session)
	if str(session.get("status","")) == "accettata":
		if squad.size() >= 30:
			return {"status":"Rosa completa","message":"La rosa ha raggiunto il limite massimo durante la trattativa."}
		var signed: Dictionary = player.duplicate(true)
		var seller_id: String = str(player.get("seller_club_id",""))
		var seller_squad: Array = squads_by_club.get(seller_id,[])
		for index in range(seller_squad.size()-1,-1,-1):
			if str(seller_squad[index].get("id","")) == player_id:
				seller_squad.remove_at(index)
				break
		squads_by_club[seller_id] = seller_squad
		var fee: int = int(session.get("club_offer",0))
		var signing_cost: int = int(session.get("signing_bonus",0))
		signed["wage"] = int(session.get("weekly_wage",0))
		signed["role"] = str(session.get("role","Importante"))
		signed["contract_years"] = clampi(int(session.get("contract_years",3)),1,5)
		signed["signing_bonus"] = signing_cost
		signed["appearance_bonus"] = int(session.get("appearance_bonus",0))
		squad.append(signed)
		squads_by_club[str(club.id)] = squad
		budget -= fee+signing_cost
		club_balance -= fee+signing_cost
		wage_bill += int(signed["wage"])
		transfer_targets.erase(player)
		scouting_watchlist.erase(player_id)
		transfer_sessions.erase(player_id)
		_refresh_financial_projection()
		_add_message("Trasferimento concluso",str(signed.get("name","Il calciatore"))+" firma dopo una trattativa in due fasi.")
		return {"status":"Trasferimento concluso","message":str(signed.get("name","Il calciatore"))+" è ufficialmente un nuovo giocatore."}
	transfer_sessions[player_id] = session
	return response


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

func set_player_development_focus(player_id: String,focus: String) -> Dictionary:
	if not DEVELOPMENT_FOCI.has(focus):
		return {"status":"Piano non valido","message":"Il piano di sviluppo selezionato non è disponibile."}
	for player in squad:
		if str(player.get("id","")) != player_id:
			continue
		if focus == "Portiere" and str(player.get("position","")) != "POR":
			return {"status":"Ruolo incompatibile","message":"Il lavoro specifico da portiere è riservato ai portieri."}
		player["development_focus"] = focus
		player["development_progress"] = float(player.get("development_progress",0.0))
		player["overall_development_xp"] = float(player.get("overall_development_xp",0.0))
		_add_message("Piano individuale aggiornato",str(player.get("name","Il calciatore"))+" seguirà il programma "+focus+".")
		return {"status":"Piano aggiornato","message":"Piano individuale di "+str(player.get("name","Il calciatore"))+" impostato su "+focus+"."}
	return {"status":"Calciatore non trovato","message":"Il calciatore non è più nella rosa."}

func _development_attribute_for_player(player: Dictionary,focus: String) -> String:
	match focus:
		"Velocità":
			return "pace"
		"Finalizzazione":
			return "shooting"
		"Regia":
			return "passing"
		"Dribbling":
			return "dribbling"
		"Difesa":
			return "defending"
		"Fisico":
			return "physical"
		"Portiere":
			return "keeping"
		_:
			var position: String = str(player.get("position",""))
			if position == "POR":
				return "keeping"
			if position in ["DC","TD","TS","CDC"]:
				return "defending"
			if position == "CC":
				return "passing"
			return "shooting"

func change_training_focus(focus: String) -> void:
	if not TRAINING_FOCI.has(focus):
		return
	# Selecting a programme schedules it for the next training week.
	# It must not grant an immediate, repeatable attribute or fitness boost.
	training_focus = focus

func train_week() -> void:
	var global_multiplier: float = 1.0
	match training_focus:
		"Recupero":
			global_multiplier = 0.45
		"Tecnica":
			global_multiplier = 1.20
		"Tattica":
			global_multiplier = 0.95
	for player in squad:
		var injury_weeks: int = int(player.get("injury_weeks",0))
		if injury_weeks > 0:
			player["injury_weeks"] = maxi(0,injury_weeks-(2 if training_focus == "Recupero" else 1))
			player["fitness"] = mini(100,int(player.get("fitness",80))+5)
			continue
		var suspension_weeks: int = int(player.get("suspension_weeks",0))
		if suspension_weeks > 0:
			player["suspension_weeks"] = maxi(0,suspension_weeks-1)
		match training_focus:
			"Recupero":
				player["fitness"] = mini(100,int(player.get("fitness",80))+9)
				player["sharpness"] = mini(100,int(player.get("sharpness",70))+1)
			"Tecnica":
				player["fitness"] = maxi(45,int(player.get("fitness",80))-1)
				player["sharpness"] = mini(100,int(player.get("sharpness",70))+4)
			"Tattica":
				player["fitness"] = mini(100,int(player.get("fitness",80))+2)
				player["sharpness"] = mini(100,int(player.get("sharpness",70))+1)
				player["morale"] = mini(100,int(player.get("morale",65))+2)
			_:
				player["fitness"] = mini(100,int(player.get("fitness",80))+4)
				player["sharpness"] = mini(100,int(player.get("sharpness",70))+2)
		var focus: String = str(player.get("development_focus","Equilibrato"))
		if not DEVELOPMENT_FOCI.has(focus):
			focus = "Equilibrato"
			player["development_focus"] = focus
		var potential: int = int(player.get("potential",int(player.get("overall",60))))
		var overall: int = int(player.get("overall",60))
		var age: int = int(player.get("age",25))
		if overall >= potential or age >= 36:
			continue
		var age_factor: float = 1.55 if age <= 20 else 1.25 if age <= 23 else 0.85 if age <= 27 else 0.55 if age <= 30 else 0.25
		var potential_gap_factor: float = clampf(float(potential-overall)/15.0,0.25,1.0)
		var facility_factor: float = 0.85+float(clampi(facility_level,1,5))*0.08
		var training_gain: float = 8.0*age_factor*potential_gap_factor*facility_factor*global_multiplier
		var attributes: Dictionary = player.get("attributes",{})
		var target_attribute: String = _development_attribute_for_player(player,focus)
		var target_value: int = int(attributes.get(target_attribute,0))
		if target_value < 99:
			var progress: float = float(player.get("development_progress",0.0))+training_gain
			if progress >= 100.0:
				attributes[target_attribute] = mini(99,target_value+1)
				progress -= 100.0
				_add_message("Progressi individuali",str(player.get("name","Un calciatore"))+" ha migliorato "+target_attribute+".")
			player["development_progress"] = clampf(progress,0.0,99.99)
			player["attributes"] = attributes
		var overall_xp: float = float(player.get("overall_development_xp",0.0))+training_gain*0.48
		if overall_xp >= 250.0 and overall < potential:
			player["overall"] = mini(potential,overall+1)
			overall_xp -= 250.0
			player["value"] = int(float(player.get("value",0))*1.12)
			_add_message("Crescita del calciatore",str(player.get("name","Un calciatore"))+" è salito a GEN "+str(player.get("overall",overall+1))+".")
		player["overall_development_xp"] = clampf(overall_xp,0.0,249.99)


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
		"transfer_targets":transfer_targets,"scouting_watchlist":scouting_watchlist,"academy_candidates":academy_candidates,"inbox":inbox,"history":history,
		"current_match":current_match,"last_result":last_result,"dressing_room":dressing_room,"transfer_sessions":transfer_sessions,"opponent_reports":opponent_reports,"last_playoff":last_playoff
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
	scouting_watchlist = data.get("scouting_watchlist",[])
	_prune_scouting_watchlist()
	academy_candidates = data.get("academy_candidates",[])
	inbox = data.get("inbox",[])
	history = data.get("history",[])
	current_match = data.get("current_match",{})
	last_result = data.get("last_result",{})
	dressing_room = data.get("dressing_room",DressingRoom.create_state(squad))
	transfer_sessions = data.get("transfer_sessions",{})
	opponent_reports = data.get("opponent_reports",[])
	last_playoff = data.get("last_playoff",{})
	return true

func _add_message(title: String,body: String) -> void:
	inbox.push_front({"title":title,"body":body,"date":"Settimana "+str(week),"read":false})
