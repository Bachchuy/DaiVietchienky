# Asset specification and repository audit

Status: PROPOSAL — review before implementation. Audit date: 2026-11-21.
Branch: `experiment/gpt-asset-pipeline`. Scope: documentation and manifest template only.

## Evidence and current architecture

| Area | Observed implementation | Implication |
|---|---|---|
| Engine | `project.godot`: desktop/mobile `gl_compatibility`, viewport 1280×720, canvas_items/expand; features string says Mobile | Renderer settings are authoritative. Wrapper and executed test identify 4.7.2 stable. No renderer change required. |
| Scene | `game/battle/battle.tscn`: BattleSession, BattleMap, Camera2D, input FSM, HUD | Preserve Data → Sim → Session → Presentation boundaries. |
| Map | `game/battle/map/battle_map.tscn` instances stage scene; GroundLayer/StructureLayer are TileMapLayer | Keep editor-authored TileSet and stage resources. No custom replacement renderer. |
| Stage | `data/stages/10101_bach_dang/stage_10101_map.tscn`: root scale (2,2), background enabled, tile opacity 0 | Newly assigned tile art would currently be invisible. Existing background is user work, not to be overwritten. |
| TileSet | `assets_clean/hexcrown/tiles/hexcrown_hex_tileset.tres`: hex shape 3, implicit layout/axis defaults 0, tile_size 32×22, texture regions 32×32, origin (0,-4) | Current world footprint is 64×44; texture canvas occupies 64×64 before camera zoom. |
| Coordinates | `sim/rules/hex_math.gd`: odd_r ↔ axial, implicit cube s=-q-r; `BattleMap` uses TileMapLayer map_to_local/local_to_map | Active grid picking is based on cells, not image alpha or decorative walls. |
| Overlay | `hex_overlay_layer.gd`: polygon from scaled cell size; BattleMap builds centers from ground | Intended face polygon and active hit-test share geometry. Existing artwork alignment was not visually inspected. |
| Units | `unit_view.gd`, `.tscn`: Sprite2D, AnimationPlayer, components, strategic tokens; troop.sprite_sheet overrides fallback path | Existing insertion point for art; unit_scene field exists but map spawner currently instantiates its shared UnitView scene. |
| Animation | `unit_animator_component.gd`: 32px cells, filename-dependent rows, nearest filter, scales 1.2 or 1.5, offset (0,-9.5) | A static 128px sprite would become a 4×4 sheet. Explicit static mode/visual metadata needed later. |
| Ordering | Buildings z24, units z36, effects z44; Y-sort enabled within building/unit groups; structure layer z2 | Y-sort does not interleave different z groups. Tall props cannot be assumed to occlude units naturally. |
| Camera | `battle_camera_controller.gd`: zoom 0.5–1.2; strategic tokens below 0.65 | Validate at three zoom levels; source scale and camera zoom are separate. |
| Factions | UnitView: IDs 1 red, 2 blue, 3 green; gray neutral | Preserve faction IDs. Fort sprite selection currently uses red for owner>=2, blue otherwise: conflicts with target unit colors. |
| Portraits | `data/defs/general_def.gd` exports portrait Texture2D | Use existing resource hook after approval; inspect portrait consumer before integration. |
| Imports | Existing ground PNG: lossless mode 0, no mipmaps, fix_alpha_border true, premult_alpha false | Existing pixel-art settings are not automatically the painted-art policy. |
| Provenance | ASSETS.md records temporary HexCrown assets and GPLv3 shader code | New art does not clear existing dependencies. Do not copy them into new pipeline or master references. No license clearance is claimed. |
| Export | Web and Android presets use all_resources; exclude Assets/tests/.ai/docs | New source and intermediate folders need exclusion before export. Do not rely on filenames alone. |

Inventory read from filenames and PNG IHDR metadata, without opening pictures: assets_clean contains 33 PNGs, 1 WebP, 4 SVGs, 5 shaders and audio. Ground atlas 384×384; map_elements 128×160; spear sheet 224×192 (7×6 at 32px); other sheets have varying grids; buildings include 128×192 through 320×256 and 192×320; emblems 128×128. This is not pixel/alpha/visual QA.

Relevant existing tooling: `tools/build_stage_10101_map.gd` rewrites the stage scene and resource link; do not run during audit. `tools/convert_json_to_tres.gd` is data conversion, not an image processor. `AssetIpAuditor` checks exact-case paths and ASSETS.md registration, not legal clearance. No dedicated image pipeline exists under tools at audit time.

