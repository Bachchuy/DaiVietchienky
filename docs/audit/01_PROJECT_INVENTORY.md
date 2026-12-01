# 01 — KIỂM KÊ DỰ ÁN & BASELINE (PROJECT INVENTORY)

Bằng chứng gốc được ghi nhận tại [00_baseline.txt](evidence/00_baseline.txt) và [00_baseline_hashes.txt](evidence/00_baseline_hashes.txt).

---

## 1. Thông tin Workspace & Git Baseline

| Hạng mục | Giá trị xác minh |
|---|---|
| **Workspace** | `d:\code\VietNamHistoryStrategy` |
| **Git Branch** | `develop` |
| **Commit HEAD** | `b1d1679b6d690b92070f6d8c1ab21c6769d47e18` (`Merge branch 'release/v0.2.0-slice01' into develop`) |
| **Tags** | `v0.0.0-gdd-v4`, `v0.1.0-sim-core`, `v0.2.0-slice01` |
| **Remote** | `origin https://github.com/Bachchuy/DaiVietchienky.git` *(trạng thái public/private chưa xác minh từ môi trường cục bộ)* |
| **Worktrees** | `d:/code/VietNamHistoryStrategy` (`[develop]`), `D:/code/VietNamHistoryStrategy-Rebuild` (`[codex/bach-dang-rebuild]`, commit `defa55a`) |
| **Nhánh local tồn đọng** | 12 nhánh đã merge/cũ (`feature/p0..p4`, `release/v0.1.0-sim-core`, `release/v0.2.0-slice01`) + `main` + `develop` + `codex/bach-dang-rebuild` |
| **Working tree ban đầu** | Chỉ có 2 mục untracked: `.repomix/` và `repomix-output.xml` (`2.14 MB`) |
| **Tổng file Git-tracked** | **789** file (`743` file trong phạm vi kiểm toán; `46` file thuộc `docs/archive/` và `.agents/` được loại trừ có chủ đích) |
| **Thư mục gitignored** | `Assets/` (`4,244` file tham chiếu cũ, có `.gdignore`), `.godot/`, `godot.cmd`, `tools/_cache/` |

---

## 2. Thống kê thành phần toàn Workspace

### 2.1. Phân bố tệp Git-tracked theo thư mục cấp 1

| Thư mục | Số tệp Git-tracked | Vai trò thực tế |
|---|---:|---|
| `assets_placeholder/` | 253 | Tài nguyên tạm tách từ *GC Rome* (`19.21 MB`: ảnh `.webp`, `.tres`, `.wav`, `.mp3`, `.import`) |
| `assets_clean/` | 173 | Hỗn hợp: `daiviet/` (map + 2 chân dung), `emblems/`, `shaders/`, cộng `hexcrown/` (111 file cũ), `gpt_bach_dang/`, `units/spearman_demo/`, `maps/`, `audio/`, `icons/` |
| `data/` | 92 | `registry.tres`, `defs/*.gd`, `defs/**/*.tres`, `stages/10101_binh_le_nguyen/*`, `maps/vietnam_master_map.res` |
| `docs/` | 62 | `docs/gdd/*`, `docs/art/art_style_guide.md`, `docs/assets/`, `docs/archive/*` |
| `sim/` | 52 | 21 file `.gd` thuần `RefCounted` + `.uid` + `.gitkeep` |
| `game/` | 43 | `battle.tscn`, `battle_session.gd`, `battle_input_fsm.gd`, `map/`, `units/`, `effects/` |
| `tests/` | 34 | `run_tests.gd`, `gd_test_case.gd`, 15 file `test_*.gd` + `.uid` |
| `ui/` | 32 | `ui/common/` (`theme.tres`, `modal_frame`), `ui/battle_hud/`, `ui/campaign/` |
| `<root>` | 15 | `project.godot`, `export_presets.cfg`, `default_bus_layout.tres`, `LICENSE` (GPL-3.0), `AGENTS.md`, `ASSETS.md`, `DECISIONS.md`, `README.md`, `STATE.md`, `TASKS.md`, `icon.svg`, `.gitignore`, `.gitattributes`, `.editorconfig` |
| `.agents/` | 11 | Cấu hình skills/plugins cục bộ (loại trừ) |
| `tools/` | 9 | Script `.gd` và `.py` sinh dữ liệu/asset offline |
| `scenes/` | 7 | `main_menu.tscn/.gd`, `map_preview.tscn/.gd` |
| `autoload/` | 5 | `audio_service.gd`, `scene_router.gd` + `.uid`/`.gitkeep` |
| `.ai/` | 1 | `.ai/HANDOFF.md` |

