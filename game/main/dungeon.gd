extends RefCounted

const NAMES = ["서류 전형","인적성","실무 면접","임원 면접","최종 면접"]
const LIMITS = [15,18,20,22,30]
const LIFE = [100,150,200,260,400]
const DIRS = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const CARDS = [
	["당근에 판 성검과 갑옷","방어력 −10","일반","마왕 되면 다크 소드 줄 텐데 미리 팔아버림."],
	["무거운 사직서 뭉치","제한 −2턴 · 함정과 몬스터 피해 +35%","일반","짧고 굵게 맞고 끝낸다."],
	["유리 멘탈(심장)","받는 피해 ×2 · 치유 ×1.5","희귀","칭찬에 흔들리고 욕에 퇴사각."],
	["저주받은 황금 왕관","사직서 피해 배율 ×4","전설","왕관 무게는 모르겠고 빨리 지옥이나 보내줘!"],
	["가시 박힌 워커","한 칸 이동할 때마다 출혈 3","일반","왕국에서 지급한 신발이 작다."],
	["유통기한 지난 탕비실 포션","힐 장판 대신 3턴간 독 8","일반","배탈 나서 조퇴해야지."],
	["지옥불 예행연습 망토","매 턴 최대 HP의 4% 화상","희귀","미리 사우나 적응 훈련 중."],
	["역병의 성배","상태이상 종류당 치유 −30%","전설","만신창이일수록 약발이 안 듣는다."],
	["교단 탈퇴서","교단 치유 −30%","일반","이제 남남입니다."],
	["투명 망토(반쪽짜리)","사제 치유 및 보호막 사거리 −1","일반","인사팀 눈을 피해 짐 싸기."],
	["보호막 알레르기","보호막을 깨고 피해 12","희귀","나 과잉보호 체질 아니라고!"],
	["가스라이팅 거부권","치유가 35% 확률로 피해로 전환","전설","가족 같은 분위기라는 말에 극대노."]
]
const MAPS = [
	["....p....","..#...#..","....^....",".........","a.^.@.^.a",".........","....^....","..#...#..","....p...."],
	["p.......p","....c....","..~...~..",".........",".g..@..g.",".........","....~....",".........","........."],
	["p...c...p","..#...#..",".........",".........","a...@...a",".........",".........","..#...#..","....s...."],
	["p...s...p",".c.....c.","..~.g.~..",".........",".g..@..g.",".........","..~...~..","....~....","........."],
	[".........","....#....",".........",".........",".#..B..#.",".........","....@....","....#....","........."]
]
const TYPES = {"p":"사제","a":"궁수","g":"고블린","s":"보호막","c":"연금술","B":"대성녀"}
var stage = 0
var elite = false
var cards = []
var gold = 0
var blessing = 0
var hero: Vector2i
var hp: int
var maximum: int
var shield = 0
var turn = 1
var limit: int
var used = false
var cooldown = 0
var exposed = false
var tiles = {}
var units = []
var flowers = {}
var pools = {}
var effects = []
var relics = {}
var stun = 0
var result = ""
var log_lines = []
var hurt = false
var healed = false
var bleed = false
var burning = false
var poisoned = false
var edge = []

func start(level, hard = false):
	stage = level
	elite = hard
	maximum = LIFE[level]
	hp = maximum
	limit = LIMITS[level] - (2 if 1 in cards else 0) - (3 if elite else 0)
	shield = 0
	turn = 1
	cooldown = 0
	used = false
	hurt = false
	healed = false
	exposed = false
	stun = 0
	result = ""
	tiles.clear()
	units.clear()
	relics.clear()
	flowers.clear()
	pools.clear()
	effects.clear()
	log_lines.clear()
	edge.clear()
	for y in 9:
		for x in 9:
			var pos = Vector2i(x,y)
			var symbol = MAPS[level][y][x]
			if symbol == "@":
				hero = pos
			elif symbol in TYPES:
				add_unit(symbol,pos)
			elif symbol != ".":
				tiles[pos] = symbol
			if x in [0,8] or y in [0,8]:
				edge.append(pos)
	edge.shuffle()
	if elite:
		add_unit("p",Vector2i(0,6))
		add_unit("p",Vector2i(8,6))
	if level < 4:
		var empty = []
		for y in range(1,8):
			for x in range(1,8):
				var pos = Vector2i(x,y)
				if can_enter(pos) and not tiles.has(pos) and pos != hero:
					empty.append(pos)
		empty.shuffle()
		for i in (2 if level == 2 else randi_range(1,2)):
			tiles[empty[i]] = "*"
	else:
		log_lines.append("대성녀  “후임 구할 때까지는 절대 못 죽으세요!”")
	plan()

