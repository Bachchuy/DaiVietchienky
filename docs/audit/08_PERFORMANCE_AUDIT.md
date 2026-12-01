# 08 — KIỂM TOÁN HIỆU NĂNG & NỀN TẢNG (PERFORMANCE & PLATFORM AUDIT)

---

## 1. Số đo thực tế trên Windows Desktop (`11_perf_capture.json`)

> **Giới hạn bắt buộc:** Toàn bộ số đo định lượng dưới đây thu thập trên **Windows Desktop (NVIDIA GeForce RTX 2050, `gl_compatibility`, `1280×720`)** qua [audit_capture.gd](evidence/tools/audit_capture.gd). **Hiệu năng trên Web (WebGL2/Wasm) và Android thực tế là `UNVERIFIED`** và tuyệt đối không được suy diễn là đạt 60 FPS từ số đo máy bàn có GPU rời.

### 1.1. Bảng chỉ số khung hình & bộ nhớ (`BattleScreen` Idle — màn `16×12`, 180 frames)

| Chỉ số (`Performance` Monitor) | Giá trị đo được | Đánh giá kỹ thuật |
|---|---|---|
| `avg_fps` | **82.78 FPS** | Đạt > 60 FPS trên RTX 2050 desktop. |
| `avg_process_ms` | *241.292 ms (Loại bỏ)* | **Metric không đáng tin cậy:** mâu thuẫn vật lý với `avg_fps = 82.78` (`12.08 ms/frame`), nghi do nhiễu frame load chuyển cảnh ban đầu hoặc cách báo cáo monitor. Không dùng để kết luận. |
| `avg_draw_calls` / `max_draw_calls` | **130.8** / **131** | Khá cao đối với một màn chiến thuật `16×12` chỉ có ~15 đơn vị, do mỗi `UnitView` tự `.duplicate()` `ShaderMaterial` riêng (phá 2D batching) + nhiều layer HUD/TileMap/Line2D. |
| `max_render_objects` | **310** | Mức trung bình. |
| `max_node_count` | **925 nodes** | Tăng nhanh theo số unit/prop/banner (`MapPropLayer` dùng `Sprite2D` khi `<= 600` props, `UnitView` tạo thêm node động). |
| `max_memory_static_mb` | **111.92 MB** | Chấp nhận được trên desktop; cần theo dõi trên Web Wasm heap. |
| `max_texture_mem_mb` | **350.49 MB** | **Cảnh báo đỏ (`PRF-01`)** cho riêng 1 màn nhỏ `16×12`! |

### 1.2. Thời gian thực thi lượt AI (`Stage 10101` — [11_perf_capture.json](evidence/11_perf_capture.json))

| Vòng | Chế độ | Thời gian (ms) | Số frame chờ | Hiện tượng quan sát |
|---|---|---:|---:|---|
| Round 2 | `fast_ai = false` | **3,033.8 ms** | 461 | Có giãn nhịp animation giữa các bước. |
| Round 3 | `fast_ai = true` | **238.2 ms** | **0** | Chặn main thread đồng bộ ~0.24s trong 1 frame (hitch rõ). |
| Round 4 | `fast_ai = true` | **275.9 ms** | **0** | Chặn main thread đồng bộ ~0.28s. |
| Round 5 | `fast_ai = true` | **210.7 ms** | **0** | Chặn main thread đồng bộ ~0.21s. |
| Round 6 | `fast_ai = true` | **248.0 ms** | **0** | Chặn main thread đồng bộ ~0.25s. |
| Round 6 (cuối) | `fast_ai = true` | **90.1 ms** | **0** | Trận kết thúc. |

---

## 2. Phân tích điểm nghẽn từ Mã nguồn & Asset (`PRF-01`, `PRF-02`)

### 2.1. Rủi ro Bộ nhớ Texture `350.49 MB` (`PRF-01` — High)
- Toàn bộ 14 sprite sheet unit (`400×360`/frame, lên tới `3200×1800`), atlas địa hình, UI atlas và chân dung dùng `compress/mode=0` (Lossless RGBA8 giải nén hoàn toàn trong VRAM) và `mipmaps/generate=false` (`AST-05`).
- `BattleMapView` tạo thêm texture động cho `GroundPainter`, `FogPainter`, atlas `1024px` trong `MapPropLayer`, cộng với `ShaderMaterial` per-instance trên mỗi `UnitView`.
- **Suy luận rủi ro Web/Android (`UNVERIFIED`):** Trên trình duyệt mobile (Safari iOS / Chrome Android) hoặc máy Android RAM `2–3 GB`, mức `350 MB` texture memory chỉ cho 1 trận nhỏ `16×12` rất dễ gây tụt khung hình hoặc văng tab/OOM khi mở rộng lên 20–40 đơn vị và nhiều màn khác nhau.

