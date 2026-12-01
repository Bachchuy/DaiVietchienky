# 17 — BÁO CÁO ĐỘ BAO PHỦ KIỂM TOÁN (AUDIT COVERAGE REPORT)

---

## 1. Thống kê Tệp trong Phạm vi Kiểm toán

- **Tổng số tệp được Git theo dõi (`git ls-files`):** `789` tệp.
- **Loại trừ có chủ đích (`46` tệp tracked + các thư mục không tracked):**
  - `docs/archive/**` (`35` tệp) và `.agents/**` (`11` tệp) — bị loại trừ theo quy định phạm vi trong `AGENTS.md` và kế hoạch kiểm toán.
  - Các mục không tracked trên đĩa: `Assets/` (`4,244` tệp tham chiếu cũ có `.gdignore`), `.godot/`, `godot.cmd`, `repomix-output.xml`, `.repomix/`, `tools/_cache/`.
- **Tổng số tệp trong phạm vi kiểm toán (`In-scope tracked`):** **`743` tệp**.

### Bảng phân tích theo Nhóm Tệp

| Nhóm tệp | Tổng in-scope | Đã phân tích trực tiếp (đọc / kiểm tra mã nguồn) | Đã quét tự động (load/hash/grep/metadata) | Chưa phân tích sâu nội dung | Tỷ lệ bao phủ |
|---|---:|---:|---:|---:|---|
| **GDScript (`.gd`)** | **97** | **97** | 97 | 0 | **100%** (100% in-scope code đọc bởi chủ thể & subagents) |
| **Scenes (`.tscn`)** | **14** | **14** | 14 | 0 | **100%** |
| **Shaders (`.gdshader`)** | **6** | **6** | 6 | 0 | **100%** |
| **Cấu hình & Tooling (`.godot`, `.cfg`, `.py`, `.toml`, `.tres` bus, `LICENSE`)** | **10** | **10** | 10 | 0 | **100%** |
| **Data & Asset Resources (`.tres` + `.res`)** | **177** | **31** *(registry, stage_10101, tables, tilesets, frames/ui mẫu)* | **177** *(ResourceLoader + ext/uid + ref scan)* | 146 *(chủ yếu các `.tres` đơn lẻ `facilities/*.tres`, `frames.tres` lặp cấu trúc)* | **100% quét tự động / 17.5% đọc thủ công** |
| **Tài liệu thiết kế & quản trị (`.md`)** | **33** | **20** *(`README`, `AGENTS`, `STATE`, `TASKS`, `DECISIONS`, `ASSETS`, `.ai/HANDOFF`, `docs/art/art_style_guide`, `docs/gdd/00..14` trọng yếu)* | 33 | 13 *(`docs/gdd/appendices/*`, `ASSET_CATALOG.md`, vài file phụ)* | **60.6% đọc thủ công / 100% kiểm kê** |
| **Hình ảnh & Âm thanh nhị phân (`.png`, `.webp`, `.wav`, `.ogg`, `.mp3`, `.svg`)** | **154** | **16** *(6 mẫu `assets_clean` PNG + 10 screenshot game render trực tiếp)* | **154** *(hash SHA256, orphan ref scan, `.import` settings, kích thước PNG)* | 138 *(chi tiết pixel từng frame `.webp` & nghe từng file âm thanh riêng lẻ)* | **100% quét pipeline / 10.4% kiểm tra thị giác trực tiếp** |
| **Metadata (`.import`, `.uid`, `.gitkeep`, `.editorconfig`, `.gitattributes`)** | **252** | **8** *(mẫu `.import`)* | **252** *(quét `compress/mode`, `mipmaps`, `uid`)* | — | **100% quét tự động** |

> **Tổng kết độ bao phủ:** **100% mã nguồn `.gd`, `.tscn`, `.gdshader`, cấu hình build và test suite** đã được đọc và kiểm tra; **100% (`743/743`) tệp in-scope** đã đi qua ít nhất một lớp quét tự động (`ResourceLoader`, hash, reference scan, secrets scan).

---

