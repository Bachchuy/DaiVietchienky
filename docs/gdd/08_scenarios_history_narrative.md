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

## 8.3. Cấu trúc Chiến dịch Nhỏ (3 Chương × 4–5 Trận) & Đặc tả Chuẩn Slice-01: Trận Bình Lệ Nguyên 1258 (`stage_id: 10101`)

### Phân Chương Chiến dịch Thời Trần Kiểu EasyTech (`DEC-031`)
| Chương (`campaign_id`) | Tên Chương & Chiến trường (`theater`) | Danh sách Trận đánh ngắn (`8–12` vòng/trận) |
|---|---|---|
| `tran_1258` | **Chương 1 — Kháng Nguyên Lần I (1258)** (`land`) | `10101` **Bình Lệ Nguyên (`Slice-01`)** · `10102` Phòng Tuyến Phù Lỗ · `10103` Phản Kích Đông Bộ Đầu · `10104` Truy Kích Quy Hóa |
| `tran_1285` | **Chương 2 — Kháng Nguyên Lần II (1285)** (`land`) | `10201` Ải Nội Bàng · `10202` Phòng Tuyến Vạn Kiếp · `10203` Tây Kết – Hàm Tử · `10204` Chương Dương Độ · `10205` Giải Phóng Thăng Long |
| `tran_1288` | **Chương 3 — Kháng Nguyên Lần III (1288)** (`land` / `hybrid` / `naval`) | `10301` Ải Khả Ly · `10302` Trận Vân Đồn · `10303` **Đại Chiến Bạch Đằng 1288** · `10304` Truy Kích Nội Bàng |

### Thẩm định Sử học Slice-01 (`10101` Bình Lệ Nguyên 1258 — `[S12]`)
* **Bối cảnh (`historical_claim` — Grade A):** Ngày 17/1/1258, Vua **Trần Thái Tông (`1008`)** cùng tướng quân **Lê Phụ Trần (`1009`)** trực tiếp chỉ huy quân Đại Việt (gồm cả Tượng binh) chặn bước tiến thiết kỵ Mông Cổ do **Ngột Lương Hợp Thai (`9004`)** và **A Truật (`9005`)** dẫn đầu tại Bình Lệ Nguyên trước khi rút lui chiến lược bảo toàn lực lượng về Phù Lỗ / Bạch Hạc.
* **Môi trường Thủy–Bộ Sông Cà Lồ (`theater = "hybrid"`):** Sa bàn **`16×12` hex** theo trục **Bắc → Nam** (Hướng từ Bạch Hạc xuống qua Sông Cà Lồ về Thăng Long): giữa bản đồ là Sông Cà Lồ (`SHALLOW_RIVER`, không có cầu — quân vượt sông phải lội xuống nước hóa thuyền thường rồi lượt sau mới lên bờ) và **Bến Sông Cà Lồ (`Dock`)** ở `(14,5)` gắn sát mép bờ Nam.

### Cấu hình Biên tập (`stage_10101.tres`)
```gdscript
stage_id = 10101
campaign_id = &"tran_1258"
campaign_name = "Kháng Nguyên Lần I (1258)"
stage_order = 1
theater = "hybrid"
code = "binh_le_nguyen_1258"
stage_name = "Trận Bình Lệ Nguyên 1258"
historical_era = "Tran_Nguyen"
modeling_type = "fixture"
coordinate_space = "odd_r"
map_width = 16
map_height = 12
max_rounds = 10
enable_economy = true
enable_fog = true           # Bật sương mù chiến tranh (FogDisk)
player_faction_id = 1
ai_difficulty = "normal"

# Factions:
# - 1: Đại Việt (Player)
# - 2: Quân Mông Cổ (AI — gắn AIArchetypeDef: "AggressiveCavalry")
# Facilities (`StageFacilityDef` có HP quân sự):
# - "fort_binh_le": facility_type = "Fort" (max_hp = 220), owner = 1, hex = (7, 10) [Mục tiêu — Trần Thái Tông 1008 giữ thành]
# - "camp_bach_hac": facility_type = "Camp" (max_hp = 150), owner = 1, hex = (3, 10) [Trại Phù Lỗ]
# - "dock_ca_lo": facility_type = "Dock" (max_hp = 160), owner = 1, hex = (14, 5) [Bến Sông Cà Lồ sát bờ Nam]
# - "camp_mong_co": facility_type = "Camp" (max_hp = 150), owner = 2, hex = (7, 0) [Tiền Đồn Mông Cổ]
# NamedAreas: "fort_binh_le" [(7, 10)], "area_rung_binh_le" [(12, 7)..(13, 8)]
# Victory: (1) Hạ Ngột Lương Hợp Thai (9004) khi giữ "fort_binh_le";
#          (2) Giữ "fort_binh_le" hết Vòng 10 & diệt >= 75% quân địch.
# Defeat: Mất "fort_binh_le", hạ Trần Thái Tông (1008), sạch quân ta, hoặc quá 10 vòng.
# Stars: 1★ Thắng | 2★ <= 8 lượt | 3★ Tổn thất HP <= 20%
```

