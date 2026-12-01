# 00 — TÓM TẮT ĐIỀU HÀNH (EXECUTIVE SUMMARY)

**Dự án:** VietNamHistoryStrategy — Đại Việt Chiến Kỳ  
**Thời điểm kiểm toán:** 2026-12-01  
**Baseline Git:** Nhánh `develop`, commit `b1d1679b6d690b92070f6d8c1ab21c6769d47e18` (`Merge branch 'release/v0.2.0-slice01' into develop`), tag `v0.2.0-slice01`  
**Engine & Cấu hình:** Godot 4.7.2.stable (`gl_compatibility`, `1280×720`, `canvas_items`/`expand`)  
**Chế độ kiểm toán:** READ-ONLY tuyệt đối đối với toàn bộ mã nguồn, scene, resource và asset.

---

## 1. Kết luận tổng quan

**VietNamHistoryStrategy** không phải một dự án "vỡ nát từ móng", nhưng đang ở trạng thái **Bất ổn có kiểm soát (Unstable — 55.0 / 100 điểm)** kèm **01 điểm nghẽn pháp lý cấp Critical (`SEC-01`)** chặn mọi khả năng công khai hoặc phát hành.

Dự án sở hữu một **tầng mô phỏng chiến thuật (`sim/`) chất lượng khá tốt**: thuần `RefCounted`, tách rời UI/Node, chạy headless hoàn chỉnh, có `SeededRng` deterministic riêng với VFX, dùng Command Pattern nhất quán và vượt qua `46/46` bài test fast suite (`0` lỗi load trên `293` file resource). Tuy nhiên, phần **bao bọc quanh lõi `sim/`** đang tích tụ nợ kỹ thuật đáng kể từ quá trình phát triển tăng tốc bằng AI Agent:

1. **Rủi ro IP/License nghiêm trọng (`SEC-01` — Critical):** `253` tệp (`19.21 MB`) tài nguyên đồ họa và âm thanh tách từ game thương mại *Great Conqueror: Rome* đang được **git-track** trong `assets_placeholder/gc_rome/` dưới giấy phép `LICENSE` GNU GPL-3.0 cùng remote GitHub `Bachchuy/DaiVietchienky.git`, trong khi công cụ kiểm soát `AssetIpAuditor` chưa tồn tại (`AST-01`).
2. **Đứt gãy giữa Tài liệu, Quy trình và Thực thi (`DOC-01`, `ARC-01`, `TST-01`):** `README.md` và `docs/gdd/00, 01, 14` vẫn mô tả Slice-01 là *Bạch Đằng 1288* (`12×10`, tắt kinh tế), trong khi bản build thực tế chạy *Bình Lệ Nguyên 1258* (`16×12`, bật kinh tế); `data/registry.tres` nhúng dữ liệu nội tuyến làm lu mờ các `.tres` rời; `10/23` tên `--suite=` trong `AGENTS.md` trả lỗi `EXIT=1`.
3. **Lỗi logic & trải nghiệm đã tái hiện/xác minh (`GPL-01`, `GPL-02`, `ARC-02`, `ARC-03`, `UIX-01`, `UIX-02`):** Phạt địa hình âm (`SWAMP`, `SHALLOW_RIVER`, `STAKED_WATER`) bị `clampi(..., 0, 80)` triệt tiêu hoàn toàn; quân tăng viện pha `TurnStart` sinh với `current_mp = 0`; đơn vị chết bị xóa `UnitView` trước khi phát VFX/animation; mở modal không khóa phím tắt chiến đấu (`Space` kết thúc lượt ngầm); thiếu hoàn toàn điều khiển cảm ứng (pan/pinch) cho mục tiêu Android; và UI thiếu giải thích luật sau khi bỏ `CombatPreviewBox` (cộng với hiển thị chuỗi code thô `general_defeated`).
4. **Hiệu năng & Đa nền tảng (`PRF-01`, `PRF-02`):** Trên desktop Windows RTX 2050 đạt `82.78 FPS`, nhưng **Texture Memory vọt lên `350.49 MB`** cho riêng 1 màn `16×12` và AI `fast_ai` chặn main thread `90–276 ms/lượt`. Hiệu năng WebGL2 và Android **chưa thể xác minh (`UNVERIFIED`)** do thiếu môi trường đích và `ANDROID_HOME`/keystore.

---

## 2. Bảng tóm tắt chỉ số sức khỏe

| Chỉ số | Giá trị | Ghi chú |
|---|---|---|
| **Điểm sức khỏe tổng hợp** | **55.0 / 100** | Xếp loại: **Unstable (40–59)** |
| **Độ tin cậy đánh giá** | **Trung bình – Cao** | Kiến trúc/Gameplay/Code/Art/Asset/Docs được kiểm chứng trực tiếp; **Web/Android Runtime Performance & Export là `UNVERIFIED`** |
| **Tỷ lệ bao phủ kiểm toán** | **100% mã nguồn/scene/shader/config (`127/127`); 100% quét tự động (`743/743` in-scope = `94.2%` tổng `789` tracked)** | Xem chi tiết tại [17_AUDIT_COVERAGE_REPORT.md](17_AUDIT_COVERAGE_REPORT.md) |
| **Resource Load Scan** | `293/293` sạch (`0` lỗi load, `0` ext lỗi, `0` UID cảnh báo) | [04_resource_scan.txt](evidence/04_resource_scan.txt) |
| **Fast Suite (`run_tests.gd`)** | `46/46 PASS` (`13` suites, `22.45s` lần đo chính thức; `16.09s` baseline) | Vượt xa ngưỡng `< 2s` trong `AGENTS.md` ([01_test_fast.log](evidence/01_test_fast.log)) |
| **Full `--assets --stress`** | `55/55 PASS` (`15` suites, `373.6s`) | Tốn `6.2 phút` do stress 100 trận AI ([02_test_assets_stress.log](evidence/02_test_assets_stress.log)) |
| **Findings tổng hợp** | `1` Critical, `15` High, `18` Medium, `1` Low (`35` findings đã gộp trùng) | [audit_findings.json](audit_findings.json) |

