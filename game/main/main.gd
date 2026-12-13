extends Control

const Art = preload("res://game/main/impact_art.gd")
const Battle = preload("res://game/main/battle.gd")
const UI = preload("res://game/main/tiny_ui.gd")
@export_group("Tutorial")
## 강조 영역의 이동과 크기 변경 속도입니다. 1배는 0.32초입니다.
@export_range(0.25, 4.0, 0.05, "suffix:x") var tutorial_focus_speed := 1.0
## 초당 표시할 글자 수입니다. 0이면 즉시 표시합니다.
@export_range(0,100,1) var tutorial_chars_per_second := 32
@export_group("Music")
## 일반 전투곡과 보스 전투곡이 겹쳐서 전환되는 시간입니다.
@export_range(0.1, 5.0, 0.1, "suffix:s") var music_crossfade := 1.5
@export_group("Boss Rules")
## 적 HP가 이 값 이하가 되면 처음 한 번 보스가 등장합니다.
@export_range(1,99,1) var boss_trigger_hp := 25
## 등장 직후의 적 HP입니다. 피해 직후의 HP보다 낮아지지 않습니다.
@export_range(1,100,1) var boss_restore_hp := 50
## 카드 효과와 피해 보너스를 계산한 뒤 적용합니다.
@export_range(0.0,5.0,0.05,"suffix:x") var boss_attack_multiplier := 1.5
## 등장 베기로 잃는 아군 현재 HP의 비율입니다. 0이면 연출만 재생합니다.
@export_range(0.0, 100.0, 0.5, "suffix:%") var entrance_damage_percent := 10.0
@export_group("Boss Entrance")
@export_range(0.0,1.0,0.01) var boss_slow_motion := 0.12
@export_range(0.0,0.5,0.01,"suffix:s") var boss_hit_pause := 0.10
@export_range(0.15,3.0,0.05,"suffix:s") var boss_after_hit := 0.6
@export_range(0.1,2.0,0.01,"suffix:s") var boss_return_duration := 0.57
@export_range(0.0,1.5,0.05) var boss_zoom_strength := 1.0
@export_range(0,120,1,"suffix:px") var boss_letterbox := 84
## 검기가 화면을 가르기 시작해 충격과 함께 닫힐 때까지의 시간.
@export_range(0.1, 3.0, 0.01, "suffix:s") var screen_cut_duration := 0.60
## 보스 등장과 일반 횡베기의 사선 분리 시작 시점 보정(초). 음수는 앞당기고 0은 기존 타이밍입니다.
@export_range(-0.14, 0.25, 0.005, "suffix:s") var slash_delay := -0.04
## 앞발이 닿을 때 재생하는 폭발의 배율입니다. 0이면 폭발만 끕니다.
@export_range(0.0, 5.0, 0.05) var landing_blast_scale := 1.35
@export_group("Impact")
## 각 항목의 X는 정지 시간(초), Y는 흔들림 크기(px), Z는 흔들림 시간(초)입니다.
@export var normal_hit := Vector3(0.04,3,0.10)
@export var heavy_hit := Vector3(0.07,7,0.16)
@export var break_hit := Vector3(0.10,12,0.23)
@export var meteor_hit := Vector3(0.13,16,0.32)
@export var boss_hit := Vector3(0.16,21,0.40)
@export_range(0,1,0.05) var flash_strength := 0.72
@export_range(0,0.06,0.005,"suffix:s") var rank_delay := 0.035
@export_range(0.3,1.5,0.05,"suffix:s") var meteor_fall_time := 0.70
## 양측 메테오의 운석과 화염 꼬리 크기입니다. 낙하 시간, 착탄 범위와 피해는 유지합니다.
@export_range(0.1, 5.0, 0.05) var meteor_scale := 1.0
@export var slash_color := Color("ff4729")
@export var meteor_color := Color("ff983b")
@export var dark_meteor_color := Color("b294ff")
@export_group("Landing Sand")
## 착지 시 먼지 크기와 모래가 퍼지는 거리의 배율입니다.
@export_range(0.0, 3.0, 0.05) var sand_scale := 1.65
## 1배속은 0.43초입니다. 값이 클수록 빠르게 퍼집니다.
@export_range(0.5, 4.0, 0.05) var sand_speed := 1.8
@export_group("Landing Camera Shake")
## 앞발이 지면에 닿을 때의 진폭입니다. 0이면 끕니다.
@export_range(0.0, 32.0, 0.5, "suffix:px") var landing_shake := 13.0
@export_range(0.0, 0.6, 0.01, "suffix:s") var landing_duration := 0.21
@export_range(1.0, 35.0, 0.5, "suffix:Hz") var landing_frequency := 14.0
@export_group("Camera Shake")
## HP 피해 시 카메라의 최대 이동 거리. 0이면 흔들림을 끕니다.
@export_range(0.0, 24.0, 0.5, "suffix:px") var shake_strength := 5.0
## 흔들림이 잦아들기까지 걸리는 시간.
@export_range(0.0, 1.0, 0.01, "suffix:s") var shake_duration := 0.18
## 초당 흔들림 횟수.
@export_range(1.0, 40.0, 1.0, "suffix:Hz") var shake_frequency := 19.0

