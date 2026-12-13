extends Control

const Art = preload("res://game/main/impact_art.gd")
const Battle = preload("res://game/main/battle.gd")
const UI = preload("res://game/main/tiny_ui.gd")
@export_group("Music")
## 일반 전투곡과 보스 전투곡이 겹쳐서 전환되는 시간입니다.
@export_range(0.1, 5.0, 0.1, "suffix:s") var music_crossfade := 1.5
@export_group("Boss Entrance")
## 등장 베기로 잃는 아군 현재 HP의 비율입니다. 0이면 연출만 재생합니다.
@export_range(0.0, 100.0, 0.5, "suffix:%") var entrance_damage_percent := 10.0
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

var shake: Tween
var game = Battle.new()
var buttons = []
var busy = false
var replay_requested := false
var previewing := false
var hand_tween: Tween
@onready var field = $Field
var guide := preload("res://game/main/battle_guide.gd").new()

func _ready():
	BattleMusic.switch_to(false,music_crossfade)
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
	field.contact.connect(shake_camera)
	add_child(guide)
	update_hand(false)
	get_window().mouse_exited.connect(show_preview.bind(-1))
	$Result.z_index = 2

func draw_result():
	UI.wood($Result,Rect2(280,141,592,363))
	UI.paper($Result,Rect2(308,169,536,299))
	UI.ribbon($Result,Rect2(327,176,498,96),0 if game.hp else 2)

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
	if busy or $Result.visible or guide.visible:
		return
	preview_card(index)

func preview_card(index):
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

func reveal_action(move, index := -1):
	var overlay = $EnemyAction
	var player := index >= 0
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
		card.show_enemy_move(move, game.counter_result(move).pivot - game.pivot)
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
	tween.tween_interval(0.32 if player else 1.0)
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
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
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
	BattleMusic.switch_to(game.boss_active,music_crossfade)
	previewing = false
	busy = false
	update_hand(false)

func play_boss_entrance(preview := false):
	BattleMusic.switch_to(true,music_crossfade)
	guide.help_button.hide()
	var visible_cards := buttons.filter(func(button): return button.visible)
	for button in buttons:
		button.hide()
	$End.hide()
	field.rank_delay = rank_delay
	field.slash_color = slash_color
	field.summon_boss(screen_cut_duration,slash_delay)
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
	guide.help_button.show()
	$End.show()
	for button in visible_cards:
		button.show()

func commit(index):
	if busy or guide.visible or $Result.visible or index>=game.hand.size():
		return
	busy = true
	guide.help_button.disabled = true
	field.hover = false
	$End.disabled = true
	for button in buttons:
		button.disabled = true
	if index >= 0:
		await reveal_action(game.preview(index), index)
	var meteor: bool = index >= 0 and game.hand[index] == Battle.Card.METEOR
	if meteor:
		await field.cast_meteor(1,meteor_fall_time,meteor_color,meteor_scale)
	var move = game.play(index)
	field.waiting_boss = move.healing > 0
	field.animate_track()
	if move.attack:
		strike(1,Art.classify(move.attack,move.breaks,meteor))
	field.forecast = move
	field.queue_redraw()
	for button in buttons:
		button.set_raised(false)
	if move.attack:
		await field.hit_finished
	if move.healing:
		await play_boss_entrance()
	elif not move.attack and (move.ends or not game.enemy):
		await get_tree().create_timer(0.78).timeout
	if move.ends and game.hp > 0:
		await reveal_action(move)
		var dark: bool = move.pattern == Battle.PATTERNS[3]
		if dark:
			await field.cast_meteor(-1,meteor_fall_time,dark_meteor_color,meteor_scale)
		var broken = game.counter(move)
		strike(-1,Art.classify(move.hit,broken,dark))
		field.animate_track()
		field.forecast = game.preview()
		field.queue_redraw()
		await field.hit_finished
	if not game.enemy or not game.hp:
		$Result/Title.text = "아르카디아 승리" if game.enemy==0 else "발하임의 승리"
		$Result/Detail.text = "%d턴   ·   왕국 HP %d    /    제국 HP %d"%[game.turn,game.hp,game.enemy]
		$Result.show()
		return
	busy = false
	guide.help_button.disabled = false
	update_hand()