### 2.2. Thống kê các loại tệp kỹ thuật trong phạm vi kiểm toán (`743` file tracked)

- **GDScript (`.gd`):** `97` file (toàn bộ `<= 400` dòng; lớn nhất: `sim/map/battle_map_state.gd` = `400` dòng, `game/battle/units/unit_view.gd` = `399` dòng, `game/battle/map/battle_map_view.gd` = `390` dòng, `tools/build_seed_data_tres.gd` = `385` dòng, `ui/battle_hud/recruit_modal.gd` = `378` dòng).
- **Scenes (`.tscn`):** `14` file (`main_menu`, `map_preview`, `battle`, `battle_map`, `unit_view`, `modal_frame`, `top_bar`, `command_dock`, `unit_inspector`, `recruit_modal`, `battle_modals`, `campaign_screen`, `stage_briefing_screen`, `stage_10101_map`).
- **Resources (`.tres` + `.res`):** `176` `.tres` + `1` `.res` (`vietnam_master_map.res`).
- **Shaders (`.gdshader`):** `6` file (`3` trong `assets_clean/shaders/`, `3` trong `assets_clean/hexcrown/shaders/`).
- **Autoloads:** `2` (`AudioService` → `res://autoload/audio_service.gd`, `SceneRouter` → `res://autoload/scene_router.gd`).
- **Addons:** `0` (không có thư mục `addons/`).
- **External Dependencies:** Không có plugin runtime; công cụ offline phụ thuộc Python (`tools/*.py`, Pillow cho sinh tileset/import GC Rome, dữ liệu nền địa lý `vietnam_master_map.res` ghi nhận nguồn MIT `sycu8/vnciv`).
- **Build Configurations:** `project.godot` (`4.7`, `GL Compatibility`), `export_presets.cfg` (`Web` và `Android`), `default_bus_layout.tres`.

---

## 3. Entry Points & Luồng điều hướng thực tế

1. **Main Entry (`project.godot:14`):** `run/main_scene="res://scenes/main_menu.tscn"` (`MainMenuScreen`).
2. **Luồng chơi chính (`SceneRouter`):**
   - `scenes/main_menu.tscn` → `ui/campaign/campaign_screen.tscn` (`CHIẾN DỊCH`) hoặc nhảy thẳng `game/battle/battle.tscn` (`TIẾP TỤC TRẬN` nếu tồn tại `user://saves/battle_session.json`).
   - `ui/campaign/campaign_screen.tscn` → `ui/campaign/stage_briefing_screen.tscn` (`stage_id = 10101`) → `game/battle/battle.tscn`.
3. **Preview Entry (công cụ kiểm thử thị giác):** `scenes/map_preview.tscn` (không nối vào luồng menu chính, dùng để xem trước `vietnam_master_map.res` hoặc `stage_10101`).
4. **Headless Test Entry:** `tests/run_tests.gd` (kế thừa `SceneTree`).
5. **Offline Tooling Entry:** `tools/build_placeholder_tres.gd`, `tools/build_seed_data_tres.gd`, `tools/build_vnciv_map_resources.gd`, `tools/import_rome_placeholders.py`, `tools/import_vnciv_world_map.py`, `tools/generate_vnciv_tileset.py`.

---

## 4. Phân loại Code/Asset đang dùng vs Thử nghiệm vs Không tham chiếu

Theo kết quả quét tham chiếu tĩnh ([05_orphans_scripts.txt](evidence/05_orphans_scripts.txt) & [06_orphans_assets.txt](evidence/06_orphans_assets.txt)):

