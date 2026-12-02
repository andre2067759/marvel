extends Control
class_name PlayerPortrait

var player_id: String = "player"
var player_name: String = "Player"
var player_number: int = 0
var player_age: int = 22
var player_overall: int = 65
var shirt_colour: Color = Color("#285A8E")
var skin_colour: Color = Color("#C88967")
var hair_colour: Color = Color("#29252A")
var shirt_accent: Color = Color("#F2F4F7")
var portrait_texture: Texture2D
var visual_seed: int = 1

func setup(player: Dictionary,club_data: Dictionary,portrait_size: Vector2 = Vector2(88,142)) -> void:
	custom_minimum_size = portrait_size
	player_id = str(player.get("id","player"))
	player_name = str(player.get("name","Player"))
	player_number = int(player.get("number",0))
	player_age = int(player.get("age",22))
	player_overall = int(player.get("overall",65))
	shirt_colour = Color.from_string(str(club_data.get("primary","#285A8E")),Color("#285A8E"))
	shirt_accent = Color.from_string(str(club_data.get("secondary","#F2F4F7")),Color("#F2F4F7"))
	portrait_texture = null
	var local_portrait: String = str(player.get("portrait_path",""))
	if not local_portrait.is_empty() and ResourceLoader.exists(local_portrait):
		var loaded: Resource = load(local_portrait)
		if loaded is Texture2D:
			portrait_texture = loaded
	visual_seed = absi(player_id.hash())
	var skins: Array[Color] = [
		Color("#F2D1B3"),Color("#E2B18A"),Color("#D69A78"),
		Color("#B87556"),Color("#986044"),Color("#754A38")
	]
	var hairs: Array[Color] = [
		Color("#201B1A"),Color("#493128"),Color("#8A623B"),
		Color("#B8A07B"),Color("#252833"),Color("#5D5147")
	]
	skin_colour = skins[visual_seed%skins.size()]
	hair_colour = hairs[(visual_seed/7)%hairs.size()]
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	var frame := Rect2(Vector2.ZERO,size)
	draw_rect(frame,Color("#0B111A"),true)
	if portrait_texture != null:
		draw_texture_rect(portrait_texture,Rect2(Vector2(2,2),size-Vector2(4,4)),false)
		draw_rect(Rect2(Vector2(2,2),size-Vector2(4,4)),Color("#DDE8F2"),false,1.0)
		return

	_draw_background(w,h)
	_draw_player(w,h)
	_draw_frame(w,h)

func _draw_background(w: float,h: float) -> void:
	var shades: Array[Color] = [
		Color("#20384E"),Color("#1B3145"),Color("#182B3D"),
		Color("#152638"),Color("#111E2D"),Color("#0E1825")
	]
	for i in range(shades.size()):
		var band_h: float = h/float(shades.size())
		draw_rect(Rect2(1.0,float(i)*band_h,w-2.0,band_h+1.0),shades[i],true)
	var glow := Color(shirt_colour.r,shirt_colour.g,shirt_colour.b,0.17)
	draw_circle(Vector2(w*0.5,h*0.42),w*0.48,glow)
	draw_circle(Vector2(w*0.5,h*0.42),w*0.34,Color("#263A4E"))
	for i in range(7):
		var dot_x: float = fposmod(float(visual_seed%97)*0.37+float(i)*w*0.19,w)
		var dot_y: float = h*(0.10+float((i*13+visual_seed)%55)/100.0)
		draw_circle(Vector2(dot_x,dot_y),1.0+float(i%3)*0.45,Color(0.78,0.88,0.98,0.20))
	draw_rect(Rect2(2.0,h*0.79,w*0.12,h*0.15),Color(shirt_accent.r,shirt_accent.g,shirt_accent.b,0.22),true)
	draw_rect(Rect2(w*0.88,h*0.15,w*0.1,h*0.2),Color(shirt_accent.r,shirt_accent.g,shirt_accent.b,0.13),true)

