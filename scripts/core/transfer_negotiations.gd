extends RefCounted
class_name TransferNegotiations

static func open_session(player: Dictionary, offer: int, wage: int, role: String, years: int = 3, signing_bonus: int = 0, appearance_bonus: int = 0) -> Dictionary:
	var asking := int(player.get("asking_price",player.get("value",0)))
	var expected_wage := int(player.get("wage",0))
	return {"player_id":str(player.get("id","")),"stage":"club","round":1,"club_offer":offer,"asking_price":asking,"weekly_wage":wage,"expected_wage":expected_wage,"role":role,"contract_years":clampi(years,1,5),"signing_bonus":maxi(0,signing_bonus),"appearance_bonus":maxi(0,appearance_bonus),"bonus":0,"status":"in_corso","history":[{"stage":"club","offer":offer,"asking":asking}]}

static func club_response(session: Dictionary, player: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var asking := int(session.get("asking_price",player.get("value",0)))
	var offer := int(session.get("club_offer",0))
	var trust := float(player.get("seller_trust",0.5))
	var threshold := float(asking)*(0.88+trust*0.08)
	if offer >= asking:
		session["stage"] = "player"
		return {"status":"Accordo tra club","message":"I club hanno raggiunto un'intesa. Ora devi convincere il calciatore.","session":session}
	if offer >= int(threshold):
		var counter := int(maxf(float(offer+1),float(asking)*rng.randf_range(0.96,1.05)))
		session["asking_price"] = counter
		session["round"] = int(session.get("round",1))+1
		session["history"].append({"stage":"club_counter","offer":offer,"counter":counter})
		return {"status":"Controproposta","counter_offer":counter,"message":"Il club venditore rilancia a € "+str(counter)+".","session":session}
	return {"status":"Rifiutata","message":"L'offerta è troppo distante dalle richieste del club.","session":session}

static func player_response(session: Dictionary, player: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var wage := int(session.get("weekly_wage",0))
	var expected := int(session.get("expected_wage",player.get("wage",0)))
	var role := str(session.get("role","Rotazione"))
	var role_score := 0.08 if role in ["Fondamentale","Importante"] else -0.06 if role in ["Turnover","Sporadico"] else 0.0
	var wage_score := float(wage-expected)/float(maxi(1,expected))
	var morale_score := (float(player.get("morale",65))-65.0)*0.002
	var years: int = int(session.get("contract_years",3))
	var signing_bonus: int = int(session.get("signing_bonus",0))
	var appearance_bonus: int = int(session.get("appearance_bonus",0))
	var bonus_score: float = minf(0.10,float(signing_bonus)/float(maxi(1,expected*6)))+minf(0.04,float(appearance_bonus)/float(maxi(1,expected*2)))
	var term_score: float = 0.025 if years >= 3 and years <= 4 else -0.025 if years <= 1 else 0.0
	var score := wage_score+role_score+morale_score+bonus_score+term_score+rng.randf_range(-0.08,0.08)
	if score >= 0.02:
		session["stage"] = "completed"
		session["status"] = "accettata"
		session["history"].append({"stage":"player_accept","wage":wage,"role":role,"years":years,"signing_bonus":signing_bonus,"appearance_bonus":appearance_bonus})
		return {"status":"Accettata","message":str(player.get("name","Il calciatore"))+" ha accettato stipendio, durata del contratto, ruolo e bonus.","session":session}
	var counter_wage := int(maxi(wage+1,round(float(expected)*rng.randf_range(1.04,1.18))))
	session["weekly_wage"] = counter_wage
	if signing_bonus <= 0:
		session["signing_bonus"] = int(maxi(0,expected*4))
	if years < 3:
		session["contract_years"] = 3
	if role in ["Turnover","Sporadico"]:
		session["role"] = "Rotazione"
	session["round"] = int(session.get("round",1))+1
	session["history"].append({"stage":"player_counter","wage":wage,"counter_wage":counter_wage,"requested_bonus":session.get("signing_bonus",0),"requested_years":session.get("contract_years",3),"requested_role":session.get("role","")})
	return {"status":"Richiesta del giocatore","counter_wage":counter_wage,"message":"Il giocatore rilancia su stipendio, durata, bonus e ruolo nella squadra.","session":session}
