# Asset QA and acceptance plan

Status: all new-art checks PENDING. Existing hex baseline: 10/10 tests, 4851 assertions passed on 2026-11-21; startup log-write error recorded in asset_spec.md. No painted assets exist yet.

## Automated processor checks (future)

- [ ] Resolve safe paths inside the approved namespace; reject source/output aliasing, traversal, duplicate IDs, case mismatch and overwrites. Hash raw downloads before and after processing.
- [ ] Decode actual PNG data, verify full image integrity, RGBA8 and expected dimensions; reject palette/JPEG files merely renamed PNG.
- [ ] Check nonempty alpha, expected transparent margins, no clipped foreground at protected margins; report bounding box and opaque/partial/zero alpha counts. Transparent RGB dilation is allowed, opaque checkerboard is not.
- [ ] Terrain uses exact 128×88 pointy-top face mask in 128×128 canvas; alpha outside approved mask coverage is zero. Wall mask checked separately. Full opaque coverage inside face except deterministic antialiased boundary.
- [ ] Validate nine semantic terrain entries despite six unique base textures; ID 6/7/8 remain distinct; verify source/atlas/alternative/custom-data mappings.
- [ ] Pivot and bounding-box metadata match canvas; normalization never changes unit identity or chops mast/spear/feet.
- [ ] Atlas <=2048×2048, no overlapping occupied rectangles, gutters present, UV rectangles exclude padding, deterministic pack order, no rotation, region pixels equal standalone exports.
- [ ] Rebuild twice using pinned environment; compare output SHA-256, metadata and stable ordering. Reports keep timestamps separate from content-addressed build outputs.
- [ ] Manifest provenance fields filled; unresolved source/license/reference approval blocks release, not merely a warning.

## Human visual and historical checks

- [ ] All 16 requested generated subjects share master palette/light/projection (six terrain, three props, four units, fort, two portraits).
- [ ] Units/ships face RIGHT; meaningful bow, weapon silhouette and commander identity match catalog.
- [ ] Inspect on white, black, gray and checkerboard: no bright fringe, background remnant, opaque checkerboard or disconnected wall strip.
- [ ] Inspect at actual game size/zoom, not only enlarged source. Distinguish units and terrain in grayscale; team accent is supplemented by UI/silhouette.
- [ ] Historical reconstruction labels retained; no modern flags, firearms, cannons, fantasy gear or unverified claim of exact likeness.
- [ ] Tree, stakes and port can be moved independently; no baked duplicates; water remains continuous across adjacent cells.

## Godot preview checks (future)

- [ ] Preview scene is isolated from production map/session data and opens in editor. Explicit TileSet hex/stacked/horizontal; no implicit rotation to flat-top.
- [ ] Check rows 0,1,2 and negative coordinates: odd rows shift right by half width; each of six neighbors is at distance one after odd_r→axial conversion.
- [ ] Verify map_to_local→world→local_to_map for every test cell, with translated/scaled parent. Sample each edge just inside/outside; define deterministic boundary tie behavior.
- [ ] Overlay polygon, visible face and hit-test agree at camera zoom 0.5,1.0,1.2. Clicking decorative walls does not pretend walls are part of owning cell; document neighboring-cell selection policy.
- [ ] Source pivot (64,44) lands on terrain center. No half-pixel vertical bias or gaps between faces; verify texture_origin sign in the actual engine.
- [ ] Static unit hframes/vframes=1; all four units visible; move/attack/hurt/death Tween finishes correctly; no fabricated sheet frames. HUD/status anchors remain readable.
- [ ] LOD switches around 0.65 without disappearing units. Fort color is consistent with owning faction. Tall props do not hide selectable units under the approved ordering policy.
- [ ] Background on/off variants are separate preview cases; preserve existing background scene. Tide stakes appear once, not both procedural overlay and prop duplication.
- [ ] Current gameplay tests after future integration: hex,map_state,map_view,unit_view,camera; complete suite at task closure. Stress + F5 checklist only for major integration/gate closure.

Suggested future command: `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=hex,map_state,map_view,unit_view,camera`. It is not a claim this command was run in the audit.

## Future animation support

7 columns ×6 rows, uniform explicitly declared cell size. Rows: 0 idle, 1 walk, 2 EMPTY, 3 attack, 4 hurt, 5 death. Empty row must remain entirely transparent and is never playable. Record per-state actual frame indices/count/FPS/loop flags; do not assume all seven slots are occupied. Validate alignment using declared ground/contact pivot and review limb/weapon continuity. Reject missing frames; never synthesize invented actions from static art.

## Performance and exports (future, not measured)

Record build hash, Godot/export-template version, device CPU/GPU/RAM, OS/browser, viewport/render scale, asset hashes and warm/cold cache state. Select an actual low/mid-range Android device and a representative Web laptop before acceptance.

Compare baseline/current assets and candidate assets using same stage/seed/camera route: 12×10 current stage, then 30×30 with 44 units matching existing stress scenario. Add dense props, combat effects, pan/zoom/LOD and portrait UI. Run 30 seconds warm-up, then three 120-second captures; Android also 10-minute soak for thermal throttling. Separate AI-turn CPU spikes from render frames.

Target sustained 60 FPS at agreed resolution; report median/p95/p99 frame time, frames >16.67ms and >33.3ms, draw calls, CPU/GPU time when available, texture/RAM peak, cold download size/start time. Headless simulation tests cannot certify GPU/browser FPS. Use an initial p95 <=16.67ms goal and explicitly review exceptions/hitches rather than hiding averages.

RGBA8 2048² atlas costs 16 MiB base GPU texture storage (about 21.33 MiB with full mip chain), independent of small PNG disk size. Count all loaded atlases/portraits and export resources. Set final memory budget from named target hardware; atlas size alone does not guarantee batching or performance.

- [ ] Web export runs in a real browser with correct input, alpha and resource case; Android export installs and survives suspend/resume.
- [ ] Raw source downloads, preview resources and tools excluded from release; inspect package contents because presets currently export all_resources.
- [ ] No release claim until provenance, visual QA and device results are recorded independently.

F5 checklist after future implementation: (1) preview adjacent tiles/props at three zooms and click edges; (2) move four static units and check facing/anchors/LOD; (3) load an experimental battle and verify tide/fort/background without changing the original stage.