signal deal_finished
const FX = preload("res://game/main/pixel_fx.gd")
var victory_age := 2.0
const CardView = preload("res://game/main/card.gd")
const DECK_CENTER := Vector2(106,553)
const DECK_SCALE := 0.62
const REFLOW_DURATION := 0.30
var pile := Control.new()
var pending_draws := 0
var shake: Tween
var game = Battle.new()
var buttons = []
var busy = false
var replay_requested := false
var previewing := false
var hand_tween: Tween
@onready var field = $Field
@onready var sound = get_node("/root/SoundDesk")
var guide := preload("res://game/main/battle_guide.gd").new()

func _ready():
	if not sound.enabled:
		BattleMusic.switch_to(false,music_crossfade)
	game.entrance_damage_percent = entrance_damage_percent
	game.boss_trigger_hp = boss_trigger_hp
	game.boss_restore_hp = boss_restore_hp
	game.boss_attack_multiplier = boss_attack_multiplier
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$End.pressed.connect(commit.bind(-1))
	$End.mouse_entered.connect(show_preview.bind(-1))
	$Result/Panel/Retry.pressed.connect(restart)
	UI.style_button($End)
	UI.style_button($Result/Panel/Retry)
	$Result.draw.connect(draw_fireworks)
	$Result/Panel.draw.connect(draw_result)
	$Result/Panel/Detail.add_theme_color_override("font_color",UI.INK)
	$Result/Panel/Title.add_theme_color_override("font_color",Color.WHITE)
	$Result/Panel/Title.add_theme_font_size_override("font_size",34)
	$Result/Panel/Title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.game = game
	field.contact.connect(shake_camera)
	add_child(guide)
	sound.begin(false)
	for b in [$End,$Result/Panel/Retry,guide.skip,guide.advance,guide.finish,guide.previous]:
		sound.wire(b)
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.position = DECK_CENTER
	pile.draw.connect(draw_pile)
	add_child(pile)
	deal_hand(0)
	get_window().mouse_exited.connect(show_preview.bind(-1))
	$Result.z_index = 2

func draw_fireworks():
	if victory_age < 2.0:
		FX.draw($Result, FX.FIREWORK_BURST, Vector2(219, 230), victory_age / 1.6, 1.65, false, Color("ffdd88"))
		FX.draw($Result, FX.FIREWORK_BURST, Vector2(933, 287), (victory_age - 0.32) / 1.6, 1.65, true, Color("91eaff"))

func draw_result():
	UI.wood($Result/Panel,Rect2(280,141,592,363))
	UI.paper($Result/Panel,Rect2(308,169,536,299))
	UI.ribbon($Result/Panel,Rect2(327,176,498,96),0 if game.hp else 2)

func show_result():
	var panel := $Result/Panel
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 0.82
	panel.modulate.a = 0.0
	$Result.color.a = 0.0
	$Result.show()
	panel.queue_redraw()
	var tween := create_tween()
	tween.tween_property($Result,"color:a",0.91,0.21)
	tween.parallel().tween_property(panel,"modulate:a",1.0,0.14).set_delay(0.06)
	tween.parallel().tween_property(panel,"scale",Vector2.ONE*1.055,0.21).set_delay(0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel,"scale",Vector2.ONE*0.982,0.11).set_trans(Tween.TRANS_SINE)
	tween.tween_property(panel,"scale",Vector2.ONE,0.1).set_trans(Tween.TRANS_SINE)

