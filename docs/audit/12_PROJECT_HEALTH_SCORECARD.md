# 12 — BẢNG CHẤM ĐIỂM SỨC KHỎE DỰ ÁN (PROJECT HEALTH SCORECARD)

---

## 1. Cảnh báo Release-Blocking Gate (Độc lập với điểm tổng hợp)

> [!CAUTION]
> **BLOKER PHÁT HÀNH (`SEC-01` — Critical):** Bất kể điểm kỹ thuật của lõi `sim/` là bao nhiêu, dự án **KHÔNG ĐƯỢC PHÉP phân phối công khai hoặc xuất bản dưới giấy phép GPL-3.0 hiện hành** chừng nào `253` tệp tài nguyên thương mại tách từ *Great Conqueror: Rome* còn được theo dõi trong Git (`assets_placeholder/gc_rome/`), được tham chiếu bởi `100%` màn chơi hiện tại, và chưa có cổng kiểm định tự động `AssetIpAuditor` (`AST-01`) + bộ lọc export sạch (`AST-02`).

---

## 2. Rubric Chấm Điểm & Bảng Điểm Tổng Hợp

**Thang Rubric chuẩn cho từng hạng mục:**
- **90–100%:** Chuẩn sản xuất, không lỗi nghiêm trọng, quy trình & kiểm thử khép kín.
- **75–89%:** Vững chắc, chỉ còn lỗi nhỏ hoặc tối ưu nhẹ.
- **50–74%:** Nền tảng dùng được nhưng có lỗi logic/kiến trúc hoặc nợ kỹ thuật đáng kể cần ổn định hóa.
- **25–49%:** Bất ổn hoặc dang dở nhiều phần quan trọng, rủi ro cao khi mở rộng.
- **0–24%:** Hỏng căn bản hoặc chưa thành hình.

