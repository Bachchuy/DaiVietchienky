# 14. Lộ trình Sản xuất, Phạm vi MVP & Quản trị Rủi ro

[← Quay lại Mục lục GDD](00_index.md)

---

## 14.1. Nguyên tắc Phạm vi & Các Mốc Sản xuất (`P0–P5`)

Toàn bộ dự án ưu tiên chất lượng cốt lõi theo chuỗi: `Điều quân đầm tay` $\to$ `UnitInspector minh bạch & đánh 1 chạm` $\to$ `60 FPS Web/Android` $\to$ `Biên tập Editor-First`. Triển khai cuốn chiếu: **Slice-01 Bạch Đằng (`10101`)** $\to$ **Release MVP Thời Trần (`10101–10106`)** $\to$ từng *Era Pack* từ thời dựng nước đến Tây Sơn.

| Milestone | Trọng tâm Thiết kế & Nội dung | Tiêu chí Vượt cổng (`Exit Criteria`) |
|---|---|---|
| **P0 — Greybox** | Lưới Hex `Pointy-topped`, camera 60 FPS, mô phỏng bàn cờ cơ bản. | Kiểm chứng tỷ lệ `12×10`, thao tác chạm/click cơ bản. |
| **P1 — Core Tactical** | Vòng lặp 7 pha, Combat v4.0 (`[min, max]`, `StrengthTable`, giáp bão hòa, phản kích mỗi đòn), `MoraleTable` 4 bậc, `ZoC`/`CoC`, EXP 6 cấp & Công trình có HP. | Đánh trọn 1 trận thử nghiệm; Undo 1 bước & Deterministic Replay khớp 100%. |
| **P2 — Vertical Slice (`10101`)** | Hoàn chỉnh màn **Bạch Đằng 1288 (`10101`)**: bật `enable_fog`, Trại Vạn Kiếp + Bến `SignalDock (2, 8)`, `MapPhase_TideFall` Vòng 4, AI Archetype, đồng bộ GDD v4.0 qua `release/v0.2.0-slice01`. | Đạt kiểm thử tự động + **Playtest độc lập `[D-17]` (`>= 4/5` người chơi ngoài dev hiểu đúng luật & nguyên nhân thắng/thua)**. |
| **P3 — Alpha** | Bật `enable_economy = true` (`Coin/Food/Tech/Mana`, `MealFood` theo cờ còn sống, lệnh `Replenish`), `Veteran Corps` mang EXP qua màn, mở rộng 3–4 màn Thời Trần. | Hậu cần tạo đánh đổi rõ rệt, trận không vượt quá 25 phút. |
| **P4 — Beta** | Đủ 6–8 màn Thời Trần, Tutorial, Codex; vượt **Asset IP Gate** (100% asset sạch Mẫu B); tối ưu Wasm/Android; khung F2P thân thiện (`D-07`). | Mọi kịch bản có `Dossier` duyệt; 60 FPS ổn định trên Web & Android. |
| **P5 — Release MVP 1.0** | Phát hành chính thức **Gói Chiến dịch Thời Trần** trên **Web + Android + Windows Desktop** (không Gacha). | `0` lỗi Crash/Soft-lock/Desync; đạt toàn bộ chỉ số UX ([appendices/benchmark.md](appendices/benchmark.md)). |

---

## 14.2. Lộ trình Tái thiết theo Gitflow 6 Pha (`DEC-030`)

Sau khi dọn sạch mã nguồn v3.5 cũ trên `main`, toàn bộ dự án được xây dựng lại từ đầu bám sát GDD v4.0 theo chuẩn **Godot 4.7 Native-First** qua mô hình **Gitflow** (`main` giữ tag ổn định; `develop` tích hợp; mỗi task làm trên `feature/p<pha>-<slug>`):

