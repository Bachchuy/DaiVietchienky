class_name BattleModalsLayer
extends Control
## Coordinates Briefing, Dialogue, Pause (with Save & Accessibility), and Result modals via ModalFrame.

signal briefing_closed()
signal dialogue_closed()
signal save_requested()
signal replay_battle_requested()
signal return_to_menu_requested()
signal return_to_campaign_requested()
signal next_stage_requested(stage_id: int)
signal modal_state_changed(is_open: bool)

enum ActiveModal { NONE, BRIEFING, DIALOGUE, PAUSE, RESULT }

@onready var briefing_modal: ModalFrame = $BriefingModal
@onready var dialogue_modal: ModalFrame = $DialogueModal
@onready var pause_modal: ModalFrame = $PauseModal
@onready var result_modal: ModalFrame = $ResultModal

const REASON_LABELS: Dictionary = {
	"defeat_general_and_hold": "Hạ chủ tướng địch và giữ vững cứ điểm",
	"all_enemies_defeated": "Tiêu diệt toàn bộ quân địch",
	"hold_and_kill_ratio": "Giữ vững trận địa và đạt tỷ lệ tiêu diệt",
	"lose_facility": "Mất cứ điểm trọng yếu",
	"general_defeated": "Chủ tướng trận vong",
	"player_wiped_out": "Toàn quân bị tiêu diệt",
	"max_rounds_reached": "Hết số hiệp quy định",
}

var active_modal: ActiveModal = ActiveModal.NONE
var pause_replay_button: Button = null
var _save_feedback_label: Label = null
var _result_next_button: Button = null
var _result_campaign_button: Button = null
var _next_stage_id: int = 0
var _reduce_flash_check: CheckBox = null
var _no_shake_check: CheckBox = null
var _dialogue_queue: Array[Dictionary] = []
var _dialogue_portrait: TextureRect = null


func _ready() -> void:
	visible = false
	if briefing_modal != null:
		briefing_modal.confirmed.connect(_on_briefing_done)
	if dialogue_modal != null:
		dialogue_modal.confirmed.connect(_on_dialogue_done)
	if pause_modal != null:
		pause_modal.confirmed.connect(close_all)
		pause_modal.cancelled.connect(_on_pause_exit)
		_build_pause_controls()
	if briefing_modal != null:
		briefing_modal.cancelled.connect(_on_briefing_done)
	if dialogue_modal != null:
		dialogue_modal.cancelled.connect(_on_dialogue_done)
	if result_modal != null:
		result_modal.confirmed.connect(func() -> void:
			close_all()
			replay_battle_requested.emit()
		)
		result_modal.cancelled.connect(func() -> void:
			close_all()
			return_to_menu_requested.emit()
		)
		if result_modal.extra_slot != null:
			_result_next_button = Button.new()
			_result_next_button.name = "ResultNextButton"
			_result_next_button.text = "▶ BÀI TIẾP THEO"
			_result_next_button.custom_minimum_size = Vector2(200, 40)
			_result_next_button.visible = false
			_result_next_button.pressed.connect(func() -> void:
				AudioService.play_ui_click()
				var target_sid: int = _next_stage_id
				close_all()
				if target_sid > 0:
					next_stage_requested.emit(target_sid)
			)
			result_modal.extra_slot.add_child(_result_next_button)

			_result_campaign_button = Button.new()
			_result_campaign_button.text = "VỀ CHIẾN DỊCH"
			_result_campaign_button.custom_minimum_size = Vector2(200, 38)
			_result_campaign_button.pressed.connect(func() -> void:
				AudioService.play_ui_click()
				close_all()
				return_to_campaign_requested.emit()
			)
			result_modal.extra_slot.add_child(_result_campaign_button)


func _build_pause_controls() -> void:
	if pause_modal == null:
		return
	if pause_modal.button_row != null:
		pause_replay_button = Button.new()
		pause_replay_button.name = "ReplayButton"
		pause_replay_button.text = "CHƠI LẠI"
		pause_replay_button.custom_minimum_size = Vector2(130, 42)
		pause_replay_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			close_all()
			replay_battle_requested.emit()
		)
		pause_modal.button_row.add_child(pause_replay_button)
		pause_modal.button_row.move_child(pause_replay_button, 1)

	if pause_modal.extra_slot == null:
		return
	var save_btn := Button.new()
	save_btn.text = "LƯU TRẬN ĐẤU"
	save_btn.custom_minimum_size = Vector2(200, 38)
	save_btn.pressed.connect(func() -> void:
		AudioService.play_ui_click()
		save_requested.emit()
	)
	pause_modal.extra_slot.add_child(save_btn)

	_save_feedback_label = Label.new()
	_save_feedback_label.visible = false
	_save_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_modal.extra_slot.add_child(_save_feedback_label)

	_reduce_flash_check = CheckBox.new()
	_reduce_flash_check.text = "Giảm chớp sáng (Reduce Flashing)"
	_reduce_flash_check.button_pressed = AudioService.reduce_flashing
	_reduce_flash_check.toggled.connect(func(v: bool) -> void: AudioService.set_reduce_flashing(v))
	pause_modal.extra_slot.add_child(_reduce_flash_check)

	_no_shake_check = CheckBox.new()
	_no_shake_check.text = "Tắt rung màn hình"
	_no_shake_check.button_pressed = is_zero_approx(AudioService.shake_scale)
	_no_shake_check.toggled.connect(func(v: bool) -> void: AudioService.set_shake_scale(0.0 if v else 1.0))
	pause_modal.extra_slot.add_child(_no_shake_check)


