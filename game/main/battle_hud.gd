extends Node2D

const UI = preload("res://game/main/tiny_ui.gd")
const TITLE = preload("res://game/main/title.tscn")
const HPFeedback = preload("res://game/main/hp_feedback.gd")
const Marker = preload("res://game/main/balance_marker.gd")
const BAR = preload("res://assets/art/tiny_ui/BigBar_Base.png")
const HELMETS = [preload("res://assets/art/tiny_ui/Avatars_01.png"),
	preload("res://assets/art/tiny_ui/Avatars_06.png")]

const BLUE = Color("73caff")
const RED = Color("ff887c")
const GOLD = Color("ffce72")
const WHITE = Color("f5f2e9")
const DIM = Color("adbed2")
const DARK = Color("0e1726")
var font: Font
var shown_orb := -3.0
var shown_pivot := 0.0
var orb_marker := Marker.new(preload("res://assets/art/balance/mana.png"), Color("70efff"))
var pivot_marker := Marker.new(preload("res://assets/art/balance/fulcrum.png"), Color("ffcf53"))
var motion_time := Marker.DURATION
var slide: Tween
var game
var forecast
var hover := false
var elapsed := 0.0
var hp_feedback := [HPFeedback.new(), HPFeedback.new()]
var last_turn := -1
var charge := 0.0

func _ready():
	var title := TITLE.instantiate() as TextureRect
	title.position = Vector2(478,3)
	title.size = Vector2(196,75)
	add_child(title)

func sync(field, delta: float):
	visible = field.intro == null
	if not visible:
		return
	game = field.game
	var next_charge: float = 0.0
	if field.cast_left > 0:
		next_charge = 1.0-field.cast_left/field.fall_time
	elif field.hit_pending and field.hit_age < 0:
		next_charge = 1.0+field.hit_age/field.windup_time
	if charge != next_charge:
		charge = next_charge
		queue_redraw()
	forecast = field.forecast
	var dirty: bool = hp_feedback[0].sync(game.hp, delta)
	dirty = hp_feedback[1].sync(game.enemy, delta) or dirty
	if dirty or hover != field.hover or game.turn != last_turn or (slide and slide.is_running()) or (field.hover and int(elapsed*60) != int(field.elapsed*60)):
		queue_redraw()
	hover = field.hover
	last_turn = game.turn
	elapsed = field.elapsed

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

func txt(x,y,width,value,color=WHITE,px=15,alignment=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(font, Vector2(x,y), value, alignment, width, px, 4, Color("172631"))
	draw_string(font,Vector2(x,y),value,alignment,width,px,color)

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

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
	_draw_turn()

func _draw_turn():
	const PX := 22
	const GAP := 6
	var number := str(game.turn)
	var digits := font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,PX).x
	var width := digits + GAP + font.get_string_size("턴",HORIZONTAL_ALIGNMENT_LEFT,-1,PX).x
	var start := Vector2(roundf(576 - (width + 1) * 0.5),97)
	for part in [number, "턴"]:
		var tint := Color("ffe346") if part == number else Color.WHITE
		draw_string_outline(font,start,part,HORIZONTAL_ALIGNMENT_LEFT,-1,PX,5,Color("172631"))
		# One extra pixel of weight on both parts of the turn label.
		draw_string(font,start,part,HORIZONTAL_ALIGNMENT_LEFT,-1,PX,tint)
		draw_string(font,start + Vector2.RIGHT,part,HORIZONTAL_ALIGNMENT_LEFT,-1,PX,tint)
		start.x += digits + GAP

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
	if hover and forecast.valid:
		if forecast.pivot != game.pivot:
			pivot_marker.preview(self, point(forecast.pivot) + FOOT, elapsed)
		if forecast.orb != game.orb:
			orb_marker.preview(self, point(forecast.orb), elapsed)
	pivot_marker.draw(self, point(shown_pivot) + FOOT, motion_time)
	orb_marker.draw(self, point(shown_orb), motion_time)
	if charge > 0:
		preload("res://game/main/impact_art.gd").gather(self,point(shown_orb),charge,Color("9afcff"))
	mana_counter(71,maxi(0,game.remaining),false)
	mana_counter(1037,maxi(0,-game.remaining),true)

func forecast_panel():
	if not hover and not (game.oath or game.extra_draw or game.locked or game.penalty):
		return
	var status := PackedStringArray()
	if game.oath:
		status.append("첫 타 +%d" % game.oath)
	if game.extra_draw:
		status.append("다음 턴 +%d장" % game.extra_draw)
	if game.locked:
		status.append("과반선 고정")
	if game.penalty:
		status.append("적 마력 −%d" % game.penalty)
	if status.is_empty():
		if game.territory() <= 0.4:
			status.append("열세 · 타격 +2")
		elif game.territory() >= 0.6:
			status.append("우세 · 턴 시작 회복")
	if not status.is_empty():
		txt(4,495,206," · ".join(status.slice(0,2)),GOLD,14)
	if not forecast or not hover:
		return
	var m = forecast
	var action := "계속 행동"
	var detail := "남은 마력 %d" % m.remaining
	var tint := BLUE
	if not m.valid:
		action = "사용 불가"
		detail = "체력 1 이상 필요"
		tint = RED
	elif not m.enemy:
		action = "승리"
		detail = "반격 없음"
		tint = GOLD
	elif m.ends:
		action = "0점 종료" if m.remaining == 0 else "턴 종료"
		if m.excess:
			action = "마력 초과 +%d" % m.excess
		detail = "적 마력 %d · 반격 %d" % [m.mana,m.hit]
		tint = GOLD
	txt(944,452,198,action,tint,17)
	txt(944,476,198,detail,WHITE,15)
	if m.valid:
		txt(944,501,198,"남는 HP %d" % m.survival if m.survival else "패배 예상",WHITE if m.survival else RED,16)
		var effect := "피해 %d" % m.attack if m.attack else "내 HP %+d" % (m.hp-game.hp)
		if m.hits.size() > 1:
			effect += " · %d회" % m.hits.size()
		if m.summons:
			effect = "보스 등장 · HP −%d" % m.entrance_damage
		elif m.attack and m.hp > game.hp:
			effect += " · 회복 %d" % (m.hp-game.hp)
		txt(4,453,206,effect,GOLD,16)
		if m.swings:
			txt(4,475,206,"스윙 ×%d" % m.swings,WHITE,15)

func _draw():
	if game:
		header()
		track()
		forecast_panel()
