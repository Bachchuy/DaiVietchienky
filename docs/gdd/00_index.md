# ĐẠI VIỆT CHIẾN KỲ (DAI VIET CHRONICLES)
## GAME DESIGN DOCUMENT (GDD) — Phiên bản 4.0 (Khung Chuẩn Ngành & Đồng bộ Cơ chế GC Rome)

**Trạng thái:** **GDD v4.0 Active** — Tái cấu trúc phẳng theo khung chuẩn ngành (`00`–`14` + `appendices/`) & Đồng bộ hệ công thức tham chiếu cấu trúc *Great Conqueror: Rome* với hằng số riêng (`DEC-028`, `DEC-029`) ngày 29/11/2026.  
**Công nghệ & Nền tảng:** **Godot 4.7** | **Thuần GDScript 2.0** (`<= 400 dòng/script`, kiến trúc 4 tầng `data/.tres` $\to$ `sim/` $\to$ `BattleSession` $\to$ `.tscn` + `theme.tres`) | Renderer **`gl_compatibility`** | Mục tiêu: **Web (HTML5/Wasm) + Android** (phát triển & kiểm thử trên Windows Desktop) | **60 FPS**  
**Phạm vi sản phẩm:** Historical Military Turn-Based Strategy (Single-player; khởi đầu với **Slice-01: Bình Lệ Nguyên 1258 — `stage_id: 10101`**, mở rộng sang Bạch Đằng 1288 ở Chương 3 `10303`; tầm nhìn dài hạn: **Từ thời dựng nước & Bắc thuộc đến thế kỷ XVIII — Triều Tây Sơn** theo từng *Era Pack*).

---

## 1. Mục lục & Cây thư mục GDD v4.0

