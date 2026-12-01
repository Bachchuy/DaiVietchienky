# 10 — SỔ ĐĂNG KÝ NỢ KỸ THUẬT & AI-AGENT DEBT (TECHNICAL DEBT REGISTER)

---

## 1. Dấu hiệu nợ kỹ thuật đặc trưng của quy trình AI-Agent

Kiểm toán phát hiện rõ nhiều mẫu hình nợ kỹ thuật phát sinh từ các vòng sinh mã tăng tốc theo từng task (`P0–P4`):

1. **Tài liệu tuyên bố đã xong / quy chuẩn khác xa thực tế (`Fake / Stale Documentation`):**
   - `STATE.md:22` ghi chưa cài Export Templates, nhưng `4.7.2.stable` đã cài ([10_platform_check.txt](evidence/10_platform_check.txt)).
   - `AGENTS.md:6-19` ghi 23 `--suite=` nhưng `10/23` trả lỗi `No matching test files found` ([03_suite_alias_check.log](evidence/03_suite_alias_check.log)) và đặt chuẩn `< 2s` cho fast suite đang chạy `16–22s`.
   - `README.md` và `docs/gdd/00, 01, 14` vẫn nói Slice-01 là Bạch Đằng 1288 trong khi code chạy Bình Lệ Nguyên 1258.
   - `AssetIpAuditor` được viện dẫn trong `STATE.md`/`AGENTS.md`/`DECISIONS.md` nhưng chưa từng được viết.
2. **Nhiều implementation song song & trùng lặp logic:**
   - Bảng lân cận `odd-r` lặp 3 nơi (`hex_math.gd`, `hex_geometry_builder.gd`, `map_terrain_composer.gd`).
   - Kiểm tra tầm đi/tấn công/tầm nhìn lặp giữa `BattleCommands.validate()`, `BattleInputRules`, `AIVisibleMapView`.
   - Tính sát thương ước lượng lặp trong `AIUtilityScorer._estimate_exchange()` thay vì gọi helper từ `CombatResolver` → gây lệch luật (`GPL-03`).
   - Dữ liệu nhân bản trong `data/registry.tres` nội tuyến tách rời khỏi `data/defs/*.tres` và `stage_10101.tres` (`ARC-01`).
   - Hai mô hình rendering bản đồ song song (`TileMapLayer` đặt `visible=false` nhường chỗ cho `MapGroundPainter`/`MapFogPainter` shader thủ công).
3. **Stub & Placeholder ngụy trang thành tính năng hoàn chỉnh:**
   - `CastSkillCommand` (`battle_commands.gd:222-267`) bỏ qua `target_hex` và `unique_skill_id`, mọi tướng dùng chung 1 hiệu ứng `+1` sĩ khí.
   - `BattleAudioManager` gán cùng 1 file `bgm_battle.mp3` cho 3 clip `calm`/`combat`/`climax`.
   - `UnitView`: `acted_dim` hardcode `0.0`; anim `&"death"` lệch tên `&"die"`; `Seg1..Seg3` trong `.tscn` bị xóa bỏ ngay ở frame đầu.
   - `stage_10101_map.tscn` là scene rỗng 5 dòng; `CodexEntryDef` & `TacticDef` có resource nhưng bị khóa ngoài UI.
4. **Silent Failures & Workaround:**
   - `BattleSession`, `BattleSaveManager`, `StageBriefingScreen`, `MapPropLayer` trả `false`/`null` khi lỗi mà không gọi `push_warning`.
   - `BattleFxBridge:60` chọc thẳng biến private `unit_layer._unit_views` và gọi `stop_move_tween()` để chữa cháy việc FSM không khóa trong lúc tween chạy.
   - `5` file script (`battle_map_state.gd` 400, `unit_view.gd` 399, `battle_map_view.gd` 390, `build_seed_data_tres.gd` 385, `recruit_modal.gd` 378) chạm sát trần `400` dòng của `AGENTS.md`, gây khó bảo trì tiếp.

---

## 2. Sổ đăng ký Nợ kỹ thuật theo 8 phân loại

