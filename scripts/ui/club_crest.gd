extends Control
class_name ClubCrest

var club_code: String = "FD"
var main_colour: Color = Color("#285A8E")
var trim_colour: Color = Color("#F2F4F7")
var crest_texture: Texture2D

func setup(club_data: Dictionary,diameter: int = 64) -> void:
	custom_minimum_size = Vector2(diameter,diameter)
	club_code = str(club_data.get("short","FD"))
	main_colour = Color.from_string(str(club_data.get("primary","#285A8E")),Color("#285A8E"))
	trim_colour = Color.from_string(str(club_data.get("secondary","#F2F4F7")),Color("#F2F4F7"))
	crest_texture = null
	for extension in ["png","webp","jpg","jpeg","svg"]:
		var local_crest: String = "res://user_assets/crests/"+str(club_data.get("id",""))+"."+extension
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
	draw_polyline(inner,trim_colour,2.0,true)
	draw_line(Vector2(w*0.21,h*0.26),Vector2(w*0.79,h*0.26),trim_colour,2.0)
	draw_line(Vector2(w*0.25,h*0.68),Vector2(w*0.75,h*0.68),trim_colour,1.5)
	draw_string(ThemeDB.fallback_font,Vector2(w*0.13,h*0.57),club_code,HORIZONTAL_ALIGNMENT_CENTER,w*0.74,maxi(10,int(w*0.22)),trim_colour)
	draw_circle(Vector2(w*0.5,h*0.19),w*0.045,trim_colour)
