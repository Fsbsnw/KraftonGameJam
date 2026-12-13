extends Node2D

const Art = preload("res://game/main/impact_art.gd")
const FX = preload("res://game/main/pixel_fx.gd")
var restore_age := [1.0, 1.0]

const HIT_DURATION := 0.36
const STRIKE_DELAY := 0.15
var windup_time := STRIKE_DELAY
var meteor_scale := 1.0
var hit_age := 1.0
var hit_side := 0
var hit_count := 0
var visible_counts := [0,0]
var boss_strike := false
var boss_target := false
var sparks := PackedVector2Array()

const Ruins = preload("res://game/main/castle_art.gd")
var castle_stage = [0,0]
var previous_hp := preload("res://game/main/battle.gd").MAX_HP.duplicate()
@onready var audio = get_node("/root/SoundDesk")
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
signal contact(profile: Vector3)
signal hit_finished
signal landed
var flash := ColorRect.new()
var flash_strength := 0.72
var rank_delay := 0.035
var slash_color := Color("ff4729")
var rock_color := Color("ff983b")
var hit_profile := Vector3.ZERO
var hit_kind := Art.Kind.NORMAL
var hit_pending := false
var stop_left := 0.0
var flash_age := 1.0
var cast_left := 0.0
var meteor_overlay := Node2D.new()
var fall_time := 0.7
var impact := 0.0
var spark_times := PackedFloat32Array()
var waiting_boss := false
var target = 0
var boundary = 576.0
var strike = Vector2.ZERO
const Entrance = preload("res://game/main/boss_entrance.gd")
signal entrance_hit
signal entrance_finished
var intro: Entrance
var screen_cut := ColorRect.new()

func summon_boss(duration: float, delay := 0.0):
	audio.cue(42)
	waiting_boss = false
	intro = Entrance.new(lerpf(100,1052,game.territory()), duration, delay)
	hud.hide()
	queue_redraw()

func _advance_intro(delta: float):
	var previous := intro.age
	intro.age += delta
	if previous < Entrance.RIDE and intro.age >= Entrance.RIDE:
		audio.cue(47)
		for step in 5:
			audio.cue(46,0,step*0.195)
	if previous < Entrance.STOP and intro.age >= Entrance.STOP:
		audio.cue(43)
		audio.cue(44,0,0.16)
	if previous < Entrance.LAND and intro.age >= Entrance.LAND:
		audio.cue(45)
		audio.cue(48)
	if previous < intro.hit_time and intro.age >= intro.hit_time:
		audio.cue(49)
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
	for i in 24:
		arrows.append(Flight.new())
	Art.prepare()
	add_child(ground)
	hud.font = get_parent().get_theme_default_font()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.material = ShaderMaterial.new()
	flash.material.shader = preload("res://game/main/impact_frame.gdshader")
	flash.hide()
	add_child(flash)
	add_child(hud)
	screen_cut.hide()
	screen_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_cut.size = Vector2(1152, 648)
	screen_cut.material = ShaderMaterial.new()
	screen_cut.material.shader = preload("res://game/main/screen_cut.gdshader")
	add_child(screen_cut)
	meteor_overlay.z_index = 10
	meteor_overlay.hide()
	meteor_overlay.draw.connect(draw_meteor_cast)
	add_child(meteor_overlay)

func react(player: String, empire: String, kind := Art.Kind.NORMAL, profile := Vector3.ZERO, delay := 0.0):
	hit_kind = kind
	hit_profile = profile
	hit_pending = true
	motions = [player, empire]
	action_left = ACTION_TIME
	# HP is already settled here. Keep the pre-hit ranks through the impact.
	hit_side = -1 if player == "hit" else 1 if empire == "hit" else 0
	hit_count = visible_counts[0 if hit_side < 0 else 1]
	boss_strike = hit_side < 0 and (intro != null or game.boss_active)
	boss_target = hit_side > 0 and game.boss_active and not game.enemy
	windup_time = maxf(0.01, STRIKE_DELAY + delay) if boss_strike else STRIKE_DELAY
	hit_age = -windup_time
	if kind == Art.Kind.METEOR or intro:
		begin_contact()

