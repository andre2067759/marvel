extends Control
class_name FootballPitch

signal lineup_swapped(player_ids: Array)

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
var drag_index: int = -1
var drag_position: Vector2 = Vector2.ZERO
var hover_index: int = -1

func set_lineup(players: Array,formation: String,club_name: String,club_colour: Color) -> void:
	lineup_players = players.duplicate()
	lineup_formation = formation
	lineup_club_name = club_name
	home_name = club_name
	home_colour = club_colour
	drag_index = -1
	hover_index = -1
	queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(700,390)
	mouse_filter = Control.MOUSE_FILTER_STOP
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
	if lineup_players.size() >= 11:
		_draw_lineup(rect)
		draw_string(ThemeDB.fallback_font,Vector2(rect.position.x+14,rect.end.y-12),"TRASCINA UN GIOCATORE SU UN COMPAGNO PER SCAMBIARE LE POSIZIONI",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-28,10,Color("#D7F3E2"))
	else:
		draw_string(ThemeDB.fallback_font,Vector2(rect.end.x-100,rect.position.y+26),away_name,HORIZONTAL_ALIGNMENT_RIGHT,-1,15,Color.WHITE)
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

func _formation_points() -> Array[Vector2]:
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
			var y_factor: float = 0.50 if amount == 1 else 0.13 + (0.74 * float(slot) / float(amount-1))
			positions.append(Vector2(0.16 + x_step * float(line_index),y_factor))
	while positions.size() < 11:
		positions.append(Vector2(0.86,0.5))
	return positions

func _draw_lineup(rect: Rect2) -> void:
	var positions: Array[Vector2] = _formation_points()
	for i in range(mini(11,lineup_players.size())):
		var player: Dictionary = lineup_players[i]
		var point: Vector2 = positions[i]
		var pos := Vector2(rect.position.x+rect.size.x*point.x,rect.position.y+rect.size.y*point.y)
		if i == drag_index:
			pos = drag_position
		var marker_colour: Color = home_colour
		var outline: Color = Color("#EAF3EC")
		if i == drag_index:
			outline = Color("#FFD27A")
		elif i == hover_index:
			outline = Color("#FFFFFF")
		draw_circle(pos,17.0,Color("#07131D"))
		draw_circle(pos,13.0,marker_colour)
		draw_arc(pos,13.0,0.0,TAU,32,outline,2.0)
		draw_string(ThemeDB.fallback_font,pos+Vector2(-6,4),str(player.get("number",i+1)),HORIZONTAL_ALIGNMENT_CENTER,12,11,Color.WHITE)
		var name_parts: PackedStringArray = str(player.get("name","")).split(" ")
		var player_name: String = name_parts[name_parts.size()-1] if not name_parts.is_empty() else "Player"
		draw_string(ThemeDB.fallback_font,pos+Vector2(-37,29),player_name,HORIZONTAL_ALIGNMENT_CENTER,74,10,Color.WHITE)
	if drag_index >= 0:
		draw_circle(drag_position,20.0,Color(1.0,0.82,0.45,0.15))

func _hit_test_marker(local_position: Vector2) -> int:
	if lineup_players.size() < 11:
		return -1
	var rect := Rect2(Vector2(8,8),size-Vector2(16,16))
	var points: Array[Vector2] = _formation_points()
	var closest_index: int = -1
	var closest_distance: float = 23.0
	for i in range(mini(11,points.size())):
		var marker := Vector2(rect.position.x+rect.size.x*points[i].x,rect.position.y+rect.size.y*points[i].y)
		var distance: float = marker.distance_to(local_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_index = i
	return closest_index

func _gui_input(event: InputEvent) -> void:
	if lineup_players.size() < 11:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse_event.pressed:
			drag_index = _hit_test_marker(mouse_event.position)
			if drag_index >= 0:
				drag_position = mouse_event.position
				queue_redraw()
				accept_event()
		elif drag_index >= 0:
			var drop_index: int = _hit_test_marker(mouse_event.position)
			if drop_index >= 0 and drop_index != drag_index:
				var selected: Variant = lineup_players[drag_index]
				lineup_players[drag_index] = lineup_players[drop_index]
				lineup_players[drop_index] = selected
				var ordered_ids: Array = []
				for i in range(11):
					ordered_ids.append(str(lineup_players[i].get("id","")))
				lineup_swapped.emit(ordered_ids)
			drag_index = -1
			hover_index = -1
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion:
		var motion_event := event as InputEventMouseMotion
		if drag_index >= 0:
			drag_position = motion_event.position
			queue_redraw()
			accept_event()
		else:
			var next_hover: int = _hit_test_marker(motion_event.position)
			if next_hover != hover_index:
				hover_index = next_hover
				queue_redraw()