| Pha / Nhánh Release | Hạng mục Trọng tâm & Tiêu chí Kiểm chứng |
|---|---|
| **Pha 0 (`v0.0.0`)**<br/>`feature/p0-*` | `P0-T1`: Khung thư mục 4 tầng, `InputMap`, `default_bus_layout.tres`, `GdTestCase` & `run_tests.gd`.<br/>`P0-T2`: Công cụ offline chuyển đổi tạm asset *GC Rome* sang `.tres` / `SpriteFrames` / `AnimationLibrary` chuẩn Godot tại `res://assets_placeholder/gc_rome/` (không mang parser `.bin` vào runtime). |
| **Pha 1**<br/>`feature/p1-*` | `P1-T1`: Toàn bộ Custom `Resource` (`.tres`) v4.0 (`TroopDef`, `GeneralDef`, `FacilityDef` hợp nhất, `StageDef`, `StrengthTableDef`, `MoraleTableDef`, `UnitLevelTableDef`, `AIArchetypeDef`, `DataRegistry`) + bộ `.tres` màn `10101`.<br/>`P1-T2`: `HexMath`, `BattleMapState` (9 địa hình, công trình có `building_hp`, `FogDisk`), `HexGridNavigator` dùng `AStar2D` gốc Godot (`ZoC`/`CoC`, bỏ chặn LOS vật lý, chặn địch ẩn). |
| **Pha 2**<br/>`feature/p2-*` | `P2-T1`: `SeededRng`, `UnitCombatState`, `BattleUnit` (`Stack Shrink`, EXP/6 cấp), `CombatResolver` (công thức v4.0 + phản kích không giới hạn lần/vòng `75%`).<br/>`P2-T2`: `BattleGameController` (7 pha), `MarchCommand` (Undo 5 điều kiện), `BattleSaveManager` (JSON 2 tầng `user://saves/`). |
| **Pha 3 (`release/v0.1.0-sim-core`)**<br/>`feature/p3-*` | `P3-T1`: `ScenarioEventManager`, `ScenarioVictoryEvaluator` & màn `10101` (`enable_fog`, Trại Vạn Kiếp + Bến Hiệu Lệnh, `MapPhase_TideFall` Vòng 4).<br/>`P3-T2`: Utility AI 3 pha + `AIArchetypeDef` + quán tính hành vi + hàng đợi theo nhịp.<br/>Chốt `release/v0.1.0-sim-core`: `--stress` 100 trận AI-vs-AI & Replay 50 lượt khớp 100%. |
| **Pha 4 (`release/v0.2.0-slice01`)**<br/>`feature/p4-*` | `P4-T1`: `BattleSession` + `BattleInputFSM` 7 trạng thái (đánh ngay 1 chạm `DEC-026`).<br/>`P4-T2`: `TileSet` Custom Data Layers + `TileMapLayer` + `@tool` `stage_10101_map.tscn` + `unit_view.tscn` + `BattleCameraController` (`StrategicZoom`).<br/>`P4-T3`: `theme.tres` + `.tscn` HUD (`UnitInspector` v4.0, `fast_ai`), `CombatJuiceHelper`, `AudioStreamPolyphonic`/`Randomizer`/`Interactive`, `main_menu.tscn`, `test_battle_smoke_e2e.gd`.<br/>Chốt `release/v0.2.0-slice01`: `--stress` + `F5` + Playtest `[D-17]`. |
| **Pha 5**<br/>`feature/p5-*` | `P5-T1` (**🛑 `DEC-022`**): Dừng hỏi người dùng, dựng bộ asset Đại Việt Mẫu B (Cutout Rig, Chiến thuyền, Bãi cọc, Công trình, UI) vào `res://assets_clean/daiviet/` thay dần `assets_placeholder/gc_rome/`.<br/>`P5-T2`: Kinh tế chiến trường P3 (`MealFood` theo `num_stacks`, `Starvation`, `Replenish`, `Veteran Corps`). |
| **Pha 6 (`release/v1.0.0-mvp`)**<br/>`feature/p6-*` | `P6-T1`: 5 màn Thời Trần (`10102–10106`), `CampaignMenu`, Tutorial ngữ cảnh & Codex.<br/>`P6-T2`: Xóa sạch `res://assets_placeholder/gc_rome/`, chạy `AssetIpAuditor --strict-release` (`0%` placeholder) & tối ưu export Web/Android **60 FPS**. |

---

## 14.3. Đặc tả Slice-01 (`10101`) & DoD `[D-17]`

