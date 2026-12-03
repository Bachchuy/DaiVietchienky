# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch / Tag:** `feature/p5-economy-p3` (tách từ `develop` / `v0.2.0-slice01`, giữ nguyên thay đổi `p4-audit-stabilize` đang có trong working tree).
- **Completed:** `P5-T2` (`feature/p5-economy-p3`) — `RobAreaIncomeCommand` (`round_half_up`, `raider 1.0`, `M_granary 0.5`), `TradeCommand` tại Chợ/Khu Thương Nghiệp (không mất lượt), `ApplyTacticCommand` (`Mana` toàn phe + cooldown), `UnlockBattleTechCommand` Bậc 1–3 (`-20%` khi giữ Giảng Võ Đường + tự gắn lính mới tuyển), `RepairFacilityCommand`, nâng cấp thành tối đa cấp 5, `VeteranCorps` (`player_profile.json` + Legion `level_cap`), cùng HUD (`TopBar.ManaLabel`, `CommandDock.Plunder/Tactic`, `CityMarketTechView`, `TacticModal`, `CampaignScreen`).
- **Verification:** Fast suite `58/58` (`14 suites`, gồm `test_economy.gd` và `test_battle_smoke_e2e.gd`), `0` lỗi parse/runtime.
- **Next:** Review/merge `feature/p5-economy-p3`, và **🛑 Cổng dừng Pha 5 (`P5-T1` `feature/p5-art-mau-b`, `DEC-022`)**: hỏi người dùng chốt phương án & công cụ mỹ thuật Đại Việt Mẫu B trước khi sinh asset mới.
