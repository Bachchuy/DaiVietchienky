# 07 — KIỂM TOÁN UI / UX (UI/UX AUDIT)

Toàn bộ nhận định thị giác dưới đây dựa trên **10 ảnh chụp thực tế** khi chạy ứng dụng có cửa sổ trên Windows `1280×720` (không ngoại suy các màn hình chưa chụp).

---

## 1. Luồng điều hướng & Quan sát trực tiếp qua Screenshot

| Màn hình | Bằng chứng quan sát | Vấn đề UI/UX thực tế |
|---|---|---|
| **Main Menu** | ![Main Menu](evidence/screens/01_main_menu.png) | Nền chia đôi hai mảng màu phẳng (xám-xanh trên, nâu dưới) rất sơ khai; phụ đề ghi `"BÌNH NGUYÊN · BẠCH ĐẰNG"` lệch với nội dung chỉ có `10101` Bình Lệ Nguyên (`DOC-01`); ghép chân dung Lê Phụ Trần sáng rõ bên trái với chân dung La Mã mờ (`portrait_01.webp`) sau cột nút bên phải. |
| **Campaign Screen** | ![Campaign Screen](evidence/screens/02_campaign_screen.png) | Bản đồ đẹp và rõ ràng hơn menu, nhưng: (1) nút `02 · Đông Bộ Đầu (Sắp mở)` sai tên so với `10102 Phù Lỗ` (`DEC-031`); (2) nhãn `Vạn Kiếp` bị sidebar phải bán trong suốt che đè một phần; (3) nút `SỬ SÁCH` bị `disabled`; (4) click vào banner địa danh trên bản đồ hỏng do lỗi chữ ký signal 2 vs 3 tham số (`UIX-03`: `campaign_screen.gd:54,95`). |
| **Stage Briefing** | ![Stage Briefing](evidence/screens/03_stage_briefing.png) | Mũi tên chiến thuật + mây viền rõ, nhưng chân dung Trần Thái Tông đè lên góc trái khung thoại và dòng cuối nội dung bị cắt lấp dưới mép `ScrollContainer`; thiếu bước bố trí quân/tướng như mô tả GDD §2.1. |
| **Battle Briefing Modal** | ![Battle Briefing Modal](evidence/screens/04_battle_briefing_modal.png) | Nút `XUẤT TRẬN` nằm đúng ngoài vùng cuộn, nhưng dòng điều kiện thắng thứ 2 bên trong `ScrollContainer` bị cắt ngang nửa chữ ở mép dưới ngay lúc mới mở. |
| **Battle Map Idle & Selected** | ![Battle Map Idle](evidence/screens/05_battle_map_idle.png) ![Unit Selected](evidence/screens/06_unit_selected_move_preview.png) | (1) Camera mặc định hiển thị chưa đầy một nửa chiều ngang/dọc sa bàn `16×12`; (2) `CommandDock` dưới đáy che khuất đầu/thân kỵ binh ở hàng cuối và nút `[!]` chạm sát nhãn `"Lv1"`; (3) chữ `"Lv1"` trên hàng voi dưới chồng nhẹ lên chân cung thủ ở hàng trên; (4) `TopBar/LeftRow` không anchor-right (`top_bar.tscn:16-23`), có nguy cơ tràn nếu bật mục tiêu dài. |
| **Unit Inspector** | ![Unit Inspector](evidence/screens/07_unit_inspector.png) | Tuân thủ `DEC-026` (không có `CombatPreviewBox`), nhưng **không đủ thông tin để người chơi hiểu luật (`UIX-02`)**: mặc định ẩn, chỉ mở qua `[!]`; hiển thị `"Phe 1"` thô; `"Sĩ khí: Ổn định"` không kèm `%`; thiếu hoàn toàn loại địa hình & `%` phòng thủ ô đứng, `fond_terrain`, `is_embarked`, bảng khắc chế, và thiếu `ScrollContainer` (`unit_inspector.tscn`). |
| **Post Move** | ![Post Move](evidence/screens/08_post_move.png) | Sau khi Tượng binh di chuyển mà không có địch trong tầm đánh, `BattleInputFSM._execute_march` (`battle_input_fsm.gd:312`) tự động `Wait` về `IDLE` (vòng vàng biến mất, `HOÀN TÁC` sáng đỏ, `ĐỢI` xám đi). **Bất cập:** nếu đơn vị là tướng có kỹ năng (`CastSkill`), việc chỉ kiểm tra `post_attacks.is_empty()` mà bỏ qua `compute_skill_target_hexes()` làm tướng mất luôn cơ hội bấm `MƯU LƯỢC` sau khi đi (`GPL-07`). |
| **Facility / Recruit Modal** | ![Facility Modal](evidence/screens/09_facility_modal.png) | Hiển thị rõ chi phí/chỉ số, nhưng toàn bộ 4 thẻ binh chủng là sprite *GC Rome*; thẻ thứ 5 bên phải bị cắt ngang; mở lần đầu tại thành đang có quân đồn trú không tự chọn đúng loại quân đang đồn trú do `_troops` chưa nạp lúc auto-select (`recruit_modal.gd:106`); card `162px` dùng `ColorRect` làm header dễ tràn tên dài; nút tab cao `36px` hơi nhỏ cho thao tác chạm mobile (`< 44px`). |
| **Result Modal** | ![Result Modal](evidence/screens/11_after_turns.png) | Hiển thị trực tiếp chuỗi code nội bộ thô **`"Kết quả: general_defeated"`** cho người chơi đọc (`UIX-02`); thiếu nút `"VỀ CHIẾN DỊCH"` (chỉ có `"VỀ MENU"` và `"CHƠI LẠI"`); kết quả thắng/thua chưa lưu tiến độ sao về `player_profile.json`. |

