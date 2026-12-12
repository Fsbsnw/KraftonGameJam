extends Button

const UI = preload("res://game/main/tiny_ui.gd")
const DATA = preload("res://game/main/battle.gd").CARDS
const ICONS = [
	preload("res://assets/art/tiny_ui/Icon_05.png"),
	preload("res://assets/art/tiny_ui/Icon_06.png"),
	preload("res://assets/art/tiny_ui/Icon_01.png"),
	preload("res://assets/art/tiny_ui/Icon_02.png"),
	preload("res://assets/art/tiny_ui/Icon_07.png"),
	preload("res://assets/art/tiny_ui/Icon_04.png"),
	preload("res://assets/art/tiny_ui/Icon_09.png"),
	preload("res://assets/art/tiny_ui/Icon_10.png")
]
const RIBBON_ROWS = [0,0,2,2,6,0,2,6]
var id = -1
var price = 0
var tired = false
var raised = false
var damage = 0
var shift = 0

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
	var rect = Rect2(Vector2.ZERO,size)
	draw_rect(Rect2(4,5,168,186),Color(0.1,0.04,0.07,0.55))
	if raised:
		draw_rect(rect.grow(2),Color("ffce68"))
	UI.paper(self,rect,Color(1.09,1.08,1.06) if raised else Color.WHITE)
	draw_texture_rect(UI.RED if tired else UI.BLUE,Rect2(8,7,35,35),false)
	draw_string(get_theme_default_font(),Vector2(8,30),str(price),HORIZONTAL_ALIGNMENT_CENTER,35,18,Color.WHITE)
	draw_string(get_theme_default_font(),Vector2(46,28),DATA[id][5],HORIZONTAL_ALIGNMENT_RIGHT,113,13,UI.INK)
	draw_texture_rect(ICONS[id],Rect2(58,31,58,58),false)
	UI.ribbon(self,Rect2(-3,89,180,36),RIBBON_ROWS[id])
	text_at(115,DATA[id][0],UI.INK,16)
	text_at(113,DATA[id][0],Color("fffbe4"),16)
	var defense = DATA[id][3]
	var first = "방어도 %d" % defense if defense else "피해 %d" % damage
	text_at(149,first,UI.INK,16)
	text_at(172,"받침점 이동 %d칸" % shift,UI.INK,14)