Existing tests include hex math/navigation, map view, camera, UnitView, release/export/performance. Map tests hard-code current TileSet path, 32×22 size, (0,-4) origin and atlas coordinates. Changing these requires scoped test updates, not removal of assertions. The read GDD sections describe the same odd_r/axial contract and editor-first presentation; source code above records actual implementation, including later background changes.

## Geometry contract

Pointy-top only: vertical top/bottom vertices and vertical left/right edges. This is a vertically compressed hex, not a regular hex in screen space.

For world face W=64, H=44, vertices relative to center are:
`(0,-22), (32,-11), (32,11), (0,22), (-32,11), (-32,-11)`.
Center spacing is 64 horizontally and 33 vertically, with odd rows shifted +32. Given center origin C0:
`C(col,row)=C0+(64*(col+0.5*(row&1)),33*row)`.
Always obtain C0 and transformed centers from map_to_local, not a guessed half-cell offset.

Conversion remains `q=col-(row-(row&1))/2`, `r=row`; inverse `col=q+(r-(r&1))/2`. Cube is `(q,-q-r,r)`. Current conversion is correct for odd_r. Headless hex tests passed; active TileMap edge picking still needs the proposed integration test.

HexMath's standalone world conversion uses a regular hex radius 48: width ≈83.14, height 96, row stride 72. It is a fallback, NOT the active 64×44 projection. Do not use it to position new art when a TileMap exists. Anisotropic scaling cannot be represented by changing that radius alone.

### Source canvas versus logical face

Normalized terrain artifact: 128×128 RGBA. The word source in the requested 128×128 specification means normalized production source; immutable ChatGPT download may have any dimensions.

Continuous pixel-edge face polygon: `(64,0),(128,22),(128,66),(64,88),(0,66),(0,22)`. Rasterize using pixel-center sampling; rows 0..87 cover its 88px bounding height. At effective scale 0.5: face 64×44, canvas 64×64, pivot source (64,44), canvas top relative to cell center -22, bottom +42. Extra canvas below face is 20 world pixels; it does not enlarge hit-testing or navigation.

**Conflict:** assigning the entire side wall to y=88..127 cannot produce an attached hex extrusion. The lower sloping face edges start at y=66. A wall must follow that lower contour, occupying some pixels alongside the face's lower half as well as below y=88. A rectangular bottom strip would leave gaps. Recommend separate optional wall layer, 40px extrusion maximum, ground mask independent. Use no walls on interior water/ground cells; walls are boundary/cliff dressing, never a raised block under every river tile. The 40px reserve is a maximum, not compulsory visible thickness.

For a centered Sprite2D, desired offset is `canvas_center - pivot = (0,20)` at source scale. For a TileSet texture origin, use Godot's opposite positioning convention: proposed `(0,-20)` for the 128px canvas, subject to preview verification. Existing `(0,-4)` is NOT proof of alignment with a new strict face mask (ideal analogous offset would differ). Do not copy it blindly.

## Decisions proposed for review

1. Retain sim IDs, odd_r storage, axial rules, TileMapLayer and Session architecture.
2. Produce 128px normalized terrain at effective world scale 0.5. First use an isolated preview TileSet: tile_size 128×88, region 128×128, preview root scale 0.5; explicitly set hex/stacked/horizontal. It yields the same world footprint as 32×22 ×2. Do NOT set tile_size to 128×128.
3. Do not swap that preview TileSet into the current ×2 stage. That would make the world grid four times larger. Future high-resolution integration must migrate stage-local marker positions and background transforms by ×4 when root changes from ×2 to ×0.5; stored odd_r coordinates stay unchanged. Review camera bounds, overlays, all stage scenes and resource mappings before this migration.
4. Lower-risk alternative: preserve current 32×22 grid and ×2 stage, downsample runtime tiles to 32×32. This preserves geometry but sacrifices painted detail. Keep 128px masters either way. User must choose before integration; high-resolution isolated preview is recommended first.
5. Static painted units need explicit frame mode, pivot and scale metadata, with hframes=vframes=1 and Tween-only motion. Preserve current animated mode for old assets. No filename guessing for new art.
6. Props remain separate exported sprites/atlas regions, with ground anchor and visual offset metadata; no tree or stake baked into terrain texture. Current StructureLayer is independent of ground but still cell-bound; arbitrary positioning needs a preview prop node container and later approved scene integration.
7. Use baked red/blue accents for MVP and avoid running the existing hue-replacement shader on painted textures. Existing shader also alters dark reds; simply replacing PNGs is unsafe. Future faction masks are optional, not MVP.
8. New namespace: `assets_clean/gpt_bach_dang/`. Never create lowercase `assets/`: Windows aliases it with existing excluded `Assets/`. See catalog for proposed directories.

