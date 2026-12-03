extends RefCounted
class_name FootballDatabase

const GENERATED_DATABASE_PATH := "res://data/generated/current_rosters.json"
static var _external_database_cache: Dictionary = {}
static var _external_database_loaded: bool = false

const PLAYER_PERSONALITIES := ["Leader","Professionista","Ambizioso","Riservato","Carismatico","Impulsivo"]

const LEAGUES := {
	"ITA": {"name":"Serie A","country":"Italia","teams":20,"tier":1},
	"ITA2": {"name":"Serie B","country":"Italia","teams":20,"tier":2,"parent":"ITA"},
	"ENG": {"name":"Premier League","country":"Inghilterra","teams":20,"tier":1},
	"ENG2": {"name":"Championship","country":"Inghilterra","teams":24,"tier":2,"parent":"ENG"},
	"ESP": {"name":"LaLiga","country":"Spagna","teams":20,"tier":1},
	"ESP2": {"name":"LaLiga 2","country":"Spagna","teams":22,"tier":2,"parent":"ESP"},
	"GER": {"name":"Bundesliga","country":"Germania","teams":18,"tier":1},
	"GER2": {"name":"2. Bundesliga","country":"Germania","teams":18,"tier":2,"parent":"GER"},
	"FRA": {"name":"Ligue 1","country":"Francia","teams":18,"tier":1},
	"FRA2": {"name":"Ligue 2","country":"Francia","teams":18,"tier":2,"parent":"FRA"}
}

