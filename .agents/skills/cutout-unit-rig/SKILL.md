---
name: cutout-unit-rig
description: >-
  Thiết kế và hiện thực hóa diễn hoạt quân 2D dạng cắt ghép (Cutout / Puppet
  Animation kiểu EasyTech) trong Godot 4.7 cho Đại Việt Chiến Kỳ: phân cấp
  xương Node2D, AnimationPlayer dùng chung theo binh chủng, thay Skin qua
  Resource và gộp Texture Atlas giữ 2D batching. Dùng ở Cổng R4 (Mẫu B) hoặc
  khi mở rộng UnitView / UnitAnimatorComponent cho lính cắt ghép bộ phận.
---

# Cutout Unit Rig — Tách Khung Chuyển Động & Skin Trong Godot 4.7

Áp dụng mô hình **Puppet Animation + Texture Atlas** (học tư duy kiến trúc
từ dòng game chiến thuật EasyTech, viết thuần bằng Godot 4.7 Standard API +
Typed GDScript 2.0, tài nguyên sạch 100% theo `ASSETS.md`).

## 1. Nguyên Tắc Bắt Buộc

1. **Tách rời Animation và Ngoại hình:**
   - Tạo **1 Rig mẫu dùng chung cho mỗi dáng binh chủng** (vd: bộ binh giáo,
     cung/nỏ thủ, kỵ binh, chiến thuyền).
   - Mọi đơn vị cùng dáng (Đại Việt vs Đại Nguyên) dùng chung `AnimationPlayer`,
     chỉ thay mảnh ảnh (`Skin`) nạp từ tầng `Data (.tres)`.
2. **Bảo toàn 2D Batching (`gl_compatibility` / 60 FPS):**
   - Gom tất cả mảnh bộ phận của cùng nhóm quân vào **1 Texture Atlas** duy nhất
     (tương tự vai trò sprite sheet + XML tọa độ), dùng `AtlasTexture` hoặc
     `Sprite2D.region_enabled = true` (`region_rect`) để Godot gom Draw Call.
   - Đảm bảo shader phe (`faction_tint.gdshader`) chỉ tạo material riêng khi đổi
     màu phe, tránh phá batching hàng loạt không cần thiết.
3. **Điểm neo tách biệt (Socket Markers):**
   - Đặt `Marker2D` cố định trên Rig cho điểm trúng đòn (`HitPoint`), bóng
     chân (`Shadow`) và điểm phát VFX/đạn (`FX_Attack`) thay vì hardcode tọa độ
     pixel trong code.
4. **Kỷ luật R4 & Script ≤ 400 dòng:**
   - Cấm tự vẽ/sinh ảnh mới khi chưa được người dùng duyệt ở cổng `R4`.
   - Mọi test demo có thể dùng bộ phôi sẵn ở `res://assets_clean/units/spearman_demo/`
     chỉ khi được giao task cụ thể.

## 2. Cấu Trúc Scene Rig Chuẩn (`.tscn`)

Dựng bằng Editor-First (`.tscn`), tuyệt đối không dùng `_build_xxx()` sinh
node bằng code:

```text
RigSpearman (Node2D)                    # Gắn script mỏng điều khiển skin/anim
├── Shadow (Sprite2D)                   # Bóng dưới chân (z_index = -1)
├── RootBone (Marker2D)                 # Gốc di chuyển/nhún toàn thân
│   ├── Torso (Sprite2D)                # Đặt offset tại khớp hông/lưng
│   │   ├── Head (Sprite2D)             # Khớp cổ
│   │   ├── ArmLeft (Sprite2D)          # Tay sau (z_index < Torso)
│   │   ├── LegLeft (Sprite2D)          # Chân sau (z_index < Torso)
│   │   ├── LegRight (Sprite2D)         # Chân trước
│   │   └── ArmRight (Sprite2D)         # Tay trước cầm vũ khí
│   │       └── WeaponSlot (Sprite2D)   # Tách riêng để đổi giáo/kiếm/nỏ
│   └── Sockets (Node2D)
│       ├── HitPoint (Marker2D)         # Tâm nhận đòn / popup sát thương
│       └── FX_Attack (Marker2D)        # Đầu mũi giáo / dây cung để spawn VFX
└── AnimationPlayer                     # Bộ clip chuẩn: idle, walk, attack, hurt, death
```

### Quy ước Pivot & Z-Order
- Đặt tâm xoay (`Sprite2D.offset` hoặc vị trí `Sprite2D` dưới node khớp `Marker2D`)
  đúng tại **khớp nối** (vai, khuỷu tay, hông, cổ), tương đương `refx`/`refy`.
- Chỉnh thứ tự đè lớp (`z_index` hoặc thứ tự trong Scene Tree): tay/chân sau nằm
  dưới `Torso`, tay/chân trước và `WeaponSlot` nằm trên `Torso`.

## 3. Kết Nối Tầng Data (`.tres`) & `UnitView`

`TroopDef` (`res://data/defs/troop_def.gd`) đã có `@export var unit_scene: PackedScene`.
Khi triển khai lính Cutout, dùng Resource con chứa bộ vùng cắt mảnh:

```gdscript
class_name TroopSkinDef
extends Resource

@export var atlas_texture: Texture2D
@export var head_region: Rect2
@export var torso_region: Rect2
@export var arm_left_region: Rect2
@export var arm_right_region: Rect2
@export var leg_left_region: Rect2
@export var leg_right_region: Rect2
@export var weapon_region: Rect2
```

Áp dụng lên Rig trong Presentation (không đụng tầng `sim/`):

```gdscript
func apply_skin(skin: TroopSkinDef) -> void:
	if skin == null or skin.atlas_texture == null:
		return
	_apply_part(head_sprite, skin.atlas_texture, skin.head_region)
	_apply_part(torso_sprite, skin.atlas_texture, skin.torso_region)
	_apply_part(arm_left_sprite, skin.atlas_texture, skin.arm_left_region)
	_apply_part(arm_right_sprite, skin.atlas_texture, skin.arm_right_region)
	_apply_part(leg_left_sprite, skin.atlas_texture, skin.leg_left_region)
	_apply_part(leg_right_sprite, skin.atlas_texture, skin.leg_right_region)
	_apply_part(weapon_sprite, skin.atlas_texture, skin.weapon_region)


func _apply_part(part: Sprite2D, tex: Texture2D, region: Rect2) -> void:
	if part == null:
		return
	part.texture = tex
	part.region_enabled = region.has_area()
	if region.has_area():
		part.region_rect = region
```

## 4. Bộ Clip Chuẩn & Kiểm Thử

1. **Tên clip đồng bộ với `UnitAnimatorComponent`:** `idle`, `walk`, `attack`, `hurt`, `death`.
2. **Đặt `RESET` track trong `AnimationPlayer`:** Luôn có animation `RESET` lưu vị trí/góc xoay/alpha mặc định để chuyển state hoặc đổi skin không bị lệch khớp.
3. **Kiểm chứng sau khi dựng/sửa:**
   - Chạy test đơn vị presentation:
     `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=unit_view`
   - Kiểm tra trực quan bằng `F5` trong Godot Editor: phóng to camera cận cảnh, kiểm tra `idle` → `attack` → `hurt` không bị đứt rời khớp vai/hông và không rơi về `0,0`.
   - Nếu thêm asset ảnh thật sau khi qua cổng `R4`, đăng ký đầy đủ vào `ASSETS.md` và chạy `AssetIpAuditor` (`--suite=tran_campaign`).