func _draw_player(w: float,h: float) -> void:
	var cx: float = w*0.5
	var head_y: float = h*0.315
	var head_r: float = minf(w*0.255,h*0.155)
	var shoulder_y: float = h*0.69

	# Neck is drawn behind the collar and head.
	draw_rect(Rect2(cx-head_r*0.39,head_y+head_r*0.66,head_r*0.78,head_r*1.03),skin_colour,true)
	draw_polygon(PackedVector2Array([
		Vector2(cx-head_r*0.25,head_y+head_r*0.98),
		Vector2(cx,head_y+head_r*1.30),
		Vector2(cx+head_r*0.25,head_y+head_r*0.98)
	]),[skin_colour.darkened(0.12)])

	# Shirt silhouette, shoulders and layered fabric shadows.
	var shirt_points := PackedVector2Array([
		Vector2(w*0.02,h*1.02),Vector2(w*0.05,h*0.84),
		Vector2(w*0.13,shoulder_y+2.0),Vector2(w*0.31,h*0.64),
		Vector2(cx-head_r*0.46,h*0.72),Vector2(cx,h*0.75),
		Vector2(cx+head_r*0.46,h*0.72),Vector2(w*0.69,h*0.64),
		Vector2(w*0.87,shoulder_y+2.0),Vector2(w*0.95,h*0.84),
		Vector2(w*0.98,h*1.02)
	])
	draw_colored_polygon(shirt_points,shirt_colour.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w*0.13,shoulder_y+5.0),Vector2(w*0.34,h*0.69),
		Vector2(cx,h*0.76),Vector2(w*0.66,h*0.69),
		Vector2(w*0.87,shoulder_y+5.0),Vector2(w*0.92,h*1.01),
		Vector2(w*0.08,h*1.01)
	]),shirt_colour)
	draw_line(Vector2(w*0.12,h*0.81),Vector2(w*0.26,h*0.73),shirt_accent.darkened(0.15),maxf(1.0,w*0.025),true)
	draw_line(Vector2(w*0.88,h*0.81),Vector2(w*0.74,h*0.73),shirt_accent.darkened(0.15),maxf(1.0,w*0.025),true)
	draw_rect(Rect2(cx-w*0.045,h*0.76,w*0.09,h*0.23),Color(shirt_accent.r,shirt_accent.g,shirt_accent.b,0.22),true)
	# Collar and shirt trim.
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx-head_r*0.58,h*0.69),Vector2(cx,h*0.77),
		Vector2(cx+head_r*0.58,h*0.69),Vector2(cx+head_r*0.35,h*0.84),
		Vector2(cx,h*0.80),Vector2(cx-head_r*0.35,h*0.84)
	]),shirt_accent.darkened(0.08))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx-head_r*0.30,h*0.70),Vector2(cx,h*0.755),
		Vector2(cx+head_r*0.30,h*0.70),Vector2(cx,h*0.79)
	]),shirt_colour.darkened(0.55))
	# Club badge and shirt number.
	draw_circle(Vector2(w*0.31,h*0.79),maxf(2.2,w*0.042),Color("#0B1722"))
	draw_circle(Vector2(w*0.31,h*0.79),maxf(1.4,w*0.031),shirt_accent)
	draw_circle(Vector2(w*0.31,h*0.79),maxf(0.9,w*0.021),shirt_colour)
	draw_string(ThemeDB.fallback_font,Vector2(w*0.56,h*0.91),str(player_number),HORIZONTAL_ALIGNMENT_CENTER,w*0.22,maxi(8,int(w*0.15)),Color(1.0,1.0,1.0,0.72))

	# Ears, face and jawline.
	draw_circle(Vector2(cx-head_r*0.88,head_y+head_r*0.12),head_r*0.22,skin_colour.darkened(0.08))
	draw_circle(Vector2(cx+head_r*0.88,head_y+head_r*0.12),head_r*0.22,skin_colour.darkened(0.08))
	var face := PackedVector2Array()
	for i in range(28):
		var angle: float = TAU*float(i)/28.0
		var vertical: float = sin(angle)
		var horizontal: float = cos(angle)
		var jaw_factor: float = 0.88 if vertical > 0.35 else 1.0
		face.append(Vector2(cx+horizontal*head_r*0.83*jaw_factor,head_y+vertical*head_r))
	draw_colored_polygon(face,skin_colour)
	draw_arc(Rect2(cx-head_r*0.83,head_y-head_r,head_r*1.66,head_r*2.0),-0.18,PI*0.12,PI*0.88,24,skin_colour.lightened(0.08),maxf(1.0,w*0.012),true)

	# Hairline and hairstyle vary consistently by player ID.
	var hair_style: int = visual_seed%4
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx-head_r*0.96,head_y-head_r*0.04),
		Vector2(cx-head_r*0.88,head_y-head_r*0.76),
		Vector2(cx-head_r*0.46,head_y-head_r*1.00),
		Vector2(cx+head_r*0.35,head_y-head_r*0.99),
		Vector2(cx+head_r*0.83,head_y-head_r*0.65),
		Vector2(cx+head_r*0.96,head_y-head_r*0.02),
		Vector2(cx+head_r*0.64,head_y-head_r*0.40),
		Vector2(cx+head_r*0.18,head_y-head_r*0.35),
		Vector2(cx-head_r*0.28,head_y-head_r*0.38),
		Vector2(cx-head_r*0.66,head_y-head_r*0.26)
	]),hair_colour)
	if hair_style == 1:
		for i in range(5):
			draw_circle(Vector2(cx-head_r*0.65+float(i)*head_r*0.32,head_y-head_r*0.78),head_r*0.19,hair_colour)
	elif hair_style == 2:
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx-head_r*0.86,head_y-head_r*0.68),
			Vector2(cx-head_r*0.10,head_y-head_r*0.99),
			Vector2(cx+head_r*0.84,head_y-head_r*0.68),
			Vector2(cx+head_r*0.16,head_y-head_r*0.53)
		]),hair_colour.lightened(0.10))
	elif hair_style == 3:
		draw_arc(Rect2(cx-head_r*0.86,head_y-head_r*1.06,head_r*1.72,head_r*0.92),PI,TAU,24,hair_colour.lightened(0.13),head_r*0.23,true)

	# Eyebrows, eyes, nose and mouth make the generated portrait read as a face.
	var eye_y: float = head_y+head_r*0.10
	var eye_offset: float = head_r*0.34
	draw_line(Vector2(cx-eye_offset-head_r*0.13,eye_y-head_r*0.15),Vector2(cx-eye_offset+head_r*0.09,eye_y-head_r*0.19),hair_colour.darkened(0.15),maxf(1.0,w*0.016),true)
	draw_line(Vector2(cx+eye_offset-head_r*0.09,eye_y-head_r*0.19),Vector2(cx+eye_offset+head_r*0.13,eye_y-head_r*0.15),hair_colour.darkened(0.15),maxf(1.0,w*0.016),true)
	draw_line(Vector2(cx-eye_offset-head_r*0.10,eye_y),Vector2(cx-eye_offset+head_r*0.10,eye_y),Color("#302A2A"),maxf(1.0,w*0.013),true)
	draw_line(Vector2(cx+eye_offset-head_r*0.10,eye_y),Vector2(cx+eye_offset+head_r*0.10,eye_y),Color("#302A2A"),maxf(1.0,w*0.013),true)
	draw_circle(Vector2(cx-eye_offset,eye_y),maxf(0.65,w*0.009),Color("#171B22"))
	draw_circle(Vector2(cx+eye_offset,eye_y),maxf(0.65,w*0.009),Color("#171B22"))
	draw_line(Vector2(cx+head_r*0.02,eye_y+head_r*0.10),Vector2(cx+head_r*0.10,eye_y+head_r*0.35),skin_colour.darkened(0.16),maxf(0.8,w*0.012),true)
	draw_line(Vector2(cx+head_r*0.10,eye_y+head_r*0.35),Vector2(cx-head_r*0.01,eye_y+head_r*0.39),skin_colour.darkened(0.16),maxf(0.8,w*0.012),true)
	draw_line(Vector2(cx-head_r*0.18,head_y+head_r*0.62),Vector2(cx+head_r*0.18,head_y+head_r*0.62),Color("#824D46"),maxf(0.9,w*0.014),true)
	if visual_seed%3 == 0:
		draw_arc(Rect2(cx-head_r*0.54,head_y+head_r*0.40,head_r*1.08,head_r*0.72),0.10,PI-0.10,18,hair_colour.darkened(0.1),head_r*0.16,true)

	# Soft highlight on cheekbones and forehead.
	draw_arc(Rect2(cx-head_r*0.65,head_y-head_r*0.25,head_r*1.3,head_r*1.5),PI*1.1,PI*1.82,20,Color(1.0,0.89,0.78,0.25),maxf(0.8,w*0.012),true)

func _draw_frame(w: float,h: float) -> void:
	draw_rect(Rect2(Vector2(1,1),Vector2(w-2.0,h-2.0)),Color("#DCE7F2"),false,1.0)
	draw_rect(Rect2(Vector2(3,3),Vector2(w-6.0,h-6.0)),Color(1.0,1.0,1.0,0.10),false,1.0)
	draw_rect(Rect2(Vector2(2,h-15.0),Vector2(w-4.0,13.0)),Color("#0A121D"),true)
	var initials: String = ""
	for part in player_name.split(" "):
		if not str(part).is_empty():
			initials += str(part).left(1)
	draw_string(ThemeDB.fallback_font,Vector2(5,h-5),initials.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,w*0.45,9,Color("#F3F7FB"))
	draw_string(ThemeDB.fallback_font,Vector2(w*0.48,h-5),"GEN "+str(player_overall),HORIZONTAL_ALIGNMENT_RIGHT,w*0.46,9,Color("#F0C36A"))
