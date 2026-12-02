extends Control
class_name FootballPitch

var home_name: String = "CASA"
var away_name: String = "OSPITI"
var home_score: int = 0
var away_score: int = 0
var minute: int = 0
var home_colour: Color = Color("#20A56B")
var away_colour: Color = Color("#E6E9EE")
var lineup_players: Array = []
var lineup_formation: String = "4-3-3"
var lineup_club_name: String = "CLUB"

func set_lineup(players: Array,formation: String,club_name: String,club_colour: Color) -> void:
	lineup_players = players.duplicate()
	lineup_formation = formation
	lineup_club_name = club_name
	home_name = club_name
	home_colour = club_colour
	queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(700,390)
	queue_redraw()

func set_match_data(match_data: Dictionary) -> void:
	home_name = str(match_data.get("home",{}).get("short","CASA"))
	away_name = str(match_data.get("away",{}).get("short","OSP"))
	home_score = int(match_data.get("home_goals",0))
	away_score = int(match_data.get("away_goals",0))
	minute = int(match_data.get("minute",0))
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2(8,8),size-Vector2(16,16))
	draw_rect(rect,Color("#12623E"),true)
	var stripe_width: float = rect.size.x/12.0
	for i in range(12):
		if i%2 == 0:
			draw_rect(Rect2(rect.position.x+i*stripe_width,rect.position.y,stripe_width,rect.size.y),Color("#16764A"),true)
	var line := Color(0.88,0.96,0.91,0.85)
	draw_rect(rect,line,false,2.0)
	draw_line(Vector2(rect.get_center().x,rect.position.y),Vector2(rect.get_center().x,rect.end.y),line,2.0)
	draw_arc(rect.get_center(),rect.size.y*0.17,0.0,TAU,48,line,2.0)
	draw_circle(rect.get_center(),3.0,line)
	var box_w: float = rect.size.x*0.16
	var box_h: float = rect.size.y*0.54
	draw_rect(Rect2(rect.position.x,rect.get_center().y-box_h/2.0,box_w,box_h),line,false,2.0)
	draw_rect(Rect2(rect.end.x-box_w,rect.get_center().y-box_h/2.0,box_w,box_h),line,false,2.0)
	draw_string(ThemeDB.fallback_font,Vector2(rect.position.x+14,rect.position.y+26),home_name,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(rect.end.x-100,rect.position.y+26),away_name,HORIZONTAL_ALIGNMENT_RIGHT,-1,15,Color.WHITE)
	if lineup_players.size() >= 11:
		_draw_lineup(rect)
	else:
		_draw_team_markers(rect,true)
	_draw_team_markers(rect,false)
	var ball := Vector2(rect.get_center().x+sin(float(minute)*0.31)*rect.size.x*0.22,rect.get_center().y+cos(float(minute)*0.23)*rect.size.y*0.18)
	draw_circle(ball,5.0,Color.WHITE)
	var score_text: String = "%d  -  %d     %d'" % [home_score,away_score,minute]
	draw_string(ThemeDB.fallback_font,Vector2(rect.get_center().x-90,rect.position.y+30),score_text,HORIZONTAL_ALIGNMENT_CENTER,180,22,Color.WHITE)

func _draw_team_markers(rect: Rect2,is_home: bool) -> void:
	var colour: Color = home_colour if is_home else away_colour
	for i in range(10):
		var row: int = i/4
		var col: int = i%4
		var x_factor: float = (0.08+float(col)*0.105+float(row)*0.018) if is_home else (0.92-float(col)*0.105-float(row)*0.018)
		var y_factor: float = 0.18+float(row)*0.21+float(col%2)*0.055
		var pos := Vector2(rect.position.x+rect.size.x*x_factor,rect.position.y+rect.size.y*y_factor)
		draw_circle(pos,9.0,Color("#0B1720"))
		draw_circle(pos,6.5,colour)

func _draw_lineup(rect: Rect2) -> void:
	var rows: Array = lineup_formation.split("-")
	var line_sizes: Array[int] = []
	for row in rows:
		line_sizes.append(int(row))
	if line_sizes.is_empty():
		line_sizes = [4,3,3]
	var positions: Array[Vector2] = []
	positions.append(Vector2(0.10,0.50))
	var x_step: float = 0.73 / float(line_sizes.size())
	for line_index in range(line_sizes.size()):
		var amount: int = line_sizes[line_index]
		for slot in range(amount):
			var y_factor: float = 0.5 if amount == 1 else 0.12 + (0.76 * float(slot) / float(amount-1))
			positions.append(Vector2(0.16 + x_step * float(line_index),y_factor))
	while positions.size() < lineup_players.size():
		positions.append(Vector2(0.86,0.5))
	for i in range(mini(11,lineup_players.size())):
		var player: Dictionary = lineup_players[i]
		var point: Vector2 = positions[i]
		var pos := Vector2(rect.position.x+rect.size.x*point.x,rect.position.y+rect.size.y*point.y)
		draw_circle(pos,15.0,Color("#08131C"))
		draw_circle(pos,11.0,home_colour)
		draw_arc(pos,11.0,0.0,TAU,32,Color("#EAF3EC"),1.4)
		draw_string(ThemeDB.fallback_font,pos+Vector2(-5,4),str(player.get("number",i+1)),HORIZONTAL_ALIGNMENT_CENTER,10,10,Color.WHITE)
		var player_name: String = str(player.get("name","").split(" ")[-1])
		draw_string(ThemeDB.fallback_font,pos+Vector2(-33,25),player_name,HORIZONTAL_ALIGNMENT_CENTER,66,9,Color.WHITE)
