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
const ATLAS = preload("res://assets/art/card_ui/atlas.png")
enum Badge { MANA, FATIGUE, ATTACK, DEFENSE, MAGIC, BUFF }
var badge := Badge.ATTACK
var face_down := false:
	set(value):
		if face_down != value:
			face_down = value
			queue_redraw()
var title := ""
var grade := ""
var lines: Array = []
var icon_index := 0
var row := 0
var price := 0
var tired := false
var playable := true
var raised := false
var fan_angle := 0.0:
	set(value):
		fan_angle = value
		queue_redraw()
var compact := false
var lift := 0.0:
	set(value):
		lift = value
		queue_redraw()
var lift_tween: Tween

func _ready():
	size.x = 138
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func update_card(id: int, amount: int, fatigue: bool, hovered: bool, valid: bool):
	var data = Battle.CARDS[id]
	title = data[0]
	price = amount
	tired = fatigue
	icon_index = data[3]
	lines = data[4]
	playable = valid
	grade = Battle.GRADES[Battle.grade(id)]
	row = Battle.grade(id)
	match id:
		Battle.Card.FORTIFY, Battle.Card.LAST_STAND: badge = Badge.DEFENSE
		Battle.Card.SUPPLY: badge = Badge.BUFF
		Battle.Card.METEOR, Battle.Card.LEVER: badge = Badge.MAGIC
		_: badge = Badge.ATTACK
	accessibility_name = grade + " " + title + "  " + " ".join(lines)
	set_raised(hovered)
	queue_redraw()

func show_enemy_effect(move):
	lines = ["피해 %d" % move.attack] if move.attack else []
	if move.id == Battle.Card.SUPPLY:
		lines.append("마력 +1 · 뽑기")
	lines.append("남은 마력 %d" % move.remaining)
	if move.ends:
		lines.append("아군 시작 %d" % move.next_mana)
	if move.id == Battle.Card.METEOR:
		title = "제국 암흑 메테오"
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

func label_at(y, content, ink, px, x = 0, width = 138, outline = 0):
	var font = get_theme_default_font()
	if outline:
		draw_string_outline(font, Vector2(x,y),content,HORIZONTAL_ALIGNMENT_CENTER,width,px,outline,UI.INK)
	draw_string(font,Vector2(x,y),content,HORIZONTAL_ALIGNMENT_CENTER,width,px,ink)

const COST_RECT := Rect2(-4,-5,39,39)

func draw_cost():
	draw_badge(Badge.FATIGUE if tired else Badge.MANA,COST_RECT)
	var font = get_theme_default_font()
	var baseline := COST_RECT.get_center().y + (font.get_ascent(18)-font.get_descent(18))*0.5
	label_at(roundi(baseline),str(price),Color.WHITE,18,COST_RECT.position.x,COST_RECT.size.x,3)

func draw_badge(kind, rect):
	draw_texture_rect_region(ATLAS,rect,Rect2(104 * kind + 4,408,96,96))

func _draw():
	if title.is_empty():
		return
	draw_set_transform_matrix(visual_transform(lift))
	var bounds = Rect2(-11,-6,160,200)
	var source = Rect2(320 * (4 if face_down else row),0,320,400)
	draw_texture_rect_region(ATLAS, bounds, source, Color.WHITE if playable or face_down else Color("e3aaa2"))
	if face_down:
		return
	draw_cost()
	draw_badge(badge,Rect2(107,-3,33,33))
	draw_texture_rect(ICONS[icon_index],Rect2(39,24,60,60),false)
	var tucked := compact and not raised and z_index == 0
	label_at(103,title,Color("fffbe4"),14 if tucked or title.length() >= 8 else 16,-16 if tucked else 0,138,3)
	var ink = UI.INK if row < 2 else Color("fff2d2")
	for i in lines.size():
		var px := 13 if lines.size()>1 else 16
		while px > 11 and get_theme_default_font().get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 106:
			px -= 1
		label_at(137 - (lines.size()-1)*7 + i*14,lines[i],ink,px)
	if not playable:
		label_at(61,"사용 불가",Color("ffdddd"),15,0,138,5)
