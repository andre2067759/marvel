extends Control
class_name PlayerPortrait

var player_id: String = "player"
var player_name: String = "Player"
var shirt_colour: Color = Color("#285A8E")
var skin_colour: Color = Color("#C88967")
var hair_colour: Color = Color("#29252A")
var shirt_accent: Color = Color("#F2F4F7")
var portrait_texture: Texture2D

func setup(player: Dictionary,club_data: Dictionary,portrait_size: Vector2 = Vector2(70,84)) -> void:
	custom_minimum_size = portrait_size
	player_id = str(player.get("id","player"))
	player_name = str(player.get("name","Player"))
	shirt_colour = Color.from_string(str(club_data.get("primary","#285A8E")),Color("#285A8E"))
	shirt_accent = Color.from_string(str(club_data.get("secondary","#F2F4F7")),Color("#F2F4F7"))
	portrait_texture = null
	var local_portrait: String = str(player.get("portrait_path",""))
	if not local_portrait.is_empty() and ResourceLoader.exists(local_portrait):
		var loaded: Resource = load(local_portrait)
		if loaded is Texture2D:
			portrait_texture = loaded
	var seed_value: int = absi(player_id.hash())
	var skins: Array[Color] = [Color("#F0C8A6"),Color("#D69A78"),Color("#B87556"),Color("#8A533C"),Color("#E2B18A")]
	var hairs: Array[Color] = [Color("#201B1A"),Color("#493128"),Color("#8A623B"),Color("#B8A07B"),Color("#252833")]
	skin_colour = skins[seed_value%skins.size()]
	hair_colour = hairs[(seed_value/7)%hairs.size()]
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#1B2A3B"),true)
	draw_rect(Rect2(Vector2(2,2),size-Vector2(4,4)),Color("#23364A"),false,1.0)
	if portrait_texture != null:
		draw_texture_rect(portrait_texture,Rect2(Vector2(2,2),size-Vector2(4,4)),false)
		draw_rect(Rect2(Vector2(2,2),size-Vector2(4,4)),Color("#DDE8F2"),false,1.0)
		return
	var cx: float = w*0.5
	var head_y: float = h*0.34
	var head_r: float = minf(w*0.22,h*0.19)
	var shoulders := PackedVector2Array([
		Vector2(w*0.08,h*0.98),Vector2(w*0.13,h*0.79),Vector2(w*0.33,h*0.66),
		Vector2(w*0.67,h*0.66),Vector2(w*0.87,h*0.79),Vector2(w*0.92,h*0.98)
	])
	draw_colored_polygon(shoulders,shirt_colour)
	draw_line(Vector2(w*0.5,h*0.7),Vector2(w*0.5,h*0.97),shirt_accent,2.0)
	draw_rect(Rect2(cx-head_r*0.42,head_y+head_r*0.9,head_r*0.84,head_r*0.7),skin_colour,true)
	draw_circle(Vector2(cx,head_y),head_r,skin_colour)
	draw_arc(Vector2(cx,head_y),head_r,PI*1.05,PI*1.95,24,hair_colour,head_r*0.42,true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx-head_r*0.97,head_y-head_r*0.1),Vector2(cx-head_r*0.72,head_y-head_r*0.95),
		Vector2(cx+head_r*0.72,head_y-head_r*0.95),Vector2(cx+head_r*0.98,head_y-head_r*0.08),
		Vector2(cx+head_r*0.46,head_y-head_r*0.48),Vector2(cx-head_r*0.36,head_y-head_r*0.42)
	]),hair_colour)
	draw_circle(Vector2(cx-head_r*0.34,head_y+head_r*0.08),maxf(1.0,head_r*0.055),Color("#29252A"))
	draw_circle(Vector2(cx+head_r*0.34,head_y+head_r*0.08),maxf(1.0,head_r*0.055),Color("#29252A"))
	draw_line(Vector2(cx-head_r*0.18,head_y+head_r*0.48),Vector2(cx+head_r*0.18,head_y+head_r*0.48),Color("#71463B"),1.0)
	var initials: String = ""
	for part in player_name.split(" "):
		if not str(part).is_empty():
			initials += str(part).left(1)
	draw_string(ThemeDB.fallback_font,Vector2(3,h-4),initials.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,w-6,9,Color("#FFFFFF"))
