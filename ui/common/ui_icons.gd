class_name UiIcons
extends RefCounted
## Centralized loader and button helper for the unified 36-icon Dai Viet UI atlas.

const ICONS_DIR := "res://assets_clean/daiviet/ui/icons/"

const ALL_KEYS: Array[StringName] = [
	&"sword", &"shield", &"boots", &"bow", &"eye", &"coin",
	&"food", &"tech", &"mana", &"hourglass", &"scroll", &"city",
	&"reinforce", &"plunder", &"tactic", &"skill", &"undo", &"wait",
	&"next_unit", &"end_turn", &"pause", &"fast_ai", &"settings", &"audio",
	&"codex", &"court", &"map", &"lock", &"star", &"gift",
	&"trophy", &"close", &"back", &"info", &"bag", &"market",
	&"general",
]

static var _cache: Dictionary = {}


static func get_icon(key: StringName) -> Texture2D:
	if _cache.has(key):
		return _cache[key] as Texture2D
	var path: String = "%sic_%s.tres" % [ICONS_DIR, String(key)]
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D if ResourceLoader.exists(path) else null
	if tex != null:
		_cache[key] = tex
	return tex


static func set_button_icon(btn: Button, key: StringName, max_width: int = 22) -> void:
	if btn == null:
		return
	var tex: Texture2D = get_icon(key)
	if tex != null:
		btn.icon = tex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", max_width)
