# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `develop` (đã merge `--no-ff` từ `feature/p5-ui-overhaul-health`)
- **Completed:**
  - Chặng 1: Tách 4 file `> 400` dòng (`battle_map_fog.gd`, `battle_map_facility_layer.gd`, `unit_view_decorations.gd`, `test_battle_map_view.gd`), gỡ asset path khỏi `sim/economy/court_profile.gd` (`CourtBuildingVisuals`), thêm `--sim` vào `tests/run_tests.gd`.
  - Chặng 3A & 2+3B: Cài 2 font OFL (`BeVietnamPro`, `EBGaramond`), tạo tranh nền `dv_main_menu_bg.png` + 21 9-slice `StyleBoxTexture` + atlas 36 icon (`UiIcons`) + `UiMotion`, tái thiết kế `theme.tres` (19 Theme Variations) và toàn bộ `Battle HUD` (kèm `UnitQuickCard`), `MainMenu`, `CampaignScreen`, `StageBriefingScreen`, `CourtScreen`, `GeneralsScreen`; viết `tests/test_ui_design_system.gd`.
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets` → **87/87 passed (`20 suites`)**, `0` lỗi; `0` file `> 400` dòng; `0` `gc_rome`/emoji trong `ui/` & `scenes/`; `0` asset path trong `sim/`.
- **Next:** Hoàn thiện phần sa bàn/lính của `P5-T1` (Cutout Unit Rig, công trình & địa hình Đại Việt) rồi sang Pha 6 (`P6-T1`, `P6-T2`).