## Implementation proposal (not implemented)

| Step | Scope | Acceptance |
|---|---|---|
| A | `tools/asset_pipeline/`: pinned Python/Pillow, TOML input, deterministic crop/resample/mask/pack | Identical source bytes + manifest + dependency lock produce identical PNG hashes and stable records; refuse overwrite of sources or outputs unless a new revision path is used. |
| B | PNG validator | Decode actual bytes, verify PNG signature/mode/size/alpha, safe paths, unique IDs, hash/provenance, pivot bounds, atlas dimensions, no unexpected empty images; nonzero exit on error. |
| C | Geometric masks | Exact polygon above, fixed supersampling and downsample kernel, alpha=0 outside allowed coverage; face mask separate from walls/props. No stochastic background removal or automatic claim of historical accuracy. |
| D | Deterministic atlas | Sort by stable asset ID; fixed shelf packing with no rotation; 4px gutter each side, dimensions <=2048; emit region rectangles/pivots/hashes. Six terrain cells plus three independently addressable props in terrain_bach_dang.png. |
| E | `tests/assets/` preview scene + tests | Tile centers/edges/odd rows, all nine semantic IDs, hit-testing, props, static four units, fort, portraits, camera zoom and backgrounds; no production scene replacement. |
| F | Web/Android measurements | Baseline and new asset profile on named devices/builds; see QA checklist. 60 FPS is a target, not an audit result. |

Processing order: freeze raw download + provenance → human-approved crop/segmentation coordinates or reviewed alpha → normalize sRGB RGBA → premultiplied-alpha resampling → unpremultiply → deterministic geometry mask → alpha-border RGB dilation → separate files → atlas → validation → Godot import → visual/hardware QA. Record every crop and scale; never infer a lost face/weapon from missing pixels. Reject and regenerate instead.

Gutters: extrude edge RGBA into padding beyond each region for atlas sampling; dilate edge RGB into alpha-zero interior pixels without turning transparency opaque. Regions exclude gutters. Do not trim cell canvases or change pivots. Initial painted import: lossless RGBA, linear filtering, repeat disabled, straight alpha, mipmaps off. Test zoom 0.5 for shimmer; if mipmaps are required, repack with mip-aware larger padding and retest—4px is not sufficient for arbitrary deep mip chains. Do not modify existing pixel imports.

Future runtime metadata should use typed Resource/.tres; TOML is offline authoring only. No new runtime JSON. Proposed CLI: `python -m tools.asset_pipeline validate --manifest <toml>` and `build --manifest <toml> --output <new_revision>`; these commands do not exist yet.

## Risks and approval boundary

- Approve high-resolution preview first; choose migration vs compatibility downsample before changing production TileSet/stage transforms.
- Approve replacing background mode in an experimental scene; current user background stays preserved.
- Approve lower-contour walls instead of an unattached bottom strip.
- Approve `dn_lau_thuyen` → 40902 (flagship), not 40901 (heavy warship); no unit abilities change.
- Approve future static visual mode, baked faction colors and limited occlusion, or separately scope shared Y-sort changes.
- Existing GPL-marked shaders/assets require a separate provenance/replacement decision before any claim of an original-only release. No legal conclusion or new code copying in this audit.
- Device models, browser versions and actual performance limits are not yet specified; hardware acceptance is pending.

## Audit validation and preservation

Ran `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=hex`: Godot 4.7.2, 10/10 passed, 4851 assertions, exit 0. Startup reported failure writing user://logs/godot.log; result captured from stdout. These tests cover hex math/navigation only, not painted art, TileMap edge alignment, rendering or device FPS. No full suite, export, screenshot or new asset validation was run.

Pre-existing work preserved: modified ASSETS.md, stage_10101_map.tscn, stage_map_tool.gd and untracked assets_clean/maps/. No task/gate marked complete, no commit/merge, no image generated, no original artwork overwritten. No read of external HexCrown repository or excluded GDD compilation.

Technical reference: [Godot TileSet API](https://docs.godotengine.org/en/stable/classes/class_tileset.html), accessed 2026-11-21; local engine tests remain the version-specific authority. TileSet separates logical tile size from atlas texture regions and identifies tiles by source/coordinate/alternative.
