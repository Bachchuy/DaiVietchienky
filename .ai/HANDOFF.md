# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_USER_F5
- **Branch:** `feature/p6-hang-tuong` (tách từ `develop` sau khi merge `--no-ff` `feature/p6-tran-campaign`; chưa merge Gói B để người dùng F5)
- **Completed (Gói B — Hàng tướng + 4 tướng mới):**
  - Thêm 4 `GeneralDef` mới vào `data/registry.tres`: `1003` Trần Nhật Duật, `1004` Trần Khánh Dư, `9002` Thoát Hoan, `9003` Toa Đô.
  - Thêm `CapturedGenerals` (`sim/economy/captured_generals.gd`): ghi nhận tướng địch bị hạ khi ta thắng trận (`BattleSession`), mở chiêu hàng ở Triều Đình với giá +1 bậc (`CourtProfile`), gắn nhãn `Hàng tướng · Giả định` trên UI (`RecruitGeneralRow`, `GeneralInfoModal`, `AssignGeneralModal`).
  - Nới `AssignGeneralCommand` & `AssignGeneralModal` cho phép dùng Hàng tướng đã chiêu mộ, nhưng chặn khi chính tướng đó đang ở phe địch trong trận.
  - Bổ sung test trong `tests/test_court_and_generals.gd` và cập nhật `tests/test_data_resources.gd` (`>= 11` tướng).
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` → **90/90 passed (`19 suites`)**, `0` lỗi; mọi script sửa `<= 381` dòng.
- **Next:** Người dùng `F5` kiểm tra Hàng tướng + 4 tướng mới → duyệt merge Gói B vào `develop` và triển khai **Gói C (`feature/p6-tran-1285` — Chương 2, 5 trận & luật rút lui `evacuate_units`)**.
