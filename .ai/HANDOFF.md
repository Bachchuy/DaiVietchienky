# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_USER_F5
- **Branch:** `feature/p6-tran-campaign` (đã tách từ `develop`; chưa merge theo yêu cầu dừng kiểm tra F5 sau Gói A)
- **Completed (Gói A — Chốt Chương 1 `tran_1258`):**
  - Sửa sử liệu thoại & Codex ở `stage_10103`, `stage_10104`, `phu_lo_1258`, `quy_hoa_1258`.
  - Cài mở khóa tuần tự `CampaignProgression` (`sim/campaign/campaign_progression.gd`) + tách `CampaignStagePins` (`ui/campaign/campaign_stage_pins.gd`), hỗ trợ `--unlock-all` / `debug_unlock_all`.
  - Đồng bộ 4 chân dung 512×512 (`tran_nhat_duat`, `tran_quang_khai`, `le_phu_tran`, `tran_quoc_tuan`) và reimport Godot.
  - Thêm `test_campaign_stages_paths_connected`, `test_campaign_progression_sequential_unlock`, `test_stress_campaign_balance.gd` (`--suite=stress_campaign`).
- **Verification:** `--assets` → **97/97 passed (`21 suites`)**; `--suite=stress_campaign` → **1/1 passed** (`12/12` trận AI-vs-AI kết thúc sạch trong `2–9` vòng); mọi script `<= 366` dòng.
- **Next:** Người dùng `F5` kiểm tra Chương 1, mở khóa tuần tự & 4 chân dung mới → chốt xong mới sang **Gói B** (`feature/p6-hang-tuong`).
