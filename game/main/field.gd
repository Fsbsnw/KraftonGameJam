extends Node2D

const Ruins = preload("res://game/main/castle_art.gd")
var castle_stage = [0,0]
var previous_stage = [0,0]
var collapse_age = [1.0,1.0]
const TROOP_SCALE = 260.0 / 168.0
const IDLE = [preload("res://assets/art/kingdom/Blue-Idle.png"),
	preload("res://assets/art/kingdom/Red-Idle.png")]
const GUARD = [preload("res://assets/art/kingdom/Blue-Guard.png"),
	preload("res://assets/art/kingdom/Red-Guard.png")]
const RUN = [preload("res://assets/art/kingdom/Blue-Run.png"),
	preload("res://assets/art/kingdom/Red-Run.png")]
const ATTACK = [preload("res://assets/art/kingdom/Blue-Attack1.png"),
	preload("res://assets/art/kingdom/Red-Attack1.png")]
enum Role { SWORD, SPEAR, BOW }
const ARCHER_IDLE = [preload("res://assets/art/kingdom/Blue-Archer_Idle.png"),
	preload("res://assets/art/kingdom/Red-Archer_Idle.png")]
const ARCHER_SHOOT = [preload("res://assets/art/kingdom/Blue-Archer_Shoot.png"),
	preload("res://assets/art/kingdom/Red-Archer_Shoot.png")]
const ARCHER_RUN = [preload("res://assets/art/kingdom/Blue-Archer_Run.png"),
	preload("res://assets/art/kingdom/Red-Archer_Run.png")]
const LANCER_IDLE = [preload("res://assets/art/kingdom/Blue-Lancer_Idle.png"),
	preload("res://assets/art/kingdom/Red-Lancer_Idle.png")]
const LANCER_RUN = [preload("res://assets/art/kingdom/Blue-Lancer_Run.png"),
	preload("res://assets/art/kingdom/Red-Lancer_Run.png")]
const LANCER_RIGHT_ATTACK = [preload("res://assets/art/kingdom/Blue-Lancer_Right_Attack.png"),
	preload("res://assets/art/kingdom/Red-Lancer_Right_Attack.png")]
const LANCER_RIGHT_DEFENCE = [preload("res://assets/art/kingdom/Blue-Lancer_Right_Defence.png"),
	preload("res://assets/art/kingdom/Red-Lancer_Right_Defence.png")]
const STANDING = [IDLE, LANCER_IDLE, ARCHER_IDLE]
const MOVING = [RUN, LANCER_RUN, ARCHER_RUN]
const STRIKING = [ATTACK, LANCER_RIGHT_ATTACK, ARCHER_SHOOT]
const HIT_POSES = [GUARD, LANCER_RIGHT_DEFENCE, ARCHER_IDLE]
const ACTION_TIME = 0.46
var elapsed := 0.0
var action_left := 0.0
var motions = ["", ""]
var advancing := false
const GOLD = Color("ffce72")
const WHITE = Color("f5f2e9")
const DIM = Color("adbed2")
const DARK = Color("0e1726")
const Hud = preload("res://game/main/battle_hud.gd")
const ENEMY_PORTRAIT = Hud.ENEMY_PORTRAIT
var hud := Hud.new()
var ground := preload("res://game/main/battle_ground.gd").new()
var game
var forecast
var hover = false
var impact = 0.0
var target = 0
var boundary = 576.0
var strike = Vector2.ZERO
const Entrance = preload("res://game/main/boss_entrance.gd")
signal entrance_hit
signal entrance_finished
var intro: Entrance
var screen_cut := ColorRect.new()

func summon_boss(duration: float):
	intro = Entrance.new(lerpf(100,1052,game.territory()), duration)
	hud.hide()
	queue_redraw()

func _advance_intro(delta: float):
	var previous := intro.age
	intro.age += delta
	if previous < intro.hit_time and intro.age >= intro.hit_time:
		entrance_hit.emit()
	intro.frame_field(self)
	intro.update_cut(self, screen_cut)
	queue_redraw()
	if intro.age >= intro.end_time:
		intro = null
		if not game.boss_active:
			$BossView.render_target_update_mode = SubViewport.UPDATE_DISABLED
		transform = Transform2D.IDENTITY
		entrance_finished.emit()

func animate_track():
	hud.game = game
	hud.animate_track()

func _ready():
	add_child(ground)
	hud.font = get_parent().get_theme_default_font()
	add_child(hud)
	screen_cut.hide()
	screen_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_cut.size = Vector2(1152, 648)
	screen_cut.material = ShaderMaterial.new()
	screen_cut.material.shader = preload("res://game/main/screen_cut.gdshader")
	add_child(screen_cut)

func react(player: String, empire: String):
	motions = [player, empire]
	action_left = ACTION_TIME

