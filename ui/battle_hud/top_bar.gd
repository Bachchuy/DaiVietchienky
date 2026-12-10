class_name BattleTopBar
extends Control
## Map-first floating Top HUD: unified lacquer bar top-left + vertical Pause/FastAI buttons top-right.

signal pause_pressed()
signal fast_ai_toggled(enabled: bool)

@onready var pause_button: Button = $RightStack/PauseButton
@onready var fast_ai_button: Button = $RightStack/FastAiButton
@onready var round_label: Label = $LeftBar/LeftRow/RoundGroup/RoundLabel
@onready var faction_label: Label = $LeftBar/LeftRow/FactionGroup/FactionLabel
@onready var economy_box: HBoxContainer = $LeftBar/LeftRow/EconomyBox
@onready var coin_box: HBoxContainer = $LeftBar/LeftRow/EconomyBox/CoinBox
@onready var food_box: HBoxContainer = $LeftBar/LeftRow/EconomyBox/FoodBox
@onready var tech_box: HBoxContainer = $LeftBar/LeftRow/EconomyBox/TechBox
@onready var mana_box: HBoxContainer = $LeftBar/LeftRow/EconomyBox/ManaBox
@onready var coin_label: Label = $LeftBar/LeftRow/EconomyBox/CoinBox/CoinLabel
@onready var food_label: Label = $LeftBar/LeftRow/EconomyBox/FoodBox/FoodLabel
@onready var tech_label: Label = $LeftBar/LeftRow/EconomyBox/TechBox/TechLabel
@onready var mana_label: Label = $LeftBar/LeftRow/EconomyBox/ManaBox/ManaLabel
@onready var objective_label: Label = $LeftBar/LeftRow/ObjectiveGroup/ObjectiveLabel


func _ready() -> void:
	if pause_button != null:
		pause_button.focus_mode = Control.FOCUS_NONE
		UiIcons.set_button_icon(pause_button, &"pause", 22)
		UiMotion.bind_button_feedback(pause_button)
		pause_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			pause_pressed.emit()
		)
	if fast_ai_button != null:
		fast_ai_button.focus_mode = Control.FOCUS_NONE
		UiIcons.set_button_icon(fast_ai_button, &"fast_ai", 18)
		UiMotion.bind_button_feedback(fast_ai_button)
		fast_ai_button.toggled.connect(func(pressed: bool) -> void:
			AudioService.play_ui_click()
			_update_fast_ai_text(pressed)
			fast_ai_toggled.emit(pressed)
		)


func sync_from_context(ctx: BattleContext, fast_ai_enabled: bool = false) -> void:
	if ctx == null:
		return
	if round_label != null:
		round_label.text = "%02d/%02d" % [ctx.current_round, ctx.max_rounds]
	var fid: int = ctx.get_active_faction_id()
	var f_data: Dictionary = ctx.factions.get(fid, {}) as Dictionary
	if faction_label != null:
		faction_label.text = str(f_data.get("display_name", "Phe %d" % fid))
	var res_fid: int = ctx.stage_def.player_faction_id if ctx.stage_def != null else fid
	var eco_data: Dictionary = ctx.factions.get(res_fid, f_data) as Dictionary
	if economy_box != null:
		var mana_val: int = int(eco_data.get("mana", 0))
		economy_box.visible = ctx.enable_economy or mana_val > 0
		if coin_box != null:
			coin_box.visible = ctx.enable_economy
		if food_box != null:
			food_box.visible = ctx.enable_economy
		if tech_box != null:
			tech_box.visible = ctx.enable_economy
		if ctx.enable_economy:
			var food_val: int = int(eco_data.get("food", 0))
			if coin_label != null:
				coin_label.text = "%d" % int(eco_data.get("coin", 0))
			if food_label != null:
				food_label.text = "%d%s" % [food_val, " (!)" if food_val < 0 else ""]
			if tech_label != null:
				tech_label.text = "%d" % int(eco_data.get("tech", 0))
		if mana_box != null:
			mana_box.visible = ctx.enable_economy or mana_val > 0
		if mana_label != null:
			mana_label.text = "%d" % mana_val
	if objective_label != null and ctx.stage_def != null:
		var summary: String = ctx.stage_def.stage_name
		if not ctx.stage_def.victory_conditions.is_empty() and ctx.stage_def.victory_conditions[0] != null:
			summary = ctx.stage_def.victory_conditions[0].description
		objective_label.text = summary
	set_fast_ai_state(fast_ai_enabled)


func set_fast_ai_state(enabled: bool) -> void:
	if fast_ai_button != null:
		fast_ai_button.set_pressed_no_signal(enabled)
		_update_fast_ai_text(enabled)


func _update_fast_ai_text(enabled: bool) -> void:
	if fast_ai_button != null:
		fast_ai_button.text = "NHANH" if enabled else "TẮT"
		fast_ai_button.theme_type_variation = &"ButtonPrimary" if enabled else &"ButtonSecondary"
