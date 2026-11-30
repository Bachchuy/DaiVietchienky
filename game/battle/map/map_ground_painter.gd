class_name MapGroundPainter
extends Sprite2D
## EasyTech / GC Rome style painted ground combined with 3-pass smoothed DEM Elevation
## and clean color-shifted NW Directional Hillshade (gl_compatibility safe).

const ROW_COLORS: Array[Color] = [
	Color8(116, 130, 74, 0),    # 0 plains
	Color8(92, 114, 66, 0),     # 1 forest floor (calm moss, never black)
	Color8(124, 124, 78, 0),    # 2 hills
	Color8(89, 112, 82, 0),     # 3 swamp / mangrove
	Color8(116, 148, 146, 255), # 4 shallow river / lake
	Color8(88, 120, 124, 255),  # 5 deep water
	Color8(122, 120, 86, 0),    # 6 fort pad
	Color8(118, 124, 78, 0),    # 7 road / port
	Color8(104, 136, 136, 255), # 8 staked water
	Color8(120, 134, 76, 0),    # 9 paddy plains
	Color8(116, 115, 80, 0),    # 10 mountain
	Color8(106, 138, 138, 255), # 11 coastal water
	Color8(110, 114, 90, 0),    # 12 foreign land fallback
	Color8(114, 114, 82, 0),    # 13 high mountain ridge
]

const SHADER_CODE := """shader_type canvas_item;
uniform sampler2D relief_tex : filter_linear, repeat_disable;
uniform vec2 texel_step = vec2(0.0029, 0.0020);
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
	for (int k = 0; k < 4; k++) { v += a * vnoise(p); p *= 2.07; a *= 0.5; }
	return v;
}
void fragment() {
	vec4 d = texture(TEXTURE, UV);
	vec4 rel = texture(relief_tex, UV);
	float elev = rel.r;
	float rugged = rel.g;
	float moist = rel.b;

	float n_macro = fbm(world_pos / 420.0);
	float n_brush = fbm(world_pos / 135.0 + vec2(7.3, 19.1));
	float n_mid = vnoise(world_pos / 46.0);
	float grain = (vnoise(world_pos / 16.0) - 0.5) * 0.022;

	float h_l = texture(relief_tex, UV - vec2(texel_step.x, 0.0)).r;
	float h_r = texture(relief_tex, UV + vec2(texel_step.x, 0.0)).r;
	float h_u = texture(relief_tex, UV - vec2(0.0, texel_step.y)).r;
	float h_d = texture(relief_tex, UV + vec2(0.0, texel_step.y)).r;
	float m0 = fbm(world_pos / 210.0);
	float mx = fbm((world_pos + vec2(12.0, 0.0)) / 210.0);
	float my = fbm((world_pos + vec2(0.0, 12.0)) / 210.0);
	float gx = (h_l - h_r) * 2.6 + (m0 - mx) * (0.14 + 0.45 * rugged);
	float gy = (h_u - h_d) * 2.6 + (m0 - my) * (0.14 + 0.45 * rugged);
	float hillshade = clamp((gx * 0.72 + gy * 0.69) * 0.45, -0.15, 0.13);

	float w = smoothstep(0.43, 0.57, d.a + (n_mid - 0.5) * 0.18);
	vec3 ochre = vec3(0.55, 0.53, 0.34);
	vec3 moss = vec3(0.35, 0.44, 0.25);

	vec3 land = d.rgb * (0.95 + 0.08 * n_macro + 0.05 * elev);
	land = mix(land, ochre, smoothstep(0.50, 0.86, n_macro) * (0.12 + 0.08 * elev));
	land = mix(land, moss, smoothstep(0.48, 0.84, n_brush) * (0.08 + 0.12 * moist));

	float sh = max(0.0, -hillshade) / 0.15;
	float lt = max(0.0, hillshade) / 0.13;
	land *= mix(vec3(1.0), vec3(0.79, 0.83, 0.80), sh);
	land *= mix(vec3(1.0), vec3(1.12, 1.10, 1.03), lt);
	land += vec3(grain + (n_mid - 0.5) * 0.014);

	vec3 water = d.rgb * (0.95 + 0.08 * n_macro) + vec3(grain * 0.35);
	COLOR = vec4(clamp(mix(land, water, w), 0.0, 1.0), 1.0);
}
"""

