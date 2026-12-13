extends SceneTree

# Run with a display and the Dummy output driver. Never overwrite the user's mix.
var failed := false

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	failed = failed or not ok

func click_at(control: Control, x: float):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = control.global_position + control.size * Vector2(x,0.5)
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e)
		await process_frame

func peak() -> float:
	await create_timer(0.24).timeout
	var db := -200.0
	for i in 24:
		await process_frame
		db = maxf(db, AudioServer.get_bus_peak_volume_left_db(0,0))
	return db

func run():
	var desk = root.get_node("SoundDesk")
	desk.mix_path = "user://audio_test_%d.cfg" % OS.get_process_id()
	change_scene_to_file("res://game/main/lobby.tscn")
	await scene_changed
	var lobby = current_scene
	await click_at(lobby.get_node("Settings"),0.5)
	await create_timer(0.6).timeout
	check(lobby.get_node("Options").visible,"open settings")
	var music = lobby.get_node("%BattleVolume")
	var fx = lobby.get_node("%EffectsVolume")
	var video = lobby.get_node("%Volume")
	await click_at(video,0.34)
	check(absf(video.value-0.34)<0.05,"pointer changes lobby gain")
	video.value=0.0
	check(await peak() < -100.0,"mute video and lobby track")
	video.value=0.7
	for pair in [["ListenMusic",music,"BattleMusic"],["ListenEffects",fx,"Effects"]]:
		var button = lobby.get_node("%"+pair[0])
		if button.disabled:
			print("Unavailable: ",pair[0])
			continue
		await click_at(button,0.5)
		await create_timer(0.65).timeout
		var sample = lobby.get_node("Sample")
		check(sample.bus==pair[2] and sample.playing,"sample follows "+pair[2])
		await click_at(pair[1],0.99)
		check(await peak()>-95.0,"audible "+pair[2])
		await click_at(pair[1],0.001)
		check(await peak() < -100.0,"mute "+pair[2])
		await click_at(button,0.5)
		check(not sample.playing and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Lobby")),"restore lobby")
	music.value=0.23
	fx.value=0.49
	await create_timer(0.55).timeout
	desk.set_level("BattleMusic",1.0)
	desk.set_level("Effects",1.0)
	desk.setup_mix()
	check(is_equal_approx(desk.levels.BattleMusic,0.23) and is_equal_approx(desk.levels.Effects,0.49),"reload saved mix")
	await click_at(lobby.get_node("%ListenMusic"),0.5)
	await click_at(lobby.get_node("Settings"),0.5)
	await create_timer(0.5).timeout
	check(not lobby.get_node("Sample").playing,"closing cancels playback and pending load")
	if desk.enabled:
		desk.shutdown()
	if FileAccess.file_exists(desk.mix_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(desk.mix_path))
	await create_timer(0.25).timeout
	quit(int(failed))
