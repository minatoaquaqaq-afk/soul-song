extends Node
## Run only in the isolated test project made by verify.py.

var sound := preload("res://audio/music.gd").new()
var capture := AudioEffectCapture.new()
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func peak() -> float:
	capture.clear_buffer()
	await get_tree().create_timer(0.15).timeout
	var frames := capture.get_frames_available()
	check(frames > 1000, "Capture contains no mixed audio")
	var value := 0.0
	for sample in capture.get_buffer(frames):
		value = maxf(value, maxf(absf(sample.x), absf(sample.y)))
	return value


func _ready() -> void:
	add_child(sound)
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(0, capture)
	sound.set_levels(1, 1)
	sound.play_music("intro")
	await get_tree().create_timer(0.59).timeout
	var opening: AudioStreamPlayer = sound._players["opening"]
	var music_peak := await peak()
	check(music_peak > 0.001, "Music is silent")
	var position := opening.get_playback_position()
	sound.play_music("opening")
	await get_tree().create_timer(0.12).timeout
	check(position > 0 and opening.get_playback_position() > position, "Duplicate cue restarted")
	sound.play_music("city")
	await get_tree().create_timer(0.68).timeout
	var city: AudioStreamPlayer = sound._players["city"]
	var power := opening.volume_linear ** 2 + city.volume_linear ** 2
	check(opening.volume_linear > 0.1 and city.volume_linear > 0.1, "No crossfade")
	check(absf(power - sound.MUSIC_GAIN ** 2) < 0.001, "Crossfade power drifted")
	sound.play_music("shelter")
	await get_tree().create_timer(0.12).timeout
	sound.play_music("city")
	await get_tree().create_timer(1.47).timeout
	check(sound._players.size() == 1 and city.playing, "Interrupted fade left stale music")
	sound.set_levels(-1, 1.3)
	await get_tree().create_timer(0.12).timeout
	var silence := await peak()
	check(silence < 0.0001, "Muted cue still audible")
	sound.sfx("warning")
	var warning_peak := await peak()
	check(warning_peak > 0.001, "Muted music also muted warning")
	sound.set_levels(1, 0)
	await get_tree().create_timer(0.12).timeout
	check(await peak() > 0.001, "Muted SFX also muted music")
	check(sound._voices[0].volume_linear < 0.0001, "Playing SFX did not mute")
	sound.play_music("")
	await get_tree().create_timer(0.57).timeout
	check(sound._players.is_empty(), "Music still active after stop")
	sound.set_levels(0, 1)
	var probes: Array[AudioStreamPlayer] = []
	# Decode the actual last 90 ms and first 200 ms of every imported cue.
	for key in sound.THEMES:
		sound.play_music(key)
		var player: AudioStreamPlayer = sound._players[key]
		check(player.stream.loop and player.stream.get_length() > 20.0, key + " loop flag/length")
		var probe := AudioStreamPlayer.new()
		add_child(probe)
		probe.stream = player.stream
		probe.volume_linear = 0.11
		probe.play(probe.stream.get_length() - 0.09)
		probes.append(probe)
	await get_tree().create_timer(0.31).timeout
	for probe in probes:
		check(probe.playing and probe.get_playback_position() < 1.0, "Loop playback failed")
		probe.stop()
		probe.queue_free()
	sound.play_music("")
	var count := 0
	for id in sound.EFFECTS:
		for resource: AudioStreamWAV in sound.EFFECTS[id]:
			check(resource.get_length() > .2 and resource.mix_rate == 44100, id + " invalid WAV")
			count += 1
		sound.sfx(id)
	var previous: AudioStream
	for id in ["step", "hit"]:
		for n in 24:
			var voice: AudioStreamPlayer = sound._voices[sound._cursor]
			sound.sfx(id)
			check(voice.stream != previous, id + " repeated variant")
			previous = voice.stream
	await get_tree().create_timer(.065).timeout
	var active := 0
	for voice in sound._voices:
		active += int(voice.playing)
	check(active == 12, "Expected 12 overlapping voices")
	sound.set_levels(0, 0)
	sound.sfx("boss")
	await get_tree().create_timer(.19).timeout
	check(await peak() < .0001, "Muted mixer still audible")
	AudioServer.remove_bus_effect(0, 0)
	sound.queue_free()
	await get_tree().create_timer(.2).timeout
	print("AUDIO_CHECK music=%d effects=%d files=%d voices=%d music_peak=%.5f warning_peak=%.5f mute=%.8f power=%.5f failures=%d" % [
		probes.size(), preload("res://audio/music.gd").EFFECTS.size(), count, active, music_peak, warning_peak, silence, power, failures])
	get_tree().quit(1 if failures else 0)
