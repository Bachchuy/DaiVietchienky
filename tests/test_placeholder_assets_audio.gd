extends GdTestCase
## Pin the optional dev pack independently of AudioCues. No audio device required.

const AUDIO := "res://assets_placeholder/gc_rome/audio/"
const BATTLE := {
	&"attack_spear": ["sfx_melee_spear_rand.tres", "uid://caghr803slb6u"],
	&"attack_sword": ["sfx_melee_sword_rand.tres", "uid://c0b6b4mhp8gnq"],
	&"attack_bow": ["sfx_ranged_bow_rand.tres", "uid://drhvasihmbutk"],
	&"attack_siege": ["sfx_siege_fire.wav", "uid://b2y3sut4paor7"],
	&"attack_naval": ["sfx_ship_hit.wav", "uid://1151ca1lniyf"],
	&"march_infantry": ["sfx_infantry_move.wav", "uid://d0mj85s28f8fh"],
	&"march_cavalry": ["sfx_cavalry_move.wav", "uid://cjha16wxhmxhe"],
	&"march_naval": ["sfx_naval_move.wav", "uid://c4qyrm8pqlg8w"],
	&"horn": ["sfx_horn.wav", "uid://d1vpt8qvlelpl"],
	&"cast_skill": ["sfx_horn.wav", "uid://d1vpt8qvlelpl"],
	&"occupy": ["sfx_occupy.wav", "uid://dvec7244hk78v"],
	&"capture": ["sfx_occupy.wav", "uid://dvec7244hk78v"],
	&"level_up": ["sfx_level_up.wav", "uid://cgfo2fe8of07a"],
	&"morale_up": ["sfx_morale_up.wav", "uid://ct5jbc8820bdn"],
	&"chaos": ["sfx_chaos.wav", "uid://c8sd7bb2h4jp8"],
	&"victory": ["sfx_victory.wav", "uid://yy0ece553f56"],
	&"defeat": ["sfx_defeat.wav", "uid://bn8h7fjnmrhgm"],
}


class UIRecorder extends "res://autoload/audio_service.gd":
	var calls: Array[AudioStream] = []

	func play_ui_stream(stream: AudioStream, _volume_db: float = -4.0) -> void:
		calls.append(stream)


func _check_stream(stream: AudioStream, file: String, uid: String, key: StringName) -> void:
	var path := AUDIO + file
	assert_not_null(stream, "Missing %s: %s" % [key, path])
	if stream == null:
		return
	assert_eq(stream.resource_path, path, key)
	assert_true(AssetIpAuditor._exists_case_sensitive(path), path)
	assert_eq(ResourceLoader.get_resource_uid(path), ResourceUID.text_to_id(uid), key)


func test_battle_events_match_b5b_and_keep_era_gate() -> void:
	var battle := track_node(BattleAudioManager.new(), false) as BattleAudioManager
	assert_eq(battle.CUES.battle_sfx.size(), BATTLE.size())
	for key: StringName in BATTLE:
		var expected: Array = BATTLE[key]
		assert_eq(battle.CUES.battle_sfx.get(key), AUDIO + expected[0], key)
		_check_stream(battle._resolve_sfx_stream(key), expected[0], expected[1], key)
	assert_eq(battle._resolve_sfx_stream(&"unknown"), battle._resolve_sfx_stream(&"attack_sword"))
	for key: StringName in [&"gunfire", &"naval_gun"]:
		battle.stage_year = 1399
		assert_false(battle.play_battle_sfx(key))
		assert_true(battle.played_events_log.is_empty())
		battle.stage_year = 1400
		assert_true(battle.is_sfx_allowed(key))


func test_actual_ui_calls_bgm_clips_and_bus_assignments() -> void:
	var ui := track_node(UIRecorder.new()) as UIRecorder
	assert_eq(ui.CUES.ui_sfx.size(), 2)
	ui.play_ui_click()
	ui.play_ui_cancel()
	assert_eq(ui.calls.size(), 2)
	if ui.calls.size() == 2:
		_check_stream(ui.calls[0], "sfx_ui_click.wav", "uid://uiymti4rq2mn", &"click")
		_check_stream(ui.calls[1], "sfx_ui_cancel.wav", "uid://b274dbfl2qdhw", &"cancel")
	assert_eq(ui._ui_player.bus, &"UI")
	assert_eq(ui._ui_poly.polyphony, 6)
	var battle := BattleAudioManager.new()
	battle.auto_start_bgm = false
	track_node(battle)
	assert_eq(battle.bgm_player.bus, &"BGM")
	assert_eq(battle.sfx_poly_player.bus, &"SFX")
	assert_eq(battle.stinger_player.bus, &"SFX")
	assert_eq(battle.polyphonic_sfx.polyphony, 24)
	var bgm := battle.interactive_bgm
	assert_not_null(bgm, "Missing BGM")
	if bgm == null:
		return
	assert_eq(bgm.initial_clip, 0)
	assert_eq(bgm.clip_count, 3)
	var states: Array[StringName] = [&"calm", &"combat", &"climax"]
	for i: int in range(states.size()):
		assert_eq(bgm.get_clip_name(i), states[i])
		_check_stream(bgm.get_clip_stream(i), "bgm_battle.mp3", "uid://cb4rvlx4dio8h", states[i])


func test_swaps_missing_files_and_wrong_types_are_local() -> void:
	var original := BattleAudioManager.CUES
	var trial := original.duplicate(true) as AudioCues
	trial.battle_sfx[&"capture"] = original.battle_sfx.get(&"victory", "")
	assert_eq(trial.battle_stream(&"capture"), original.battle_stream(&"victory"))
	assert_eq(trial.battle_stream(&"occupy"), original.battle_stream(&"capture"))
	trial.battle_sfx[&"capture"] = original.battle_sfx.get(&"capture", "")
	assert_eq(trial.battle_stream(&"capture"), original.battle_stream(&"capture"))
	trial.ui_sfx[&"click"] = original.ui_sfx.get(&"cancel", "")
	assert_eq(trial.ui_stream(&"click"), original.ui_stream(&"cancel"))
	assert_ne(trial.ui_stream(&"click"), original.ui_stream(&"click"))
	trial.battle_sfx[&"cast_skill"] = "res://missing_audio.wav"
	assert_null(trial.battle_stream(&"cast_skill"))
	assert_not_null(trial.battle_stream(&"horn"))
	assert_null(trial.ui_stream(&"unknown"))
	assert_null(AudioCues.load_stream("res://ui/battle_hud/terrain_catalog.tres"))
