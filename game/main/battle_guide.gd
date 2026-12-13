extends Control

const UI = preload("res://game/main/tiny_ui.gd")
const CAPTAIN = preload("res://assets/art/tutorial/captain.png")
const PANEL := Rect2(160, 118, 832, 209)
const TITLES := ["전투 목표", "카드 쓰기", "마력 읽기", "카드 미리보기", "브레이크", "턴이 끝날 때", "마력 넘겨주기", "중심점의 힘", "기마 보스"]
enum Step { GOAL, HAND, MANA, TRY, SWING, END, BALANCE, CENTER, BOSS }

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
var text_box := RichTextLabel.new()
var text_time := 0.0

func _ready():
	main = get_parent()
	font = main.get_theme_default_font()
	hide()
	size = main.size
	z_index = 5
	mask.show_behind_parent = true
	mask.draw.connect(_draw_mask)
	add_child(mask)
	text_box.position = Vector2(365,190)
	text_box.size = Vector2(597,65)
	text_box.mouse_filter = MOUSE_FILTER_IGNORE
	text_box.bbcode_enabled = true
	text_box.scroll_active = false
	text_box.autowrap_mode = TextServer.AUTOWRAP_OFF
	text_box.add_theme_font_override("normal_font",font)
	text_box.add_theme_color_override("default_color",UI.INK)
	text_box.add_theme_constant_override("line_separation",7)
	add_child(text_box)
	set_process(false)
	_button(self, skip, "건너뛰기", Rect2(362,260,132,48), close)
	_button(self, previous, "이전", Rect2(666,260,116,48), _step.bind(-1))
	_button(self, advance, "다음  ›", Rect2(791,260,167,48), _next)
	_button(self, finish, "전투로", Rect2(791,260,167,48), _next)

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
	_set_text()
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
					_set_text(true)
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
			_next()
		_:
			return
	get_viewport().set_input_as_handled()

func _focus() -> Rect2:
	match page:
		Step.GOAL, Step.SWING:
			return Rect2(4,4,1144,99)
		Step.HAND:
			return Rect2(200,443,752,201)
		Step.MANA, Step.BALANCE, Step.CENTER:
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
			return ["왼쪽 [파란 성]이 우리 성이에요. 오른쪽 {붉은 성}을 공격하세요.",
				"보스를 불러낸 뒤 {적 HP를 0}으로 만들면 승리합니다."]
		Step.HAND:
			return ["카드 왼쪽 위 [숫자]가 쓸 마력입니다. 카드를 눌러 사용하세요.",
				"매 턴 5장을 뽑아요. {네 번째 카드부터}는 한 장마다 {1}이 더 들어요."]
		Step.MANA:
			return ["카드를 내면 [구슬]이 비용만큼 오른쪽으로 움직여요.",
				"세모가 [중심점]이에요. 딱 닿으면 [마력 0]이지만 더 낼 수 있어요."]
		Step.TRY:
			if selected < 0:
				return ["손패에 마우스를 올려 보세요.", "[반투명 구슬]이 카드를 쓴 뒤의 위치예요."]
			var move = game.preview(selected)
			var outcome := "{턴 종료}" if move.ends else "[계속 행동]"
			if move.enemy == 0:
				outcome = "[승리]"
			elif move.hp == 0:
				outcome = "{패배}"
			return ["카드에 마우스를 올려 [구슬과 중심점]이 갈 곳을 확인하세요.",
				"[%s]  피해 %d · 남은 마력 %d · %s" % [game.CARDS[move.id][0],move.attack,move.remaining,outcome]]
		Step.SWING:
			return ["성의 HP가 [75, 50, 25]에 닿거나 그 아래로 떨어지면 [브레이크]!",
				"적이 당하면 중심점이 [오른쪽]으로, 우리가 당하면 {왼쪽}으로 가요."]
		Step.END:
			return ["[턴 종료]를 누르거나 손패를 다 쓰면 적이 움직여요.",
				"중심점을 {넘겨 써도} 턴이 끝나요. 적도 카드를 여러 장 냅니다."]
		Step.BALANCE:
			return ["마력을 {1 남겨도}, {1 초과해도} 상대에게 마력 1을 줘요.",
				"중심점이 0이면 적은 기본 [2]에 받은 [1]을 더해 {3}으로 시작해요."]
		Step.CENTER:
			return ["[중심점]은 턴이 바뀌어도 그대로예요. 오른쪽일수록 유리해요.",
				"[+1]이라면 보너스 없이 우리는 [3], 적은 {1}로 시작해요."]
	return ["적 HP가 {%d 이하}가 되면 한 번만 보스가 나와 HP를 {%d}까지 채워요." % [game.boss_trigger_hp,game.boss_restore_hp],
		"등장할 때 우리 현재 HP의 {%s%%}를 깎고, 이후 적 피해가 {%s배}가 돼요." % [str(game.entrance_damage_percent).trim_suffix(".0"),str(game.boss_attack_multiplier).trim_suffix(".0")]]

func _next():
	if text_box.visible_characters < text_box.get_total_character_count():
		text_box.visible_characters = text_box.get_total_character_count()
	elif page == Step.BOSS:
		close()
	else:
		_step(1)

func _set_text(instant := false):
	var lines := _explanation()
	var px := 18
	for line in lines:
		var plain: String = line.replace("[","").replace("]","").replace("{","").replace("}","")
		while px > 13 and font.get_string_size(plain,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 590:
			px -= 1
	text_box.add_theme_font_size_override("normal_font_size",px)
	var msg := "\n".join(lines)
	msg = msg.replace("]","</color>").replace("}","</color>").replace("[","<color=#006480>").replace("{","<color=#af3120>")
	text_box.text = msg.replace("<","[").replace(">","]")
	text_time = 0.0
	text_box.visible_characters = text_box.get_total_character_count() if instant or main.tutorial_chars_per_second == 0 else 0

func _process(delta: float):
	var length := text_box.get_total_character_count()
	if text_box.visible_characters < length:
		text_time += delta
		text_box.visible_characters = mini(length,int(text_time * main.tutorial_chars_per_second))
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
