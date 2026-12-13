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
	for id in Battle.CARDS.size():
		var sample = setup([id,C.RECRUIT])
		var pile = sample.deck.duplicate()
		var predicted = sample.preview(0)
		check(sample.deck==pile and sample.hand==[id,C.RECRUIT] and sample.hp==100 and sample.enemy==100,"preview mutation %d"%id)
		check(predicted==sample.play(0),"preview mismatch %d"%id)
	var b = Battle.new()
	var all = b.hand + b.deck
	check(b.hand.size()==5 and all.size()==11 and all.count(C.METEOR)==1 and all.count(C.CHARGE)==5 and all.count(C.RECRUIT)==3 and all.count(C.SMASH)==1 and all.count(C.LEVY)==1,"starter")
	for pair in [[C.SMASH,C.FINISH,20],[C.FINISH,C.SMASH,16]]:
		b = setup(pair.slice(0,2))
		b.play(0)
		var m = b.play(0)
		check(m.ends and m.remaining==0 and b.enemy==100-pair[2],"exact finish")
	b = setup([C.SUPPRESS])
	var move = b.play(0)
	check(move.excess==1 and move.mana==2 and move.attack==17,"suppression")
	b = setup([C.OATH,C.VOLLEY])
	b.enemy = 55
	b.play(0)
	check(b.play(0).hits == [15,6,6] and not b.discard.has(C.OATH),"oath and volley")
	b = setup([C.CHARGE,C.CHARGE,C.LOCK])
	b.boss_active = true
	b.hp = 16
	b.enemy = 31
	b.pivot = 1
	check(b.play(0).attack==8 and b.play(0).attack==6,"re-evaluate low HP")
	move = b.play(0)
	check(move.excess==2 and move.attack==17 and b.enemy==0 and not move.ends,"lethal after boss")
	b = setup([C.RECRUIT,C.RALLY])
	b.hp=99
	b.play(0)
	check(b.hp==100,"healing cap")
	b.hp=40
	b.enemy=60
	check(b.play(0).hp==49,"rally")
	for id in [C.LEVY,C.OATH]:
		b=setup([id])
		b.hp=Battle.CARDS[id][5]
		check(not b.preview(0).valid and b.play(0).is_empty() and b.hand==[id],"HP requirement")
	b=setup([C.LEVY])
	b.deck.clear()
	b.discard=[C.CHARGE]
	b.played=3
	b.remaining=1
	move=b.play(0)
	check(not move.ends and b.remaining==1 and b.hp==95 and b.hand==[C.CHARGE] and b.discard==[C.LEVY] and b.cost(C.CHARGE)==2,"levy and fatigue")
	b=setup([C.CUT])
	b.enemy=80
	move=b.play(0)
	check(move.mana==1 and b.pivot==1 and move.swings==1,"supply cut")
	b=setup([C.RAID])
	b.hp=30
	check(b.play(0).hp==35,"raid after bonus")
	for life in [100,80]:
		b=setup([C.BARRAGE])
		b.enemy=life
		b.deck.append_array([C.SMASH,C.CHARGE])
		move=b.play(0)
		b.counter(move)
		check(b.hand.size()==7 and b.extra_draw==0,"barrage")
	b=setup([C.LORD])
	b.remaining=2
	check(b.play(0).pivot==1,"lord")
	b=setup([C.LORD])
	b.remaining=1
	check(b.play(0).pivot==0,"no lord overpay")
	b=setup([C.LOCK,C.CHARGE])
	b.remaining=4
	b.pivot=1
	b.play(0)
	check(b.pivot==1,"lock delayed")
	move=b.play(0)
	b.counter(move)
	check(b.pivot==2 and not b.locked,"lock")
	b=setup([C.REVERSAL])
	b.hp=10
	b.enemy=80
	move=b.play(0)
	check(move.attack==41 and move.swings==2 and move.hp==20 and move.mana==3,"reversal")
	b=setup([C.METEOR])
	b.enemy=45
	move=b.play(0)
	check(b.enemy==50 and b.boss_active and move.hit==29 and b.resolve_entrance()==10 and b.resolve_entrance()==0,"boss")
	b.hand=[C.METEOR]
	b.remaining=5
	check(b.play(0).swings==0 and b.enemy==22,"no repeat")
	b=setup([C.OATH,C.RECRUIT])
	b.play(0)
	b.play(0)
	check(b.oath==9,"heal preserves oath")
	b=setup([C.VOLLEY])
	b.hp=90
	b.enemy=65
	check(b.play(0).hits==[6,6],"fixed volley count")
	for tier in 4:
		b=setup([C.METEOR])
		b.remaining=[5,4,2,0][tier]
		b.turn=2
		move=b.play(0)
		check(move.hit==[16,21,26,33][tier] and move.ends,"counter tier %d"%tier)
		b.counter(move)
		check(b.enemy==(78 if tier==2 else 72) and b.pivot==[1,0,0,-1][tier] and b.remaining==(5 if tier==3 else 3),"tier effects")
	b=setup([C.CHARGE])
	b.pivot=3
	b.enemy=45
	move=b.play(0)
	check(move.attack==9 and move.mana==1,"max pivot")
	b.counter(move)
	check(b.hp==88 and b.pivot==2,"advantage heal and pressure")
	b=setup([C.OATH])
	b.hp=7
	move=b.play(0)
	b.counter(move)
	check(b.hp==0 and b.turn==1,"defeat")
	print("Card checks failed: ",failed)
	quit(int(failed!=0))
