class_name MapFogPainter
extends Sprite2D
## GC Rome-style soft dark Fog of War: continuous feathered shadow veil with zero hard hexagon edges.
## Encodes UNEXPLORED (0 -> dark), SHROUDED (1 -> dim), VISIBLE (2 -> clear) on a 2x1 odd-r staggered texture.

const SHADER_CODE := """shader_type canvas_item;
varying vec2 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int k = 0; k < 3; k++) { v += a * vnoise(p); p *= 2.05; a *= 0.5; }
	return v;
}
void fragment() {
	float raw = texture(TEXTURE, UV).a;
	if (raw <= 0.001) { discard; }
	float wisp = fbm(world_pos / 110.0);
	float mist = fbm(world_pos / 48.0 + vec2(5.2, 11.7));
	float shifted = clamp(raw + (wisp - 0.5) * 0.22 + (mist - 0.5) * 0.08, 0.0, 1.0);
	float fog = smoothstep(0.10, 0.92, shifted);
	vec3 dark_tint = mix(vec3(0.05, 0.07, 0.08), vec3(0.11, 0.13, 0.14), wisp * 0.65);
	COLOR = vec4(dark_tint, fog * 0.74);
}
"""


func _init() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	material = mat


func clear_fog() -> void:
	texture = null
	visible = false


static func _alpha_for_state(state: int) -> float:
	if state == BattleMapState.FogState.VISIBLE:
		return 0.0
	if state == BattleMapState.FogState.SHROUDED:
		return 0.48
	return 1.0


func build(cols: int, rows: int, fog_states: PackedByteArray, tile_size: Vector2, origin_px: Vector2) -> void:
	if cols <= 0 or rows <= 0 or fog_states.is_empty():
		clear_fog()
		return
	var img_w: int = cols * 2 + 2
	var img_h: int = rows + 2
	var img := Image.create(img_w, img_h, false, Image.FORMAT_RGBA8)
	for r: int in range(rows):
		var shift: int = r & 1
		for c: int in range(cols):
			var st: int = int(fog_states[r * cols + c]) if r * cols + c < fog_states.size() else 0
			var col := Color(0.0, 0.0, 0.0, _alpha_for_state(st))
			var px: int = 1 + c * 2 + shift
			img.set_pixel(px, r + 1, col)
			if px + 1 < img_w - 1:
				img.set_pixel(px + 1, r + 1, col)
		img.set_pixel(0, r + 1, img.get_pixel(1 + shift, r + 1))
		if shift == 1:
			img.set_pixel(1, r + 1, img.get_pixel(2, r + 1))
		img.set_pixel(img_w - 1, r + 1, img.get_pixel(img_w - 2, r + 1))
	for x: int in range(img_w):
		img.set_pixel(x, 0, img.get_pixel(x, 1))
		img.set_pixel(x, img_h - 1, img.get_pixel(x, img_h - 2))

	texture = ImageTexture.create_from_image(img)
	var row_h: float = tile_size.y * 0.75
	scale = Vector2(tile_size.x * 0.5, row_h)
	position = Vector2(origin_px.x - tile_size.x, origin_px.y - row_h * 1.5)
	visible = true
