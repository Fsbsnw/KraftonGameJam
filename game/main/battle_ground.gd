extends Node2D

const TERRAIN = preload("res://assets/art/kingdom/Tilemap_color1.png")
const Moat = preload("res://game/main/moat.gd")

var water := Node2D.new()
var elapsed := 0.0

func _ready():
	show_behind_parent = true
	water.show_behind_parent = true
	water.draw.connect(func(): Moat.draw(water, elapsed))
	add_child(water)

func sync(time: float):
	if int(elapsed * 30) != int(time * 30):
		water.queue_redraw()
	elapsed = time

func _draw():
	# The bottom row includes the grass fringe. Keep an extra tile for camera shake.
	for x in range(-64,1216,64):
		# Extend only the rock face, keeping the top and foot at native scale.
		draw_texture_rect_region(TERRAIN,Rect2(x,448,64,12),Rect2(384,320,64,12))
		draw_texture_rect_region(TERRAIN,Rect2(x,460,64,108),Rect2(384,332,64,36))
		draw_texture_rect_region(TERRAIN,Rect2(x,568,64,16),Rect2(384,368,64,16))
		for y in range(-56,392,64):
			draw_texture_rect_region(TERRAIN, Rect2(x,y,64,64), Rect2(64,64,64,64))
		draw_texture_rect_region(TERRAIN, Rect2(x,392,64,64), Rect2(64,128,64,64))
