extends Control

@onready var video: VideoStreamPlayer = $Video
@onready var volume: HSlider = %Volume
@onready var fullscreen: CheckButton = %Fullscreen


func _ready() -> void:
	var sound = get_node("/root/SoundDesk")
	sound.set_music_level(video.volume)
	sound.begin(true)
	if sound.enabled:
		var review := Button.new()
		review.text = "사운드 검수  F3"
		review.pressed.connect(sound.menu.toggle)
		$Options/Rows.add_child(review)
		$Options/Rows/VolumeLabel.text = "로비 음량"
		volume.accessibility_name = "로비 음량"
	for b in [$Start,$Settings,fullscreen]:
		sound.wire(b)
	volume.value = video.volume
	volume.value_changed.connect(sound.set_music_level)
	volume.value_changed.connect(func(value: float):
		video.volume = value
	)
	fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
	fullscreen.toggled.connect(_set_fullscreen)
	$Settings.toggled.connect($Options.set_visible)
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
	BattleMusic.level = volume.value
	var tree := get_tree()
	tree.scene_changed.connect(func():
		var battle = tree.current_scene
		var action: Callable = battle.preview_boss if debug_preview else battle.guide.open
		battle.deal_finished.connect(action, CONNECT_ONE_SHOT)
	, CONNECT_ONE_SHOT)
	tree.change_scene_to_file("res://game/main/main.tscn")
