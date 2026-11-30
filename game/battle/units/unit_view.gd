class_name UnitView
extends Node2D
## Godot-native Unit presentation: AnimatedSprite2D + AnimationPlayer + FactionTint shader + Stack HP + StrategicToken.

const DEFAULT_FRAMES_PATH := "res://assets_placeholder/gc_rome/units/infantry_spearman_frames.tres"
const COMMON_ANIMS_PATH := "res://assets_placeholder/gc_rome/units/unit_common_anims.tres"
const STATUS_HIGH_ICON := "res://assets_placeholder/gc_rome/ui/status_01.tres"
const STATUS_LOW_ICON := "res://assets_placeholder/gc_rome/ui/status_02.tres"
const STATUS_CHAOS_ICON := "res://assets_placeholder/gc_rome/ui/status_03.tres"

const FACTION_PALETTE: Dictionary = {
	1: Color(0.92, 0.28, 0.22, 1.0),
	2: Color(0.55, 0.36, 0.88, 1.0),
	3: Color(0.22, 0.65, 0.92, 1.0),
}

const BRANCH_CODES: Dictionary = {
	TroopDef.CommandBranch.INFANTRY: "BB",
	TroopDef.CommandBranch.ARCHERY: "CT",
	TroopDef.CommandBranch.CAVALRY: "KB",
	TroopDef.CommandBranch.SIEGE: "CG",
	TroopDef.CommandBranch.NAVAL: "TH",
}

@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: AnimatedSprite2D = $VisualPivot/Sprite
@onready var anim_player: AnimationPlayer = $VisualPivot/AnimPlayer
@onready var strategic_token: Node2D = $StrategicToken
@onready var token_bg: ColorRect = $StrategicToken/TokenBg
@onready var token_label: Label = $StrategicToken/TokenLabel
@onready var world_hud: Node2D = $WorldHud
@onready var hp_segments: HBoxContainer = $WorldHud/HpSegments
@onready var level_badge: Label = $WorldHud/LevelBadge
@onready var morale_icon: TextureRect = $WorldHud/StatusRow/MoraleIcon
@onready var status_tag: Label = $WorldHud/StatusRow/StatusTag

var bound_unit_id: int = -1
var is_strategic_mode: bool = false
var _stack_bars: Array[ColorRect] = []
var _move_tween: Tween = null


func _ready() -> void:
	_ensure_unique_shader_material()
	_load_common_animations()
	set_strategic_mode(is_strategic_mode)


func _ensure_unique_shader_material() -> void:
	if sprite != null and sprite.material is ShaderMaterial:
		sprite.material = (sprite.material as ShaderMaterial).duplicate()


func _load_common_animations() -> void:
	if anim_player == null or anim_player.has_animation_library(&"common"):
		return
	if ResourceLoader.exists(COMMON_ANIMS_PATH):
		var lib: AnimationLibrary = ResourceLoader.load(COMMON_ANIMS_PATH) as AnimationLibrary
		if lib != null:
			anim_player.add_animation_library(&"common", lib)


func sync_from_unit(unit: BattleUnit, player_faction_id: int = 1, world_pos: Vector2 = Vector2.INF) -> void:
	if unit == null:
		visible = false
		return
	bound_unit_id = unit.unit_id
	if world_pos.is_finite():
		position = world_pos
	visible = unit.is_alive()

	_sync_sprite_frames(unit.troop_def)
	if sprite != null:
		sprite.flip_h = unit.facing_dir < 0

	var faction_col: Color = get_faction_color(unit.faction_id, player_faction_id)
	_apply_shader_params(faction_col, 1.0 if unit.has_acted else 0.0)

	_sync_stack_hp_bars(unit, faction_col)
	_sync_badges(unit)
	_sync_strategic_token(unit, faction_col)


static func get_faction_color(faction_id: int, player_faction_id: int = 1) -> Color:
	if faction_id == player_faction_id:
		return FACTION_PALETTE[1] as Color
	return FACTION_PALETTE.get(faction_id, Color(0.65, 0.35, 0.85, 1.0)) as Color


func _sync_sprite_frames(troop_def: TroopDef) -> void:
	if sprite == null:
		return
	var sf: SpriteFrames = troop_def.sprite_frames if troop_def != null else null
	if sf == null and ResourceLoader.exists(DEFAULT_FRAMES_PATH):
		sf = ResourceLoader.load(DEFAULT_FRAMES_PATH) as SpriteFrames
	if sf == null or sprite.sprite_frames == sf:
		return
	sprite.sprite_frames = sf
	if sf.has_animation(&"idle"):
		sprite.play(&"idle")


