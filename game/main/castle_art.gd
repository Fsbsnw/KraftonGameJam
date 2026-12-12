extends RefCounted

# The 25 HP combat break has no separate artwork.
const CASTLES = [
	[
		preload("res://assets/art/kingdom/Blue-Castle.png"),
		preload("res://assets/art/castle/Blue-1.png"),
		preload("res://assets/art/castle/Blue-2.png"),
		preload("res://assets/art/castle/Blue-3.png"),
	],
	[
		preload("res://assets/art/kingdom/Red-Castle.png"),
		preload("res://assets/art/castle/Red-1.png"),
		preload("res://assets/art/castle/Red-2.png"),
		preload("res://assets/art/castle/Red-3.png"),
	],
]

const BURST = [
	preload("res://assets/art/castle/burst-0.png"),
	preload("res://assets/art/castle/burst-1.png"),
	preload("res://assets/art/castle/burst-2.png"),
	preload("res://assets/art/castle/burst-3.png"),
	preload("res://assets/art/castle/burst-4.png"),
	preload("res://assets/art/castle/burst-5.png"),
	preload("res://assets/art/castle/burst-6.png"),
	preload("res://assets/art/castle/burst-7.png"),
	preload("res://assets/art/castle/burst-8.png"),
]
const EMBERS = [
	preload("res://assets/art/castle/ember-0.png"),
	preload("res://assets/art/castle/ember-1.png"),
	preload("res://assets/art/castle/ember-2.png"),
	preload("res://assets/art/castle/ember-3.png"),
	preload("res://assets/art/castle/ember-4.png"),
	preload("res://assets/art/castle/ember-5.png"),
	preload("res://assets/art/castle/ember-6.png"),
	preload("res://assets/art/castle/ember-7.png"),
	preload("res://assets/art/castle/ember-8.png"),
	preload("res://assets/art/castle/ember-9.png"),
	preload("res://assets/art/castle/ember-10.png"),
	preload("res://assets/art/castle/ember-11.png"),
]

# Positions are in the original 320 × 256 canvas, before battlefield scaling.
const SMOKE = [
	preload("res://assets/art/castle/smoke-0.png"),
	preload("res://assets/art/castle/smoke-1.png"),
	preload("res://assets/art/castle/smoke-2.png"),
	preload("res://assets/art/castle/smoke-3.png"),
	preload("res://assets/art/castle/smoke-4.png"),
]
const HITS = [Vector2(65, 144), Vector2(257, 92), Vector2(160, 201)]
const FIRES = [
	[],
	[Vector2(58, 155), Vector2(84, 128)],
	[Vector2(55, 157), Vector2(88, 121), Vector2(258, 90), Vector2(198, 207)],
	[Vector2(54, 189), Vector2(94, 173), Vector2(136, 187),
		Vector2(169, 153), Vector2(208, 177), Vector2(259, 190)],
]
const BURST_SECONDS = 0.5


static func stage_for_hp(hp: int) -> int:
	return 3 if hp <= 0 else 2 if hp <= 50 else 1 if hp <= 75 else 0


static func draw_fire(canvas: Node2D, stage: int, age: float) -> void:
	var points: Array = FIRES[stage]
	var tick := floorf(age * 18.0) / 18.0
	# Smoke shares a wind direction, with staggered births and a slow fade.
	for i in points.size():
		for j in 3:
			var t := fposmod(tick / 1.6 + i * 0.37 + j / 3.0, 1.0)
			var cloud: Texture2D = SMOKE[(i * 3 + j) % SMOKE.size()]
			var drift := Vector2(51 * t * t + 6 * sin(t * TAU + i), -100 * t - 9)
			var size := (cloud.get_size() * (0.35 + t)).round()
			var pos: Vector2 = points[i] + drift - size * 0.5
			var alpha := 0.64 * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.3, 1.0, t))
			canvas.draw_texture_rect(cloud, Rect2(pos.round(), size), false, Color(1, 1, 1, alpha))
	for i in points.size():
		var flame: Texture2D = EMBERS[(int(age * 12) + i * 5) % EMBERS.size()]
		var scale := 1.0 + 0.17 * stage - 0.24 * (i % 2)
		var size := (flame.get_size() * scale).round()
		var pos: Vector2 = points[i] - size * 0.5
		canvas.draw_texture_rect(flame, Rect2(pos.round(), size), false)


static func draw_effects(canvas: Node2D, before: int, stage: int, age: float) -> void:
	draw_fire(canvas, stage, age)
	for i in range(before, stage):
		var t := age - (i - before) * 0.04
		if t >= 0.0 and t < BURST_SECONDS:
			var frame: Texture2D = BURST[int(t * BURST.size() / BURST_SECONDS)]
			canvas.draw_texture(frame, HITS[i] - frame.get_size() / 2)
