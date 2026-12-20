# 11. Âm thanh, VFX & Phản hồi Va chạm (Game Feel)

[← Quay lại Mục lục GDD](00_index.md)

---

## 11.1. Triết lý Game Feel & Bảo toàn Tính Tất định

Mọi phản hồi âm thanh – hình ảnh hướng tới cảm giác va chạm đầm tay, trung thực với thời đại lịch sử (`Era-gating`) và **tuyệt đối không can thiệp vào `SeededRng` của mô phỏng chiến đấu** (mọi dao động rung màn hình và hạt đều dùng `_fx_rng` riêng).

```text
Sự kiện chiến trường (Tấn công / Crit / Mắc cọc / Phá tường / Lên cấp)
  └─> FeedbackDispatcher
        ├─ Trauma^2 Screen Shake (_fx_rng riêng)
        ├─ Local Hit-Stop (40–150ms cục bộ, KHÔNG đóng băng Engine.time_scale)
        ├─ Squash & Stretch Tween + Hit Flash 50ms (bảo toàn 2D Batching)
        ├─ Floating Combat Text (Trắng / Vàng Crit / Đỏ Flank-Cọc / Xanh Hồi / Lên Cấp)
        ├─ CPUParticles2D Object Pool (MapEffectLayer z=42)
        └─ 24-Channel AudioStreamPlayer2D Pool
```

---

## 11.2. Các Cơ chế Phản hồi Va chạm & Sự kiện Mới v4.0

1. **Rung màn hình `Trauma^2` (`BattleCameraController`):**
   * Cộng dồn vào `_trauma` $\in [0.0, 1.0]$, suy hao theo thời gian thực ($\text{DecayRate} = 1.2\text{ s}^{-1}$), biên độ $\text{Shake} = \text{Trauma}^2 \times \text{UserShakeScale}$.
2. **Local Hit-Stop (`40–150 ms`):**
   * Chỉ đặt `speed_scale = 0.0` tạm thời cho **2 đơn vị đang trực tiếp giao chiến** và chờ bằng `create_timer(..., true, false, true)` — **cấm đặt `Engine.time_scale = 0.0` toàn cục** để camera, HUD và âm thanh không bị khựng.
3. **Hit Flash `50 ms` giữ 2D Batching:**
   * Mặc định mọi đơn vị để `material = null` để gom batch; chỉ gán tạm `ShaderMaterial` chớp trắng 50ms khi trúng đòn rồi trả lại `null` (hoặc dùng `self_modulate` ở chế độ Low / *Reduce Flashing*).
4. **Phân cấp Va chạm & Sự kiện v4.0:**

| Mức Va chạm | `Trauma` | Hit-Stop | Hạt (`CPUParticles2D`) | Tình huống kích hoạt (gồm v4.0) |
|---|---:|---:|---|---|
| **Nhẹ** | `0.10–0.20` | `0 ms` | `2–4` hạt bụi/nước | Chọn quân, hành quân, chạm nút lệnh, lộ ô sương mù. |
| **Trung bình** | `0.30–0.50` | `40–60 ms` | `8–15` tia lửa/bụi đá | Giao tranh thường, phản kích, **rụng 1 cờ (`Stack Shrink`)**, **bào độ bền công trình (`BuildingDamaged`)**. |
| **Nặng** | `0.70–1.00` | `100–150 ms` | `25–45` bọt nước/gỗ/khói | Đòn `Crit`, thuyền sập bẫy `StakedWater`, voi xung kích, **sập tường công trình về `0 HP` (`WallBreached`)**. |
| **Thăng cấp & Chiếm thành** | `0.15` | `0 ms` | Hào quang vàng (`12` hạt) | **Đơn vị lên cấp (`LevelUp` Lv.2..6):** chớp vàng nhẹ + chữ nổi `CẤP X!` + tù và ngắn; **Chiếm công trình:** cắm cờ phe mới + hồi âm chiêng trống. |

5. **Số Sát thương Nảy lên (`Floating Combat Text`):**
   * Trắng (`-82`): đòn thường · Vàng cam lớn (`-123!`): `Crit` · Đỏ tươi (`-74`): `Flank` / `StakedWater` · Xanh lục (`+30`): hồi máu công trình · Nâu đá (`-23 Tường`): sát thương công trình.

---

## 11.3. Hệ thống Hạt `CPUParticles2D` Pool & `Era-gating`

