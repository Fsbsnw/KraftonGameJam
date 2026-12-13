extends Control

@onready var video: VideoStreamPlayer = $Video
@onready var volume: HSlider = %Volume
@onready var fullscreen: CheckButton = %Fullscreen


func _ready() -> void:
	volume.value = video.volume
	volume.value_changed.connect(func(value: float):
		video.volume = value
	)
	fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
	fullscreen.toggled.connect(_set_fullscreen)
	$Settings.toggled.connect($Options.set_visible)
	$Start.pressed.connect(_start_game)


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.is_pressed() and not event.echo and event.keycode == KEY_F1:
		var tree := get_tree()
		tree.scene_changed.connect(func(): tree.current_scene.preview_boss(), CONNECT_ONE_SHOT)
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
	if not debug_preview:
		tree.scene_changed.connect(func(): tree.current_scene.guide.open_first_time(), CONNECT_ONE_SHOT)
	tree.change_scene_to_file("res://game/main/main.tscn")
