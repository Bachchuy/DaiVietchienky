# 08. Kịch bản, Lịch sử & Tường thuật

[← Quay lại Mục lục GDD](00_index.md)

---

## 8.1. Tính toàn vẹn Sử liệu & Phân loại Chứng cứ

**Đại Việt Chiến Kỳ** bao quát tiến trình lịch sử quân sự Việt Nam **từ thời dựng nước & Bắc thuộc đến thế kỷ XVIII (Triều Tây Sơn)** theo từng *Era Pack*.

### 1. Hệ thống Evidence Grade vs. `modeling_type`
* **Evidence Grade (`A/B/C/D`)** đánh giá độ tin cậy của từng dữ kiện (`claim` gắn `source_ref` từ [appendices/sources.md](appendices/sources.md)):
  * **Grade A:** Đối chiếu chéo nhiều nguồn sơ cấp / khảo cổ độc lập (`[S12]–[S16]`).
  * **Grade B:** Chính sử / khảo cứu tin cậy nhưng giới hạn chi tiết chiến thuật cục bộ.
  * **Grade C:** Truyền thuyết địa phương hoặc còn tranh luận sử học.
  * **Grade D:** Chưa xác minh — cấm trình bày như sự thật lịch sử.
* **`modeling_type`** tách biệt hoàn toàn khỏi Evidence Grade: `historical_claim` *(sự thật lịch sử)*, `abstraction` *(cô đọng lối chơi)*, `fixture` *(cấu hình thử nghiệm cơ chế)*, `what_if` *(giả định)*. Tuyệt đối không nâng khống Evidence Grade để hợp thức hóa gameplay; phần chưa đối chiếu xong phải ghi `[CẦN THẨM ĐỊNH]`.

### 2. Phân kỳ Thời đại (`Era-gating`) & Tách bạch Bạch Đằng `938 / 981 / 1288`
* Tuân thủ chặt chẽ `Era-gating` cho binh chủng, trang bị và âm thanh (Súng Thần Cơ / Hỏa pháo chỉ mở từ thời Hồ – Lê Sơ thế kỷ XV trở đi, cấm ở thế kỷ X–XIII).
* Ba trận trên sông Bạch Đằng (**938 Ngô Quyền**, **981 Lê Hoàn**, **1288 Nhà Trần**) bắt buộc có `StageDef`, bản đồ, biên chế và hồ sơ `Dossier` hoàn toàn độc lập.

---

## 8.2. Bộ Quy chuẩn Thiết kế Kịch bản 5 Bước

1. **Sa bàn Phóng đại Chiến thuật (`Tactical Zoom-in Map`) & Điểm nghẽn:** Kích thước Skirmish/Slice `12×10` – `14×12` hex (`8–10` vòng); Standard `16×14` – `18×15` hex (`12–16` vòng); Major `24×20` – `32×26` hex (`16–22` vòng). Mỗi màn tái sử dụng chung bộ `TileSet` và `Facility` nhưng bố cục địa thế cục bộ riêng, có ít nhất `1–2` điểm nghẽn tự nhiên.
2. **Tương quan Lực lượng & Công trình:** Giữ tỷ lệ **Đại Việt (1) : Đối phương (1.5–2.2)**; bố trí công trình quân sự (`City/Fort/Camp/Dock` có `max_hp > 0`) làm điểm tựa hồi phục/che chắn chiến thuật; gán `AIArchetypeDef` cho từng phe máy và bật/tắt sương mù qua **`enable_fog`**.
3. **Điều kiện Thắng/Thua & 3 Sao thống nhất:** Kết hợp mục tiêu tấn công quyết định với giữ cứ điểm sống còn; chuẩn 3 Sao: **1★ Thắng trận** · **2★ Thắng `<= 8` lượt** · **3★ Tổn thất HP quân ta `<= 20%`**.
4. **Nhịp độ 3 Hồi:** Hồi 1 Mở màn & nhử địch (Vòng 1–3) → Hồi 2 Bước ngoặt môi trường `MapPhase` (Vòng 4–6) → Hồi 3 Tổng phản công & kết thúc (Vòng 7–10).
5. **Lời thoại gọn & Playtest Chống Co cụm (`Anti-Turtling`):** Lời thoại tối đa 2–3 câu mỗi sự kiện; yêu cầu tiêu diệt `>= 75%` quân địch khi đánh hết vòng buộc người chơi phải chủ động phản công.

---

## 8.3. Đặc tả Chuẩn Slice-01: Đại Chiến Bạch Đằng 1288 (`stage_id: 10101`)

