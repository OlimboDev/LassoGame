extends AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = &"Music"

func play_music(new_stream: AudioStream) -> void:
	if stream == new_stream and playing:
		return

	stream = new_stream
	play()
