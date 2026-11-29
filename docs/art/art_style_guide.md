# Bạch Đằng 1288 — art style guide v1

Status: proposed original hand-painted 2D historical strategy art. This guide defines artistic choices, not a claim of exact historical reconstruction.

## Projection, silhouette and scale

Elevated orthographic three-quarter view with parallel lines and no perspective convergence. Match the compressed pointy-top ground footprint 64×44; do not call it a regular hex or impose a separate 30° isometric diamond grid. Show enough deck/top surfaces to read ships, with their bows pointing screen RIGHT. Soldiers face screen RIGHT too. Portraits are chest-up rather than map projection.

At camera zoom 1, infantry silhouette should occupy approximately 24–34px width and 40–50px height, spear within the 64px canvas; light/fire boat hull 44–52px wide; flagship 54–62px wide, with more vertical mass rather than crossing multiple cells. Fort base <=56px wide and height approximately 65–80px. Tree canopy must leave the center occupant legible. These are art targets to tune in preview, not physical scale claims. Portrait face/helmet remains readable at 64px UI size.

Use broad 3-value masses, a distinct head/body/weapon separation, restrained brush texture and a narrow dark contour. Avoid micro-patterns that disappear after reduction. Distinguish light boats by low slender hulls, fire boats by visible combustible cargo, and flagship by a broader hull and raised command deck. Never distinguish all three only by paint color.

## Lighting, palette and materials

One soft daylight source from screen upper-left. Top/left planes are warm and lighter, right/bottom planes cooler and darker. No baked long ground shadows: grounding shadows, if desired, are separate effects. Portrait lighting follows the same direction. No bloom, glowing runes or cinematic depth of field.

| Role | Working colors | Usage |
|---|---|---|
| Đại Việt | #DB2E29, #8E2925 | limited red cloth/pennant accents |
| Đại Nguyên | #336BE0, #294C80 | limited blue cloth/pennant accents |
| Allies | #33B86B | recognition accent, not vegetation recolor |
| Outline/iron | #30383A, #697574 | matte armor/weapon planes |
| Wood | #624832, #92714C, #B39465 | weathered planks, little specular shine |
| Earth | #76684B, #A58C60 | warm silt, soil and raised banks |
| Foliage | #425B43, #6B8050, #98A06A | clustered subdued tropical greens |
| Water | #355B64, #527D7B, #80A09A | muted estuary water, not bright tropical ocean |
| Cloth/light | #C7B68C, #DDD0AC | undyed cloth, sail and highlight accents |

Armor: small readable lamellar-like rows where used, modest iron surfaces, cloth visible beneath; reconstruction subject to references. Wood: grain follows plank direction, rounded weathering on exposed edges. Water: shallow warm silt variation versus darker cooler deep water; no baked shoreline across every tile and no large directional wave seam. Foliage: broad leaf masses, no pine forest default. Ground: subtle mottling, low contrast under occupants, no trees/ports/stakes baked into base tiles.

Faction palette is a gameplay convention, not verified historical uniform colors. Pair it with silhouette, UI token and accent position so color alone is not required. Avoid modern national flags and readable invented inscriptions.

## Transparency and reusable art

Units/props/fort/portraits: transparent surround, no background plate, hex pedestal, text, grid or watermark. Preserve complete spear tip, mast, feet and hull. A checkerboard drawn into RGB is not transparency. Generator alpha and framing must be inspected and repaired by deterministic processing or rejected. Terrain requests are full material fields; exact hex shape is cut by code afterward. Keep props separate and independently positionable.

Do not use screenshots or extracted assets from commercial games or the existing temporary art as style masters. References may guide historical structure only when their provenance/use is approved; they are not traced/copied textures. Original visual identity comes from this palette, projection and shapes.

## Historical evidence ledger

| Detail | Confidence category | Production instruction |
|---|---|---|
| 1288 Bạch Đằng battle, Đại Việt versus Yuan forces; wooden stake sites and tidal landscape | documented context | Use river channels, muddy banks and wooden obstacles; do not infer an exact battlefield map from a tile set. |
| Exact stake arrangement, battlefield course and fire tactics | debated/reconstructed | The museum article explicitly presents reconstruction and differing fire-attack interpretations. Do not label fire-boat design as excavated fact. |
| Mông Đồng hull/deck, lầu thuyền superstructure, sail plan and rigging | artistic reconstruction in this asset set | Small low warboat vs broad raised-deck flagship are readability choices; precise models need additional naval references before final approval. |
| Portrait likenesses, armor cuts, headgear, emblems and unit uniforms | uncertain/reconstructed | No verified likeness is claimed. Do not copy later statues or film costumes as authentic 1288 evidence. |
| Red/blue/green team scheme, relative unit sizes, wooden fort footprint | gameplay art convention | Explicitly retain this label in manifest historical_notes. Fort is not a claim about an excavated specific structure. |

Avoid samurai kabuto, European full plate, fantasy spikes, dragon figureheads used without evidence, modern áo dài/uniforms, firearms and cannons. The no-firearms rule is this project's art constraint; do not turn it into a broad claim that all gunpowder technology was absent in the thirteenth century. Fire-boat cargo is unlit in master art; later fire VFX is separate and does not invent a new unit ability.

Ô Mã Nhi is a dignified opposing commander, not an ethnic caricature. Do not infer exact ethnicity or facial features from his name. Trần Quốc Tuấn is a composed mature commander; age expression, beard and clothing are interpretive.

Source reviewed 2026-11-21: [Vietnam National Museum of History — archaeological reconstruction of Bạch Đằng](https://baotanglichsu.vn/vi/Articles/2001/66579/nhan-dien-khoa-hoc-ve-chien-thang-bach-djang-bai-2-tu-bai-coc-tai-hien-tran-bach-djang-xua.html). It supports archaeological context and explicitly discusses uncertainty; it does not establish exact ship drawings, portraits or armor patterns. Those remain pending specialist/reference review.

## Master reference workflow

1. Generate one plains material and one spear soldier using the supplied complete prompts. Review silhouette, projection, lighting and palette at intended size. Generation is a separate future action.
2. Freeze the approved references as MASTER-STYLE-v1 with exact filenames, hashes and prompt version. These are style anchors, not a historical certificate or runtime atlas.
3. Attach those same images to every later request; use the matching ship reference once the first boat is approved. Portraits share lighting/palette but retain a different framing reference.
4. Request one asset per generation. Reject projection drift before investing in processing. Preserve original downloads and record any edit prompt/version.
5. Never chain many generations using only the immediately previous image; return to the frozen master. Never invent animation frames by duplicating, stretching or interpolating a static pose.