func begin_contact():
	hit_age = 0.0
	stop_left = clampf(hit_profile.x,0,0.4)
	if hit_kind == Art.Kind.METEOR:
		impact = 0.58
	else:
		strike = Vector2(boundary+hit_side*36,238)
	contact.emit(hit_profile)
	if hit_kind >= Art.Kind.BREAK and flash_strength > 0:
		flash_age = 0.0
		flash.material.set_shader_parameter("strength",flash_strength)
		flash.material.set_shader_parameter("slash",slash_color)
		flash.material.set_shader_parameter("contact",(transform*strike)/Vector2(1152,648))
		flash.material.set_shader_parameter("step_id",0)
		flash.scale = Vector2.ONE/scale
		flash.position = (-position+Vector2(-32,84 if intro else 74))*flash.scale
		flash.size = Vector2(1216,480 if intro else 282)
		flash.show()
	queue_redraw()

func hit_end() -> float:
	return HIT_DURATION + (3*rank_delay if boss_strike else 0.0)

func cast_meteor(side: int, duration: float, color: Color, size_multiplier := 1.0):
	meteor_scale = size_multiplier
	target = side
	rock_color = color
	strike = Vector2(clampf(boundary+side*100,100,1052),238)
	fall_time = duration
	cast_left = duration
	meteor_overlay.show()
	meteor_overlay.queue_redraw()
	await landed
	audio.cue(30)

func draw_meteor_cast():
	var progress := 1.0-cast_left/fall_time
	var darkness := smoothstep(0,0.46,progress)*(1.0-smoothstep(0.82,1,progress))
	meteor_overlay.draw_set_transform_matrix(meteor_overlay.get_global_transform_with_canvas().affine_inverse())
	meteor_overlay.draw_rect(get_viewport_rect().grow(2),Color(0,0,0,darkness))
	meteor_overlay.draw_set_transform(Vector2.ZERO)
	FX.draw(meteor_overlay, FX.MANA_BURST, strike + Vector2(0, 44), progress, 1.55, false, rock_color)
	Art.meteor(meteor_overlay,strike,-0.7*cast_left/fall_time,rock_color,meteor_scale)

func update_effects(delta: float) -> bool:
	if flash.visible:
		flash_age += delta
		if flash_age >= 0.05:
			flash.hide()
		else:
			flash.material.set_shader_parameter("step_id",floori(flash_age*60))
	if stop_left > 0:
		stop_left = maxf(0,stop_left-delta)
		return true
	if cast_left > 0:
		cast_left = maxf(0,cast_left-delta)
		meteor_overlay.queue_redraw()
		if cast_left == 0:
			meteor_overlay.hide()
			landed.emit()
			return true
	if hit_pending:
		var previous := hit_age
		hit_age += delta
		queue_redraw()
		if previous < 0 and hit_age >= 0:
			begin_contact()
			return true
		if hit_age >= maxf(hit_end(),0.58 if hit_kind==Art.Kind.METEOR else 0):
			hit_pending = false
			hit_finished.emit()
	return false

