extends RefCounted

enum Card { RAID, GUARD, CAMP, ADVANCE, FRONT, SUPPLY, LAST, METEOR }
const CARDS = [
	["척후병 기습", 1, 6, 0, 0, "공격"],
	["전열 정비", 1, 0, 7, 0, "방어"],
	["진지 구축", 2, 8, 0, 1, "공격 · 침식"],
	["영토 진격", 2, 0, 5, 2, "방어 · 침식"],
	["경계선 돌파", 2, 9, 0, 0, "공격 · 연계"],
	["긴급 보급", 0, 0, 0, 0, "보급"],
	["결사 항전", 3, 14, 0, 1, "공격 · 역전"],
	["천벌의 메테오", 5, 28, 0, 0, "필살기"]
]
const PATTERNS = [
	["전열 압박", 7, 0, 0, 0],
	["제국의 포격", 11, 0, -1, 0],
	["강철 진군", 16, 8, -1, 0],
	["제국 암흑 메테오", 24, 0, -2, 2]
]
var hp = 100
var enemy = 100
var guard = 0
var armor = 0
var pivot = 0
var orb = -3
var penalty = 0
var played = 0
var turn = 1
var hand = []
var deck = [0,0,0,1,1,1,2,3,4,5,6,7]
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
	var block = 0
	var id = -1
	if index >= 0:
		id = hand[index]
		var card = CARDS[id]
		ball += cost(id) - int(id == Card.SUPPLY)
		attack = card[2]
		block = card[3]
		support += card[4]
		if id == Card.FRONT:
			attack += 4 * maxi(0,pivot)
		if id == Card.LAST and pivot < 0:
			attack += 8
			support += 1
		if attack:
			attack += 3 * int(pivot == 3) + 2 * int(territory() <= 0.4)
	var life = maxi(0,enemy - maxi(0,attack - armor))
	var broken = breaks(enemy,life)
	support = clampi(support + broken,-3,3)
	var excess = maxi(0,ball - support)
	var mana = maxi(1,(1 if support >= 2 else 2) + excess - penalty - broken)
	var pattern = PATTERNS[mini(3,floori((mana-1)/2.0))]
	var hit = pattern[1] + 3 * int(support <= -2)
	return {
		"orb":clampi(ball,-6,6), "pivot":support, "enemy":life,
		"attack":attack, "guard":guard+block, "armor":maxi(0,armor-attack),
		"breaks":broken, "mana":mana, "pattern":pattern, "hit":hit,
		"loss":maxi(0,hit-guard-block), "excess":excess,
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
	guard = move.guard
	armor = move.armor
	penalty += move.breaks
	return move

func counter(move):
	var pattern = move.pattern
	var remaining = maxi(0,hp-move.loss)
	var broken = breaks(hp,remaining)
	hp = remaining
	pivot = clampi(pivot + pattern[3] - broken,-3,3)
	armor = pattern[2]
	guard = 0
	penalty = 0
	if hp:
		turn += 1
		played = 0
		orb = -3 - pattern[4] + broken
		if territory() >= 0.6:
			guard = 3
		draw_hand()
	return broken
