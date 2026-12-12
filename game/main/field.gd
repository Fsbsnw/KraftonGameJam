extends Node2D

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

func _process(delta):
	if not game:
		return
	var goal = lerpf(100,1052,game.territory())
	if slide and slide.is_running():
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

func castle(x,color,dir):
	for dx in [-27,0,27]:
		var top = 128 if dx==0 else 146
		box(x+dx-12,top,25,87 if dx==0 else 69,color.darkened(0.6))
		box(x+dx-12,top,5,212-top,color.darkened(0.45))
		tri(Vector2(x+dx,top-24),16,25,color)
		for i in 2:
			box(x+dx-2,top+10+i*18,5,9,GOLD)
	box(x-40,184,81,32,color.darkened(0.5))
	for i in 7:
		box(x-40+12*i,177,8,8,color.darkened(0.5))
	draw_circle(Vector2(x,204),10,DARK)
	box(x-10,204,20,12,DARK)
	flag(x,84,color,dir)

func soldier(pos,side,color):
	var t = maxf(0,0.48-impact)
	var angle = 0.0
	if side==target and impact>0 and absf(pos.x-strike.x)<180:
		var power = 1.0-absf(pos.x-strike.x)/240.0
		pos += Vector2(side*165*t,860*t*(t-0.48))*power
		angle = side*TAU*t/0.48
	draw_set_transform(pos,angle,Vector2(-side,1))
	box(-6,-13,12,13,DARK)
	box(-5,-12,10,8,color)
	box(-5,-22,11,10,Color("cfdae7"))
	box(0,-18,6,4,DARK)
	box(-6,-23,13,3,color)
	box(-3,-26,5,4,color)
	box(8,-24,2,24,Color("e8c791"))
	tri(Vector2(9,-30),3,7,WHITE)
	box(2,-12,8,10,color.darkened(0.35))
	box(5,-11,2,8,GOLD)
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
	castle(54,BLUE,1)
	castle(1098,RED,-1)
	for side in [-1,1]:
		var life = game.hp if side<0 else game.enemy
		var count = ceili(life*0.24)
		var span = boundary-100 if side<0 else 1052-boundary
		for i in count:
			var col = floori(i/3.0)
			var offset = 17+(col+0.25*(i%3))*minf(52,(span-24)/maxf(1,ceilf(count/3.0)))
			soldier(Vector2(boundary+side*offset,202+i%3*18),side,BLUE if side<0 else RED)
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
		var x = 24 if side==0 else 708
		var life = game.hp if side==0 else game.enemy
		var shield = game.guard if side==0 else game.armor
		var color = BLUE if side==0 else RED
		txt(x,32,230,"아르카디아 왕국" if side==0 else "발하임 제국",color,20,0)
		txt(x+190,32,230,"방어 %d     HP %d / 100"%[shield,life],WHITE,16,2)
		box(x,43,420,12,Color("384358"))
		box(x if side==0 else x+420-life*4.2,43,life*4.2,12,color)
		for j in [1,2,3]:
			box(x+j*105-1,42,3,14,DARK)
		var soldiers = "%d,%03d"%[floori(life/10.0),life%10*100] if life>=10 else str(life*100)
		txt(x,75,420,"병력  %s명"%soldiers,DIM,13,0)
	txt(444,32,264,"마력 저울",GOLD,22)
	txt(444,61,264,"왕국 전쟁    /    %02d 턴"%game.turn,WHITE,15)
	var bonus = "보급선 우위  ·  턴 시작 방어 +3" if game.territory()>=0.6 else "배수진  ·  피해 +2" if game.territory()<=0.4 else "영토 균형"
	txt(154,75,290,bonus,GOLD,13,2)
	txt(838,75,290,"기본 마력 %d   ·   브레이크 −%d"%[1 if game.pivot>=2 else 2,game.penalty],DIM,13,2)

func point(n):
	return Vector2(576+61*n,310+(n-shown_pivot)*(shown_orb-shown_pivot)*0.48)

func track():
	draw_line(point(-6),point(6),Color("69778c"),6,true)
	draw_line(point(-6),point(shown_pivot),BLUE,4,true)
	draw_line(point(shown_pivot),point(6),RED,4,true)
	var anchor = roundi(shown_pivot)
	for n in range(-6,7):
		var p = point(n)
		draw_circle(p,5,GOLD if n==anchor else DIM)
		txt(p.x-22,p.y-18,44,str(absi(n-anchor)),GOLD if n==anchor else DIM,14)
	var actual = point(shown_orb)
	draw_circle(actual,13,DARK)
	draw_circle(actual,10,BLUE)
	draw_circle(actual-Vector2(3,3),4,WHITE)
	tri(point(shown_pivot)+Vector2(0,8),14,20,GOLD)
	if hover:
		var ghost = point(forecast.orb)
		for i in 10:
			draw_arc(ghost,16,i*TAU/10,(i+0.55)*TAU/10,5,WHITE,2,true)
		var pos = point(forecast.pivot)+Vector2(0,6)
		draw_polyline(PackedVector2Array([pos,pos+Vector2(-17,24),pos+Vector2(17,24),pos]),WHITE,2,true)
	var distance = roundi(shown_orb - shown_pivot)
	txt(8,293,169,"왕국 잔여 마력",BLUE,15)
	txt(8,326,169,str(maxi(0,-distance)),WHITE,24)
	txt(975,293,169,"제국 초과 마력",RED,15)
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
	txt(955,458,180,"사용 %d장"%game.played,WHITE,16)
	txt(955,487,180,"피로도  비용 +1" if game.played>=3 else "4장째부터 비용 +1",RED if game.played>=3 else DIM,14)
	txt(955,613,180,"덱 %d    버림 %d"%[game.deck.size(),game.discard.size()],DIM,15)