func show_briefing(stage: StageDef, confirm_text: String = "XUẤT TRẬN") -> void:
	close_all()
	if stage == null or briefing_modal == null:
		return
	var lines: PackedStringArray = [stage.briefing_summary, ""]
	lines.append("Thắng:")
	for vc: StageConditionDef in stage.victory_conditions:
		if vc != null:
			lines.append("• " + vc.description)
	lines.append("Thua:")
	for dc: StageConditionDef in stage.defeat_conditions:
		if dc != null:
			lines.append("• " + dc.description)
	visible = true
	active_modal = ActiveModal.BRIEFING
	briefing_modal.open_modal(stage.stage_name, "\n".join(lines), confirm_text, "")
	modal_state_changed.emit(true)


func show_dialogue(speaker_name: String, text: String, portrait: Texture2D = null) -> void:
	if active_modal == ActiveModal.DIALOGUE:
		_dialogue_queue.append({"speaker": speaker_name, "text": text, "portrait": portrait})
		return
	_dialogue_queue.clear()
	_present_dialogue(speaker_name, text, portrait)


func _present_dialogue(speaker_name: String, text: String, portrait: Texture2D) -> void:
	close_all()
	if dialogue_modal == null:
		return
	if _dialogue_portrait == null and dialogue_modal.extra_slot != null:
		_dialogue_portrait = TextureRect.new()
		_dialogue_portrait.custom_minimum_size = Vector2(96, 96)
		_dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dialogue_modal.extra_slot.add_child(_dialogue_portrait)
	if _dialogue_portrait != null:
		_dialogue_portrait.texture = portrait
		_dialogue_portrait.visible = portrait != null
	visible = true
	active_modal = ActiveModal.DIALOGUE
	dialogue_modal.open_modal(speaker_name, text, "TIẾP TỤC", "")
	modal_state_changed.emit(true)


func show_pause() -> void:
	close_all()
	if pause_modal == null:
		return
	if _reduce_flash_check != null:
		_reduce_flash_check.set_pressed_no_signal(AudioService.reduce_flashing)
	if _no_shake_check != null:
		_no_shake_check.set_pressed_no_signal(is_zero_approx(AudioService.shake_scale))
	visible = true
	active_modal = ActiveModal.PAUSE
	pause_modal.open_modal("TẠM DỪNG TRẬN ĐẤU", "Chọn Lưu trận, Chơi lại, điều chỉnh trợ năng hoặc trở về Menu chính.", "TIẾP TỤC", "VỀ MENU")
	modal_state_changed.emit(true)


func show_save_feedback(ok: bool) -> void:
	if _save_feedback_label == null:
		return
	_save_feedback_label.text = "✓ Đã lưu tiến trình trận đấu!" if ok else "✕ Lưu trận đấu thất bại"
	_save_feedback_label.add_theme_color_override("font_color", Color(0.42, 0.92, 0.52) if ok else Color(0.95, 0.36, 0.34))
	_save_feedback_label.visible = true


func show_result(is_victory: bool, reason: String, stars: int, is_tutorial: bool = false, next_stage_id: int = 0) -> void:
	close_all()
	if result_modal == null:
		return
	_next_stage_id = next_stage_id if (is_victory and is_tutorial and next_stage_id > 0) else 0
	if _result_next_button != null:
		_result_next_button.visible = (_next_stage_id > 0)
	if _result_campaign_button != null:
		if is_tutorial:
			_result_campaign_button.text = "⚔ VÀO CHIẾN DỊCH 1258" if (is_victory and next_stage_id <= 0) else "VỀ CHƯƠNG 0"
		else:
			_result_campaign_button.text = "VỀ CHIẾN DỊCH"
	var reason_text: String = str(REASON_LABELS.get(reason, reason))
	var title: String = "CHIẾN THẮNG! (%d ★)" % stars if is_victory else "THẤT BẠI"
	var body: String = "Kết quả: %s\nĐánh giá: %d / 3 sao" % [reason_text, stars]
	visible = true
	active_modal = ActiveModal.RESULT
	result_modal.open_modal(title, body, "CHƠI LẠI", "VỀ MENU")
	modal_state_changed.emit(true)


func close_all() -> void:
	if _save_feedback_label != null:
		_save_feedback_label.visible = false
	for m: ModalFrame in [briefing_modal, dialogue_modal, pause_modal, result_modal]:
		if m != null:
			m.close_modal()
	var was_open: bool = active_modal != ActiveModal.NONE
	active_modal = ActiveModal.NONE
	visible = false
	if was_open:
		modal_state_changed.emit(false)


func _on_briefing_done() -> void:
	close_all()
	briefing_closed.emit()


func _on_dialogue_done() -> void:
	if not _dialogue_queue.is_empty():
		var next_d: Dictionary = _dialogue_queue.pop_front() as Dictionary
		_present_dialogue(str(next_d["speaker"]), str(next_d["text"]), next_d.get("portrait", null) as Texture2D)
		return
	close_all()
	dialogue_closed.emit()


func _on_pause_exit() -> void:
	close_all()
	return_to_menu_requested.emit()