# Real club names, cities and brand colours. Crests are drawn in-game unless users install their own assets.
const CLUB_ROWS := [
	"ITA|inter|Inter|INT|Milano|89|#0756A5|#111827","ITA|milan|Milan|MIL|Milano|86|#B51228|#151515","ITA|juventus|Juventus|JUV|Torino|87|#E8E8E8|#151515","ITA|napoli|Napoli|NAP|Napoli|85|#1688D4|#FFFFFF","ITA|roma|Roma|ROM|Roma|83|#8E1B2B|#E9B949","ITA|lazio|Lazio|LAZ|Roma|81|#8CC9EB|#FFFFFF","ITA|atalanta|Atalanta|ATA|Bergamo|82|#1764AA|#111111","ITA|bologna|Bologna|BOL|Bologna|79|#A71930|#1C2637","ITA|fiorentina|Fiorentina|FIO|Firenze|78|#593B91|#FFFFFF","ITA|torino|Torino|TOR|Torino|76|#7A1E2C|#FFFFFF","ITA|udinese|Udinese|UDI|Udine|73|#111111|#FFFFFF","ITA|genoa|Genoa|GEN|Genova|73|#B71C32|#1C345B","ITA|parma|Parma|PAR|Parma|72|#F5C928|#173B78","ITA|cagliari|Cagliari|CAG|Cagliari|70|#B51F38|#17345D","ITA|sassuolo|Sassuolo|SAS|Sassuolo|71|#16834A|#111111","ITA|como|Como|COM|Como|74|#5AA8D8|#FFFFFF","ITA|lecce|Lecce|LEC|Lecce|69|#F0B72F|#C52135","ITA|verona|Verona|VER|Verona|69|#F5C72E|#142A53","ITA|monza|Monza|MON|Monza|70|#D51D32|#FFFFFF","ITA|empoli|Empoli|EMP|Empoli|67|#1C65B4|#FFFFFF",
	"ENG|mancity|Manchester City|MCI|Manchester|91|#6CABDD|#FFFFFF","ENG|arsenal|Arsenal|ARS|Londra|89|#D71920|#FFFFFF","ENG|liverpool|Liverpool|LIV|Liverpool|89|#C8102E|#F6EB61","ENG|manutd|Manchester United|MUN|Manchester|86|#DA291C|#FBE122","ENG|chelsea|Chelsea|CHE|Londra|84|#034694|#FFFFFF","ENG|tottenham|Tottenham|TOT|Londra|82|#132257|#FFFFFF","ENG|newcastle|Newcastle United|NEW|Newcastle|83|#171717|#FFFFFF","ENG|astonvilla|Aston Villa|AVL|Birmingham|82|#7A263A|#95BFE5","ENG|brighton|Brighton|BHA|Brighton|79|#0057B8|#FFFFFF","ENG|westham|West Ham|WHU|Londra|78|#7A263A|#F3D1A5","ENG|everton|Everton|EVE|Liverpool|76|#003399|#FFFFFF","ENG|nottingham|Nottingham Forest|NFO|Nottingham|77|#DD0000|#FFFFFF","ENG|crystalpalace|Crystal Palace|CRY|Londra|76|#1B458F|#C41230","ENG|fulham|Fulham|FUL|Londra|75|#FFFFFF|#111111","ENG|brentford|Brentford|BRE|Londra|75|#E30613|#FFFFFF","ENG|bournemouth|Bournemouth|BOU|Bournemouth|74|#D71920|#111111","ENG|wolves|Wolverhampton|WOL|Wolverhampton|74|#FDB913|#111111","ENG|leeds|Leeds United|LEE|Leeds|73|#FFFFFF|#1D428A","ENG|burnley|Burnley|BUR|Burnley|70|#6C1D45|#99D6EA","ENG|southampton|Southampton|SOU|Southampton|70|#D71920|#FFFFFF",
	"ESP|realmadrid|Real Madrid|RMA|Madrid|92|#FFFFFF|#D6B45A","ESP|barcelona|Barcelona|FCB|Barcellona|90|#A50044|#004D98","ESP|atletico|Atletico Madrid|ATM|Madrid|87|#CB3524|#FFFFFF","ESP|athletic|Athletic Club|ATH|Bilbao|82|#EE2523|#FFFFFF","ESP|sociedad|Real Sociedad|RSO|San Sebastian|81|#0067B1|#FFFFFF","ESP|villarreal|Villarreal|VIL|Villarreal|81|#FBEA28|#005187","ESP|betis|Real Betis|BET|Siviglia|80|#16804A|#FFFFFF","ESP|sevilla|Sevilla|SEV|Siviglia|80|#FFFFFF|#D71920","ESP|valencia|Valencia|VAL|Valencia|78|#FFFFFF|#F5A623","ESP|girona|Girona|GIR|Girona|77|#D71920|#FFFFFF","ESP|celta|Celta Vigo|CEL|Vigo|75|#8AC3E8|#FFFFFF","ESP|osasuna|Osasuna|OSA|Pamplona|75|#C8102E|#13294B","ESP|mallorca|Mallorca|MLL|Palma|74|#E30613|#111111","ESP|getafe|Getafe|GET|Getafe|73|#00529F|#FFFFFF","ESP|espanyol|Espanyol|ESP|Barcellona|73|#007FC8|#FFFFFF","ESP|alaves|Alaves|ALA|Vitoria|72|#0066A1|#FFFFFF","ESP|rayo|Rayo Vallecano|RAY|Madrid|73|#E30613|#FFFFFF","ESP|laspalmas|Las Palmas|LPA|Las Palmas|71|#FDD835|#007A3D","ESP|leganes|Leganes|LEG|Leganes|69|#168B56|#FFFFFF","ESP|valladolid|Real Valladolid|VLL|Valladolid|70|#5B2C83|#FFFFFF",
	"GER|bayern|Bayern Monaco|BAY|Monaco|92|#DC052D|#FFFFFF","GER|dortmund|Borussia Dortmund|BVB|Dortmund|86|#FDE100|#111111","GER|leverkusen|Bayer Leverkusen|B04|Leverkusen|87|#E32219|#111111","GER|leipzig|RB Lipsia|RBL|Lipsia|84|#D5001C|#FFFFFF","GER|frankfurt|Eintracht Francoforte|SGE|Francoforte|81|#E1000F|#111111","GER|stuttgart|Stoccarda|VFB|Stoccarda|82|#E32219|#FFFFFF","GER|freiburg|Friburgo|SCF|Friburgo|78|#D71920|#111111","GER|wolfsburg|Wolfsburg|WOB|Wolfsburg|77|#65B32E|#FFFFFF","GER|hoffenheim|Hoffenheim|TSG|Sinsheim|76|#1961A5|#FFFFFF","GER|gladbach|Borussia Monchengladbach|BMG|Monchengladbach|77|#000000|#FFFFFF","GER|mainz|Mainz 05|M05|Magonza|74|#C3142E|#FFFFFF","GER|augsburg|Augusta|FCA|Augusta|73|#BA0C2F|#FFFFFF","GER|unionberlin|Union Berlino|FCU|Berlino|74|#E30613|#FFFFFF","GER|werder|Werder Brema|SVW|Brema|75|#00815A|#FFFFFF","GER|koln|Colonia|KOE|Colonia|72|#ED1C24|#FFFFFF","GER|hamburg|Amburgo|HSV|Amburgo|73|#005CA9|#FFFFFF","GER|schalke|Schalke 04|S04|Gelsenkirchen|71|#004D9D|#FFFFFF","GER|heidenheim|Heidenheim|FCH|Heidenheim|70|#D71920|#00529B",
	"FRA|psg|Paris Saint-Germain|PSG|Parigi|91|#004170|#DA291C","FRA|marseille|Olympique Marsiglia|OM|Marsiglia|83|#FFFFFF|#2FAEE0","FRA|monaco|Monaco|ASM|Monaco|82|#E30613|#FFFFFF","FRA|lille|Lille|LOSC|Lilla|81|#E31B23|#00529B","FRA|lyon|Olympique Lione|OL|Lione|80|#FFFFFF|#1A3C8B","FRA|nice|Nizza|OGC|Nizza|78|#E30613|#111111","FRA|rennes|Rennes|REN|Rennes|79|#E30613|#111111","FRA|lens|Lens|RCL|Lens|79|#D71920|#FBE122","FRA|strasbourg|Strasburgo|RCSA|Strasburgo|76|#67B2E8|#FFFFFF","FRA|nantes|Nantes|NAN|Nantes|74|#FEDD00|#16834A","FRA|toulouse|Tolosa|TFC|Tolosa|74|#512B8A|#FFFFFF","FRA|montpellier|Montpellier|MHSC|Montpellier|73|#F36C21|#00529B","FRA|reims|Reims|SDR|Reims|74|#E30613|#FFFFFF","FRA|auxerre|Auxerre|AJA|Auxerre|71|#FFFFFF|#00529B","FRA|lorient|Lorient|FCL|Lorient|72|#F36C21|#111111","FRA|angers|Angers|SCO|Angers|70|#111111|#FFFFFF","FRA|lehavre|Le Havre|HAC|Le Havre|70|#00529B|#111111","FRA|metz|Metz|FCM|Metz|69|#8B1E3F|#FFFFFF"
]

