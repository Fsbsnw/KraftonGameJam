extends Control

const UI = preload("res://game/main/tiny_ui.gd")
const CAPTAIN = preload("res://assets/art/tutorial/captain.png")
const PANEL := Rect2(160, 118, 832, 209)
const TITLES := ["전투 목표", "손패와 비용", "마력 저울", "카드 미리보기", "브레이크와 중심점", "턴 종료와 반격", "우세와 열세", "기마 보스"]
enum Step { GOAL, HAND, MANA, TRY, SWING, END, BALANCE, BOSS }

var previous := Button.new()
var advance := Button.new()
var finish := Button.new()
var skip := Button.new()
var page := 0
var selected := -1
var main
var font: Font
var focus_rect := Rect2()
var focus_tween: Tween
var glow_time := 0.0
var mask := Node2D.new()

func _ready():
	main = get_parent()
	font = main.get_theme_default_font()
	hide()
	size = main.size
	z_index = 5
	mask.show_behind_parent = true
	mask.draw.connect(_draw_mask)
	add_child(mask)
	set_process(false)
	_button(self, skip, "건너뛰기", Rect2(362,260,132,48), close)
	_button(self, previous, "이전", Rect2(666,260,116,48), _step.bind(-1))
	_button(self, advance, "다음  ›", Rect2(791,260,167,48), _step.bind(1))
	_button(self, finish, "전투로", Rect2(791,260,167,48), close)

func _button(parent, button: Button, caption: String, bounds: Rect2, action: Callable):
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UI.style_button(button)
	button.pressed.connect(action)
	parent.add_child(button)

func open():
	if visible or main.busy or main.get_node("Result").visible:
		return
	glow_time = 0.0
	focus_rect = Rect2()
	set_process(true)
	show()
	_step(-TITLES.size())

func close():
	if focus_tween:
		focus_tween.kill()
	set_process(false)
	hide()
	main.preview_card(-1)

func _step(delta: int):
	page = clampi(page + delta, 0, TITLES.size()-1)
	if focus_tween:
		focus_tween.kill()
	var destination := _focus()
	if focus_rect.has_area() and focus_rect != destination:
		focus_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		focus_tween.tween_property(self, "focus_rect", destination, 0.32 / main.tutorial_focus_speed)
	else:
		focus_rect = destination
	mask.queue_redraw()
	previous.visible = page > 0
	finish.visible = page == Step.BOSS
	advance.visible = not finish.visible
	skip.visible = advance.visible
	selected = -1
	if page == Step.TRY and not main.game.hand.is_empty():
		selected = 0
		for i in main.game.hand.size():
			if main.game.preview(i).orb != main.game.orb:
				selected = i
				break
	main.preview_card(selected)
	queue_redraw()

func _gui_input(event: InputEvent):
	if page != Step.TRY:
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		for i in range(main.game.hand.size()-1,-1,-1):
			var card = main.buttons[i]
			if card._has_point(event.position - card.position):
				if selected != i:
					selected = i
					main.preview_card(i)
					queue_redraw()
				return

func _unhandled_key_input(event: InputEvent):
	if not visible or not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_ESCAPE:
			close()
		KEY_LEFT:
			_step(-1)
		KEY_RIGHT, KEY_SPACE, KEY_ENTER:
			if finish.visible:
				close()
			else:
				_step(1)
		_:
			return
	get_viewport().set_input_as_handled()

func _focus() -> Rect2:
	match page:
		Step.GOAL, Step.SWING, Step.BALANCE:
			return Rect2(4,4,1144,99)
		Step.HAND:
			return Rect2(200,443,752,201)
		Step.MANA:
			return Rect2(23,341,1106,104)
		Step.TRY:
			return Rect2(170,341,812,303)
		Step.END:
			return Rect2(949,504,192,91)
	return Rect2(688,4,459,83)

