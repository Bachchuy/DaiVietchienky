class_name SeededRng
extends RefCounted
## Deterministic combat/scenario RNG wrapping Godot's native RandomNumberGenerator (GDD v4.0 §3.1).

var initial_seed: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_seed: int = 0) -> void:
	reset_seed(p_seed)


func reset_seed(p_seed: int) -> void:
	initial_seed = p_seed
	_rng.seed = p_seed


func get_state_str() -> String:
	return str(_rng.state)


func set_state_str(state_str: String) -> void:
	if not state_str.is_empty():
		_rng.state = state_str.to_int()


func randi_range(min_val: int, max_val: int) -> int:
	if max_val <= min_val:
		return min_val
	return _rng.randi_range(min_val, max_val)


func randf_range(min_val: float, max_val: float) -> float:
	return _rng.randf_range(min_val, max_val)


func randf() -> float:
	return _rng.randf()


func roll_percent(chance_pct: int) -> bool:
	if chance_pct <= 0:
		return false
	if chance_pct >= 100:
		return true
	return _rng.randi_range(1, 100) <= chance_pct


func clone_state() -> SeededRng:
	var copy := SeededRng.new(initial_seed)
	copy.set_state_str(get_state_str())
	return copy
