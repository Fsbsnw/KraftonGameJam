extends RefCounted

enum Kind { NORMAL, HEAVY, BREAK, METEOR, BOSS }

static func classify(damage: int, breaks: int, meteor_card: bool) -> Kind:
	if meteor_card:
		return Kind.METEOR
	if breaks > 0:
		return Kind.BREAK
	return Kind.HEAVY if damage >= 14 else Kind.NORMAL

# Generated once at pixel resolution. The brightest layer burns away first.
const PALETTE := [Color("321e40"), Color("672443"), Color("aa3044"), Color("ee4437"),
	Color("ff782e"), Color("ffb740"), Color("ffe68a"), Color("fffbe1")]
static var burst_frames: Array[Texture2D] = []
static var boulder: Texture2D

# Voronoi facets with a cooling crust and bright cracks around the rim.
static func make_boulder() -> Texture2D:
	var img := Image.create(48,48,false,Image.FORMAT_RGBA8)
	var seeds := PackedVector2Array()
	for i in 21:
		seeds.append(Vector2.RIGHT.rotated(i*2.4)*sqrt(i/21.0)*23)
	for y in 48:
		for x in 48:
			var p := Vector2(x-24,y-24)
			var edge := p.length()+sin(p.angle()*7)+0.6*cos(p.angle()*11)
			if edge > 22:
				continue
			var nearest := INF
			var second := INF
			var cell := 0
			for i in seeds.size():
				var d := p.distance_squared_to(seeds[i])
				if d < nearest:
					second = nearest
					nearest = d
					cell = i
				else:
					second = minf(second,d)
			var tone := cell%2 + int(p.y>9)
			if second-nearest < 17:
				tone = 2 if edge < 10 else 4
			if edge > 19:
				tone = 5 if p.y>0 else 3
			if edge > 21:
				tone = 7
			img.set_pixel(x,y,PALETTE[tone])
	return ImageTexture.create_from_image(img)

static func puff(img: Image, at: Vector2, r: float, tone: int):
	var radius := roundi(r)
	if radius < 1:
		return
	for y in range(-radius,radius):
		var width := roundi(sqrt(radius*radius-(y+0.5)*(y+0.5)))
		img.fill_rect(Rect2i(roundi(at.x)-width,roundi(at.y)+y,2*width,1),PALETTE[tone])

static func prepare():
	if not burst_frames.is_empty():
		return
	boulder = make_boulder()
	for frame in 14:
		var img := Image.create(80,72,false,Image.FORMAT_RGBA8)
		var t := frame/14.0
		var rise: float = 1.0-pow(1.0-t,3)
		var spread := 0.25+0.75*smoothstep(0,0.32,t)
		var cool := smoothstep(0.28,1,t)
		for i in 13:
			var a := PI*(i+0.4)/13.0
			var dir := Vector2(cos(a),-sin(a))
			var pos := Vector2(40,60)+dir*Vector2(27,35)*rise+Vector2(0,-8*t)
			var r := (9+i*7%5)*spread*(1.0-cool)
			var tone := clampi(roundi(4*sin(a)-cool*5),0,3)
			puff(img,pos,r,tone)
			puff(img,pos-Vector2(1,2),r*0.79,tone+1)
			puff(img,pos-dir*4,r*0.6,tone+2)
		for i in 9:
			var a := PI*(i+0.3)/9.0
			var pos := Vector2(40,56-14*t)+Vector2(19*cos(a),-23*sin(a))*rise
			var r := (11+i%4)*(1.0-smoothstep(0.26,0.84,t))
			puff(img,pos,r,4)
			puff(img,pos+Vector2(0,2),r*0.78,5)
			puff(img,pos+Vector2(0,3),r*0.52,6)
		for i in 7:
			var pos := Vector2(40+sin(i*4.4)*10*rise,56-4*i*rise-9*t)
			var r := (12-i%3)*(1.0-smoothstep(0.16,0.65,t))
			puff(img,pos,r,6)
			puff(img,pos,r*0.74,7)
		for side in [-1,1]:
			for i in 5:
				var pos := Vector2(40+side*(6+i*5)*spread,63-i*i*0.85-8*t)
				var r := (5+i%3)*spread*(1.0-cool)
				puff(img,pos,r,0)
				puff(img,pos+Vector2(0,-2),r*0.85,1)
				puff(img,pos+Vector2(-side,-3),r*0.65,2)
		burst_frames.append(ImageTexture.create_from_image(img))

static func burst(c: Node2D, ground: Vector2, t: float, size: float):
	if t < 0 or t >= 1 or size <= 0:
		return
	var frame := mini(floori(t*14),13)
	var fade := 1.0-smoothstep(0.62,1.0,t)
	for i in (11 if t < 0.82 and size >= 0.1 else 0):
		var axis := Vector2.RIGHT.rotated(-PI*(i+0.45)/11)
		var tip := ground+axis*size*(0.4+sqrt(t))*(42+i*13%25)
		var base := ground.lerp(tip,t)
		var wing := axis.orthogonal()*size*3*(1-t)
		c.draw_colored_polygon(PackedVector2Array([base+wing,tip,base-wing]),Color(PALETTE[3+i%3],fade))
	c.draw_texture_rect(burst_frames[frame],Rect2((ground-Vector2(40,65)*size).round(),
		Vector2(80,72)*size),false,Color(1,1,1,fade))

