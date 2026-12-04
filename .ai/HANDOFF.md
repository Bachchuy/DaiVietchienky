# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `feature/p6-tran-campaign` (đã tách từ `develop`; giữ `TASKS.md` `[ ]` cho `P6-T1` vì còn Chương 2 & Chương 3)
- **Completed (P6-T1 Đợt 1 — Chương 1 `tran_1258`):**
  - Bổ sung điều kiện thắng `capture_facility` trong `sim/scenario/scenario_victory_evaluator.gd`.
  - Tạo 3 màn Chương 1 (`stage_10102.tres` Phù Lỗ, `stage_10103.tres` Đông Bộ Đầu, `stage_10104.tres` Quy Hóa) và 3 mục Codex tương ứng (`phu_lo_1258.tres`, `dong_bo_dau_1258.tres`, `quy_hoa_1258.tres`), đăng ký vào `data/registry.tres`.
  - Nâng cấp `CampaignScreen` (`ui/campaign/campaign_screen.gd`, `.tscn`) hiển thị đủ 4 pin Chương 1 chống chồng chéo kèm sao & tiến độ, bật nút `SỬ SÁCH` mở modal Codex.
  - Bổ sung `tests/test_tran_campaign.gd` (4 test) + cập nhật `tests/test_data_resources.gd` & `tests/run_tests.gd`.
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` → **87/87 passed (`19 suites`)**, `0` lỗi; mọi script sửa `<= 360` dòng.
- **Next:** Tiếp tục P6-T1 với Chương 2 (`10201–10205`) hoặc hoàn thiện P5-T1 mỹ thuật trước Chương 3 Thủy chiến (`10301–10304`).