| Tệp | Miền nội dung | Tóm tắt trọng tâm |
|---|---|---|
| [00_index.md](00_index.md) | Quản trị tài liệu | Cây GDD v4.0, bảng `LOCKED` vs `OPEN`, ánh xạ gộp từ v3.5 và lịch sử phiên bản. |
| [01_overview_vision.md](01_overview_vision.md) | Tổng quan & Tầm nhìn | Định vị sản phẩm, 5 trụ cột thiết kế, phân vai benchmark, trải nghiệm mục tiêu & non-goals. |
| [02_core_loop_modes.md](02_core_loop_modes.md) | Vòng lặp & Chế độ chơi | Core Loop 5 bước, Battle Loop 7 pha, ngân sách hành động, `1-Step Undo` & 4 chế độ chơi. |
| [03_combat_rules.md](03_combat_rules.md) | Quy tắc Chiến đấu | `pct_round`, Rụng cờ & `StrengthTable`, biên độ `[min, max]`, đường cong giáp bão hòa, ma trận 6×5, `MoraleTable` 4 bậc, `TrappedLevel 0..3`, phản kích không giới hạn lượt & ví dụ tính tay. |
| [04_units_generals.md](04_units_generals.md) | Binh chủng & Danh tướng | 5 nhánh binh chủng, `TroopDef`, EXP trong trận (`+16/+10/+8`) & 6 cấp (`ArmyLevelTable`), `GeneralDef`, `CommandProfile` & `UniqueSkill`. |
| [05_maps_terrain_buildings.md](05_maps_terrain_buildings.md) | Bản đồ, Địa hình & Công trình | Lưới Hex `Pointy-topped odd-r/Axial`, 9 loại địa hình, `ZoC`/`CoC`, thủy chiến & `StakedWater`, hợp nhất `FacilityDef` (công trình có HP) & Sương mù `FogDisk` (bỏ chặn LOS vật lý). |
| [06_ai.md](06_ai.md) | Trí tuệ Nhân tạo (AI) | Triết lý AI công bằng, `Generators → Evaluators → Utility`, `AIArchetypeDef` (`.tres`), quán tính hành vi & hàng đợi nhịp hiển thị (`fast_ai`). |
| [07_economy_progression.md](07_economy_progression.md) | Kinh tế & Tiến trình (P3+) | Kinh tế chiến trường (`Coin/Food/Tech/Mana`), `MealFood` theo cờ còn sống, lệnh `Replenish`, `Starvation` & tiến trình danh tướng F2P thân thiện. |
| [08_scenarios_history_narrative.md](08_scenarios_history_narrative.md) | Kịch bản & Lịch sử | `Evidence grade`, `ModelingType`, tách bạch Bạch Đằng 938/981/1288, thiết kế `StageDef` (`enable_fog`, công trình Trại Vạn Kiếp & Bến thuyền trong `10101`), Trigger & 3 Sao. |
| [09_ui_ux.md](09_ui_ux.md) | Giao diện & Trải nghiệm | Map-First, camera `StrategicZoom`, `UnitInspector` (`[min, max]`, cấp/EXP, HP công trình), đánh ngay 1 chạm, lớp sương mù, Modal `.tscn` an toàn & quy chuẩn HUD. |
| [10_art_style.md](10_art_style.md) | Phong cách Mỹ thuật | Tổng thể thẩm mỹ lịch sử Đại Việt, **đã chốt Mẫu B (2D Cách điệu / Cutout Rig)** ở `R4-T1`, 16 lớp kết xuất `gl_compatibility`, quy chuẩn hướng nhìn & chữ UI. |
| [11_audio_vfx.md](11_audio_vfx.md) | Âm thanh & Hiệu ứng | Trauma Shake, Hit-Stop cục bộ (`Engine.time_scale = 1.0`), Squash & Stretch, `CPUParticles2D`, Audio Pooling & phản hồi lên cấp / công thành. |
| [12_tech_architecture_data_save.md](12_tech_architecture_data_save.md) | Kiến trúc, Dữ liệu & Lưu trữ | 4 tầng (`data/.tres` $\to$ `sim/` $\to$ `BattleSession` $\to$ `.tscn`), trần `<= 400 dòng/script`, schema Def mới (`StrengthTableDef`, `MoraleTableDef`, `UnitLevelTableDef`, `AIArchetypeDef`, `FacilityDef`) & Save 2 tầng JSON. |
| [13_asset_pipeline_ip.md](13_asset_pipeline_ip.md) | Quy trình Asset & Bản quyền | Quy trình 6 bước sản xuất asset 2D/Cutout (`brief → thử hình → xuất → tích hợp → checklist`), quy tắc `DEC-028` & bộ kiểm định `AssetIpAuditor`. |
| [14_production_roadmap_risks.md](14_production_roadmap_risks.md) | Sản xuất, Lộ trình & Rủi ro | Các mốc `P0–P5`, lộ trình tái kiến trúc `R1–R5` + **Cổng `M1` đồng bộ v4.0 (trước `R5`)**, `DoD [D-17]`, rủi ro cân bằng `Fixture` & bảng `LOCKED/OPEN`. |
| [appendices/glossary.md](appendices/glossary.md) | Phụ lục Thuật ngữ | Quy ước đọc (`MUST/SHOULD/OPEN/Fixture`) & bảng chú giải thuật ngữ chiến thuật/kỹ thuật hợp nhất. |
| [appendices/sources.md](appendices/sources.md) | Phụ lục Nguồn sử liệu | Nguồn chính sử, báo cáo khảo cổ Bạch Đằng & danh mục benchmark `[S1]–[S16]`. |
| [appendices/benchmark.md](appendices/benchmark.md) | Phụ lục Benchmark | Ma trận đối chiếu 8 tựa game tham khảo (gồm cấu trúc cơ chế GC Rome) & checklist đo kiểm UX. |

