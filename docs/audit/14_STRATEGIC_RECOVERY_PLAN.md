# 14 — KẾ HOẠCH PHỤC HỒI CHIẾN LƯỢC (STRATEGIC RECOVERY PLAN)

---

## 1. Ba phương án độc lập

### Option A — Incremental Stabilization (Ổn định hóa gia tăng)
- **Cách làm:** Giữ nguyên hoàn toàn kiến trúc hiện tại (bao gồm `registry.tres` nội tuyến, `BattleInputRules` ở `game/`, `BattleEconomy.DISTRICTS` hardcode path, `MapGroundPainter` shader nặng). Chỉ sửa các lỗi nghiêm trọng (`SEC-01`, `GPL-01`, `GPL-02`, `ARC-02`, `ARC-03`, `UIX-01`, `UIX-02`, `UIX-03`), cập nhật `export_presets.cfg`, viết `AssetIpAuditor`, đồng bộ tài liệu và tiến thẳng sang vẽ asset Pha 5.

### Option B — Targeted Refactoring (Tái cấu trúc có chọn lọc — **ĐỀ XUẤT**)
- **Cách làm:** **Bảo toàn toàn bộ những phần tốt** (lõi 21 script `sim/`, bộ 15 file test, Command Pattern, `SeededRng`, `UnitView` per-instance shader, `ModalFrame`, `BattleAudioManager` bus layout). Tiến hành tái cấu trúc đúng các khớp nối bị gãy trước khi bước vào Pha 5:
  1. **Dọn rủi ro IP & Pipeline:** Gỡ `assets_placeholder/` khỏi Git index (hoặc chuyển repo Private + đẩy thay thế sang `assets_clean/daiviet/`), cài `AssetIpAuditor`, khóa `export_presets.cfg`, dọn `assets_clean/hexcrown/` & orphan.
  2. **Chuẩn hóa ranh giới Data/Sim/Presentation:** Đưa `registry.tres` về `ExtResource` (`ARC-01`), tách path texture khỏi `sim/economy/battle_economy.gd` (`ARC-04`), gộp nguồn chân lý combat/path/range (`ARC-05`, `GPL-03`), đồng bộ `BattleSaveManager` (`ARC-06`), sửa vòng đời `UnitView` chết (`ARC-02`) & khóa input modal (`ARC-03`).
  3. **Vá lỗi Gameplay & UX cốt lõi:** Sửa `GPL-01`, `GPL-02`, `GPL-04`, `GPL-05`, thêm điều khiển cảm ứng (`UIX-01`), hoàn thiện `UnitInspector` + tiếng Việt hóa `ResultModal` (`UIX-02`), tinh gọn scope kinh tế cho Vertical Slice (`GDS-01`), và tối ưu texture/shader/AI cơ bản (`PRF-01`, `PRF-02`).

### Option C — Core Rebuild (Xây dựng lại lõi)
- **Cách làm:** Viết lại toàn bộ `sim/`, `game/` và kiến trúc bản đồ (ví dụ dựng lại map bằng `TileMapLayer` thuần, bỏ `MapGroundPainter`/`BattleEconomy` hiện tại, viết lại toàn bộ hệ thống test). Chỉ giữ lại asset sạch `tran_thai_tong.png`, `le_phu_tran.png`, `vietnam_master_map.res` và tài liệu GDD.

---

## 2. So sánh 3 phương án theo 8 tiêu chí

