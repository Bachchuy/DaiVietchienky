# 09. Giao diện (UI/UX), Camera & Máy Trạng thái Đầu vào

[← Quay lại Mục lục GDD](00_index.md)

---

## 9.1. Nguyên tắc UI/UX & Điều khiển Camera (`Camera2D`)

* **Map-First (`>= 80%` diện tích màn hình):** HUD gọn sạch, toàn bộ HUD và Modal dựng bằng **Scene `.tscn` độc lập + `res://ui/common/theme.tres`** (`<= 400 dòng/script`).
* **Điều hướng thống nhất Web/PC & Android:** Pan bằng `WASD`/chuột giữa hoặc vuốt 1 ngón; Zoom bằng cuộn chuột hoặc Pinch 2 ngón (`DRAG_THRESHOLD_PX = 6.0` tách pan khỏi click/hủy chuột phải). Nội suy mượt $1 - e^{-\text{speed}\cdot\Delta t}$ kèm kẹp biên Viewport.
* **Ba nấc Zoom & Ngưỡng LOD Tự động (`zoom < 0.65`):**
  * `1.2x` (*Tactical*) · `1.0x` (*Default*) · `0.5x` (*Strategic*).
  * Khi `zoom < 0.65`, ẩn `UnitModelLayer` và bật **`StrategicTokenLayer`** (huy hiệu quân sự tối giản theo màu phe & nhánh binh chủng), giảm > 80% Draw Calls trên `gl_compatibility`.
* **Khóa Camera an toàn:** Khóa pan thủ công (`camera_locked = true`) trong lúc chạy thoại sự kiện hoặc lượt AI (`fast_ai == false`).

---

## 9.2. Máy Trạng thái Đầu vào (`BattleInputFSM` — 7 Trạng thái, Đánh Ngay 1 Chạm)

Theo `DEC-026`, hệ thống **loại bỏ hoàn toàn hộp biết trước `CombatPreviewBox` và trạng thái xác nhận `AimingTarget`**. Người chơi xem thông số thô qua `UnitInspector` rồi chạm **1 lần** vào mục tiêu trong tầm Đỏ để đánh ngay:

```mermaid
stateDiagram-v2
    [*] --> Idle: Bắt đầu lượt người chơi
    Idle --> Idle: Chạm địch/đồng minh -> Hiện thông số thô trên UnitInspector
    Idle --> UnitSelected: Chạm quân ta (!has_acted)
    UnitSelected --> Idle: Chạm trống / Chuột phải / Bấm [ĐỢI]
    UnitSelected --> Moving: Chạm ô xanh hợp lệ (MarchCommand)
    Moving --> PostMoveAction: Tới ô đích (hoặc dừng ô liền trước nếu đụng địch ẩn)
    PostMoveAction --> UnitSelected: [HOÀN TÁC] (khi thỏa đủ điều kiện Undo)
    PostMoveAction --> Idle: [ĐỢI] (has_acted = true) hoặc chiếm công trình xong kết thúc
    UnitSelected --> Attacking: Chạm 1 lần địch/công trình địch trong vùng Đỏ
    PostMoveAction --> Attacking: Chạm 1 lần địch/công trình địch trong vùng Đỏ
    Attacking --> Idle: Giao tranh, trừ HP quân/công trình, cộng EXP, phản kích -> has_acted = true
    UnitSelected --> SkillTargeting: Bấm [MƯU LƯỢC]
    PostMoveAction --> SkillTargeting: Bấm [MƯU LƯỢC]
    SkillTargeting --> ExecuteSkill: Chọn ô hợp lệ -> Idle
```

### Quy tắc `1-Step Undo` (`MarchCommand.can_undo()`)
Chỉ hoàn tác tối đa **1 lần/lượt/đơn vị** khi ở `PostMoveAction` và thỏa đồng thời:
1. Chưa thực hiện hành động chính (`!has_acted`).
2. **Không mở thêm ô sương mù mới và không chạm/làm lộ quân địch ẩn trên đường đi.**
3. Không kích hoạt bẫy/sự kiện ô bản đồ.
4. Không bước vào `ZoC` địch (`!entered_enemy_zoc`).
5. Chưa dùng Undo trong lượt (`!has_used_undo_this_turn`).