func add_unit(kind,pos):
	units.append({"kind":kind,"pos":pos,"next":pos,"area":[],"beam":[],"forced":false})

func distance(a,b):
	var d = (a-b).abs()
	return d.x+d.y

func can_enter(pos):
	if not Rect2i(0,0,9,9).has_point(pos) or tiles.get(pos) == "#":
		return false
	for u in units:
		if u.pos == pos:
			return false
	return true

func square(center,r):
	var area = []
	for y in range(maxi(0,center.y-r),mini(9,center.y+r+1)):
		for x in range(maxi(0,center.x-r),mini(9,center.x+r+1)):
			area.append(Vector2i(x,y))
	return area

func rays(origin,length,block_units):
	var area = []
	for d in DIRS:
		for i in range(1,length+1):
			var p = origin+d*i
			if not Rect2i(0,0,9,9).has_point(p) or tiles.get(p) == "#":
				break
			if block_units and units.any(func(u): return u.next == p):
				break
			area.append(p)
	return area

func step(origin,target,reserved,away=false):
	var best = origin
	for d in DIRS:
		var p = origin+d
		if not can_enter(p) or p == hero or p in reserved:
			continue
		var diff = distance(p,target)-distance(best,target)
		if (diff > 0 if away else diff < 0):
			best = p
	return best

func plan():
	var reserved = []
	for u in units:
		u.next = u.pos
		u.area = []
		u.beam = []
		var dist = distance(hero,u.pos)
		match u.kind:
			"p":
				u.next = step(u.pos,hero,reserved)
			"s":
				if turn % 2 == 0:
					u.next = step(u.pos,hero,reserved)
				u.area = square(u.next,1 if 9 in cards else 2)
			"c":
				if dist < 2 or dist > 3:
					u.next = step(u.pos,hero,reserved,dist < 2)
				if turn % 3 == 1:
					u.area = square(hero,1)
			"g":
				if u.forced or hero in square(u.pos,1):
					u.area = square(u.pos,1)
				else:
					u.next = step(u.pos,hero,reserved)
			"a":
				for other in units:
					if other.kind in ["p","s"] and distance(other.pos,u.pos)==1 and not u.forced:
						u.next = step(u.pos,other.pos,reserved,true)
						break
				if u.next == u.pos:
					var diff = hero-u.pos
					if u.forced and diff.x*diff.y != 0:
						u.area = [hero]
					elif hero in rays(u.pos,4,false):
						for i in range(1,5):
							var p = u.pos+diff.sign()*i
							if p not in rays(u.pos,4,false):
								break
							u.area.append(p)
			"B":
				if stun == 0:
					if turn % 2 == 0:
						var vertical = turn % 4 == 0
						var line = mini(7,hero.x if vertical else hero.y)
						for j in range(line,line+2):
							for i in 9:
								u.area.append(Vector2i(j,i) if vertical else Vector2i(i,j))
					if turn % 4 == 0:
						u.beam = rays(u.pos,8,false)
					if turn % 3 == 0:
						var choices = []
						for p in square(hero,3):
							if can_enter(p) and distance(p,hero) <= 2 and p != hero:
								choices.append(p)
						if choices:
							relics[choices.pick_random()] = turn+2
		reserved.append(u.next)
	for u in units:
		if u.kind == "p":
			u.area = rays(u.next,2 if 9 in cards else 3,true)
			if u.next != u.pos:
				u.area.append(u.next)

func damage(base,source,hit=false):
	var factor = (1.0-(blessing-(10 if 0 in cards else 0))*0.015)*(2 if 2 in cards else 1)
	if hit:
		if exposed:
			factor *= 4.0 if 3 in cards else 2.5
		if 1 in cards:
			factor *= 1.35
	var amount = floori(base*factor+0.0001)
	var absorb = mini(shield,amount)
	shield -= absorb
	hp = maxi(0,hp-amount+absorb)
	hurt = true
	log_lines.append("%s −%d" % [source,amount])
	if hp == 0:
		result = "clear"