| Tiêu chí | Option A — Incremental Stabilization | Option B — Targeted Refactoring *(Đề xuất)* | Option C — Core Rebuild |
|---|---|---|---|
| **1. Chi phí (Thời gian / Công sức)** | **Thấp** (~1–1.5 tuần vá lỗi + P5 asset) | **Trung bình** (~2–3 tuần ổn định & tái cấu trúc khớp nối + P5 asset) | **Rất cao** (~6–10 tuần + toàn bộ P5 asset; đây sẽ là lần rebuild thứ 3 của dự án) |
| **2. Rủi ro kỹ thuật** | **Cao về trung hạn:** Giữ `registry.tres` nội tuyến và `sim/` dính path UI sẽ nổ lỗi khi thêm màn/asset Pha 5–6. | **Thấp – Trung bình:** Sửa có định hướng trên nền `46/46` test sẵn có; kiểm soát được regression. | **Rất cao:** Rủi ro bỏ dở giữa chừng, tái sinh lỗi cũ ở hệ thống đã ổn định (`HexMath`, `CombatResolver`, `MoraleEngine`, `SaveManager`). |
| **3. Khối lượng công việc** | Nhỏ ở code, nhưng phát sinh vá tay liên tục khi làm nội dung mới. | Vừa phải, tập trung đúng điểm nghẽn (`ARC-01..06`, `GPL-01..05`, `AST-01..05`). | Rất lớn, lãng phí phần `sim/` đã chạy ổn định. |
| **4. Khả năng tái sử dụng** | Tái sử dụng 100% nhưng giữ cả nợ kiến trúc. | **Tối ưu:** Bảo toàn ~85–90% lõi `sim/` và test hiện hữu, làm sạch đường dẫn asset cho Pha 5. | Thấp (~20–30%, bỏ phí hàng nghìn dòng `sim/` chất lượng). |
| **5. Khả năng kiểm thử** | Chậm cải thiện (vẫn thiếu test Presentation/Edge-case). | **Cao:** Mở rộng trực tiếp bộ `tests/run_tests.gd` sẵn có để khóa mọi bug P0/P1. | Phải viết lại toàn bộ test suite từ đầu. |
| **6. Khả năng mở rộng (Pha 5–6)** | **Kém:** Thêm 10 tướng/20 lính vào `registry.tres` nội tuyến và `battle_economy` hardcode rất dễ vỡ. | **Tốt:** `ExtResource` + `AssetIpAuditor` + pipeline Mẫu B sạch cho phép thêm màn và binh chủng an toàn. | Tốt trên lý thuyết, nhưng đội ngũ có thể kiệt sức trước khi tới giai đoạn mở rộng. |
| **7. Mức độ phù hợp với đội ngũ nhỏ** | Phù hợp ngắn hạn nếu chỉ làm 1 demo vứt đi. | **Phù hợp nhất:** Cân bằng giữa bảo toàn công sức đã làm và dọn sạch chướng ngại trước khi sản xuất art. | **Không phù hợp:** Đội ngũ tinh gọn đã trải qua 2 lần đại tu (`v3.5 → P0–P6`), thêm 1 lần rebuild sẽ phá vỡ động lực & tiến độ. |
| **8. Ảnh hưởng đến thời gian hoàn thiện game** | Nhanh ra bản vá nhưng chậm/tắc nghẽn ở Pha 5–6. | **Nhanh nhất để đạt sản phẩm hoàn chỉnh thật sự**, tránh nợ chồng nợ ở Pha 5. | Kéo lùi tiến độ hoàn thành game thêm hàng tháng. |

---

## 3. Đề xuất Phương án Tối ưu

**Khuyến nghị chính thức: Chọn Option B — Targeted Refactoring (`STABILIZE` trước khi mở Pha 5).**

**Lập luận dựa trên bằng chứng:**
1. Lõi `sim/` (`21` file, không phụ thuộc Node, pass `46/46` unit/behavioral test + `55/55` stress/asset, `293/293` resource không lỗi) là nền tảng **quá tốt để vứt bỏ (Option C)**.
2. Ngược lại, **Option A không đủ** vì `ARC-01` (`registry.tres` nội tuyến), `ARC-04` (`sim/economy` hardcode `assets_placeholder`), `AST-01` (thiếu `AssetIpAuditor`) và `AST-04` (chưa có pipeline Mẫu B) nằm ngay trên đường dẫn quan trọng của Pha 5 (thay toàn bộ asset Đại Việt). Nếu không tái cấu trúc nhẹ đúng 4 khớp nối này trước khi vẽ/nhập hàng loạt asset Đại Việt, đội ngũ sẽ phải sửa tay từng `.tres` và code liên tục.
3. Sau khi hoàn tất P0 + P1 của Option B (ước lượng 2–3 tuần kỹ thuật trước khi vẽ đại trà), toàn bộ phần cốt lõi sẽ đủ sạch để bước vào sản xuất mỹ thuật Đại Việt cho Vertical Slice chuẩn.
