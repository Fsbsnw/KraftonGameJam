extends Node2D

const TERRAIN = preload("res://assets/art/kingdom/Tilemap_color1.png")
const FIRE = preload("res://assets/art/kingdom/Fire_03.png")
const DUST = preload("res://assets/art/kingdom/Dust_01.png")
const ROCK = preload("res://assets/art/kingdom/Rock3.png")
# Source Y cutoffs for the left tower, keep and right tower.
const DAMAGE_CUTS = [[0,0,0], [114,0,0], [147,0,128], [176,151,175], [256,256,256]]
var castle_stage = [0,0]
var previous_stage = [0,0]
var collapse_age = [1.0,1.0]
const TROOP_SCALE = 260.0 / 168.0
const UI = preload("res://game/main/tiny_ui.gd")
const HPFeedback = preload("res://game/main/hp_feedback.gd")
const GOLD_PIVOT = preload("res://assets/art/kingdom/Gold.png")
const CASTLE = [preload("res://assets/art/kingdom/Blue-Castle.png"),
	preload("res://assets/art/kingdom/Red-Castle.png")]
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
var slide: Tween
var arrival := 0.0

func summon_boss():
	arrival = 1.1
	$BossView.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func animate_track():
	if slide:
		slide.kill()
	slide = create_tween().set_parallel()
	slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(self, "shown_orb", float(game.orb), 0.30)
	slide.tween_property(self, "shown_pivot", float(game.pivot), 0.30)
	slide.chain().tween_callback(queue_redraw)

func _ready():
	font = get_parent().get_theme_default_font()

func react(player: String, empire: String):
	motions = [player, empire]
	action_left = ACTION_TIME

func _process(delta):
	if not game:
		return
	var goal = lerpf(100,1052,game.territory())
	if game.boss_active and game.enemy > 0:
		arrival = maxf(0,arrival-delta)
		var swing = 1.0-action_left/ACTION_TIME if motions[1]=="attack" and action_left>0 else 0.0
		$BossView/Knight.pose(elapsed,arrival>0.1,swing)
		if arrival>0:
			queue_redraw()
	elif game.boss_active:
		$BossView.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for team in 2:
		var life = game.hp if team == 0 else game.enemy
		var stage = game.breaks(100, life) + int(life == 0)
		if stage != castle_stage[team]:
			previous_stage[team] = castle_stage[team]
			castle_stage[team] = stage
			collapse_age[team] = 0.0
		else:
			collapse_age[team] += delta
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

func flag(x,y,cloth,direction):
	box(x-1,y,3,42,GOLD)
	draw_circle(Vector2(x,y),3,GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y+2),Vector2(x+direction*24,y+2),Vector2(x+direction*18,y+10),Vector2(x+direction*24,y+18),Vector2(x,y+18)]),cloth)

func role_for(index: int, count: int) -> Role:
	# Each file extends from the flag towards its castle, three sprites per rank.
	if index < 3:
		return Role.SWORD
	if index + 3 >= count:
		return Role.BOW
	return Role.SPEAR

func soldier(pos: Vector2, side: int, index: int, count: int):
	var team = 0 if side < 0 else 1
	var role = role_for(index, count)
	var motion = motions[team]
	var progress = 1.0 - action_left / ACTION_TIME
	var phase = elapsed * 9.0 + index * 1.7
	var sheet: Texture2D = STANDING[role][team]
	var angle = 0.0
	var tint = Color.WHITE
	if index < 3 and game.hp > 0 and game.enemy > 0:
		sheet = ATTACK[team]
		phase = elapsed * 6.0 + index * 1.3 + team * 2.0
		pos.x -= side * (2.0 + 4.0 * sin(phase * PI / 2.0))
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
	if action_left > 0 and motion == "hit" and index < 9:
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
	# The bottom row includes the grass fringe. Keep an extra tile for camera shake.
	for x in range(-64,1216,64):
		for y in range(576,712,64):
			draw_texture_rect_region(TERRAIN,Rect2(x,y,64,64),Rect2(64,64,64,64),Color("50615e"))
		# Extend only the rock face, keeping the top and foot at native scale.
		draw_texture_rect_region(TERRAIN,Rect2(x,448,64,12),Rect2(384,320,64,12))
		draw_texture_rect_region(TERRAIN,Rect2(x,460,64,108),Rect2(384,332,64,36))
		draw_texture_rect_region(TERRAIN,Rect2(x,568,64,16),Rect2(384,368,64,16))
		for y in range(-56,392,64):
			draw_texture_rect_region(TERRAIN, Rect2(x,y,64,64), Rect2(64,64,64,64))
		draw_texture_rect_region(TERRAIN, Rect2(x,392,64,64), Rect2(64,128,64,64))

