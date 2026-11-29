# ChatGPT Images handoff — bach-dang-painted-v1

Status: prompts only; no image generation performed. Copy one complete block per request. Attach frozen MASTER-STYLE-v1 references once approved; the first plains/spearman requests can establish them. For later boat requests attach the approved Mông Đồng reference as well. Record exact prompt, reference file/hash and generation date in the manifest.

Dimensions, transparency, exact hex shape and frame alignment are **not guaranteed by generation**. Code will enforce output canvas and mask geometry; a human must approve segmentation, framing and historical plausibility. Request large clean original images and preserve their downloaded bytes. No generated contact sheet is used as a runtime atlas.

Six terrain prompts deliberately request material fields, not pre-cut blocks. Code cuts a pointy-top polygon with vertices (64,0),(128,22),(128,66),(64,88),(0,66),(0,22) into a normalized 128×128 canvas. Independently generate three props. The eventual terrain_bach_dang.png is packed by code, never drawn as a nine-cell sheet by the model.

## 01 — Plains material / first terrain style anchor

```text
Create ONE original hand-painted 2D terrain material for a historical turn-based strategy game set at Bach Dang, Dai Viet, 1288. Render a full square field of subdued olive grass, warm silty earth and small irregular bare patches. Use an elevated orthographic strategy-map impression, soft daylight from screen upper-left, warm highlights, cool shadows, broad readable shapes and restrained painterly texture. Palette: earth #76684B and #A58C60, foliage #425B43 and #6B8050. Keep contrast low enough for a soldier to read above it at a tiny game scale. Distribute detail evenly; no dominant central object, perspective horizon, vignette, cast shadow or dark outline around the field. Keep opposite edges visually compatible for repeated neighboring cells. This will be cut into compressed POINTY-TOP hexagonal faces by code later; do not draw a hex border, tile pedestal, bevel or side wall. No trees, buildings, roads, people, flags, text, labels, logos or watermarks. Produce one material only, not an atlas, sprite sheet or mockup. If approved project style references are attached, match their palette and brush handling without copying their subject. Exact output size and geometry will be normalized separately.
```

## 02 — Forest floor material

```text
Create ONE original hand-painted 2D forest-floor material for the same Bach Dang 1288 historical strategy game. Match attached approved project style references: elevated orthographic map impression, soft upper-left daylight, broad quiet shapes, restrained brushwork, warm highlights and cool shadows. Fill a square with muted dark olive soil, soft leaf litter, sparse low grass and small root traces in #425B43, #6B8050 and #76684B. Keep the ground readable at small scale and the texture evenly distributed, with compatible edge colors. Forest trees will be separate movable sprites: include NO tree trunks, canopies, tall shrubs, people or structures. No perspective horizon, vignette, border, pedestal, side wall, labels or watermark. Do not draw a hex shape; a deterministic processor will cut the pointy-top footprint. One full material field only, no collage, grid, atlas or animation frames. Exact dimensions are handled after generation.
```

## 03 — Hills material

```text
Create ONE original hand-painted 2D low-hills ground material for a strategy game at Bach Dang, Dai Viet, 1288. Match the approved project references in palette and restrained brushwork. Use elevated orthographic map projection and soft screen-upper-left light. Show subdued grassy rises and weathered earth with a few broad exposed stone patches, earth #A58C60 and #76684B with olive #6B8050. Suggest low relief through gentle value changes, not a tall mountain or a separate central object. Keep a quiet traversable center and compatible colors near every edge. Fill the square with material. No trees, houses, mountains with snowy peaks, figures, road network or dramatic cast shadows. No perspective horizon, border, hex outline, cliff pedestal, side wall, text or watermark. The processor will cut the compressed pointy-top face; do not attempt exact tile geometry. Deliver one material only, not a sheet or scene.
```

## 04 — Swamp material

```text
Create ONE original hand-painted 2D swamp ground material for the Bach Dang estuary in a historical strategy game set in 1288. Follow attached approved style references: elevated orthographic map view, broad readable painterly masses, soft upper-left daylight, no cinematic perspective. Fill the square with muted olive-brown wet mud, shallow irregular puddles and sparse very short reeds. Use #76684B, #425B43 and restrained #527D7B water. Low contrast, even detail density and compatible edge colors; keep it distinguishable from dry plains and from open river water when reduced. No trees, stakes, piers, buildings, figures, fog cloud, long cast shadow or isolated scenery pedestal. Do not draw a hex border or side wall; exact pointy-top mask and output dimensions will be applied by code. One material field, no labels, watermark, grid, atlas or animation frames.
```