const STAR_PLAYERS := {
	"inter":[["Yann Sommer","POR",84,37,"Svizzera"],["Alessandro Bastoni","DC",88,27,"Italia"],["Federico Dimarco","TS",87,28,"Italia"],["Nicolò Barella","CC",88,29,"Italia"],["Hakan Çalhanoğlu","CDC",87,32,"Turchia"],["Lautaro Martínez","ATT",90,29,"Argentina"],["Marcus Thuram","ATT",87,29,"Francia"],["Denzel Dumfries","TD",84,30,"Paesi Bassi"]],
	"milan":[["Mike Maignan","POR",87,31,"Francia"],["Fikayo Tomori","DC",82,28,"Inghilterra"],["Theo Hernández","TS",87,29,"Francia"],["Rafael Leão","AS",88,27,"Portogallo"],["Christian Pulisic","AD",85,28,"USA"],["Tijjani Reijnders","CC",85,28,"Paesi Bassi"]],
	"juventus":[["Michele Di Gregorio","POR",83,29,"Italia"],["Bremer","DC",86,29,"Brasile"],["Andrea Cambiaso","TD",82,26,"Italia"],["Manuel Locatelli","CDC",83,28,"Italia"],["Kenan Yıldız","AS",87,21,"Turchia"],["Dušan Vlahović","ATT",85,26,"Serbia"]],
	"napoli":[["Alex Meret","POR",83,29,"Italia"],["Giovanni Di Lorenzo","TD",84,33,"Italia"],["Alessandro Buongiorno","DC",84,27,"Italia"],["Stanislav Lobotka","CDC",86,31,"Slovacchia"],["Scott McTominay","CC",85,29,"Scozia"],["Romelu Lukaku","ATT",84,33,"Belgio"]],
	"mancity":[["Ederson","POR",86,33,"Brasile"],["Rúben Dias","DC",88,29,"Portogallo"],["Rodri","CDC",91,30,"Spagna"],["Phil Foden","CC",89,26,"Inghilterra"],["Erling Haaland","ATT",93,26,"Norvegia"],["Jérémy Doku","AS",85,24,"Belgio"]],
	"arsenal":[["David Raya","POR",87,31,"Spagna"],["William Saliba","DC",89,25,"Francia"],["Declan Rice","CDC",89,27,"Inghilterra"],["Martin Ødegaard","CC",89,27,"Norvegia"],["Bukayo Saka","AD",90,25,"Inghilterra"],["Gabriel Martinelli","AS",85,25,"Brasile"]],
	"liverpool":[["Alisson","POR",89,34,"Brasile"],["Virgil van Dijk","DC",88,35,"Paesi Bassi"],["Trent Alexander-Arnold","TD",88,28,"Inghilterra"],["Alexis Mac Allister","CC",87,27,"Argentina"],["Mohamed Salah","AD",89,34,"Egitto"],["Florian Wirtz","CC",90,23,"Germania"]],
	"realmadrid":[["Thibaut Courtois","POR",90,34,"Belgio"],["Antonio Rüdiger","DC",87,33,"Germania"],["Jude Bellingham","CC",92,23,"Inghilterra"],["Federico Valverde","CC",89,28,"Uruguay"],["Vinícius Júnior","AS",92,26,"Brasile"],["Kylian Mbappé","ATT",94,27,"Francia"]],
	"barcelona":[["Marc-André ter Stegen","POR",86,34,"Germania"],["Ronald Araújo","DC",86,27,"Uruguay"],["Pedri","CC",91,23,"Spagna"],["Gavi","CC",86,22,"Spagna"],["Lamine Yamal","AD",93,19,"Spagna"],["Robert Lewandowski","ATT",87,38,"Polonia"]],
	"bayern":[["Manuel Neuer","POR",85,40,"Germania"],["Dayot Upamecano","DC",85,27,"Francia"],["Joshua Kimmich","CDC",89,31,"Germania"],["Jamal Musiala","CC",91,23,"Germania"],["Michael Olise","AD",88,24,"Francia"],["Harry Kane","ATT",92,33,"Inghilterra"]],
	"psg":[["Gianluigi Donnarumma","POR",88,27,"Italia"],["Marquinhos","DC",87,32,"Brasile"],["Achraf Hakimi","TD",88,27,"Marocco"],["Vitinha","CC",88,26,"Portogallo"],["Ousmane Dembélé","AD",89,29,"Francia"],["Désiré Doué","AS",86,21,"Francia"]]
}

