extends RefCounted

enum Card { CHARGE, RECRUIT, SMASH, LEVY, FINISH, CUT, RAID, BARRAGE, RALLY, LORD, SUPPRESS, VOLLEY, OATH, METEOR, LOCK, REVERSAL }
# Name, cost, damage per strike, icon, effect lines, HP payment.
const CARDS = [
	["돌격",1,6,0,["피해 6"],0],
	["충원",1,0,1,["체력 5 회복"],0],
	["강타",2,11,2,["피해 11"],0],
	["강제 징발",0,0,3,["체력 5 소모","카드 1장 뽑기","마력 +1"],5],
	["마무리 사격",1,5,4,["피해 5","0점 종료 시","대신 피해 9"],0],
	["보급 끊기",2,10,5,["피해 10","적 다음 마력 −1"],0],
	["약탈",2,8,6,["피해 8","준 피해의 50%","체력 회복"],0],
	["연쇄 포격",2,10,15,["피해 10","다음 턴 추가로","2장 뽑기"],0],
	["결집",1,0,7,["체력 5 회복","열세 시 대신 9"],0],
	["영주 포섭",2,12,8,["피해 12","0점 종료 시","과반선 +1"],0],
	["억제 폭격",4,17,9,["피해 17","마력 초과 시","적 다음 마력 −1"],0],
	["연속 사격",2,6,10,["피해 6씩 2회","우세 시 3회"],0],
	["피의 맹세",0,0,11,["체력 6 소모","다음 공격 첫 타","피해 +9 · 1회용"],6],
	["메테오",5,28,12,["피해 28"],0],
	["과반선 고정",3,17,13,["피해 17 · 턴 끝","과반선 +1","이번 하락 차단"],0],
	["대역전",5,20,14,["피해 20 + 적이","앞선 HP(최대 19)","스윙 시 회복 10"],0]
]
const GRADES = ["기본","일반","희귀","전설"]
const PATTERNS = [["전열 압박",14],["제국의 포격",19],["강철 진군",24],["암흑 메테오",31]]
const MARKS = [75,50,25]
var hp := 100
var enemy := 100
var boss_active := false
var entrance_damage_percent := 10.0
var _pending_damage := 0
var pivot := 0
var remaining := 3
var orb: int:
	get: return clampi(pivot - remaining,-6,6)
var penalty := 0
var played := 0
var turn := 1
var swung := 0
var oath := 0
var extra_draw := 0
var pending_pivot := 0
var locked := false
var hand := []
var deck := [Card.CHARGE,Card.CHARGE,Card.CHARGE,Card.CHARGE,Card.CHARGE,
	Card.RECRUIT,Card.RECRUIT,Card.RECRUIT,Card.SMASH,Card.LEVY,Card.METEOR]
var discard := []

static func grade(id: int) -> int:
	return int(id >= 4) + int(id >= 9) + int(id >= 13)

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
	for i in 5 + extra_draw:
		draw_one()
	extra_draw = 0

func territory() -> float:
	return float(hp) / maxf(1, hp + enemy)

func cost(id: int) -> int:
	return CARDS[id][1] + int(played >= 3)

func can_play(index: int) -> bool:
	return hp > 0 and enemy > 0 and (index == -1 or (index >= 0 and index < hand.size() and hp > CARDS[hand[index]][5]))

