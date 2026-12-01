# Trạng Thái Dự Án Hiện Tại (`STATE.md`)

- **Dự án:** Đại Việt Chiến Kỳ (`VietNamHistoryStrategy`) — Godot 4.7.2, Thuần GDScript 2.0 (`gl_compatibility`), Gitflow 6 Pha.
- **Tài liệu chuẩn:** **GDD v4.0** ([docs/gdd/00_index.md](docs/gdd/00_index.md)), quy chuẩn [AGENTS.md](AGENTS.md), kỹ năng `.agents/skills/project-architecture/SKILL.md`. *(Bản GDD v3.5 cũ lưu tại `docs/archive/gdd_v3.5/`)*.
- **Trạng thái hiện tại:** **Hoàn thành Pha 0–4 (`v0.2.0-slice01`) & đợt ổn định kỹ thuật sau kiểm toán (`feature/p4-audit-stabilize`)** — đồng bộ `data/registry.tres` pure `ExtResource`, tách asset ref khỏi `sim/`, sửa công thức giáp âm/tiếp viện/phản kích AI/xung đột CoC-ambush/tồn tại Save & Touch/HUD/Shader/AI perf; toàn bộ asset đồ họa/âm thanh hiện dùng (`assets_placeholder/gc_rome/` và `assets_clean/`) được giữ nguyên để thay thế dần ở Pha 5–6.
- **Bước kế tiếp ngay lập tức:** **🛑 Cổng Dừng Pha 5 (`P5-T1` `feature/p5-art-mau-b` — `DEC-022`)** — dừng hỏi người dùng chọn phương án & công cụ trước khi thay dần asset Đại Việt Mẫu B (`res://assets_clean/daiviet/`), sau đó hoàn thiện phần mở rộng `P5-T2` (`RobAreaIncome`, `TradeCommand`, `ApplyTactic`, `UnlockBattleTech`, `Veteran Corps`).
- **Tiến độ Lộ trình Gitflow 6 Pha (`P0–P6`):** `11 / 15` task chính (Pha 0: **`2/2`**, Pha 1: **`2/2`**, Pha 2: **`2/2`**, Pha 3: **`2/2`**, Pha 4: **`3/3`** + `v0.2.0-slice01`, Pha 5: `0/2` *(lõi kinh tế & xây thành đã hoàn thành sớm ở P4)*, Pha 6: `0/2`).

---

## Tóm tắt Quyết định Nền tảng Hiện hành
- **`DEC-021..DEC-027`:** Vertical Slice `10101` trước; 4 tầng (`<= 400 dòng/script`); Custom `Resource` `.tres` + `@tool` Map `.tscn`; bỏ `CombatPreviewBox`/`AimingTarget` (`UnitInspector` + đánh ngay 1 chạm); thang kiểm thử 3 bậc (`< 2s` fast suite).
- **`DEC-028` & `DEC-029`:** GDD v4.0 khung phẳng chuẩn ngành (`00`–`14` + `appendices/`) đồng bộ cấu trúc cơ chế *GC Rome* với bộ hằng số `Fixture` tự đặt riêng (`[min_attack, max_attack]`, Rụng cờ + `StrengthTable`, giáp bão hòa, `MoraleTable`, phản kích không giới hạn lần/vòng `75%`, EXP/6 cấp, công trình `FacilityDef` có HP, sương mù `FogDisk`, bỏ chặn LOS vật lý, `AIArchetypeDef`).
- **`DEC-030` (Clean Rebuild + Godot-Native First + Placeholder GC Rome):** Dựng lại từ đầu qua Gitflow 6 Pha; tận dụng tối đa tính năng gốc Godot 4.7; dùng tạm asset GC Rome chuẩn hóa trong `res://assets_placeholder/gc_rome/` cho Pha 0–4 và thay sạch bằng `res://assets_clean/daiviet/` Mẫu B (🛑 hỏi người dùng `DEC-022`) ở Pha 5–6.
- **`DEC-031` (Land-First & Mini-Campaigns):** Chia Chiến dịch Thời Trần thành 3 Chương nhỏ kiểu EasyTech (`tran_1258`, `tran_1285`, `tran_1288`); triển khai `Slice-01` bằng màn lục chiến `10101` Bình Lệ Nguyên trước, mở khóa thủy chiến & Bạch Đằng `10303` ở Chương 3.

---

## Cổng Dừng & Giới hạn Hiện tại
1. **🛑 Cổng Dừng Bắt Buộc ở Pha 5 (`P5-T1` — `DEC-022`):** Dừng hỏi người dùng chọn phương án & công cụ trước khi tạo bất kỳ asset Đại Việt mới nào (`res://assets_clean/daiviet/`).
2. **Release IP Gate ở Pha 6 (`P6-T2`):** `AssetIpAuditor --strict-release` bắt buộc `0%` file còn trỏ vào `res://assets_placeholder/`.
3. **Kiểm định Export Web/Android (`P6-T2`):** Hoàn tất kiểm tra `AssetIpAuditor --strict-release` và cấu hình export nhị phân Web/Android khi thay sạch placeholder sang Pha 6.
