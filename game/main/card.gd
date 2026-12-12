extends Button

var id = -1
var price = 0
var tired = false
var raised = false
var damage = 0
var shift = 0
const DATA = preload("res://game/main/battle.gd").CARDS
const COLORS = ["94d4ff","8be5da","e1b471","8be5da","b4a8ff","8be5da","ff9875","ff8668"]

func update_card(value,amount,fatigue,hovered,attack,pivot_change):
	id = value
	price = amount
	tired = fatigue
	raised = hovered
	damage = attack
	shift = pivot_change
	position.y = 426 if raised else 436
	queue_redraw()

func text_at(y,content,ink,px):
	draw_string(get_theme_default_font(),Vector2(0,y),content,HORIZONTAL_ALIGNMENT_CENTER,174,px,ink)

func _draw():
	if id < 0:
		return
	var accent = Color(COLORS[id])
	var box = StyleBoxFlat.new()
	box.bg_color = Color("2b394e") if raised else Color("1a2639")
	box.border_color = Color("ffdb83") if raised else accent.darkened(0.5)
	box.set_border_width_all(2 if raised else 1)
	box.set_corner_radius_all(9)
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	var ink = Color("ff7777") if tired else accent
	draw_circle(Vector2(23,23),15,ink)
	draw_string(get_theme_default_font(),Vector2(8,29),str(price),HORIZONTAL_ALIGNMENT_CENTER,30,17,Color("101826"))
	draw_string(get_theme_default_font(),Vector2(46,28),DATA[id][5],HORIZONTAL_ALIGNMENT_RIGHT,112,13,accent)
	var c = Vector2(87,63)
	draw_circle(c,26,accent.darkened(0.77))
	draw_arc(c,26,0,TAU,40,accent.darkened(0.3),1,true)
	draw_set_transform(c)
	match id:
		0,4,6:
			for x in ([-7,7] if id==4 else [0]):
				draw_polyline(PackedVector2Array([Vector2(x-10,-1),Vector2(x,-14),Vector2(x+10,-1)]),accent,4,true)
				draw_line(Vector2(x,-12),Vector2(x,15),accent,4)
			if id==6:
				draw_line(Vector2(-12,6),Vector2(12,6),accent,4)
		1,3:
			draw_colored_polygon(PackedVector2Array([Vector2(-14,-12),Vector2(14,-12),Vector2(12,6),Vector2(0,17),Vector2(-12,6)]),accent)
			if id==3:
				draw_line(Vector2(-7,0),Vector2(7,0),box.bg_color,3)
				draw_line(Vector2(0,-7),Vector2(0,7),box.bg_color,3)
		2:
			draw_rect(Rect2(-14,-5,28,18),accent)
			for x in [-14,-3,8]:
				draw_rect(Rect2(x,-12,6,8),accent)
			draw_rect(Rect2(-4,4,8,10),box.bg_color)
		5:
			draw_rect(Rect2(-15,-10,30,23),accent,false,3)
			draw_line(Vector2(-15,-2),Vector2(15,-2),accent,3)
			draw_line(Vector2(0,-10),Vector2(0,13),accent,3)
		7:
			draw_circle(Vector2(-5,5),11,accent)
			for x in [-7,0,7]:
				draw_line(Vector2(x-4,2),Vector2(x+9,-13),accent,3,true)
	draw_set_transform(Vector2.ZERO)
	text_at(114,DATA[id][0],Color("fff2d9"),18)
	draw_line(Vector2(16,124),Vector2(158,124),Color("405065"))
	var defense = DATA[id][3]
	var first = "방어도 %d" % defense if defense else "피해 %d" % damage
	text_at(149, first, Color("d6e0ef"), 15)
	text_at(173, "받침점 이동 %d칸" % shift, Color("d6e0ef"), 14)