> [!NOTE]
> **Kho tài nguyên & Bản lưu trữ cũ:** Danh mục kiểm kê kho `Assets/` cô lập xem tại [ASSET_CATALOG.md](../assets/ASSET_CATALOG.md). Toàn bộ tài liệu GDD v3.5 cũ đã được lưu trữ tại `docs/archive/gdd_v3.5/` với trạng thái **SUPERSEDED** — AI Agent không đọc hay tham chiếu vào thư mục lưu trữ đó.

---

## 2. Quản trị Tài liệu & Trạng thái Baseline (`LOCKED` vs `OPEN`)

| Trường | Giá trị chuẩn GDD v4.0 |
|---|---|
| **Phiên bản & Ngày** | **v4.0** — Cập nhật ngày **29/11/2026** (`DEC-028`, `DEC-029`) |
| **Ngôn ngữ & Engine** | **Godot 4.7** \| Thuần **GDScript 2.0** (`<= 400 dòng/script`) \| Renderer **`gl_compatibility`** |
| **Nền tảng mục tiêu** | **Web (HTML5/Wasm) + Android** (`60 FPS`), phát triển & kiểm thử trên **Windows Desktop** |
| **Ranh giới IP (`DEC-028`, `DEC-030`)** | Tham khảo kiến trúc kỹ thuật và cấu trúc cơ chế / dạng công thức toán học (từ *GC Rome* và *HexCrown*) với **hằng số đã tinh chỉnh riêng** và **bảng số liệu cân bằng riêng (`Fixture`)**; giai đoạn dev (Pha 0–4) dùng tạm asset *GC Rome* chuyển đổi sang `.tres` trong `res://assets_placeholder/gc_rome/`, xóa sạch ở Pha 6 (`--strict-release`). |

| **LOCKED** — Đã chốt chuẩn, thay đổi phải qua Design & Tech Lead duyệt | **OPEN** — Tinh chỉnh & khóa qua Playtest / Gate |
|---|---|
| **Kiến trúc 4 Tầng & Godot 4.7 Native (`DEC-023`, `DEC-024`, `DEC-030`):** `res://data/` (`.tres` + `@tool` Map `.tscn`) $\to$ `res://sim/` (`RefCounted`, `AStar2D`, không Node) $\to$ `BattleSession` $\to$ `res://game/battle/` & `res://ui/` (`TileMapLayer` Custom Data Layers, `SpriteFrames`/`AnimationLibrary`, `theme.tres`, `InputMap`, `AudioStreamPolyphonic`/`Randomizer`/`Interactive`); `<= 400 dòng/script`. | **Bộ số `Fixture` v4.0:** Các mốc `StrengthTable`, `MoraleTable`, `ArmyLevelTable`, chỉ số HP/DEF công trình và tham số làm cong giáp cần hiệu chỉnh qua `--stress` ở Pha 3–4 & playtest `>= 4/5`. |
| **Hệ Công thức Chiến đấu v4.0 (`DEC-029`):** Biên độ `[min_attack, max_attack]`, Rụng cờ thu hẹp `total_max_hp` + `StrengthTable(1..300%)`, giáp bão hòa, `MoraleTable` 4 bậc, phản kích không giới hạn lần/vòng (`75%`), EXP/6 cấp trong trận & `SeededRng` 100% deterministic. | **Thẩm định Dossier Lịch sử (`D-08`):** Đối chiếu chi tiết biên chế, địa danh, vị trí Trại Vạn Kiếp / Bến thuyền trong `10101` và lời thoại với nguồn sử liệu `[S12]–[S16]`. |
| **Bỏ Biết Trước (`DEC-026`) & Bỏ Chặn LOS Vật lý:** `UnitInspector` chỉ hiện thông số thô; chạm 1 lần vào địch trong tầm Đỏ để đánh ngay; bỏ kiểm tra núi/rừng chắn đường bắn, hễ lộ sáng trong `[min_range, max_range]` là bắn/phản kích được. | **Trọng số `AIArchetypeDef` & Chống Co cụm (`D-15`, `D-16`):** Cân chỉnh trọng số các trục tính cách AI và nhịp áp lực lên `SignalDock (2, 8)` sau khi bật sương mù và công trình. |
| **Hợp nhất Công trình & Sương mù (`DEC-029`):** Mở rộng `FacilityDef` cho nhóm quân sự có HP (`City, Fort, Camp, Dock`) và dân sự P3 (`max_hp = 0`); chiếm công trình ngay khi hạ hết quân đồn trú; `FogDisk` bật/tắt theo `StageDef.enable_fog` (bật ở `10101`). | **Mở rộng P3+ (`D-04`, `D-05`, `D-07`):** Cựu binh mang EXP qua màn, lệnh `Replenish`, bản đồ Conquest Bắc–Nam, hệ thống F2P thân thiện và xuất binary Web/Android ở Pha 6. |
| **Lộ trình Gitflow 6 Pha & Asset Tạm GC Rome (`DEC-030`):** Dựng lại từ đầu qua Gitflow (`main` / `develop` / `feature/*` / `release/*`); Pha 0–4 dùng `.tres` tạm tại `res://assets_placeholder/gc_rome/` (cấm `.bin` parser runtime); Pha 5 dừng hỏi người dùng (`DEC-022`) dựng Mẫu B Đại Việt tại `res://assets_clean/daiviet/`; Pha 6 `AssetIpAuditor --strict-release`. | **Tầm nhìn cản địa hình (`OPEN`):** Khả năng địa hình cao/rừng che khuất tầm nhìn sương mù hiện để mở (`FogDisk` v4.0 dùng hình tròn bán kính `view_range`). |