func _process(delta):
	if not game:
		return
	if update_effects(delta):
		return
	if intro:
		_advance_intro(delta)
	if intro:
		delta *= intro.motion_speed()
	var goal = lerpf(100,1052,game.territory())
	if (intro or game.boss_active) and not waiting_boss and game.enemy > 0:
		var swing = 1.0-action_left/ACTION_TIME if motions[1]=="attack" and action_left>0 else 0.0
		if intro:
			swing = intro.swing()
		$BossView/Knight.pose(elapsed, intro != null and intro.age < Entrance.STOP, swing,
			intro.rear() if intro else 0.0)
	elif game.boss_active:
		$BossView.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for team in 2:
		if restore_age[team] < 1.0:
			restore_age[team] += delta
		var life = game.hp if team == 0 else game.enemy
		if previous_hp[team] != life:
			audio.damage(previous_hp[team],life)
			previous_hp[team] = life
		var stage = Ruins.stage_for_hp(life)
		if stage != castle_stage[team]:
			if stage > castle_stage[team]:
				audio.castle(stage)
			previous_stage[team] = castle_stage[team]
			castle_stage[team] = stage
			collapse_age[team] = 0.0
		else:
			collapse_age[team] += delta
	var previous_frame = int(elapsed * 60)
	elapsed += delta
	if audio.enabled and not intro and action_left <= 0 and not advancing and game.hp > 0 and game.enemy > 0:
		# One representative fighter per rank, never a sound per sprite or draw call.
		if int((elapsed-delta)/3.56) != int(elapsed/3.56):
			audio.cue(13,-14)
			audio.cue(15,-14,0.24)
		if maxi(game.hp,game.enemy)>25 and int((elapsed-delta+1.61)/3.75) != int((elapsed+1.61)/3.75):
			audio.cue(16,-14)
			audio.cue(17,-14,0.19)
		if maxi(game.hp,game.enemy)>50 and int((elapsed-delta+2.62)/4.83) != int((elapsed+2.62)/4.83):
			audio.cue(18,-14)
	if not advancing and absf(goal-boundary) > 5.0 and not intro and game.hp > 0 and game.enemy > 0:
		audio.cue(21 if goal > boundary else 22)
		audio.cue(40,-3)
		audio.cue(24,-3,0.12)
	advancing = not is_equal_approx(goal,boundary)
	update_volley(delta)
	action_left = maxf(0, action_left - delta)
	hud.sync(self, delta)
	ground.sync(elapsed)
	if previous_frame != int(elapsed * 60) or action_left > 0:
		queue_redraw()
	if impact>0 or not is_equal_approx(goal,boundary):
		impact = maxf(0,impact-delta)
		boundary = move_toward(boundary,goal,delta*650)
		queue_redraw()

var formation_seed := RandomNumberGenerator.new().randi()
# Six archers on each side can have a normal shot and a card shot in flight.
const FLIGHT_TIME := 0.70
const ARROW_LIFETIME := FLIGHT_TIME + 0.14
const RELEASE_LEFT := ACTION_TIME * 3.0 / 8.0
class Flight:
	var start: Vector2
	var end: Vector2
	var height: float
	var age := ARROW_LIFETIME

var arrows: Array[Flight] = []

func update_volley(delta: float):
	for arrow in arrows:
		if arrow.age < ARROW_LIFETIME:
			arrow.age += delta
	# Existing flights survive recoil, troop loss, movement and changes of pose.
	if intro or (action_left <= 0 and (advancing or not game.hp or not game.enemy)):
		return
	var card_shot := action_left > 0
	if card_shot and not (action_left > RELEASE_LEFT and action_left - delta <= RELEASE_LEFT):
		return
	for team in 2:
		if card_shot and motions[team] != "attack":
			continue
		var side := team*2-1
		var count: int = game.troop_count(team)
		for index in range(6, count):
			if team == 1 and game.boss_active and not waiting_boss and index%3 == 1:
				continue
			var period := 0.89 + 0.12*index
			var beat := elapsed / period + index*0.43 + team*0.37
			var age := RELEASE_LEFT - action_left + delta if card_shot else fposmod(beat,1.0)*period - 0.60
			if age < 0 or age >= delta:
				continue
			var rhythm := hash(Vector3i(formation_seed,index,floori(beat)))
			# A multi-hit card can fire again before its previous volley lands.
			# Reuse any expired slot without replacing a live projectile.
			var arrow: Flight
			for candidate in arrows:
				if candidate.age >= ARROW_LIFETIME:
					arrow = candidate
					break
			if not arrow:
				continue
			arrow.start = archer_position(side,index) + Vector2(-side*22,-31)
			arrow.end = Vector2(boundary - side*(22 + rhythm%35), 182 + (rhythm%3)*67)
			arrow.height = 48 + rhythm%32
			arrow.age = age

func archer_position(side: int, index: int) -> Vector2:
	var seed_value := hash(Vector3i(formation_seed,side,index))
	var depth := clampf((boundary-100 if side<0 else 1052-boundary) - 129, 125, 338)
	var offset := depth * (0.61 if index < 9 else 0.94) + seed_value % 49 - 24
	var row := index%3
	var y := 181.0 + row*67 + hash(Vector2i(formation_seed,row))%13 - 6
	y += (14 if index < 9 else -9) + (seed_value >> 8) % 19 - 9
	return Vector2(boundary + side*offset,y)

