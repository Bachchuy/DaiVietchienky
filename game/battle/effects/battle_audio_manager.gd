class_name BattleAudioManager
extends Node
## Godot 4.7 Native Battle Audio: AudioStreamInteractive dynamic BGM + AudioStreamPolyphonic 24-ch SFX + Era-gating.

const CUES: AudioCues = preload("res://game/audio/audio_cues.tres")
const GLOBAL_STINGER_KEYS: Array[StringName] = [&"victory", &"defeat", &"cast_skill", &"horn", &"level_up", &"morale_up"]

@export var stage_year: int = 1258
@export var auto_start_bgm: bool = true
@export var tactic_sounds: Dictionary[int, String] = CUES.tactic_sounds.duplicate()

var bgm_player: AudioStreamPlayer = null
var sfx_poly_player: AudioStreamPlayer2D = null
var stinger_player: AudioStreamPlayer = null
var interactive_bgm: AudioStreamInteractive = null
var polyphonic_sfx: AudioStreamPolyphonic = null
var current_bgm_clip: StringName = &"calm"
var played_events_log: Array[StringName] = []
var _active_sfx_ids: Array[int] = []


func _ready() -> void:
	_setup_interactive_bgm()
	_setup_polyphonic_sfx()


func _exit_tree() -> void:
	if bgm_player != null:
		bgm_player.stop()
		bgm_player.stream = null
	if sfx_poly_player != null:
		if sfx_poly_player.playing:
			var pb: AudioStreamPlayback = sfx_poly_player.get_stream_playback()
			if pb is AudioStreamPlaybackPolyphonic:
				for sid: int in _active_sfx_ids:
					(pb as AudioStreamPlaybackPolyphonic).stop_stream(sid)
		_active_sfx_ids.clear()
		sfx_poly_player.stop()
		sfx_poly_player.stream = null
	interactive_bgm = null
	polyphonic_sfx = null


func _setup_interactive_bgm() -> void:
	if bgm_player != null:
		return
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "DynamicBgmPlayer"
	bgm_player.bus = &"BGM" if AudioServer.get_bus_index(&"BGM") >= 0 else &"Master"
	bgm_player.volume_db = -10.0

	var base_bgm := AudioCues.load_stream(CUES.battle_music)
	if base_bgm != null:
		interactive_bgm = AudioStreamInteractive.new()
		interactive_bgm.clip_count = 3
		interactive_bgm.set_clip_name(0, &"calm")
		interactive_bgm.set_clip_stream(0, base_bgm)
		interactive_bgm.set_clip_name(1, &"combat")
		interactive_bgm.set_clip_stream(1, base_bgm)
		interactive_bgm.set_clip_name(2, &"climax")
		interactive_bgm.set_clip_stream(2, base_bgm)
		interactive_bgm.initial_clip = 0
		bgm_player.stream = interactive_bgm
	add_child(bgm_player)
	if auto_start_bgm and interactive_bgm != null and not DisplayServer.get_name().to_lower().contains("headless"):
		bgm_player.play()


func _setup_polyphonic_sfx() -> void:
	if sfx_poly_player != null:
		return
	sfx_poly_player = AudioStreamPlayer2D.new()
	sfx_poly_player.name = "BattleSfxPoly2D"
	sfx_poly_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	polyphonic_sfx = AudioStreamPolyphonic.new()
	polyphonic_sfx.polyphony = 24
	sfx_poly_player.stream = polyphonic_sfx
	add_child(sfx_poly_player)
	if stinger_player == null:
		stinger_player = AudioStreamPlayer.new()
		stinger_player.name = "GlobalStingerPlayer"
		stinger_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		stinger_player.volume_db = -2.0
		add_child(stinger_player)


func set_bgm_state(state_name: StringName) -> void:
	current_bgm_clip = state_name
	if bgm_player == null or interactive_bgm == null or not bgm_player.playing:
		return
	var pb: AudioStreamPlayback = bgm_player.get_stream_playback()
	if pb is AudioStreamPlaybackInteractive:
		(pb as AudioStreamPlaybackInteractive).switch_to_clip_by_name(state_name)


func is_sfx_allowed(event_key: StringName) -> bool:
	if (event_key == &"gunfire" or event_key == &"naval_gun") and stage_year < 1400:
		return false
	return true


func play_battle_sfx(event_key: StringName, world_pos: Vector2 = Vector2.ZERO) -> bool:
	if not is_sfx_allowed(event_key):
		return false
	played_events_log.append(event_key)
	var stream: AudioStream = _resolve_sfx_stream(event_key)
	if stream == null or sfx_poly_player == null:
		return false
	if AudioServer.get_driver_name() == "Dummy":
		return true
	if GLOBAL_STINGER_KEYS.has(event_key) and stinger_player != null:
		stinger_player.stream = stream
		stinger_player.play()
		return true
	sfx_poly_player.position = world_pos
	if not sfx_poly_player.playing:
		sfx_poly_player.play()
	var pb: AudioStreamPlayback = sfx_poly_player.get_stream_playback()
	if pb is AudioStreamPlaybackPolyphonic:
		var sid: int = (pb as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, -3.0, 1.0)
		_active_sfx_ids.append(sid)
		return true
	return false


func play_stream_at(stream: AudioStream, world_pos: Vector2 = Vector2.ZERO) -> bool:
	if stream == null or sfx_poly_player == null:
		return false
	if AudioServer.get_driver_name() == "Dummy":
		return true
	sfx_poly_player.position = world_pos
	if not sfx_poly_player.playing:
		sfx_poly_player.play()
	var pb: AudioStreamPlayback = sfx_poly_player.get_stream_playback()
	if pb is AudioStreamPlaybackPolyphonic:
		var sid: int = (pb as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, -3.0, 1.0)
		_active_sfx_ids.append(sid)
		return true
	return false


func tactic_sound(tactic_id: int) -> AudioStream:
	return AudioCues.load_stream(tactic_sounds.get(tactic_id, ""))


func _resolve_sfx_stream(event_key: StringName) -> AudioStream:
	return CUES.battle_stream(event_key)
