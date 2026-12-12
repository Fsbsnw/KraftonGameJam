extends Node2D
# Local artwork coordinates use the point between the hooves as the origin.
const INK = Color("202039")
const DARK = Color("414362")
const STEEL = Color("7686a0")
const ICE = Color("b6cddb")
const MILK = Color("fff9e6")
const RED = Color("c33749")
const WINE = Color("772941")
const GOLD = Color("efab52")
const BASE = Vector2(96,86)
var tick := 0
var running := false
var swing := 0.0
var rear := 0.0
var native_enabled := ClassDB.class_exists(&"BattleKnightRaster")
var sprite: ImageTexture
var last_pose := Vector4i(-1,-1,-1,-1)

func pose(time: float, riding: bool, strike: float, lift: float = 0.0):
	tick = floori(time*60)
	running = riding
	swing = clampf(strike,0,1)
	rear = clampf(lift,0,1)
	# While stationary, only the rounded bob, cape and head offsets change.
	var phase := TAU * (tick % 96) / 96.0
	var frame := Vector4i(roundi(sin(phase)), roundi(3*sin(phase-0.8)), roundi(sin(phase-0.5)), 0)
	if running or swing > 0 or rear > 0:
		frame = Vector4i(tick,roundi(swing*1000),roundi(rear*1000),1 + int(running))
	if last_pose == frame:
		return
	last_pose = frame
	if native_enabled:
		var pixels: PackedByteArray = ClassDB.class_call_static(&"BattleKnightRaster", &"render", tick, int(running), swing, rear)
		if pixels.size() == 160 * 96 * 4:
			var image := Image.create_from_data(160,96,false,Image.FORMAT_RGBA8,pixels)
			if sprite:
				sprite.update(image)
			else:
				sprite = ImageTexture.create_from_image(image)
			return
		push_warning("Invalid knight frame, switching to GDScript")
		native_enabled = false
		sprite = null
	get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func shape(color: Color, coords: Array, edge := false):
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]).round())
	draw_colored_polygon(points,color)
	if edge:
		points.append(points[0])
		draw_polyline(points,INK,2)

func oval(at: Vector2, radius: Vector2, color: Color):
	for y in range(-radius.y,radius.y):
		var half = roundi(radius.x*sqrt(1-pow((y+0.5)/radius.y,2)))
		draw_rect(Rect2(at.x-half,at.y+y,2*half,1),color)

func leg(x,phase,near):
	var step_x = roundi(7*sin(phase)) if running else 0
	var up = roundi(5*maxf(0,cos(phase))) if running else 0
	var knee = -3 if x<0 else 4
	if x < 0:
		knee -= roundi(5 * rear)
		up += roundi((10 if near else 6) * rear)
		step_x += roundi(4 * rear)
	draw_set_transform(BASE+Vector2(x,0))
	# Keep the knee above the raised hoof so the folded leg stays a simple polygon.
	var joint_y = -12 - roundi(up * 0.6)
	shape(ICE if near else STEEL,[-5,-23,5,-23,knee+3,joint_y,step_x+2,-3-up,step_x-4,-3-up,knee-3,joint_y],true)
	if near:
		shape(MILK,[-4,-22,1,-21,knee+1,joint_y,step_x,-5-up,step_x-3,-5-up,knee-2,joint_y])
	draw_set_transform(BASE+Vector2(x+step_x,-up))
	shape(INK,[-5,-5,3,-5,3,0,-7,0,-7,-2])
	draw_rect(Rect2(-4,-5,6,2),GOLD if near else DARK)

