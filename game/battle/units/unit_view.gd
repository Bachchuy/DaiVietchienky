class_name UnitView
extends Node2D
## Godot-native Unit presentation: AnimatedSprite2D + AnimationPlayer + FactionTint shader + Stack HP + StrategicToken.

const EMBARK_BOAT_FRAMES_PATH := "res://assets_placeholder/gc_rome/units/navy_light_boat_frames.tres"
const COMMON_ANIMS_PATH := "res://assets_placeholder/gc_rome/units/unit_common_anims.tres"
const MORALE_ICONS: Dictionary = {
	UnitCombatState.MoraleLevel.HIGH: preload("res://assets_clean/daiviet/ui/morale/morale_elevated.png"),
	UnitCombatState.MoraleLevel.NORMAL: preload("res://assets_clean/icons/morale_normal.svg"),
	UnitCombatState.MoraleLevel.LOW: preload("res://assets_clean/daiviet/ui/morale/morale_weakened.png"),
	UnitCombatState.MoraleLevel.CHAOS: preload("res://assets_clean/daiviet/ui/morale/morale_chaos.png"),
}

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
@onready var hp_back: ColorRect = $WorldHud/HpBack
@onready var hp_segments: HBoxContainer = $WorldHud/HpSegments
@onready var level_badge: Label = $WorldHud/LevelBadge
@onready var morale_icon: TextureRect = $WorldHud/StatusRow/MoraleIcon
@onready var status_tag: Label = $WorldHud/StatusRow/StatusTag

var visuals: UnitVisuals
var bound_unit_id: int = -1
var is_strategic_mode: bool = false
var _stack_bars: Array[ColorRect] = []
var _move_tween: Tween = null
var _is_dying: bool = false
var _has_general_pin: bool = false
var ready_ring: Node2D = null
var _ready_ring_spin: Node2D = null
var _ready_ring_active: bool = false
var general_portrait_pin: Control = null
var general_portrait_rect: TextureRect = null


func _ready() -> void:
	if visuals == null:
		visuals = UnitVisuals.defaults()
	_build_ready_ring()
	_build_general_portrait_pin()
	_ensure_unique_shader_material()
	_load_common_animations()
	if sprite != null and not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	set_strategic_mode(is_strategic_mode)


func _on_sprite_animation_finished() -> void:
	if _is_dying or sprite == null or sprite.sprite_frames == null:
		return
	if sprite.animation == &"attack" or sprite.animation == &"hurt":
		var next_anim: StringName = &"move" if is_moving() and sprite.sprite_frames.has_animation(&"move") else &"idle"
		if sprite.sprite_frames.has_animation(next_anim):
			sprite.play(next_anim)

func _process(delta: float) -> void:
	if _ready_ring_spin != null and ready_ring != null and ready_ring.visible:
		_ready_ring_spin.rotation += delta * 1.4
	if general_portrait_pin != null and general_portrait_pin.visible and is_inside_tree():
		var cam: Camera2D = get_viewport().get_camera_2d() if get_viewport() != null else null
		var s: float = clampf(1.0 / maxf(cam.zoom.x, 0.35), 1.0, 2.0) if cam != null else 1.0
		general_portrait_pin.scale = Vector2(s, s)

func _build_ready_ring() -> void:
	if ready_ring != null:
		return
	var built: Dictionary = UnitViewDecorations.build_ready_ring(self)
	ready_ring = built["ring"] as Node2D
	_ready_ring_spin = built["spin"] as Node2D

func set_ready_ring(active: bool) -> void:
	_ready_ring_active = active
	if ready_ring != null: ready_ring.visible = active

func _build_general_portrait_pin() -> void:
	if general_portrait_pin != null or world_hud == null:
		return
	var built: Dictionary = UnitViewDecorations.build_general_portrait_pin(world_hud)
	general_portrait_pin = built["pin"] as Control
	general_portrait_rect = built["rect"] as TextureRect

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

func sync_from_unit(
		unit: BattleUnit,
		player_faction_id: int = 1,
		world_pos: Vector2 = Vector2.INF,
		is_active_faction: bool = true
) -> void:
	if unit == null:
		visible = false
		set_ready_ring(false)
		return
	bound_unit_id = unit.unit_id
	if world_pos.is_finite() and not is_moving():
		position = world_pos
	visible = unit.is_alive()

	_sync_sprite_frames(unit.troop_def, unit.is_embarked)
	if sprite != null and not is_moving():
		sprite.flip_h = unit.facing_dir < 0

	var faction_col: Color = get_faction_color(unit.faction_id, player_faction_id)
	var is_player_unit: bool = unit.faction_id == player_faction_id
	_apply_shader_params(faction_col, 0.75 if (is_player_unit and unit.has_acted) else 0.0)
	set_ready_ring(is_active_faction and is_player_unit and unit.is_alive() and not unit.has_acted)
	_sync_stack_hp_bars(unit, faction_col)
	_sync_badges(unit)
	_sync_strategic_token(unit, faction_col)