### Nhịp 3 Hồi & Hệ thống Sự kiện (`ScenarioEventManager`)
* **Hồi 1 (Vòng 1–3):** Tiên phong thiết kỵ & cung kỵ Mông Cổ (Ngột Lương Hợp Thai, A Truật) tràn từ Bạch Hạc xuống bờ Bắc Sông Cà Lồ; phòng tuyến Đại Việt (bộ/nỏ + 3 Tượng binh + Mông Đồng Khinh Chu) giữ bờ Nam chặn địch vượt sông. *(Lê Phụ Trần `1009` chưa xuất hiện ở đầu trận.)*
* **Hồi 2 — Đầu Vòng 4 (`evt_10101_forest_ambush` — `RoundStart`):**
  1. `CameraFocus((13, 7), 1.0s)` + `ApplyAreaEffect("area_rung_binh_le", faction=2, morale_delta=-1)`.
  2. `SpawnReinforcements(unit_id=106, troop_id=40502, general_id=1009, initial_morale=3, num_stacks=4, hex=(13, 7))` (**Lê Phụ Trần** xuất kích từ Rừng Đông với sĩ khí `HIGH` + nâng sĩ khí cánh Đông Đại Việt lên `HIGH`).
  3. `PlayDialogue("talk_phuc_binh")` nối tiếp `PlayDialogue("talk_dich_hoang")` (xếp hàng đợi kèm chân dung tướng).
* **Hồi 3 (Vòng 5–10):** Phản kích kẹp gọng kìm (`Flank` / `Trapped`), giữ vững Đồn Bình Lệ và đánh bại đạo quân chủ lực của Ngột Lương Hợp Thai.

> Hệ thống `ScenarioEventManager` hỗ trợ điều kiện tổ hợp **`AND` / `OR`** và lưu danh sách `triggered_event_ids` vào file Save để chống kích hoạt lặp sau Save/Resume. Ở Chương 3 (`10303` Đại Chiến Bạch Đằng 1288), cùng cơ chế sự kiện này sẽ điều khiển `MapPhase_TideFall` (`AlterTerrain` sang `StakedWater`).

---

## 8.4. Tường thuật & Codex

* **Briefing trước trận:** Ngắn gọn, hiển thị rõ thế trận lục chiến `10101` Bình Lệ Nguyên, quy tắc đặc thù (`enable_fog`, phục kích sườn rừng Vòng 4, vai trò Đồn Bình Lệ & Trại Bạch Hạc) và điều kiện 3 sao.
* **Lời thoại trong trận:** Tối đa 2–3 câu tại thời khắc khai trận, chạm trán tướng và sự kiện Vòng 4 (`evt_10101_forest_ambush`), không làm gián đoạn nhịp chiến thuật.
* **Codex lịch sử:** Tổng hợp mục từ (`binh_le_nguyen_1258`, `bach_dang_938`, `bach_dang_981`, `bach_dang_1288`, `van_don_1288`, `ham_tu_chuong_duong_1285`...), tách bạch `historical_claim` và `abstraction` kèm trích dẫn `[S6]`, `[S7]`, `[S12]–[S16]`.
