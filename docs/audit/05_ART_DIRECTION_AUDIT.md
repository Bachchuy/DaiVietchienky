# 05 — KIỂM TOÁN ĐỊNH HƯỚNG MỸ THUẬT & HIỂN THỊ (ART DIRECTION & VISUAL AUDIT)

Định hướng thiết lập trong `docs/art/art_style_guide.md` và `docs/gdd/10_art_style.md`: **2D historical stylized vẽ tay (không pixel art), bối cảnh Đại Việt thời Trần**, ánh sáng mềm từ trên-trái, góc nhìn orthographic 3/4 trên lưới hex `64×44` (scale tile `128×148`).

---

## 1. Visual Consistency (`ART-01` — High, Confirmed)

Quan sát trực tiếp qua 10 ảnh chụp trong game (`evidence/screens/*.png`) và 6 tài nguyên gốc `assets_clean/` cho thấy dự án đang ở trạng thái **ghép 4 phong cách khác nhau trên cùng một màn hình**:

1. **Sprite quân, công trình, thuyền chiến & UI khung trong trận ([05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png), [09_facility_modal.png](evidence/screens/09_facility_modal.png), [11_after_turns.png](evidence/screens/11_after_turns.png)):**
   - **100%** lính bộ, cung nỏ, kỵ binh, voi chiến, thuyền chiến (`navy_galley` phong cách trireme Địa Trung Hải), máy bắn đá (`siege_catapult`) và khung UI 9-slice đều là tài sản *Great Conqueror: Rome* — tả thực thu nhỏ, tương phản cao, tỉ lệ giải phẫu chuẩn La Mã.
2. **Chân dung tướng Đại Việt ([tran_thai_tong.png](../../assets_clean/daiviet/portraits/tran_thai_tong.png), [le_phu_tran.png](../../assets_clean/daiviet/portraits/le_phu_tran.png), [01_main_menu.png](evidence/screens/01_main_menu.png)):**
   - Hai chân dung AI-generated `512×512` mang phong cách hội họa kỹ thuật số tả thực mềm mại, nhưng lại đứng cạnh chân dung La Mã mờ (`portrait_01.webp`) ngay trên Main Menu, trên nền 2 mảng màu phẳng xám/nâu thiếu họa tiết.
3. **Thử nghiệm đơn vị Đại Việt ([spearman_clean.png](../../assets_clean/units/spearman_demo/spearman_clean.png), [dv_mong_dong_source.png](../../assets_clean/gpt_bach_dang/source_ai/dv_mong_dong_source.png)):**
   - `spearman_demo` theo phong cách truyện tranh/cel-shading với **nét viền mực đen rất dày**; `dv_mong_dong_source.png` dùng nét mực trung bình trên **nền trắng đục chưa tách alpha**; `dai_viet_emblem.png` còn **nền đen vuông** chưa cắt tròn. Không một tài nguyên nào trong cụm này đồng nhất nét vẽ hay bảng màu với chân dung hoặc nền bản đồ.
4. **Nền địa hình trận đánh vs Bản đồ chiến dịch ([02_campaign_screen.png](evidence/screens/02_campaign_screen.png) vs [05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png)):**
   - Bản đồ chiến dịch có độ tương phản tốt hơn nhờ sông xanh, ranh giới đứt nét, núi và cụm cây, nhưng `terrain_hex_atlas.png` (`512×2072`) lại là các ô lục giác màu phẳng đơn điệu, còn nền `MapGroundPainter` trong trận dùng nhiễu FBM mờ mềm, đặt các sprite *GC Rome* sắc nét nổi bật nhưng lạc tông lên trên.

---

## 2. Terrain & Map Rendering (`ART-02` — Medium, Confirmed; `GPL-04`)

