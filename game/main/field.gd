extends Node2D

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
const DEFENDING = [GUARD, LANCER_RIGHT_DEFENCE, ARCHER_IDLE]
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
var message = ""
var waiting = false
var impact = 0.0
var target = 0
var boundary = 576.0
var strike = Vector2.ZERO
var font
var shown_orb := -3.0
var shown_pivot := 0.0
var slide: Tween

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
	strike = Vector2(clampf(boundary+side*100,100,1052),210)
	impact = 0.68

func txt(x,y,width,value,color=WHITE,px=15,alignment=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string(font,Vector2(x,y),value,alignment,width,px,color)

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

func tri(pos,w,h,color):
	draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(w,h),pos+Vector2(-w,h)]),color)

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
	if index < 6 and count >= 12:
		return Role.SWORD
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
	elif action_left > 0 and motion in ["guard","hit"]:
		sheet = DEFENDING[role][team]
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
	var extent = roundf(frame_size * 40.0 / 192.0)
	draw_texture_rect_region(sheet, Rect2(-extent,-extent-14,extent*2,extent*2),
		Rect2(frame * frame_size,0,frame_size,frame_size),tint)
	draw_set_transform(Vector2.ZERO)

func battlefield():
	for y in range(84,215,3):
		box(0,y,1152,3,Color("293852").lerp(Color("efac78"),(y-84)/131.0))
	draw_circle(Vector2(576,162),40,Color("ffdb93"))
	for layer in 2:
		for i in 17:
			var height = 30+int(38*abs(sin(i*3.67+layer*4)))
			tri(Vector2(i*80-40,195-height+layer*22),105,height+12,Color("65546a") if layer==0 else Color("3c4055"))
	box(0,186,boundary,66,Color("203e59"))
	box(boundary,186,1152-boundary,66,Color("592e3a"))
	box(0,186,boundary,3,BLUE)
	box(boundary,186,1152-boundary,3,RED)
	draw_texture_rect(CASTLE[0],Rect2(0,70,180,144),false)
	draw_texture_rect(CASTLE[1],Rect2(972,70,180,144),false)
	for side in [-1,1]:
		var life = game.hp if side<0 else game.enemy
		var count = ceili(life*0.24)
		var span = boundary-100 if side<0 else 1052-boundary
		var spacing = minf(60, maxf(18, (span-50)/maxf(1,ceilf(count/3.0))))
		for row in 3:
			for i in range(row,count,3):
				var offset = 18.0
				if i >= 3:
					offset = 24 + (floori(i/3.0) + 0.38*(row%2)) * spacing
				soldier(Vector2(boundary+side*offset,201+row*22),side,i,count)
	box(boundary-1,169,3,83,GOLD)
	flag(boundary,129,GOLD,1)
	box(boundary-44,101,88,24,DARK)
	txt(boundary-44,119,88,"%d : %d"%[roundi(game.territory()*100),100-roundi(game.territory()*100)],GOLD,14)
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

func header():
	for side in [0,1]:
		var x = 86 if side==0 else 706
		var life = game.hp if side==0 else game.enemy
		var shield = game.guard if side==0 else game.armor
		var color = BLUE if side==0 else RED
		draw_texture_rect(HELMETS[side],Rect2(3 if side==0 else 1066,0,84,84),false)
		txt(x,25,180,"아르카디아 왕국" if side==0 else "발하임 제국",color,18,0)
		txt(x+160,25,200,"방어 %d     HP %d / 100"%[shield,life],WHITE,15,2)
		UI.panel(self,BAR,Rect2(x-6,30,372,30),Rect2(40,9,240,51),18,10)
		_draw_hp_fill(x, side, life, color)
		for j in [1,2,3]:
			box(x+j*90-1,36,3,15,DARK)
		_draw_hp_impact(x, side, life)
		var soldiers = "%d,%03d"%[floori(life/10.0),life%10*100] if life>=10 else str(life*100)
		txt(x,75,160,"병력  %s명"%soldiers,DIM,16,0)
	UI.ribbon(self,Rect2(466,2,220,44),4)
	txt(444,31,264,"마력 저울",UI.INK,20)
	txt(444,68,264,"왕국 전쟁    /    %02d 턴"%game.turn,WHITE,15)
	var bonus = "보급선 우위  ·  턴 시작 방어 +3" if game.territory()>=0.6 else "배수진  ·  피해 +2" if game.territory()<=0.4 else "영토 균형"
	txt(154,75,290,bonus,GOLD,13,2)
	txt(776,75,290,"기본 마력 %d   ·   브레이크 −%d"%[1 if game.pivot>=2 else 2,game.penalty],DIM,13,2)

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
	return Vector2(576+61*n,310+(n-shown_pivot)*(shown_orb-shown_pivot)*0.48)

