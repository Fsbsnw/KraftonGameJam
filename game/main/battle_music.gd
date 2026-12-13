extends Node

# Retain the outgoing track across a battle restart.
var level := 1.0
var target := Vector2.ZERO
var power := Vector2.ZERO
var fade: Tween

func _ready():
	$Battle.bus = &"BattleMusic"
	$Boss.bus = &"BattleMusic"

func stop_music():
	if fade:
		fade.kill()
	target = Vector2.ZERO
	mix_power(Vector2.ZERO)
	$Battle.stop()
	$Boss.stop()

func _exit_tree():
	stop_music()

func switch_to(boss: bool, seconds: float):
	if DisplayServer.get_name() == "headless":
		return
	var next := Vector2.DOWN if boss else Vector2.RIGHT
	if target == next:
		return
	if fade:
		fade.kill()
	var incoming: AudioStreamPlayer = $Boss if boss else $Battle
	if not incoming.playing:
		incoming.volume_linear = 0.0
		incoming.play()
	var duration := minf(0.4,seconds) if target == Vector2.ZERO else seconds
	target = next
	fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_method(mix_power,power,target,duration)
	fade.tween_callback($Battle.stop if boss else $Boss.stop)

func mix_power(value: Vector2):
	# Interpolate power so the midpoint doesn't dip. A reversal starts at the current mix.
	power = value
	$Battle.volume_linear = level * sqrt(maxf(0,value.x))
	$Boss.volume_linear = level * sqrt(maxf(0,value.y))
