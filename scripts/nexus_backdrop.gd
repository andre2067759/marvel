extends ColorRect

var elapsed: float = 0.0
var redraw_clock: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func _process(delta: float) -> void:
	elapsed += delta
	redraw_clock += delta
	if redraw_clock >= 0.08:
		redraw_clock = 0.0
		queue_redraw()

func _draw() -> void:
	var bounds: Vector2 = size
	if bounds.x <= 0.0 or bounds.y <= 0.0:
		return
	var center := Vector2(bounds.x * 0.76, bounds.y * 0.48)
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 0.55)
	for index in range(6):
		var radius: float = 95.0 + float(index) * 47.0
		var alpha: float = 0.035 + pulse * 0.025
		draw_arc(center, radius, 0.0, TAU, 112, Color(0.22, 0.48, 0.95, alpha), 1.0, true)
	for index in range(18):
		var angle: float = TAU * float(index) / 18.0 + elapsed * 0.012
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * 105.0
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * 385.0
		draw_line(inner, outer, Color(0.23, 0.42, 0.78, 0.055), 1.0, true)
	for index in range(84):
		var x: float = fposmod(float(index) * 173.73 + float(index % 7) * 31.0, bounds.x)
		var y: float = fposmod(float(index) * 97.31 + float(index % 11) * 19.0, bounds.y)
		var twinkle: float = 0.18 + 0.38 * (0.5 + 0.5 * sin(elapsed * (0.7 + float(index % 5) * 0.13) + float(index)))
		var radius: float = 0.7 + float(index % 3) * 0.35
		draw_circle(Vector2(x, y), radius, Color(0.55, 0.78, 1.0, twinkle))
	draw_arc(center, 118.0 + pulse * 5.0, -0.8, 1.6, 72, Color(0.38, 0.72, 1.0, 0.28), 2.0, true)
	draw_arc(center, 235.0, 2.4, 4.8, 72, Color(0.58, 0.34, 0.98, 0.20), 1.5, true)