## 05 — Shallow river material

```text
Create ONE original hand-painted 2D shallow estuary-water material for Bach Dang, Dai Viet, 1288. Match approved project references in soft upper-left light, elevated orthographic map impression, broad simplified shapes and restrained brush texture. Fill the square with muted green-gray water #527D7B and #80A09A, subtle warm silt beneath it and a few small soft ripples. Keep water opaque as a terrain material, low contrast, visually continuous at neighboring edges, without a fixed directional current pattern or prominent central wave. No bank or shoreline, island, boats, trees, reeds, stakes, debris, foam border or horizon. No hex outline, pedestal, side walls, text, logo, watermark or sheet layout. A deterministic processor will cut the pointy-top face and normalize dimensions. Deliver one water field only, not an illustrated battle scene.
```

## 06 — Deep water material

```text
Create ONE original hand-painted 2D deeper estuary-water material for a historical strategy game at Bach Dang in 1288. Match the approved shallow-water reference's brushwork, elevated orthographic projection and upper-left daylight, but make this water visibly darker and cooler: #355B64 with restrained #527D7B highlights. Fill the entire square with broad quiet water values and sparse soft ripples; keep neighboring edges compatible. Avoid bright tropical blue, transparent seabed, dramatic waves, vortexes, strong reflection bands or a fixed large current arrow. No banks, coastline, islands, boats, stakes, figures or structures. No horizon, vignette, hex border, floating tile block, side wall, text or watermark. Deliver a single material field; exact pointy-top masking and pixel dimensions are performed separately by code, not by this image request.
```

## 07 — Independent trees prop

```text
Create ONE isolated original hand-painted 2D prop: a compact cluster of two or three broadleaf estuary-bank trees for Bach Dang, Dai Viet, 1288. Match approved terrain/soldier style references: elevated orthographic three-quarter strategy view, parallel projection, soft upper-left daylight, warm highlights and cool shadows, restrained brush texture and a clear small-scale silhouette. Use muted olive foliage #425B43, #6B8050, #98A06A and weathered brown trunks #624832. Keep recognizable trunk contact points and a compact asymmetrical canopy with open gaps; avoid a solid wall of leaves. Show the entire cluster with generous empty margin, intended for later normalization to 128×192 with bottom ground anchor. Request a transparent background, but do not paint a checkerboard. No ground patch, hex tile, pedestal, long cast shadow, scenery, buildings, people, text or watermark. This is an independently movable prop, not baked terrain, not a sprite sheet. Exact alpha, canvas and anchor are validated afterward.
```

## 08 — Independent wooden stakes prop

```text
Create ONE isolated original hand-painted 2D cluster of three to five sharpened weathered wooden stakes for the Bach Dang 1288 historical strategy game. Match attached approved project references: elevated orthographic three-quarter view, parallel projection, upper-left daylight, warm worn wood #92714C and dark wet wood #624832, restrained brushwork and readable silhouette. Use simple naturally irregular sharpened wooden tips with varied slight lean, not a perfect fence; no invented metal armor or fantasy spikes. Keep the lower contact area compact so the cluster fits within one small water cell. Include every tip and base with empty margin, intended for normalization to 128×128. Transparent surround requested; no painted checkerboard, river patch, mud base, foam, splashes, hex pedestal, cast shadow, people, lettering or watermark. One standalone prop, not a battle scene or sheet. This is an artistic reconstruction, not a claim of an exact excavated arrangement. Precise dimensions, alpha and pivot will be enforced after generation.
```

## 09 — Independent port structure prop

```text
Create ONE isolated original hand-painted 2D modest wooden riverside landing for a strategy game set in Dai Viet at Bach Dang, 1288. Match approved style references: elevated orthographic three-quarter strategy view, parallel edges, soft upper-left daylight and broad quiet painterly shapes. Show a short low timber pier with simple support posts, a few mooring posts and one small covered storage shelter; use weathered wood #624832/#92714C and muted straw cloth #C7B68C. Compact single-cell silhouette, no elaborate palace roof or industrial harbor machinery. Entire object visible with empty margin, intended for 128×128 normalization and a ground/water-contact anchor. Transparent background requested; no coastline, river surface, boat, person, cargo clutter obscuring the outline, hex base, pedestal, long shadow, lettering or watermark. One independently positionable prop only. The structure is a plausible artistic reconstruction, not an exact documented port. Code will enforce the final canvas and alpha.
```

