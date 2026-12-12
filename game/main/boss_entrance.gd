extends RefCounted

const DUST = preload("res://assets/art/kingdom/Dust_01.png")
const RIDE := 0.55
const STOP := 1.62
const WINDUP := 1.88
const SLASH := 2.70
const HIT := SLASH + 0.42
const HOLD := 0.10
const RETURN := HIT + 0.60
const END := RETURN + 0.57

var age := 0.0
var front: float


func _init(front_line: float):
	front = front_line


func framing() -> float:
	return smoothstep(0.0, 0.56, age) * (1.0 - smoothstep(RETURN, END, age))


func clear_path() -> float:
	return smoothstep(0.12, 0.79, age) * (1.0 - smoothstep(RETURN, END, age))


func ride_progress() -> float:
	var t := clampf((age - RIDE) / (STOP - RIDE), 0.0, 1.0)
	return t * (1.6 - 0.6 * t)


func boss_position() -> Vector2:
	var x := lerpf(1350.0, front + 106.0, ride_progress())
	var lunge := smoothstep(SLASH - 0.18, SLASH, age) - smoothstep(HIT + HOLD, RETURN, age)
	return Vector2(x - 28.0 * lunge, 286.0).round()


func rear() -> float:
	return smoothstep(STOP - 0.06, WINDUP + 0.20, age) - smoothstep(WINDUP + 0.24, SLASH - 0.05, age)


func motion_speed() -> float:
	# Slow only battlefield animation. The cut and impact cues use real time.
	if age >= HIT:
		return smoothstep(HIT + HOLD, HIT + 0.22, age)
	return lerpf(1.0, 0.12, smoothstep(STOP, WINDUP + 0.18, age))


func swing() -> float:
	if age < SLASH:
		return 0.30 * smoothstep(WINDUP, SLASH - 0.14, age) + 0.30 * smoothstep(SLASH - 0.14, SLASH, age)
	return 0.60 + 0.13 * smoothstep(SLASH, HIT, age) + 0.27 * smoothstep(HIT + HOLD, RETURN, age)


func frame_field(field: Node2D) -> void:
	# Only the battlefield is transformed. Screen controls and camera shake stay independent.
	var weight := framing()
	var zoom := 1.0 + weight * (0.56 + 0.40 * smoothstep(1.15, HIT, age))
	if age >= HIT:
		zoom += 0.11 * (1.0 - smoothstep(HIT, HIT + 0.26, age))
	var look := lerpf(888.0, front + 39.0, smoothstep(RIDE, STOP + 0.18, age))
	var focus := Vector2(576, 324).lerp(Vector2(look, 215), weight)
	var offset := Vector2(576, 324) - focus * zoom
	field.scale = Vector2.ONE * zoom
	field.position = offset.clamp(Vector2(1152, 648) * (1.0 - zoom), Vector2.ZERO).round()


func draw_dust(canvas: Node2D) -> void:
	for i in 10:
		var at := RIDE + 0.14 + i * 0.105
		var t := (age - at) / 0.5
		if t < 0.0 or t >= 1.0:
			continue
		var u := clampf((at - RIDE) / (STOP - RIDE), 0.0, 1.0)
		var x := lerpf(1350.0, front + 106.0, u * (1.6 - 0.6 * u))
		var center := Vector2(x + 38 + 42 * t, 280 - 15 * t)
		var size := Vector2.ONE * (56 + t * 46)
		canvas.draw_texture_rect_region(DUST, Rect2(center - size / 2, size),
			Rect2(floori(t * 8) * 64, 0, 64, 64), Color(1, 0.88, 0.63, 0.85))


func draw_impact(canvas: Node2D) -> void:
	var center := Vector2(front - 30.0, 237)
	if age >= SLASH - 0.06 and age < HIT:
		var cut := smoothstep(SLASH - 0.06, SLASH + 0.06, age)
		var fade := 1.0 - 0.75 * smoothstep(SLASH, HIT, age)
		canvas.draw_line(center + Vector2(79, -13), center + Vector2(79, -13).lerp(Vector2(-124, 22), cut),
			Color(1, 0.93, 0.71, fade), 2)
	var t := (age - HIT) / 0.39
	if t < 0.0 or t >= 1.0:
		return
	for i in 15:
		var dir := Vector2.LEFT.rotated(sin(i * 3.8) * 1.28)
		var tip := center + dir * (8 + (34 + i % 5 * 12) * sqrt(t))
		canvas.draw_line(tip - dir * (1 - t) * 23, tip, Color(1, 0.85, 0.44, 1 - t), 3)
	var alpha := 1.0 - smoothstep(0.1, 0.55, t)
	canvas.draw_line(center + Vector2(-109, 19), center + Vector2(74, -12),
		Color(1, 0.6, 0.15, alpha * 0.6), 9)
	canvas.draw_line(center + Vector2(-124, 22), center + Vector2(79, -13),
		Color(1, 1, 0.86, alpha), 3)


func draw_bars(canvas: Node2D) -> void:
	canvas.draw_set_transform_matrix(canvas.transform.affine_inverse())
	var height := roundf(84 * smoothstep(0.0, 0.34, age) * (1.0 - smoothstep(RETURN, END, age)))
	canvas.draw_rect(Rect2(-32, -32, 1216, height + 32), Color.BLACK)
	canvas.draw_rect(Rect2(-32, 648 - height, 1216, height + 32), Color.BLACK)
	canvas.draw_set_transform(Vector2.ZERO)