---

## 3. Bảng Ánh xạ Gộp từ GDD v3.5 sang GDD v4.0

| Tệp GDD v3.5 cũ (trong `docs/archive/gdd_v3.5/`) | Tệp GDD v4.0 mới (`docs/gdd/`) |
|---|---|
| `README.md`, `00_overview/document_control.md`, `00_overview/CHANGELOG_3.3_to_3.4.md` | [00_index.md](00_index.md) |
| `00_overview/product_summary.md`, `01_vision_player/vision_pillars.md`, `01_vision_player/player_experience.md` | [01_overview_vision.md](01_overview_vision.md) |
| `02_gameplay_systems/core_loop.md`, `02_gameplay_systems/game_modes.md` | [02_core_loop_modes.md](02_core_loop_modes.md) |
| `mechanics/combat_formulas.md`, `mechanics/morale_and_status.md`, phần chiến đấu của `02_gameplay_systems/battlefield_rules.md` | [03_combat_rules.md](03_combat_rules.md) |
| `02_gameplay_systems/units_commanders.md` | [04_units_generals.md](04_units_generals.md) |
| `mechanics/hex_grid_pathfinding.md`, phần địa hình/ZoC/thủy chiến của `02_gameplay_systems/battlefield_rules.md` | [05_maps_terrain_buildings.md](05_maps_terrain_buildings.md) |
| `ai/ai_decision_matrix.md`, `03_content_presentation/ai_difficulty.md` | [06_ai.md](06_ai.md) |
| `02_gameplay_systems/factions_economy.md`, `mechanics/battlefield_economy.md`, `02_gameplay_systems/meta_progression.md`, `progression/generals_and_meta_economy.md` | [07_economy_progression.md](07_economy_progression.md) |
| `03_content_presentation/historical_framework.md`, `level_design/scenario_scripting_and_events.md`, phần tường thuật của `03_content_presentation/audio_visual_narrative.md` | [08_scenarios_history_narrative.md](08_scenarios_history_narrative.md) |
| `03_content_presentation/ui_ux.md`, phần UI/FSM/Inspector của `ui_ux/battle_ui_and_rendering.md` | [09_ui_ux.md](09_ui_ux.md) |
| Phần mỹ thuật của `03_content_presentation/audio_visual_narrative.md`, 16 lớp kết xuất & `UnitView` của `ui_ux/battle_ui_and_rendering.md` | [10_art_style.md](10_art_style.md) |
| `vfx_sfx/vfx_sfx_and_polish.md`, phần âm thanh của `03_content_presentation/audio_visual_narrative.md` | [11_audio_vfx.md](11_audio_vfx.md) |
| `architecture/data_and_save_system.md`, phần kiến trúc 4 tầng & kiểm thử của `04_production_roadmap/implementation_plan.md` | [12_tech_architecture_data_save.md](12_tech_architecture_data_save.md) |
| `DEC-022`, `DEC-028`, quy trình sản xuất & kiểm định `AssetIpAuditor` (mở rộng mới theo khung chuẩn) | [13_asset_pipeline_ip.md](13_asset_pipeline_ip.md) |
| `04_production_roadmap/production_scope_mvp.md`, `04_production_roadmap/risks_open_decisions.md`, phần lộ trình `R1–R5` & `M1` của `04_production_roadmap/implementation_plan.md` | [14_production_roadmap_risks.md](14_production_roadmap_risks.md) |
| `00_overview/conventions_glossary.md`, `appendices/appendix_c_extended_glossary.md` | [appendices/glossary.md](appendices/glossary.md) |
| `appendices/appendix_b_sources.md` | [appendices/sources.md](appendices/sources.md) |
| `appendices/appendix_a_benchmark_matrix.md` | [appendices/benchmark.md](appendices/benchmark.md) |

