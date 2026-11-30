shader_type canvas_item;

uniform vec4 faction_color : source_color = vec4(0.86, 0.22, 0.20, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.22;
uniform float acted_dim : hint_range(0.0, 1.0) = 0.0;
uniform float sharpen_amount : hint_range(0.0, 2.0) = 0.85;
uniform float flash_modifier : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 center = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c_n = texture(TEXTURE, UV + vec2(0.0, -px.y));
	vec4 c_s = texture(TEXTURE, UV + vec2(0.0, px.y));
	vec4 c_e = texture(TEXTURE, UV + vec2(px.x, 0.0));
	vec4 c_w = texture(TEXTURE, UV + vec2(-px.x, 0.0));
	float w_sum = c_n.a + c_s.a + c_e.a + c_w.a;
	vec3 sharp_rgb = center.rgb;
	if (w_sum > 0.01) {
		vec3 avg = (c_n.rgb * c_n.a + c_s.rgb * c_s.a + c_e.rgb * c_e.a + c_w.rgb * c_w.a) / w_sum;
		sharp_rgb = clamp(center.rgb + (center.rgb - avg) * sharpen_amount, vec3(0.0), vec3(1.0));
	}

	vec4 tex_color = vec4(sharp_rgb, center.a) * COLOR;
	vec3 rgb = mix(tex_color.rgb, tex_color.rgb * faction_color.rgb * 1.45, clamp(tint_strength, 0.0, 1.0));
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(rgb, vec3(lum * 0.65), clamp(acted_dim, 0.0, 1.0));
	rgb = mix(rgb, flash_color.rgb, clamp(flash_modifier, 0.0, 1.0));
	COLOR = vec4(rgb, tex_color.a);
}
