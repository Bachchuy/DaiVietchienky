# 11 — KIỂM TOÁN BẢO MẬT, BẢN QUYỀN & QUẢN TRỊ DỰ ÁN (SECURITY, LICENSING & GOVERNANCE)

---

## 1. Bảo mật & Secrets (`09_secrets_scan.txt`)

- Quét toàn bộ `789` file Git-tracked theo phần mở rộng nhạy cảm (`.env`, `.key`, `.keystore`, `.jks`, `.pem`, `.p12`, `.pfx`) và biểu thức chính quy (`api_key`, `secret_key`, `private_key`, `password`, `BEGIN PRIVATE KEY`, `AKIA*`, `ghp_*`):
  - **Sensitive files:** `0`.
  - **Regex hits:** `0`.
- **Kết luận:** Không phát hiện rò rỉ secret, token hay khóa ký số trong mã nguồn được Git theo dõi.

---

## 2. Bản quyền Tài sản & Rủi ro IP (`SEC-01` — Critical, Confirmed)

### 2.1. Xung đột `LICENSE` GNU GPL-3.0 vs Tài nguyên thương mại *GC Rome*
- Thư mục gốc chứa `LICENSE` là **GNU General Public License v3.0**, và repository có remote `origin https://github.com/Bachchuy/DaiVietchienky.git` *(trạng thái public hay private của remote GitHub không thể xác minh từ môi trường offline cục bộ)*.
- Đồng thời, Git đang trực tiếp theo dõi (**git-tracked**) **`253` tệp (`19.21 MB`)** trong `assets_placeholder/gc_rome/` được trích xuất từ trò chơi thương mại *Great Conqueror: Rome* (EasyTech) thông qua `tools/import_rome_placeholders.py`.
- **Rủi ro pháp lý:**
  - Giấy phép GPL-3.0 không cho phép phân phối hoặc gộp tài sản đồ họa/âm thanh có bản quyền độc quyền của bên thứ ba khi chưa được cấp phép.
  - *Phân tầng rủi ro thực tế:* Nếu remote GitHub hiện ở chế độ **Private** và chưa xuất bản build ra ngoài, rủi ro tức thời ở mức tiềm ẩn nội bộ; tuy nhiên đây vẫn là **Blocker cứng** chặn mọi hành động chuyển repo sang **Public** hoặc phát hành/chia sẻ bất kỳ gói build nào trước khi gỡ và thay sạch 100% tài sản thương mại — bất kể tài liệu nội bộ gọi là `DEV_PLACEHOLDER`.
  - Ngoài ra, `export_presets.cfg` hiện tại cũng không loại trừ `assets_placeholder/*`, `assets_clean/hexcrown/*`, `tools/*` hay `assets_clean/gpt_bach_dang/source_ai/*` (`AST-02`).

### 2.2. Nguồn gốc các thành phần khác
- `data/maps/vietnam_master_map.res`: Sinh từ dữ liệu nguồn mở `sycu8/vnciv` (ghi nhận giấy phép MIT trong `ASSETS.md` & `tools/`).
- `assets_clean/hexcrown/` (`111` file git-tracked): Nguồn chuyển từ `D:\code\HexCrown` (`ASSETS.md:119`), không còn được sử dụng lúc runtime.
- `assets_clean/daiviet/portraits/`: Ảnh AI-generated (`tran_thai_tong.png`, `le_phu_tran.png`) — chưa ghi nhận hồ sơ kiểm định/giấy phép sử dụng thương mại hay kê khai trong `ASSETS.md` (`AST-03`).

---

## 3. Tuân thủ Clean-Room Design (`DEC-028`, `DEC-030`)

| Hạng mục kiểm tra | Trạng thái | Bằng chứng & Nhận xét |
|---|---|---|
| **Runtime code & công thức `sim/`** | **Đạt về mặt thuật toán** | Không có `BileSprite` hay parser `.bin`/`.xml` trong `sim/`, `data/`, `game/`, `ui/`. `CombatResolver` tự định nghĩa `DAMAGE_MATRIX`, `calc_armor_factor`, `StrengthTable` 1–500% và `STACK_HP_CUMULATIVE_PCT`. |
| **Định danh & Thuật ngữ nội bộ (`SEC-02`)** | **Cần làm sạch** | Schema `data/defs/` và comment vẫn giữ nhiều tên trường đặc thù của game tham chiếu: `fond_terrain`, `devoid_zoc`, `vs_city_army`, `vs_city_wall`, `facility_red_pct`, `army_recovery`, `city_recovery`, `meal_food`, `StrengthTableDef`, `FogDisk`. *(Ghi nhận chính xác: `RobAreaIncome` chưa xuất hiện trong code runtime, chỉ nằm trong roadmap `STATE.md`.)* |
| **Công cụ ngoại lai trong nhánh phát triển** | **Cần cô lập/loại trừ** | `tools/import_rome_placeholders.py:35-50,296-375,880` chứa parser nhị phân `BILE` (`BELE/BMTI/BYAL/...`), tên unit tiếng Trung gốc và đường dẫn tuyệt đối `D:\code\great-conqueror-rome\...`. Hiện file này vẫn nằm trong Git và không bị loại khỏi `export_presets.cfg`. |

---

## 4. Quản trị Dự án, Git Hygiene & Build Reproducibility

- **Gitflow & Branch Hygiene:** Có áp dụng `main` / `develop` / `feature/*` / `release/*` và gắn tag mốc (`v0.0.0-gdd-v4`, `v0.1.0-sim-core`, `v0.2.0-slice01`), nhưng `12` nhánh đã merge vẫn tồn đọng ở local, còn worktree phụ `D:/code/VietNamHistoryStrategy-Rebuild` (`codex/bach-dang-rebuild`), và working tree có `.repomix/` + `repomix-output.xml` chưa đưa vào `.gitignore`.
- **Coding Conventions:** Tuân thủ tốt Static Typing GDScript 2.0 và quy tắc `<= 400` dòng/script (`97/97` script đạt `<= 400`, nhưng `5` file ở mức `378–400` dòng đang mất biên an toàn).
- **Documentation & Agent Governance (`DOC-01`, `TST-01`):** Mâu thuẫn nghiêm trọng giữa `README.md`, `STATE.md`, `AGENTS.md`, `ASSETS.md`, `docs/gdd/00, 01, 14` và codebase làm AI Agent hoặc thành viên mới dễ nhận sai chỉ dẫn (ví dụ gọi `--suite=fsm` thất bại ngay lập tức).
- **Build Reproducibility & Backup:**
  - PC build hiện tại thiếu `ANDROID_HOME`, `ANDROID_SDK_ROOT` và keystore ký APK/AAB (`export_presets.cfg:61` đặt `package/signed=true`), nên build Android đang **BLOCKED**.
  - `godot.cmd` trỏ tuyệt đối tới `D:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe` (đã gitignore đúng cách).
  - Thiếu CI workflow tự động chạy `run_tests.gd` và `AssetIpAuditor` trước khi merge vào `develop`/`main`.
