# Trạng Thái Dự Án Hiện Tại (`STATE.md`)

- **Dự án:** Đại Việt Chiến Kỳ (`VietNamHistoryStrategy`) — Godot 4.7.2, Thuần GDScript 2.0 (`gl_compatibility`), Gitflow 6 Pha.
- **Tài liệu chuẩn:** **GDD v4.0** (`docs/gdd/00_index.md`), quy chuẩn `AGENTS.md`, kỹ năng `.agents/skills/project-architecture/SKILL.md`. *(Bản GDD v3.5 cũ lưu tại `docs/archive/gdd_v3.5/`)*.
- **Trạng thái hiện tại (đồng bộ 2026-12-10, sau merge `a494ae3`):** Hoàn thành Pha 0–4 (`v0.2.0-slice01`), `P5-T2` (Kinh tế P3), UI Kit Mẫu B (`P5-T1` phần UI), **Chương 0 Tutorial (`90101–90103`)**, **Chương 1 `tran_1258` (`10101–10104`)**, Triều Đình / Danh Tướng, hệ **Hàng tướng** + 4 tướng mới (`1003` Trần Nhật Duật, `1004` Trần Khánh Dư, `9002` Thoát Hoan, `9003` Toa Đô) — tất cả **đã merge `develop`** (`71f6c3d` và `a494ae3`, người dùng duyệt `F5` ngày 2026-12-10). Fast suite sau merge: **92 passed, 0 failed, 19 suites**; 0 script `> 400` dòng.
- **Bước kế tiếp ngay lập tức:** **Chương 2 `tran_1285`** (`feature/p6-tran-1285`: `10201–10205`, luật rút lui `evacuate_units`), theo `.ai/HANDOFF.md`; song song có thể tách 7 file còn ≥ 388 dòng và chốt phương án nợ placeholder `DEC-034`. Sau Chương 2: Chương 3 `tran_1288`, hoàn tất art `P5-T1` (Cutout Rig, công trình/địa hình Mẫu B), rồi `P6-T2` (IP Audit & Export).
- **Tiến độ Lộ trình Gitflow 6 Pha (`P0–P6`):** Pha 0: **`2/2`**, Pha 1: **`2/2`**, Pha 2: **`2/2`**, Pha 3: **`2/2`** + `v0.1.0-sim-core`, Pha 4: **`3/3`** + `v0.2.0-slice01`, Pha 5: **`1/2`** (`P5-T2` xong; `P5-T1` xong phần UI, còn art gameplay), Pha 6: **`P6-T1` done một phần** (Chương 0 + Chương 1 xong; Chương 2/3 chưa làm), `P6-T2`: `0/1`.

---

## Tóm tắt Quyết định Nền tảng Hiện hành
- **`DEC-021..DEC-027`:** Vertical Slice `10101` trước; 4 tầng (`<= 400 dòng/script`); Custom `Resource` `.tres` + `@tool` Map `.tscn`; bỏ `CombatPreviewBox`/`AimingTarget` (`UnitInspector` + đánh ngay 1 chạm); thang kiểm thử 3 bậc (`< 2s` fast suite).
- **`DEC-028` & `DEC-029`:** GDD v4.0 khung phẳng chuẩn ngành (`00`–`14` + `appendices/`) đồng bộ cấu trúc cơ chế *GC Rome* với bộ hằng số `Fixture` tự đặt riêng (`[min_attack, max_attack]`, Rụng cờ + `StrengthTable`, giáp bão hòa, `MoraleTable`, phản kích không giới hạn lần/vòng `75%`, EXP/6 cấp, công trình `FacilityDef` có HP, sương mù `FogDisk`, bỏ chặn LOS vật lý, `AIArchetypeDef`).
- **`DEC-030` (Clean Rebuild + Godot-Native First + Placeholder GC Rome):** Dựng lại từ đầu qua Gitflow 6 Pha; tận dụng tối đa tính năng gốc Godot 4.7; dùng tạm asset GC Rome chuẩn hóa trong `res://assets_placeholder/gc_rome/` cho Pha 0–4 và thay sạch bằng `res://assets_clean/daiviet/` Mẫu B (🛑 hỏi người dùng `DEC-022`) ở Pha 5–6.
- **`DEC-031` (Land-First & Mini-Campaigns):** Chia Chiến dịch Thời Trần thành 3 Chương nhỏ kiểu EasyTech (`tran_1258`, `tran_1285`, `tran_1288`); triển khai `Slice-01` bằng màn lục chiến `10101` Bình Lệ Nguyên trước, mở khóa thủy chiến & Bạch Đằng `10303` ở Chương 3.
- **`DEC-033` (Chương 0 + Meta Triều Đình):** Tutorial 3 màn (`90101–90103`) mở đầu chiến dịch; hệ Triều Đình/Danh Tướng/Hàng tướng là lớp meta-progression ngoài trận (tướng địch bị hạ khi thắng mới chiêu hàng được, chặn gán khi chính tướng đó đang ở phe địch trong trận hiện tại).
- **`DEC-034` (Nợ placeholder local-only — OPEN):** `assets_placeholder/` hiện bị gitignore/untrack nhưng `data/` + `game/` vẫn tham chiếu cứng → clone sạch/CI sẽ thiếu tài nguyên và export từ máy dev sẽ đóng gói asset Rome. Cổng `AssetIpAuditor --strict-release` phải fail cho tới khi thay sạch; export preset phải loại trừ thư mục này. Phương án xử lý (track tối thiểu vs thay bằng `assets_clean`) chưa chốt — xem `DECISIONS.md`.

---

## Cổng Dừng & Giới hạn Hiện tại
1. **🛑 Cổng Dừng Bắt Buộc ở Pha 5 (`P5-T1` — `DEC-022`):** Dừng hỏi người dùng chọn phương án & công cụ trước khi tạo bất kỳ asset Đại Việt mới nào (`res://assets_clean/daiviet/`).
2. **Release IP Gate ở Pha 6 (`P6-T2`):** `AssetIpAuditor --strict-release` bắt buộc `0%` file còn trỏ vào `res://assets_placeholder/` (hiện auditor đã chặn đúng — test `release_export` xác nhận strict mode fail khi còn placeholder).
3. **Kiểm định Export Web/Android (`P6-T2`):** Hoàn tất kiểm tra `AssetIpAuditor --strict-release` và cấu hình export nhị phân Web/Android khi thay sạch placeholder sang Pha 6.
4. **Nợ tái lập (mở, `DEC-034`):** Clone mới từ GitHub hiện **không tự chạy đầy đủ** vì thiếu `assets_placeholder/` local-only. Không chia sẻ/CI/release cho tới khi xử lý xong.
