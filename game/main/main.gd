extends Control

const Battle = preload("res://game/main/battle.gd")
const UI = preload("res://game/main/tiny_ui.gd")
@export_group("Boss Entrance")
## 등장 베기로 잃는 아군 현재 HP의 비율입니다. 0이면 연출만 재생합니다.
@export_range(0.0, 100.0, 0.5, "suffix:%") var entrance_damage_percent := 10.0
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
var hand_tween: Tween
@onready var field = $Field

func _ready():
	game.entrance_damage_percent = entrance_damage_percent
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 5:
		var button = get_node("Card"+str(i))
		button.pivot_offset = button.size * 0.5
		buttons.append(button)
		button.mouse_entered.connect(show_preview.bind(i))
		button.mouse_exited.connect(show_preview.bind(-1))
		button.pressed.connect(commit.bind(i))
	$End.pressed.connect(commit.bind(-1))
	$End.mouse_entered.connect(show_preview.bind(-1))
	$Result/Retry.pressed.connect(restart)
	UI.style_button($End)
	UI.style_button($Result/Retry)
	$Result.draw.connect(draw_result)
	$Result/Detail.add_theme_color_override("font_color",UI.INK)
	$Result/Title.add_theme_color_override("font_color",Color.WHITE)
	$Result/Title.add_theme_font_size_override("font_size",34)
	$Result/Title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.game = game
	update_hand(false)
	get_window().mouse_exited.connect(show_preview.bind(-1))
	$Result.z_index = 2

func draw_result():
	UI.wood($Result,Rect2(280,141,592,363))
	UI.paper($Result,Rect2(308,169,536,299))
	UI.ribbon($Result,Rect2(327,176,498,96),0 if game.hp else 2)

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

func arrange_hand(animated = true):
	if hand_tween:
		hand_tween.kill()
	if animated:
		hand_tween = create_tween().set_parallel()
		hand_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in game.hand.size():
		var card = buttons[i]
		var slot = i - (game.hand.size() - 1) * 0.5
		var destination = Vector2(576 + slot * 130, 519 + slot * slot * 10)
		card.fan_angle = deg_to_rad(slot * 6.0)
		destination.x -= card.size.x * 0.5
		if animated:
			hand_tween.tween_property(card,"position",destination,0.21)
		else:
			card.position = destination

func update_hand(animated = true):
	for i in buttons.size():
		var button = buttons[i]
		button.visible = i<game.hand.size()
		button.disabled = busy
	$End.disabled = busy
	arrange_hand(animated)
	var index = -1
	for i in game.hand.size():
		if buttons[i].is_hovered():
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

func reveal_enemy_action(move):
	var overlay = $EnemyAction
	var card = $EnemyAction/Card
	card.show_enemy_move(move, game.counter_result(move).pivot - game.pivot)
	card.pivot_offset = card.size * 0.5
	var start = field.ENEMY_PORTRAIT.get_center() - card.pivot_offset
	card.position = start
	card.scale = Vector2.ONE * 0.08
	card.rotation = deg_to_rad(14)
	overlay.modulate.a = 0.0
	overlay.show()
	var tween = create_tween()
	tween.tween_property(card,"position",size * 0.5 - card.pivot_offset,0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card,"scale",Vector2.ONE * 1.6,0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card,"rotation",0.0,0.24)
	tween.parallel().tween_property(overlay,"modulate:a",1.0,0.12)
	tween.tween_interval(1.0)
	tween.tween_property(card,"position",start,0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card,"scale",Vector2.ZERO,0.15)
	tween.parallel().tween_property(overlay,"modulate:a",0.0,0.15)
	await tween.finished
	overlay.hide()

func play_boss_entrance():
	var visible_cards := buttons.filter(func(button): return button.visible)
	for button in buttons:
		button.hide()
	$End.hide()
	field.summon_boss()
	await field.entrance_hit
	var damage = game.resolve_entrance()
	if damage > 0:
		field.react("hit", "idle")
		shake_camera()
	await field.entrance_finished
	$End.show()
	for button in visible_cards:
		button.show()

func commit(index):
	if busy or $Result.visible or index>=game.hand.size():
		return
	busy = true
	var move = game.play(index)
	field.animate_track()
	if move.attack:
		field.react("attack", "hit")
		shake_camera()
	field.forecast = move
	field.hover = false
	if not move.healing and (move.attack>=15 or move.breaks):
		field.meteor(1)
	field.queue_redraw()
	for button in buttons:
		button.set_raised(false)
		button.disabled = true
	if index>=0:
		buttons[index].hide()
	$End.disabled = true
	if move.healing:
		await play_boss_entrance()
	elif move.ends or not game.enemy:
		await get_tree().create_timer(0.78).timeout
	if move.ends and game.hp > 0:
		await reveal_enemy_action(move)
		var broken = game.counter(move)
		field.react("hit", "attack")
		field.animate_track()
		shake_camera()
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