const FIRST_NAMES := ["Luca","Marco","Andrea","Matteo","Alessandro","Davide","Lorenzo","Riccardo","Nicolò","Gabriele","Tommaso","Filippo","Gabriel","Lucas","Hugo","Noah","Ethan","Daniel","Alex","Mateo","Iker","Sergio","Jules","Theo","Adrien","Felix","Leon","Jonas","Milan","Rayan"]
const LAST_NAMES := ["Rossi","Bianchi","Conti","Marino","Costa","Ricci","Gallo","Moretti","Romano","Greco","Ferrari","Esposito","Silva","Santos","Garcia","Martinez","Lopez","Dubois","Martin","Bernard","Muller","Schneider","Weber","Kowalski","Petrov","Novak","Andersen","Taylor","Walker","Brown"]
const POSITIONS := ["POR","TD","DC","DC","TS","CDC","CC","CC","AD","ATT","AS","ATT","CC","DC","POR","TD","TS","CDC","ATT","AS","CC","DC"]

static func leagues() -> Array:
	var result: Array = []
	for league_id in LEAGUES.keys():
		var entry: Dictionary = LEAGUES[league_id].duplicate(true)
		entry["id"] = league_id
		result.append(entry)
	return result

static func load_generated_database() -> Dictionary:
	if not _external_database_loaded:
		_external_database_loaded = true
		if FileAccess.file_exists(GENERATED_DATABASE_PATH):
			var file := FileAccess.open(GENERATED_DATABASE_PATH,FileAccess.READ)
			if file != null:
				var parsed: Variant = JSON.parse_string(file.get_as_text())
				file.close()
				if parsed is Dictionary:
					_external_database_cache = parsed
	return _external_database_cache

