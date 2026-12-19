# Đại Việt Chiến Kỳ (Dai Viet Chronicles)

Dự án game chiến thuật theo lượt quân sự lịch sử Việt Nam (**Turn-Based Hex Wargame**), tái hiện các chiến dịch tiêu biểu xuyên suốt lịch sử Việt Nam (khởi đầu với Vertical Slice **Slice-01: Bình Lệ Nguyên 1258 — `stage_id: 10101`**, mở rộng sang Chương III Đại Chiến Bạch Đằng 1288).

---

## Công Nghệ & Nền Tảng Mục Tiêu

- **Engine:** Godot 4.7.2
- **Ngôn ngữ:** Thuần GDScript 2.0 (Static Typing, trần `<= 400` dòng/script)
- **Renderer:** `gl_compatibility` (GL Compatibility)
- **Nền tảng phát hành mục tiêu:** Web (HTML5 / WebAssembly) & Android (phát triển và kiểm thử trên Windows Desktop)
- **Hiệu năng mục tiêu:** 60 FPS ổn định
- **Kiểm thử nhanh (headless):** `.\godot.cmd --headless --script res://tests/run_tests.gd` (xem thêm `AGENTS.md` cho `--suite=`, `--assets`, `--stress`)

### Kiểm tra môi trường phát triển

`godot.cmd` là wrapper cục bộ. Trên máy khác, chạy từ gốc dự án bằng Godot 4.7.2 trên PATH.

```powershell
godot --path . --headless --editor --quit
godot --path . --headless --quit-after 600 --script res://tests/run_tests.gd -- --suite=data_resources
godot --path . --headless --quit-after 600 --script res://tests/run_tests.gd -- --assets
```

Git không chứa gói nội bộ `assets_placeholder/gc_rome/`. Từ B4, khi thiếu gói này vẫn có thể nạp registry, khởi tạo 7 màn và kiểm save/load ở chế độ headless. Sau khi import, chạy `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=data_resources,economy,commands,save,controller`. Để kiểm hình, âm thanh và chơi đủ bản dev vẫn cần gói nội bộ. Kiểm tra `--assets` sẽ báo thiếu nếu gói không đầy đủ. Giữ nguyên cổng chặn phát hành [DEC-034](DECISIONS.md#dec-034--nợ-kỹ-thuật-placeholder-local-only-chưa-tái-lập-được-từ-git-open).

---

## Cấu Trúc Thư Mục Dự Án

```text
VietNamHistoryStrategy/
├── project.godot                              # Cấu hình dự án Godot 4.7.2 (GL Compatibility)
├── AGENTS.md                                  # Quy chuẩn kỹ thuật & bảng định tuyến --suite=
├── README.md                                  # Tổng quan dự án & hướng dẫn chạy test
├── data/                                      # Custom Resources (.tres) & DataRegistry
├── sim/                                       # Pure RefCounted simulation (Combat, Hex, AI, Scenario, Economy, Save)
├── game/                                      # BattleSession, BattleInputFSM, Map/Unit Presentation & Audio/FX
├── ui/                                        # Theme, ModalFrame, BattleHUD, CampaignScreen
├── assets_placeholder/gc_rome/                # Asset tạm (Pha 0–4), giữ lại để thay thế dần ở Pha 5–6
├── assets_clean/                              # Shader & asset Đại Việt sạch (Pha 5+)
├── tests/                                     # Bộ kiểm thử GdTestCase (fast suite + --assets + --stress)
└── docs/                                      # GDD v4.0 & tools
```

---

## Hệ Thống Tài Liệu Thiết Kế (GDD)

1. **Tra cứu theo Module (Khuyên dùng khi lập trình & làm việc với AI Agent):**
   - Xem mục lục tại [docs/gdd/00_index.md](docs/gdd/00_index.md).
2. **Đồng bộ bản Master GDD (`TONG_HOP_GDD_4_0.md`) khi cần xuất tài liệu hợp nhất:**
   ```powershell
   python docs/build_master_gdd.py
   ```

> **Lưu ý Bản quyền Tài nguyên:** Các tệp trong thư mục `Assets/` hiện chỉ phục vụ mục đích tham chiếu kỹ thuật và thử nghiệm cơ chế gameplay nội bộ ở giai đoạn prototype. Không phân phối thương mại hoặc công khai các tệp placeholder bên thứ ba; toàn bộ mỹ thuật, âm thanh và shader sẽ được thay thế 100% bằng tài sản độc quyền/hợp pháp theo lộ trình tại [docs/assets/ASSET_CATALOG.md](docs/assets/ASSET_CATALOG.md).