static func get_faction_color(faction_id: int, player_faction_id: int = 1) -> Color:
	if faction_id == player_faction_id:
		return FACTION_PALETTE[1] as Color
	return FACTION_PALETTE.get(faction_id, Color(0.65, 0.35, 0.85, 1.0)) as Color

func _sync_sprite_frames(troop_def: TroopDef, is_embarked: bool = false) -> void:
	if sprite == null:
		return
	var sf: SpriteFrames = null
	if is_embarked and (troop_def == null or troop_def.domain != TroopDef.Domain.NAVAL) and ResourceLoader.exists(EMBARK_BOAT_FRAMES_PATH):
		sf = ResourceLoader.load(EMBARK_BOAT_FRAMES_PATH) as SpriteFrames
	if sf == null:
		sf = visuals.frames_for(troop_def)
	if sprite.sprite_frames == sf:
		return
	sprite.sprite_frames = sf
	_sync_body_visibility()
	if sf == null:
		return
	var idle_name: StringName = &"move" if is_moving() and sf.has_animation(&"move") else &"idle"
	if sf.has_animation(idle_name):
		sprite.play(idle_name)

func _apply_shader_params(faction_col: Color, acted_dim: float) -> void:
	if sprite == null or not (sprite.material is ShaderMaterial):
		return
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("faction_color", faction_col)
	mat.set_shader_parameter("acted_dim", acted_dim)

func _sync_stack_hp_bars(unit: BattleUnit, faction_col: Color) -> void:
	if hp_segments == null: return
	var shown_stacks: int = clampi(unit.num_stacks, 1, maxi(1, unit.max_stacks))
	var seg_w: float = 16.0 if shown_stacks <= 3 else 14.0
	var inner_w: float = float(shown_stacks) * seg_w + float(shown_stacks - 1) * 2.0
	hp_segments.position = Vector2(-inner_w * 0.5, 23.5)
	hp_segments.size = Vector2(inner_w, 5.0)
	if hp_back != null:
		hp_back.position = Vector2(-inner_w * 0.5 - 2.0, 22.0)
		hp_back.size = Vector2(inner_w + 4.0, 8.0)
	if _stack_bars.size() != shown_stacks:
		for ch: Node in hp_segments.get_children(): ch.queue_free()
		_stack_bars.clear()
		for _i: int in range(shown_stacks):
			var bar := ColorRect.new()
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.custom_minimum_size = Vector2(seg_w, 5.0)
			hp_segments.add_child(bar)
			_stack_bars.append(bar)
	var per_stack: int = maxi(1, unit.single_max_hp)
	for i: int in range(shown_stacks):
		var lo: int = BattleUnit.calc_total_max_hp(per_stack, i)
		var hi: int = maxi(lo + 1, BattleUnit.calc_total_max_hp(per_stack, i + 1))
		var ratio: float = clampf(float(unit.cur_hp - lo) / float(hi - lo), 0.0, 1.0)
		_stack_bars[i].color = faction_col.lerp(Color(0.95, 0.72, 0.20, 1.0), 0.45) if ratio < 0.5 else faction_col

func _sync_badges(unit: BattleUnit) -> void:
	var tip_y: float = -72.0
	if unit.troop_def != null:
		if unit.troop_def.has_feature("elephant"): tip_y = -98.0
		elif unit.troop_def.command_branch == TroopDef.CommandBranch.CAVALRY or unit.troop_def.domain == TroopDef.Domain.NAVAL: tip_y = -82.0
	if general_portrait_pin != null and general_portrait_rect != null:
		_has_general_pin = unit.general_def != null and unit.general_def.portrait != null
		general_portrait_pin.visible = _has_general_pin and not is_strategic_mode
		general_portrait_pin.position.y = tip_y - 61.0
		general_portrait_rect.texture = unit.general_def.portrait if _has_general_pin else null
	if level_badge != null:
		level_badge.text = "%sLv%d" % ["*" if unit.general_def != null else "", unit.level]
		level_badge.modulate = Color(1.0, 0.88, 0.35, 1.0) if unit.general_def != null else Color.WHITE
		level_badge.position.y = tip_y - 16.0
		level_badge.visible = not is_strategic_mode
	if morale_icon != null and morale_icon.get_parent() is Control:
		var status_row := morale_icon.get_parent() as Control
		status_row.position.y = tip_y - 18.0
		status_row.visible = not is_strategic_mode
	var morale: int = unit.combat_state.get_effective_morale()
	if morale_icon != null:
		var m_tex: Texture2D = MORALE_ICONS.get(morale, null) as Texture2D
		morale_icon.texture = m_tex
		morale_icon.visible = m_tex != null
	if status_tag != null:
		var cc: PackedStringArray = []
		if unit.combat_state.is_chaos(): cc.append("LOAN")
		elif unit.combat_state.attack_disabled_turns > 0: cc.append("CAM_DANH")
		elif unit.combat_state.march_disabled_turns > 0: cc.append("CAM_DI")
		if unit.combat_state.is_invisible: cc.append("AN")
		status_tag.text = " ".join(cc)