static func all_clubs() -> Array:
	var generated: Dictionary = load_generated_database()
	if generated.has("clubs") and generated.clubs is Array and not generated.clubs.is_empty():
		return generated.clubs
	var result: Array = []
	for row in CLUB_ROWS:
		var p: PackedStringArray = row.split("|")
		result.append({"league_id":p[0],"id":p[1],"name":p[2],"short":p[3],"city":p[4],"rating":int(p[5]),"primary":p[6],"secondary":p[7],"budget":int((int(p[5])-55)*950000),"stadium":p[4]+" Arena"})
	return result

static func clubs_for_league(league_id: String) -> Array:
	var result: Array = []
	for club in all_clubs():
		if str(club.league_id) == league_id:
			result.append(club)
	return result

static func club_by_id(club_id: String) -> Dictionary:
	for club in all_clubs():
		if str(club.id) == club_id:
			return club
	return {}

static func create_squad(club: Dictionary, rng: RandomNumberGenerator, external_roster: Array = []) -> Array:
	var squad: Array = []
	var stars: Array = STAR_PLAYERS.get(str(club.id), [])
	var position_counts: Dictionary = {"DF":0,"MF":0,"FW":0}
	if not external_roster.is_empty():
		for i in range(22):
			var player: Dictionary
			if i < external_roster.size():
				var source: Dictionary = external_roster[i]
				var source_name: String = str(source.get("name",""))
				var source_position: String = _position_from_group(str(source.get("position","")),position_counts,i)
				var source_age: Variant = source.get("age",null)
				var age: int = int(source_age) if source_age != null else rng.randi_range(19,31)
				var nationality: String = str(source.get("nationality",""))
				var overall: int = clampi(int(club.get("rating",70))+rng.randi_range(-15,4),52,91)
				for known in stars:
					if str(known[0]).to_lower() == source_name.to_lower():
						overall = int(known[2])
						if source_age == null:
							age = int(known[3])
						if nationality.is_empty():
							nationality = str(known[4])
						break
				player = _make_player(str(club.id),i,source_name,source_position,overall,age,nationality,rng,true)
				player["number"] = int(source.get("shirt_number",i+1)) if int(source.get("shirt_number",0)) > 0 else i+1
				player["player_qid"] = str(source.get("player_qid",""))
				player["portrait_path"] = str(source.get("portrait_path",""))
				player["source_roster"] = "OpenFootballBase 2026/27"
				player["age_estimated"] = source_age == null
			else:
				player = _generate_depth_player(club,rng,i)
			squad.append(player)
		return squad
	for i in range(22):
		# Without an attested 2026/27 squad, never reuse an old star roster:
		# generated players are safer than silently assigning real players to
		# clubs they may have left in the current season.
		var player: Dictionary = _generate_depth_player(club,rng,i)
		squad.append(player)
	return squad

static func generate_youth_player(club: Dictionary,rng: RandomNumberGenerator,index: int) -> Dictionary:
	return _generate_depth_player(club,rng,index+11)

