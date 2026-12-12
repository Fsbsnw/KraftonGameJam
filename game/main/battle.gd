extends RefCounted

enum Card { RAID, CAMP, FRONT, SUPPLY, LAST, METEOR }
const CARDS = [
	["척후병 기습", 1, 6, 0, "공격"],
	["진지 구축", 2, 8, 1, "공격 · 침식"],
	["경계선 돌파", 2, 9, 0, "공격 · 연계"],
	["긴급 보급", 0, 0, 0, "보급"],
	["결사 항전", 3, 14, 1, "공격 · 역전"],
	["천벌의 메테오", 5, 28, 0, "필살기"]
]
const PATTERNS = [
	["전열 압박", 7, 0, 0],
	["제국의 포격", 11, -1, 0],
	["강철 진군", 16, -1, 0],
	["제국 암흑 메테오", 24, -2, 2]
]
var hp = 100
var enemy = 100
var boss_active := false
var entrance_damage_percent := 10.0
var _pending_damage := 0
var pivot = 0
var orb = -3
var penalty = 0
var played = 0
var turn = 1
var hand = []
var deck = [Card.RAID, Card.RAID, Card.RAID, Card.CAMP, Card.FRONT, Card.SUPPLY, Card.LAST, Card.METEOR]
var discard = []

func _init():
	deck.shuffle()
	draw_hand()

func draw_one():
	if deck.is_empty():
		deck.append_array(discard)
		discard.clear()
		deck.shuffle()
	if deck:
		hand.append(deck.pop_back())

func draw_hand():
	discard.append_array(hand)
	hand.clear()
	for i in 5:
		draw_one()

func territory():
	return float(hp) / maxf(1, hp + enemy)

func cost(id):
	return CARDS[id][1] + int(played >= 3)

func breaks(before, after):
	var count = 0
	for mark in [75,50,25]:
		if before > mark and after <= mark:
			count += 1
	return count

# Preview and play share one calculation. Check the boundary after all breaks.
func preview(index = -1):
	var ball = orb
	var support = pivot
	var attack = 0
	var id = -1
	if index >= 0:
		id = hand[index]
		var card = CARDS[id]
		ball += cost(id) - int(id == Card.SUPPLY)
		attack = card[2]
		support += card[3]
		if id == Card.FRONT:
			attack += 4 * maxi(0,pivot)
		if id == Card.LAST and pivot < 0:
			attack += 8
			support += 1
		if attack:
			attack += 3 * int(pivot == 3) + 2 * int(territory() <= 0.4)
	var life = maxi(0, enemy - attack)
	var broken = breaks(enemy,life)
	var summons = not boss_active and enemy > 25 and life <= 25
	var healing = 50 - life if summons else 0
	life += healing
	support = clampi(support + broken,-3,3)
	var entrance_damage := roundi(hp * entrance_damage_percent / 100.0) if summons else 0
	support = clampi(support - breaks(hp, hp - entrance_damage), -3, 3)
	var excess = maxi(0,ball - support)
	var mana = maxi(1,(1 if support >= 2 else 2) + excess - penalty - broken)
	var pattern = PATTERNS[mini(3,floori((mana-1)/2.0))]
	var hit = pattern[1] + 3 * int(support <= -2)
	if boss_active or summons:
		hit = roundi(hit * 1.5)
	return {
		"healing":healing,
		"entrance_damage":entrance_damage,
		"orb":clampi(ball,-6,6), "pivot":support, "enemy":life,
		"attack":attack, "excess":excess,
		"breaks":broken, "mana":mana, "pattern":pattern, "hit":hit,
		"ends":life>0 and (index<0 or excess>0 or (hand.size()==1 and id!=Card.SUPPLY))
	}

func play(index):
	var move = preview(index)
	if index >= 0:
		var id = hand.pop_at(index)
		if id == Card.SUPPLY:
			draw_one()
		discard.append(id)
		played += 1
	orb = move.orb
	pivot = move.pivot
	enemy = move.enemy
	_pending_damage = move.entrance_damage
	boss_active = boss_active or move.healing > 0
	penalty += move.breaks
	return move

func resolve_entrance() -> int:
	var damage := _pending_damage
	_pending_damage = 0
	hp = maxi(0, hp - damage)
	return damage

func counter_result(move):
	var remaining = maxi(0,hp-move.hit)
	var broken = breaks(hp,remaining)
	return {"hp":remaining, "breaks":broken, "pivot":clampi(pivot + move.pattern[2] - broken,-3,3)}

func counter(move):
	var pattern = move.pattern
	var result = counter_result(move)
	var broken = result.breaks
	hp = result.hp
	pivot = result.pivot
	penalty = 0
	if hp:
		turn += 1
		played = 0
		orb = -3 - pattern[3] + broken
		draw_hand()
	return broken