| Loại Nợ (Debt Type) | Mã Finding liên quan | Mức độ | Tóm tắt hạng mục nợ | Vị trí chính |
|---|---|---|---|---|
| **1. Architecture Debt** | `ARC-01`, `ARC-02`, `ARC-03`, `ARC-04`, `ARC-05`, `ARC-06`, `ARC-07`, `ARC-08` | **High** | `registry.tres` Dual Source of Truth; `BattleFxBridge` xóa `UnitView` trước FX; modal không khóa phím/camera; `sim/economy` hardcode 15 path placeholder; `BattleInputRules` đặt ở `game/`; Save thiếu trường runtime & profile chưa nối; FSM có 3 state ma đồng bộ. | `data/registry.tres`, `game/battle/`, `sim/economy/`, `sim/save/` |
| **2. Code Debt** | `GPL-01`..`GPL-08`, `UIX-03`, `ARC-08` | **High** | Bug `clampi(...,0,80)` nuốt phạt địa hình; `SpawnReinforcements` thiếu khởi tạo MP; `AIUtilityScorer` dùng hex cũ; `build_territory_borders` mất 3 cạnh; `banner_clicked` lệch arity; 5 file 378–400 dòng; ~15 lambda ẩn danh; dead nodes (`FogOfWarLayer`, `Seg1..Seg3`). | `sim/combat/`, `sim/scenario/`, `sim/ai/`, `sim/map/`, `ui/campaign/` |
| **3. Testing Debt** | `TST-01` | **High** | `10/23` `--suite=` hỏng; fast suite chạy `16–22s` (vượt ngưỡng `< 2s`); `--stress` chạy `6.2 phút`; thiếu test cho kill-FX, `terrain_red < 0`, `TurnStart` spawn, modal input lock, `HexGeometryBuilder`, `AI Fog` công trình, và `AssetIpAuditor`. | `tests/`, `AGENTS.md` |
| **4. Documentation Debt** | `DOC-01`, `AST-03` | **High** | `README.md` & `docs/gdd/00,01,14` lệch Slice-01 (`10101` vs Bạch Đằng) và trỏ `Assets/`; `STATE.md:22` ghi sai trạng thái Export Templates; `ASSETS.md` thiếu 3 asset sạch mới & còn kê >50 file đã xóa; `CampaignScreen` ghi sai tên màn 02. | `README.md`, `STATE.md`, `AGENTS.md`, `ASSETS.md`, `docs/gdd/` |
| **5. Asset Debt** | `SEC-01`, `AST-03`, `ART-01` | **Critical** | `253` asset thương mại *GC Rome* (`19.21 MB`) đang được git-track trong repo GPL-3.0; `111` file `hexcrown/` + ảnh AI thử nghiệm thừa vẫn nằm trong `assets_clean/`; thiếu nhất quán 4 phong cách đồ họa; `bgm_battle.mp3` nặng `10.06 MB`. | `assets_placeholder/`, `assets_clean/`, `LICENSE` |
| **6. Design Debt** | `GDS-01`, `UIX-02`, `GPL-07` | **High** | Over-scope (4 chế độ, 13 màn, 5 phân khu xây thành trong trận 10 vòng); `Mana`/`Tech` không có đầu tiêu thụ; kỹ năng tướng đồng nhất; bỏ `CombatPreviewBox` (`DEC-026`) nhưng thiếu `UnitInspector` đầy đủ, `CombatLog`, `Tutorial`, và lộ `general_defeated` thô trên UI. | `docs/gdd/`, `ui/battle_hud/`, `sim/commands/` |
| **7. Performance Debt** | `PRF-01`, `PRF-02`, `AST-05`, `ART-02` | **High** | `350.49 MB` Texture Memory cho màn `16×12` (Lossless RGBA8, không mipmaps); shader FBM nặng không early-out; `UnitView` `.duplicate()` phá batching; AI đồng bộ chặn main thread `90–276 ms` (`O(U·V²)`, tính reachable 3×/lệnh); `_process()` poll mỗi frame ở 3 nơi. | `assets_placeholder/`, `game/battle/map/`, `sim/ai/`, `sim/map/` |
| **8. Pipeline Debt** | `AST-01`, `AST-02`, `AST-04`, `SEC-02` | **High** | `AssetIpAuditor` chưa tồn tại; `export_presets.cfg` không loại trừ `tools/*`, `source_ai/*`, `hexcrown/*`; `tools/build_seed_data_tres.gd` mất đồng bộ; pipeline Mẫu B chưa tự động hóa (`not_implemented`); thiếu `ANDROID_HOME` & keystore. | `export_presets.cfg`, `tools/`, `assets_clean/gpt_bach_dang/` |
