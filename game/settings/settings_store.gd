extends RefCounted

const RESOLUTIONS = [
	Vector2i(960, 600),
	Vector2i(1152, 720),
	Vector2i(1280, 800),
	Vector2i(1440, 900),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440)
]
var fullscreen: bool = false
var resolution: int = 2
var vsync: bool = true
var reduced_motion: bool = false
var speed: float = 1.0
var muted: bool = false
var volumes: Dictionary = {"Master": 0.8, "Music": 0.45, "SFX": 0.8, "Ambience": 0.35}


func defaults() -> void:
	fullscreen = false
	resolution = 2
	vsync = true
	reduced_motion = false
	speed = 1.0
	muted = false
	volumes = {"Master": 0.8, "Music": 0.45, "SFX": 0.8, "Ambience": 0.35}


func load_settings(path: String) -> bool:
	defaults()
	var config = ConfigFile.new()
	if config.load(path) != OK:
		return false
	fullscreen = _bool(config, "video", "fullscreen", false)
	vsync = _bool(config, "video", "vsync", true)
	reduced_motion = _bool(config, "game", "reduced_motion", false)
	muted = _bool(config, "audio", "muted", false)
	var selected = config.get_value("video", "resolution", 2)
	if selected is int and selected >= 0 and selected < RESOLUTIONS.size():
		resolution = selected
	var saved_speed = config.get_value("game", "speed", 1.0)
	if (saved_speed is float or saved_speed is int) and saved_speed == 2:
		speed = 2.0
	for bus in volumes:
		var value = config.get_value("audio", bus, volumes[bus])
		if (value is float or value is int) and is_finite(float(value)):
			volumes[bus] = clampf(float(value), 0.0, 1.0)
	return true


func _bool(config: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var value = config.get_value(section, key, fallback)
	return value if value is bool else fallback


func save_settings(path: String) -> bool:
	var config = ConfigFile.new()
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "resolution", resolution)
	config.set_value("video", "vsync", vsync)
	config.set_value("game", "reduced_motion", reduced_motion)
	config.set_value("game", "speed", speed)
	config.set_value("audio", "muted", muted)
	for bus in volumes:
		config.set_value("audio", bus, volumes[bus])
	return config.save(path) == OK


func apply_video() -> void:
	Engine.max_fps = 60
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)
	# A prévia incorporada pertence ao editor: o sistema rejeita modo e tamanho.
	# Mantemos a preferência salva para a próxima execução em janela independente.
	if Engine.is_embedded_in_editor():
		return
	DisplayServer.window_set_min_size(Vector2i(960, 600))
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		var usable = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var target: Vector2i = RESOLUTIONS[resolution]
		# Janelas maiores que a área útil mantêm a proporção e cabem no monitor.
		var factor = minf(
			1.0, minf(float(usable.size.x - 32) / target.x, float(usable.size.y - 64) / target.y)
		)
		target = Vector2i(Vector2(target) * factor)
		DisplayServer.window_set_size(target)
		DisplayServer.window_set_position(usable.position + (usable.size - target) / 2)