func role_for(index: int) -> Role:
	if index < 3:
		return Role.SWORD
	if index >= 6:
		return Role.BOW
	return Role.SPEAR

func draw_sparks(center: Vector2, age: float, _index: int, small := false):
	var t := age / (0.14 if small else HIT_DURATION)
	if t < 0 or t >= 1:
		return
	var heavy := not small and hit_kind >= Art.Kind.HEAVY
	var zoom := 0.42 if small else (0.78 if heavy else 1.12)
	# The flash sits above the exported ground pivot.
	FX.draw(self, FX.CRIT_HIT if heavy else FX.HIT_SPARK, center + Vector2(0, 28 * zoom),
		t, zoom, center.x < boundary if small else hit_side < 0)

# Cut the current frame in local coordinates so each soldier keeps its own pose.
func draw_split(sheet: Texture2D, frame: int, extent: float, tint: Color, amount: float):
	var w := float(sheet.get_height())/sheet.get_width()
	var left := Vector2(-extent,extent*0.42)
	var right := -left
	for half in [-1,1]:
		var corners := PackedVector2Array([left,right,Vector2(extent,half*extent),Vector2(-extent,half*extent)])
		var uv := PackedVector2Array()
		for i in 4:
			var local := corners[i]/(2*extent)+Vector2(0.5,0.5)
			uv.append(Vector2((frame+local.x)*w,local.y))
			corners[i] += Vector2(0,-22)+Vector2(-5,8)*half*amount
		draw_polygon(corners,PackedColorArray([tint]),uv,sheet)
	var a := Vector2(-24,-12)
	var b := Vector2(24,-32)
	draw_line(a,b,Color(1,0.21,0.05,amount*0.75),4)
	draw_line(a,b,Color(1,1,0.85,amount),2)

func soldier(pos: Vector2, side: int, index: int, removed: bool):
	var delay := minf(3,floorf(index/3.0))*rank_delay if (boss_strike or intro != null) and side<0 else 0.0
	var local_age := hit_age-delay
	var team = 0 if side < 0 else 1
	var role = role_for(index)
	var motion = motions[team]
	var progress = 1.0 - action_left / ACTION_TIME
	var phase = elapsed * 9.0 + index * 1.7
	var sheet: Texture2D = STANDING[role][team]
	var angle = 0.0
	var tint = Color.WHITE
	var clash := -1.0
	if intro and side > 0:
		if intro.age < 0.8 or intro.age > intro.return_time:
			sheet = MOVING[role][team]
	elif intro and side < 0 and intro.age >= 0.46:
		sheet = STANDING[role][team]
		if intro.age >= intro.hit_time and action_left > 0 and motion == "hit":
			sheet = HIT_POSES[role][team]
			phase = progress * sheet.get_width() / sheet.get_height()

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
				clash = (u-0.45)*(0.60+0.04*(rhythm%8))*(0.89+0.12*index)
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
	if not intro and action_left > 0 and motion == "hit":
		var recoil = clampf(local_age*5.0, 0, 1)
		pos.x += side * sin(recoil * PI) * 10
		if recoil > 0 and recoil < 0.45:
			tint = Color(1.8, 0.82, 0.82)
	if boss_strike and side < 0 and local_age >= 0 and local_age < HIT_DURATION:
		pos.x -= 19*sin(PI*sqrt(local_age/HIT_DURATION))
		if local_age < 0.065:
			tint = Color(3.5,3.5,3.5)
	if side == target and impact > 0 and absf(pos.x - strike.x) < 180:
		var t = clampf(0.58-impact,0,0.48)
		var power = 1.0 - absf(pos.x - strike.x) / 240.0
		pos += Vector2(side*26*sin(PI*t/0.48), 860*t*(t-0.48))*power
		angle = side*TAU*t/0.48
	var frame_size = sheet.get_height()
	var frame = int(phase) % floori(float(sheet.get_width()) / frame_size)
	draw_set_transform(pos.round(),angle,Vector2(-side,1))
	var extent = roundf(frame_size * 40.0 * TROOP_SCALE / 192.0)
	var struck := side == hit_side and local_age >= 0 and local_age < HIT_DURATION
	if removed:
		tint.a = 1.0-smoothstep(0.14,HIT_DURATION,local_age)
	var cut := 0.0
	if side < 0 and intro and intro.age >= intro.cut_start and intro.age < intro.hit_time:
		cut = smoothstep(0.0,0.13,intro.age-intro.cut_start-delay)
	elif struck and boss_strike:
		cut = (1.0 if intro else smoothstep(0,0.055,local_age))*(1.0-smoothstep(0.16,HIT_DURATION,local_age))
	if cut > 0:
		draw_split(sheet,frame,extent,tint,cut)
	else:
		draw_texture_rect_region(sheet, Rect2(-extent,-extent-22,extent*2,extent*2),
			Rect2(frame * frame_size,0,frame_size,frame_size),tint)
	draw_set_transform(Vector2.ZERO)
	if struck:
		sparks.append(pos+Vector2(-side*7,-21).rotated(angle))
		spark_times.append(local_age)
	elif clash >= 0:
		draw_sparks(pos+Vector2(-side*19,-21),clash,index,true)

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
	if stage > previous_stage[team] and age < 0.84:
		FX.draw(self, FX.DIRT_EXPLOSION, origin + Vector2(109, 161), age / 0.84, 1.1, team == 1)
	if restore_age[team] < 1.0:
		FX.draw(self, FX.RESTORE, origin + Vector2(109, 162), restore_age[team], 2.65, false, Color("82ffad"))

