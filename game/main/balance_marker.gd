extends RefCounted

const GLOW = preload("res://assets/art/balance/glow.png")
const TRAVEL := 0.24
const DURATION := 0.48

var texture: Texture2D
var light: Color
var direction := 0.0


func _init(image: Texture2D, color: Color):
	texture = image
	light = color


func _glow(canvas: Node2D, center: Vector2, strength: float) -> void:
	var size := texture.get_size() + Vector2(38, 32)
	canvas.draw_texture_rect(GLOW, Rect2(center - size * 0.5, size), false, Color(light, strength))


func preview(canvas: Node2D, center: Vector2, time: float) -> void:
	var pulse := pow(maxf(0.0, cos(time * TAU / 1.45)), 4.0)
	_glow(canvas, center, 0.17 + 0.6 * pulse)
	canvas.draw_texture(texture, (center - texture.get_size() * 0.5).round(), Color(1, 1, 1, 0.52 + pulse * 0.21))
	if pulse > 0.04:
		var glint := (center + texture.get_size() * Vector2(0.29, -0.27)).round()
		var radius := roundf(5 * pulse)
		var shine := Color(1, 1, 0.96, pulse)
		canvas.draw_rect(Rect2(glint - Vector2(radius, 1), Vector2(radius * 2, 2)), shine)
		canvas.draw_rect(Rect2(glint - Vector2(1, radius), Vector2(2, radius * 2)), shine)


func draw(canvas: Node2D, center: Vector2, age: float) -> void:
	var size := texture.get_size()
	if direction != 0.0 and age < DURATION:
		# Rebound in pixels only, so the track and its counter never overshoot.
		var travel := minf(age / TRAVEL, 1.0)
		var land := maxf(0.0, (age - TRAVEL) / (DURATION - TRAVEL))
		var hop := sin(PI * travel)
		var spring := cos(land * TAU * 1.5) * pow(1.0 - land, 2)
		var compression := smoothstep(0.8, 1.0, travel) * spring
		center.x += direction * (5.0 * compression - 2.0 * sin(travel * TAU))
		center.y -= 7.0 * hop + 3.0 * maxf(0.0, -spring)
		size *= Vector2(1.0 + 0.14 * compression, 1.0 + 0.11 * hop - 0.19 * compression)
		_glow(canvas, center, 0.42 * hop + 0.8 * maxf(0.0, compression))
		if age >= TRAVEL:
			for side in [-1, 1]:
				var spark := center + Vector2(side * (size.x * 0.46 + 13 * land), 3 - 12 * land)
				var tint := Color(light.lightened(0.55), 1.0 - land)
				canvas.draw_rect(Rect2(spark.round(), Vector2(3, 3)), tint)
				canvas.draw_rect(Rect2((spark + Vector2(side * 4, 6)).round(), Vector2(2, 2)), tint)
	canvas.draw_texture_rect(texture, Rect2((center - size * 0.5).round(), size.round()), false)