func restart():
	get_tree().reload_current_scene()

func strike(side: int, kind: int):
	var profile: Vector3 = [normal_hit,heavy_hit,break_hit,meteor_hit,boss_hit][kind]
	field.rank_delay = rank_delay
	field.flash_strength = flash_strength
	field.slash_color = slash_color
	field.react("hit" if side < 0 else "attack", "attack" if side < 0 else "hit",kind,profile,slash_delay)

func shake_camera(profile: Vector3):
	if shake:
		shake.kill()
	$Camera2D.offset = Vector2.ZERO
	var amplitude := minf(profile.y,shake_strength)
	var duration := minf(profile.z,shake_duration)
	if amplitude <= 0 or duration <= 0:
		return
	shake = create_tween()
	shake.tween_method(shake_frame.bind(amplitude,duration), 0.0, 1.0, duration)

func shake_frame(progress: float, amplitude: float, duration: float):
	var phase = TAU * shake_frequency * duration * progress
	var direction = Vector2(sin(phase), cos(phase * 0.73))
	$Camera2D.offset = direction.limit_length() * amplitude * (1.0 - progress)

func ensure_slots():
	while buttons.size() < maxi(5,game.hand.size()):
		var i := buttons.size()
		var button = get_node_or_null("Card"+str(i))
		if not button:
			button = $Card0.duplicate(0)
			button.set_script($Card0.get_script())
			button.name = "Card"+str(i)
			add_child(button)
			move_child(button,$End.get_index())
		button.pivot_offset = button.size * 0.5
		buttons.append(button)
		button.mouse_entered.connect(show_preview.bind(i))
		button.mouse_exited.connect(show_preview.bind(-1))
		button.pressed.connect(commit.bind(i))

func draw_pile():
	var count: int = game.deck.size() + pending_draws
	var rect := Rect2(Vector2(-80,-100)*DECK_SCALE,Vector2(160,200)*DECK_SCALE)
	if count == 0:
		pile.draw_texture_rect_region(CardView.ATLAS,rect,Rect2(1280,0,320,400),Color(0.42,0.46,0.55,0.65))
	for i in range(mini(3,count-1),-1,-1):
		var layer := Rect2(rect.position + Vector2(-2,3)*i,rect.size)
		pile.draw_texture_rect_region(CardView.ATLAS,layer,Rect2(1280,0,320,400))
	pile.draw_circle(Vector2(34,47),17,UI.INK)
	pile.draw_circle(Vector2(34,47),15,Color("efbc61"))
	pile.draw_circle(Vector2(34,47),13,Color("2c3e52"))
	pile.draw_string(get_theme_default_font(),Vector2(17,53),str(count),HORIZONTAL_ALIGNMENT_CENTER,34,17,Color.WHITE)

func deal_hand(first: int):
	busy = true
	pending_draws = game.hand.size() - first
	update_hand(first > 0, first)
	var deal := create_tween().set_parallel()
	for i in range(first, game.hand.size()):
		var card = buttons[i]
		var target: Vector2 = card.position
		card.face_down = true
		card.z_index = 2
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deal_frame(0.0,card,target)
		var delay := (i-first)*0.075
		deal.tween_callback(take_from_pile).set_delay(delay)
		deal.tween_method(deal_frame.bind(card,target),0.0,1.0,0.48).set_delay(delay)
	await deal.finished
	for i in range(first, game.hand.size()):
		buttons[i].z_index = 0
		buttons[i].mouse_filter = Control.MOUSE_FILTER_STOP
	busy = false
	update_hand(false)
	deal_finished.emit()

func take_from_pile():
	sound.cue(7)
	pending_draws -= 1
	pile.queue_redraw()

func deal_frame(t: float, card, target: Vector2):
	var start: Vector2 = DECK_CENTER - card.pivot_offset
	var travel := 1.0 - pow(1.0-t,2)
	card.position = start.lerp(target,travel) - Vector2(0,112*sin(PI*t))
	card.rotation = lerpf(-card.fan_angle,0.0,travel) - 0.14*sin(PI*t)
	var flip := smoothstep(0.22,0.82,t)
	card.face_down = flip < 0.5
	var zoom := lerpf(DECK_SCALE,1.0,travel) + 0.10*sin(PI*t)
	card.scale = Vector2(maxf(0.01,absf(cos(PI*flip))),1.0)*zoom

