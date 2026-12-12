extends RefCounted

# These are display values only. Battle rules and the numeric HUD use real HP.
const FRONT_TIME := 0.14
const TRAIL_HOLD := 0.17
const TRAIL_TIME := 0.36
const FX_TIME := 0.58
const REPEAT_WINDOW := 0.20

var hp: int = -1
var front: float = 0.0
var trail: float = 0.0
var age: float = FX_TIME
var amount: int = 0
var recovering: bool = false
var _start_front: float = 0.0
var _start_trail: float = 0.0

func sync(next_hp: int, delta: float) -> bool:
	next_hp = clampi(next_hp, 0, 100)
	if hp < 0:
		hp = next_hp
		front = float(hp)
		trail = front
		return true
	if next_hp != hp:
		var healing := next_hp > hp
		var change := absi(hp - next_hp)
		amount = amount + change if age < REPEAT_WINDOW and healing == recovering else change
		recovering = healing
		_start_front = maxf(front, float(hp)) if healing else front
		_start_trail = maxf(trail, float(hp))
		hp = next_hp
		age = 0.0
		return true
	if age < FX_TIME:
		age = minf(age + delta, FX_TIME)
		var target := float(hp)
		front = lerpf(_start_front, target, _ease_out(age / FRONT_TIME))
		trail = front if recovering else maxf(front, lerpf(_start_trail, target, _ease_out((age - TRAIL_HOLD) / TRAIL_TIME)))
		return true
	return false

func _ease_out(progress: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)