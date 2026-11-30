class_name CombatJuiceHelper
extends Node2D
## Local Hit-Stop, 50ms Hit Flash, CPUParticles2D Pool (Era-gated), and Floating Combat Text (GDD v4.0 §11.1-11.3).

const PARTICLE_TYPES: Array[StringName] = [
	&"dust_trail",
	&"metal_sparks",
	&"water_splash",
	&"fire_embers",
	&"morale_aura",
	&"wall_rubble",
	&"gunpowder_smoke",
]

const POOL_PER_TYPE: int = 3
const GUNPOWDER_ERA_MIN_YEAR: int = 1400

@export var stage_year: int = 1258
@export var reduce_flashing: bool = false
@export var shake_scale: float = 1.0

var _fx_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _particle_pools: Dictionary = {}
var _base_amounts: Dictionary = {}
var _active_hit_stop_count: int = 0
var _spawned_texts: Array[Label] = []


func _ready() -> void:
	z_index = 42
	_fx_rng.seed = 20261258
	_build_particle_pools()


func _build_particle_pools() -> void:
	for ptype: StringName in PARTICLE_TYPES:
		var arr: Array[CPUParticles2D] = []
		for i: int in range(POOL_PER_TYPE):
			var p := CPUParticles2D.new()
			p.name = "%s_%d" % [String(ptype), i]
			p.emitting = false
			p.one_shot = true
			p.explosiveness = 0.85
			p.lifetime = 0.45
			_configure_particle_preset(p, ptype)
			add_child(p)
			arr.append(p)
		_particle_pools[ptype] = arr


func _configure_particle_preset(p: CPUParticles2D, ptype: StringName) -> void:
	p.direction = Vector2(0.0, -1.0)
	p.spread = 155.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	match ptype:
		&"dust_trail":
			p.amount = 6
			p.color = Color(0.76, 0.68, 0.54, 0.85)
		&"metal_sparks":
			p.amount = 14
			p.color = Color(1.0, 0.82, 0.25, 1.0)
		&"water_splash":
			p.amount = 18
			p.color = Color(0.55, 0.85, 1.0, 0.9)
		&"fire_embers":
			p.amount = 24
			p.color = Color(1.0, 0.42, 0.12, 0.95)
		&"morale_aura":
			p.amount = 12
			p.color = Color(1.0, 0.90, 0.30, 0.95)
		&"wall_rubble":
			p.amount = 18
			p.color = Color(0.55, 0.45, 0.36, 0.95)
		&"gunpowder_smoke":
			p.amount = 22
			p.color = Color(0.45, 0.45, 0.48, 0.75)
	_base_amounts[ptype] = p.amount


func is_particle_type_allowed(ptype: StringName) -> bool:
	if ptype == &"gunpowder_smoke" and stage_year < GUNPOWDER_ERA_MIN_YEAR:
		return false
	return _particle_pools.has(ptype)


func emit_particles(ptype: StringName, world_pos: Vector2) -> CPUParticles2D:
	if not is_particle_type_allowed(ptype):
		return null
	var pool: Array = _particle_pools.get(ptype, []) as Array
	for item: Variant in pool:
		var p: CPUParticles2D = item as CPUParticles2D
		if p != null and not p.emitting:
			p.position = world_pos + Vector2(_fx_rng.randf_range(-6.0, 6.0), _fx_rng.randf_range(-6.0, 6.0))
			var ratio: float = AudioService.get_particle_amount_ratio() if AudioService != null else 1.0
			p.amount = maxi(2, int(round(float(_base_amounts.get(ptype, 8)) * ratio)))
			p.restart()
			p.emitting = true
			return p
	if not pool.is_empty():
		var fallback: CPUParticles2D = pool[0] as CPUParticles2D
		fallback.position = world_pos
		fallback.restart()
		fallback.emitting = true
		return fallback
	return null


func trigger_hit_flash(target_view: UnitView, duration: float = 0.05) -> bool:
	var use_reduce: bool = reduce_flashing or (AudioService != null and AudioService.reduce_flashing)
	if use_reduce or target_view == null:
		return false
	target_view.trigger_hit_flash(duration)
	return true


func trigger_local_hit_stop(views: Array[UnitView], duration_sec: float = 0.05) -> void:
	# Strictly pause ONLY involved unit animations while Engine.time_scale stays 1.0 (GDD v4.0 §11.2).
	var paused_sprites: Array[AnimatedSprite2D] = []
	for uv: UnitView in views:
		if uv != null and is_instance_valid(uv) and uv.sprite != null:
			uv.sprite.speed_scale = 0.0
			paused_sprites.append(uv.sprite)
	if paused_sprites.is_empty() or not is_inside_tree():
		return
	_active_hit_stop_count += 1
	await get_tree().create_timer(maxf(0.01, duration_sec), true, false, true).timeout
	_active_hit_stop_count = maxi(0, _active_hit_stop_count - 1)
	for sp: AnimatedSprite2D in paused_sprites:
		if is_instance_valid(sp):
			sp.speed_scale = 1.0


func spawn_floating_text(world_pos: Vector2, text_str: String, color: Color = Color.WHITE) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.position = world_pos + Vector2(-24.0, -56.0)
	lbl.z_index = 68
	lbl.modulate = color
	lbl.add_theme_constant_override(&"outline_size", 3)
	lbl.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
	add_child(lbl)
	_spawned_texts.append(lbl)
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(lbl, "position:y", lbl.position.y - 34.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.15)
		tw.finished.connect(func() -> void:
			_spawned_texts.erase(lbl)
			if is_instance_valid(lbl):
				lbl.queue_free()
		)
	return lbl


func get_pool_node_count(ptype: StringName) -> int:
	return (_particle_pools.get(ptype, []) as Array).size()


func get_spawned_text_count() -> int:
	return _spawned_texts.size()
