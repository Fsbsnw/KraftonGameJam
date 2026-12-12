extends Button

const UI = preload("res://game/main/tiny_ui.gd")
const DATA = preload("res://game/main/battle.gd").CARDS
const ICONS = [
	preload("res://assets/art/tiny_ui/Icon_05.png"),
	preload("res://assets/art/tiny_ui/Icon_01.png"),
	preload("res://assets/art/tiny_ui/Icon_07.png"),
	preload("res://assets/art/tiny_ui/Icon_04.png"),
	preload("res://assets/art/tiny_ui/Icon_09.png"),
	preload("res://assets/art/tiny_ui/Icon_10.png")
]
const RIBBON_ROWS = [0,2,6,0,2,6]
# Each 26 px ribbon cap folds halfway across, leaving a 13 px tail.
const RIBBON_WIDTH = 164
const TAIL = 13
const ENEMY_ICONS = [0,2,4,5]
var enemy_title := ""
var id = -1
var price = 0
var tired = false
var raised = false
var fan_angle := 0.0
var lift := 0.0:
	set(value):
		lift = value
		queue_redraw()
var lift_tween: Tween
var damage = 0
var shift = 0

func _ready():
	size.x = RIBBON_WIDTH - 2 * TAIL

func update_card(value,amount,fatigue,hovered,attack,pivot_change):
	id = value
	price = amount
	tired = fatigue
	set_raised(hovered)
	damage = attack
	shift = pivot_change
	queue_redraw()

func show_enemy_move(move, pivot_change):
	enemy_title = move.pattern[0]
	var pattern_index = preload("res://game/main/battle.gd").PATTERNS.find(move.pattern)
	update_card(ENEMY_ICONS[pattern_index],move.mana,true,false,move.hit,pivot_change)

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
	if id < 0:
		return
	draw_set_transform_matrix(visual_transform(lift))
	var rect = Rect2(Vector2.ZERO,size)
	draw_rect(Rect2(4,5,size.x-6,size.y-2),Color(0.1,0.04,0.07,0.55))
	if raised:
		draw_rect(rect.grow(2),Color("ffce68"))
	UI.paper(self,rect,Color(1.09,1.08,1.06) if raised else Color.WHITE)
	draw_texture_rect(UI.RED if tired else UI.BLUE,Rect2(8,7,35,35),false)
	draw_string(get_theme_default_font(),Vector2(8,30),str(price),HORIZONTAL_ALIGNMENT_CENTER,35,18,Color.WHITE)
	var enemy = not enemy_title.is_empty()
	var title = enemy_title if enemy else DATA[id][0]
	draw_string(get_theme_default_font(),Vector2(43,28),"제국 행동" if enemy else DATA[id][4],HORIZONTAL_ALIGNMENT_RIGHT,size.x-54,13,UI.INK)
	draw_texture_rect(ICONS[id],Rect2(size.x/2-29,31,58,58),false)
	UI.ribbon(self,Rect2(-TAIL,89,RIBBON_WIDTH,36),2 if enemy else RIBBON_ROWS[id])
	text_at(115,title,UI.INK,16)
	text_at(113,title,Color("fffbe4"),16)
	text_at(149,"피해 %d" % damage,UI.INK,16)
	text_at(172,"받침점 이동 %d칸" % shift,UI.INK,14)
