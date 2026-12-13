extends SceneTree

const Battle = preload("res://game/main/battle.gd")
const C = Battle.Card
var failed := 0

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failed += 1

func setup(cards: Array, center := 0, mana := 2, enemy_turn := false):
	var b = Battle.new()
	b.hp=100 # Equal-HP fixtures isolate card effects from the underdog bonus.
	if enemy_turn:
		b.active = b.empire
	b.hand.assign(cards)
	b.pivot = center
	b.orb = center-b.direction*mana
	return b

func check_strategy():
	var b = setup([C.SCOUT,C.METEOR],0,1,true)
	check(b.choose_card()==0,"save meteor at one mana")
	b.orb=5
	check(b.choose_card()==1,"commit meteor at five mana")
	b.orb=1
	b.hp=24
	b.hand.push_front(C.SUPPLY)
	check(b.choose_card()==1,"skip supply for a guaranteed two-card lethal")
	b.play(b.choose_card())
	check(b.remaining==0 and b.choose_card()==1,"do not pass up lethal")
	check(b.play(b.choose_card()).hp==0,"finish combo")
	b=setup([C.METEOR],0,0,true)
	check(b.choose_card()==-1,"pass instead of donating six mana")
	b=setup([C.SCOUT,C.METEOR],0,1,true)
	b.hp=20
	check(b.choose_card()==1,"prefer immediate lethal")
	b=setup([C.SCOUT],0,0,true)
	b.boss_active=true
	check(b.choose_card()==0,"boss damage justifies one extra mana")
	b.played=3
	check(b.choose_card()==-1,"fourth card surcharge changes decision")
	b.hp=77
	check(b.choose_card()==0,"a break refunds the surcharge")
	b=setup([C.SUPPLY,C.FORTIFY],0,0,true)
	b.hp=21
	b.deck.assign([C.METEOR,C.SCOUT])
	var choice: int = b.choose_card()
	check(b.hand==[C.SUPPLY,C.FORTIFY] and b.deck==[C.METEOR,C.SCOUT] and b.played==0 and b.hp==21,"planning is pure")
	b.deck.reverse()
	check(choice==0 and choice==b.choose_card(),"hidden draw order does not affect planning")
	b.play(choice)
	check(b.choose_card()==1,"replan for the newly drawn meteor")

func _initialize():
	check_strategy()
	var b = Battle.new()
	check(b.hp==200 and b.enemy==100 and b.territory()==0.5,"starting HP and formation")
	check(b.troop_count(0)==12 and b.troop_count(1)==12,"starting troops")
	for piles in [b.kingdom,b.empire]:
		var all = piles.hand + piles.deck
		check(all.size()==9 and Battle.CARDS.size()==7,"starter size")
		for id in Battle.CARDS.size():
			check(all.count(id)==(3 if id==C.SCOUT else 1),"starter count %d"%id)
	check(b.hand.size()==5 and b.remaining==2 and b.orb==-2,"opening")
	for reverse in [false,true]:
		for id in Battle.CARDS.size():
			b=setup([id,C.SCOUT],0,2,reverse)
			var pile = b.deck.duplicate()
			var prediction = b.preview(0)
			check(b.deck==pile and b.hand==[id,C.SCOUT] and b.hp==100 and b.enemy==100,"pure preview")
			check(prediction==b.play(0),"preview mismatch %d"%id)
		for balance in [-3,-1,0,1,3]:
			for mana in [0,1,2]:
				b=setup([C.SCOUT],balance,mana,reverse)
				var m=b.play(0)
				var wanted=maxi(0,2+absi(mana-1)+(-1 if not reverse else 1)*balance)
				check(m.ends and m.next_mana==wanted,"project next mana")
				b.next_turn()
				check(b.enemy_turn!=reverse and b.remaining==wanted and b.pivot==balance and b.played==0,"handoff")
		b=setup([C.SCOUT,C.SCOUT,C.METEOR],0,2,reverse)
		b.play(0)
		check(not b.play(0).ends and b.remaining==0,"exact cost continues")
		check(b.play(0).excess==5,"break reduces excess")
		b=setup([C.BREAKTHROUGH,C.SCOUT],0,2,reverse)
		if reverse:b.hp=92
		else:b.enemy=92
		var hit=b.play(0)
		check(hit.attack==17 and hit.swings==1 and hit.remaining==0 and not hit.ends,"break saves turn")
		b=setup([C.SUPPLY],0,1,reverse)
		b.deck.clear()
		b.active.discard.assign([C.SCOUT])
		b.played=3
		check(not b.play(0).ends and b.hand==[C.SCOUT] and b.remaining==1 and b.cost(C.SCOUT)==2,"supply and fatigue")
		for p in [-1,0,1]:
			var pos=p*(-1 if reverse else 1)
			b=setup([C.LAST_STAND,C.SCOUT],pos,3,reverse)
			hit=b.play(0)
			check(hit.attack==(17 if p<0 else 11) and b.pivot==maxi(p,0)*b.direction,"last stand")
			b=setup([C.FORTIFY],pos,2,reverse)
			check(b.play(0).pivot==(p+int(p<=0))*b.direction,"fortify")
			b=setup([C.LEVER],pos,2,reverse)
			hit=b.play(0)
			check(hit.attack==(9 if p>0 else 0) and b.pivot==(p+(-1 if p>0 else 1))*b.direction,"lever")
	b=setup([C.SCOUT,C.SCOUT],1,1)
	var m=b.play(-1)
	check(m.bonus==1 and m.next_mana==2,"unused to red")
	b.next_turn()
	check(b.remaining==2 and b.hand.size()==5 and b.kingdom.hand.is_empty(),"enemy hand")
	b.hand.assign([C.SCOUT,C.SCOUT,C.SCOUT])
	b.play(b.choose_card())
	check(b.hp==97 and b.played==1 and not b.turn_over,"enemy first")
	b.play(b.choose_card())
	check(b.hp==94 and b.remaining==0,"enemy second")
	m=b.play(0)
	b.next_turn()
	check(m.bonus==1 and b.remaining==4 and b.turn==2,"overpay to blue")
	b=setup([C.SCOUT,C.METEOR],0,1)
	b.enemy=28
	b.hp=80
	m=b.play(0)
	check(m.summons and m.enemy==50 and m.entrance_damage==8 and m.pivot==0 and not m.ends,"entrance")
	check(b.resolve_entrance()==8 and b.hp==72 and b.pivot==0 and b.resolve_entrance()==0,"delayed entrance")
	b=setup([C.SCOUT],0,2,true)
	b.boss_active=true
	check(b.preview(0).attack==5,"boss default")
	b.boss_attack_multiplier=2
	check(b.play(0).attack==6,"boss tuning")
	b=setup([C.SCOUT])
	b.boss_trigger_hp=40
	b.boss_restore_hp=77
	b.enemy=43
	b.entrance_damage_percent=20
	check(b.play(0).summons and b.enemy==77 and b.resolve_entrance()==20,"custom boss")
	b=setup([C.METEOR],3,0)
	b.played=4
	b.hp=60
	b.enemy=90
	m=b.play(0)
	check(m.attack==24 and m.orb==10 and m.excess==7,"stacked bonus and overflow")
	check(Battle.breaks(76,25)==3 and Battle.breaks(75,51)==0,"thresholds")
	print("Card checks failed: ",failed)
	quit(int(failed!=0))