var _shader_mat: ShaderMaterial = null


func _init() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sh := Shader.new()
	sh.code = SHADER_CODE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	material = _shader_mat


static func _landform_biome_color(lf: int, fallback: Color) -> Color:
	match lf:
		WorldMapDef.Landform.ALLUVIAL_PLAIN:
			return fallback.lerp(Color(0.46, 0.52, 0.30, fallback.a), 0.55)
		WorldMapDef.Landform.WETLAND_MANGROVE:
			return Color(0.35, 0.44, 0.32, fallback.a)
		WorldMapDef.Landform.BAMBOO_WOODLAND:
			return Color(0.36, 0.45, 0.26, fallback.a)
		WorldMapDef.Landform.MIDLAND_BOWL_HILL:
			return Color(0.49, 0.49, 0.31, fallback.a)
		WorldMapDef.Landform.VALLEY_CORRIDOR:
			return Color(0.42, 0.50, 0.28, fallback.a)
		WorldMapDef.Landform.PLATEAU_TOP:
			return Color(0.52, 0.51, 0.34, fallback.a)
		WorldMapDef.Landform.PLATEAU_ESCARPMENT:
			return Color(0.45, 0.43, 0.30, fallback.a)
		WorldMapDef.Landform.KARST_LIMESTONE:
			return Color(0.44, 0.48, 0.36, fallback.a)
		WorldMapDef.Landform.MOUNTAIN_SLOPE:
			return Color(0.40, 0.46, 0.29, fallback.a)
		WorldMapDef.Landform.MOUNTAIN_RIDGE:
			return Color(0.45, 0.45, 0.32, fallback.a)
		_:
			return fallback


static func _relief_for_cell(vr: int, lf: int, elev01: float) -> Color:
	var rugged: float = 0.12
	var moist: float = 0.38
	if lf > 0:
		match lf:
			WorldMapDef.Landform.ALLUVIAL_PLAIN:
				rugged = 0.05; moist = 0.40
			WorldMapDef.Landform.WETLAND_MANGROVE:
				rugged = 0.06; moist = 0.85
			WorldMapDef.Landform.BAMBOO_WOODLAND:
				rugged = 0.16; moist = 0.72
			WorldMapDef.Landform.MIDLAND_BOWL_HILL:
				rugged = 0.38; moist = 0.40
			WorldMapDef.Landform.VALLEY_CORRIDOR:
				rugged = 0.12; moist = 0.68
			WorldMapDef.Landform.PLATEAU_TOP:
				rugged = 0.08; moist = 0.24
			WorldMapDef.Landform.PLATEAU_ESCARPMENT:
				rugged = 0.75; moist = 0.32
			WorldMapDef.Landform.KARST_LIMESTONE:
				rugged = 0.72; moist = 0.36
			WorldMapDef.Landform.MOUNTAIN_SLOPE:
				rugged = 0.52; moist = 0.56
			WorldMapDef.Landform.MOUNTAIN_RIDGE:
				rugged = 0.78; moist = 0.28
	else:
		match vr:
			4, 5, 8, 11:
				rugged = 0.0; moist = 1.0
			1:
				rugged = 0.18; moist = 0.72
			2:
				rugged = 0.42; moist = 0.38
			10:
				rugged = 0.68; moist = 0.32
			13:
				rugged = 0.82; moist = 0.24
	if vr == 13:
		rugged = maxf(rugged, 0.80)
	return Color(clampf(elev01, 0.0, 1.0), rugged, moist, 0.0)


static func _fallback_elev(vr: int) -> float:
	match vr:
		4, 5, 8, 11: return 0.0
		13: return 0.86
		10: return 0.65
		2: return 0.44
		1: return 0.18
		_: return 0.10