func _explanation() -> Array:
	var game = main.game
	match page:
		Step.GOAL:
			return ["왼쪽 파란 성이 우리 왕국, 오른쪽 붉은 성이 제국입니다.",
				"우리 성을 지키며 보스가 나온 뒤 제국의 HP를 0으로 만드세요."]
		Step.HAND:
			return ["카드 왼쪽 위 숫자가 마력 비용입니다. 클릭하면 카드를 씁니다.",
				"한 턴에 네 번째로 내는 카드부터는 각각 마력이 1 더 듭니다."]
		Step.MANA:
			return ["구슬이 세모에 딱 닿아도 손패가 남으면 계속 행동할 수 있습니다.",
				"파란 수정은 남은 마력, 붉은 수정은 적에게 넘길 초과분입니다."]
		Step.TRY:
			if selected < 0:
				return ["카드에 마우스를 올리면 이동할 위치가 반투명하게 보입니다.", "이 안내 중에는 카드를 소모하지 않습니다."]
			var move = game.preview(selected)
			var outcome = "턴 종료" if move.ends else "계속 행동"
			if move.enemy == 0:
				outcome = "승리"
			elif move.survival == 0:
				outcome = "패배"
			return ["카드를 가리켜 보세요. 반투명 구슬이 도착할 자리입니다.",
				"%s · 피해 %d · 남는 HP %d · %s" % [game.CARDS[game.hand[selected]][0],move.attack,move.survival,outcome]]
		Step.SWING:
			return ["HP가 75, 50, 25를 넘다가 그 이하가 되면 브레이크가 일어납니다.",
				"적은 중심점이 오른쪽으로 한 칸 밀리고, 우리는 왼쪽으로 밀립니다."]
		Step.END:
			return ["마력을 초과하거나 손패를 다 쓰거나 턴을 끝내면 반격을 받습니다.",
				"초과분만큼 적 마력이 늘고, 이번 턴 적 브레이크마다 1씩 줄어듭니다."]
		Step.BALANCE:
			return ["중심점 +2부터 적 기본 마력이 1로 줄고, +3이면 우리 공격 피해 +1!",
				"양측 HP 합계에서 우리 몫이 40% 이하면 공격 피해가 2 늘어납니다."]
	var percent := String.num(game.entrance_damage_percent, 1).trim_suffix(".0")
	return ["제국 HP가 처음 25 이하가 되면 50으로 회복하고 보스가 나옵니다.",
		"등장 피해는 우리 현재 HP의 %s%%. 이후 적 공격은 1.5배입니다." % percent]

func _process(delta: float):
	var previous_tick := int(glow_time * 30)
	glow_time += delta
	if (focus_tween and focus_tween.is_running()) or previous_tick != int(glow_time * 30):
		mask.queue_redraw()

func _draw_mask():
	var r := Rect2(focus_rect.position.round(), focus_rect.size.round())
	var dim := Color("101628ae")
	mask.draw_rect(Rect2(0,0,size.x,r.position.y),dim)
	mask.draw_rect(Rect2(0,r.end.y,size.x,size.y-r.end.y),dim)
	mask.draw_rect(Rect2(0,r.position.y,r.position.x,r.size.y),dim)
	mask.draw_rect(Rect2(r.end.x,r.position.y,size.x-r.end.x,r.size.y),dim)
	var wave := fposmod(glow_time / 1.4, 1.0)
	var pulse := 0.5 - 0.5*cos(wave*TAU)
	for i in range(10):
		var strength := (0.48 + 0.26*pulse) * pow(1.0-i/10.0,2)
		mask.draw_rect(r.grow(3 + 2*i), Color(1.0,0.63,0.06,strength), false, 2)
	mask.draw_rect(r.grow(3 + roundf(21*wave)), Color(1.0,0.86,0.4,0.55*(1.0-wave)), false, 2)
	mask.draw_rect(r,Color("ffc139"),false,4)
	mask.draw_rect(r.grow(-2),Color("fff4bd"),false,1)
	for corner in [r.position,r.end,Vector2(r.position.x,r.end.y),Vector2(r.end.x,r.position.y)]:
		mask.draw_rect(Rect2(corner-Vector2(4,4),Vector2(8,8)),Color("fff4c3"))

func _draw():
	UI.wood(self,PANEL)
	UI.paper(self,PANEL.grow(-12))
	draw_texture_rect(CAPTAIN,Rect2(193,135,150,150),false)
	UI.ribbon(self,Rect2(174,267,188,40),0)
	draw_string_outline(font,Vector2(174,294),"기사단장",HORIZONTAL_ALIGNMENT_CENTER,188,19,4,UI.INK)
	draw_string(font,Vector2(174,294),"기사단장",HORIZONTAL_ALIGNMENT_CENTER,188,19,Color.WHITE)
	draw_string(font,Vector2(365,170),TITLES[page],HORIZONTAL_ALIGNMENT_LEFT,450,25,Color("235a69"))
	draw_string(font,Vector2(839,169),"%02d / %02d" % [page+1,TITLES.size()],HORIZONTAL_ALIGNMENT_RIGHT,114,18,Color("89532f"))
	draw_line(Vector2(365,181),Vector2(954,181),Color("c59156"),2)
	var lines := _explanation()
	for i in lines.size():
		var px := 18
		while px > 14 and font.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 594:
			px -= 1
		draw_string(font,Vector2(365,211+29*i),lines[i],HORIZONTAL_ALIGNMENT_LEFT,594,px,UI.INK)