## 2. Thống kê Module & Hệ thống đã / chưa kiểm tra

- **Module đã kiểm tra đầy đủ (100%):**
  - `autoload/` (`AudioService`, `SceneRouter`)
  - `sim/` (`math`, `map`, `combat`, `commands`, `loop`, `ai`, `economy`, `scenario`, `save`)
  - `data/defs/` & `data/registry.tres` & `data/stages/10101_binh_le_nguyen/`
  - `game/battle/` (`battle`, `battle_session`, `battle_input_fsm`, `battle_input_rules`, `battle_fx_bridge`, `battle_camera_controller`, `map/*`, `units/*`, `effects/*`)
  - `ui/` (`common`, `battle_hud/*`, `campaign/*`) & `scenes/` (`main_menu`, `map_preview`)
  - `tools/` & `tests/`
- **Module/Thành phần chưa kiểm tra trực tiếp trên môi trường đích:**
  - Runtime trên trình duyệt **Web (HTML5 / WebGL2 / Wasm)** (`NOT ATTEMPTED` do ràng buộc READ-ONLY không chạy export ghi `.import`/cache).
  - Runtime & Build ký số trên thiết bị **Android** (`BLOCKED` do thiếu `ANDROID_HOME` & keystore).
  - Playtest người chơi thực tế không đọc tài liệu ngoài.

---

## 3. Thống kê Kiểm thử đã thực thi

| Hạng mục | Đã chạy | Pass | Fail / Lỗi | Blocked / Not Attempted | Bằng chứng |
|---|---:|---:|---:|---:|---|
| Fast Unit & E2E Smoke Suite | 46 tests (`13` suites) | **46** | **0** | 0 | [01_test_fast.log](evidence/01_test_fast.log) (`22.45s`) |
| Full Assets + Stress Suite | 55 tests (`15` suites) | **55** | **0** | 0 | [02_test_assets_stress.log](evidence/02_test_assets_stress.log) (`373.6s`) |
| `--suite=` Alias Check (`AGENTS.md`) | 23 aliases | **13** | **10** | 0 | [03_suite_alias_check.log](evidence/03_suite_alias_check.log) |
| ResourceLoader + Ext/UID Scan | 293 files | **293** | **0** | 0 | [04_resource_scan.txt](evidence/04_resource_scan.txt) |
| Secrets & Key Scan | 789 tracked files | **789** (`0` hit) | **0** | 0 | [09_secrets_scan.txt](evidence/09_secrets_scan.txt) |
| Sim Bug Repro (`audit_repro_sim.gd`) | 3 scenarios | 2 confirmed (`GPL-01`, `GPL-02`); 1 disproved (`GPL-08`) | — | 0 | [12_sim_repro.txt](evidence/12_sim_repro.txt) |
| Windowed Gameplay + Perf Capture | 10 screens + 180 frames + 6 turns | **OK** | — | 0 | [11_perf_capture.json](evidence/11_perf_capture.json) |
| Web / Android Export & Device Perf | — | — | — | **2** | [10_platform_check.txt](evidence/10_platform_check.txt) |

---

## 4. Các nhận định chưa thể xác minh (`UNVERIFIED`) & Giới hạn Môi trường

1. **Hiệu năng 60 FPS trên Web & Android (`UNVERIFIED`):** Mọi số đo hiện tại (`82.78 FPS`, `350.49 MB` VRAM, `131` draw calls) chỉ hợp lệ trên Windows Desktop RTX 2050.
2. **Trạng thái Public/Private của GitHub Remote (`UNVERIFIED`):** Chỉ thấy URL `https://github.com/Bachchuy/DaiVietchienky.git`, không truy cập API/web GitHub để xác minh quyền truy cập công khai.
3. **Kích thước pixel của 36 tệp `.webp` trong `08_large_textures.txt` (`LIMITATION`):** Script PowerShell đọc IHDR chỉ lấy được kích thước file `.png`, ghi `0x0` cho `.webp` (tuy nhiên kích thước byte của các sheet `.webp` và tổng VRAM runtime `350.49 MB` đã được đo đầy đủ).
4. **Metric `avg_process_ms = 241.292` trong `11_perf_capture.json` (`ANOMALY`):** Không nhất quán với `82.78 FPS` nên đã loại bỏ khỏi kết luận.
5. **Userdata Isolation:** Trong quá trình chạy Godot kiểm thử, engine tự ghi log vào `%APPDATA%\Godot\app_userdata\VietNamHistoryStrategy\logs\godot*.log`; file save gốc của người dùng (`saves/battle_session.json`, `saves/player_profile.json`) hoàn toàn không bị thay đổi nhờ cô lập `save_dir = "user://audit_isolated_saves"`.