## 10 — dv_spearman.png / first unit style anchor

```text
Create ONE full-body original hand-painted 2D game sprite of a Dai Viet spear infantry soldier for Bach Dang, 1288. Elevated orthographic three-quarter strategy view, facing screen RIGHT, feet clearly grounded, complete spear tip and body inside the image with generous empty margin. A compact sturdy silhouette, modest practical cloth and lamellar-like protective elements, simple restrained head protection, one readable spear and limited red cloth accents #DB2E29/#8E2925. Weathered wood, matte iron #697574 and undyed cloth #C7B68C. Use soft daylight from screen upper-left, warm highlights, cool shadows, broad three-value forms and restrained brush texture; readable as a roughly 40–50-pixel-tall unit after processing. No samurai helmet, European full plate, modern uniform or flag, firearms, fantasy ornaments or glowing effects. Costume is an artistic reconstruction, not an asserted exact 1288 uniform. Transparent background requested, no painted checkerboard, ground tile, pedestal, scenery, long cast shadow, text or watermark. One neutral ready pose only, no extra views or animation sheet. Match approved style references if attached. Exact 128×128 canvas, pivot and alpha will be enforced later.
```

## 11 — dv_mong_dong.png

```text
Create ONE isolated original hand-painted 2D Dai Viet light warboat sprite, called Mong Dong in this game's roster, for Bach Dang 1288. Match approved project style references in elevated orthographic three-quarter projection, parallel lines, soft upper-left daylight, broad readable shapes and restrained brushwork. The bow points screen RIGHT. Show a long low slender wooden hull, modest protective deck cover, simple oars and a small red pennant, with limited crew silhouettes only where they clarify scale. Use weathered brown wood #624832/#92714C, muted cloth #C7B68C and red #DB2E29. Distinguish it as fast and light without inventing mechanical abilities. This vessel is a cautious artistic reconstruction, not an exact historical blueprint. Entire bow, stern and oars visible with empty margin, later normalized into 256×256 and displayed about 44–52 pixels wide. Transparent background requested; no painted checkerboard, water patch, wake, shoreline, pedestal, text or watermark. No cannons, firearms, fantasy dragon prow, European galleon or modern flags. Single static ready sprite, not a sheet. Precise size, alpha and waterline anchor are handled by code.
```

## 12 — dv_fire_boat.png

```text
Create ONE isolated original hand-painted 2D Dai Viet fire-boat sprite for the existing Bach Dang 1288 strategy-game roster. Match the approved Mong Dong and project master references: elevated orthographic three-quarter view, parallel projection, screen-RIGHT bow, soft upper-left daylight and broad restrained painterly shapes. Use a small low expendable wooden hull carrying a clearly readable compact load of dry bundled brushwood and straw, secured simply, with a small red faction cloth accent. Weathered brown wood #624832/#92714C, pale dry material #C7B68C, red #DB2E29. Cargo is UNLIT: no flames, smoke, sparks, explosion, glow or invented gunpowder machinery. Distinguish its cargo silhouette from the ordinary light warboat. Depict a gameplay-oriented reconstruction, not a verified historical vessel or assertion about debated fire tactics. Full hull and cargo visible with empty margin for 256×256 normalization; intended hull width 44–52 pixels in-game. Transparent surround requested; no water patch, wake, pedestal, checkerboard, text or watermark. No cannon, firearm or fantasy equipment. One static sprite only; final alpha, pivot and canvas are enforced separately.
```

## 13 — dn_lau_thuyen.png

