extends Node
## Global audio & accessibility service wired to default_bus_layout.tres (AudioStreamPolyphonic / Randomizer / Interactive).

signal accessibility_changed()

const UI_CLICK_PATH := "res://assets_placeholder/gc_rome/audio/sfx_ui_click.wav"
const UI_CANCEL_PATH := "res://assets_placeholder/gc_rome/audio/sfx_ui_cancel.wav"

var shake_scale: float = 1.0
var reduce_flashing: bool = false
var particle_quality: StringName = &"high"
var bgm_muted: bool = false
var sfx_muted: bool = false

var _ui_player: AudioStreamPlayer = null
var _ui_poly: AudioStreamPolyphonic = null
var _active_ui_streams: Array[int] = []


func _ready() -> void:
	_setup_ui_polyphonic()


func _exit_tree() -> void:
	if _ui_player != null:
		if _ui_player.playing:
			var pb: AudioStreamPlayback = _ui_player.get_stream_playback()
			if pb is AudioStreamPlaybackPolyphonic:
				for sid: int in _active_ui_streams:
					(pb as AudioStreamPlaybackPolyphonic).stop_stream(sid)
		_active_ui_streams.clear()
		_ui_player.stop()
		_ui_player.stream = null
	_ui_poly = null


func _setup_ui_polyphonic() -> void:
	if _ui_player != null:
		return
	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "UIPolyPlayer"
	_ui_player.bus = &"UI" if AudioServer.get_bus_index(&"UI") >= 0 else &"Master"
	_ui_poly = AudioStreamPolyphonic.new()
	_ui_poly.polyphony = 6
	_ui_player.stream = _ui_poly
	add_child(_ui_player)
	if AudioServer.get_driver_name() != "Dummy":
		_ui_player.play()


func set_shake_scale(v: float) -> void:
	shake_scale = clampf(v, 0.0, 1.0)
	accessibility_changed.emit()


func set_reduce_flashing(enabled: bool) -> void:
	reduce_flashing = enabled
	accessibility_changed.emit()


func set_particle_quality(q: StringName) -> void:
	particle_quality = q
	accessibility_changed.emit()


func get_particle_amount_ratio() -> float:
	match particle_quality:
		&"low":
			return 0.4
		&"medium":
			return 0.7
		_:
			return 1.0


func play_ui_click() -> void:
	play_ui_stream(ResourceLoader.load(UI_CLICK_PATH) as AudioStream if ResourceLoader.exists(UI_CLICK_PATH) else null)


func play_ui_cancel() -> void:
	play_ui_stream(ResourceLoader.load(UI_CANCEL_PATH) as AudioStream if ResourceLoader.exists(UI_CANCEL_PATH) else null)


func play_ui_stream(stream: AudioStream, volume_db: float = -4.0) -> void:
	if sfx_muted or stream == null or AudioServer.get_driver_name() == "Dummy":
		return
	_setup_ui_polyphonic()
	if not _ui_player.playing:
		_ui_player.play()
	var pb: AudioStreamPlayback = _ui_player.get_stream_playback()
	if pb is AudioStreamPlaybackPolyphonic:
		var sid: int = (pb as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, volume_db, 1.0)
		_active_ui_streams.append(sid)


func set_bus_muted(bus_name: StringName, muted: bool) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, muted)
	if bus_name == &"BGM":
		bgm_muted = muted
	elif bus_name == &"SFX":
		sfx_muted = muted
