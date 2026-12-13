extends SceneTree

# Run with an actual display, --disable-vsync and --audio-driver Dummy.
# Optional user arguments: --fallback or a comparison scene path.
const SAMPLES := 1200

func _initialize():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	var path := "res://game/main/main.tscn"
	if args.size() > 0 and args[0].ends_with(".tscn"):
		path = args[0]
	seed(7101)
	var main = load(path).instantiate()
	var field = main.get_node("Field")
	var knight = field.get_node("BossView/Knight")
	field.formation_seed = 711
	if "--fallback" in args:
		knight.native_enabled = false
	root.add_child(main)
	print(RenderingServer.get_video_adapter_name(), " ", root.size, " ", path)
	for stage in ["normal", "redraw", "boss", "slash"]:
		if stage == "boss":
			main.game.enemy = 50
			main.game.boss_active = true
			field.summon_boss(0.60)
			field.intro.age = 4.40
		if stage == "slash":
			field.summon_boss(0.60)
		for warmup in 120:
			if stage == "slash":
				field.intro.age = 2.94
			await process_frame
		var samples := PackedInt64Array()
		var calls := 0
		var last := Time.get_ticks_usec()
		var start := last
		for i in SAMPLES:
			if stage == "redraw":
				field.queue_redraw()
			if stage == "slash":
				# Sweep the full cut repeatedly to compare the same poses on each renderer.
				field.intro.age = 2.64 + (i % 36) / 60.0
			await process_frame
			var now := Time.get_ticks_usec()
			samples.append(now - last)
			calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			last = now
		samples.sort()
		print("%s mean %.3f ms, p95 %.3f ms, p99 %.3f ms, calls %.1f" % [
			stage, (last-start)/float(SAMPLES)/1000.0, samples[int(0.95*SAMPLES)]/1000.0,
			samples[int(0.99*SAMPLES)]/1000.0, calls/float(SAMPLES)])
	if "native_enabled" in knight:
		print("native ", knight.native_enabled, " sprite ", knight.sprite != null)
	# Let the dummy audio driver release active streams outside the measured frames.
	var desk = root.get_node_or_null("SoundDesk")
	if desk and desk.enabled:
		desk.shutdown()
	var music = root.get_node_or_null("BattleMusic")
	if music:
		music.stop_music()
		await create_timer(0.15).timeout
	quit()
