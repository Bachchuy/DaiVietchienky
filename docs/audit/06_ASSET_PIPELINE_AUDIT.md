# 06 — KIỂM TOÁN ASSET PIPELINE (ASSET PIPELINE AUDIT)

---

## 1. Kiểm kê & Nguồn gốc Asset (Provenance)

| Kho tài nguyên | Số tệp Git-tracked | Dung lượng gốc | Trạng thái tham chiếu Runtime | Nguồn gốc |
|---|---:|---:|---|---|
| **`assets_placeholder/gc_rome/`** | 253 | `19.21 MB` | **Phụ thuộc ~100% trải nghiệm chơi hiện tại** (`148` điểm tham chiếu code/data) | Trích xuất từ game thương mại *Great Conqueror: Rome* (EasyTech) qua `tools/import_rome_placeholders.py` (`DEC-030`). |
| **`assets_clean/daiviet/`** | 12 | `1.39 MB` (gộp với `emblems`/`shaders`) | **8** asset dùng trực tiếp (`daiviet_*_tileset.tres`, `terrain_hex_atlas.png`, `hex_overlays_atlas.png`, `tran_thai_tong.png`, `le_phu_tran.png`, `dai_viet_emblem.png`, `dai_nguyen_emblem.png`, `water_flow.gdshader`, `faction_tint.gdshader`) | Sinh map từ `vnciv` (MIT) + chân dung AI + shader tự viết. |
| **`assets_clean/hexcrown/`** | 111 | `0.57 MB` (56 asset gốc) | **0** tham chiếu ngoài | Di sản từ dự án/prototype `HexCrown` (`D:\code\HexCrown`) chưa dọn. |
| **`assets_clean/` khác** (`gpt_bach_dang`, `spearman_demo`, `maps`, `audio`, `icons`, `shaders/hit_flash`) | 50 | `~0.82 MB` | **0** tham chiếu runtime | Thử nghiệm AI R3/R4 còn sót lại (`source_ai/dv_mong_dong_source.png` chưa tách nền nhưng đã có `.import`). |
| **`Assets/` (gitignored)** | 4,244 (trên đĩa) | — | **0** tham chiếu runtime (đã cô lập bởi `.gdignore` và `export_presets.cfg`) | Kho tham chiếu cục bộ cũ (`DEC-001`). |

Theo quét tĩnh trên `280` tệp nội dung thuộc `assets_placeholder/` + `assets_clean/` ([06_orphans_assets.txt](evidence/06_orphans_assets.txt), [07_duplicates.txt](evidence/07_duplicates.txt)):
- `0` tệp trùng lặp SHA256.
- `178` tệp (`2.41 MB`) không có tham chiếu text/UID trực tiếp trong `.gd/.tscn/.tres` (bao gồm toàn bộ cụm `hexcrown/`, `gpt_bach_dang/`, `spearman_demo/`, `maps/`, `audio/`, `icons/` trong `assets_clean/`, và một phần `terrain/*.tres` / `facilities/*.tres` của placeholder vốn nạp động bằng đường dẫn thư mục).

---

## 2. Lỗi cấu hình Import, Export & Registry (`AST-01` .. `AST-05`)

1. **`AST-01` — Thiếu cổng kiểm soát `AssetIpAuditor` (High, Confirmed):**
   - `tests/run_tests.gd:22` đã khai báo alias `"release_export": ["release_export", "asset_ip"]`, và `STATE.md:21`, `AGENTS.md:28` viện dẫn `AssetIpAuditor --strict-release` làm cổng chặn IP. Thực tế không có file auditor hay `test_release_export.gd` nào tồn tại (`03_suite_alias_check.log:23`).
2. **`AST-02` — Lọt file nội bộ & source AI vào gói Export (High, Confirmed):**
   - `export_presets.cfg:10,50` dùng `export_filter="all_resources"` nhưng `exclude_filter="Assets/*,tests/*,.ai/*,docs/*"` **bỏ sót `tools/*`** (trong đó có `tools/import_rome_placeholders.py` chứa parser `BILE` và path `D:\code\great-conqueror-rome\...`, cùng `tools/_build_vnciv_map_manifest.json` 1.01 MB) và **`assets_clean/gpt_bach_dang/source_ai/*`** (đã có `.import`), cũng như `assets_clean/hexcrown/*`.
