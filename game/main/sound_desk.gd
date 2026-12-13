extends CanvasLayer

# Local audition only. No audio files are imported into the game.
const ROOT := "D:/AudioResources/Source/Audio/"
var settings_path := "user://sound_review.cfg"
const GAIN := {1:-25, 2:-16, 3:-21, 4:-13, 5:-11, 7:-19, 8:-21, 12:-24,
	19:-21, 20:-25, 21:-24, 22:-24, 23:-23, 24:-26, 30:-16, 33:-20,
	34:-25, 35:-24, 38:-24, 39:-21, 40:-24, 46:-19, 53:-19, 56:-22,
	57:-32, 58:-22, 60:-22, 61:-13, 62:-13, 64:-21, 65:-24, 66:-23, 67:-38, 68:-34}
var catalog: Array
var config := ConfigFile.new()
var enabled := false
var cache := {}
var queue: Array[String] = []
var worker := Thread.new()
var loading := ""
var channels: Array[AudioStreamPlayer] = []
var preview: AudioStreamPlayer
var beds := {}
var pending := {}
var last := {}
var recent: Array[int] = []
var menu
var scene_epoch := 0
var ended := false
var mix_path := "user://audio_levels.cfg"
const LOBBY_BUS := "Lobby"
const MUSIC_BUS := "BattleMusic"
const FX_BUS := "Effects"
var levels := {LOBBY_BUS:0.7, MUSIC_BUS:0.7, FX_BUS:1.0}

func bus_for(id: int) -> String:
	if id == 64:
		return LOBBY_BUS
	return MUSIC_BUS if id in [65,66] else FX_BUS

func set_level(key: String, value: float):
	levels[key] = clampf(value,0.0,1.0)
	var index := AudioServer.get_bus_index(key)
	AudioServer.set_bus_mute(index,levels[key] == 0)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.0001,levels[key])))

func save_levels() -> bool:
	var settings := ConfigFile.new()
	for key in levels:
		settings.set_value("volume",key,levels[key])
	if settings.save(mix_path) != OK:
		push_warning("음량을 저장하지 못했습니다.")
		return false
	return true

func setup_mix():
	var settings := ConfigFile.new()
	settings.load(mix_path)
	for key in levels:
		if AudioServer.get_bus_index(key) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,key)
		set_level(key,settings.get_value("volume",key,levels[key]))

func _ready():
	setup_mix()
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if not OS.is_debug_build() or DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(ROOT) or "--no-review-audio" in OS.get_cmdline_user_args():
		return
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://game/main/sound_catalog.json"))
	if catalog.size() != 68:
		return
	config.load(settings_path)
	enabled = true
	for i in 12:
		channels.append(player())
	preview = player()
	menu = preload("res://game/main/sound_menu.gd").new()
	add_child(menu)
	menu.setup(self)
	get_tree().auto_accept_quit = false

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and enabled:
		shutdown()
		# Give the audio mixer a buffer cycle to retire active WAV playbacks.
		await get_tree().create_timer(0.1,true,false,true).timeout
		get_tree().quit()

func shutdown():
	enabled = false
	scene_epoch += 1
	queue.clear()
	pending.clear()
	for p in channels + beds.values() + [preview]:
		p.stop()
		p.stream = null
	cache.clear()

func player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p

func _exit_tree():
	if worker.is_started():
		worker.wait_to_finish()