```text
Create ONE isolated original hand-painted 2D Yuan command flagship sprite for a historical strategy game at Bach Dang, 1288. This is the game's lau thuyen flagship concept, not a generic light boat. Match approved project and boat references: elevated orthographic three-quarter view, parallel lines, bow pointing screen RIGHT, soft upper-left daylight and restrained readable brushwork. Give it a broad wooden hull, a compact raised command deck or modest timber superstructure, restrained simple rigging and a blue command pennant #336BE0/#294C80. Use weathered brown wood and muted undyed cloth; keep the superstructure practical, not a towering fantasy palace. Make it visibly heavier and taller than the Dai Viet light boat while fitting a single-cell strategic silhouette. The exact vessel design is artistic reconstruction, not a documented blueprint. Full hull, bow, stern and any rigging inside generous empty margins for 256×256 normalization. Transparent background requested; no water patch, wake, shore, hex base, text or watermark. No cannons, firearms, European galleon stern, fantasy dragon prow or modern flag. One static sprite, no sheet. Final size, alpha and waterline pivot are processed afterward.
```

## 14 — fort_wood.png

```text
Create ONE isolated original hand-painted 2D small wooden field fort for a historical strategy game set at Bach Dang, Dai Viet, 1288. Match approved project references: elevated orthographic three-quarter projection, parallel edges, soft upper-left daylight, warm highlights, cool shadows and broad readable painterly forms. Show a compact timber palisade enclosure with a clear gate and one modest watch platform; weathered wood #624832/#92714C, little muted cloth, practical construction. Keep the base compact enough for one hex cell, with height adding silhouette rather than a wide footprint. This is a game-scale reconstruction, not an identified archaeological fort. Full structure visible with empty margin, intended for a 128×192 canvas, ground anchor near bottom center. Leave a small neutral pennant attachment area for a separate runtime faction accent; no baked national flag. Transparent background requested, no ground tile, stone European castle, elaborate palace, cannons, firearms, fantasy spikes, long cast shadow, lettering or watermark. One standalone static structure only, no atlas or multi-view sheet. Code handles exact canvas, alpha and pivot.
```

## 15 — tran_quoc_tuan.png

```text
Create ONE original hand-painted chest-up commander portrait interpreting Tran Quoc Tuan for the Bach Dang 1288 historical strategy game. Present a composed, mature Vietnamese commander with calm concentration and dignified authority, slight three-quarter turn toward screen RIGHT. Use restrained practical layered cloth and modest lamellar-like protective elements, subdued red faction accents #DB2E29/#8E2925, matte iron and warm undyed cloth. Match the approved game references in broad readable shapes, restrained brush texture and soft upper-left daylight with cool shadow planes. The face should remain recognizable as a distinct character when reduced to a small UI portrait, without excessive pores or cinematic rendering. This is an imaginative historical interpretation: do not claim a verified likeness or copy a later statue, actor, film costume or existing illustration. No samurai helmet, European plate armor, modern uniform, modern flag, firearms or fantasy ornaments. Complete head/headgear and shoulders with empty margin in a square composition; transparent background requested, no checkerboard, frame, scenery, lettering or watermark. One portrait, no alternate views. Exact 512×512 canvas and alpha are processed later.
```

## 16 — o_ma_nhi.png

```text
Create ONE original hand-painted chest-up commander portrait interpreting O Ma Nhi, the opposing Yuan naval commander in the Bach Dang 1288 historical strategy game. Portray a mature professional commander with a serious controlled expression and dignified bearing, slight three-quarter turn toward screen RIGHT. Use restrained practical layered armor and cloth suitable for a cautious thirteenth-century reconstruction, subdued blue faction accents #336BE0/#294C80, matte iron and warm neutral fabric. Match the approved Tran Quoc Tuan portrait and project references in framing, broad readable painterly forms and soft upper-left light with cool shadows. Give him a distinct individual face without ethnic caricature, villainous distortion or claims of known exact ancestry or likeness. Do not copy an actor, later statue, commercial artwork or film costume. No European full plate, samurai helmet, modern uniform or flag, cannons, firearms or fantasy gear. Entire head/headgear and shoulders visible with margin, intended for a square 512×512 portrait. Transparent background requested; no painted checkerboard, frame, scenery, text or watermark. One portrait only, not a sheet. Exact size and alpha will be validated and processed afterward.
```

## Generation and review order

Approve style anchors → generate shallow water and first boat → review matching projection → generate remaining subjects individually → accept crops/alpha → freeze raw sources and provenance → implement reviewed processor → inspect preview → approve production integration separately. If an output fails framing, regenerate that asset; do not invent missing anatomy, ship details or action frames through an automatic pipeline.

No prompt asks for a 7×6 sheet. That layout is future input support only and requires separately authored, explicitly approved frames; see asset_qa_checklist.md.
