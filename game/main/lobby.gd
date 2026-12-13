extends Control

@onready var video: VideoStreamPlayer = $Video
@onready var volume: HSlider = %Volume
@onready var fullscreen: CheckButton = %Fullscreen
@onready var sound = get_node("/root/SoundDesk")
var volume_changed := false
var sample_id := 0

func stop_sample():
	if not sample_id:
		return
	sample_id = 0
	$SampleTimer.stop()
	sound.pending.erase($Sample)
	$Sample.stop()
	$Sample.stream = null
	%ListenMusic.text = "듣기"
	%ListenEffects.text = "듣기"
	sound.set_level(sound.LOBBY_BUS,sound.levels[sound.LOBBY_BUS])

func listen(id: int):
	var same := sample_id == id
	stop_sample()
	if same:
		return
	sample_id = id
	# Isolate the selected sound without changing the saved lobby level.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(sound.LOBBY_BUS),true)
	var button: Button = %ListenMusic if id == 65 else %ListenEffects
	button.text = "정지"
	$SampleTimer.start(10.0 if id == 65 else 4.0)
	if sound.enabled:
		sound.request($Sample,sound.path_for(id),id,0.0,false,true)
	else:
		$Sample.bus = sound.MUSIC_BUS
		$Sample.stream = BattleMusic.get_node("Battle").stream
		$Sample.play()

func refresh_samples():
	%ListenMusic.disabled = sound.enabled and sound.path_for(65).is_empty()
	%ListenEffects.disabled = not sound.enabled or sound.path_for(13).is_empty()
	%ListenMusic.tooltip_text = "F3에서 전투 음악을 먼저 선택하세요." if %ListenMusic.disabled else "전투 음악 미리듣기"
	%ListenEffects.tooltip_text = "검수용 효과음이 없습니다." if %ListenEffects.disabled else "검 휘두르기 미리듣기"

func options_toggled(open: bool):
	$Options.visible = open
	if open:
		refresh_samples()
	else:
		stop_sample()
		save_volume()

func configure_slider(slider: HSlider, label: Label, key: String, title: String):
	slider.value = sound.levels[key]
	label.text = "%s   %d%%" % [title,roundi(slider.value*100)]
	slider.value_changed.connect(func(value: float):
		label.text = "%s   %d%%" % [title,roundi(value*100)]
		if sample_id and key != sound.bus_for(sample_id):
			stop_sample()
		sound.set_level(key,value)
		volume_changed = true
		$SaveTimer.start()
	)
	slider.drag_ended.connect(func(_changed): save_volume())

func save_volume():
	if volume_changed:
		volume_changed = not sound.save_levels()

func _exit_tree():
	stop_sample()
	save_volume()


func _ready() -> void:
	$SaveTimer.timeout.connect(save_volume)
	$SampleTimer.timeout.connect(stop_sample)
	$Sample.finished.connect(func():
		if sample_id == 13:
			$Sample.play()
		else:
			stop_sample()
	)
	%ListenMusic.pressed.connect(listen.bind(65))
	%ListenEffects.pressed.connect(listen.bind(13))
	configure_slider(volume,$Options/Rows/VolumeLabel,sound.LOBBY_BUS,"로비 음량")
	configure_slider(%BattleVolume,$Options/Rows/MusicRow/MusicLabel,sound.MUSIC_BUS,"전투 음악")
	configure_slider(%EffectsVolume,$Options/Rows/EffectsRow/EffectsLabel,sound.FX_BUS,"효과·환경음")
	video.bus = sound.LOBBY_BUS
	volume.accessibility_name = "로비 음량"
	BattleMusic.stop_music()
	sound.begin(true)
	if sound.enabled:
		sound.menu.visibility_changed.connect(func():
			stop_sample()
			refresh_samples()
		)
		var review := Button.new()
		review.text = "사운드 검수  F3"
		review.pressed.connect(sound.menu.toggle)
		$Options/Rows.add_child(review)
	for b in [$Start,$Settings,fullscreen]:
		sound.wire(b)
	fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
	fullscreen.toggled.connect(_set_fullscreen)
	$Settings.toggled.connect(options_toggled)
	$Start.pressed.connect(_start_game)


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.is_pressed() and not event.echo and event.keycode == KEY_F1:
		_start_game(true)
		return
	if event.is_action_pressed("ui_cancel") and $Options.visible:
		$Settings.button_pressed = false
		$Settings.grab_focus()


func _set_fullscreen(enabled: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED


func _start_game(debug_preview := false) -> void:
	stop_sample()
	save_volume()
	var tree := get_tree()
	tree.scene_changed.connect(func():
		var battle = tree.current_scene
		var action: Callable = battle.preview_boss if debug_preview else battle.guide.open
		battle.deal_finished.connect(action, CONNECT_ONE_SHOT)
	, CONNECT_ONE_SHOT)
	tree.change_scene_to_file("res://game/main/main.tscn")