func _apply_shader_params(faction_col: Color, acted_dim: float) -> void:
	if sprite == null or not (sprite.material is ShaderMaterial):
		return
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("faction_color", faction_col)
	mat.set_shader_parameter("acted_dim", acted_dim)


func _sync_stack_hp_bars(unit: BattleUnit, faction_col: Color) -> void:
	if hp_segments == null:
		return
	var total_segs: int = maxi(1, unit.max_stacks)
	if _stack_bars.size() != total_segs:
		for ch: Node in hp_segments.get_children():
			ch.queue_free()
		_stack_bars.clear()
		for _i: int in range(total_segs):
			var bar := ColorRect.new()
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.custom_minimum_size = Vector2(12.0, 5.0)
			hp_segments.add_child(bar)
			_stack_bars.append(bar)

	var per_stack: int = maxi(1, unit.single_max_hp)
	for i: int in range(total_segs):
		var seg_bar: ColorRect = _stack_bars[i]
		var stack_floor: int = i * per_stack
		var ratio: float = clampf(float(unit.cur_hp - stack_floor) / float(per_stack), 0.0, 1.0)
		if ratio <= 0.0:
			seg_bar.color = Color(0.18, 0.18, 0.20, 0.85)
		elif ratio < 0.5:
			seg_bar.color = faction_col.lerp(Color(0.95, 0.72, 0.20, 1.0), 0.45)
		else:
			seg_bar.color = faction_col


func _sync_badges(unit: BattleUnit) -> void:
	if level_badge != null:
		var prefix: String = "*" if unit.general_def != null else ""
		level_badge.text = "%sLv%d" % [prefix, unit.level]
		level_badge.modulate = Color(1.0, 0.88, 0.35, 1.0) if unit.general_def != null else Color.WHITE

	var morale: int = unit.combat_state.get_effective_morale()
	if morale_icon != null:
		var icon_path: String = ""
		if morale == UnitCombatState.MoraleLevel.HIGH:
			icon_path = STATUS_HIGH_ICON
		elif morale == UnitCombatState.MoraleLevel.LOW:
			icon_path = STATUS_LOW_ICON
		elif morale == UnitCombatState.MoraleLevel.CHAOS:
			icon_path = STATUS_CHAOS_ICON
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			morale_icon.texture = ResourceLoader.load(icon_path) as Texture2D
			morale_icon.visible = true
		else:
			morale_icon.visible = false

	if status_tag != null:
		var cc: PackedStringArray = []
		if unit.combat_state.is_chaos():
			cc.append("LOAN")
		elif unit.combat_state.attack_disabled_turns > 0:
			cc.append("CAM_DANH")
		elif unit.combat_state.march_disabled_turns > 0:
			cc.append("CAM_DI")
		if unit.combat_state.is_invisible:
			cc.append("AN")
		status_tag.text = " ".join(cc)


func _sync_strategic_token(unit: BattleUnit, faction_col: Color) -> void:
	if token_bg != null:
		token_bg.color = faction_col
	if token_label != null:
		var branch_id: int = unit.troop_def.command_branch if unit.troop_def != null else TroopDef.CommandBranch.INFANTRY
		var code: String = str(BRANCH_CODES.get(branch_id, "UN"))
		token_label.text = "%sx%d" % [code, unit.num_stacks]


func set_strategic_mode(enabled: bool) -> void:
	is_strategic_mode = enabled
	if visual_pivot != null:
		visual_pivot.visible = not enabled
	if strategic_token != null:
		strategic_token.visible = enabled


func get_active_stack_segment_count() -> int:
	var active: int = 0
	for bar: ColorRect in _stack_bars:
		if bar.color.r > 0.20 or bar.color.g > 0.20 or bar.color.b > 0.25:
			active += 1
	return active


func play_unit_anim(anim_name: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	if anim_player != null:
		if anim_name == &"attack" and anim_player.has_animation(&"common/attack_lunge"):
			anim_player.play(&"common/attack_lunge")
		elif anim_name == &"hurt" and anim_player.has_animation(&"common/hurt_flash"):
			anim_player.play(&"common/hurt_flash")
		elif anim_name == &"death" and anim_player.has_animation(&"common/die_fade"):
			anim_player.play(&"common/die_fade")


func trigger_hit_flash(duration: float = 0.05) -> void:
	if sprite == null or not (sprite.material is ShaderMaterial):
		return
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("flash_modifier", 1.0)
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash_modifier", v), 1.0, 0.0, maxf(0.02, duration))


func move_to_world_pos(target_pos: Vector2, duration: float = 0.12) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if not is_inside_tree() or duration <= 0.0:
		position = target_pos
		return
	play_unit_anim(&"move")
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_move_tween.finished.connect(func() -> void: play_unit_anim(&"idle"))