---

## 2. Phân tích nhóm lỗ hổng UI / Input / Accessibility

### 2.1. Điều khiển Mobile & Camera (`UIX-01` — High, Confirmed)
- **Thiếu Touch Pan & Pinch-Zoom:** `BattleCameraController._unhandled_input` (`battle_camera_controller.gd:138-160`) chỉ lắng nghe phím `WASD` và `InputEventMouseButton` (chuột phải kéo pan, cuộn zoom). Không có xử lý `InputEventScreenTouch` / `InputEventScreenDrag` cho nền tảng Android mục tiêu.
- **Mất thao tác chuột phải hủy chọn & kéo chuột giữa:** Chuột phải bị `BattleCameraController` nuốt khi `pressed`, còn `battle.gd` chỉ xử lý chuột trái — khiến `fsm.handle_hex_tap(..., true)` không được kích hoạt bằng chuột phải; kéo chuột giữa cũng không hỗ trợ.

### 2.2. Xung đột Input Modal & Phản hồi Trạng thái (`ARC-03`, `UIX-04`)
- Khi mở `BriefingModal`, `PauseModal`, `UnitInspector` hoặc `RecruitModal`, phím `Space` vẫn kết thúc lượt ngầm (`BattleInputFSM._unhandled_input`) và `WASD` vẫn di chuyển camera sau lưng modal.
- Bấm `"LƯU TRẬN ĐẤU"` trong `PauseModal` không có nhãn/toast báo đã lưu thành công hay thất bại (`battle_modals.gd:65-72`).
- Khi bấm nút `📜` xem lại nhiệm vụ giữa trận, `BriefingModal` vẫn hiện nút `"XUẤT TRẬN"` thay vì `"ĐÓNG"`.
- Khi `CameraFocus` kích hoạt ở sự kiện kịch bản (`battle_camera_controller.gd:90-97`), camera nhảy giật tức thời thay vì lia mượt.

### 2.3. "Không biết điều gì vừa xảy ra / Làm gì tiếp theo" (`UIX-02` — High, Confirmed)
Đây là điểm yếu lớn nhất về UX:
1. Người chơi bị từ chối `CombatPreviewBox` (`DEC-026`), nhưng khi đánh 1 chạm xong lại **không có `CombatLog`**, không có `TutorialOverlay`, `Sử sách` bị khóa, và `UnitInspector` giấu thông số địa hình / sĩ khí % / lội sông / khắc chế.
2. Khi di chuyển vào vùng sương mù gặp địch ẩn bị khóa `Undo`, hoặc bị dính `CHAOS` / `Flank` / mất chủ tướng gây tụt sĩ khí hàng loạt, UI chỉ hiện chữ bay ngắn ngủi mà không giải thích nguyên nhân.
3. Trên [05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png), các đơn vị đã hành động xong (`has_acted = true`) không bị xám màu (`unit_view.gd:194` hardcode `acted_dim = 0.0`), gây khó phân biệt lính còn lượt với lính đã đánh.