* **Slice-01 (`stage_id: 10101` — Bình Lệ Nguyên 1258 theo `DEC-031`):** `16×12` hex, **`enable_fog = true`**, có Lũy Bình Lệ (`fort_binh_le`) & Trại Mông Cổ (`camp_mong_co`). Đầu Vòng 4 chạy phục binh rừng Bình Lệ (`evt_10101_forest_ambush`, Lê Phụ Trần `1009` tiếp viện + sĩ khí). *(Màn thủy chiến Bạch Đằng 1288 chuyển sang `10303` Chương 3).*
* **Thắng:** Hạ Ô Mã Nhi khi giữ `SignalDock (2, 8)` *(thắng tức thì)* hoặc giữ `SignalDock (2, 8)` hết lượt 10 & diệt `>= 75%` địch. **Thua:** Mất `SignalDock`, hạ Trần Quốc Tuấn, sạch quân ta hoặc quá 10 lượt. **3 Sao:** `1★ Thắng` | `2★ <= 8 lượt` | `3★ Tổn thất HP <= 20%`.
* **DoD (`[D-17]`):** Tự chơi trọn vẹn không cần dev giải thích; `UnitInspector` & `CombatLog` khớp 100% `sim/`; Replay cùng seed trùng khớp 100%; AI `< 3s` không soft-lock; `>= 60 FPS`; gắn nhãn sử liệu/fixture chuẩn; **`>= 4/5` người chơi ngoài dev** vượt qua Playtest độc lập.

---

## 14.4. Danh mục Rủi ro Cốt lõi & Giải pháp

| Nhóm rủi ro | Mô tả rủi ro | Giải pháp giảm thiểu |
|---|---|---|
| **1. IP Risk (Nghiêm trọng)** | Kho R&D `Assets/` cũ hoặc bộ placeholder `assets_placeholder/gc_rome/` (Pha 0–4) lọt vào bản phát hành. | Cô lập `Assets/`, chỉ dùng `assets_placeholder/gc_rome/` ở bản dev Pha 0–4; Pha 5 dựng Mẫu B sạch (`assets_clean/daiviet/`) và Pha 6 chạy `AssetIpAuditor --strict-release` kiểm tra `0%` placeholder. |
| **2. Cân bằng Bộ số `Fixture` v4.0 (Cao)** | Thay đổi đồng thời Rụng cờ (`Stack Shrink`), bỏ giới hạn 1 phản kích/vòng, đường cong giáp mới và tường thành có HP dễ làm lệch nhịp thắng `<= 8` lượt ở `10101`. | Chạy mô phỏng AI-vs-AI (`--stress`) ở `release/v0.1.0-sim-core` & `release/v0.2.0-slice01` và đo Playtest `[D-17]`; tinh chỉnh trực tiếp các bảng `.tres` (`StrengthTable`, `MoraleTable`, `FacilityDef`) trong Inspector mà không cần sửa code lõi. |
| **3. Hiệu năng Web/Android 60 FPS (Cao)** | Giới hạn WebGL2, IndexedDB lag khi save liên tục và Draw Calls. | `gl_compatibility`, Texture Atlas Cutout Rig, `StrategicTokenLayer` (`zoom < 0.65`), `CPUParticles2D` + Audio Pool, chỉ Auto-Save ở ranh giới lượt phe / Pause. |
| **4. Scope Creep Đa Thời Kỳ & Sử liệu** | Tham vọng từ dựng nước đến Tây Sơn làm dàn trải nguồn lực; chi tiết cổ đại thiếu tư liệu. | Cuốn chiếu từng *Era Pack* (chốt `10101` rồi mới Thời Trần); tách `Evidence grade` (`A–D`) khỏi `modeling_type`. |
| **5. Chơi co cụm / Hiểu nhầm RNG** | Thủ quanh bến chờ hết giờ; nghi ngờ AI gian lận trong sương mù. | Mốc 2★ (`<= 8` lượt) + diệt `>= 75%` địch; bỏ đánh trượt (`miss`), `UnitInspector` minh bạch, AI dùng `AIVisibleMapView` không map-hack. |

---

## 14.5. Tổng hợp Quyết định Khóa (`LOCKED`) & Còn Mở (`OPEN`)

