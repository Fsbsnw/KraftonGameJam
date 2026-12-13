extends RefCounted

# PixelFX sheet metadata: texture, cell size, origin, columns, frame count.
const HIT_SPARK = [preload("res://assets/art/pixelfx/hit-spark.png"), Vector2(136,80), Vector2(44,64), 4, 16]
const CRIT_HIT = [preload("res://assets/art/pixelfx/crit-hit.png"), Vector2(216,136), Vector2(84,106), 5, 28]
const HEAVY_LANDING = [preload("res://assets/art/pixelfx/heavy-landing.png"), Vector2(176,80), Vector2(88,60), 5, 49]
const RESTORE = [preload("res://assets/art/pixelfx/restore.png"), Vector2(80,104), Vector2(40,92), 9, 58]
const SWORD_SLASH = [preload("res://assets/art/pixelfx/sword-slash.png"), Vector2(136,104), Vector2(44,92), 5, 24]
const DIRT_EXPLOSION = [preload("res://assets/art/pixelfx/dirt-explosion.png"), Vector2(260,240), Vector2(130,206), 7, 44]
const DARK_EXPLOSION = [preload("res://assets/art/pixelfx/dark-explosion.png"), Vector2(280,248), Vector2(140,206), 7, 47]
const COLLECT_BURST = [preload("res://assets/art/pixelfx/collect-burst.png"), Vector2(112,108), Vector2(56,94), 5, 17]
const FIREWORK_BURST = [preload("res://assets/art/pixelfx/firework-burst.png"), Vector2(240,248), Vector2(120,100), 7, 44]
const MANA_BURST = [preload("res://assets/art/pixelfx/mana-burst.png"), Vector2(208,150), Vector2(104,124), 7, 55]

# Sample by the combat clock so hit-stop and per-rank delays freeze the sprites too.
static func draw(canvas: CanvasItem, sheet: Array, anchor: Vector2, t: float, zoom: float, flip := false, tint := Color.WHITE):
	if t < 0.0 or t >= 1.0 or zoom <= 0.0:
		return
	var cell: Vector2 = sheet[1]
	var pivot: Vector2 = sheet[2]
	var frame := floori(t * sheet[4])
	var source := Vector2(frame % sheet[3], floorf(float(frame) / sheet[3])) * cell
	if flip:
		pivot.x = cell.x - pivot.x
	var extent := cell * zoom
	if flip:
		extent.x = -extent.x
	canvas.draw_texture_rect_region(sheet[0], Rect2((anchor - pivot * zoom).round(), extent), Rect2(source, cell), tint)
