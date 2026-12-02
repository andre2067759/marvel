extends RefCounted
class_name TransferMarket

static func generate_targets(all_squads: Dictionary, user_club_id: String, rng: RandomNumberGenerator, count: int = 28) -> Array:
	var pool: Array = []
	for club_id in all_squads.keys():
		if str(club_id) == user_club_id:
			continue
		for player in all_squads[club_id]:
			if int(player.get("overall",0)) >= 68:
				var copy: Dictionary = player.duplicate(true)
				copy["seller_club_id"] = str(club_id)
				copy["asking_price"] = int(float(copy.value)*rng.randf_range(1.08,1.42))
				copy["listed"] = rng.randf() > 0.58
				pool.append(copy)
	pool.shuffle()
	var result: Array = []
	for i in range(mini(count,pool.size())):
		result.append(pool[i])
	return result

static func negotiate_offer(player: Dictionary, offer: int) -> Dictionary:
	var asking: int = int(player.get("asking_price",player.get("value",0)))
	var response: String = "Rifiutata"
	var counter: int = 0
	if offer >= asking:
		response = "Accettata"
	elif offer >= int(float(asking)*0.88):
		response = "Controproposta"
		counter = int(float(asking)*1.04)
	elif offer >= int(float(asking)*0.72):
		response = "Da valutare"
	return {"status":response,"counter_offer":counter,"offer":offer,"asking_price":asking}

static func can_afford(club_budget: int, offer: int, wage: int, wage_budget: int) -> bool:
	return offer >= 0 and offer <= club_budget and wage <= wage_budget
