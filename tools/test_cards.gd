extends SceneTree

const Battle = preload("res://game/main/battle.gd")
const C = Battle.Card
var failed := 0

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failed += 1

func setup(cards: Array):
	var b = Battle.new()
	b.hand = cards.duplicate()
	return b

func _initialize():
	var b = Battle.new()
	var all = b.hand + b.deck
	check(b.hand.size()==5 and all.size()==9 and Battle.CARDS.size()==7,"starter size")
	for id in Battle.CARDS.size():
		check(all.count(id)==(3 if id==C.SCOUT else 1),"starter count %d"%id)
		b = setup([id,C.SCOUT])
		var pile = b.deck.duplicate()
		var prediction = b.preview(0)
		check(b.deck==pile and b.hand==[id,C.SCOUT] and b.hp==100 and b.enemy==100,"preview mutation %d"%id)
		check(prediction==b.play(0),"preview mismatch %d"%id)

	b = setup([C.BREAKTHROUGH,C.SCOUT])
	var m = b.play(0)
	check(m.attack==9 and b.orb==0 and b.remaining==0 and not m.ends,"exact cost continues")
	b = setup([C.SCOUT,C.BREAKTHROUGH,C.SCOUT])
	b.play(0)
	m = b.play(0)
	check(b.enemy==80 and m.attack==17 and m.excess==1 and m.hit==18 and m.ends,"overpay")
	b = setup([C.BREAKTHROUGH,C.SCOUT])
	b.orb=-2
	b.enemy=92
	m=b.play(0)
	check(b.enemy==75 and b.orb==1 and b.pivot==1 and not m.ends and b.penalty==1,"break saves turn")
	check(b.play(-1).mana==1,"carry reduction")
	b=setup([C.LEVER,C.BREAKTHROUGH,C.SCOUT])
	b.play(0)
	m=b.play(0)
	check(b.enemy==91 and b.orb==1 and b.pivot==1 and not m.ends,"lever setup")
	m=b.play(-1)
	b.counter(m)
	check(b.pivot==1 and b.orb==-3 and b.remaining==4 and b.turn==2 and b.hand.size()==5,"persistent pivot")
	for enemy in [100,84]:
		b=setup([C.LEVER,C.SCOUT])
		b.enemy=enemy
		b.orb=0
		b.pivot=1
		m=b.play(0)
		check(m.attack==9 and m.orb==1 and m.ends==(enemy==100) and m.pivot==int(enemy==84),"lever cashout")
	for p in [-1,0,1]:
		b=setup([C.LAST_STAND,C.SCOUT])
		b.pivot=p
		m=b.play(0)
		check(m.attack==(17 if p<0 else 11) and b.pivot==maxi(p,0) and not m.ends,"last stand")
		b=setup([C.FORTIFY])
		b.pivot=p
		m=b.play(0)
		check(m.attack==5 and m.pivot==p+int(p<=0) and m.ends,"fortify and empty hand")
	for count in [0,3,4]:
		b=setup([C.SUPPLY])
		b.deck.clear()
		b.discard=[C.SCOUT]
		b.played=count
		m=b.play(0)
		check(not m.ends and b.hand==[C.SCOUT] and b.discard==[C.SUPPLY] and b.remaining==(4 if count==0 else 3),"supply and fatigue")
	b=setup([C.BREAKTHROUGH])
	b.played=3
	check(b.play(0).attack==17,"fatigue included in bonus")
	for enemy in [100,96]:
		b=setup([C.METEOR,C.SCOUT])
		b.enemy=enemy
		m=b.play(0)
		check(m.attack==21 and m.ends and m.orb==3 and m.mana==(5 if enemy==100 else 3) and m.hit==(22 if enemy==100 else 18),"meteor")
	b=setup([C.METEOR])
	b.hp=60
	b.enemy=90
	b.pivot=3
	b.orb=3
	b.played=4
	m=b.play(0)
	check(m.attack==24 and m.orb==10 and m.excess==7 and m.pivot==3 and m.mana==7 and m.hit==27,"stack, cap, overflow")
	b.counter(m)
	check(b.hp==33 and b.pivot==0 and b.orb==-4 and b.penalty==0,"dark meteor + friendly break")
	b=setup([C.LEVER,C.SUPPLY])
	b.hp=10
	check(b.play(0).attack==0 and b.play(0).attack==0,"no bonuses on utility")
	b=setup([C.SCOUT,C.SCOUT])
	b.enemy=28
	b.hp=80
	b.orb=0
	m=b.play(0)
	check(m.summons and m.enemy==50 and m.entrance_damage==8 and m.ends and m.excess==1 and m.hit==20,"entrance forces counter")
	check(b.hp==80 and b.pivot==1 and b.resolve_entrance()==8 and b.hp==72 and b.pivot==0 and b.resolve_entrance()==0,"delayed entrance")
	b.counter(m)
	check(b.hp==52 and b.pivot==0,"boss multiplier")
	b=setup([C.METEOR,C.SCOUT])
	b.enemy=26
	b.hp=10
	b.pivot=3
	b.orb=-4
	m=b.play(0)
	check(m.summons and not m.ends and m.hit==20 and b.enemy==50,"boss before counter")
	b.resolve_entrance()
	b.enemy=3
	m=b.play(0)
	check(not m.summons and not m.ends and b.enemy==0,"no counter after lethal")
	b=setup([C.METEOR])
	b.turn=12
	b.pivot=-2
	b.orb=-2
	b.boss_active=true
	m=b.play(0)
	check(m.hit==45 and m.counter_pivot==-3,"boss pressure and no turn scaling")
	check(Battle.breaks(76,25)==3 and Battle.breaks(75,51)==0,"threshold crossings")
	print("Card checks failed: ",failed)
	quit(int(failed!=0))
