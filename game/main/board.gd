extends Node2D

const SIZE = 62
const GOLD = Color("#ffcf68")
const GREEN = Color("#71eeb6")
const PINK = Color("#ff92c9")
const INK = Color("#131625")
const PALE = Color("#f1ecdb")
var game
var font = SystemFont.new()
var burst = 0.0
var skill = ""

func _ready():
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Arial"])

func label(center,txt,color,size=14,width=62):
	draw_string(font,center+Vector2(-width/2.0,size*0.35),txt,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func center(p):
	return Vector2(p)*SIZE+Vector2.ONE*31

func _process(delta):
	if burst>0:
		burst = maxf(0,burst-delta)
		queue_redraw()

func _draw():
	if not game:
		return
	var attacks = []
	var heals = []
	var shields = []
	for u in game.units:
		if u.kind in ["g","a"]:
			attacks.append_array(u.area)
		elif u.kind=="s":
			shields.append_array(u.area)
		else:
			heals.append_array(u.area)
		shields.append_array(u.beam)
	for p in game.relics:
		if game.relics[p]==game.turn:
			attacks.append_array(game.square(p,1))
	for y in 9:
		for x in 9:
			var p = Vector2i(x,y)
			var c = center(p)
			var rect = Rect2(c-Vector2.ONE*30,Vector2.ONE*60)
			var pool = game.pools.get(p,0)>=game.turn
			var good = p in attacks or (pool and 5 in game.cards)
			var bad = p in heals or (pool and 5 not in game.cards)
			var barrier = p in shields
			draw_rect(rect,Color("#303448") if (x+y)%2 else Color("#363a50"))
			if game.tiles.get(p)=="#":
				draw_rect(rect.grow(-5),Color("#666a80"))
				draw_rect(rect.grow(-10),INK)
				label(c,"기둥",PALE)
				continue
			if good:
				draw_rect(rect,Color("#803941"))
				draw_rect(rect,GOLD,false,2)
				label(c+Vector2(-18,-20),"!",GOLD,15)
			if bad or barrier:
				var tint = GREEN if bad else PINK
				draw_rect(rect,Color(tint,0.16))
				draw_rect(Rect2(rect.position+Vector2(2,2),Vector2(56,4)),tint)
				label(c+Vector2(17,-17),"♥" if bad else "◇",tint,13)
				if barrier and bad:
					label(c+Vector2(0,-17),"◇",PINK,13)
			var tile = game.tiles.get(p,"")
			var offset = Vector2(0,20) if p==game.hero or not game.can_enter(p) else Vector2.ZERO
			if game.flowers.get(p,0)>=game.turn:
				label(c+offset,"꽃 %d"%(game.flowers[p]-game.turn+1),Color("#c9bde4"),12)
			elif tile:
				label(c+offset,{"^":"▲ 가시","~":"♨ 용암","*":"독초"}[tile],GOLD,13)
			if pool:
				label(c+Vector2(0,20),"장판 %d"%(game.pools[p]-game.turn+1),GREEN,11)
			if p in game.relics:
				label(c+offset,"성물 %d"%(game.relics[p]-game.turn+1),GOLD,14)
	for u in game.units:
		var c = center(u.pos)
		var color = GOLD if u.kind in ["a","g"] else PINK if u.kind in ["s","B"] else GREEN
		draw_rect(Rect2(c-Vector2(24,13),Vector2(48,26)),INK)
		draw_rect(Rect2(c-Vector2(24,13),Vector2(48,26)),color,false,1)
		label(c,game.TYPES[u.kind],color,13)
		if u.next!=u.pos:
			var d = Vector2(u.next-u.pos)
			draw_line(c+d*21,c+d*29,color,3)
			draw_circle(c+d*29,3,color)
	var h = center(game.hero)
	draw_circle(h,20,INK)
	draw_circle(h,18,PALE)
	label(h,"용사",INK,14)
	if burst>0:
		for i in 12:
			var d = Vector2.RIGHT.rotated(i*TAU/12)
			draw_circle(h+d*(25+(0.38-burst)*65),burst*8,GOLD if game.hurt else GREEN)
		if skill=="e":
			draw_arc(h,120,0,TAU,48,GOLD,2)
		if skill=="q":
			draw_arc(h,26,0,TAU,32,Color.MEDIUM_PURPLE,4)
