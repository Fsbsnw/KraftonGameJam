extends RefCounted

enum Card { SCOUT, FORTIFY, BREAKTHROUGH, SUPPLY, LAST_STAND, METEOR, LEVER }
# Name, cost, base damage, existing icon, effect lines, frame grade.
const CARDS = [
	["척후병 기습",1,3,4,["피해 3"],0],
	["진지 구축",2,5,2,["피해 5","중심점 0 이하","중심점 +1"],0],
	["경계선 돌파",3,9,0,["피해 9","비용 > 잔여 마력","추가 피해 8"],1],
	["긴급 보급",0,0,3,["마력 1 회복","카드 1장 뽑기"],0],
	["결사 항전",3,11,7,["피해 11","중심점 음수면","피해 +6 중심점 +1"],2],
	["천벌의 메테오",6,21,12,["피해 21"],3],
	["균형의 지렛대",1,0,13,["중심점 0 이하 +1","양수면 중심점 −1","및 피해 9"],2]
]
const GRADES = ["기본","일반","희귀","전설"]
const PATTERNS = [["전열 압박",13],["제국의 포격",18],["강철 진군",22],["제국 암흑 메테오",27]]
const MARKS = [75,50,25]
var hp := 100
var enemy := 100
var boss_active := false
var entrance_damage_percent := 10.0
var _pending_damage := 0
var pivot := 0
# Only the marker is clamped. Costs beyond the end of the track still count.
var orb := -3
var remaining: int:
	get: return maxi(0,pivot-orb)
var penalty := 0
var played := 0
var turn := 1
var hand := []
var deck := [Card.SCOUT,Card.SCOUT,Card.SCOUT,Card.FORTIFY,Card.BREAKTHROUGH,
	Card.SUPPLY,Card.LAST_STAND,Card.METEOR,Card.LEVER]
var discard := []

static func grade(id: int) -> int:
	return CARDS[id][5]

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

func territory() -> float:
	return float(hp) / maxf(1, hp + enemy)

func cost(id: int) -> int:
	return CARDS[id][1] + int(played >= 3)

func can_play(index: int) -> bool:
	return hp > 0 and enemy > 0 and index >= -1 and index < hand.size()

static func breaks(before: int, after: int) -> int:
	var count := 0
	for mark in MARKS:
		if before > mark and after <= mark:
			count += 1
	return count

# A preview must not draw, shuffle or change HP. The animation consumes the same result.
func preview(index := -1) -> Dictionary:
	if not can_play(index):
		return {"valid":false}
	var id: int = hand[index] if index >= 0 else -1
	var target := orb + (cost(id) if id >= 0 else 0)
	var support := pivot
	var attack: int = CARDS[id][2] if id >= 0 else 0
	match id:
		Card.FORTIFY:
			support += int(pivot <= 0)
		Card.BREAKTHROUGH:
			attack += 8 * int(target > pivot)
		Card.SUPPLY:
			target -= 1
		Card.LAST_STAND:
			if pivot < 0:
				attack += 6
				support += 1
		Card.LEVER:
			if pivot > 0:
				support -= 1
				attack = 9
			else:
				support += 1
	if attack > 0:
		attack += int(pivot == 3) + 2 * int(territory() <= 0.4)

	var life := maxi(0,enemy-attack)
	var swings := breaks(enemy,life)
	var reduction := penalty + swings
	support = clampi(support+swings,-3,3)
	var summons := not boss_active and life <= 25
	if summons:
		life = 50
	var entrance := roundi(hp * entrance_damage_percent / 100.0) if summons else 0
	var after_hp := maxi(0,hp-entrance)
	var final_pivot := maxi(-3,support-breaks(hp,after_hp))
	var excess := maxi(0,target-final_pivot)
	var draws := id == Card.SUPPLY and (not deck.is_empty() or not discard.is_empty())
	var ends := life > 0 and (index < 0 or excess > 0 or (hand.size() == 1 and not draws))
	var mana := maxi(1,(1 if final_pivot >= 2 else 2) + excess - reduction)
	var tier := mini(3,floori((mana-1)/2.0))
	var hit: int = PATTERNS[tier][1] + 3*int(final_pivot <= -2)
	if boss_active or summons:
		hit = roundi(hit * 1.5)
	var survival := maxi(0,after_hp-(hit if ends else 0))
	var lost := breaks(after_hp,survival)
	var drop: int = [0,1,1,2][tier]
	return {
		"valid":true, "id":id, "hp":after_hp, "enemy":life, "summons":summons,
		"entrance_damage":entrance, "remaining":maxi(0,final_pivot-target), "excess":excess, "ends":ends,
		"orb":target, "pivot":final_pivot, "before_entrance":support, "swings":swings,
		"reduction":reduction, "attack":attack, "hits":[attack] if attack else [],
		"mana":mana, "pattern":PATTERNS[tier], "tier":tier, "hit":hit,
		"counter_pivot":maxi(-3,final_pivot-drop-lost), "next_orb":-3+lost-2*int(tier==3),
		"survival":survival
	}

func play(index: int) -> Dictionary:
	if not can_play(index):
		return {}
	var move := preview(index)
	if index >= 0:
		var id: int = hand.pop_at(index)
		if id == Card.SUPPLY:
			draw_one()
		discard.append(id)
		played += 1
	enemy = move.enemy
	orb = move.orb
	pivot = move.before_entrance
	penalty = move.reduction
	_pending_damage = move.entrance_damage
	boss_active = boss_active or move.summons
	if move.ends:
		discard.append_array(hand)
		hand.clear()
	return move

func resolve_entrance() -> int:
	var damage := _pending_damage
	_pending_damage = 0
	pivot = maxi(-3,pivot-breaks(hp,hp-damage))
	hp = maxi(0,hp-damage)
	return damage

func counter(move: Dictionary):
	if not move.ends or hp <= 0 or enemy <= 0:
		return
	hp = move.survival
	pivot = move.counter_pivot
	penalty = 0
	if hp > 0:
		turn += 1
		played = 0
		orb = move.next_orb
		draw_hand()