func track():
	var axis = point(6) - point(-6)
	draw_set_transform(point(-6),axis.angle())
	UI.panel(self,BAR,Rect2(-14,-11,axis.length()+28,22),Rect2(40,9,240,51),18,8)
	draw_set_transform(Vector2.ZERO)
	draw_line(point(-6),point(shown_pivot),BLUE,3,true)
	draw_line(point(shown_pivot),point(6),RED,3,true)
	var anchor = roundi(shown_pivot)
	for n in range(-6,7):
		var p = point(n)
		draw_circle(p,5,GOLD if n==anchor else DIM)
		txt(p.x-22,p.y-18,44,str(absi(n-anchor)),GOLD if n==anchor else DIM,16)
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
	UI.ribbon(self,Rect2(11,269,164,32),0)
	UI.ribbon(self,Rect2(977,269,164,32),2)
	txt(8,291,169,"왕국 잔여 마력",WHITE,14)
	txt(8,326,169,str(maxi(0,-distance)),WHITE,24)
	txt(975,291,169,"제국 초과 마력",WHITE,14)
	txt(975,326,169,str(maxi(0,distance)),WHITE,24)

func _draw():
	if not game:
		return
	box(0,0,1152,648,DARK)
	header()
	battlefield()
	track()
	box(24,356,1104,58,Color("202e43"))
	var m = forecast
	var pattern = m.pattern
	var outcome = "턴 종료" if m.ends else "턴 유지"
	if not m.enemy:
		outcome = "승리"
	var summary = "지금 종료하면" if not hover else "%s   ·   피해 %d   방어 %d"%[outcome,m.attack,m.guard-game.guard]
	if hover and m.breaks:
		summary += "   BREAK! ×%d"%m.breaks
	if waiting:
		summary = "제국 반격"
	txt(42,381,480,summary,GOLD if hover else WHITE,16,0)
	var detail = message if message else "구슬이 황금 받침점을 넘으면 적이 반격합니다."
	if hover:
		detail = "예상 거리 %d칸   ·   적 HP %d"%[absi(m.orb-m.pivot),m.enemy]
	txt(42,403,480,detail,DIM,13,0)
	if m.enemy:
		txt(500,381,609,"적 마력 %d   /   %s    ·    피해 %d   (HP −%d)"%[m.mana,pattern[0],m.hit,m.loss],RED,16,2)
		var info = "초과 %d    ·    적 방어 +%d    ·    받침점 %+d    ·    환원 +%d"%[m.excess,pattern[2],pattern[3],pattern[4]]
		if hover and not m.ends:
			info = "사용 후 턴 종료 시   ·   "+info
		txt(500,403,609,info,DIM,13,2)
	UI.wood(self,Rect2(1,415,1150,235))
	UI.paper(self,Rect2(960,435,168,188))
	txt(955,465,180,"사용 %d장"%game.played,UI.INK,17)
	txt(955,492,180,"피로도  비용 +1" if game.played>=3 else "4장째부터 비용 +1",Color("af3335") if game.played>=3 else UI.INK,14)
	txt(955,606,180,"덱 %d    버림 %d"%[game.deck.size(),game.discard.size()],UI.INK,15)
