extends Button

const UI = preload("res://game/main/tiny_ui.gd")
const Battle = preload("res://game/main/battle.gd")
const ICONS = [
	preload("res://assets/art/cards/0.png"),
	preload("res://assets/art/cards/1.png"),
	preload("res://assets/art/cards/2.png"),
	preload("res://assets/art/cards/3.png"),
	preload("res://assets/art/cards/4.png"),
	preload("res://assets/art/cards/5.png"),
	preload("res://assets/art/cards/6.png"),
	preload("res://assets/art/cards/7.png"),
	preload("res://assets/art/cards/8.png"),
	preload("res://assets/art/cards/9.png"),
	preload("res://assets/art/cards/10.png"),
	preload("res://assets/art/cards/11.png"),
	preload("res://assets/art/cards/12.png"),
	preload("res://assets/art/cards/13.png"),
	preload("res://assets/art/cards/14.png"),
	preload("res://assets/art/cards/15.png")
]
const RIBBON_ROWS = [0,1,6,4]
const RIBBON_WIDTH = 164
const TAIL = 13
var title := ""
var grade := ""
var lines: Array = []
var icon_index := 0
var row := 0
var price := 0
var tired := false
var playable := true
var raised := false
var fan_angle := 0.0
var lift := 0.0:
	set(value):
		lift = value
		queue_redraw()
var lift_tween: Tween

func _ready():
	size.x = RIBBON_WIDTH - 2 * TAIL

func update_card(id: int, amount: int, fatigue: bool, hovered: bool, valid: bool):
	var data = Battle.CARDS[id]
	title = data[0]
	price = amount
	tired = fatigue
	icon_index = data[3]
	lines = data[4]
	playable = valid
	grade = Battle.GRADES[Battle.grade(id)]
	row = RIBBON_ROWS[Battle.grade(id)]
	accessibility_name = title + "  " + " ".join(lines)
	set_raised(hovered)
	queue_redraw()

func show_enemy_move(move, pivot_change):
	title = move.pattern[0]
	grade = "제국 행동"
	price = move.mana
	tired = true
	icon_index = [0,15,2,12][move.tier]
	row = 2
	lines = ["피해 %d" % move.hit]
	if pivot_change:
		lines.append("과반선 %d" % pivot_change)
	if move.counter_heal:
		lines.append("적 회복 %d" % move.counter_heal)
	if move.tier == 3:
		lines.append("다음 마력 +2")
	queue_redraw()

func set_raised(active: bool):
	if raised == active:
		return
	raised = active
	z_index = 1 if raised else 0
	if lift_tween:
		lift_tween.kill()
	lift_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift_tween.tween_property(self, "lift", 1.0 if active else 0.0, 0.18)

func visual_transform(amount: float) -> Transform2D:
	var angle = fan_angle * (1.0 - amount)
	var zoom = Vector2.ONE * (1.0 + 0.08 * amount)
	var transform = Transform2D(angle, zoom, 0.0, Vector2.ZERO)
	transform.origin = pivot_offset - transform.basis_xform(pivot_offset)
	transform.origin.y += (448.0 - position.y) * amount
	return transform

func _has_point(point: Vector2) -> bool:
	# Keep the original slot clickable while the paper rises above the pointer.
	var bounds = Rect2(Vector2.ZERO, size)
	if bounds.has_point(visual_transform(0.0).affine_inverse() * point):
		return true
	return raised and bounds.has_point(visual_transform(lift).affine_inverse() * point)

func text_at(y,content,ink,px):
	draw_string(get_theme_default_font(),Vector2(0,y),content,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,ink)

func _draw():
	if title.is_empty():
		return
	draw_set_transform_matrix(visual_transform(lift))
	var rect = Rect2(Vector2.ZERO,size)
	draw_rect(Rect2(4,5,size.x-6,size.y-2),Color(0.1,0.04,0.07,0.55))
	if raised:
		draw_rect(rect.grow(2),Color("ffce68") if playable else Color("e2463a"))
	UI.paper(self,rect,Color.WHITE if playable else Color("d7b0a4"))
	draw_texture_rect(UI.RED if tired else UI.BLUE,Rect2(8,7,35,35),false)
	draw_string(get_theme_default_font(),Vector2(8,30),str(price),HORIZONTAL_ALIGNMENT_CENTER,35,18,Color.WHITE)
	draw_string(get_theme_default_font(),Vector2(43,28),grade if playable else "체력 부족",HORIZONTAL_ALIGNMENT_RIGHT,size.x-54,13,UI.INK)
	draw_texture_rect(ICONS[icon_index],Rect2(size.x/2-30,29,60,60),false)
	UI.ribbon(self,Rect2(-TAIL,87,RIBBON_WIDTH,36),row)
	text_at(113,title,UI.INK,16)
	text_at(111,title,Color("fffbe4"),16)
	for i in lines.size():
		text_at(155 - (lines.size()-1)*9 + i*18,lines[i],UI.INK,14 if lines.size()>1 else 17)