---

## 9.3. Bố cục HUD Chiến trường (`res://ui/battle_hud/*.tscn`)

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ [PAUSE]  VÒNG: 03/10  │ PHE: ĐẠI VIỆT │ ⚡ NHANH │ MỤC TIÊU: Giữ (2,8) & Hạ Ô Mã Nhi │
├──────────────────────────────────────────────────────────────────────────────┤
│ ┌─────────────────────────┐                                                  │
│ │ UNIT INSPECTOR          │     [ SA BÀN 12×10 HEX + LỚP SƯƠNG MÙ ]          │
│ │ Ô Mã Nhi - Lâu Thuyền   │      (Vùng Đỏ: chạm 1 lần để ĐÁNH NGAY!          │
│ │ Cấp 2 (EXP 20/110)      │       Ô công trình địch còn HP hiển thị thanh    │
│ │ HP: 480/480 (3x cờ)     │       độ bền tường ngay trên/trong Inspector)    │
│ │ Công: 42–56 | Thủ: 18   │                                                  │
│ │ Đi: 8 | Tầm: 1-2 | Nhìn:3│                                                  │
│ │ Sĩ khí: Ổn định         │                                                  │
│ │ Công trình: Bến 160/160 │                                                  │
│ └─────────────────────────┘                                                  │
├──────────────────────────────────────────────────────────────────────────────┤
│ [AVATAR] TƯỚNG: Trần Quốc Tuấn        [MƯU LƯỢC]  [HOÀN TÁC]  [ĐỢI]          │
│ [Binh chủng] Trường Giáo Cấp 1 (0/45) ────────────────────────────────────── │
│ HP: 480/480 (3x) | Công: 66–88 | Thủ: 12        [ KẾT THÚC LƯỢT 🔔 ]         │
└──────────────────────────────────────────────────────────────────────────────┘
```

### Đặc tả Cập nhật Giao diện v4.0
1. **Top Status Bar (`top_bar.tscn`):**
   * Luôn hiện `[PAUSE]`, số vòng, phe đang đi, nút bật/tắt **`fast_ai`** (tăng tốc lượt AI) và tóm tắt mục tiêu.
   * Khi `enable_economy == false` (Slice-01), ẩn cụm `Coin / Food / Tech`.
2. **`UnitInspector` (`unit_inspector.tscn`) — Cập nhật dữ liệu v4.0 (vẫn tuân thủ `DEC-026`):**
   * Chỉ hiển thị thông số bản thân đối tượng đang xem, **tuyệt đối không dự báo sát thương đối đầu**.
   * Bổ sung hiển thị: **Khoảng Công hiệu dụng `[eff_min_atk–eff_max_atk]`**, **Giáp `D`**, **Cấp đơn vị & EXP (`Lv.X — exp / NeedExp`)**, **Tầm nhìn `view_range`**, **HP / số cờ (`num_stacks`)**, và **Độ bền Công trình (`building_hp / max_building_hp`)** nếu ô đang chọn có công trình quân sự.
3. **Lớp Sương mù (`FogOfWarLayer` `z = 48`):**
   * Che phủ rõ ràng 3 trạng thái: `UNEXPLORED` *(mây mù kín)*, `SHROUDED` *(ám tối bán trong suốt, thấy địa hình & công trình tĩnh nhưng ẩn quân địch)*, `VISIBLE` *(sáng rõ)*.
4. **Quy chuẩn Modal An toàn (`modal_frame.tscn`):**
   * Bắt buộc dùng cấu trúc `PanelContainer > MarginContainer > VBoxContainer`; văn bản dài đặt trong `ScrollContainer`; hàng nút chính (`ButtonRow`) đặt **ngoài `ScrollContainer` ở chân modal**.
   * Cấm đặt cứng `size` kèm `clip_contents = true` cắt nút; hỗ trợ `Enter`/`Esc`, dùng GUI Godot chuẩn (không tự hit-test trong `_input()`) và bắt buộc kiểm chứng bằng `assert_button_reachable()`.
