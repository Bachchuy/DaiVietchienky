# 13. Quy trình Sản xuất Asset & Ranh giới Bản quyền (`IP-Clean`)

[← Quay lại Mục lục GDD](00_index.md)

---

## 13.1. Ranh giới Bản quyền, Asset Tạm GC Rome (`DEC-030`) & `AssetIpAuditor`

Dự án thực thi quy chuẩn **IP-Clean** theo lộ trình 2 giai đoạn rõ ràng:

1. **Kho R&D & Asset Tạm Giai đoạn Dev (`Pha 0 – Pha 4`, `DEC-030`):**
   * Thư mục `Assets/` cũ bị cô lập tuyệt đối khỏi bản build (`export_presets.cfg` loại trừ `Assets/*`).
   * Trong giai đoạn dựng Vertical Slice (`Pha 0 – Pha 4`), cho phép dùng công cụ chuyển đổi offline (`tools/import_rome_placeholders.py`) chuyển đổi địa hình, công trình, hoạt ảnh đơn vị (từ BILE sang sprite sheet + `SpriteFrames`/`AnimationLibrary`), khung UI 9-slice, icon và âm thanh của *Great Conqueror: Rome* thành **tài nguyên chuẩn Godot (`.tres`, `.webp`, `.wav`)** lưu tập trung tại **`res://assets_placeholder/gc_rome/`** và ghi sổ `ASSETS.md` với nhãn `DEV_PLACEHOLDER`.
   * **Cấm tuyệt đối** đưa code đọc định dạng nhị phân `.bin`/`.xml` vào runtime của game để đảm bảo việc thay sang asset Đại Việt ở Pha 5 diễn ra chỉ bằng cách đổi đường dẫn `.tres`.
2. **Chính sách tham khảo công thức & cấu trúc (`DEC-028`):**
   * **ĐƯỢC PHÉP:** Tham khảo kiến trúc kỹ thuật (Cutout Rig, Texture Atlas, Socket neo hiệu ứng, 16 lớp kết xuất), cấu trúc cơ chế gameplay và dạng thức công thức toán học (như từ *Great Conqueror: Rome*) với điều kiện **tự tinh chỉnh hằng số** và **tự xây dựng bảng số liệu cân bằng riêng (`Fixture`)**.
   * **CẤM TUYỆT ĐỐI trong sản phẩm phát hành (`Pha 6+`):** Đóng gói bất kỳ hình ảnh, âm thanh, dữ liệu hay mã nguồn nào từ APK thương mại hoặc từ `res://assets_placeholder/`.
3. **Kiểm định 2 Chế độ (`AssetIpAuditor`):**
   * **Chế độ `dev` (`Pha 0–4`):** Cho phép tham chiếu tới `res://assets_placeholder/gc_rome/`, nhưng chặn `.bin` thô trong runtime và chặn đường dẫn rò rỉ ra ngoài `ASSETS.md`.
   * **Chế độ `--strict-release` (`Pha 6`):** Bắt buộc xóa sạch `res://assets_placeholder/`, xác nhận **`0%`** placeholder/tài nguyên ngoài còn sót lại trước Gate phát hành (`--suite=release_export`).

---

### Quy trình thay từng liên kết từ B1 đến B4

* Chỉnh liên kết ở [unit_visuals.tres](../../game/visuals/units/unit_visuals.tres) qua Inspector. Không chạy lại seed builder. Gói dev dùng đường dẫn tùy chọn để mất frame không làm hỏng registry hoặc scene. Kiểm cả atlas con và clip của randomizer trước khi nạp. Hồ sơ được dùng chung trong trận, không sửa tại runtime. Nạp lại dự án khi thay gói.
* UnitLayer cấp bảng cho UnitView, FX và hai màn HUD. Inspector và tuyển quân dùng chung ảnh thu nhỏ theo bộ frame. Lục quân lên thuyền vẫn ưu tiên hình thuyền. Thiếu frame thì dùng token có sẵn theo luật hiển thị của UnitLayer, không đổi chế độ zoom. Ảnh HUD có thể vắng khi thiếu tài nguyên, tên và thông số vẫn còn.
* B2 mở rộng từ 40101 sang đủ 12 loại quân, thuyền và animation chung. B3 tách 18 liên kết trong [portraits.tres](../../game/visuals/portraits.tres) theo ID tướng và ID mục Codex. Khi đổi người nói phải gán lại cả kết quả trống để xóa ảnh cũ.
* B4 tách 11 biểu tượng công trình và thẻ chiến thuật trong [content_icons.tres](../../game/visuals/content_icons.tres), cùng âm chiến thuật trong `BattleAudioManager.tactic_sounds`. Thay riêng từng khóa kể cả khi dùng chung ảnh. Kiểm cả vùng cắt và tấm atlas gốc. Hình trên bản đồ và nút HUD có cấu hình riêng.
* Kiểm luật bằng `--suite=data_resources` ngay cả khi thiếu gói. Kiểm gói đủ bằng `--assets`, gồm `placeholder_assets_content`. Nếu thiếu tệp hoặc sai ID, khôi phục liên kết đã kiểm, nạp lại dự án và chạy lại phép kiểm. Giữ nguyên công nghệ animation, cổng strict và toàn bộ giới hạn [ASSETS.md](../../ASSETS.md).

