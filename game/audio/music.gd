extends Node
## Soul Song audio. Add as a child before playback. An empty cue fades to silence.

const THEMES := {
	"opening": preload("res://audio/themes/opening.ogg"),
	"shelter": preload("res://audio/themes/shelter.ogg"),
	"city": preload("res://audio/themes/city.ogg"),
	"depths": preload("res://audio/themes/depths.ogg"),
	"chapel": preload("res://audio/themes/chapel.ogg"),
	"battle": preload("res://audio/themes/battle.ogg"),
	"boss": preload("res://audio/themes/boss.ogg"),
	"boss2": preload("res://audio/themes/boss2.ogg"),
	"forest": preload("res://audio/themes/forest.ogg"),
	"moon": preload("res://audio/themes/moon.ogg"),
	"snow": preload("res://audio/themes/snow.ogg"),
	"ocean": preload("res://audio/themes/ocean.ogg"),
	"spring": preload("res://audio/themes/spring.ogg"),
	"dawn": preload("res://audio/themes/dawn.ogg"),
}
const ALIASES := {
	"title": "opening", "intro": "opening", "dark": "depths", "boss1": "boss",
	"ending": "dawn", "silence": "", "none": "",
}
const EFFECTS := {
	"step": [
		preload("res://audio/fx/step1.wav"), preload("res://audio/fx/step2.wav"),
		preload("res://audio/fx/step3.wav"), preload("res://audio/fx/step4.wav"),
	],
	"land": [preload("res://audio/fx/land1.wav"), preload("res://audio/fx/land2.wav")],
	"jump": [preload("res://audio/fx/jump.wav")],
	"slash": [
		preload("res://audio/fx/slash1.wav"), preload("res://audio/fx/slash2.wav"),
		preload("res://audio/fx/slash3.wav"),
	],
	"hit": [
		preload("res://audio/fx/hit1.wav"), preload("res://audio/fx/hit2.wav"),
		preload("res://audio/fx/hit3.wav"), preload("res://audio/fx/hit4.wav"),
	],
	"hurt": [preload("res://audio/fx/hurt1.wav"), preload("res://audio/fx/hurt2.wav")],
	"talk": [
		preload("res://audio/fx/talk1.wav"), preload("res://audio/fx/talk2.wav"),
		preload("res://audio/fx/talk3.wav"),
	],
	"dash": [preload("res://audio/fx/dash.wav")],
	"wall": [preload("res://audio/fx/wall.wav")],
	"break": [preload("res://audio/fx/break.wav")],
	"door": [preload("res://audio/fx/door.wav")],
	"boss": [preload("res://audio/fx/boss.wav")],
	"spell": [preload("res://audio/fx/spell.wav")],
	"ice": [preload("res://audio/fx/ice.wav")],
	"thunder": [preload("res://audio/fx/thunder.wav")],
	"pickup": [preload("res://audio/fx/pickup.wav")],
	"soul": [preload("res://audio/fx/soul.wav")],
	"heal": [preload("res://audio/fx/heal.wav")],
	"select": [preload("res://audio/fx/select.wav")],
	"confirm": [preload("res://audio/fx/confirm.wav")],
	"reject": [preload("res://audio/fx/reject.wav")],
	"save": [preload("res://audio/fx/save.wav")],
	"death": [preload("res://audio/fx/death.wav")],
	"warning": [preload("res://audio/fx/warning.wav")],
}

const FADE_SECONDS := 1.35
const VOICES := 12
const MUSIC_GAIN := 0.77
const FX_GAIN := 0.83

var _music_level := 0.8
var _effects_level := 0.85
var _cue := ""
var _fade := 1.0
var _duration := FADE_SECONDS
var _players: Dictionary = {}
var _start_power: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _previous: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _cursor := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	set_process(false)


func play_music(id: String) -> void:
	var next: String = ALIASES.get(id, id)
	if next == _cue or (next != "" and not THEMES.has(next)):
		return
	# Preserve all audible voices if another transition interrupts the current fade.
	for key in _players.keys():
		var current: AudioStreamPlayer = _players[key]
		var power: float = current.get_meta("power")
		if power < 0.0001 and key != next:
			_discard(key)
		else:
			_start_power[key] = power
	_duration = 0.42 if next == "" or _players.is_empty() else FADE_SECONDS
	_cue = next
	if next != "" and not _players.has(next):
		var player := AudioStreamPlayer.new()
		var song: AudioStreamOggVorbis = THEMES[next].duplicate()
		song.loop = true
		player.stream = song
		player.volume_linear = 0.0
		player.set_meta("power", 0.0)
		add_child(player)
		_players[next] = player
		_start_power[next] = 0.0
		player.play()
	_fade = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_fade = minf(1.0, _fade + delta / _duration)
	# Interpolate power, not amplitude, to keep the midpoint at equal loudness.
	var weight := 0.5 - 0.5 * cos(PI * _fade)
	for key in _players.keys():
		if _fade >= 1.0 and key != _cue:
			_discard(key)
			continue
		var player: AudioStreamPlayer = _players[key]
		var power := lerpf(_start_power[key], float(key == _cue), weight)
		player.set_meta("power", power)
		player.volume_linear = _music_level * MUSIC_GAIN * sqrt(power)
	if _fade >= 1.0:
		set_process(false)


func _discard(key: String) -> void:
	var player: AudioStreamPlayer = _players[key]
	player.stop()
	player.queue_free()
	_players.erase(key)
	_start_power.erase(key)


func set_levels(music: float, effects: float) -> void:
	_music_level = clampf(music, 0.0, 1.0)
	_effects_level = clampf(effects, 0.0, 1.0)
	for player: AudioStreamPlayer in _players.values():
		player.volume_linear = _music_level * MUSIC_GAIN * sqrt(float(player.get_meta("power")))
	for voice in _voices:
		voice.volume_linear = _effects_level * FX_GAIN


func sfx(id: String) -> void:
	if _effects_level <= 0.0 or not EFFECTS.has(id) or _voices.is_empty():
		return
	var sounds: Array = EFFECTS[id]
	var index := 0
	if sounds.size() > 1:
		# Uniformly choose any version except the immediately preceding one.
		var last: int = _previous.get(id, -1)
		if last < 0:
			index = _rng.randi_range(0, sounds.size() - 1)
		else:
			index = (last + _rng.randi_range(1, sounds.size() - 1)) % sounds.size()
		_previous[id] = index
	# Reuse idle voices first. Only steal a voice when the entire pool is busy.
	for offset in VOICES:
		var candidate := (_cursor + offset) % VOICES
		if not _voices[candidate].playing:
			_cursor = candidate
			break
	var voice := _voices[_cursor]
	_cursor = (_cursor + 1) % VOICES
	voice.stop()
	voice.stream = sounds[index]
	voice.pitch_scale = _rng.randf_range(0.955, 1.045) if sounds.size() > 1 else 1.0
	voice.volume_linear = _effects_level * FX_GAIN
	voice.play()
