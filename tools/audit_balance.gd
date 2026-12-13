extends SceneTree
# Compare tuning on identical shuffled decks. This is not a human win-rate estimate.
const Battle = preload("res://game/main/battle.gd")

func _initialize():
	for setup in [[50,1.5],[50,1.0],[30,1.5],[30,1.0],[25,1.0]]:
		simulate(setup[0],setup[1])
	quit()

func simulate(restore_hp: int, multiplier: float):
	var wins := 0
	var timed_out := 0
	var boss_games := 0
	var multi := 0
	var enemy_turns := 0
	var overflow := 0
	var passes := 0
	var stops := 0
	var timings: Array[int] = []
	var actions := 0
	for seed_value in range(20000,21000):
		seed(seed_value)
		var b = Battle.new()
		b.boss_restore_hp = restore_hp
		b.boss_attack_multiplier = multiplier
		while b.hp and b.enemy and b.turn<=30:
			var start := Time.get_ticks_usec()
			var i: int = b.choose_card()
			if b.enemy_turn:
				timings.append(Time.get_ticks_usec()-start)
				stops += int(i==-1)
			var prediction = b.preview(i)
			var m = b.play(i)
			if m.summons:
				b.resolve_entrance()
			assert(prediction == m and m.hp == b.hp and m.enemy == b.enemy)
			assert(m.remaining == b.remaining and m.pivot == b.pivot)
			assert(b.hand.size()+b.deck.size()+b.active.discard.size()==9)
			actions += 1
			overflow += int(absi(b.orb)>6)
			if b.enemy_turn and (b.turn_over or not b.hp):
				enemy_turns += 1
				multi += int(b.played>=2)
				passes += int(b.played==0)
			if b.turn_over:
				b.next_turn()
				assert(b.remaining == m.next_mana and b.hand.size()==5)
		wins += int(b.enemy==0)
		boss_games += int(b.boss_active)
		timed_out += int(b.hp>0 and b.enemy>0)
	print("hp=%d mult=%.2f wins=%d boss=%d timeout=%d turns=%d multi=%d pass=%d beyond6=%d actions=%d" %
		[restore_hp,multiplier,wins,boss_games,timed_out,enemy_turns,multi,passes,overflow,actions])
	timings.sort()
	print("empire stops=%d decisions=%d p95=%dus max=%dus" %
		[stops,timings.size(),timings[floori(timings.size()*0.95)],timings.back()])