func _process(delta):
	if not game:
		return
	if intro:
		_advance_intro(delta)
	if intro:
		delta *= intro.motion_speed()
	var goal = lerpf(100,1052,game.territory())
	if (intro or game.boss_active) and game.enemy > 0:
		var swing = 1.0-action_left/ACTION_TIME if motions[1]=="attack" and action_left>0 else 0.0
		if intro:
			swing = intro.swing()
		$BossView/Knight.pose(elapsed, intro != null and intro.age < Entrance.STOP, swing,
			intro.rear() if intro else 0.0)
	elif game.boss_active:
		$BossView.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for team in 2:
		var life = game.hp if team == 0 else game.enemy
		var stage = Ruins.stage_for_hp(life)
		if stage != castle_stage[team]:
			previous_stage[team] = castle_stage[team]
			castle_stage[team] = stage
			collapse_age[team] = 0.0
		else:
			collapse_age[team] += delta
	var previous_frame = int(elapsed * 60)
	elapsed += delta
	action_left = maxf(0, action_left - delta)
	advancing = not is_equal_approx(goal,boundary)
	hud.sync(self, delta)
	ground.sync(elapsed)
	if previous_frame != int(elapsed * 60) or action_left > 0:
		queue_redraw()
	if impact>0 or not is_equal_approx(goal,boundary):
		impact = maxf(0,impact-delta)
		boundary = move_toward(boundary,goal,delta*650)
		queue_redraw()

func meteor(side):
	target = side
	strike = Vector2(clampf(boundary+side*100,100,1052),238)
	impact = 0.68

var formation_seed := RandomNumberGenerator.new().randi()
var arrows: Array[Vector2] = []

func role_for(index: int) -> Role:
	if index < 3:
		return Role.SWORD
	if index >= 6:
		return Role.BOW
	return Role.SPEAR

func soldier(pos: Vector2, side: int, index: int):
	var team = 0 if side < 0 else 1
	var role = role_for(index)
	var motion = motions[team]
	var progress = 1.0 - action_left / ACTION_TIME
	var phase = elapsed * 9.0 + index * 1.7
	var sheet: Texture2D = STANDING[role][team]
	var angle = 0.0
	var tint = Color.WHITE
	if intro and side > 0:
		if intro.age < 0.8 or intro.age > intro.return_time:
			sheet = MOVING[role][team]
	elif intro and side < 0 and intro.age >= 0.46:
		sheet = STANDING[role][team]
		if intro.age >= intro.hit_time and action_left > 0 and motion == "hit":
			sheet = HIT_POSES[role][team]
			phase = progress * sheet.get_width() / sheet.get_height()
			pos.x -= 18.0 * sin(PI * sqrt(progress))
			if progress < 0.24:
				tint = Color(1.8, 0.82, 0.82)
	elif action_left > 0 and motion == "attack":
		sheet = STRIKING[role][team]
		phase = progress * sheet.get_width() / sheet.get_height()
		if role != Role.BOW:
			pos.x -= side * sin(progress * PI) * 10
	elif action_left > 0 and motion == "hit":
		sheet = HIT_POSES[role][team]
	elif advancing:
		sheet = MOVING[role][team]
		phase *= 1.6
	elif not intro and game.hp > 0 and game.enemy > 0:
		# Paired fighters share a beat. Only presentation uses this seed.
		var beat := elapsed / (0.89 + 0.12 * index) + index * 0.43
		var rhythm := hash(Vector3i(formation_seed, index, floori(beat)))
		var u := fposmod(beat, 1.0) / (0.60 + 0.04 * (rhythm % 8))
		if role == Role.SWORD and u < 1.0:
			if team == (rhythm >> 4 & 1):
				sheet = ATTACK[team]
				phase = u * 4
				pos.x -= side * sin(PI * u) * 11
			else:
				sheet = GUARD[team]
				phase = u * 6
				pos.x += side * sin(PI * u) * 5
		elif role == Role.SPEAR:
			var thrust := fposmod(beat + team * 0.51, 1.0) / 0.55
			if thrust < 1.0:
				sheet = LANCER_RIGHT_ATTACK[team]
				phase = thrust * 3
				pos.x -= side * sin(PI * thrust) * 29
		elif role == Role.BOW:
			var shot := fposmod(beat + team * 0.37, 1.0) * (0.89 + 0.12 * index)
			if shot < 0.96:
				sheet = ARCHER_SHOOT[team]
				phase = shot / 0.12
			if shot >= 0.60 and shot < 1.30:
				var start := pos + Vector2(-side * 22, -31)
				var end := Vector2(boundary - side * (22 + rhythm % 35), 182 + (rhythm % 3) * 67)
				arrows.append_array([start, end, Vector2((shot - 0.60) / 0.70, 48 + rhythm % 32)])
	if not intro and action_left > 0 and motion == "hit" and index < 9:
		var recoil = clampf((progress - 0.34) * 2.0, 0, 1)
		pos.x += side * sin(recoil * PI) * 10
		if recoil > 0 and recoil < 0.45:
			tint = Color(1.8, 0.82, 0.82)
	if side == target and impact > 0 and absf(pos.x - strike.x) < 180:
		var t = maxf(0, 0.48 - impact)
		var power = 1.0 - absf(pos.x - strike.x) / 240.0
		pos += Vector2(side*165*t, 860*t*(t-0.48))*power
		angle = side*TAU*t/0.48
	var frame_size = sheet.get_height()
	var frame = int(phase) % floori(float(sheet.get_width()) / frame_size)
	draw_set_transform(pos.round(),angle,Vector2(-side,1))
	var extent = roundf(frame_size * 40.0 * TROOP_SCALE / 192.0)
	draw_texture_rect_region(sheet, Rect2(-extent,-extent-22,extent*2,extent*2),
		Rect2(frame * frame_size,0,frame_size,frame_size),tint)
	draw_set_transform(Vector2.ZERO)