### 2.1. Kiến trúc render thực tế khác tài liệu
Mặc dù `game/battle/map/battle_map.tscn` chứa đầy đủ các node `TileMapLayer` (`GroundLayer`, `FogOfWarLayer`, v.v.), kiểm tra scene & code xác nhận:
- `GroundLayer` (`battle_map.tscn:28`) và `FogOfWarLayer` (`battle_map.tscn:72`) đều đặt **`visible = false`**. `GroundLayer` chỉ được giữ để mượn phép chiếu `map_to_local()` / `local_to_map()`.
- Mặt đất và nước thực tế được vẽ bằng `GroundPainter` (`Sprite2D` + shader nội tuyến trộn 2 `ImageTexture` 2×1 texel/hex + 18 lần lấy mẫu `vnoise`/pixel/frame).
- Đồi/núi/rừng được `MapPropLayer` đóng gói thành atlas 1024px (`Sprite2D` khi `<= 600` props, hoặc chunked `ArrayMesh` 3000px khi `> 600` props).

### 2.2. Các lỗi hiển thị địa hình & Z-order đã xác nhận
1. **Mất sông vector master map ở mọi trận (`battle_map_view.gd:257,272`):** Đã đọc `crop_rivers` từ `WorldMapDef` nhưng gọi `_rebuild_vectors([], false, 1.35)` với mảng rỗng.
2. **Mất viền lãnh thổ Tây/Tây-Bắc/Đông-Bắc (`hex_geometry_builder.gd:182-195`):** Do chỉ duyệt `range(3)` khi bỏ qua ô `region_id <= 1`.
3. **Nét bờ sông răng cưa & thiếu chảy (`05_battle_map_idle.png`, `water_flow.gdshader:9`):** Đường viền bờ sông trong trận trông như dải răng cưa/chevron lặp đều dọc theo mép cong Chaikin; `water_flow.gdshader` dùng `SCREEN_UV` nên gợn nước trượt dính theo camera khi pan/zoom và chỉ áp dụng lên `WaterAndTideLayer` (bãi cọc), trong khi sông chính từ `GroundPainter` hoàn toàn tĩnh.
4. **Xung đột `z_index` & Y-sort:**
   - `UnitView` cộng dồn `z_index = 72` (`UnitLayer` 36 + `unit_view.tscn` 36, `z_as_relative = true`), khiến unit và `WorldHud` (`z=127`) vẽ **đè lên trên** `FogPainter` (`z=48`) và `EdgeClouds` (`z=50`), còn hạt VFX (`z=42`) vẽ **sau lưng** quân (`ARC-02`/`UIX-05`).
   - Núi cao trong `PropLayer` (`10 + 2 = 12`) trùng `z_index = 12` của `ReachableAreaLayer`; các chunk `ArrayMesh` 3000px dùng tọa độ world ở `(0,0)` nên mất Y-sort giữa các chunk trên Đại bản đồ.
   - Trên [05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png), nhãn `"Lv1"` trên đầu hàng lính dưới chồng lên chân hàng lính phía trên.

---

## 3. Animation Audit (`ARC-02`, `UIX-05` — Confirmed)

- **Chuẩn hiện tại (`assets_placeholder/gc_rome/units/`):** `AnimatedSprite2D` dùng `SpriteFrames` 8 frame/anim (`400×360`/frame) + `AnimationPlayer` (`unit_common_anims.tres`). Chưa có Cutout Rig `Node2D` (theo kế hoạch chuyển sang Pha 5).
- **Lỗi đồng bộ Animation – Logic:**
  1. **Lệch tên animation chết:** `unit_view.gd:337` kiểm tra `anim_name == &"death"`, nhưng toàn bộ `SpriteFrames` đặt tên là `&"die"` (`infantry_spearman_frames.tres:222`). Kèm theo việc `UnitLayer.sync_all_units()` xóa node trước `_handle_attack_fx()`, animation chết **không bao giờ chạy**.
  2. **Kẹt frame sau `attack`/`hurt`:** `unit_view.gd:331-337` không nối `sprite.animation_finished` về `&"idle"`.
  3. **Hướng lao sai khi lật trái (`flip_h = true`):** `unit_common_anims.tres:8-15` dịch `VisualPivot.position.x = +14px` trong khi `flip_h` chỉ đặt trên `Sprite`, nên lính quay sang trái vẫn giật lùi về phải khi đánh.
  4. **Trạng thái đã hành động tắt ngầm (`unit_view.gd:194`):** Hardcode `acted_dim = 0.0`, mất dấu hiệu nhận biết trực quan quân đã hết lượt.
  5. **Chế độ zoom chiến lược (`unit_view.gd:320-324`):** Khi thu nhỏ `< 0.65`, `StrategicToken` bật nhưng `WorldHud` không ẩn nên pin chân dung phóng đại `2.0x` đè che token.

---

## 4. Historical Art Direction (Phân loại theo bằng chứng sử liệu)

Tuân thủ nguyên tắc không tự tạo nguồn sử liệu và phân tách 5 cấp độ tin cậy cho các asset hiện diện trong dự án:

| Hạng mục / Asset | Quan sát thực tế | Phân loại sử liệu | Giải thích |
|---|---|---|---|
| **Bối cảnh trận Bình Lệ Nguyên 1258 (Sông Cà Lồ, quân Đại Việt vs kỵ binh Mông Cổ)** & **Bãi cọc Bạch Đằng** | `stage_10101.tres`, `docs/art/art_style_guide.md:43` | **Có sử liệu xác nhận (Documented Context)** | Sự kiện chiến dịch Bình Lệ Nguyên 1258 và địa hình sông/bãi cọc Bạch Đằng có cơ sở chính sử & khảo cổ được dẫn chứng (Bảo tàng Lịch sử Quốc gia cho di tích Bạch Đằng). |
| **Hình xăm `"殺韃"` (Sát Thát) trên cánh tay lính giáo `spearman_demo`** | [spearman_clean.png](../../assets_clean/units/spearman_demo/spearman_clean.png) | **Có sử liệu xác nhận (về tục lệ) / Phục dựng có căn cứ (về vị trí, nét chữ)** | Tục thích chữ *Sát Thát* thời Trần có ghi chép sử liệu; kiểu chữ Hán cụ thể và cách bố trí lên cẳng tay kết hợp giáp lá là phục dựng mỹ thuật. |
| **Thuyền Mông Đồng có mái che nan & 3 mái chèo** | [dv_mong_dong_source.png](../../assets_clean/gpt_bach_dang/source_ai/dv_mong_dong_source.png) | **Phục dựng có căn cứ / Giả thuyết hợp lý** | Tên gọi thuyền nhẹ/thuyền chiến cổ có trong sử liệu, nhưng cấu trúc mui, thân, chèo chi tiết là phục dựng diễn giải phục vụ nhận diện gameplay (`art_style_guide.md:45`). |
| **Chân dung Trần Thái Tông (Mũ bình thiên 12 lưu, áo bào rồng)** & **Lê Phụ Trần (Mũ đầu hổ, giáp vảy vàng)** | [tran_thai_tong.png](../../assets_clean/daiviet/portraits/tran_thai_tong.png), [le_phu_tran.png](../../assets_clean/daiviet/portraits/le_phu_tran.png) | **Chưa có bằng chứng / Hư cấu nghệ thuật** | Không có chân dung đương đại thế kỷ XIII xác thực; trang phục mũ bình thiên và mũ đầu hổ mang ảnh hưởng hình tượng võ tướng Đông Á phổ thông/Tống–Minh hơn là hiện vật thời Trần đã kiểm chứng. |
| **Trống đồng + Rồng trên `dai_viet_emblem.png` & Màu Đỏ/Xanh/Xanh lá theo phe** | [dai_viet_emblem.png](../../assets_clean/emblems/dai_viet_emblem.png) | **Hư cấu phục vụ gameplay** | Huy hiệu tròn kết hợp họa tiết Đông Sơn với rồng và quy ước màu phe là biểu tượng nhận diện UI/chiến thuật hiện đại, không phải quân kỳ xác thực thế kỷ XIII. |
| **Lính khiên tròn/giáo dài, cung nỏ, voi giáp, máy bắn đá, thành đá & Trireme `gc_rome` trong bản chạy** | [05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png), [11_after_turns.png](evidence/screens/11_after_turns.png) | **Sai lệch lịch sử hoàn toàn (Placeholder La Mã)** | Toàn bộ quân chiến đấu hiện hành là tài nguyên La Mã cổ đại của *GC Rome*, xung đột trực tiếp với bối cảnh Đại Việt thế kỷ XIII. |
