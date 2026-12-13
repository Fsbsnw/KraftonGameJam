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
const MARKS = [75,50,25]
const BASE_MANA := 2
const STARTER = [Card.SCOUT,Card.SCOUT,Card.SCOUT,Card.FORTIFY,Card.BREAKTHROUGH,
	Card.SUPPLY,Card.LAST_STAND,Card.METEOR,Card.LEVER]

class Piles:
	var hand := []
	var deck := STARTER.duplicate()
	var discard := []

	func _init():
		deck.shuffle()

	func draw_one():
		if deck.is_empty():
			deck.append_array(discard)
			discard.clear()
			deck.shuffle()
		if deck:
			hand.append(deck.pop_back())

	func draw_hand():
		for i in 5:
			draw_one()

	func clear_hand():
		discard.append_array(hand)
		hand.clear()

var kingdom := Piles.new()
var empire := Piles.new()
var active: Piles = kingdom
var hand: Array:
	get: return active.hand
var deck: Array:
	get: return active.deck
const MAX_HP := [200,100]
var hp: int = MAX_HP[0]
var enemy: int = MAX_HP[1]
var boss_active := false
var boss_trigger_hp := 25
var boss_restore_hp := 50
var boss_attack_multiplier := 1.5
var entrance_damage_percent := 10.0
var _pending_damage := 0
var pivot := 0
var orb := -BASE_MANA
var played := 0
var turn := 1
var passed := 0
var turn_over := false
var enemy_turn: bool:
	get: return active == empire
var direction: int:
	get: return -1 if enemy_turn else 1
var remaining: int:
	get: return maxi(0,(pivot-orb)*direction)

static func grade(id: int) -> int:
	return CARDS[id][5]

func _init():
	kingdom.draw_hand()

func territory() -> float:
	var player := float(hp) / MAX_HP[0]
	var opponent := float(enemy) / MAX_HP[1]
	return player / maxf(0.001,player+opponent)

func troop_count(team: int) -> int:
	return ceili(12.0 * (hp if team == 0 else enemy) / MAX_HP[team])

func cost(id: int) -> int:
	return _price(id,played)

static func _price(id: int, used: int) -> int:
	return CARDS[id][1] + int(used >= 3)

func can_play(index: int) -> bool:
	return not turn_over and not _pending_damage and hp > 0 and enemy > 0 and index >= -1 and index < hand.size()

static func breaks(before: int, after: int) -> int:
	var count := 0
	for mark in MARKS:
		if before > mark and after <= mark:
			count += 1
	return count

static func starting_mana(side: int, center: int, bonus: int) -> int:
	return maxi(0, BASE_MANA + bonus + side*center)

# Resolve both factions in the acting side's coordinates. Only the display has a track limit.
func preview(index := -1) -> Dictionary:
	if not can_play(index):
		return {"valid":false}
	var id: int = hand[index] if index >= 0 else -1
	var price := cost(id) if id >= 0 else 0
	return _project(id,price,pivot,orb,hp if enemy_turn else enemy,hand.size()==1)

# Shared by real moves and hypothetical sequences. The actor's HP stays fixed
# during an empire turn, and a supply draw is only revealed after play().
func _project(id: int, price: int, balance: int, ball: int, opposing: int, last: bool) -> Dictionary:
	var side := direction
	var center := balance * side
	var support := center
	var target := ball*side + price
	var attack: int = CARDS[id][2] if id >= 0 else 0
	match id:
		Card.FORTIFY:
			support += int(center <= 0)
		Card.BREAKTHROUGH:
			attack += 8 * int(target > center)
		Card.SUPPLY:
			target -= 1
		Card.LAST_STAND:
			if center < 0:
				attack += 6
				support += 1
		Card.LEVER:
			if center > 0:
				support -= 1
				attack = 9
			else:
				support += 1
	var own := enemy if enemy_turn else hp
	if attack > 0:
		attack += int(center == 3) + 2 * int(5*own <= 2*(own+opposing))
		if enemy_turn and boss_active:
			attack = roundi(attack*boss_attack_multiplier)
	var life := maxi(0,opposing-attack)
	var swings := breaks(opposing,life)
	support = clampi(support+swings,-3,3)
	var summons := not enemy_turn and not boss_active and attack > 0 and life <= boss_trigger_hp
	if summons:
		life = maxi(life,boss_restore_hp)
	var entrance := roundi(own * entrance_damage_percent / 100.0) if summons else 0
	var after_hp := maxi(0,own-entrance)
	var final_center := maxi(-3,support-breaks(own,after_hp))
	var excess := maxi(0,target-final_center)
	var left := maxi(0,final_center-target)
	var draws := id == Card.SUPPLY and (not deck.is_empty() or not active.discard.is_empty())
	var ends := life > 0 and after_hp > 0 and (id < 0 or excess > 0 or (last and not draws))
	var bonus := (left+excess) if ends else 0
	return {
		"valid":true, "id":id, "price":price, "attack":attack, "swings":swings,
		"hp":life if enemy_turn else after_hp, "enemy":after_hp if enemy_turn else life,
		"summons":summons, "entrance_damage":entrance, "before_entrance":support*side,
		"remaining":left, "excess":excess, "ends":ends, "bonus":bonus,
		"orb":target*side, "pivot":final_center*side,
		"next_mana":starting_mana(-side,final_center*side,bonus)
	}