func heal(base,source):
	var reduction = 0.3 if 8 in cards else 0.0
	if 7 in cards:
		reduction += 0.3*(int(bleed)+int(burning)+int(poisoned))
	var value = roundi(base*maxf(0,1-reduction)*(2 if exposed else 1)*(1.5 if 2 in cards else 1))
	if 11 in cards and randf()<0.35:
		damage(value,"거부권")
		return
	var surplus = maxi(0,hp+value-maximum)
	hp = mini(maximum,hp+value)
	healed = true
	log_lines.append("%s +%d" % [source,value])
	if surplus:
		protect(surplus)
	check_health()

func protect(value):
	if 10 in cards:
		shield = 0
		damage(12,"알레르기")
	else:
		shield = mini(50,shield+value)
		log_lines.append("보호막 +%d" % value)
		check_health()

func check_health():
	if hp == maximum and shield == 50:
		result = "healthy"

func act(action):
	var skill = action if action is String else ""
	if result or (skill=="q" and used) or (skill=="e" and cooldown>0):
		return false
	var moving = action is Vector2i
	if moving and (action not in DIRS or not can_enter(hero+action)):
		return false
	exposed = skill=="space"
	hurt = false
	healed = false
	bleed = moving and 4 in cards
	burning = 6 in cards
	poisoned = false
	log_lines.clear()
	cooldown = maxi(0,cooldown-1)
	if moving:
		hero += action
		if flowers.get(hero,0)<turn:
			match tiles.get(hero,""):
				"^","~":
					var lava = tiles[hero]=="~"
					damage(25 if lava else 18,"용암" if lava else "가시",true)
					flowers[hero] = turn+4
					if lava:
						effects.append(["화상",6,2])
				"*":
					tiles.erase(hero)
					effects.append(["독",7,4])
	elif skill=="q":
		used = true
		damage(15,"독약")
		effects.append(["독",7,3])
	elif skill=="e":
		cooldown = 3
		var reserved = units.map(func(u): return u.next)
		for u in units:
			if u.kind in ["a","g"] and distance(hero,u.pos)<=2:
				u.pos = step(u.pos,hero,reserved)
				u.next = u.pos
				u.area = []
				u.forced = true
				log_lines.append("도발 성공")
	if not result:
		status_phase()
	if not result:
		monsters(skill=="e")
	if not result:
		church()
	if not result and turn>=limit:
		result = "timeout"
	if not result:
		turn += 1
		if stage == 3 and edge:
			tiles[edge.pop_back()] = "~"
		plan()
	return true

func status_phase():
	if pools.get(hero,0)>=turn and 5 in cards:
		effects.append(["독",8,3])
	if bleed:
		damage(3,"출혈")
	for effect in effects.duplicate():
		if result:
			return
		poisoned = poisoned or effect[0]=="독"
		burning = burning or effect[0]=="화상"
		damage(effect[1],effect[0])
		effect[2] -= 1
		if effect[2]==0:
			effects.erase(effect)
	if not result and 6 in cards:
		damage(maximum*0.04,"망토")

func purify():
	for u in units.duplicate():
		if u.kind=="g" and units.any(func(v): return v.kind in ["s","p"] and distance(u.pos,v.pos)<=1):
			units.erase(u)
			log_lines.append("고블린 정화")

func monsters(taunting):
	stun = maxi(0,stun-1)
	for p in relics.keys():
		if relics[p]<=turn:
			relics.erase(p)
			if hero in square(p,1):
				if exposed:
					stun = 1
				damage(100 if exposed else 40,"신성 폭주")
				if result:
					return
	purify()
	for u in units.duplicate():
		if u.kind not in ["a","g"] or (taunting and u.forced):
			continue
		u.forced = false
		if u.next != hero:
			u.pos = u.next
		if u.area:
			if u.kind=="g":
				units.erase(u)
			if hero in u.area:
				damage(45 if u.kind=="g" else 18,"자폭" if u.kind=="g" else "화살",true)
				if result:
					return
	purify()

func church():
	if pools.get(hero,0)>=turn and 5 not in cards:
		heal(8,"장판")
	for u in units:
		if result:
			return
		if u.kind in ["g","a"]:
			continue
		if u.next != hero:
			u.pos = u.next
		if u.kind in ["p","s"] and tiles.get(u.pos)=="*":
			tiles.erase(u.pos)
		if u.kind=="c" and u.area:
			for p in u.area:
				pools[p] = turn+2
		if hero in u.area:
			match u.kind:
				"p": heal(15,"사제")
				"s": protect(25)
				"c": heal(22,"포션")
				"B": heal(30,"심판선")
		if not result and hero in u.beam:
			protect(40)
	purify()