| Hạng mục | Trọng số | Mức đạt (%) | Điểm | Độ tin cậy | Bằng chứng & Giải thích |
|---|---:|---:|---:|---|---|
| **Architecture** | 20 | 65% | **13.00** | High | **Tốt:** `sim/` sạch 100% (`RefCounted`, `SeededRng` tách VFX, Command Pattern), `293/293` resource load sạch, chỉ 2 Autoload gọn. **Trừ:** `registry.tres` Dual Source of Truth (`ARC-01`), `BattleFxBridge` xóa `UnitView` trước FX (`ARC-02`), modal không khóa phím/camera (`ARC-03`), `sim/economy` hardcode path placeholder (`ARC-04`), 5 file sát trần 400 dòng. |
| **Core Gameplay Correctness** | 20 | 65% | **13.00** | High | **Tốt:** `46/46` fast suite + `55/55` stress suite pass; toán hex, ZoC, FogDisk, Morale, 1-Step Undo, Save/Load giữa trận chặt. **Trừ:** 2 bug High đã tái hiện (`GPL-01` nuốt phạt địa hình âm, `GPL-02` quân tiếp viện `TurnStart` có `current_mp=0`), AI sai ước lượng `move_attack` (`GPL-03`), rò rỉ Fog công trình/CoC (`GPL-05`), `CastSkillCommand` stub (`GPL-07`), mất sông vector (`GPL-04`). |
| **Game Design** | 15 | 45% | **6.75** | High | **Tốt:** Cơ chế chiến thuật lõi đầm (Stack Shrink, Flank, vượt sông, phục binh Vòng 4). **Trừ:** Over-scope (`5` phân khu xây thành trong trận 10 vòng, `Mana`/`Tech` chưa có đầu ra), thiếu cơ chế bản sắc Bạch Đằng trong build hiện tại, và thất bại ở UX tự học luật khi bỏ `CombatPreviewBox` (`DEC-026`, `UIX-02`). |
| **Code Quality** | 10 | 65% | **6.50** | High | **Tốt:** Typed GDScript 2.0 sạch, `0` `.gd` mồ côi trong runtime. **Trừ:** Trùng lặp logic đường đi/combat/bảng kề 3 nơi, hardcode ID/path, lambda ẩn danh nhiều, nuốt lỗi không log, sát trần 400 dòng. |
| **Art Direction** | 10 | 35% | **3.50** | High | **Tốt:** `art_style_guide.md` phân tách mức độ sử liệu nghiêm túc; có 2 chân dung & bản đồ chiến dịch bước đầu. **Trừ:** Bản chơi hiện tại 100% quân/thuyền/thành/UI là *GC Rome* ghép cùng 4 phong cách khác nhau (`ART-01`), lỗi z-index & anim chết/dim/flip (`UIX-05`), nét sông/shader (`ART-02`). |
| **Asset Pipeline** | 5 | 40% | **2.00** | High | **Tốt:** Cô lập `Assets/` bằng `.gdignore`, bộ sinh map `vnciv` hoạt động. **Trừ:** `AssetIpAuditor` chưa tồn tại (`AST-01`), `export_presets.cfg` lọt `tools/` & `source_ai/` (`AST-02`), `178/280` asset không dùng (`AST-03`), `build_seed_data_tres.gd` lệch `.tres` và pipeline Mẫu B chưa tự động hóa (`AST-04`), không nén VRAM (`AST-05`). |
| **Testing & Reliability** | 10 | 60% | **6.00** | High | **Tốt:** Bộ test `sim/` sâu và có kiểm tra determinism replay + E2E click thật. **Trừ:** `10/23` `--suite=` hỏng (`TST-01`), fast suite `16–22s` (không đạt `< 2s`), `--stress` `6.2 phút`, thiếu test toàn bộ lớp Presentation/FX/Input/Save buff/AI Fog/`terrain_red < 0`. |
| **Performance** | 5 | 40% | **2.00** | **Low** *(Desktop only; Web/Android UNVERIFIED)* | **Đo được trên Desktop (RTX 2050):** `82.78 FPS`, `131` draw calls, `925` nodes. **Trừ:** **`350.49 MB` Texture Memory** cho riêng màn `16×12` (`PRF-01`), AI đồng bộ hitch `90–276 ms` (`PRF-02`), shader FBM nặng & `_process()` poll. **WebGL2 và Android chưa đo (`UNVERIFIED`).** |
| **Project Governance** | 5 | 45% | **2.25** | High | **Tốt:** Có `DECISIONS.md`, Gitflow tag rõ. **Trừ:** Mất đồng bộ nặng giữa `README`/`GDD`/`STATE`/`AGENTS` với code (`DOC-01`), 12 nhánh cũ + worktree tồn đọng, và rủi ro pháp lý `LICENSE` GPL-3.0 vs *GC Rome* (`SEC-01`). |
| **TỔNG ĐIỂM** | **100** | — | **55.00 / 100** | **Trung bình – Cao** | **Xếp loại: Unstable (40–59)** *(cộng với Release Blocker `SEC-01`)* |

---

## 3. Độ tin cậy & Phạm vi chưa xác minh của Điểm số

- **Độ tin cậy cao (75/100 trọng số thuộc kiến trúc, gameplay logic, design, code, testing, art/asset, governance):** Đã kiểm chứng trực tiếp bằng đọc mã nguồn, chạy test headless, chạy script tái hiện bug, quét tham chiếu và chạy game có cửa sổ chụp screenshot.
- **Mức tin cậy thấp / `UNVERIFIED`:**
  - Hiệu năng và tương thích thực tế trên **Web (WebGL2/Wasm)** và **Android** (`5/100` trọng số Performance — phần desktop đã đo, phần target device chưa kiểm chứng).
  - Trạng thái công khai hay riêng tư của remote `github.com/Bachchuy/DaiVietchienky.git`.
  - Thời gian hoàn thành thực tế của các bài kiểm thử người chơi thật (Playtest `>= 4/5` hiểu luật).