- **Scripts (`.gd`):** `78/97` script thuộc runtime/data được tham chiếu trực tiếp. `19` script có `0` tham chiếu ngoài đều là `tests/*` (`16`) và `tools/*` (`3`) — **không có `.gd` mồ côi trong thư mục game**. Tuy nhiên tồn tại **code/node chết bên trong các file đang sống**:
  - `data/stages/10101_binh_le_nguyen/stage_10101_map.tscn` (scene 5 dòng không được `battle.gd` hay `stage_10101.tres` nạp).
  - `GroundLayer` và `FogOfWarLayer` trong `game/battle/map/battle_map.tscn:27,71` (đặt `visible = false`; `FogOfWarLayer` hoàn toàn không dùng).
  - `Seg1..Seg3` trong `game/battle/units/unit_view.tscn:67-80` (luôn bị `queue_free()` trong lần sync đầu để tạo động).
  - `BattleSaveManager.save_player_profile` / `load_player_profile` (chỉ gọi trong test, chưa nối runtime).
  - `TacticDef` / `CodexEntryDef` (nạp trong `registry.tres` nhưng chưa nối vào gameplay/UI).
  - `HexGeometryBuilder.build_ridge_bridges`, `CommandDock.set_can_inspect`, `UnitInspectorPanel.show_inspection`, `HexGridNavigator.find_strategic_path` (0 caller trong runtime).
- **Shaders (`.gdshader`):** Chỉ `2/6` shader thực sự dùng trong runtime (`assets_clean/shaders/faction_tint.gdshader` và `water_flow.gdshader`). `4/6` shader còn lại (`hit_flash.gdshader` và 3 shader trong `assets_clean/hexcrown/shaders/`) không được dùng.
- **Assets (`assets_placeholder/` + `assets_clean/`):** Trong `280` tệp nội dung (`21.88 MB`, loại trừ `.import`/`.uid`/`.md`/`.txt`), chỉ `102` tệp có tham chiếu text/UID trực tiếp trong `.gd/.tscn/.tres`; **`178` tệp (`2.41 MB`) là orphan hoặc di sản R3/R4 chưa dọn** (gồm `assets_clean/hexcrown/*` 56 asset gốc, `assets_clean/gpt_bach_dang/*`, `assets_clean/units/spearman_demo/*`, `assets_clean/maps/*`, `assets_clean/audio/*`, `assets_clean/icons/*`, cộng thêm các file không dùng trong `assets_placeholder/gc_rome/`, lưu ý `MapPropLayer` và `BattleMapView` có nạp động một phần `terrain/*.tres` và `facilities/*.tres` theo thư mục nên số orphan thực tế của placeholder thấp hơn con số text-grep một chút).

---

## 5. Kiểm tra nhất quán Git – Tài liệu – Implementation

1. **Mâu thuẫn nhận dạng Vertical Slice (`DOC-01`):** `README.md:3` và `docs/gdd/00, 01, 14` mô tả Slice-01 là *Đại Chiến Bạch Đằng 1288* (`12×10`, `enable_economy = false`), nhưng `STATE.md:5`, `stage_10101.tres:717-722` và bản chạy thực tế là *Bình Lệ Nguyên 1258* (`16×12`, `enable_economy = true`).
2. **Mâu thuẫn đường dẫn Asset (`DOC-01`):** `README.md:25,44` mô tả `Assets/` như kho placeholder của dự án, nhưng thực tế `Assets/` đã bị `.gitignore` + `.gdignore`, còn placeholder thực tế chạy nằm trong `assets_placeholder/gc_rome/` (đang được Git theo dõi!).
3. **Mâu thuẫn Test Suite (`TST-01`):** Bảng định tuyến `AGENTS.md:6-19` liệt kê `23` tên `--suite=`, nhưng `10/23` trả về `EXIT=1 | FAIL: No matching test files found` ([03_suite_alias_check.log](evidence/03_suite_alias_check.log)), và fast suite chạy `16.09s–22.45s` thay vì `< 2s`.
4. **Mâu thuẫn trạng thái Platform (`DOC-01`):** `STATE.md:22` ghi *"Máy Windows chưa cài Godot 4.7.2 Export Templates"*, nhưng kiểm tra thực tế tại `%APPDATA%\Godot\export_templates\4.7.2.stable` xác nhận **đã cài** ([10_platform_check.txt](evidence/10_platform_check.txt)).
5. **Mâu thuẫn Công cụ Bảo vệ IP (`AST-01`):** `STATE.md:21`, `AGENTS.md:28` và `DECISIONS.md` nhắc `AssetIpAuditor --strict-release`, nhưng công cụ này chưa hề được viết trong repo.