3. **`AST-03` — `ASSETS.md` mất đồng bộ nặng (Medium, Confirmed):**
   - Không khai báo 3 asset sạch đang dùng ở runtime (`tran_thai_tong.png`, `le_phu_tran.png`, `faction_tint.gdshader`).
   - Vẫn kê khai >50 tệp R3/R4 đã xóa (`battle_10101..10106.json`, `10101_bach_dang`, `40105`, `1002..1007`).
4. **`AST-04` — Mất đồng bộ Tooling & Chưa có Pipeline sản xuất Mẫu B (Medium, Confirmed):**
   - `tools/build_seed_data_tres.gd:4,180,197-198` vẫn trỏ tướng `1008/1009` về placeholder cũ và sinh `StrengthTable` 1..300% thay vì 1..500% — chạy lại sẽ ghi đè chỉnh sửa tay trên `.tres`.
   - `assets_clean/gpt_bach_dang/manifests/asset_manifest.template.toml:2` ghi rõ `processing_version = "not_implemented"`. Chưa có công cụ tự động đóng gói atlas, sinh `SpriteFrames`/`AnimationLibrary` hay cập nhật `DataRegistry` cho bộ Đại Việt.
5. **`AST-05` — Import Settings & Export Preset chưa tối ưu cho Web/Android (Medium, Confirmed):**
   - **VRAM Compression & Mipmaps:** Toàn bộ sprite sheet `400×360`/frame (`cavalry_elephant_sheet.webp` `843.9 KB` tới 3200px) và atlas dùng `compress/mode=0` (Lossless RGBA8, không nén VRAM) và `mipmaps/generate=false`, dù camera cho zoom xuống `0.08–0.65` (`BattleCameraController`). Hệ quả đo được trên desktop: **`350.49 MB` Texture Memory** cho riêng 1 trận ([11_perf_capture.json](evidence/11_perf_capture.json)). *(Ghi chú: script PowerShell `08_large_textures.txt` chỉ đọc được header PNG — ghi nhận `terrain_hex_atlas.png` `512×2072` — còn các tệp `.webp` hiển thị `0x0` do giới hạn của script.)*
   - **Audio:** `assets_placeholder/gc_rome/audio/bgm_battle.mp3` nặng **`10.06 MB`** (chiếm `52%` tổng dung lượng `assets_placeholder`) và `.import` đặt `loop=false`.
   - **Export Presets (`export_presets.cfg`):** Web bật `ensure_cross_origin_isolation_headers=true` dù `thread_support=false` và `for_mobile=false`; Android đặt `package/signed=true` nhưng thiếu cấu hình keystore và máy dev chưa đặt `ANDROID_HOME` ([10_platform_check.txt](evidence/10_platform_check.txt)).

---

## 3. Đánh giá khả năng mở rộng sản xuất hàng trăm Asset

**Kết luận: Pipeline hiện tại KHÔNG khả thi để sản xuất hàng trăm unit/tướng Đại Việt.**
- Quy trình placeholder phụ thuộc công cụ tách file `.bin`/`.atlas` ngoại lai (`import_rome_placeholders.py`) với kích thước frame `400×360` thừa nhiều khoảng trống.
- Quy trình `assets_clean/daiviet/` mới tự động hóa được mỗi khâu **sinh bản đồ thế giới từ `vnciv`** (`import_vnciv_world_map.py` + `generate_vnciv_tileset.py` + `build_vnciv_map_resources.gd`).
- Quy trình **unit/tướng Mẫu B** mới dừng ở file nháp `.toml` và 2 chân dung rời rạc (`tran_thai_tong.png`, `le_phu_tran.png`) gắn tay vào `registry.tres` nội tuyến (`ARC-01`). Muốn mở rộng cho dù chỉ 10–20 loại quân và 15–20 tướng, dự án bắt buộc phải: (1) tách `registry.tres` thành `ExtResource`, (2) thống nhất một chuẩn nguồn duy nhất (Cutout Rig `Node2D` dùng chung `AnimationLibrary` hoặc tight SpriteSheet atlas), và (3) tự động hóa bước pack atlas + kiểm tra alpha/kích thước + cập nhật `ASSETS.md` + chạy `AssetIpAuditor`.
