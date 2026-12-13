extends RefCounted

const DUST = preload("res://assets/art/kingdom/Dust_01.png")
const Art = preload("res://game/main/impact_art.gd")
const FX = preload("res://game/main/pixel_fx.gd")
var blast_scale := 1.0
const RIDE := 0.55
const STOP := 1.62
const WINDUP := 1.88
const SLASH := 2.70
const LAND := SLASH - 0.05
const CUT_START := SLASH - 0.06
var hold := 0.10
var slow_motion := 0.12
var zoom_strength := 1.0
var letterbox := 84

var cut_start: float
var hit_time: float
var return_time: float
var end_time: float

var age := 0.0
var front: float
var sand_scale := 1.65
var sand_speed := 1.8
var shake_amplitude := 13.0
var shake_duration := 0.21
var shake_frequency := 14.0


func _init(front_line: float, cut_duration: float, delay := 0.0):
	var duration := maxf(0.1, cut_duration)
	# A very short cut must still close after the blade reaches full extension.
	cut_start = maxf(CUT_START + delay, SLASH + 0.01 - duration)
	hit_time = cut_start + duration
	return_time = hit_time + 0.60
	end_time = return_time + 0.57
	front = front_line

func configure(speed: float, pause: float, recovery: float, transition: float, zoom: float, bars: int):
	slow_motion = speed
	hold = pause
	return_time = hit_time + maxf(pause+0.12,recovery)
	end_time = return_time + transition
	zoom_strength = zoom
	letterbox = bars

func framing() -> float:
	return smoothstep(0.0, 0.56, age) * (1.0 - smoothstep(return_time, end_time, age))


func clear_path() -> float:
	return smoothstep(0.12, 0.79, age) * (1.0 - smoothstep(return_time, end_time, age))


func ride_progress() -> float:
	var t := clampf((age - RIDE) / (STOP - RIDE), 0.0, 1.0)
	return t * (1.6 - 0.6 * t)


func boss_position() -> Vector2:
	var x := lerpf(1350.0, front + 106.0, ride_progress())
	var lunge := smoothstep(SLASH - 0.18, SLASH, age) - smoothstep(hit_time + hold, return_time, age)
	return Vector2(x - 28.0 * lunge, 286.0).round()


func rear() -> float:
	return smoothstep(STOP - 0.06, WINDUP + 0.20, age) - smoothstep(WINDUP + 0.24, LAND, age)


func motion_speed() -> float:
	# Slow only battlefield animation. The cut and impact cues use real time.
	if age >= hit_time:
		return smoothstep(hit_time + hold, hit_time + hold + 0.12, age)
	return lerpf(1.0, slow_motion, smoothstep(STOP, WINDUP + 0.18, age))


func swing() -> float:
	if age < SLASH:
		return 0.30 * smoothstep(WINDUP, SLASH - 0.14, age) + 0.30 * smoothstep(SLASH - 0.14, SLASH, age)
	return 0.60 + 0.13 * smoothstep(SLASH, hit_time, age) + 0.27 * smoothstep(hit_time + hold, return_time, age)


func frame_field(field: Node2D) -> void:
	# Only the battlefield is transformed. Screen controls and camera shake stay independent.
	var weight := framing()
	var zoom := 1.0 + zoom_strength * weight * (0.56 + 0.40 * smoothstep(1.15, hit_time, age))
	if age >= hit_time:
		zoom += 0.11 * (1.0 - smoothstep(hit_time, hit_time + 0.26, age))
	var look := lerpf(888.0, front + 39.0, smoothstep(RIDE, STOP + 0.18, age))
	var focus := Vector2(576, 324).lerp(Vector2(look, 215), weight)
	var offset := Vector2(576, 324) - focus * zoom
	field.scale = Vector2.ONE * zoom
	field.position = offset.clamp(Vector2(1152, 648) * (1.0 - zoom), Vector2.ZERO).round()
	# Shake the zoomed field only, keeping the cut and letterbox edges fixed.
	var since := age - LAND
	if since >= 0.0 and since < shake_duration:
		var phase := TAU*shake_frequency*since
		var kick := Vector2(0.28*sin(phase), cos(phase))
		field.position += (kick * shake_amplitude * pow(1.0-since/shake_duration,2)).round()


func draw_landing(canvas: Node2D) -> void:
	var t := (age - LAND) * sand_speed / 0.43
	if t < 0:
		return
	# Anchor the puff to the hoof contact, independent of the rider's lunge.
	var lunge := smoothstep(SLASH - 0.18, SLASH, LAND)
	var ground := Vector2(roundf(front + 106 - 28*lunge) - 30, 286)
	FX.draw(canvas, FX.HEAVY_LANDING,
		ground, (age - LAND) / 0.48, minf(2.35, sand_scale))
	if t >= 1 or sand_scale <= 0:
		Art.burst(canvas,ground,(age-LAND)/0.36,blast_scale)
		return
	for side in [-1,1]:
		for i in 3:
			var u := (t - i*0.045)/(1.0-i*0.045)
			if u < 0:
				continue
			var center := ground + Vector2(side*(6+(22+i*21)*sqrt(u)), -3-(18-i*4)*u)*sand_scale
			var size := Vector2(82,54)*(0.76+u*0.7-i*0.09)*sand_scale
			canvas.draw_texture_rect_region(DUST,Rect2((center-size*0.5).round(),size),
				Rect2(floori(u*8)*64,0,64,64),Color(1,0.78,0.46,0.94))
	for i in 18:
		var u := t*(1.0+0.13*(i%5))
		if u >= 1:
			continue
		var dx := (1 if i%2 else -1)*(18+(i*23)%62)
		var pos := ground+Vector2(dx*u,-(54+(i*37)%95)*u*(1-u))*sand_scale
		canvas.draw_rect(Rect2(pos.round(),Vector2(3,2)*sand_scale),Color("ffdf91") if i%3 else Color("a26139"))
	Art.burst(canvas,ground,(age-LAND)/0.36,blast_scale)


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

func update_cut(field: Node2D, overlay: ColorRect) -> void:
	overlay.visible = age >= cut_start and age < hit_time
	if not overlay.visible:
		return
	# Cancel battlefield zoom while keeping the seam on the sword trail.
	overlay.scale = Vector2.ONE / field.scale
	overlay.position = -field.position * overlay.scale
	var center := field.transform * Vector2(front - 30.0, 237)
	overlay.material.set_shader_parameter("origin", center)
	overlay.material.set_shader_parameter("progress", inverse_lerp(cut_start, hit_time, age))


func draw_impact(canvas: Node2D) -> void:
	var center := Vector2(front - 30.0, 237)
	var t := (age - hit_time) / 0.39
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
	var height := roundf(letterbox * smoothstep(0.0, 0.34, age) * (1.0 - smoothstep(return_time, end_time, age)))
	canvas.draw_rect(Rect2(-32, -32, 1216, height + 32), Color.BLACK)
	canvas.draw_rect(Rect2(-32, 648 - height, 1216, height + 32), Color.BLACK)
	canvas.draw_set_transform(Vector2.ZERO)