func horse(bob,flow,nod):
	draw_set_transform(BASE+Vector2(0,bob))
	# Wind-swept tail and blanket.
	shape(ICE,[15,-31,27,-33,34,-29,41,-16+flow,48,-14+flow,41,-11+flow,45,-8+flow,33,-10+flow,27,-16,23,-24],true)
	shape(MILK,[22,-31,28,-31,33,-27,40,-16+flow,35,-18+flow,29,-25])
	shape(STEEL,[-24,-31,-15,-36,15,-35,23,-30,25,-21,21,-15,10,-13,-14,-13,-22,-17],true)
	shape(ICE,[-22,-31,-10,-34,15,-34,22,-29,23,-21,18,-17,-13,-16,-21,-20])
	shape(MILK,[11,-33,17,-32,21,-28,21,-22,17,-20,9,-22])
	shape(WINE,[-13,-35,16,-35,13,-17,3,-12,-11,-18],true)
	shape(GOLD,[-10,-21,3,-16,13,-21,13,-18,3,-13,-10,-18])
	shape(RED,[-9,-33,14,-33,11,-23,3,-19,-9,-23])
	# Arched neck, silver face plate, brow and muzzle.
	draw_set_transform(BASE+Vector2(0,bob+nod))
	shape(ICE,[-30,-45,-23,-49,-15,-45,-11,-34,-14,-22,-22,-16,-27,-24,-26,-35],true)
	shape(MILK,[-25,-46,-19,-45,-15,-39,-16,-32,-20,-35,-20,-26,-24,-29])
	shape(STEEL,[-30,-45,-25,-50,-17,-47,-10,-36,-16,-39,-14,-34,-22,-42,-27,-40])
	shape(MILK,[-39,-31,-37,-40,-32,-45,-32,-53,-26,-47,-21,-51,-23,-42,-27,-35,-30,-33,-34,-26,-40,-26,-42,-29],true)
	shape(ICE,[-39,-37,-35,-45,-26,-47,-23,-42,-29,-37,-32,-39,-38,-33],true)
	shape(MILK,[-36,-41,-32,-45,-26,-45,-33,-42,-38,-36])
	shape(INK,[-35,-38,-30,-37,-32,-34,-35,-35])
	shape(STEEL,[-41,-31,-35,-31,-33,-29,-35,-27,-40,-27])
	draw_rect(Rect2(-40,-30,2,2),INK)
	draw_line(Vector2(-36,-31),Vector2(-26,-42),WINE,2)
	draw_line(Vector2(-34,-30),Vector2(-9,-34),INK,2)
	oval(Vector2(-28,-40),Vector2(3,3),INK)
	oval(Vector2(-28,-40),Vector2(2,2),GOLD)

func rider(flow):
	shape(WINE,[3,-51,16,-48,26,-42,37,-40+flow,32,-36+flow,40,-32+flow,22,-30,10,-34],true)
	shape(RED,[8,-48,16,-46,26,-40,34,-39+flow,27,-37,31,-35,21,-36])
	shape(STEEL,[-10,-48,9,-48,8,-33,0,-28,-11,-32],true)
	shape(ICE,[-9,-45,2,-42,-2,-35,-8,-36])
	shape(INK,[-6,-33,6,-33,3,-26,-3,-21,-3,-16,-13,-16,-13,-20,-9,-22,-10,-29])
	shape(STEEL,[-6,-32,3,-31,-2,-26,-8,-25])
	draw_rect(Rect2(-9,-24,6,4),ICE)
	draw_rect(Rect2(-10,-20,6,2),GOLD)
	# Long white crest with a delayed tip.
	shape(ICE,[-4,-65,-3,-73,3,-79,13,-80,20,-77,30,-69+flow,40,-69+flow,36,-65+flow,42,-63+flow,28,-60+flow,18,-62,10,-69,4,-70,2,-64],true)
	shape(MILK,[-2,-72,4,-78,13,-79,20,-75,28,-69+flow,37,-68+flow,28,-66+flow,17,-71,11,-75,4,-74])
	shape(STEEL,[7,-72,14,-71,24,-65,34,-64+flow,27,-62+flow,19,-64])
	shape(GOLD,[-5,-71,4,-71,3,-64,-4,-64],true)
	# Round great helm, dark visor, gold rim and cheek vents.
	shape(STEEL,[-14,-58,-12,-64,-6,-68,4,-68,11,-63,13,-56,10,-47,2,-43,-11,-45,-15,-49],true)
	shape(ICE,[-13,-59,-10,-64,-5,-67,3,-67,8,-63,8,-58,4,-53,-9,-53])
	shape(MILK,[-12,-60,-8,-65,-2,-66,1,-65,-3,-63,-5,-58])
	shape(INK,[-17,-59,-7,-58,7,-60,4,-52,-14,-51])
	shape(GOLD,[-16,-60,-7,-59,7,-61,6,-59,-7,-57,-16,-58])
	shape(Color("ff7053"),[-13,-56,-6,-55,-8,-53,-13,-54])
	shape(ICE,[-15,-52,-6,-53,4,-56,2,-46,-6,-43,-14,-46],true)
	shape(MILK,[-14,-51,-7,-52,-7,-45,-13,-47])
	for x in [-5,-2,1]:
		draw_rect(Rect2(x,-51,1,4),DARK)
	oval(Vector2(7,-56),Vector2(3,3),INK)
	oval(Vector2(7,-56),Vector2(2,2),GOLD)
	shape(RED,[-11,-45,-3,-43,8,-48,10,-44,-3,-39,-10,-41],true)