func castle_cut(stage: int, column: int) -> int:
	var part = 0 if column < 5 else 2 if column >= 15 else 1
	var cut = DAMAGE_CUTS[stage][part]
	if cut == 0 or cut == 256:
		return cut
	return cut + (column * 13 % 23) - 11

const CASTLE_SCALE = Vector2(218.0/320.0,174.0/256.0)

func draw_collapse(team: int, origin: Vector2, age: float):
	for col in 20:
		var top = castle_cut(previous_stage[team],col)
		var cut = castle_cut(castle_stage[team],col)
		if top >= cut:
			continue
		# Break the lost masonry into staggered courses. Lower stones land first.
		var x = col*16+8
		var floor_y = 216 + col*17%19
		for y in range(maxi(40,top),mini(cut,240),24):
			var seed_id = (col*31+y*7)%53
			var t = clampf((age-0.014*(col%5)-0.001*seed_id)/0.36,0,1)
			var size = Vector2(16,mini(24,cut-y))
			var center = Vector2(x,y+size.y/2)
			var fall = maxf(0,floor_y-center.y)
			var offset = Vector2((seed_id-26)*1.6*t,fall*t*t-(40+seed_id)*t*(1-t))
			var pos = origin+(center+offset)*CASTLE_SCALE
			var angle = snappedf((seed_id-26)*0.09*t,PI/16)
			draw_set_transform(pos.round(),angle,CASTLE_SCALE)
			var shade = 1.0-0.52*t
			draw_texture_rect_region(CASTLE[team],Rect2(-size/2,size),
				Rect2(center-size/2,size),Color(shade,shade,shade,1-smoothstep(0.78,1.0,t)))
	draw_set_transform(origin,0,CASTLE_SCALE)
	for col in range(1,20,2):
		var cut = castle_cut(castle_stage[team],col)
		if cut <= castle_cut(previous_stage[team],col):
			continue
		for landing in 2:
			var t = (age-0.04*(col%3)-0.26*landing)/0.42
			if t < 0 or t >= 1:
				continue
			var center = Vector2(col*16+8+(col%4-2)*22*t,(218 if landing else mini(cut,200))-28*t)
			var size = Vector2.ONE*(88+56*t)
			draw_texture_rect_region(DUST,Rect2((center-size/2).round(),size),
				Rect2(int(t*8)*64,0,64,64),Color(0.94,0.86,0.72,0.88))

func draw_castle(team: int):
	var stage = castle_stage[team]
	var age = floorf(collapse_age[team]*60)/60
	var origin = Vector2(-2 if team == 0 else 936,82)
	if stage > previous_stage[team] and age < 0.22:
		origin.x += roundf(5*cos(age*72)*(1-age/0.22))
	draw_set_transform(origin,0,CASTLE_SCALE)
	if stage == 0:
		draw_texture(CASTLE[team],Vector2.ZERO)
	else:
		var growth = smoothstep(0.24,0.44,age) if previous_stage[team] < stage else 1.0
		if stage == 4:
			# Settle the fallen keep behind the foreground rubble.
			for i in range(1,10):
				var height = (48-abs(i-5)*8+i*13%17)*growth
				var base = Vector2(i*32,222-height)
				draw_texture_rect(ROCK,Rect2(base-Vector2(50,66),Vector2(100,100)),
					false,Color(0.62,0.67,0.72,growth))
				var brick = Rect2(92+i*11,142,28,21)
				draw_texture_rect_region(CASTLE[team],Rect2(base-Vector2(14,6),brick.size),
					brick,Color(0.72,0.72,0.72,growth))
		for col in 20:
			var x = col * 16
			var cut = castle_cut(stage,col)
			if cut < 256:
				var wall = Rect2(x,cut,16,256-cut)
				draw_texture_rect_region(CASTLE[team],wall,wall)
			if cut == 0:
				continue
			if cut < 256:
				draw_texture_rect(ROCK,Rect2(x-18,cut-34,52,46),false)
			var width = 52+col*23%42
			var rise = (1-growth)*32 if castle_cut(previous_stage[team],col)==0 else 0.0
			var base = Vector2(x+8,222+col*17%22+rise)
			var alpha = growth if rise>0 else 1.0
			draw_texture_rect(ROCK,Rect2(base-Vector2(width*0.5,width*0.75),Vector2.ONE*width),false,Color(1,1,1,alpha))
		if age < 0.78 and stage > previous_stage[team]:
			draw_collapse(team,origin,age)
		for col in [2,10,17]:
			var cut = castle_cut(stage,col)
			if cut > 0:
				var frame = (int(elapsed*14)+col)%12
				draw_texture_rect_region(FIRE,Rect2(col*16-44,mini(cut,217)-84,100,100),Rect2(frame*64,0,64,64))
	draw_set_transform(Vector2.ZERO)