func _input(event):
	if not enabled or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3 or (menu.visible and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		menu.toggle()

func path_for(id: int) -> String:
	var options: Array = catalog[id-1].paths
	var path = config.get_value("paths",str(id),options[0])
	return path if path == "" or path in options else options[0]

func choose(id: int, path: String):
	var old := path_for(id)
	config.set_value("paths",str(id),path)
	if config.save(settings_path) != OK:
		menu.status.text = "변경을 저장할 수 없습니다."
	cache.erase(old)
	if beds.has(id):
		beds[id].stop()
		beds[id].stream = null
		request(beds[id],path,id,0.0,true)
	elif not path.is_empty():
		warm(path)

func warm(path: String, urgent := false):
	if path.is_empty() or cache.has(path) or path == loading:
		return
	if urgent:
		queue.erase(path)
		queue.push_front(path)
	elif not queue.has(path):
		queue.append(path)
	set_process(true)

func _process(_delta):
	# Decode one WAV at a time off the render thread, including long music files.
	if worker.is_started():
		if worker.is_alive():
			return
		var stream = worker.wait_to_finish()
		if stream and enabled:
			cache[loading] = stream
		for p in pending.keys():
			var job = pending[p]
			if job.path == loading:
				pending.erase(p)
				if stream and (not job.deadline or Time.get_ticks_msec() <= job.deadline):
					start(p,stream,job)
				elif not stream and p == preview:
					menu.status.text = "파일을 열지 못했습니다. 다른 후보를 선택하세요."
		# A skipped preview or an earlier scene may have cancelled a large request.
		if stream and stream.get_length() > 10.0:
			cache.erase(loading)
		loading = ""
	if queue.is_empty():
		set_process(false)
		return
	loading = queue.pop_front()
	var file := ROOT + loading
	worker.start(load_wav.bind(file),Thread.PRIORITY_LOW)

static func load_wav(file: String):
	if not FileAccess.file_exists(file):
		return null
	var bytes := FileAccess.get_file_as_bytes(file)
	# Godot rejects WAVE_FORMAT_EXTENSIBLE. These library files embed ordinary PCM.
	if bytes.size() >= 60 and bytes.decode_u32(12) == 0x20746d66 and bytes.decode_u16(20) == 0xfffe and bytes.decode_u32(44) == 1:
		bytes.encode_u16(20,1)
	return AudioStreamWAV.load_from_buffer(bytes)

func request(p, path: String, id: int, gain: float, loop := false, auditioning := false):
	pending.erase(p)
	if path.is_empty():
		return
	var job = {path=path,id=id,gain=gain,loop=loop,deadline=0 if loop or auditioning or p == preview else Time.get_ticks_msec()+220}
	if cache.has(path):
		start(p,cache[path],job)
	else:
		pending[p] = job
		warm(path,true)

func start(p,stream: AudioStreamWAV,job):
	if job.loop:
		stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	p.stream = stream
	p.bus = bus_for(job.id)
	p.volume_db = GAIN.get(job.id,-15) + job.gain
	p.play()
	if menu.visible and p != preview:
		p.stream_paused = true
	if p == preview:
		menu.status.text = "듣는 중    " + catalog[job.id-1].name
		if job.path != path_for(job.id):
			cache.erase(job.path)

func audition(id: int, path: String):
	stop_preview()
	menu.status.text = "불러오는 중…"
	request(preview,path,id,0.0)

func stop_preview():
	pending.erase(preview)
	preview.stop()
	preview.stream = null

func cue(id: int, gain := 0.0, wait := 0.0):
	if not enabled or id <= 0:
		return
	if wait > 0:
		var epoch := scene_epoch
		await get_tree().create_timer(wait,false).timeout
		if epoch != scene_epoch:
			return
	var now := Time.get_ticks_msec()
	var gap := 55 if id == 7 else 750 if id in [19,20,21,22,24,40,52] else 125
	if now - last.get(id,-1000) < gap:
		return
	last[id] = now
	recent.erase(id)
	recent.push_front(id)
	if recent.size() > 15:
		recent.pop_back()
	for p in channels:
		if not p.playing and not pending.has(p):
			request(p,path_for(id),id,gain)
			return

func bed(id: int, active: bool):
	if not enabled or beds.has(id) == active:
		return
	if active:
		beds[id] = player()
		request(beds[id],path_for(id),id,0.0,true)
	else:
		var p = beds[id]
		pending.erase(p)
		p.stop()
		p.queue_free()
		beds.erase(id)
		cache.erase(path_for(id))

func begin(lobby: bool):
	if not enabled:
		return
	scene_epoch += 1
	ended = false
	recent.clear()
	last.clear()
	pending.clear()
	queue.clear()
	for p in channels:
		p.stop()
		p.stream = null
	for id in beds.keys():
		bed(id,false)
	for id in [1,2,3,4,5,7,8,9,10,11,12,59,60]:
		warm(path_for(id))
	if lobby:
		bed(64,true)
	else:
		for id in range(6,64):
			if id != 57:
				warm(path_for(id))
		bed(67,true)
		bed(68,true)
		bed(65,true)
		cue(59)
		cue(60,-3,0.33)

func finish(won: bool):
	if not enabled:
		return
	scene_epoch += 1
	ended = true
	for id in beds.keys():
		bed(id,false)
	cue(63)
	cue(61 if won else 62,0,0.15)

func wire(button: BaseButton):
	if enabled:
		button.mouse_entered.connect(cue.bind(1))
		button.pressed.connect(cue.bind(2))

func snapshot(game):
	return {hp=game.hp,enemy=game.enemy,pivot=game.pivot,orb=game.orb,side=signi(game.hp-game.enemy),boss=game.boss_active}

func on_action(game, before, move, counter := false):
	if not enabled:
		return
	if move.id >= 0:
		var fx = [25,29,27,28,26,0,32]
		cue(fx[move.id])
		if move.attack:
			if counter:
				cue(48 if game.boss_active else 31)
				cue(49 if game.boss_active else 15,-3,0.15)
			else:
				cue(50 if before.boss else 14,-4,0.15)
			if move.attack >= 15:
				cue(23,-3,0.08)
		if move.excess:
			cue(36)
		elif before.orb != game.orb:
			cue(34,-3)
	if not counter and move.ends:
		cue(11)
		cue(8,-2,0.15)
	if game.hp > before.hp or (counter and game.enemy > before.enemy):
		cue(33)
	if game.pivot != before.pivot:
		cue(37)
		cue(38,0,0.13)
	if game.orb != before.orb and game.orb*before.orb <= 0:
		cue(39,-4,0.1)
	if before.side * (game.hp-game.enemy) < 0:
		cue(41)
	if move.summons and not counter:
		bed(65,false)
		bed(66,true)
	if before.enemy > 0 and game.enemy == 0:
		cue(51)
	if game.hp <= 25 and before.hp > 25 and game.hp > 0:
		cue(58,0,0.25)

func damage(old_hp: int, hp: int):
	if not enabled or hp >= old_hp or ended:
		return
	cue(52,-5,0.15)
	cue(19,-3,0.18)
	if ceili(old_hp*0.12) > ceili(hp*0.12):
		cue(20,-3,0.31)

func castle(stage: int):
	if ended:
		return
	cue(52+stage)
	cue(56,-2,0.27)
	if stage < 3:
		bed(57,true)
