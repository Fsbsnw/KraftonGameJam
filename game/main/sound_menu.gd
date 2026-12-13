extends Control

var desk
var list := ItemList.new()
var heading := Label.new()
var context := Label.new()
var status := Label.new()
var current := Label.new()
var rows := VBoxContainer.new()
var page_label := Label.new()
var event_id := 1
var page := 0
var ids := []
var paused_before := false

func button(parent,caption,action,width:=90):
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(width,38)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func setup(audio):
	desk = audio
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font = preload("res://assets/fonts/DungGeunMo.ttf")
	theme.default_font_size = 16
	var shade := ColorRect.new()
	shade.color = Color(0.035,0.05,0.09,0.97)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var panel := VBoxContainer.new()
	panel.position = Vector2(52,36)
	panel.size = Vector2(1048,578)
	panel.add_theme_constant_override("separation",14)
	add_child(panel)
	var top := HBoxContainer.new()
	panel.add_child(top)
	var title := Label.new()
	title.text = "사운드 검수   /   68개"
	title.add_theme_font_size_override("font_size",26)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	button(top,"목록 저장",export_list,120)
	button(top,"닫기  F3",toggle,120)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",24)
	panel.add_child(body)
	list.custom_minimum_size = Vector2(315,474)
	list.add_theme_constant_override("v_separation",9)
	list.item_selected.connect(func(i): select_event(ids[i]))
	body.add_child(list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",12)
	body.add_child(right)
	heading.add_theme_font_size_override("font_size",24)
	heading.modulate = Color("ffda81")
	right.add_child(heading)
	context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(context)
	current.clip_text = true
	current.modulate = Color("87efd0")
	right.add_child(current)
	rows.add_theme_constant_override("separation",10)
	right.add_child(rows)
	var nav := HBoxContainer.new()
	right.add_child(nav)
	button(nav,"이전 후보",cycle.bind(-1),105)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.custom_minimum_size.x = 70
	nav.add_child(page_label)
	button(nav,"새 후보",cycle.bind(1),95)
	button(nav,"정지",stop)
	button(nav,"이 소리 끄기",apply_path.bind(""),130)
	button(nav,"추천 복원",reset,110)
	var tip := Label.new()
	tip.text = "기본은 첫 세트의 1번입니다. 적용하면 다음 재생부터 바뀝니다.\n목록 저장 시 현재 68개 설정의 JSON 파일 경로가 복사됩니다."
	tip.modulate = Color("b4bdd2")
	right.add_child(tip)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.modulate = Color("ffda81")
	panel.add_child(status)
	desk.preview.finished.connect(func(): status.text = "미리듣기 완료")

func toggle():
	if visible:
		desk.stop_preview()
		hide()
		get_tree().paused = paused_before
		for p in desk.channels + desk.beds.values():
			p.stream_paused = false
		return
	paused_before = get_tree().paused
	get_tree().paused = true
	for p in desk.channels + desk.beds.values():
		p.stream_paused = true
	list.clear()
	ids.clear()
	for id in desk.recent:
		list.add_item("최근   " + desk.catalog[id-1].name)
		ids.append(id)
	for row in desk.catalog:
		list.add_item("%02d  %s  %s"%[row.id,row.priority,row.name])
		ids.append(int(row.id))
	show()
	list.select(0)
	list.ensure_current_is_visible()
	select_event(ids[0])

func stop():
	desk.stop_preview()
	status.text = ""

func select_event(id):
	stop()
	event_id = id
	list.select(ids.find(id))
	var row = desk.catalog[id-1]
	page = maxi(0,row.paths.find(desk.path_for(id))) / 4
	heading.text = row.group+"   /   "+row.name
	context.text = row.cue
	refresh()

func cycle(direction):
	stop()
	page = wrapi(page+direction,0,desk.catalog[event_id-1].paths.size()/4)
	refresh()

func reset():
	page = 0
	apply_path(desk.catalog[event_id-1].paths[0])

func apply_path(path):
	stop()
	status.text = "저장했습니다. 닫으면 게임으로 돌아갑니다."
	desk.choose(event_id,path)
	refresh()

func short_name(path: String):
	return path.get_file().get_basename().split("__")[0].trim_prefix("SFX_TABLETOPGAME_").replace("_"," ")

func refresh():
	var paths = desk.catalog[event_id-1].paths
	var selected = desk.path_for(event_id)
	current.text = "현재   "+(short_name(selected) if selected else "꺼짐")
	page_label.text = "%d / %d"%[page+1,paths.size()/4]
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	for i in 4:
		var path = paths[page*4+i]
		var line := HBoxContainer.new()
		rows.add_child(line)
		button(line,"%d  듣기"%(i+1),desk.audition.bind(event_id,path))
		var label := Label.new()
		label.text = "  "+short_name(path)
		label.clip_text = true
		label.tooltip_text = path
		label.mouse_filter = MOUSE_FILTER_PASS
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(label)
		var b = button(line,"적용 중" if path==selected else "적용",apply_path.bind(path))
		b.disabled = path==selected
		if b.disabled:
			label.modulate = Color("87efd0")

func export_list():
	var path := "user://sound_choices.json"
	if not save_list(path):
		status.text = "저장 실패"
		return
	var full := ProjectSettings.globalize_path(path)
	DisplayServer.clipboard_set(full)
	status.text = "저장 완료   "+full

func save_list(destination: String) -> bool:
	var result := []
	for row in desk.catalog:
		var path = desk.path_for(int(row.id))
		result.append({"id":row.id,"event":row.name,"cue":row.cue,"enabled":path!="","path":desk.ROOT+path if path else "","default":path==row.paths[0]})
	var file := FileAccess.open(destination,FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(result,"  "))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok
