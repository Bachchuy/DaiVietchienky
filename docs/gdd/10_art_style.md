# 10. Phong cách Mỹ thuật & Hệ thống Kết xuất

[← Quay lại Mục lục GDD](00_index.md)

---

## 10.1. Định hướng Thẩm mỹ & Lộ trình Chuyển đổi Placeholder (`DEC-022`, `DEC-030`)

* **Phong cách chính thức đã chốt:** **Mẫu B — 2D Cách điệu Lịch sử (2D Stylized Historical Map & Cutout Unit Rig)**.
* **Hai giai đoạn tài nguyên (`DEC-030`):**
  * **Giai đoạn Dev (`Pha 0 – Pha 4`):** Sử dụng bộ tài nguyên tạm chuyển đổi offline từ *GC Rome* sang định dạng chuẩn Godot (`.tres` `TileSet` Hexagon, `AtlasTexture`, `SpriteFrames`/`AnimationLibrary`, `StyleBoxTexture` 9-slice) đặt cô lập tại `res://assets_placeholder/gc_rome/` để kiểm thử nhanh ở 60 FPS mà **không mang parser `.bin`/`.xml` vào runtime**.
  * **Giai đoạn Mỹ thuật Gốc (`Pha 5 – Pha 6`):** Dừng hỏi người dùng chọn công cụ trước khi sinh asset Đại Việt (`DEC-022`), thay sạch 100% placeholder bằng bộ **Mẫu B** tại `res://assets_clean/daiviet/`.
* **Thẩm mỹ tổng thể:**
  * Bản đồ chiến thuật mang sắc thái bản vẽ quân sự cổ điển, tương phản địa hình rõ nét (sông ngòi xanh trầm, rừng tre nứa, đồi đất nung, thành trì mái ngói/đá xám) để người chơi đọc nhanh thế trận chỉ trong một cái nhìn.
  * Đơn vị quân sử dụng tạo hình **2D cách điệu sắc nét**, tỷ lệ vừa vặn trong ô Hex, trang phục/khí giới chuẩn niên đại Việt Nam qua từng *Era Pack* và tách biệt rõ hình dáng (*silhouette*) giữa 5 nhánh binh chủng (`INFANTRY`, `ARCHERY`, `CAVALRY`, `SIEGE`, `NAVAL`).
  * Công trình (`City`, `Fort`, `Camp`, `Dock`) dựng theo khối nhìn chếch rõ ràng, có trạng thái trực quan **còn nguyên vẹn** vs **hư hại / vỡ tường (`building_hp == 0`)**.
  * Chân dung tướng là tranh minh họa tái dựng theo tư liệu trang phục thời đại (không gắn nhãn ảnh gốc lịch sử nếu không có di ảnh xác thực).

---

## 10.2. Kiến trúc `UnitView` Cutout Rig & Tối ưu 2D Batching

Theo chuẩn diễn hoạt cắt ghép 2D trên Godot 4.7 (`gl_compatibility`):
* **`res://game/battle/units/unit_view.tscn`:** Cấu trúc Component gồm phân cấp xương `Node2D` (thân, đầu, vũ khí, khiên/cờ hiệu), `AnimationPlayer` dùng chung theo binh chủng (`idle`, `move`, `attack`, `hit`, `death`), `UnitAnimatorComponent`, `HealthBarComponent` (thanh HP chia vạch theo số cờ `num_stacks` còn sống & biểu tượng Cấp), `StatusBadgeComponent` (icon 4 bậc Sĩ khí & hiệu ứng CC).
* **Gộp Texture Atlas & Shader phân phe:** Các bộ phận lính dùng chung Texture Atlas và Resource thay Skin để giữ tối đa **2D Batching** trên `gl_compatibility`; phân biệt phe bằng `FactionTint.gdshader` đồng bộ bảng màu phe (Đại Việt, Đồng minh, Đại Nguyên / Đối phương) kèm huy hiệu hình học hỗ trợ người mù màu.

---

## 10.3. Kiến trúc 16 Lớp Kết xuất Phân tầng (`gl_compatibility` 60 FPS)

Toàn bộ màn chơi tổ chức trực tiếp trong View 2D của Godot Editor (`battle.tscn` + `battle_map.tscn` dùng `TileMapLayer`), chia làm **15 lớp không gian bản đồ (`Node2D` theo `z_index`) + 1 lớp HUD (`CanvasLayer`)**:

| Nhóm | Lớp kết xuất (`z_index`) | Vai trò |
|---|---|---|
| **1. Địa hình & Lưới** | `1. GroundLayer (TileMapLayer z=0)`<br/>`2. WaterAndTideLayer (TileMapLayer z=2)`<br/>`3. GridHexLayer (z=4)`<br/>`4. FactionBorderLayer (z=6)` | Mặt đất, sông biển, bãi cọc `StakedWater`, lưới Hex `Pointy-topped` và ranh giới lãnh thổ. |
| **2. Vùng Tương tác** | `5. ReachableAreaLayer (z=12)`<br/>`6. AttackableAreaLayer (z=14)`<br/>`7. SkillAreaLayer (z=16)`<br/>`8. SelectionAndAimLayer (z=18)` | Vùng đi xanh, vùng tầm bắn Đỏ (chạm 1 lần đánh ngay), vùng AoE vàng và đường dẫn MP. |
| **3. Thực thể & Sương mù** | `9. BuildingAndFortLayer (z=28)`<br/>`10. UnitBaseAuraLayer (z=32)`<br/>`11. UnitModelLayer (z=36)`<br/>`12. StrategicTokenLayer (z=38)`<br/>`13. MapEffectLayer (z=42)`<br/>`14. FogOfWarLayer (z=48)` | Công trình (kèm trạng thái vỡ tường), vòng chân tướng/hào quang, mô hình `UnitView` (hiện khi `zoom >= 0.65`), huy hiệu tối giản (hiện khi `zoom < 0.65`), hạt `CPUParticles2D` và lớp phủ Sương mù 3 cấp. |
| **4. HUD & Chữ nổi** | `15. WorldSpaceUnitHudAndTextLayer (z=55..70)`<br/>`16. ScreenHudCanvasLayer (CanvasLayer=10)` | Thanh máu chia cờ, badge Sĩ khí/Cấp, số sát thương nảy lên và các Scene `.tscn` HUD (`top_bar`, `unit_inspector`, `command_dock`, Modals). |

---

## 10.4. Hướng nhìn, UI Theme & Quản trị Placeholder

* **Hướng nhìn & Tỷ lệ:** Toàn bộ đơn vị thống nhất hướng nhìn ngang chếch (tự động lật ngang `flip_h` theo hướng tiến công giữa các ô Hex).
* **UI Theme (`res://ui/common/theme.tres`):** Khung bảng nền giấy cổ sáng/nâu gỗ dịu mắt, viền trang trí tối sắc nét, font chữ hỗ trợ đầy đủ dấu tiếng Việt với độ tương phản cao trên cả màn hình điện thoại lẫn trình duyệt Desktop.
* **Kiểm soát Placeholder (`DEC-030`):** Bộ asset tạm ở `res://assets_placeholder/gc_rome/` (và bất kỳ placeholder nào khác) chỉ tồn tại trong giai đoạn `Pha 0–4`, phải được đánh dấu `DEV_PLACEHOLDER` trong `ASSETS.md` và thay thế sạch 100% bằng bộ Mẫu B Đại Việt (`res://assets_clean/daiviet/`) qua quy trình tại [13_asset_pipeline_ip.md](13_asset_pipeline_ip.md) và [ASSET_CATALOG.md](../assets/ASSET_CATALOG.md) trước khi xuất bản 1.0 (`AssetIpAuditor --strict-release`).

### Liên kết trình diễn B2

Hồ sơ 12 loại quân, thuyền vận chuyển và animation chung được chọn qua [UnitVisuals](../../game/visuals/units/unit_visuals.tres). Lục quân lên thuyền ưu tiên hình vận chuyển, hải quân giữ hình riêng.

### Hình bản đồ từ B5a

`BattleMapView.visuals` nhận [MapVisuals](../../game/battle/map/map_visuals.tres). Chỉnh đường dẫn, tỷ lệ, độ lệch và lọc ảnh theo loại công trình. Trại dùng `Camp` khi phe 1 giữ, `Camp_hostile` cho các phe khác. Giữ ảnh thành lớn cho 7 ô. Bảng thẻ B4 độc lập với hình bản đồ.

Vật thể trang trí dùng loại và số biến thể do `MapTerrainComposer` cung cấp. Thứ tự tệp trong nhóm quyết định ảnh được chọn. Tỷ lệ và độ lệch chân ảnh nằm trong cấu hình. Khi thay cấu hình, lớp vẽ đóng gói lại ảnh. Giữ ngưỡng 600 sprite, từ 601 dùng mesh chia cụm. Trong bản dev, thiếu ảnh thì bỏ vật thể trang trí và dùng dấu `city` sẵn có cho vị trí công trình, giữ tên và cờ. Cần kiểm tra gói đầy đủ trước khi duyệt hình.

### Ảnh địa hình trên HUD từ B5b

Thẻ địa hình và bảng chi tiết dùng chung [TerrainCatalog](../../ui/battle_hud/terrain_catalog.tres). Mỗi khóa `BattleMapState.TerrainType` chọn một `Texture2D`. Dùng `AtlasTexture.region` để chỉnh từng vùng cắt trong Inspector hoặc gắn ảnh riêng. Bộ hiện tại dùng cột đầu, hàng 0–8 và hàng 13 cho `HIGH_MOUNTAIN` (ID 9). Kích thước ảnh xem trước độc lập với kích thước ô logic, phép đổi tọa độ và thứ tự hàng bản đồ.

Ô chưa khám phá luôn ẩn ảnh. Thiếu ảnh, vùng cắt rỗng hoặc vượt biên thì HUD giữ nội dung được phép hiển thị và xóa hình cũ. Việc ẩn ảnh trong HUD không thay thế yêu cầu đủ tệp cho TileSet bản đồ.

### Phối hợp hình và âm từ B5c

Khi thay âm phản hồi, chỉnh [cấu hình âm theo sự kiện](11_audio_vfx.md#âm-theo-sự-kiện-từ-b5c). Giữ thời điểm phát do giao diện và BattleFxBridge quyết định, kể cả khi thay hình của từng loại quân.