---

## 4. Nhật ký Tiến hóa Phiên bản (`v3.3 → v4.0`)

| Phiên bản | Ngày | Thay đổi trọng tâm |
|---|---|---|
| **3.3 – 3.4.1** | 13–18/11/2026 | Chuyển từ tài liệu đơn khối sang module hóa; chốt Godot 4.7 + GDScript 2.0 + `gl_compatibility` (Web + Android 60 FPS); chuẩn hóa Slice-01 `10101` và chính sách F2P thân thiện (`D-07`). |
| **3.5** | 21/11/2026 | Tái kiến trúc Editor-First 4 tầng (`DEC-021..DEC-027`); bỏ `CombatPreviewBox`/`AimingTarget`, chuyển sang `UnitInspector` + đánh ngay 1 chạm; đặt cổng dừng `R4` chọn mỹ thuật. |
| **4.0** | 29/11/2026 | **Tái cấu trúc phẳng chuẩn ngành (`00`–`14` + `appendices/`) & Đồng bộ hệ cơ chế sát cấu trúc GC Rome (`DEC-028`, `DEC-029`, `DEC-030`):** (1) Thay `RollFactor 80–100%` bằng `[min_attack, max_attack]`; (2) Thêm Rụng cờ thu hẹp `total_max_hp` + `StrengthTable (1..300%)`; (3) Dùng đường cong giáp bão hòa + `pct_round`; (4) Bảng `MoraleTable` 4 bậc & bỏ giới hạn 1 phản kích/vòng; (5) EXP & 6 cấp `ArmyLevelTable` trong trận; (6) Hợp nhất `FacilityDef` cho công trình có HP, che chắn đồn trú & hồi máu; (7) Bật sương mù `FogDisk` theo `StageDef.enable_fog`, bỏ chặn LOS vật lý; (8) Bổ sung `AIArchetypeDef` + hàng đợi theo nhịp; (9) Dựng lại từ đầu theo **Gitflow 6 Pha**, tận dụng sâu Godot 4.7 Native (`AStar2D`, `TileSet` Custom Data Layers, `AudioStreamPolyphonic`/`Randomizer`/`Interactive`) và dùng tạm asset *GC Rome* chuyển đổi sang `.tres` trong `res://assets_placeholder/gc_rome/` ở Pha 0–4 trước khi thay sang Mẫu B Đại Việt ở Pha 5–6. |
