extends SceneTree

const Settings = preload("res://game/settings/settings_store.gd")
const Sound = preload("res://game/audio/audio_manager.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("run")


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func bus_peak(bus: String) -> float:
	var index = AudioServer.get_bus_index(bus)
	var peak = -200.0
	for _sample in range(10):
		await create_timer(0.02).timeout
		peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(index, 0))
		peak = maxf(peak, AudioServer.get_bus_peak_volume_right_db(index, 0))
	return peak


func run() -> void:
	var path = "user://settings_test_only.cfg"
	var settings = Settings.new()
	settings.fullscreen = true
	settings.resolution = 4
	settings.vsync = false
	settings.reduced_motion = true
	settings.speed = 2
	settings.volumes = {"Master": 0.7, "Music": 0.2, "SFX": 0.5, "Ambience": 0.0}
	expect(settings.save_settings(path), "Settings must save")
	var restored = Settings.new()
	expect(restored.load_settings(path), "Settings must load")
	expect(
		(
			restored.fullscreen
			and restored.resolution == 4
			and not restored.vsync
			and restored.reduced_motion
			and restored.speed == 2
		),
		"All video and comfort settings must persist"
	)
	expect(restored.volumes == settings.volumes, "Separate volume channels must persist")
	var config = ConfigFile.new()
	config.set_value("video", "resolution", -999)
	config.set_value("video", "fullscreen", {"invalid": true})
	config.set_value("audio", "Music", 4.0)
	config.set_value("audio", "SFX", -2.0)
	config.set_value("game", "speed", "broken")
	config.save(path)
	restored.load_settings(path)
	expect(
		restored.resolution == 2 and not restored.fullscreen and restored.speed == 1,
		"Invalid display and speed preferences must use safe defaults"
	)
	expect(
		restored.volumes.Music == 1.0 and restored.volumes.SFX == 0.0,
		"Volumes must stay within their valid range"
	)
	config = ConfigFile.new()
	config.set_value("audio", "muted", true)
	config.set_value("game", "speed", 2.0)
	config.save(path)
	restored.load_settings(path)
	expect(
		restored.muted and restored.speed == 2 and restored.resolution == 2,
		"Previous-release preferences must migrate"
	)
	var sound = Sound.new()
	root.add_child(sound)
	await process_frame
	settings.muted = true
	sound.apply_settings(settings)
	expect(AudioServer.is_bus_mute(0), "Master mute must silence every layer")
	settings.muted = false
	sound.apply_settings(settings)
	expect(not AudioServer.is_bus_mute(0), "Master can be unmuted")
	expect(
		AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")),
		"Zero ambience volume must mute only ambience"
	)
	for id in Sound.EFFECTS:
		var stream: AudioStreamWAV = sound.tones[id]
		expect(
			stream != null and stream.get_length() > 0.04 and not stream.data.is_empty(),
			"Effect must contain playable audio: " + id
		)
		var peak = 0
		for i in range(0, stream.data.size() - 1, 2):
			peak = maxi(peak, absi(stream.data.decode_s16(i)))
		expect(peak > 0 and peak < 32767, "Effect must not be silent or digitally clipped: " + id)
	sound.play("click")
	var first: AudioStreamPlayer = sound.voices[0]
	sound.play("good")
	expect(
		first.stream == sound.tones.click and sound.voices[1].stream == sound.tones.good,
		"Click must not cut off confirmation audio"
	)
	sound.train(true)
	expect(sound.rail_active, "Departure must start the train layer")
	sound.train(false)
	expect(
		not sound.rail_active and not sound.rail_player.playing,
		"Pause/arrival must stop the train layer"
	)
	for player in [sound.music_player, sound.ambience_player, sound.rail_player]:
		expect(
			player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and player.stream.loop_end > 0,
			"Continuous layers must have valid loops"
		)
	print("AUDIO DRIVER: " + AudioServer.get_driver_name())
	if AudioServer.get_driver_name() != "Dummy":
		expect(sound.playback_enabled, "Real output must enable playback")
		expect(sound.music_player.playing, "Music must be playing on the real driver")
		var music_peak = await bus_peak("Music")
		expect(music_peak > -80, "Music must reach its output bus")
		sound.play("good")
		var effect_peak = await bus_peak("SFX")
		expect(effect_peak > -80, "Confirmation must reach its output bus")
		sound.train(true)
		var train_peak = await bus_peak("SFX")
		expect(train_peak > -80, "Moving train must reach its output bus")
		sound.train(false)
		settings.volumes.Ambience = 0.5
		sound.apply_settings(settings)
		var ambience_peak = await bus_peak("Ambience")
		expect(ambience_peak > -80, "Station ambience must reach its output bus")
		var master_peak = await bus_peak("Master")
		expect(master_peak > -80, "Mixed sound must reach the master output")
		print(
			(
				"AUDIO PEAKS (dB): music=%.1f effect=%.1f train=%.1f ambience=%.1f master=%.1f"
				% [music_peak, effect_peak, train_peak, ambience_peak, master_peak]
			)
		)
	sound.queue_free()
	DirAccess.remove_absolute(path)
	await process_frame
	# Aguarda a próxima mistura de áudio antes de encerrar o servidor headless.
	await create_timer(0.12).timeout
	print("SETTINGS/AUDIO TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