func _sync_strategic_token(unit: BattleUnit, faction_col: Color) -> void:
	if token_bg != null: token_bg.color = faction_col
	if token_label != null:
		var branch_id: int = unit.troop_def.command_branch if unit.troop_def != null else TroopDef.CommandBranch.INFANTRY
		token_label.text = "%sx%d" % [str(BRANCH_CODES.get(branch_id, "UN")), unit.num_stacks]


func set_strategic_mode(enabled: bool) -> void:
	is_strategic_mode = enabled
	_sync_body_visibility()
	if level_badge != null: level_badge.visible = not enabled
	if general_portrait_pin != null: general_portrait_pin.visible = _has_general_pin and not enabled
	if morale_icon != null and morale_icon.get_parent() is Control:
		(morale_icon.get_parent() as Control).visible = not enabled

func _sync_body_visibility() -> void:
	var show_token := is_strategic_mode or sprite == null or sprite.sprite_frames == null
	if visual_pivot != null: visual_pivot.visible = not show_token
	if strategic_token != null: strategic_token.visible = show_token

func get_active_stack_segment_count() -> int:
	var active: int = 0
	for bar: ColorRect in _stack_bars:
		if bar.color.r > 0.20 or bar.color.g > 0.20 or bar.color.b > 0.25: active += 1
	return active

func play_unit_anim(anim_name: StringName) -> void:
	var sprite_anim: StringName = &"die" if anim_name == &"death" else anim_name
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite_anim):
		sprite.play(sprite_anim)
	if anim_player != null:
		if anim_name == &"attack" and anim_player.has_animation(&"common/attack_lunge"):
			anim_player.play(&"common/attack_lunge")
			if sprite != null and sprite.flip_h and is_inside_tree():
				var tw: Tween = create_tween()
				tw.tween_property(sprite, "position:x", -28.0, 0.08)
				tw.tween_property(sprite, "position:x", 0.0, 0.17)
		elif anim_name == &"hurt" and anim_player.has_animation(&"common/hurt_flash"): anim_player.play(&"common/hurt_flash")
		elif (anim_name == &"die" or anim_name == &"death") and anim_player.has_animation(&"common/die_fade"): anim_player.play(&"common/die_fade")

func play_death_and_free() -> void:
	if _is_dying: return
	_is_dying = true
	set_ready_ring(false)
	play_unit_anim(&"die")
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_interval(0.46)
		tw.tween_callback(queue_free)
	else:
		queue_free()

func trigger_hit_flash(duration: float = 0.05) -> void:
	if sprite == null or not (sprite.material is ShaderMaterial):
		return
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("flash_modifier", 1.0)
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash_modifier", v), 1.0, 0.0, maxf(0.02, duration))

func is_moving() -> bool:
	return _move_tween != null and _move_tween.is_valid() and _move_tween.is_running()

func stop_move_tween(snap_pos: Vector2 = Vector2.INF) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null
	if snap_pos.is_finite():
		position = snap_pos
	play_unit_anim(&"idle")

func move_to_world_pos(target_pos: Vector2, duration: float = 0.16) -> void:
	var pts: Array[Vector2] = [target_pos]
	move_along_world_path(pts, duration)

func move_along_world_path(world_points: Array[Vector2], step_duration: float = 0.16) -> float:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if world_points.is_empty():
		return 0.0
	if not is_inside_tree() or step_duration <= 0.0:
		position = world_points[world_points.size() - 1]
		return 0.0

	var valid_pts: Array[Vector2] = []
	var prev_pt: Vector2 = position
	for pt: Vector2 in world_points:
		if pt.distance_to(prev_pt) > 1.0:
			valid_pts.append(pt)
			prev_pt = pt
	if valid_pts.is_empty():
		position = world_points[world_points.size() - 1]
		return 0.0

	play_unit_anim(&"move")
	_move_tween = create_tween()
	var cursor_pt: Vector2 = position
	for pt: Vector2 in valid_pts:
		var dx: float = pt.x - cursor_pt.x
		if absf(dx) > 1.0 and sprite != null:
			var face_left: bool = dx < 0.0
			_move_tween.tween_callback(func() -> void:
				if is_instance_valid(sprite):
					sprite.flip_h = face_left
			)
		_move_tween.tween_property(self, "position", pt, step_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		cursor_pt = pt
	_move_tween.finished.connect(func() -> void:
		_move_tween = null
		play_unit_anim(&"idle")
	)
	return float(valid_pts.size()) * step_duration
