extends Node
	
func open_menu() -> void:
	$MenuOpen.play()

func close_menu() -> void:
	$MenuClose.play()

func tab_switch() -> void:
	$SwitchTab.play()

func grass_walk_start() -> void:
	loop($WalkGrass)

func grass_walk_stop() -> void:
	stop_loop($WalkGrass)

func jump() -> void:
	$Jump.play()

func landing() -> void:
	$Landing.play()

func open_lasso() -> void:
	$OpenLasso.play()

func close_lasso() -> void:
	$CloseLasso.play()

func draw_lasso_start() -> void:
	loop($DrawLasso)

func draw_lasso_stop() -> void:
	stop_loop($DrawLasso)
	
func lasso_close() -> void:
	$LassoClose.play()

func death() -> void:
	$Death.play()

func victory() -> void:
	$Victory.play()

var active_loops: Array[AudioStreamPlayer] = []

func loop(sound: AudioStreamPlayer) -> void:
	if not sound.finished.is_connected(sound.play):
		sound.finished.connect(sound.play)
	if not active_loops.has(sound):
		active_loops.append(sound)
	if not sound.playing:
		sound.play()


func stop_loop(sound: AudioStreamPlayer) -> void:
	active_loops.erase(sound)
	sound.stop()


func stop_all_loops() -> void:
	for sound in active_loops:
		sound.stop()
	active_loops.clear()