func draw_volley():
	for arrow in arrows:
		if arrow.age >= ARROW_LIFETIME:
			continue
		if arrow.age >= FLIGHT_TIME:
			draw_set_transform(Vector2.ZERO)
			draw_sparks(arrow.end,arrow.age-FLIGHT_TIME,0,true)
			continue
		var start := arrow.start
		var end := arrow.end
		var t := arrow.age / FLIGHT_TIME
		var height := arrow.height
		var tip := start.lerp(end,t) + Vector2.UP * (4.0 * height * t * (1.0-t))
		var direction := (end - start + Vector2(0, 4.0 * height * (2.0*t-1.0))).normalized()
		draw_set_transform(tip.round(),direction.angle())
		draw_line(Vector2(-30,0),Vector2.ZERO,Color(1,0.91,0.58,0.46),2)
		draw_line(Vector2(-17,0),Vector2.ZERO,DARK,3)
		draw_line(Vector2(-14,0),Vector2.ZERO,GOLD,1)
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-3),Vector2(2,0),Vector2(-5,3)]),WHITE)
	draw_set_transform(Vector2.ZERO)

func battlefield():
	sparks.clear()
	spark_times.clear()
	# Include the cut shader's overscan and the longest spear beyond each pivot.
	var zoomed := intro != null and intro.age >= Entrance.STOP and intro.age < intro.return_time
	var left := -position.x/scale.x - 120.0
	var right := (1152.0-position.x)/scale.x + 120.0
	if not zoomed or left < 235:
		draw_castle(0)
	if not zoomed or right > 916:
		draw_castle(1)
	for side in [-1,1]:
		var count: int = game.troop_count(0 if side<0 else 1)
		visible_counts[0 if side < 0 else 1] = count
		var drawn: int = maxi(count,hit_count) if side == hit_side and hit_age < hit_end() else count
		for row in 3:
			var clearing: bool = side == 1 and game.boss_active and not waiting_boss and row == 1
			if clearing and not (intro and hit_side == 1 and hit_age < HIT_DURATION):
				continue
			for i in range(row,drawn,3):
				if clearing and i >= hit_count:
					continue
				var pos: Vector2
				if i >= 6:
					pos = archer_position(side,i)
				else:
					var seed_value := hash(Vector3i(formation_seed,side,i))
					var offset := 27.0 + seed_value % 9 - 4
					var y := 181.0 + row * 67 + hash(Vector2i(formation_seed,row)) % 13 - 6
					if i >= 3:
						offset = 83.0 + seed_value % 17 - 8
						y += 19 + (seed_value >> 8) % 9
					else:
						y += (seed_value >> 8) % 13 - 6
					pos = Vector2(boundary+side*offset,y)
				if intro and side > 0:
					var lane := row - 1 if row != 1 else (1 if i % 2 else -1)
					pos += Vector2(32, lane * (76 if row == 1 else 32)) * intro.clear_path()
				if zoomed and (pos.x < left or pos.x > right) and hit_age >= hit_end():
					continue
				soldier(pos,side,i,clearing or i>=count)
	draw_volley()
	if (intro or game.boss_active) and not waiting_boss and (game.enemy > 0 or (boss_target and hit_age < HIT_DURATION)):
		draw_boss()
	if impact>0:
		Art.meteor(self,strike,0.58-impact,rock_color,meteor_scale)
		var t := 1.0 - impact / 0.58
		if target < 0:
			FX.draw(self, FX.DARK_EXPLOSION, strike + Vector2(0, 32), 0.12 + 0.88*t, 1.16)
		else:
			FX.draw(self, FX.DIRT_EXPLOSION, strike + Vector2(0, 32), t, 1.45)
	if hit_pending and hit_age>=0 and hit_kind>=Art.Kind.HEAVY:
		Art.debris(self,strike+Vector2(0,28),hit_age/minf(0.44,hit_end()),hit_side)
	if hit_pending and hit_age<0 and not intro:
		var hand := Vector2(boundary+98,210) if boss_strike else Vector2(boundary-hit_side*18,218)
		Art.gather(self,hand,1+hit_age/windup_time,slash_color)
	if boss_strike and hit_pending and not intro:
		Art.trail(self,Vector2(boundary+92,215),hit_age/0.31,slash_color)