static func _generate_depth_player(club: Dictionary, rng: RandomNumberGenerator, index: int) -> Dictionary:
	var first: String = FIRST_NAMES[rng.randi_range(0,FIRST_NAMES.size()-1)]
	var last: String = LAST_NAMES[rng.randi_range(0,LAST_NAMES.size()-1)]
	var age: int = rng.randi_range(18,33)
	var overall: int = clampi(int(club.get("rating",70))+rng.randi_range(-14,3),54,87)
	return _make_player(str(club.id),index,first+" "+last,POSITIONS[index % POSITIONS.size()],overall,age,"",rng,false)

static func _position_from_group(group: String, counts: Dictionary, index: int) -> String:
	if group == "GK":
		return "POR"
	if group == "DF":
		var defenders: Array[String] = ["DC","DC","TD","TS"]
		var value: String = defenders[int(counts.DF)%defenders.size()]
		counts.DF = int(counts.DF)+1
		return value
	if group == "MF":
		var midfielders: Array[String] = ["CC","CDC","CC"]
		var value: String = midfielders[int(counts.MF)%midfielders.size()]
		counts.MF = int(counts.MF)+1
		return value
	if group == "FW":
		var forwards: Array[String] = ["ATT","AS","AD"]
		var value: String = forwards[int(counts.FW)%forwards.size()]
		counts.FW = int(counts.FW)+1
		return value
	return POSITIONS[index % POSITIONS.size()]

static func _make_player(club_id: String, index: int, player_name: String, position: String, overall: int, age: int, country: String, rng: RandomNumberGenerator, real_seed: bool) -> Dictionary:
	var potential: int = clampi(overall + (rng.randi_range(1,13) if age < 23 else rng.randi_range(-1,5)),overall,95)
	var value: int = int(pow(maxf(10.0,float(overall-35)),2.45)*850.0*(1.0+maxf(0.0,float(25-age))*0.025))
	var attributes: Dictionary = {
		"pace":clampi(overall+rng.randi_range(-12,11),28,99),
		"shooting":clampi(overall+rng.randi_range(-13,10),25,99),
		"passing":clampi(overall+rng.randi_range(-10,10),30,99),
		"dribbling":clampi(overall+rng.randi_range(-12,12),25,99),
		"defending":clampi(overall+rng.randi_range(-14,12),20,99),
		"physical":clampi(overall+rng.randi_range(-10,12),30,99),
		"keeping":clampi(overall+rng.randi_range(-25,12),10,99)
	}
	if position == "POR":
		attributes.keeping = clampi(overall+rng.randi_range(-5,12),30,99)
		attributes.defending = clampi(overall+rng.randi_range(-22,-7),20,85)
		attributes.shooting = clampi(overall+rng.randi_range(-42,-25),5,50)
	else:
		attributes.keeping = rng.randi_range(5,20)
	if position in ["DC","TD","TS","CDC"]:
		attributes.defending = clampi(overall+rng.randi_range(1,13),30,99)
	if position in ["AD","AS","ATT"]:
		attributes.pace = clampi(overall+rng.randi_range(2,15),35,99)
		attributes.shooting = clampi(overall+rng.randi_range(-2,14),30,99)
	return {"id":club_id+"_p"+str(index)+"_"+str(rng.randi_range(1000,9999)),"name":player_name,"position":position,"overall":overall,"potential":potential,"age":age,"country":country,"value":value,"wage":int(maxf(1200.0,float(overall*overall)*10.0)),"contract_years":rng.randi_range(1,4),"morale":rng.randi_range(65,92),"fitness":rng.randi_range(85,100),"sharpness":rng.randi_range(60,90),"attributes":attributes,"number":index+1,"role":"Importante" if overall>=83 else "Rotazione","personality":PLAYER_PERSONALITIES[rng.randi_range(0,PLAYER_PERSONALITIES.size()-1)],"real_seed":real_seed,"appearances":0,"goals":0,"assists":0}

static func position_group(position: String) -> String:
	if position == "POR":
		return "Portieri"
	if position in ["DC","TD","TS"]:
		return "Difensori"
	if position in ["CDC","CC"]:
		return "Centrocampisti"
	return "Attaccanti"