static func gather(c: Node2D, center: Vector2, t: float, color: Color):
	if t <= 0 or t >= 1:
		return
	for i in 10:
		var u := fposmod(t+i*0.31,1)
		var ray := Vector2.RIGHT.rotated(i*2.4+t*0.8)
		var p := center+ray*(4+40*(1-u))
		c.draw_line(p,p+ray*(3+7*u),Color(color,u),2)
	c.draw_circle(center,2+6*t,Color(color,0.84))
	c.draw_circle(center,1+3*t,Color.WHITE)

static func meteor(c: Node2D, at: Vector2, age: float, color: Color, size_multiplier: float):
	# The ground seal contracts as the rock approaches. Contact is age zero.
	if age < 0:
		var t := clampf(1+age/0.7,0,1)
		var glow := smoothstep(0,0.22,t)
		c.draw_set_transform(at,t*0.08,Vector2(1,0.4))
		var radius := (110-46*t)*glow
		for k in [1.0,0.84]:
			c.draw_arc(Vector2.ZERO,radius*k,0,TAU,48,Color(color,glow),3)
		for i in 12:
			var dir := Vector2.RIGHT.rotated(PI*i/6+t)
			c.draw_line(dir*radius,dir.rotated(PI/3)*radius,Color(color,glow*0.85),2)
		c.draw_set_transform(Vector2.ZERO)
		var fall := pow(clampf((t-0.38)/0.62,0,1),2.0)
		var pos := at+Vector2(-59,-106)*(1-fall)
		var r := (8+32*smoothstep(0,0.55,t))*size_multiplier
		for i in range(6,0,-1):
			var tail := pos-Vector2(6,12)*i*fall*size_multiplier
			c.draw_circle(tail,r*(1.0-i*0.09),Color(color,0.72))
		c.draw_circle(pos,r+5*size_multiplier,Color(color,0.45))
		c.draw_circle(pos,r+2*size_multiplier,color)
		c.draw_set_transform(pos.round(),snappedf(t*1.5,0.08))
		c.draw_texture_rect(boulder,Rect2(-r,-r,r*2,r*2),false)
		c.draw_set_transform(Vector2.ZERO)
		for i in 12:
			var ray := Vector2.RIGHT.rotated(i*TAU/12+t)
			var p := pos+ray*(r+size_multiplier*(6+8*sin(4*t+i)))
			c.draw_rect(Rect2(p.round(),Vector2(3,3)),PALETTE[6])
		return
	var u := clampf(age/0.58,0,1)
	c.draw_set_transform(at,0,Vector2(1,0.45))
	c.draw_circle(Vector2.ZERO,68,Color(0.15,0.05,0.10,0.55*(1-u)))
	c.draw_arc(Vector2.ZERO,16+170*sqrt(u),0,TAU,52,Color(color,1-u),7-6*u)
	c.draw_set_transform(Vector2.ZERO)
	burst(c,at+Vector2(0,26),age/0.44,2.25)

static func debris(c: Node2D, center: Vector2, t: float, direction: int):
	if t<0 or t>=1:
		return
	for i in 26:
		var u := minf(1,t*(1+0.12*(i%4)))
		var dx := (i*67%197-98)+direction*43
		var pos := center+Vector2(dx*u,-(55+i*37%210)*u*(1-u)+(i%5-2)*8*u)
		var ink: Color = [Color("563544"),Color("90ac43"),Color("ffbe51"),Color("b67957")][i%4]
		c.draw_line(pos.round(),pos.round()+Vector2(6,0).rotated(i+u*9),Color(ink,1-u*u),3)
	for i in 5:
		var p := center+Vector2((i-2)*(10+43*t),-14*t)
		c.draw_texture_rect_region(preload("res://assets/art/kingdom/Dust_01.png"),Rect2(p-Vector2(42,36),Vector2(84,66)),
			Rect2(floori(t*8)*64,0,64,64),Color(1,0.84,0.63,0.8*(1-t)))

static func trail(c: Node2D, hand: Vector2, t: float, color: Color):
	if t<0 or t>=1:
		return
	for i in 3:
		var u := maxf(0,t-0.07*i)
		var tip := hand+Vector2(-30-250*sqrt(u),-30+45*u+i*8)
		var tail := tip+Vector2(115*(1-u),-21*(1-u))
		c.draw_line(tail,tip,Color(color,0.8*(1-u)),7-i*2)
		c.draw_line(tail,tip,Color(1,1,0.83,1-u),2)
