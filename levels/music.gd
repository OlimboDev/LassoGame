extends AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = &"Music"
	finished.connect(play)

func play_music(new_stream: AudioStream) -> void:
	if stream == new_stream and playing:
		return

	stream = new_stream
	play()

func slow_music(slow: bool) -> void:
	if slow:
		pitch_scale = 0.75
	else:
		pitch_scale = 1.0