func arrange_hand(animated = true, first_draw = -1):
	if hand_tween:
		hand_tween.kill()
	if animated:
		hand_tween = create_tween().set_parallel()
		hand_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in game.hand.size():
		var card = buttons[i]
		var slot = (i - (game.hand.size() - 1) * 0.5) * minf(1.0,4.52/maxi(1,game.hand.size()-1))
		var destination = Vector2(576 + slot * 130, 499 + slot * slot * 4)
		var angle := deg_to_rad(slot * 6.0)
		card.compact = game.hand.size() > 5 and i < game.hand.size()-1
		destination.x -= card.size.x * 0.5
		if animated and (first_draw < 0 or i < first_draw):
			hand_tween.tween_property(card,"position",destination,REFLOW_DURATION)
			hand_tween.tween_property(card,"fan_angle",angle,REFLOW_DURATION)
		else:
			card.position = destination
			card.fan_angle = angle

func update_hand(animated = true, first_draw = -1):
	pile.queue_redraw()
	ensure_slots()
	for i in buttons.size():
		var button = buttons[i]
		button.visible = i<game.hand.size()
		button.disabled = busy
		if button.visible:
			var id = game.hand[i]
			button.update_card(id, game.cost(id), game.played >= 3, false, game.can_play(i))
	$End.disabled = busy
	arrange_hand(animated, first_draw)
	var index = -1
	for i in game.hand.size():
		if buttons[i].is_hovered():
			index = i
	show_preview(index)

func show_preview(index):
	if busy or $Result.visible or guide.visible:
		return
	if index >= 0 and index < game.hand.size():
		sound.cue(3)
	preview_card(index)

func preview_card(index):
	if index>=game.hand.size():
		index = -1
	field.hover = index>=0
	field.forecast = game.preview(index)
	field.hud.queue_redraw()
	for i in game.hand.size():
		buttons[i].set_raised(i == index)

func reveal_action(move, index := -1):
	var overlay = $EnemyAction
	var player := index >= 0
	sound.cue(4 if player else 9)
	var card = buttons[index] if player else $EnemyAction/Card
	$EnemyAction/Card.visible = not player
	card.pivot_offset = card.size * 0.5
	var start = card.position
	var destination = field.ENEMY_PORTRAIT.get_center() - card.pivot_offset
	if player:
		if hand_tween:
			hand_tween.kill()
		# Transfer the paper's hover transform to its button without a jump.
		var pose = card.visual_transform(card.lift)
		card.set_raised(false)
		if card.lift_tween:
			card.lift_tween.kill()
		card.lift = 0.0
		card.fan_angle = 0.0
		card.rotation = pose.get_rotation()
		card.scale = pose.get_scale()
		card.position += pose * card.pivot_offset - card.pivot_offset
		card.z_index = 3
		destination = Vector2(576, 230) - card.pivot_offset
	else:
		card.update_card(move.id,move.price,true,false,true)
		card.show_enemy_effect(move)
		card.position = destination
		card.scale = Vector2.ONE * 0.08
		card.rotation = deg_to_rad(14)
	overlay.modulate.a = 0.0
	overlay.show()
	var tween = create_tween()
	tween.tween_property(card,"position",size * 0.5 - card.pivot_offset,0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card,"scale",Vector2.ONE * 1.6,0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card,"rotation",0.0,0.24)
	tween.parallel().tween_property(overlay,"modulate:a",1.0,0.12)
	tween.tween_interval(0.32 if player else 0.55)
	tween.tween_callback(sound.cue.bind(5 if player else 10))
	tween.tween_property(card,"position",destination,0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card,"scale",Vector2.ZERO,0.15)
	tween.parallel().tween_property(overlay,"modulate:a",0.0,0.15)
	await tween.finished
	overlay.hide()
	if player:
		card.hide()
		card.position = start
		card.scale = Vector2.ONE
		card.z_index = 0

func _unhandled_input(event: InputEvent):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F2 and not guide.visible:
		guide.open()
	elif OS.is_debug_build() and event.keycode == KEY_F1:
		preview_boss()

func preview_boss():
	if guide.visible:
		return
	if previewing:
		replay_requested = true
		return
	if busy or $Result.visible:
		return
	previewing = true
	busy = true
	field.hover = false
	replay_requested = true
	while replay_requested:
		replay_requested = false
		await play_boss_entrance(true)
	if not sound.enabled:
		BattleMusic.switch_to(game.boss_active,music_crossfade)
	previewing = false
	busy = false
	update_hand(false)