## 13.2. Cổng Dừng Bắt buộc Pha 5 (`DEC-022`) & Quy trình Tạo Asset 6 Bước (Mẫu B)

Theo `DEC-022`, **cấm AI/Agent tự ý vẽ hoặc sinh asset đồ họa Đại Việt mới** khi chưa được người dùng chọn phương án và chỉ định công cụ ở **Pha 5 (`feature/p5-art-mau-b`)**. Mọi đợt sản xuất asset gốc (Chiến thuyền, Bãi cọc Bạch Đằng, Bộ binh/Kỵ binh/Danh tướng, Công trình `City/Fort/Camp/Dock`, Địa hình `TileSet`) đi qua quy trình 6 bước chuẩn hóa:

```mermaid
flowchart LR
    B1["1. Brief & Era-gating\n(Danh mục, niên đại, phe)"] --> B2["2. Thử hình & Duyệt mẫu\n(Cổng dừng hỏi người dùng)"]
    B2 --> B3["3. Quy chuẩn Kích thước,\nTên snake_case & Màu phe"]
    B3 --> B4["4. Cutout Rig, Pivot\n& Texture Atlas"]
    B4 --> B5["5. Xuất file & Gắn\n.tres / .tscn"]
    B5 --> B6["6. Checklist Kiểm tra\nView 2D & 60 FPS"]
```

### Chi tiết từng bước sản xuất
1. **Bước 1 — Brief & Phạm vi (`Era-gating`):** Xác định rõ binh chủng/công trình/địa hình thuộc *Era Pack* nào (ví dụ Thời Trần thế kỷ XIII: không súng hỏa mai, không giáp cận đại), các trạng thái cần có (`idle, move, attack, hit, death` cho quân; `intact, damaged` cho công trình) và góc nhìn chếch thống nhất.
2. **Bước 2 — Thiết kế & Thử hình (Chốt mẫu tại `R4-T2`):** Dựng mẫu thử trên chính khung cảnh Bạch Đằng `10101` (so sánh tỷ lệ với ô Hex và UI `theme.tres`) để người dùng duyệt trước khi nhân rộng sang `10102–10106`.
3. **Bước 3 — Kích thước, Quy ước Tên & Màu sắc:**
   * Tên file 100% chữ thường `snake_case`, lưu vào thư mục sạch `res://assets_clean/daiviet/...` (thay thế hoàn toàn `res://assets_placeholder/gc_rome/` đang dùng tạm ở Pha 0–4).
   * Thống nhất kích thước tham chiếu khớp bán kính Hex `HEX_SIZE = 48.0 px`, chừa khoảng đệm an toàn (*padding*) chống cắt viền khi biến dạng `Squash & Stretch`.
   * Dùng vùng màu trung tính trên áo giáp/cờ hiệu để `FactionTint.gdshader` nhuộm màu phe sắc nét.
4. **Bước 4 — Cutout Rig, Pivot & Texture Atlas:**
   * Chia bộ phận quân (`thân, đầu, tay vũ khí, khiên/cờ hiệu`) theo phân cấp xương `Node2D` trong `unit_view.tscn`, đặt đúng tâm xoay (*pivot*) tại khớp vai/cổ tay/hông và gán socket neo hiệu ứng.
   * Gom các mảnh vào **Texture Atlas** dùng chung theo binh chủng/nhóm đơn vị để giữ nguyên **2D Batching** trên `gl_compatibility` (hạn chế chuyển texture giữa các Draw Call).
5. **Bước 5 — Xuất file & Tích hợp Editor-First:**
   * Nhập tài nguyên đã duyệt vào Godot với bộ lọc phù hợp. Với ảnh PNG/WebP, kiểm alpha và viền. Gắn vào hồ sơ hoặc bảng trình diễn theo ID ở trên. Với địa hình, dùng `TileSet` của `battle_map.tscn`. Giữ Def độc lập với đường dẫn tài nguyên.
6. **Bước 6 — Checklist Kiểm tra Trước Khi Nghiệm thu:**
   * [ ] Đường dẫn `res://` đúng hoa/thường `snake_case`, không trỏ ra `Assets/`.
   * [ ] Pivot khớp tâm ô Hex, lật ngang (`flip_h`) không bị lệch trục vũ khí.
   * [ ] Hoạt ảnh `idle/move/attack/hit/death` chạy mượt ở mọi `zoom`, chuyển đổi sạch sang `StrategicTokenLayer` ở `zoom < 0.65`.
   * [ ] `AssetIpAuditor` (`--suite=release_export`) báo `PASS` và giữ vững **60 FPS** trên Web/Android.
