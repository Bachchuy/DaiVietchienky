class_name MapEdgeClouds
extends Sprite2D
## GC Rome-style billowing white/silver clouds framing the outer border of the playable map.

const SHADER_CODE := """shader_type canvas_item;
uniform vec4 play_rect = vec4(0.0, 0.0, 1024.0, 1024.0);
uniform float feather_px = 115.0;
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
	for (int k = 0; k < 4; k++) { v += a * vnoise(p); p *= 2.04; a *= 0.5; }
	return v;
}
void fragment() {
	vec2 d_min = world_pos - play_rect.xy;
	vec2 d_max = play_rect.zw - world_pos;
	float inside = min(min(d_min.x, d_min.y), min(d_max.x, d_max.y));
	if (inside > feather_px * 1.15) { discard; }

	vec2 q = world_pos / max(feather_px * 1.45, 80.0);
	float warp = fbm(q + vec2(3.1, 7.4));
	float puff = fbm(q * 1.85 + vec2(warp * 1.15, -warp * 0.85));
	float detail = fbm(q * 3.6 + vec2(9.2, 4.5));

	float edge_dist = inside + (puff - 0.5) * feather_px * 0.95 + (detail - 0.5) * feather_px * 0.35;
	float alpha = 1.0 - smoothstep(-feather_px * 0.12, feather_px * 0.95, edge_dist);

	vec3 shadow_col = vec3(0.68, 0.71, 0.72);
	vec3 mid_col = vec3(0.84, 0.86, 0.86);
	vec3 bright_col = vec3(0.95, 0.96, 0.95);
	vec3 col = mix(shadow_col, mid_col, smoothstep(0.25, 0.72, puff));
	col = mix(col, bright_col, smoothstep(0.55, 0.88, detail) * 0.65);

	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
"""


func _init() -> void:
	centered = false
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color.WHITE)
	texture = ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	material = mat
	visible = false


func clear_clouds() -> void:
	visible = false


func build(map_rect: Rect2, feather_px: float = 115.0, outward_pad: float = -1.0) -> void:
	if map_rect.size.x <= 0.0 or map_rect.size.y <= 0.0:
		clear_clouds()
		return
	var outer_pad: float = maxf(1800.0, map_rect.size.length() * 0.35)
	var full_rect: Rect2 = map_rect.grow(outer_pad)
	position = full_rect.position
	scale = full_rect.size

	var inner: Rect2 = map_rect.grow(outward_pad) if outward_pad >= 0.0 else map_rect.grow(-minf(feather_px * 0.25, minf(map_rect.size.x, map_rect.size.y) * 0.15))
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(&"play_rect", Vector4(inner.position.x, inner.position.y, inner.end.x, inner.end.y))
		mat.set_shader_parameter(&"feather_px", feather_px)
	visible = true