func blade(lean):
	var wind = smoothstep(0,0.29,swing)
	var sweep = smoothstep(0.29,0.61,swing)
	var recover = smoothstep(0.65,1,swing)
	# Foreshorten the blade as it sweeps across the foreground.
	var angle = lerpf(-0.42,-2.95,wind) + 2.92*sweep
	angle = lerpf(angle,-0.42,recover)
	var hand = Vector2(-9+23*wind-32*sweep+9*recover,-31-6*wind+9*sweep-3*recover).round()
	draw_line(Vector2(4,-39),hand,INK,10)
	draw_line(Vector2(4,-39),hand,STEEL,6)
	oval(Vector2(5,-40),Vector2(9,8),INK)
	oval(Vector2(5,-40),Vector2(8,7),STEEL)
	oval(Vector2(4,-42),Vector2(7,4),ICE)
	draw_rect(Rect2(0,-45,7,2),MILK)
	draw_rect(Rect2(-1,-37,12,2),GOLD)
	draw_set_transform(lean+hand,angle,Vector2(0.45+0.55*absf(cos(angle)),1))
	shape(ICE,[-47,0,-38,-3,-6,-3,-6,3,-38,3],true)
	shape(MILK,[-46,0,-37,-2,-7,-2,-7,0])
	shape(GOLD,[-8,-8,-5,-6,-4,6,-8,8,-7,2,-7,-2],true)
	draw_rect(Rect2(-5,-2,14,4),INK)
	oval(Vector2(9,0),Vector2(3,3),GOLD)
	oval(Vector2.ZERO,Vector2(5,5),INK)
	oval(Vector2.ZERO,Vector2(4,3),STEEL)
	draw_rect(Rect2(-3,-3,5,2),ICE)

func trail():
	if swing<0.30 or swing>0.81:
		return
	draw_set_transform(BASE+Vector2(-11,-33))
	var phase = (swing-0.30)/0.51
	for layer in 2:
		var arc := PackedVector2Array()
		for i in 25:
			var u = i/24.0
			var a = lerpf(-0.4+3.4*phase,minf(4.1,0.9+5.6*phase),u)
			var width = (15-9*layer)*sin(PI*u)*(1-phase)
			var tip = Vector2(74*cos(a),22*sin(a))
			arc.append(tip)
			if i>0 and i<24:
				arc.insert(0,tip-Vector2(cos(a),sin(a))*width)
		draw_colored_polygon(arc,Color("ffb550") if layer==0 else MILK)

func _draw():
	var phase = TAU*(tick%96)/96.0
	var gait = TAU*(tick%20)/20.0
	var bob = roundi(2*sin(gait*2)) if running else roundi(sin(phase))
	var flow = roundi(3*sin(phase-0.8)) + int(running)*3
	var lunge = roundi(11*sin(PI*swing)*smoothstep(0.2,0.5,swing))
	leg(-11,gait+PI,false)
	leg(20,gait+0.6,false)
	leg(-19,gait,true)
	leg(13,gait+PI+0.6,true)
	horse(bob,flow,roundi(sin(phase-0.5)))
	var lean = BASE+Vector2(-lunge,bob+roundi(sin(phase))+roundi(lunge*0.35))
	draw_set_transform(lean)
	rider(flow)
	blade(lean)
	trail()