### Thẩm định Sử học (`[S12]–[S16]`)
* **Quốc hiệu đối phương (`historical_claim` — Grade A):** **`Đại Nguyên (Quân Nguyên)`**, mã `historical_era = "Tran_Nguyen"`.
* **Phó tướng Trần Khánh Dư (`abstraction` / `fixture`):** Trong chính sử (`[S12]–[S14]`), Trần Khánh Dư lập công tại Vân Đồn (1287–1288), còn Bạch Đằng (9/4/1288) có Trần Quốc Tuấn cùng Nguyễn Khoái, Phạm Ngũ Lão, Trần Nhật Duật... Trong Slice-01, Trần Khánh Dư tạm đặt làm phó tướng thủy quân để kiểm thử cơ chế phối hợp 2 tướng; sang P3+ sẽ tách riêng màn **Vân Đồn (`10105`)** và trả đúng đội hình Nguyễn Khoái/Phạm Ngũ Lão cho Bạch Đằng.
* **Bãi cọc & Sa bàn (`fixture`):** Tham chiếu khảo cổ Yên Giang – Đồng Vạn Muối (`[S15]`) và Cao Quỳ (`[S16]`), mô hình hóa thành vùng `area_bai_coc` trên sa bàn `12×10` hex.

### Cấu hình Biên tập 2 Chiều (`stage_10101_map.tscn` + `stage_10101.tres`)
```gdscript
stage_id = 10101
code = "bach_dang_1288"
stage_name = "Đại Chiến Bạch Đằng 1288"
historical_era = "Tran_Nguyen"
modeling_type = "fixture"
coordinate_space = "odd_r"
map_width = 12
map_height = 10
max_rounds = 10
enable_economy = false
enable_fog = true           # [v4.0] Bật sương mù chiến tranh (FogDisk)
player_faction_id = 1
ai_difficulty = "normal"

# Factions:
# - 1: Đại Việt (Player)
# - 2: Đại Nguyên / Quân Nguyên (AI — gắn AIArchetypeDef: "AggressiveNaval")
# Facilities (`StageFacilityDef` có HP quân sự — [v4.0]):
# - "signal_dock": facility_type = "Dock" (max_hp = 160), owner = 1, hex = (2, 8)
# - "camp_van_kiep": facility_type = "Camp" (max_hp = 150), owner = 1, hex ven bờ Đại Việt
# NamedAreas: "signal_dock" [(2, 8)], "area_bai_coc" [(5, 4), (6, 4), (6, 5), (7, 5)]
# Victory: (1) Hạ Ô Mã Nhi (9001) khi giữ "signal_dock" (thắng tức thì);
#          (2) Giữ "signal_dock" hết Vòng 10 & diệt >= 75% quân địch.
# Defeat: Mất "signal_dock", hạ Trần Quốc Tuấn (1001), sạch quân ta, hoặc quá 10 vòng.
# Stars: 1★ Thắng | 2★ <= 8 lượt | 3★ Tổn thất HP <= 20%
```

### Nhịp 3 Hồi & Hệ thống Sự kiện (`ScenarioEventManager`)
* **Hồi 1 (Vòng 1–3):** Hạm đội Đại Nguyên tiến quân qua màn sương mù sông Bạch Đằng; thủy đội nhẹ Đại Việt vừa mở `FogDisk` vừa cản mũi, nhử Ô Mã Nhi tiến vào `area_bai_coc` (lúc này vẫn là `DEEP_WATER`).
* **Hồi 2 — Đầu Vòng 4 (`evt_10101_tide_fall` — `MapPhase_TideFall`):**
  1. `CameraFocus((6, 5), 1.0s)` + `PlayDialogue("talk_trieu_rut")`.
  2. `AlterTerrain("area_bai_coc", "StakedWater")`.
  3. `ApplyAreaEffect("area_bai_coc", faction=2, hp_loss_max_ratio=0.35, march_disabled_turns=2, chaos_turns=1)`.
  4. `SpawnReinforcements(policy="find_nearest_free_hex", unit_id=105, troop=40502, hex=(8, 3))` (phục binh Đại Việt dùng thuật toán BFS vòng lục giác tìm ô trống kề cận an toàn, không đè quân).
* **Hồi 3 (Vòng 5–10):** Tổng phản công kẹp gọng kìm (`Flank` / `TrappedLevel 2`), đánh sập thế đội hình địch để kết liễu Ô Mã Nhi.

> Hệ thống `ScenarioEventManager` hỗ trợ điều kiện tổ hợp **`AND` / `OR`** và lưu danh sách `triggered_event_ids` vào file Save để chống kích hoạt lặp sau Save/Resume.

---

## 8.4. Tường thuật & Codex

* **Briefing trước trận:** Ngắn gọn, hiển thị rõ thế trận, quy tắc đặc thù (`enable_fog`, triều rút Vòng 4, vai trò Trại Vạn Kiếp & Bến Hiệu Lệnh) và điều kiện 3 sao.
* **Lời thoại trong trận:** Tối đa 2–3 câu tại thời khắc khai trận, chạm trán tướng và `MapPhase_TideFall`, không làm gián đoạn nhịp chiến thuật.
* **Codex lịch sử:** Tổng hợp mục từ (`bach_dang_938`, `bach_dang_981`, `bach_dang_1288`, `van_don_1288`, `ham_tu_chuong_duong_1285`...), tách bạch `historical_claim` và `abstraction` kèm trích dẫn `[S6]`, `[S7]`, `[S12]–[S16]`.
