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
	var outer := Rect2(Vector2(3,3),size-Vector2(6,6))
	draw_rect(outer,Color("#07101A"),true)
	var rect := Rect2(Vector2(10,10),size-Vector2(20,20))
	draw_rect(rect,Color("#0D5338"),true)
	var stripe_width: float = rect.size.x/20.0
	for i in range(20):
		var stripe_colour: Color = Color("#126B43") if i%2 == 0 else Color("#0F603D")
		draw_rect(Rect2(rect.position.x+float(i)*stripe_width,rect.position.y,stripe_width+1,rect.size.y),stripe_colour,true)
	# Pitch markings, penalty areas and the six-yard boxes.
	var line := Color(0.90,0.97,0.92,0.82)
	draw_rect(rect,line,false,2.0)
	var centre_x: float = rect.get_center().x
	var centre_y: float = rect.get_center().y
	draw_line(Vector2(centre_x,rect.position.y),Vector2(centre_x,rect.end.y),line,2.0)
	draw_arc(rect.get_center(),rect.size.y*0.17,0.0,TAU,64,line,2.0,true)
	draw_circle(rect.get_center(),3.5,line)
	var box_w: float = rect.size.x*0.16
	var box_h: float = rect.size.y*0.54
	var six_w: float = rect.size.x*0.065
	var six_h: float = rect.size.y*0.25
	draw_rect(Rect2(rect.position.x,centre_y-box_h/2.0,box_w,box_h),line,false,2.0)
	draw_rect(Rect2(rect.end.x-box_w,centre_y-box_h/2.0,box_w,box_h),line,false,2.0)
	draw_rect(Rect2(rect.position.x,centre_y-six_h/2.0,six_w,six_h),line,false,1.5)
	draw_rect(Rect2(rect.end.x-six_w,centre_y-six_h/2.0,six_w,six_h),line,false,1.5)
	draw_circle(Vector2(rect.position.x+rect.size.x*0.105,centre_y),3.0,line)
	draw_circle(Vector2(rect.end.x-rect.size.x*0.105,centre_y),3.0,line)
	draw_arc(Vector2(rect.position.x+box_w,centre_y),rect.size.y*0.115,-0.94,0.94,28,line,1.4,true)
	draw_arc(Vector2(rect.end.x-box_w,centre_y),rect.size.y*0.115,PI-0.94,PI+0.94,28,line,1.4,true)
	for corner_x in [rect.position.x,rect.end.x]:
		for corner_y in [rect.position.y,rect.end.y]:
			var start_angle: float = 0.0 if corner_x == rect.position.x else PI/2.0
			if corner_y == rect.end.y:
				start_angle += PI/2.0
			draw_arc(Vector2(corner_x,corner_y),8.0,start_angle,start_angle+PI/2.0,10,line,1.1,true)
	# Subtle touchline labels and team identity.
	draw_string(ThemeDB.fallback_font,Vector2(rect.position.x+14,rect.position.y+23),home_name.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#EAF4EF"))
	draw_string(ThemeDB.fallback_font,Vector2(rect.end.x-130,rect.position.y+23),away_name.to_upper(),HORIZONTAL_ALIGNMENT_RIGHT,116,12,Color("#C4D0DC"))
	if lineup_players.size() >= 11:
		_draw_lineup(rect)
		var hint_style := StyleBoxFlat.new()
		hint_style.bg_color = Color(0.02,0.07,0.10,0.78)
		hint_style.set_corner_radius_all(7)
		hint_style.content_margin_left = 10
		hint_style.content_margin_right = 10
		hint_style.content_margin_top = 4
		hint_style.content_margin_bottom = 4
		var hint_rect := Rect2(Vector2(rect.position.x+12,rect.end.y-28),Vector2(minf(470,rect.size.x-24),22))
		draw_style_box(hint_style,hint_rect)
		draw_string(ThemeDB.fallback_font,Vector2(hint_rect.position.x+8,hint_rect.position.y+15),"TRASCINA LE CARD PER CAMBIARE POSIZIONE",HORIZONTAL_ALIGNMENT_LEFT,hint_rect.size.x-16,9,Color("#D7E8DE"))
	else:
		_draw_team_markers(rect,true)
		_draw_team_markers(rect,false)
		var ball := Vector2(rect.get_center().x+sin(float(minute)*0.31)*rect.size.x*0.22,rect.get_center().y+cos(float(minute)*0.23)*rect.size.y*0.18)
		draw_circle(ball,7.0,Color("#07131D"))
		draw_circle(ball,4.5,Color("#F6FAFC"))
		var score_text: String = "%d  —  %d     %d'" % [home_score,away_score,minute]
		draw_string(ThemeDB.fallback_font,Vector2(rect.get_center().x-90,rect.position.y+30),score_text,HORIZONTAL_ALIGNMENT_CENTER,180,22,Color.WHITE)

func _draw_team_markers(rect: Rect2,is_home: bool) -> void:
	var colour: Color = home_colour if is_home else away_colour
	for i in range(10):
		var row: int = i/4
		var col: int = i%4
		var x_factor: float = (0.08+float(col)*0.105+float(row)*0.018) if is_home else (0.92-float(col)*0.105-float(row)*0.018)
		var y_factor: float = 0.18+float(row)*0.21+float(col%2)*0.055
		var pos := Vector2(rect.position.x+rect.size.x*x_factor,rect.position.y+rect.size.y*y_factor)
		draw_circle(pos+Vector2(1,3),12.0,Color(0,0,0,0.35))
		draw_circle(pos,11.0,Color("#0B1720"))
		draw_circle(pos,8.0,colour)
		draw_arc(pos,10.0,0,TAU,24,Color("#EDF5F0"),1.2,true)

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
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#0A1723")
	card_style.border_color = Color("#C7D6E0")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(7)
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = Color("#1C2C38")
	selected_style.border_color = Color("#FFD27A")
	selected_style.set_border_width_all(2)
	selected_style.set_corner_radius_all(7)
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.025,0.055,0.08,0.86)
	name_style.set_corner_radius_all(4)
	name_style.content_margin_left = 3
	name_style.content_margin_right = 3
	for i in range(mini(11,lineup_players.size())):
		var player: Dictionary = lineup_players[i]
		var point: Vector2 = positions[i]
		var pos := Vector2(rect.position.x+rect.size.x*point.x,rect.position.y+rect.size.y*point.y)
		if i == drag_index:
			pos = drag_position
		var card_rect := Rect2(pos-Vector2(23,23),Vector2(46,39))
		draw_rect(card_rect.grow(3),Color(0.01,0.04,0.06,0.24),true)
		draw_style_box(selected_style if i == drag_index or i == hover_index else card_style,card_rect)
		draw_rect(Rect2(card_rect.position+Vector2(2,2),Vector2(card_rect.size.x-4,4)),home_colour,true)
		var overall := int(player.get("overall",0))
		var overall_colour := Color("#F0D17F") if overall >= 80 else Color("#E7F0F5")
		draw_string(ThemeDB.fallback_font,pos+Vector2(-21,-1),str(overall),HORIZONTAL_ALIGNMENT_CENTER,42,16,overall_colour)
		var position_tag: String = str(player.get("position",""))
		draw_string(ThemeDB.fallback_font,pos+Vector2(-21,13),position_tag,HORIZONTAL_ALIGNMENT_CENTER,42,8,Color("#AFC0CD"))
		var name_parts: PackedStringArray = str(player.get("name","")).split(" ")
		var player_name: String = name_parts[name_parts.size()-1] if not name_parts.is_empty() else "Player"
		var name_width: float = 74.0
		var name_rect := Rect2(Vector2(pos.x-name_width/2.0,pos.y+20),Vector2(name_width,17))
		draw_style_box(name_style,name_rect)
		draw_string(ThemeDB.fallback_font,Vector2(name_rect.position.x+2,name_rect.position.y+12),player_name.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,name_rect.size.x-4,8,Color("#F0F5F7"))
	if drag_index >= 0:
		draw_circle(drag_position,28.0,Color(1.0,0.82,0.45,0.16))

func _hit_test_marker(local_position: Vector2) -> int:
	if lineup_players.size() < 11:
		return -1
	var rect := Rect2(Vector2(8,8),size-Vector2(16,16))
	var points: Array[Vector2] = _formation_points()
	var closest_index: int = -1
	var closest_distance: float = 30.0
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
