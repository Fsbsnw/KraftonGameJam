extends AudioStreamPlayer

var coin
var alarm

func _ready():
	if DisplayServer.get_name() == "headless":
		return
	coin = tune([784,1046,1568],0.065)
	alarm = tune([510,370,510,370],0.085)
	var song = tune([196,392,294,0,220,440,330,294,174,349,261,0,196,294,247,0],0.19)
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = song.data.size()/2
	stream = song
	volume_db = -23
	play()

func tune(notes,seconds):
	var audio = AudioStreamWAV.new()
	audio.mix_rate = 22050
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	var samples = int(seconds*audio.mix_rate)
	var data = PackedByteArray()
	data.resize(samples*notes.size()*2)
	for i in notes.size():
		for j in samples:
			var phase = TAU*notes[i]*j/audio.mix_rate
			var wave = (sin(phase)+0.24*sin(3*phase))*(1.0-float(j)/samples)
			data.encode_s16(2*(i*samples+j),int(wave*17000))
	audio.data = data
	return audio