### 2.2. Quá tải Fragment Shader trên `gl_compatibility` (`ART-02` / `PRF-01`)
- `MapGroundPainter` chạy ~18 lần lấy mẫu `vnoise` mỗi pixel/frame trên nền bản đồ.
- `MapFogPainter` chạy 6 octave FBM kể cả trên ô `VISIBLE` (thiếu `discard` sớm khi độ mờ gần `0`).
- `MapEdgeClouds` chạy 12 octave FBM trên quad phủ lớn không early-out ngoài biên mây, và hàm `hash()` dùng `sin(dot(...))*43758.5453` thiếu `highp` dễ gây lỗi sọc khối trên GPU di động `mediump` khi tọa độ thế giới lớn (`> 20,000 px`).

### 2.3. AI đồng bộ & Tìm đường lặp thừa (`PRF-02` — Medium, Confirmed)
- Khi `fast_ai = true`, `AIFactionTurnPlanner.run_full_faction_turn` chạy toàn bộ lượt AI trong 1 frame duy nhất (`frames = 0`), gây khựng hình `90–276 ms` ngay trên CPU desktop và khiến bộ stress 100 trận mất **373.6 giây (~6.2 phút)**.
- Nguyên nhân thuật toán (`hex_grid_navigator.gd:160-172`, `ai_faction_turn_planner.gd:121-122`, `battle_commands.gd:45,59`):
  1. Dựng lại toàn bộ `AIVisibleMapView` và `ScenarioDirector` cho **từng** đơn vị trong lượt.
  2. `compute_reachable_hexes` dùng tìm min tuyến tính O(V²) trên `Array` (kèm `remove_at(0)`), trong khi vẫn gánh bộ nhớ `AStar2D` chỉ để tra láng giềng.
  3. Mỗi `MarchCommand` gọi `compute_reachable_hexes` tới **3 lần** (`validate` ×2 + `find_tactical_path`).

### 2.4. `_process()` chạy thừa & Tải tài nguyên trong vòng lặp (`ARC-08` / `PRF-01`)
- `CampaignScreen._process()`, `MapBannerLayer._process()` và mọi `UnitView._process()` chạy liên tục ở mọi frame dù là game theo lượt đứng yên.
- `UnitView` và `CityConstructionView` gọi `ResourceLoader.load(...)` lặp lại trong các hàm `sync`/`refresh` thay vì cache ở lúc khởi tạo.
- `bgm_battle.mp3` nặng **`10.06 MB`** làm phình kích thước tải khởi đầu cho Web export.

---

## 3. Tình trạng Nền tảng Mục tiêu (Web & Android)

Theo kiểm tra trực tiếp tại [10_platform_check.txt](evidence/10_platform_check.txt) và [export_presets.cfg](../../export_presets.cfg):

| Nền tảng | Trạng thái kiểm chứng | Phát hiện cụ thể |
|---|---|---|
| **Export Templates** | **Đã cài đặt (`4.7.2.stable`)** | Thư mục `%APPDATA%\Godot\export_templates\4.7.2.stable` tồn tại (tài liệu `STATE.md:22` ghi chưa cài là lỗi thời). |
| **Web (HTML5 / Wasm)** | **NOT ATTEMPTED** *(do ràng buộc READ-ONLY)* | Chưa thử build/chạy trình duyệt vì lệnh export Godot có thể ghi/cập nhật file `.import`/cache đang track. Phát hiện tĩnh: `exclude_filter` lọt `tools/` + `source_ai/` (`AST-02`); `ensure_cross_origin_isolation_headers=true` dù `thread_support=false`; BGM `10.06 MB`; Texture mem `350 MB`. |
| **Android** | **BLOCKED** | Thiếu `ANDROID_HOME`, thiếu `ANDROID_SDK_ROOT`, thiếu keystore dù `export_presets.cfg:61` đặt `package/signed=true`. Ngoài ra gameplay thiếu hoàn toàn touch pan & pinch-zoom (`UIX-01`). |