### Quyết định Đã Khóa (`D-01..D-14`, `DEC-021..DEC-030`)
* **`D-01`:** Turn-Based Hex Wargame (`Pointy-topped Axial`), không RTS.
* **`D-02`:** Historical Scenario khóa `Preset Loadout`; tự do ở Conquest/Domination/Free Replay.
* **`D-03`:** Cuốn chiếu Slice-01 (`P2`) $\to$ Gói Thời Trần (`P5`) $\to$ *Era Pack* tiếp theo.
* **`D-06, D-09, D-10, DEC-023, DEC-024, DEC-030`:** Godot 4.7, thuần GDScript 2.0 `<= 400 dòng/script`, `gl_compatibility`, Web + Android 60 FPS, kiến trúc 4 tầng `.tres` + `@tool` `.tscn`, tận dụng sâu Godot 4.7 Native (`AStar2D`, `TileSet` Custom Data Layers, `SpriteFrames`/`AnimationLibrary`, `InputMap`, `AudioStreamPolyphonic`/`Randomizer`/`Interactive`), phát triển qua **Gitflow 6 Pha**.
* **`D-11, DEC-026, DEC-029`:** `SeededRng` tất định, không `miss`, bỏ `CombatPreviewBox` & `AimingTarget`, dùng `UnitInspector` + đánh 1 chạm; công thức v4.0 (`[min, max]`, Rụng cờ + `StrengthTable`, giáp bão hòa, phản kích không giới hạn lần/vòng `75%`, EXP 6 cấp trong trận, công trình `FacilityDef` có HP, sương mù `FogDisk`, bỏ chặn LOS vật lý).
* **`D-12, D-13, D-14`:** `ZoC`/`CoC`, `Flank`, 4 bậc Enum Sĩ khí `MoraleTable` (`HIGH/NORMAL/LOW/CHAOS`), bãi cọc `StakedWater` đầu Vòng 4 (`MapPhase_TideFall`).
* **`DEC-022, DEC-027, DEC-028, DEC-030`:** Pha 0–4 dùng tạm asset *GC Rome* chuyển đổi sang `.tres` tại `res://assets_placeholder/gc_rome/` (không `.bin` runtime); Pha 5 dừng hỏi người dùng dựng Mẫu B Đại Việt; Pha 6 kiểm định `AssetIpAuditor --strict-release` (`0%` placeholder); test gọn `--suite`/`--stress`.

### Quyết định Còn Mở (`OPEN`)
| ID | Nội dung mở | Phương án mặc định (`Default`) | Mốc chốt |
|---|---|---|---|
| **`D-04`** | Bản đồ chiến lược Conquest (Hex lớn hay Node/Tỉnh) | Bản đồ Node/Tỉnh kết nối vào trận Hex | Trước Gate `P3` |
| **`D-05`** | Độ sâu kinh tế vĩ mô & ngoại giao Conquest | Tối giản (Tiền, Lương, Tuyển quân, Liên minh/Chiến tranh) | Trước Gate `P3` |
| **`D-07`** | Thông số Pity chiêu mộ & gói hỗ trợ hậu MVP *(nguyên tắc F2P thân thiện đã LOCKED)* | MVP không Gacha; P4+ chiêu mộ đủ mọi phẩm tướng qua `Jade`/`Merit` + Pity | Trước Gate `P4` |
| **`D-08`** | Hội đồng thẩm định sử học & gỡ nhãn `fixture` từng màn | Giữ `fixture / abstraction` đến khi duyệt `Dossier` | Trước `P2` / `P4` |
| **`D-15, D-16`** | Bán kính sốc mất Tướng (`2/3 hex`) & cân bằng chống co cụm màn `10101` sau công thức v4.0 | Điều chỉnh qua `.tres` ở `release/v0.1.0-sim-core` / `v0.2.0-slice01` | Gate `P2` |
| **`D-17`** | Nghiệm thu Playtest độc lập (`>= 4/5` người chơi ngoài dev) | Tổ chức sau khi hoàn tất `release/v0.2.0-slice01` | Gate `P2` |
| **`D-18`** | Chốt hoàn thiện mẫu B Đại Việt trên cảnh Bạch Đằng & phạm vi che sương mù bởi địa hình cao | Pha 5 (`P5-T1`) dừng hỏi người dùng dựng Mẫu B; sương mù tạm dùng đĩa tròn `FogDisk` | Pha 5 (`P5-T1`) / P3 |