func play(index: int) -> Dictionary:
	var move := preview(index)
	if not move.valid:
		return {}
	if index >= 0:
		var id: int = hand.pop_at(index)
		if id == Card.SUPPLY:
			active.draw_one()
		active.discard.append(id)
		played += 1
	enemy = move.enemy
	hp = move.hp + move.entrance_damage
	orb = move.orb
	pivot = move.before_entrance
	_pending_damage = move.entrance_damage
	boss_active = boss_active or move.summons
	turn_over = move.ends
	if turn_over:
		active.clear_hand()
	return move

func resolve_entrance() -> int:
	var damage := _pending_damage
	_pending_damage = 0
	pivot = maxi(-3,pivot-breaks(hp,hp-damage))
	hp = maxi(0,hp-damage)
	return damage

func next_turn():
	if not turn_over or _pending_damage or not hp or not enemy:
		return
	passed = absi(pivot-orb)
	if enemy_turn:
		turn += 1
		active = kingdom
	else:
		active = empire
	played = 0
	turn_over = false
	orb = pivot - direction * starting_mana(direction,pivot,passed)
	active.draw_hand()

class TurnPlan:
	var score := -INF
	var first := -1
	var win_at := 0

# Compare ending here with every distinct continuation in the visible hand.
# A bit per slot keeps the original indices intact. At most 326 prefixes for five cards.
func _search(plan: TurnPlan, mask: int, used: int, balance: int, ball: int, life: int, first: int, drew: bool):
	if life == 0:
		# Prefer the shortest guaranteed win, even if it overdraws mana.
		if not plan.win_at or used < plan.win_at:
			plan.win_at = used
			plan.first = first
		return
	if plan.win_at and used+1 >= plan.win_at:
		return
	var reply := starting_mana(1,balance,absi(balance-ball))
	# One extra mana can buy a scout or enable a stronger combo. Protect
	# the last boss HP more carefully once a single meteor could end the game.
	var risk := 6.0 if boss_active and enemy <= CARDS[Card.METEOR][2] else 4.5
	var score := hp-life + 2.0*(pivot-balance) - risk*reply
	if drew:
		score += 1.5
	if not plan.win_at and score > plan.score:
		plan.score = score
		plan.first = first
	if not mask:
		return
	var seen := 0
	for i in hand.size():
		var bit := 1 << i
		if not (mask & bit):
			continue
		var id: int = hand[i]
		if seen & (1 << id):
			continue
		seen |= 1 << id
		var rest := mask ^ bit
		var m := _project(id,_price(id,used),balance,ball,life,rest==0)
		var draw: bool = id == Card.SUPPLY and not m.ends
		_search(plan,0 if m.ends else rest,used+1,m.pivot,m.orb,m.hp,i if first<0 else first,drew or draw)

func choose_card() -> int:
	if not can_play(-1):
		return -1
	if enemy_turn:
		var plan := TurnPlan.new()
		_search(plan,(1 << hand.size())-1,played,pivot,orb,hp,-1,false)
		return plan.first
	# Keep the kingdom simulation policy fixed for before/after comparisons.
	var best := -1
	var best_score := -2.0*remaining
	for i in hand.size():
		var m := preview(i)
		if m.hp == 0 or m.enemy == 0:
			if (enemy_turn and m.hp > 0) or (not enemy_turn and m.enemy > 0):
				continue
			return i
		var score: float = m.attack + 2.0*direction*(m.pivot-pivot) - 3.5*m.bonus
		if not m.ends:
			score += 4.0 + m.remaining
		if m.id == Card.SUPPLY:
			score += 4.0
		if score > best_score:
			best_score = score
			best = i
	return best