Ưu tiên **`CPUParticles2D` kết hợp Object Pooling** thay cho `GPUParticles2D` để tránh khựng biên dịch shader trên WebGL2 và GPU di động (`gl_compatibility`, giữ 60 FPS):
* `DustTrailCPU2D` (`8–15` hạt) · `MetalSparksCPU2D` (`12–20`) · `WaterSplashCPU2D` (`15–28`, va cọc Bạch Đằng) · `FireEmbersCPU2D` (`25–50`) · `MoraleAuraCPU2D` (`10–15`) · `WallRubbleCPU2D` (`15–25`, đánh công trình — mới v4.0).
* `GunpowderSmokeCPU2D` (`20–35` hạt): **Khóa chặt `Era-gating`** — chỉ mở từ thời Hồ – Lê Sơ (TK XV) đến Tây Sơn (TK XVIII), cấm xuất hiện ở Slice-01 `10101` (1288).

---

## 11.4. Kiến trúc Âm thanh Godot 4.7 Native & Trợ năng

* **4 Audio Bus độc lập (`default_bus_layout.tres`):** `Master` *(gắn `AudioEffectHardLimiter` chống vỡ tiếng)* $\to$ `BGM`, `SFX`, `Voice/Horn`, `UI`.
* **Tận dụng Stream & Pooling gốc Godot 4.7:**
  * Dùng **`AudioStreamRandomizer`** cho biến thể âm thanh vũ khí/bước chân/nước bắn (tránh lặp đơn điệu).
  * Dùng **`AudioStreamPolyphonic`** trên `AudioStreamPlayer` / `AudioStreamPlayer2D` kết hợp Pool gọn (`24` node sa bàn + `6` node UI) để phát chồng nhiều SFX mượt mà không lag cấp phát bộ nhớ trên Web/Android.
  * Dùng **`AudioStreamInteractive`** chuyển nhịp mượt mà giữa các pha nhạc nền (*Dynamic BGM*: *Player Turn* nhạc cụ dân tộc trầm tĩnh $\leftrightarrow$ *Combat / AI Turn* trống trận dồn dập $\leftrightarrow$ *Nguy cấp / Hậu cần* ở P3+).
* **`Era-gating` âm thanh:** Tiếng súng/pháo (`sfx_naval_gun`, `sfx_gunfire`) chỉ mở từ thế kỷ XV+; Slice-01 (1288) chỉ dùng đao kiếm, trường giáo, cung nỏ, thủy chiến, va cọc, hỏa thuyền, trống đồng, tù và, kèm hiệu ứng phá tường/chiếm bến và thăng cấp.
* **Trợ năng:** Thanh trượt `Screen Shake Scale (0%–100%)`, chế độ **`Reduce Flashing`** (chuẩn WCAG 2.3.1), và 3 mức chất lượng hạt (`Low: amount_ratio = 0.4` / `Medium` / `High`).

### Liên kết trình diễn B2

Âm tấn công và di chuyển của 12 loại quân được tra theo troop_id qua [UnitVisuals](../../game/visuals/units/unit_visuals.tres). Giữ nguyên bus và sự kiện phát.

### Trạng thái công trình từ B5a

[MapVisuals](../../game/battle/map/map_visuals.tres) cung cấp hình tĩnh. Lớp công trình vẫn chọn biến thể theo phe và làm tối hình khi công trình có độ bền tối đa dương và HP về 0. Thay hình không phát thêm sự kiện, thay đổi VFX, âm thanh hay RNG.

Từ B5b, [ảnh xem trước địa hình](10_art_style.md#ảnh-địa-hình-trên-hud-từ-b5b) chỉ cấp texture cho hai màn HUD. Giữ nhịp mở thẻ, hiệu ứng trên bản đồ và âm thanh hiện có.

### Âm theo sự kiện từ B5c

[AudioCues](../../game/audio/audio_cues.tres) là cấu hình chỉ đọc của gói hiện tại. Trong Inspector, chỉnh `ui_sfx` cho `click` và `cancel` của AudioService. Dùng `battle_sfx`, `battle_music` và `tactic_sounds` cho BattleAudioManager. Các khóa `occupy` và `capture` có thể thay riêng. `horn`, `cast_skill` và chiến thuật 10001 dùng chung tệp gốc nhưng là ba liên kết độc lập. Các giá trị chiến thuật trên từng BattleAudioManager vẫn có thể chỉnh riêng.

Giữ thứ tự ưu tiên âm theo quân trước hiệu ứng dự phòng. Tên sự kiện trận chưa biết giữ mặc định tiếng kiếm như trước. Với khóa đã cấu hình, đường dẫn rỗng, sai kiểu, thiếu âm hoặc thiếu clip con của randomizer thì bỏ âm đó. Gói thiếu tài nguyên không đạt kiểm định. Giữ điều kiện niên đại, 6 kênh UI, 24 kênh hiệu ứng trận, các âm toàn cục, ba trạng thái nhạc `calm`, `combat`, `climax` và toàn bộ bus, âm lượng, thời điểm phát.