func battlefield():
	draw_castle(0)
	draw_castle(1)
	box(boundary-2,122,4,222,Color("765631"))
	box(boundary-1,122,2,222,GOLD)
	for side in [-1,1]:
		var life = game.hp if side<0 else game.enemy
		var count = ceili(life*0.12)
		var span = boundary-100 if side<0 else 1052-boundary
		var spacing = clampf((span-124) / maxf(1,ceilf(count/3.0)-1), 32, 105)
		for row in 3:
			if side == 1 and game.boss_active and row == 1:
				continue
			for i in range(row,count,3):
				var offset = 26.0
				if i >= 3:
					offset = 29 + (floori(i/3.0) + 0.16*(row%2)) * spacing
				if side == 1 and game.boss_active and i>=3:
					offset = minf(216,1078-boundary)
				soldier(Vector2(boundary+side*offset,189+row*68),side,i,count)
	if game.boss_active and game.enemy > 0:
		draw_boss()
	flag(boundary,120,GOLD,1)
	box(boundary-44,92,88,24,DARK)
	txt(boundary-44,110,88,"%d : %d"%[roundi(game.territory()*100),100-roundi(game.territory()*100)],GOLD,14)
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
	var progress = smoothstep(1.1,0.1,arrival)
	var pos = Vector2(lerpf(1046,minf(boundary+106,1040),progress),lerpf(239,286,progress)).round()
	var scale_factor = lerpf(0.3,2.0,smoothstep(0.0,0.42,progress))
	var texture = $BossView.get_texture()
	draw_texture_rect(texture,Rect2(pos-Vector2(96,86)*scale_factor,texture.get_size()*scale_factor),false)
	if arrival>0:
		txt(952,roundi(97+arrival*12),180,"공격 ×1.5",GOLD,20)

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
	var actual = point(shown_orb)
	draw_circle(actual,13,DARK)
	draw_texture_rect(UI.BLUE,Rect2(actual-Vector2(12,12),Vector2(24,24)),false)
	draw_circle(actual-Vector2(3,3),4,WHITE)
	var foot = point(shown_pivot)
	UI.panel(self,UI.WOOD,Rect2(foot.x-23,foot.y+8,46,36),Rect2(45,43,358,380),38,11)
	draw_texture_rect(GOLD_PIVOT,Rect2(foot.x-17,foot.y+7,34,34),false)
	if hover:
		var ghost = point(forecast.orb)
		for i in 10:
			draw_arc(ghost,16,i*TAU/10,(i+0.55)*TAU/10,5,WHITE,2,true)
		var pos = point(forecast.pivot)+Vector2(0,6)
		draw_polyline(PackedVector2Array([pos,pos+Vector2(-17,24),pos+Vector2(17,24),pos]),WHITE,2,true)
	var distance = roundi(shown_orb - shown_pivot)
	UI.ribbon(self,Rect2(11,353,164,32),0)
	UI.ribbon(self,Rect2(977,353,164,32),2)
	txt(8,375,169,"왕국 잔여 마력",WHITE,14)
	txt(8,410,169,str(maxi(0,-distance)),WHITE,24)
	txt(975,375,169,"제국 초과 마력",WHITE,14)
	txt(975,410,169,str(maxi(0,distance)),WHITE,24)

func _draw():
	if not game:
		return
	terrain()
	header()
	battlefield()
	track()
