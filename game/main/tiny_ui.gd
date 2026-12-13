extends RefCounted

const PAPER = preload("res://assets/art/tiny_ui/RegularPaper.png")
const WOOD = preload("res://assets/art/tiny_ui/WoodTable.png")
const BUTTON = preload("res://assets/art/tiny_ui/BigBlueButton_Regular.png")
const PRESSED = preload("res://assets/art/tiny_ui/BigBlueButton_Pressed.png")
const RIBBONS = preload("res://assets/art/tiny_ui/SmallRibbons.png")
const BLUE = preload("res://assets/art/tiny_ui/TinyRoundBlueButton.png")
const RED = preload("res://assets/art/tiny_ui/TinyRoundRedButton.png")
const INK = Color("422f33")

# The pack separates its nine pieces with transparent gutters.
static func panel(canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2, edge: int, border: int, tint = Color.WHITE):
	var middle = source.get_center().floor() - Vector2(8,8)
	for row in 3:
		for col in 3:
			var src = Rect2(
				[source.position.x, middle.x, source.end.x-edge][col],
				[source.position.y, middle.y, source.end.y-edge][row],
				16 if col==1 else edge, 16 if row==1 else edge)
			var dest = Rect2(
				[rect.position.x, rect.position.x+border, rect.end.x-border][col],
				[rect.position.y, rect.position.y+border, rect.end.y-border][row],
				rect.size.x-2*border if col==1 else border,
				rect.size.y-2*border if row==1 else border)
			canvas.draw_texture_rect_region(texture,dest,src,tint)

static func paper(canvas,rect,tint=Color.WHITE):
	panel(canvas,PAPER,rect,Rect2(12,20,296,281),23,16,tint)

static func wood(canvas,rect):
	panel(canvas,WOOD,rect,Rect2(45,43,358,380),38,18)

static func ribbon(canvas,rect,row):
	# Each ribbon has three 64 px tiles separated by empty columns.
	var cap = minf(rect.size.y,rect.size.x*0.16)
	var right = rect.end.x-cap
	var y = rect.position.y
	var h = rect.size.y
	canvas.draw_texture_rect_region(RIBBONS,Rect2(rect.position.x,y,cap,h),Rect2(0,row*64,64,64))
	canvas.draw_texture_rect_region(RIBBONS,Rect2(rect.position.x+cap,y,rect.size.x-2*cap,h),Rect2(128,row*64,64,64))
	canvas.draw_texture_rect_region(RIBBONS,Rect2(right,y,cap,h),Rect2(256,row*64,64,64))

static func style_button(button: Button):
	button.accessibility_name = button.text
	button.text = ""
	button.flat = true
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.draw.connect(draw_button.bind(button))

static func set_caption(button: Button, caption: String):
	button.accessibility_name = caption
	button.queue_redraw()

static func draw_button(button: Button):
	var caption = button.accessibility_name
	var down = button.is_pressed()
	var tint = Color("999999") if button.disabled else Color(1.22,1.22,1.22) if button.is_hovered() else Color.WHITE
	var bounds = Rect2(Vector2.ZERO,button.size)
	if down:
		bounds.position.y += 4
		bounds.size.y -= 4
		panel(button,PRESSED,bounds,Rect2(14,28,292,279),24,15,tint)
	else:
		panel(button,BUTTON,bounds,Rect2(19,17,282,286),26,16,tint)
	var baseline = Vector2(0,button.size.y/2+4+int(down)*4)
	var font = button.get_theme_default_font()
	button.draw_string(font,baseline+Vector2(0,2),caption,HORIZONTAL_ALIGNMENT_CENTER,button.size.x,19,INK)
	button.draw_string(font,baseline,caption,HORIZONTAL_ALIGNMENT_CENTER,button.size.x,19,Color("fff6db"))