static func _smooth_land_elevation(src: PackedFloat32Array, cols: int, rows: int, passes: int) -> PackedFloat32Array:
	var cur: PackedFloat32Array = src.duplicate()
	var nxt := PackedFloat32Array()
	nxt.resize(cols * rows)
	for _p: int in range(passes):
		for r: int in range(rows):
			for c: int in range(cols):
				var idx: int = r * cols + c
				var center_e: float = cur[idx]
				if center_e <= 0.001:
					nxt[idx] = 0.0
					continue
				var acc: float = center_e * 2.0
				var wsum: float = 2.0
				for dr: int in range(-1, 2):
					for dc: int in range(-1, 2):
						if dr == 0 and dc == 0:
							continue
						var nc: int = c + dc
						var nr: int = r + dr
						if nc >= 0 and nc < cols and nr >= 0 and nr < rows:
							acc += cur[nr * cols + nc]
							wsum += 1.0
				nxt[idx] = acc / wsum
		cur = nxt.duplicate()
	return cur


static func _write_doubled_hex(img: Image, img_w: int, cols: int, rows: int, cells: Array[Color]) -> void:
	for r: int in range(rows):
		var shift: int = r & 1
		for c: int in range(cols):
			var col: Color = cells[r * cols + c]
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
		img.set_pixel(x, rows + 1, img.get_pixel(x, rows))


## visual_rows: one byte per cell (row-major, cols*rows). origin_px: pixel centre of cell (0, 0).
func build(
		cols: int,
		rows: int,
		visual_rows: PackedByteArray,
		tile_size: Vector2,
		origin_px: Vector2,
		elevation_u8: PackedByteArray = PackedByteArray(),
		landform_grid: PackedByteArray = PackedByteArray(),
		region_grid: PackedByteArray = PackedByteArray()
) -> void:
	if cols <= 0 or rows <= 0:
		texture = null
		return
	var total: int = cols * rows
	var raw_elev := PackedFloat32Array()
	raw_elev.resize(total)
	for idx: int in range(total):
		var vr: int = int(visual_rows[idx]) if idx < visual_rows.size() else 0
		raw_elev[idx] = float(elevation_u8[idx]) / 255.0 if idx < elevation_u8.size() else _fallback_elev(vr)

	var smooth_elev: PackedFloat32Array = _smooth_land_elevation(raw_elev, cols, rows, 3)

	var albedo_cells: Array[Color] = []
	var relief_cells: Array[Color] = []
	albedo_cells.resize(total)
	relief_cells.resize(total)
	for idx: int in range(total):
		var vr: int = int(visual_rows[idx]) if idx < visual_rows.size() else 0
		var base_col: Color = ROW_COLORS[clampi(vr, 0, ROW_COLORS.size() - 1)]
		var lf: int = int(landform_grid[idx]) if idx < landform_grid.size() else 0
		if base_col.a < 0.5:
			if lf > 0:
				base_col = _landform_biome_color(lf, base_col)
			if vr == 13:
				base_col = base_col.lerp(ROW_COLORS[13], 0.45)
			var reg: int = int(region_grid[idx]) if idx < region_grid.size() else 0
			if reg == 1:
				base_col = base_col.lerp(Color(0.44, 0.45, 0.36, base_col.a), 0.14)
		albedo_cells[idx] = base_col
		relief_cells[idx] = _relief_for_cell(vr, lf, smooth_elev[idx])

	var img_w: int = cols * 2 + 2
	var img_h: int = rows + 2
	var img := Image.create(img_w, img_h, false, Image.FORMAT_RGBA8)
	var rel_img := Image.create(img_w, img_h, false, Image.FORMAT_RGBA8)
	_write_doubled_hex(img, img_w, cols, rows, albedo_cells)
	_write_doubled_hex(rel_img, img_w, cols, rows, relief_cells)

	texture = ImageTexture.create_from_image(img)
	var rel_tex := ImageTexture.create_from_image(rel_img)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter(&"relief_tex", rel_tex)
		_shader_mat.set_shader_parameter(&"texel_step", Vector2(1.0 / float(img_w), 1.0 / float(img_h)))

	var row_h: float = tile_size.y * 0.75
	scale = Vector2(tile_size.x * 0.5, row_h)
	position = Vector2(origin_px.x - tile_size.x, origin_px.y - row_h * 1.5)