---

## 5. Final Independent Review (Vòng Phản Biện Độc Lập — Phase 16)

Vòng phản biện độc lập được thực hiện sau khi hoàn tất bản nháp 18 báo cáo và `audit_findings.json`, đối chiếu ngẫu nhiên **16 cụm trích dẫn `file:dòng`** trực tiếp với mã nguồn:
- **15/16 trích dẫn khớp chính xác 100%** (`combat_resolver.gd:186`, `scenario_event_manager.gd:236-240`, `battle_fx_bridge.gd:102-104`, `unit_view.gd:337` vs `infantry_spearman_frames.tres:222`, `battle.gd:132-138`, `battle_input_fsm.gd:55-84,310-315`, `campaign_screen.gd:54,95`, `battle_map_view.gd:257,272`, `hex_geometry_builder.gd:182-195`, `battle_economy.gd:15-72`, `export_presets.cfg:10,50`, `data/registry.tres:63`, `hex_grid_navigator.gd:77-97,279-287,349-351`, `battle_commands.gd:34,222-267`, `recruit_modal.gd:103-111`).
- **01/16 trích dẫn sai số dòng đã sửa:** `13_ROOT_CAUSE_ANALYSIS.md` trích nhầm `campaign_screen.gd:162-166` (thực tế file có 123 dòng) → đã sửa về `ui/battle_hud/battle_modals.gd:144-153`.
- **Các hiệu chỉnh đồng bộ khác đã thực hiện:** Sửa con số `93.8%` không có nguồn ở `00_EXECUTIVE_SUMMARY.md` thành `100% mã nguồn/scene/shader/config (127/127); 100% quét tự động 743/743 tệp in-scope (94.2% tổng 789 tracked)`; sửa mã cũ `ARC-13/ARC-14` ở `08_PERFORMANCE_AUDIT.md` thành `ARC-08/PRF-01`; chuẩn hóa trường `dependencies` trong `audit_findings.json` về Finding ID; và phân tầng rõ tính chất "Blocker khi công khai/phát hành" cho `SEC-01`.

