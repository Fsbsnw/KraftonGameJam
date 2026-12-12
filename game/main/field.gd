extends Node2D

const TERRAIN = preload("res://assets/art/kingdom/Tilemap_color1.png")
const Moat = preload("res://game/main/moat.gd")
const Ruins = preload("res://game/main/castle_art.gd")
var castle_stage = [0,0]
var previous_stage = [0,0]
var collapse_age = [1.0,1.0]
const TROOP_SCALE = 260.0 / 168.0
const UI = preload("res://game/main/tiny_ui.gd")
const HPFeedback = preload("res://game/main/hp_feedback.gd")
const Marker = preload("res://game/main/balance_marker.gd")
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
var hp_feedback := [HPFeedback.new(), HPFeedback.new()]
var elapsed := 0.0
var action_left := 0.0
var motions = ["", ""]
var advancing := false
const BAR = preload("res://assets/art/tiny_ui/BigBar_Base.png")
const HELMETS = [preload("res://assets/art/tiny_ui/Avatars_01.png"),
	preload("res://assets/art/tiny_ui/Avatars_06.png")]

const BLUE = Color("73caff")
const RED = Color("ff887c")
const GOLD = Color("ffce72")
const WHITE = Color("f5f2e9")
const DIM = Color("adbed2")
const DARK = Color("0e1726")
var game
var forecast
var hover = false
var impact = 0.0
var target = 0
var boundary = 576.0
var strike = Vector2.ZERO
var font
var shown_orb := -3.0
var shown_pivot := 0.0
var orb_marker := Marker.new(preload("res://assets/art/balance/mana.png"), Color("70efff"))
var pivot_marker := Marker.new(preload("res://assets/art/balance/fulcrum.png"), Color("ffcf53"))
var motion_time := Marker.DURATION
var slide: Tween
const Entrance = preload("res://game/main/boss_entrance.gd")
signal entrance_hit
signal entrance_finished
var intro: Entrance
var screen_cut := ColorRect.new()

