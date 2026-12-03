extends RefCounted
class_name OpponentAI

const FORMATIONS := ["4-2-3-1","4-3-3","4-4-2","3-5-2","4-1-4-1","3-4-3"]
const MENTALITIES := ["Difensiva","Equilibrata","Offensiva","Pressing alto"]
const STYLES := ["Contropiede","Possesso","Pressing alto","Ampiezza","Transizioni rapide"]

static func prepare(opponent: Dictionary, squad: Array, user_tactics: Dictionary, is_home: bool, recent_form: int, rng: RandomNumberGenerator) -> Dictionary:
	var rating := int(opponent.get("rating",65))
	var opponent_attack := _unit_strength(squad, ["ATT","AD","AS","CC"])
	var opponent_defence := _unit_strength(squad, ["POR","DC","TD","TS","CDC"])
	var user_style := str(user_tactics.get("style","Possesso"))
	var user_mentality := str(user_tactics.get("mentality","Equilibrata"))
	var formation := "4-2-3-1"
	var style := "Equilibrata"
	var mentality := "Equilibrata"
	if user_style == "Possesso":
		style = "Contropiede"
	elif user_style == "Contropiede":
		style = "Possesso"
	elif user_style == "Gioco diretto":
		style = "Pressing alto"
	else:
		style = "Ampiezza"
	if user_mentality in ["Offensiva","Pressing alto"]:
		mentality = "Difensiva"
	elif rating >= 82 and opponent_attack >= opponent_defence:
		mentality = "Offensiva"
	elif rating <= 65 and not is_home:
		mentality = "Difensiva"
	elif recent_form >= 3:
		mentality = "Offensiva"
	else:
		mentality = "Equilibrata"
	if opponent_defence > opponent_attack + 5:
		formation = "3-5-2" if rng.randf() < 0.5 else "4-1-4-1"
	elif opponent_attack > opponent_defence + 7:
		formation = "4-3-3" if rng.randf() < 0.6 else "3-4-3"
	elif user_style == "Possesso":
		formation = "4-4-2"
		var average_morale: float = _average_attribute(squad,"morale",65.0)
	var average_fitness: float = _average_attribute(squad,"fitness",80.0)
	var chemistry: int = clampi(int(round(average_morale*0.72+average_fitness*0.10+rating*0.18)),30,95)
	var cohesion: int = clampi(int(round(52.0+(rating-65.0)*0.45+(average_morale-65.0)*0.25)),25,92)
	return {"formation":formation,"mentality":mentality,"style":style,"pressing":"alto" if mentality == "Pressing alto" else "medio","opponent_plan":"Adattamento a "+user_style,"strength_attack":opponent_attack,"strength_defence":opponent_defence,"chemistry":chemistry,"cohesion":cohesion}

static func _unit_strength(squad: Array, positions: Array) -> float:
	var total := 0.0
	var count := 0
	for player in squad:
		if positions.has(str(player.get("position",""))):
			total += float(player.get("overall",60))
			count += 1
	return total / float(maxi(1,count))

static func _average_attribute(squad: Array,key: String,default_value: float) -> float:
	if squad.is_empty():
		return default_value
	var total: float = 0.0
	for player in squad:
		total += float(player.get(key,default_value))
	return total/float(squad.size())