### Trả lời 8 câu hỏi phản biện bắt buộc (Phase 16)
1. **Đã bỏ sót module quan trọng nào chưa?** Không bỏ sót module mã nguồn nào (`97/97` `.gd`, `14/14` `.tscn`, `6/6` `.gdshader`); nhưng 2 môi trường thực thi mục tiêu (**WebGL2/Wasm** và **Android thật**) là `NOT ATTEMPTED` / `BLOCKED`, `146` `.tres` đơn lẻ mới chỉ quét qua `ResourceLoader`, và chưa diff toàn bộ từng field giữa `registry.tres` nội tuyến và từng `.tres` rời.
2. **Có đang đánh giá dựa trên tài liệu thay vì implementation không?** Không — báo cáo dùng mã nguồn, test chạy thực tế, script tái hiện bug (`12_sim_repro.txt`) và screenshot thực tế để bác bỏ các chỗ tài liệu viết sai (`README`/`GDD`/`STATE`/`AGENTS`), đồng thời gắn nhãn rõ `UNVERIFIED` cho mọi phần chưa đo được trên Web/Android.
3. **Có nhầm ý kiến cá nhân với lỗi kỹ thuật không?** Cần tách bạch rõ 3 điểm mang tính định hướng/thẩm mỹ khỏi lỗi kỹ thuật thuần túy: (a) việc giữ hay bỏ 5 phân khu xây thành (`GDS-01` — ngoại trừ `Mana`/`Tech` dang dở là lỗi chưa hoàn thiện); (b) lựa chọn phong cách vẽ tay cụ thể cho Mẫu B (`ART-01` — ngoại trừ việc dùng sprite *GC Rome* là xung đột IP/bối cảnh khách quan); (c) góp ý tách lambda ngắn/script `378–399` dòng (`ARC-08`, hiện vẫn tuân thủ trần `<= 400`).
4. **Có kết luận nào thiếu bằng chứng không?** Đã sửa điểm thiếu căn cứ ở `00_EXECUTIVE_SUMMARY.md` (`93.8%`) và trích dẫn sai dòng ở `13_ROOT_CAUSE_ANALYSIS.md`. Các finding `GPL-03`, `GPL-05`, `GPL-06` giữ ở mức `Likely (code trace)` vì chưa viết script tái hiện runtime; suy luận nguyên nhân draw calls (`131`) chưa có GPU profiler từng pass.
5. **Có đề xuất refactoring nào không cần thiết không?** Nhìn chung Option B cân bằng tốt, nhưng để tránh over-engineering trước Vertical Slice: không nên đổi tên hàng loạt trường `SEC-02` (`fond_terrain`, `devoid_zoc`, `meal_food`) hay ép tách các script `< 400` dòng khi chưa chạm vào tính năng tại file đó.
6. **Có test nào chỉ pass một cách hình thức không?** Có — đã chỉ rõ các khoảng trống: `test_placeholder_assets` kiểm `&"die"` trong khi `UnitView` gọi `&"death"`; `test_ai_decision_matrix` tự nhồi lệnh vào `_pending_commands`; `test_stress_sim_core` bỏ qua `ai_rng` qua `_strip_arng`; `test_battle_smoke_e2e` sửa tay tọa độ `e202.hex` lúc test; và thiếu hoàn toàn test biên `terrain_red < 0`, `TurnStart` spawn MP, modal lock, kill-FX.
7. **Có vấn đề nào bị đánh giá quá nhẹ hoặc quá nặng không?** `SEC-01` là Blocker cứng khi public/phát hành (nhưng ở mức tiềm ẩn nếu repo hiện đang Private cục bộ); ngưỡng `< 2s` đối với fast suite kèm E2E UI hơi khắt khe (`TST-01`). Ngược lại, `ARC-06` (mất field buff/reveal khi Save/Load) và `GPL-05` (rò rỉ Fog công trình/CoC) có tác động thực tế tiệm cận **High** nếu dùng nhiều tính năng đó.
8. **Kế hoạch đề xuất có vượt quá nguồn lực thực tế không?** `P0 + P1` (~2–3 tuần kỹ thuật) hoàn toàn khả thi cho đội ngũ nhỏ/solo. Riêng `P2` (thay 100% art Mẫu B + Cutout Rig + tối ưu VRAM/Shader + đo Android/Web 60 FPS) có nguy cơ quá tải nếu không có họa sĩ 2D chuyên trách — cần khóa số lượng unit `10101` xuống tối thiểu (4–5 unit) và chọn phương án sản xuất asset gọn nhẹ ở Cổng Pha 5.

---

## 6. Xác minh Toàn vẹn Cuối cùng (Baseline vs Post-Audit)

- **SHA256 Integrity Check ([99_final_integrity.txt](evidence/99_final_integrity.txt)):** `0` khác biệt trên `788` file thường + `1` gitlink trong `789` mục đang track; `git diff --name-only` = `0`; `git diff --cached --name-only` = `0`.
- **Git Status cuối cùng:** Chỉ gồm 2 mục untracked ban đầu (`.repomix/`, `repomix-output.xml`) và thư mục báo cáo mới `docs/audit/`.
- **Userdata Isolation:** Save gốc của người dùng (`saves/battle_session.json`, `saves/player_profile.json`) giữ nguyên; chỉ phát sinh thêm `logs/godot*.log` do chạy engine.

