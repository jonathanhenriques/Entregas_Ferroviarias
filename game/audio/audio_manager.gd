extends Node

## Canais independentes preservam confirmações e permitem regular cada camada.
const EFFECTS = [
	"click",
	"hover",
	"rotate",
	"undo",
	"good",
	"bad",
	"scale",
	"cash",
	"stamp",
	"paper",
	"transition",
	"open",
	"close",
	"depart",
	"arrive",
	"upgrade",
	"victory",
	"defeat"
]
var muted: bool = false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, value)
var voices: Array = []
var voice_index: int = 0
var rail_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var tones: Dictionary = {}
var context: String = ""
var rail_active: bool = false
var fade: Tween
var playback_enabled: bool = true


func _ready() -> void:
	# Testes headless usam Dummy, que não precisa de instâncias de reprodução.
	playback_enabled = AudioServer.get_driver_name() != "Dummy"
	for name in ["SFX", "Music", "Ambience"]:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for _i in range(8):
		voices.append(_player("SFX", -10))
	rail_player = _player("SFX", -15)
	music_player = _player("Music", -9)
	ambience_player = _player("Ambience", -11)
	for id in EFFECTS:
		tones[id] = load("res://game/audio/sfx/%s.wav" % id)
	rail_player.stream = _loop("sfx/train_loop")
	music_player.stream = _loop("music/theme")
	ambience_player.stream = _loop("ambience/station_loop")
	if playback_enabled:
		music_player.play()
		ambience_player.play()


func _player(bus: String, volume: float) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	player.bus = bus
	player.volume_db = volume
	add_child(player)
	return player


func _loop(id: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load("res://game/audio/%s.wav" % id).duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func apply_settings(settings: RefCounted) -> void:
	muted = settings.muted
	for name in settings.volumes:
		var volume: float = settings.volumes[name]
		AudioServer.set_bus_volume_db(
			AudioServer.get_bus_index(name), linear_to_db(maxf(volume, 0.0001))
		)
		if name != "Master":
			AudioServer.set_bus_mute(AudioServer.get_bus_index(name), volume <= 0)
	AudioServer.set_bus_mute(0, muted or float(settings.volumes.Master) <= 0)


func play(id: String) -> void:
	if muted or not tones.has(id):
		return
	var player: AudioStreamPlayer = voices[voice_index]
	voice_index = (voice_index + 1) % voices.size()
	player.stream = tones[id]
	player.pitch_scale = randf_range(0.96, 1.04) if id in ["rotate", "paper", "stamp"] else 1.0
	if playback_enabled:
		player.play()


func set_context(next: String) -> void:
	if context == next:
		return
	context = next
	if fade != null and fade.is_valid():
		fade.kill()
	fade = create_tween()
	fade.tween_property(
		music_player, "volume_db", -9.0 if next in ["menu", "ending"] else -15.0, 0.6
	)
	play("transition")


func train(active: bool) -> void:
	rail_active = active
	if active and playback_enabled:
		rail_player.play()
	else:
		rail_player.stop()


func toggle() -> void:
	muted = not muted


func shutdown() -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	for player in voices + [rail_player, music_player, ambience_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	tones.clear()


func _exit_tree() -> void:
	shutdown()