func play_boss_entrance(preview := false):
	pile.hide()
	if not sound.enabled:
		BattleMusic.switch_to(true,music_crossfade)
	var visible_cards := buttons.filter(func(button): return button.visible)
	for button in buttons:
		button.hide()
	$End.hide()
	field.rank_delay = rank_delay
	field.slash_color = slash_color
	field.summon_boss(screen_cut_duration,slash_delay)
	field.intro.configure(boss_slow_motion,boss_hit_pause,boss_after_hit,boss_return_duration,boss_zoom_strength,boss_letterbox)
	field.intro.blast_scale = landing_blast_scale
	field.intro.sand_scale = sand_scale
	field.intro.sand_speed = sand_speed
	field.intro.shake_amplitude = landing_shake
	field.intro.shake_duration = landing_duration
	field.intro.shake_frequency = landing_frequency
	await field.entrance_hit
	var show_impact = true if preview else game.resolve_entrance() > 0
	if show_impact:
		strike(-1,Art.Kind.BOSS)
	await field.entrance_finished
	pile.show()
	$End.show()
	for button in visible_cards:
		button.show()

func commit(index):
	if busy or guide.visible or $Result.visible:
		return
	if not game.can_play(index):
		sound.cue(6)
		return
	busy = true
	var kept: int = game.hand.size() - int(index >= 0)
	field.hover = false
	$End.disabled = true
	for button in buttons:
		button.disabled = true
	var move = await resolve_card(index)
	if move.ends and game.hp and game.enemy:
		game.next_turn()
		UI.set_caption($End,"제국 행동 중")
		field.animate_track()
		await get_tree().create_timer(0.38,false).timeout
		while game.enemy_turn and game.hp and game.enemy:
			var choice: int = game.choose_card()
			await resolve_card(choice)
			if game.turn_over:
				game.next_turn()
				field.animate_track()
				sound.cue(12)
				sound.cue(35,0,0.12)
		UI.set_caption($End,"턴 종료   ›")
	if not game.enemy or not game.hp:
		sound.finish(game.enemy==0)
		$Result/Panel/Title.text = "아르카디아 승리" if game.enemy==0 else "발하임의 승리"
		$Result/Panel/Detail.text = "%d턴   ·   왕국 HP %d    /    제국 HP %d"%[game.turn,game.hp,game.enemy]
		show_result()
		if not game.enemy:
			create_tween().tween_method(animate_victory, 0.0, 2.0, 2.0)
		return
	if not move.ends and index >= 0:
		# Buttons stay bound to slots. Carry the surviving cards' poses across the gap.
		for i in range(index, kept):
			buttons[i].position = buttons[i+1].position
			buttons[i].fan_angle = buttons[i+1].fan_angle
	if move.ends or game.hand.size() > kept:
		await deal_hand(0 if move.ends else kept)
	else:
		busy = false
		update_hand()

func resolve_card(index: int) -> Dictionary:
	var enemy_turn: bool = game.enemy_turn
	var side := -1 if enemy_turn else 1
	var predicted = game.preview(index)
	if index >= 0:
		await reveal_action(predicted,-1 if enemy_turn else index)
	var meteor: bool = predicted.id == Battle.Card.METEOR
	if meteor:
		await field.cast_meteor(side,meteor_fall_time,dark_meteor_color if enemy_turn else meteor_color,meteor_scale)
	var before = sound.snapshot(game)
	var move = game.play(index)
	sound.on_action(game,before,move,enemy_turn)
	if game.enemy > before.enemy:
		field.restore_age[1] = 0.0
	field.waiting_boss = move.summons
	field.animate_track()
	field.forecast = move
	field.queue_redraw()
	if not enemy_turn:
		for button in buttons:
			button.set_raised(false)
			if move.ends:
				button.hide()
	if move.attack:
		strike(side,Art.classify(move.attack,move.swings,meteor))
		await field.hit_finished
	if move.summons:
		await play_boss_entrance()
	elif not move.attack or enemy_turn:
		await get_tree().create_timer(0.33,false).timeout
	return move

func animate_victory(age: float):
	victory_age = age
	$Result.queue_redraw()