func summon_boss(duration: float):
	intro = Entrance.new(lerpf(100,1052,game.territory()), duration)
	$BossView.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
	if slide:
		slide.kill()
	orb_marker.direction = signf(game.orb - shown_orb)
	pivot_marker.direction = signf(game.pivot - shown_pivot)
	slide = create_tween().set_parallel()
	motion_time = 0.0
	slide.tween_property(self, "motion_time", Marker.DURATION, Marker.DURATION)
	slide.tween_property(self, "shown_orb", float(game.orb), Marker.TRAVEL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(self, "shown_pivot", float(game.pivot), Marker.TRAVEL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.chain().tween_callback(queue_redraw)

func _ready():
	font = get_parent().get_theme_default_font()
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
	if not intro:
		var hp_redraw: bool = hp_feedback[0].sync(game.hp, delta)
		hp_redraw = hp_feedback[1].sync(game.enemy, delta) or hp_redraw
		if hp_redraw:
			queue_redraw()
	var previous_frame = int(elapsed * 18)
	elapsed += delta
	action_left = maxf(0, action_left - delta)
	advancing = not is_equal_approx(goal,boundary)
	if previous_frame != int(elapsed * 18) or action_left > 0 or (slide and slide.is_running()):
		queue_redraw()
	if impact>0 or not is_equal_approx(goal,boundary):
		impact = maxf(0,impact-delta)
		boundary = move_toward(boundary,goal,delta*650)
		queue_redraw()

func meteor(side):
	target = side
	strike = Vector2(clampf(boundary+side*100,100,1052),238)
	impact = 0.68

func txt(x,y,width,value,color=WHITE,px=15,alignment=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(font, Vector2(x,y), value, alignment, width, px, 4, Color("172631"))
	draw_string(font,Vector2(x,y),value,alignment,width,px,color)

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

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

func terrain():
	Moat.draw(self, elapsed)
	# The bottom row includes the grass fringe. Keep an extra tile for camera shake.
	for x in range(-64,1216,64):
		# Extend only the rock face, keeping the top and foot at native scale.
		draw_texture_rect_region(TERRAIN,Rect2(x,448,64,12),Rect2(384,320,64,12))
		draw_texture_rect_region(TERRAIN,Rect2(x,460,64,108),Rect2(384,332,64,36))
		draw_texture_rect_region(TERRAIN,Rect2(x,568,64,16),Rect2(384,368,64,16))
		for y in range(-56,392,64):
			draw_texture_rect_region(TERRAIN, Rect2(x,y,64,64), Rect2(64,64,64,64))
		draw_texture_rect_region(TERRAIN, Rect2(x,392,64,64), Rect2(64,128,64,64))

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
	draw_texture($BossView.get_texture(), Vector2(-114,-86))
	draw_set_transform(Vector2.ZERO)
	if intro:
		intro.draw_impact(self)

const ENEMY_PORTRAIT = Rect2(1066,0,84,84)

func header():
	for side in [0,1]:
		var x = 86 if side==0 else 706
		var life = game.hp if side==0 else game.enemy
		var color = BLUE if side==0 else RED
		draw_texture_rect(HELMETS[side],Rect2(3,0,84,84) if side==0 else ENEMY_PORTRAIT,false)
		txt(x,25,180,"아르카디아 왕국" if side==0 else "발하임 제국",color,18,0)
		txt(x+160,25,200,"HP %d / 100"%life,WHITE,15,2)
		UI.panel(self,BAR,Rect2(x-6,30,372,30),Rect2(40,9,240,51),18,10)
		_draw_hp_fill(x, side, life, color)
		for j in [1,2,3]:
			box(x+j*90-1,36,3,15,DARK)
		_draw_hp_impact(x, side, life)
	UI.ribbon(self,Rect2(466,2,220,44),4)
	txt(444,31,264,"마력 저울",WHITE,20)
	txt(444,68,264,"왕국 전쟁    /    %02d 턴"%game.turn,WHITE,15)

func _draw_hp_fill(x: float, side: int, life: int, color: Color) -> void:
	var fx = hp_feedback[side]
	var hp_width := roundf((float(life) if fx.hp < 0 else float(fx.front)) * 3.6)
	var trail_width := roundf((float(life) if fx.hp < 0 else float(fx.trail)) * 3.6)
	if trail_width > hp_width:
		var trail_x := x + hp_width if side == 0 else x + 360.0 - trail_width
		box(trail_x, 37, trail_width - hp_width, 13, Color("#e89a57"))
		box(trail_x, 37, trail_width - hp_width, 2, Color("#ffd796"))
	if hp_width <= 0.0:
		return
	var left := x if side == 0 else x + 360.0 - hp_width
	var glow := maxf(0.0, 1.0 - float(fx.age) / 0.15) if fx.amount > 0 else 0.0
	var flare := Color("#b0ffd1") if fx.recovering else Color("#fff3d0")
	var fill := color.lerp(flare, glow * 0.82)
	box(left, 37, hp_width, 13, fill)
	box(left, 37, hp_width, 2, fill.lightened(0.35))
	box(left, 47, hp_width, 3, fill.darkened(0.25))

func _draw_hp_impact(x: float, side: int, life: int) -> void:
	var fx = hp_feedback[side]
	if fx.amount <= 0 or fx.age >= HPFeedback.FX_TIME:
		return
	var t := float(fx.age) / HPFeedback.FX_TIME
	var alpha := 1.0 - smoothstep(0.32, 1.0, t)
	var raw := float(life) * 3.6
	var edge := x + raw if side == 0 else x + 360.0 - raw
	var tint := Color("#adffcb") if fx.recovering else Color("#ffc88a")
	var intensity := clampf(float(fx.amount) / 18.0, 0.35, 1.0)
	if t < 0.45:
		draw_rect(Rect2(x - 2, 34, 364, 19).grow(t * 3.0 * intensity), Color(tint, (1.0 - t / 0.45) * 0.84), false, 1.0)
	for i in range(5):
		var direction := 1.0 if side == 0 else -1.0
		var vx := direction * (i - 1.9) * (17.0 + 14.0 * intensity)
		var vy := -18.0 if i % 2 == 0 else 13.0
		var pt := Vector2(clampf(edge + vx * t, x, x + 360), 43.0 + vy * t)
		var extent := (2.5 + intensity) * (1.0 - t)
		draw_rect(Rect2(pt - Vector2.ONE * extent * 0.5, Vector2.ONE * extent), Color(tint, alpha))
	var label_pos := Vector2(clampf(edge, x + 25.0, x + 335.0) - 22.0, 67.0 - 12.0 * t)
	var label := ("+" if fx.recovering else "-") + str(fx.amount)
	draw_string_outline(font, label_pos, label, HORIZONTAL_ALIGNMENT_CENTER, 44, 17, 4, Color(DARK, alpha))
	draw_string(font, label_pos, label, HORIZONTAL_ALIGNMENT_CENTER, 44, 17, Color(tint, alpha))

func point(n):
	return Vector2(576+61*n,394+(n-shown_pivot)*(shown_orb-shown_pivot)*0.48)

func mana_counter(x: int, amount: int, empire: bool):
	var tint := RED if empire else BLUE
	var deep := Color("aa304c") if empire else Color("225ca6")
	var shine := Color("ffdb8e") if empire else Color("91fff5")
	draw_set_transform(Vector2(x,391))
	# Faceted mana crystal with a gold rim and a stepped pixel silhouette.
	for layer in 4:
		var r := 21 - layer * 2
		var color: Color = [DARK, GOLD, DARK, deep][layer]
		for y in range(-r,r,2):
			var w := 2 + 2 * floori((r - abs(y + 1)) * 0.42)
			box(-w,y,w*2,2,color)
	for y in range(-12,12,2):
		var w := 2 + 2 * floori((12 - abs(y + 1)) * 0.42)
		box(-w,y,w,2,shine if y < 0 else tint)
		if y < 0:
			box(0,y,w,2,tint)
	box(-5,-6,4,4,WHITE)
	box(-2,-9,3,3,WHITE)
	txt(23,11,42,str(amount),tint,32)
	draw_set_transform(Vector2.ZERO)

func track():
	var axis = point(6) - point(-6)
	draw_set_transform(point(-6),axis.angle())
	UI.panel(self,BAR,Rect2(-14,-11,axis.length()+28,22),Rect2(40,9,240,51),18,8)
	var split = point(-6).distance_to(point(shown_pivot))
	var right = axis.length()+9
	box(-9,-6,split+9,12,BLUE)
	box(split,-6,right-split,12,RED)
	box(-9,-6,right+9,2,Color(1,1,1,0.35))
	box(-9,4,right+9,2,Color(0,0,0,0.24))
	draw_set_transform(Vector2.ZERO)
	var anchor = roundi(shown_pivot)
	for n in range(-6,7):
		var p = point(n)
		draw_circle(p,5,DARK)
		draw_circle(p,3,GOLD if n==anchor else WHITE)
		txt(p.x-22,p.y-18,44,str(absi(n-anchor)),GOLD if n==anchor else WHITE,16)
	const FOOT := Vector2(0, 24)
	if hover:
		if forecast.pivot != game.pivot:
			pivot_marker.preview(self, point(forecast.pivot) + FOOT, elapsed)
		if forecast.orb != game.orb:
			orb_marker.preview(self, point(forecast.orb), elapsed)
	pivot_marker.draw(self, point(shown_pivot) + FOOT, motion_time)
	orb_marker.draw(self, point(shown_orb), motion_time)
	var distance = roundi(shown_orb - shown_pivot)
	mana_counter(71,maxi(0,-distance),false)
	mana_counter(1037,maxi(0,distance),true)

func _draw():
	if not game:
		return
	terrain()
	if not intro:
		header()
	battlefield()
	if intro:
		intro.draw_bars(self)
	else:
		track()