# Simulate from the pre-card state. No draws, random numbers or mutations in a preview.
func preview(index := -1) -> Dictionary:
	var id: int = hand[index] if index >= 0 else -1
	var paid := remaining - (cost(id) if id >= 0 else 0)
	var left := paid + int(id == Card.LEVY)
	var excess := maxi(0,-left)
	var share := territory()
	var low := share <= 0.4
	var high := share >= 0.6
	var base: int = CARDS[id][2] if id >= 0 else 0
	if id == Card.FINISH and paid == 0:
		base = 9
	if id == Card.REVERSAL:
		base += clampi(enemy-hp,0,19)
	var strikes := (3 if high else 2) if id == Card.VOLLEY else 1
	var hits := []
	var attack := 0
	if base > 0:
		var damage := base + 2*int(low) + 3*int(pivot == 3)
		for i in strikes:
			hits.append(damage + (oath if i == 0 else 0))
			attack += hits.back()
	var life := maxi(0,enemy-attack)
	var swings := 0
	var marks := swung
	for i in MARKS.size():
		if not (marks & (1 << i)) and enemy > MARKS[i] and life <= MARKS[i]:
			marks |= 1 << i
			swings += 1
	var recovery := 0
	match id:
		Card.RECRUIT: recovery = 5
		Card.RALLY: recovery = 9 if low else 5
		Card.RAID: recovery = floori(mini(attack,enemy)*0.5)
		Card.REVERSAL: recovery = 10 if swings else 0
	var after_hp := mini(100,hp + recovery - (int(CARDS[id][5]) if id >= 0 else 0))
	var summons := not boss_active and enemy > 25 and life <= 25
	if summons:
		life = 50
	var entrance := roundi(after_hp * entrance_damage_percent / 100.0) if summons else 0
	var draws := id == Card.LEVY and (not deck.is_empty() or not discard.is_empty())
	var ends := life > 0 and (index < 0 or left <= 0 or (hand.size() == 1 and not draws))
	var bonus := pending_pivot + int(id == Card.LOCK or (id == Card.LORD and paid == 0))
	var support := clampi(pivot + swings + (bonus if ends else 0),-3,3)
	var reduction := penalty + int(id == Card.CUT or (id == Card.SUPPRESS and excess > 0))
	var mana := maxi(1,(1 if support >= 2 else 2) + excess - reduction)
	var tier := mini(3,floori((mana-1)/2.0))
	var hit: int = PATTERNS[tier][1] + 2*(turn-1) + 3*int(support <= -2)
	if boss_active or summons:
		hit = roundi(hit * 1.5)
	var drop: int = [int(support >= 2),1,1,2][tier]
	if locked or id == Card.LOCK:
		drop = 0
	return {
		"valid":can_play(index), "id":id, "hp":after_hp, "enemy":life, "summons":summons,
		"entrance_damage":entrance, "remaining":left, "excess":excess, "ends":ends,
		"orb":clampi(support-left,-6,6), "pivot":support, "swings":swings, "marks":marks,
		"bonus":bonus, "reduction":reduction, "attack":attack, "hits":hits,
		"mana":mana, "pattern":PATTERNS[tier], "tier":tier, "hit":hit,
		"counter_pivot":maxi(-3,support-drop), "counter_heal":mini(6,100-life) if tier==2 else 0,
		"survival":maxi(0,after_hp-entrance-(hit if ends and after_hp>entrance else 0))
	}

func play(index: int) -> Dictionary:
	if not can_play(index):
		return {}
	var move := preview(index)
	if index >= 0:
		var id: int = hand.pop_at(index)
		if id == Card.LEVY:
			draw_one()
		if id != Card.OATH:
			discard.append(id)
		if id == Card.BARRAGE:
			extra_draw += 2
		if id == Card.OATH:
			oath += 9
		elif move.attack:
			oath = 0
		locked = locked or id == Card.LOCK
		played += 1
	hp = move.hp
	enemy = move.enemy
	remaining = move.remaining
	pivot = move.pivot
	swung = move.marks
	pending_pivot = move.bonus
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
	hp = maxi(0,hp-damage)
	return damage

func counter(move: Dictionary):
	if not move.ends or hp <= 0 or enemy <= 0:
		return
	hp = maxi(0,hp-move.hit)
	enemy += move.counter_heal
	pivot = move.counter_pivot
	penalty = 0
	pending_pivot = 0
	locked = false
	if hp > 0:
		turn += 1
		played = 0
		if territory() >= 0.6:
			hp = mini(100,hp+2)
		remaining = 5 if move.tier == 3 else 3
		draw_hand()
