extends Control

@export var music_slider: HSlider
@export var SFX_Slider: HSlider
@export var window_mode_button: OptionButton
@export var vsync_check: CheckBox
@export var resolution_button: OptionButton

const SETTINGS_PATH: String = "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(640, 360),
	Vector2i(854, 480),
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

static var display_applied: bool = false

var windowed_size: Vector2i = Vector2i(1280, 720)
var window_mode_index: int = 0

var enabled: bool = false

var waiting_button: Button = null

var pause_was_enabled: bool = false

func _ready() -> void:
	_load_settings()
	_preload_settings()
	_refresh_keybind_buttons()

	music_slider.value_changed.connect(_on_music_slider_value_changed)
	SFX_Slider.value_changed.connect(_on_SFX_slider_value_changed)


func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)

	var music: float = config.get_value("audio", "music", 0.5)
	var sfx: float = config.get_value("audio", "sfx", 0.5)
	music_slider.set_value_no_signal(music)
	SFX_Slider.set_value_no_signal(sfx)
	_set_bus_volume("Music", music)
	_set_bus_volume("SFX", sfx)

	windowed_size = config.get_value("display", "size", windowed_size)
	window_mode_index = config.get_value("display", "mode", 0)
	var vsync: bool = config.get_value("display", "vsync", true)

	if display_applied:
		return
	display_applied = true

	_apply_window_mode()
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)


func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", SFX_Slider.value)
	config.set_value("display", "size", windowed_size)
	config.set_value("display", "mode", window_mode_index)
	config.set_value("display", "vsync", vsync_check.button_pressed)
	config.save(SETTINGS_PATH)


func _preload_settings() -> void:
	window_mode_button.selected = window_mode_index

	var resolution_index: int = RESOLUTIONS.find(windowed_size)
	if resolution_index != -1:
		resolution_button.selected = resolution_index
	resolution_button.disabled = window_mode_index == 2

	vsync_check.set_pressed_no_signal(
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	)


func _unhandled_input(event: InputEvent) -> void:
	if waiting_button == null:
		if event.is_action_pressed("ui_cancel") and visible:
			visible = false
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var action: String = waiting_button.get_meta("action", "")
		if action != "":
			InputMap.action_erase_events(action)
			InputMap.action_add_event(action, event)
			waiting_button.text = _key_to_text(event)
		waiting_button = null
		get_viewport().set_input_as_handled()

func _refresh_keybind_buttons() -> void:
	for button: Button in find_children("*", "Button", true, false):
		if not button.has_meta("action"):
			continue
		for event: InputEvent in InputMap.action_get_events(button.get_meta("action")):
			if event is InputEventKey:
				button.text = _key_to_text(event)
				break


func _key_to_text(event: InputEventKey) -> String:
	var keycode: Key = event.keycode
	if keycode == KEY_NONE:
		keycode = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
	return OS.get_keycode_string(keycode).to_upper()


func _on_music_slider_value_changed(value: float) -> void:
	_set_bus_volume("Music", value)
	_save_settings()


func _on_SFX_slider_value_changed(value: float) -> void:
	_set_bus_volume("SFX", value)
	_save_settings()


func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	AudioServer.set_bus_mute(bus_index, value < 0.001)

func _on_window_mode_item_selected(index: int) -> void:
	window_mode_index = index
	_apply_window_mode()
	_save_settings()


func _apply_window_mode() -> void:
	match window_mode_index:
		0: # Windowed
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		1: # Borderless
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		2: # Fullscreen
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	_apply_resolution()


func _on_v_sync_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_save_settings()


func _on_resolution_item_selected(index: int) -> void:
	windowed_size = RESOLUTIONS[index]
	_apply_resolution()
	_save_settings()

func _apply_resolution() -> void:
	resolution_button.disabled = window_mode_index == 2
	if window_mode_index == 2:
		return

	var screen: int = DisplayServer.window_get_current_screen()
	var screen_position: Vector2i = DisplayServer.screen_get_position(screen)
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)
	DisplayServer.window_set_size(windowed_size)
	DisplayServer.window_set_position(screen_position + (screen_size - windowed_size) / 2)

func _on_visibility_changed() -> void:
	if not is_node_ready() or visible == enabled:
		return
	enabled = visible

	if visible:
		_refresh_keybind_buttons()
		LoadSFX.open_menu()
		pause_was_enabled = PauseHandler.enabled
		PauseHandler.enabled = true
	else:
		LoadSFX.close_menu()
		PauseHandler.enabled = pause_was_enabled

func _on_keybind_button_pressed(path: NodePath) -> void:
	var keybind_button: Button = get_node(path)
	keybind_button.release_focus()
	waiting_button = keybind_button
	keybind_button.text = "..."


func _on_tab_container_tab_changed(_tab: int) -> void:
	if is_visible_in_tree():
		LoadSFX.tab_switch()