func draw_boss():
	var pos := Vector2(minf(boundary+106,1040),286).round()
	var tilt := 0.0
	if intro:
		intro.draw_dust(self)
		pos = intro.boss_position().lerp(pos, smoothstep(intro.return_time, intro.end_time, intro.age))
		tilt = intro.rear() * 0.32
	draw_set_transform(pos, 0, Vector2(1, 0.14))
	draw_circle(Vector2.ZERO, 58, Color(0.10,0.09,0.2,0.36))
	if intro:
		draw_set_transform(Vector2.ZERO)
		intro.draw_landing(self)
	# Rotate about the hind hooves so they stay planted during the halt.
	draw_set_transform(pos + Vector2(36,0), tilt, Vector2(2,2))
	var sprite = $BossView/Knight.sprite
	var texture: Texture2D = sprite if sprite else $BossView.get_texture()
	var sweep_age: float = intro.age-intro.cut_start if intro else hit_age
	if (intro or (boss_strike and hit_pending)) and sweep_age>=0 and sweep_age<0.21:
		for i in [2,1]:
			var alpha: float = (1.0-sweep_age/0.21)*(0.30/i)
			draw_texture(texture,Vector2(-114+8*i,-86-2*i),Color(slash_color,alpha))
	draw_texture(texture, Vector2(-114,-86))
	draw_set_transform(Vector2.ZERO)
	if (intro or (boss_strike and hit_pending)) and sweep_age >= 0.0:
		FX.draw(self, FX.SWORD_SLASH, pos + Vector2(-24, 8), 0.12 + sweep_age / 0.47, 2.75, true, slash_color)
	if intro:
		Art.gather(self,pos+Vector2(26,-76),(intro.age-Entrance.WINDUP)/0.76,slash_color)
		Art.trail(self,pos+Vector2(-10,-66),sweep_age/0.38,slash_color)
		intro.draw_impact(self)
	elif hit_side > 0 and hit_age >= 0 and hit_age < HIT_DURATION:
		sparks.append(pos+Vector2(-18,-82))
		spark_times.append(hit_age)

func _draw():
	if not game:
		return
	battlefield()
	# Foreground pass above every soldier, mount and meteor. At most 12 bursts.
	for i in sparks.size():
		draw_sparks(sparks[i],spark_times[i],i)
	if intro:
		intro.draw_bars(self)
