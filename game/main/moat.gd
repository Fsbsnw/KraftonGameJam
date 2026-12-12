extends RefCounted

const WATER = preload("res://assets/art/moat/water.png")
const CROC = preload("res://assets/art/moat/croc.png")
const BLINK = preload("res://assets/art/moat/blink.png")
const LOG = preload("res://assets/art/moat/log.png")
const PADS = preload("res://assets/art/moat/pads.png")
const RUSHES = preload("res://assets/art/moat/rushes.png")
const FOAM = Color("aff6e7")
const SHADOW = Color("103b59a6")


static func draw(canvas: Node2D, time: float) -> void:
	# Leave room below and beside the viewport for impact shake.
	for x in [-512, 0, 512, 1024]:
		canvas.draw_texture_rect(WATER, Rect2(x, 576, 512, 96), false)
	for i in 58:
		var x := fposmod(i * 173.0 + time * (6 + i % 4), 1232.0) - 40
		var y := 589 + i * 31 % 68
		var glint := sin(i * 7.0 + time * 2.5)
		var color := Color(0.66, 0.99, 0.94, 0.32 + glint * 0.26)
		canvas.draw_rect(Rect2(roundf(x), y, 8 + roundf(glint * 5), 2), color)
	var bob := roundf(2 * sin(time * 2.5))
	canvas.draw_texture_rect(PADS, Rect2(171, 582 + bob, 56, 32), false)
	canvas.draw_texture_rect(PADS, Rect2(761, 604 - bob, 70, 40), false)
	canvas.draw_texture_rect(PADS, Rect2(914, 607 + bob, 56, 32), false)
	_float(canvas, LOG, Vector2(401 - 33 * sin(time * 0.37), 605 - bob), 1.5, time)
	_float(canvas, LOG, Vector2(1037 + 29 * sin(time * 0.42), 614 + bob), 2.0, time)
	var head := BLINK if fposmod(time, 4.8) > 4.58 else CROC
	var swim := Vector2(106 + 24 * sin(time * 0.53) + 3 * sin(time * 2.7), 610 - bob)
	_float(canvas, head, swim, 2.0, time, true)
	for i in 3:
		var t := fposmod(time * 0.7 + i / 3.0, 1.0)
		var pos := (swim + Vector2(65 + i * 5 + t * 5, 12 - 19 * t)).round()
		canvas.draw_circle(pos, 1 + roundf(t * 2), Color(0.8, 1, 0.95, 1 - t), false, 1.0)
	canvas.draw_texture_rect(RUSHES, Rect2(-15, 596, 70, 60), false)
	canvas.draw_texture_rect(RUSHES, Rect2(1104, 593, -70, 60), false)


static func _float(canvas: Node2D, sprite: Texture2D, center: Vector2, scale: float, time: float, swimming := false) -> void:
	var size := sprite.get_size() * scale
	var origin := (center - size / 2).round()
	var waterline := (center + Vector2(0, size.y * 0.32)).round()
	canvas.draw_rect(Rect2(waterline - Vector2(size.x * 0.37, 1), Vector2(size.x * 0.74, 7)), SHADOW)
	if swimming:
		# A travelling bend fades at the shoulders. Keep the eyes and snout still.
		for x in range(0, 28, 2):
			var dy := roundf((28 - x) * 0.11 * sin(time * 5.4 + x * 0.11))
			var dst := origin + Vector2(x, dy) * scale
			canvas.draw_texture_rect_region(sprite, Rect2(dst, Vector2(2, 24) * scale), Rect2(x, 0, 2, 24))
		var body := Rect2(28, 0, 38, 24)
		canvas.draw_texture_rect_region(sprite, Rect2(origin + body.position * scale, body.size * scale), body)
	else:
		canvas.draw_texture_rect(sprite, Rect2(origin, size), false)
	for side in [-1, 1]:
		var offset := roundf(size.x * 0.34 + 4 * sin(time * 3.0 + side))
		var point := waterline + Vector2(side * offset, 1)
		canvas.draw_rect(Rect2(point.x - 10, point.y, 20, 2), FOAM)
		canvas.draw_rect(Rect2(point.x + side * 14 - 5, point.y - 2, 10, 2), FOAM)
		canvas.draw_rect(Rect2(point.x - side * 10 - 7, point.y + 6, 14, 2), Color("60d4d1"))