---

## 3. Khuyến nghị quyết định điều hành

- **Quyết định đề xuất:** **`STABILIZE` (Phương án B — Targeted Refactoring có chọn lọc)**.
- **Không khuyến nghị Rewrite từ đầu (Option C):** Tầng `sim/` (21 script, tách biệt hoàn toàn Node/UI, deterministic replay) và bộ resource `Data` cơ bản là tài sản kỹ thuật tốt cần bảo toàn.
- **Ưu tiên 0 (Làm ngay trước mọi tính năng mới):** Xử lý rủi ro IP (`SEC-01` — gỡ `assets_placeholder/` khỏi Git tracking hoặc chuyển repo sang Private + cài `AssetIpAuditor` + sửa `export_presets.cfg`), đồng thời vá 2 lỗi `sim/` đã tái hiện (`GPL-01`, `GPL-02`), lỗi xóa `UnitView` (`ARC-02`), khóa input modal (`ARC-03`), và dọn đồng bộ tài liệu (`DOC-01`).

---

## 4. Điều hướng bộ tài liệu kiểm toán

- [01_PROJECT_INVENTORY.md](01_PROJECT_INVENTORY.md) — Kiểm kê toàn bộ codebase, scene, asset, entry point, code chết.
- [02_ARCHITECTURE_AUDIT.md](02_ARCHITECTURE_AUDIT.md) — Kiểm toán phân tầng 4 lớp, Godot lifecycle, coupling & signals.
- [03_GAMEPLAY_ENGINE_AUDIT.md](03_GAMEPLAY_ENGINE_AUDIT.md) — Kiểm toán hex, movement, combat, turn, AI & bảng 11 hệ thống bổ sung.
- [04_GAME_DESIGN_AUDIT.md](04_GAME_DESIGN_AUDIT.md) — Trả lời 12 câu hỏi thiết kế sản phẩm (Ý tưởng / GDD / Build / Trải nghiệm).
- [05_ART_DIRECTION_AUDIT.md](05_ART_DIRECTION_AUDIT.md) — Kiểm toán nhất quán thị giác, map rendering, animation & lịch sử.
- [06_ASSET_PIPELINE_AUDIT.md](06_ASSET_PIPELINE_AUDIT.md) — Kiểm toán pipeline sản xuất, import settings, orphans & export.
- [07_UI_UX_AUDIT.md](07_UI_UX_AUDIT.md) — Kiểm toán UI/UX kèm bằng chứng screenshot thực tế.
- [08_PERFORMANCE_AUDIT.md](08_PERFORMANCE_AUDIT.md) — Phân tích số đo desktop, shader fillrate, texture memory & AI frame hitch.
- [09_TESTING_RELIABILITY_AUDIT.md](09_TESTING_RELIABILITY_AUDIT.md) — Đánh giá chất lượng test hiện có & ma trận test còn thiếu.
- [10_TECHNICAL_DEBT_REGISTER.md](10_TECHNICAL_DEBT_REGISTER.md) — Sổ đăng ký nợ kỹ thuật theo 8 nhóm & AI-agent debt.
- [11_SECURITY_LICENSE_AUDIT.md](11_SECURITY_LICENSE_AUDIT.md) — Kiểm toán bảo mật, Clean-Room, GPL-3.0 vs asset bên thứ ba & Git hygiene.
- [12_PROJECT_HEALTH_SCORECARD.md](12_PROJECT_HEALTH_SCORECARD.md) — Bảng điểm 100 điểm có rubric & bằng chứng.
- [13_ROOT_CAUSE_ANALYSIS.md](13_ROOT_CAUSE_ANALYSIS.md) — Phân tích nguyên nhân gốc chuẩn hóa & 5 Whys.
- [14_STRATEGIC_RECOVERY_PLAN.md](14_STRATEGIC_RECOVERY_PLAN.md) — So sánh 3 phương án A/B/C và lựa chọn chiến lược.
- [15_VERTICAL_SLICE_ROADMAP.md](15_VERTICAL_SLICE_ROADMAP.md) — Lộ trình và tiêu chí nghiệm thu Vertical Slice chuẩn.
- [16_MASTER_ACTION_PLAN.md](16_MASTER_ACTION_PLAN.md) — Kế hoạch hành động theo 4 mức P0–P3.
- [17_AUDIT_COVERAGE_REPORT.md](17_AUDIT_COVERAGE_REPORT.md) — Thống kê phạm vi bao phủ, giới hạn kiểm toán & Final Independent Review.
- [audit_findings.json](audit_findings.json) — Dữ liệu cấu trúc toàn bộ findings, scorecard và coverage.