const CASTLE_SCALE = Vector2(218.0/320.0,174.0/256.0)

func draw_castle(team: int):
	var stage: int = castle_stage[team]
	var age: float = collapse_age[team]
	var origin = Vector2(-2 if team == 0 else 936,82)
	if stage > previous_stage[team] and age < 0.22:
		origin.x += roundf(5*cos(age*72)*(1-age/0.22))
	draw_set_transform(origin,0,CASTLE_SCALE)
	draw_texture(Ruins.CASTLES[team][stage],Vector2.ZERO)
	if stage > previous_stage[team]:
		Ruins.draw_effects(self, previous_stage[team], stage, age)
	draw_set_transform(Vector2.ZERO)

func draw_volley():
	for i in range(0, arrows.size(), 3):
		var start := arrows[i]
		var end := arrows[i+1]
		var t := arrows[i+2].x
		var height := arrows[i+2].y
		var tip := start.lerp(end,t) + Vector2.UP * (4.0 * height * t * (1.0-t))
		var direction := (end - start + Vector2(0, 4.0 * height * (2.0*t-1.0))).normalized()
		draw_set_transform(tip.round(),direction.angle())
		draw_line(Vector2(-30,0),Vector2.ZERO,Color(1,0.91,0.58,0.46),2)
		draw_line(Vector2(-17,0),Vector2.ZERO,DARK,3)
		draw_line(Vector2(-14,0),Vector2.ZERO,GOLD,1)
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-3),Vector2(2,0),Vector2(-5,3)]),WHITE)
	draw_set_transform(Vector2.ZERO)

func battlefield():
	arrows.clear()
	draw_castle(0)
	draw_castle(1)
	for side in [-1,1]:
		var life = game.hp if side<0 else game.enemy
		var count = ceili(life*0.12)
		var span = boundary-100 if side<0 else 1052-boundary
		var depth := clampf(span - 129, 125, 338)
		for row in 3:
			if side == 1 and game.boss_active and row == 1:
				continue
			for i in range(row,count,3):
				var seed_value := hash(Vector3i(formation_seed,side,i))
				var offset := 27.0 + seed_value % 9 - 4
				var y := 181.0 + row * 67 + hash(Vector2i(formation_seed,row)) % 13 - 6
				if i >= 6:
					offset = depth * (0.61 if i < 9 else 0.94) + seed_value % 49 - 24
					y += (14 if i < 9 else -9) + (seed_value >> 8) % 19 - 9
				elif i >= 3:
					offset = 83.0 + seed_value % 17 - 8
					y += 19 + (seed_value >> 8) % 9
				else:
					y += (seed_value >> 8) % 13 - 6
				var pos := Vector2(boundary+side*offset,y)
				if intro and side > 0:
					var lane := row - 1 if row != 1 else (1 if i % 2 else -1)
					pos += Vector2(32, lane * (76 if row == 1 else 32)) * intro.clear_path()
				soldier(pos,side,i)
	draw_volley()
	if (intro or game.boss_active) and game.enemy > 0:
		draw_boss()
	if impact>0:
		var pos = strike+Vector2(360*target,-650)*maxf(0,impact-0.48)
		var color = Color("b294ff") if target<0 else Color("ff993e")
		if impact>0.48:
			draw_line(pos,pos+Vector2(42*target,-74),color,19,true)
			draw_circle(pos,17,GOLD)
		else:
			var t = 0.48-impact
			draw_arc(pos,12+t*185,0,TAU,58,Color(color,impact*2),5,true)
			for i in 18:
				var v = Vector2.RIGHT.rotated(i*TAU/18)*t*(120+i%4*42)
				draw_circle(pos+v,impact*9,color)

func draw_boss():
	var pos := Vector2(minf(boundary+106,1040),286).round()
	var tilt := 0.0
	if intro:
		intro.draw_dust(self)
		pos = intro.boss_position().lerp(pos, smoothstep(intro.return_time, intro.end_time, intro.age))
		tilt = intro.rear() * 0.32
	draw_set_transform(pos, 0, Vector2(1, 0.14))
	draw_circle(Vector2.ZERO, 58, Color(0.10,0.09,0.2,0.36))
	# Rotate about the hind hooves so they stay planted during the halt.
	draw_set_transform(pos + Vector2(36,0), tilt, Vector2(2,2))
	var sprite = $BossView/Knight.sprite
	draw_texture(sprite if sprite else $BossView.get_texture(), Vector2(-114,-86))
	draw_set_transform(Vector2.ZERO)
	if intro:
		intro.draw_impact(self)

func _draw():
	if not game:
		return
	battlefield()
	if intro:
		intro.draw_bars(self)
