# Asset catalog — proposed GPT set

Status: proposed, not generated/imported. IDs below are existing semantic IDs, not new gameplay definitions.

## Terrain

Six generated base textures are assumed to mean terrain IDs 0–5. IDs 6–8 use composed presentation, preserving their distinct terrain_id custom data.

| ID | Canonical name | Base texture | Independent dressing |
|---|---|---|---|
| 0 | plains | plains | none |
| 1 | forest | forest_floor | trees |
| 2 | hills | hills | low relief painted into ground; no extra hill prop required |
| 3 | swamp | swamp | low reeds only; no trees baked in |
| 4 | shallow_river | shallow_river | none |
| 5 | deep_water | deep_water | none |
| 6 | fort | plains (shared pixels, separate semantic tile) | fort_wood |
| 7 | road_port | plains (MVP reuse; no road network implied) | port_structure |
| 8 | staked_water | shallow_river (MVP reuse) | wooden_stakes |

Do not use atlas coordinates as terrain IDs. Existing source=0/1, alternative tiles and mapping functions must remain intact until a separately reviewed mapping change. Tide revealing stakes must update the semantic cell and dressing without replacing sim rules.

## Existing 12-type roster

| Existing troop_id | Existing code | New-art scope |
|---|---|---|
| 40101 | dai_viet_spear_infantry | MVP dv_spearman.png |
| 40102 | dai_viet_crossbow | reserved future art, no new ability |
| 40103 | dai_viet_scout_cavalry | reserved |
| 40104 | dai_viet_war_elephant | reserved |
| 40105 | dai_viet_royal_guard | reserved |
| 40106 | dai_viet_militia_pikemen | reserved |
| 40201 | dai_viet_light_warboat | MVP dv_mong_dong.png |
| 40202 | dai_viet_fire_boat | MVP dv_fire_boat.png |
| 40901 | dai_nguyen_heavy_warship | reserved; must not silently share flagship identity |
| 40902 | dai_nguyen_flagship | proposed MVP dn_lau_thuyen.png; confirm mapping |
| 40903 | dai_nguyen_heavy_cavalry | reserved |
| 40904 | dai_nguyen_horse_archer | reserved |

## Deliverables and proposed production settings

Dimensions below are normalized output, enforced by processor, not promises from image generation. Scale is effective world scale excluding Camera2D and viewport stretch. All pivots use source pixel-edge coordinates (x,y) from top-left.

| File | Output folder under assets_clean/gpt_bach_dang/ | Size | Pivot | Effective scale |
|---|---|---|---|---|
| terrain_bach_dang.png | atlases/ | packed <=2048² | per-region | terrain 0.5 |
| dv_spearman.png | processed/units/ | 128×128 | (64,112) feet | 0.5 |
| dv_mong_dong.png | processed/units/ | 256×256 | (128,176) water contact | 0.25 |
| dv_fire_boat.png | processed/units/ | 256×256 | (128,176) water contact | 0.25 |
| dn_lau_thuyen.png | processed/units/ | 256×256 | (128,184) water contact | 0.25 |
| fort_wood.png | props/ | 128×192 | (64,168) ground contact | 0.5 |
| tran_quoc_tuan.png | portraits/ | 512×512 | (256,256), UI-centered | UI-fit; 256 derivative optional |
| o_ma_nhi.png | portraits/ | 512×512 | (256,256), UI-centered | UI-fit; 256 derivative optional |

Terrain atlas is assembled by code from six individual 128×128 tiles and independent tree/stake/port images (128×192, 128×128, 128×128 respectively). Standalone prop files are retained. Atlas regions do not fuse props into tile pixels. Fortress remains a separate MVP file. Processor may normalize generation output into these canvases only after human-approved framing; no stretching people/ships to fill the square.

General IDs: Trần Quốc Tuấn 1001, Ô Mã Nhi 9001, from existing .tres filenames. Fort is existing terrain 6/facility fort, not a new troop.

## Directory proposal

Use `assets_clean/gpt_bach_dang/{source_ai,processed,atlases,props,portraits,manifests}`. Source_ai holds immutable original downloads, prompt receipts and approved style references; proposed .gdignore and export exclusions prevent shipping them. Processed contains normalized ground/unit images. Tools: `tools/asset_pipeline/`; future scene/tests: `tests/assets/`. Only manifests/asset_manifest.template.toml is created now. New runtime assets must later be registered in ASSETS.md.

Do not create assets/: Windows case-insensitivity conflicts with existing Assets/ and its ignore/exclusion policy. Do not move or delete old asset folders. No generated replacement exists yet.
