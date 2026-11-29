# Trạng Thái Dự Án Hiện Tại (`STATE.md`)

- **Dự án:** Đại Việt Chiến Kỳ (`VietNamHistoryStrategy`) — Godot 4.7.2, Thuần GDScript 2.0 (`gl_compatibility`), Gitflow 6 Pha.
- **Tài liệu chuẩn:** **GDD v4.0** ([docs/gdd/00_index.md](docs/gdd/00_index.md)), quy chuẩn [AGENTS.md](AGENTS.md), kỹ năng `.agents/skills/project-architecture/SKILL.md`. *(Bản GDD v3.5 cũ lưu tại `docs/archive/gdd_v3.5/`)*.
- **Trạng thái hiện tại:** **KHỞI TẠO LẠI TỪ ĐẦU (Clean Slate — `DEC-030`)**: Đã xóa sạch toàn bộ mã nguồn/scene/data/test v3.5 cũ trên nhánh `main`; giữ lại GDD v4.0, cấu hình dự án và `assets_clean/`.
- **Bước kế tiếp ngay lập tức:**
  1. Kiểm tra `git status` và commit trạng thái sạch hiện tại lên `main` (gắn tag `v0.0.0-gdd-v4`).
  2. Tạo nhánh `develop` từ `main`.
  3. Tách nhánh `feature/p0-bootstrap-tests` từ `develop` để thực hiện **`P0-T1`** và sau đó **`P0-T2`** (chuyển đổi tạm asset GC Rome sang `.tres` chuẩn Godot trong `res://assets_placeholder/gc_rome/`).
- **Tiến độ Lộ trình Gitflow 6 Pha (`P0–P6`):** `0 / 15` task chính (Pha 0: `0/2`, Pha 1: `0/2`, Pha 2: `0/2`, Pha 3: `0/2`, Pha 4: `0/3`, Pha 5: `0/2`, Pha 6: `0/2`).

---

## Tóm tắt Quyết định Nền tảng Hiện hành
- **`DEC-021..DEC-027`:** Vertical Slice `10101` trước; 4 tầng (`<= 400 dòng/script`); Custom `Resource` `.tres` + `@tool` Map `.tscn`; bỏ `CombatPreviewBox`/`AimingTarget` (`UnitInspector` + đánh ngay 1 chạm); thang kiểm thử 3 bậc.
- **`DEC-028` & `DEC-029`:** GDD v4.0 khung phẳng chuẩn ngành (`00`–`14` + `appendices/`) đồng bộ cấu trúc cơ chế *GC Rome* với bộ hằng số `Fixture` tự đặt riêng (`[min_attack, max_attack]`, Rụng cờ + `StrengthTable`, giáp bão hòa, `MoraleTable`, phản kích không giới hạn lần/vòng `75%`, EXP/6 cấp, công trình `FacilityDef` có HP, sương mù `FogDisk`, bỏ chặn LOS vật lý, `AIArchetypeDef`).
- **`DEC-030` (Clean Rebuild + Godot-Native First + Placeholder GC Rome):** Dựng lại từ đầu qua Gitflow 6 Pha; tận dụng tối đa tính năng gốc Godot 4.7 (`TileMapLayer` + `TileSet` Custom Data Layers, `AStar2D`, `SpriteFrames`/`AnimationLibrary`, `StyleBoxTexture`, `InputMap`, `AudioStreamPolyphonic`/`Randomizer`/`Interactive`); chuyển đổi offline tạm asset GC Rome thành `.tres` trong `res://assets_placeholder/gc_rome/` cho Pha 0–4 và thay sạch bằng `res://assets_clean/daiviet/` Mẫu B (🛑 hỏi người dùng `DEC-022`) ở Pha 5–6.

---

## Cổng Dừng & Giới hạn Hiện tại
1. **🛑 Cổng Dừng Bắt Buộc ở Pha 5 (`P5-T1` — `DEC-022`):** Dừng hỏi người dùng chọn phương án & công cụ trước khi tạo bất kỳ asset Đại Việt mới nào (`res://assets_clean/daiviet/`).
2. **Release IP Gate ở Pha 6 (`P6-T2`):** `AssetIpAuditor --strict-release` bắt buộc `0%` file còn trỏ vào `res://assets_placeholder/`.
3. **Export Binary cục bộ:** Máy Windows chưa cài Godot 4.7.2 Export Templates và `ANDROID_HOME`; kiểm tra hoàn thiện khi tới `P6-T2`.
