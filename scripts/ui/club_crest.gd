extends Control
class_name ClubCrest

var club_code: String = "FD"
var club_id: String = ""
var main_colour: Color = Color("#285A8E")
var trim_colour: Color = Color("#F2F4F7")
var crest_texture: Texture2D
var crest_style: int = 0

func setup(club_data: Dictionary,diameter: int = 64) -> void:
	custom_minimum_size = Vector2(diameter,diameter)
	club_code = str(club_data.get("short","FD"))
	club_id = str(club_data.get("id",""))
	main_colour = Color.from_string(str(club_data.get("primary","#285A8E")),Color("#285A8E"))
	trim_colour = Color.from_string(str(club_data.get("secondary","#F2F4F7")),Color("#F2F4F7"))
	crest_style = absi(club_id.hash())%5
	crest_texture = null
	for extension in ["png","webp","jpg","jpeg","svg"]:
		var local_crest: String = "res://user_assets/crests/"+club_id+"."+extension
		if ResourceLoader.exists(local_crest):
			var loaded: Resource = load(local_crest)
			if loaded is Texture2D:
				crest_texture = loaded
				break
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 1.0 or h < 1.0:
		return
	if crest_texture != null:
		draw_texture_rect(crest_texture,Rect2(Vector2.ZERO,size),true)
		return
	var shield := PackedVector2Array([
		Vector2(w*0.12,h*0.08),Vector2(w*0.88,h*0.08),
		Vector2(w*0.84,h*0.66),Vector2(w*0.50,h*0.94),
		Vector2(w*0.16,h*0.66)
	])
	draw_colored_polygon(shield,Color("#050A11"))
	var inner := PackedVector2Array([
		Vector2(w*0.17,h*0.13),Vector2(w*0.83,h*0.13),
		Vector2(w*0.79,h*0.63),Vector2(w*0.50,h*0.86),
		Vector2(w*0.21,h*0.63)
	])
	draw_colored_polygon(inner,main_colour)
	match crest_style:
		0:
			for band in range(4):
				var x: float = w*(0.25+float(band)*0.17)
				draw_rect(Rect2(x,h*0.15,w*0.075,h*0.55),Color(trim_colour.r,trim_colour.g,trim_colour.b,0.70),true)
		1:
			draw_colored_polygon(PackedVector2Array([
				Vector2(w*0.17,h*0.23),Vector2(w*0.31,h*0.13),
				Vector2(w*0.83,h*0.58),Vector2(w*0.77,h*0.70)
			]),main_colour.lightened(0.35))
			draw_colored_polygon(PackedVector2Array([
				Vector2(w*0.17,h*0.47),Vector2(w*0.28,h*0.39),
				Vector2(w*0.69,h*0.78),Vector2(w*0.59,h*0.86)
			]),trim_colour.darkened(0.12))
		2:
			draw_colored_polygon(PackedVector2Array([
				Vector2(w*0.18,h*0.25),Vector2(w*0.50,h*0.47),
				Vector2(w*0.82,h*0.25),Vector2(w*0.82,h*0.40),
				Vector2(w*0.50,h*0.62),Vector2(w*0.18,h*0.40)
			]),trim_colour)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w*0.18,h*0.49),Vector2(w*0.50,h*0.70),
				Vector2(w*0.82,h*0.49),Vector2(w*0.78,h*0.64),
				Vector2(w*0.50,h*0.84),Vector2(w*0.22,h*0.64)
			]),main_colour.darkened(0.30))
		3:
			draw_rect(Rect2(w*0.17,h*0.30,w*0.66,h*0.15),trim_colour,true)
			draw_rect(Rect2(w*0.17,h*0.55,w*0.66,h*0.10),main_colour.darkened(0.35),true)
			draw_circle(Vector2(w*0.50,h*0.46),w*0.13,Color("#07121F"))
			draw_circle(Vector2(w*0.50,h*0.46),w*0.095,trim_colour)
		4:
			for stripe in range(5):
				var y: float = h*(0.22+float(stripe)*0.105)
				draw_line(Vector2(w*0.23,y),Vector2(w*0.77,y),trim_colour if stripe%2 == 0 else main_colour.lightened(0.55),maxf(1.0,w*0.055),true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w*0.50,h*0.18),Vector2(w*0.56,h*0.30),
				Vector2(w*0.69,h*0.32),Vector2(w*0.59,h*0.41),
				Vector2(w*0.62,h*0.54),Vector2(w*0.50,h*0.47),
				Vector2(w*0.38,h*0.54),Vector2(w*0.41,h*0.41),
				Vector2(w*0.31,h*0.32),Vector2(w*0.44,h*0.30)
			]),trim_colour)
	draw_polyline(inner,trim_colour,2.0,true)
	draw_line(Vector2(w*0.21,h*0.68),Vector2(w*0.79,h*0.68),trim_colour,1.5,true)
	draw_string(ThemeDB.fallback_font,Vector2(w*0.13,h*0.60),club_code,HORIZONTAL_ALIGNMENT_CENTER,w*0.74,maxi(10,int(w*0.22)),Color("#FFFFFF"))
	draw_circle(Vector2(w*0.5,h*0.19),w*0.045,trim_colour)
	draw_rect(Rect2(Vector2(w*0.28,h*0.74),Vector2(w*0.44,h*0.055)),Color("#050A11"),true)
