extends Control

const Battle = preload("res://game/main/battle.gd")
@export_group("Camera Shake")
## HP 피해 시 카메라의 최대 이동 거리. 0이면 흔들림을 끕니다.
@export_range(0.0, 24.0, 0.5, "suffix:px") var shake_strength := 5.0
## 흔들림이 잦아들기까지 걸리는 시간.
@export_range(0.0, 1.0, 0.01, "suffix:s") var shake_duration := 0.18
## 초당 흔들림 횟수.
@export_range(1.0, 40.0, 1.0, "suffix:Hz") var shake_frequency := 19.0

var shake: Tween
var game = Battle.new()
var buttons = []
var busy = false
@onready var field = $Field

func _ready():
	for i in 5:
		var button = get_node("Card"+str(i))
		buttons.append(button)
		button.mouse_entered.connect(show_preview.bind(i))
		button.mouse_exited.connect(show_preview.bind(-1))
		button.pressed.connect(commit.bind(i))
	$End.pressed.connect(commit.bind(-1))
	$End.mouse_entered.connect(show_preview.bind(-1))
	$Result/Retry.pressed.connect(restart)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("f3c675")
	style.set_corner_radius_all(8)
	for button in [$End,$Result/Retry]:
		for state in ["normal","hover","pressed"]:
			var skin = style.duplicate()
			if state=="hover":
				skin.bg_color = Color("ffdf9c")
			if state=="pressed":
				skin.bg_color = Color("d2a355")
			button.add_theme_stylebox_override(state,skin)
			if state != "normal":
				button.add_theme_color_override("font_"+state+"_color",Color("132033"))
		button.add_theme_color_override("font_color",Color("132033"))
	field.game = game
	update_hand()

func restart():
	get_tree().reload_current_scene()

func shake_camera():
	if shake:
		shake.kill()
	$Camera2D.offset = Vector2.ZERO
	if shake_strength <= 0 or shake_duration <= 0:
		return
	shake = create_tween()
	shake.tween_method(shake_frame, 0.0, 1.0, shake_duration)

func shake_frame(progress: float):
	var phase = TAU * shake_frequency * shake_duration * progress
	var direction = Vector2(sin(phase), cos(phase * 0.73))
	$Camera2D.offset = direction.limit_length() * shake_strength * (1.0 - progress)

func update_hand():
	for i in buttons.size():
		var button = buttons[i]
		button.visible = i<game.hand.size()
		button.disabled = busy
	$End.disabled = busy
	var index = -1
	for i in game.hand.size():
		if buttons[i].get_global_rect().has_point(get_global_mouse_position()):
			index = i
	show_preview(index)

func show_preview(index):
	if busy or $Result.visible:
		return
	if index>=game.hand.size():
		index = -1
	field.hover = index>=0
	field.forecast = game.preview(index)
	field.queue_redraw()
	for i in game.hand.size():
		var id = game.hand[i]
		var preview = game.preview(i)
		buttons[i].update_card(id, game.cost(id), game.played >= 3, i == index,
			preview.attack, preview.pivot - game.pivot)

func commit(index):
	if busy or $Result.visible or index>=game.hand.size():
		return
	busy = true
	var previous_enemy_hp = game.enemy
	var move = game.play(index)
	field.animate_track()
	if game.enemy < previous_enemy_hp:
		shake_camera()
	field.forecast = move
	field.hover = false
	field.waiting = move.ends
	field.message = "BREAK! ×%d   받침점 이동 · 적 마력 감소"%move.breaks if move.breaks else ""
	if move.attack>=15 or move.breaks:
		field.meteor(1)
	field.queue_redraw()
	for button in buttons:
		button.disabled = true
	if index>=0:
		buttons[index].hide()
	$End.disabled = true
	if move.ends or not game.enemy:
		await get_tree().create_timer(0.78).timeout
	if move.ends:
		var broken = game.counter(move)
		field.animate_track()
		if move.loss > 0:
			shake_camera()
		field.waiting = false
		field.message = "%s   ·   HP −%d"%[move.pattern[0],move.loss]
		if broken:
			field.message += "   BREAK!   시작 마력 −%d"%broken
		if move.hit>=15 or broken:
			field.meteor(-1)
		field.forecast = game.preview()
		field.queue_redraw()
		await get_tree().create_timer(0.52).timeout
	if not game.enemy or not game.hp:
		$Result/Title.text = "아르카디아 승리" if game.enemy==0 else "발하임의 승리"
		$Result/Detail.text = "%d턴   ·   왕국 HP %d    /    제국 HP %d"%[game.turn,game.hp,game.enemy]
		$Result.show()
		return
	busy = false
	update_hand()
