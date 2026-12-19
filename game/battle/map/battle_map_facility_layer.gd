class_name BattleMapFacilityLayer
extends RefCounted
## Helper for spawning and refreshing facility sprites and banners on BattleMapView.


static func spawn_facility_sprite(
		building_layer: Node2D,
		specs: Dictionary,
		spec_key: StringName,
		pos: Vector2,
		is_broken: bool
) -> void:
	if building_layer == null:
		return
	var spec: Dictionary = specs.get(spec_key, specs.get(&"Camp", {})) as Dictionary
	var tex_path: String = str(spec.get("path", ""))
	var tex := MapVisuals.texture(tex_path)
	if tex == null:
		# Keep the map position visible alongside the existing name and faction banner.
		push_warning("Missing map facility %s: %s" % [spec_key, tex_path])
		tex = UiIcons.get_icon(&"city")
		spec = {"scale": 1.0, "offset": Vector2.ZERO}
	if tex == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = true
	if bool(spec.get("linear_no_repeat", false)):
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	var sc: float = float(spec.get("scale", 0.92))
	sp.scale = Vector2(sc, sc)
	sp.position = pos + (spec.get("offset", Vector2(0.0, -4.0)) as Vector2)
	if is_broken:
		sp.modulate = Color(0.55, 0.5, 0.48)
	building_layer.add_child(sp)


static func refresh_facilities(
		map_view: BattleMapView,
		map_state: BattleMapState,
		specs: Dictionary,
		facility_names: Dictionary
) -> void:
	if map_view == null or map_view.building_layer == null:
		return
	for ch: Node in map_view.building_layer.get_children():
		ch.queue_free()
	facility_names.clear()
	if map_state == null:
		return
	var banners: Array[Dictionary] = []
	for fac: BattleMapState.FacilityInstance in map_state.get_all_facilities():
		var odd_r: Vector2i = HexMath.axial_to_odd_r(fac.hex)
		var pos: Vector2 = map_view.odd_r_to_pixel(odd_r)
		for fh: Vector2i in fac.get_footprint_hexes():
			var fcell: Vector2i = HexMath.axial_to_odd_r(fh)
			if map_view.is_in_bounds_odd_r(fcell):
				facility_names[fcell] = fac.display_name
		var spec_key: StringName = &"Camp_hostile" if (fac.facility_type == &"Camp" and fac.owner_faction_id != 1) else fac.facility_type
		spawn_facility_sprite(map_view.building_layer, specs, spec_key, pos, fac.max_hp > 0 and fac.building_hp <= 0)
		banners.append({
			"id": fac.facility_instance_id,
			"text": fac.display_name,
			"world_pos": pos,
			"tier": 1 if (fac.is_objective or fac.footprint_radius > 0) else 2,
			"stage_id": 0,
			"faction_id": fac.owner_faction_id,
		})
	if map_view.banner_layer != null:
		map_view.banner_layer.set_banners(banners)
