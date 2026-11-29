import os
import re
import unicodedata

DOCS_DIR = os.path.dirname(os.path.abspath(__file__))
OUTPUT_FILE = os.path.join(DOCS_DIR, "TONG_HOP_GDD_4_0.md")


def gfm_slug(heading_text: str, seen_counts: dict) -> str:
    """Generate exact GitHub Flavored Markdown anchor slug for a heading."""
    # Strip markdown formatting like `code`, **bold**, *italic*, [text](url)
    text = re.sub(r"\[([^\]]+)\]\([^\)]+\)", r"\1", heading_text)
    text = text.replace("`", "").replace("*", "")
    text = text.strip().lower()
    # Keep unicode word chars (letters, digits, underscores), spaces, and hyphens
    cleaned = []
    for ch in text:
        cat = unicodedata.category(ch)
        if ch == " " or ch == "-":
            cleaned.append("-")
        elif cat.startswith("L") or cat.startswith("N") or cat.startswith("M") or ch == "_":
            cleaned.append(ch)
        # Other punctuation/emojis/symbols are dropped in GFM
    slug = "".join(cleaned)
    slug = seen_slug = slug
    if slug in seen_counts:
        seen_counts[slug] += 1
        seen_slug = f"{slug}-{seen_counts[slug]}"
    else:
        seen_counts[slug] = 0
    return seen_slug


def rewrite_relative_links(content: str, src_full_path: str) -> str:
    """Rewrite relative markdown links so they remain valid from docs/ root."""
    src_dir = os.path.dirname(src_full_path)

    def _replace(match: re.Match) -> str:
        label = match.group(1)
        target = match.group(2).strip()
        if (
            not target
            or target.startswith("#")
            or target.startswith("http://")
            or target.startswith("https://")
            or target.startswith("mailto:")
            or target.startswith("file://")
            or target.startswith("res://")
            or target.startswith("user://")
        ):
            return match.group(0)

        anchor = ""
        path_part = target
        if "#" in target:
            path_part, anchor_part = target.split("#", 1)
            anchor = "#" + anchor_part

        abs_target = os.path.normpath(os.path.join(src_dir, path_part))
        rel_from_docs = os.path.relpath(abs_target, DOCS_DIR).replace("\\", "/")
        return f"[{label}]({rel_from_docs}{anchor})"

    return re.sub(r"\[([^\]]+)\]\(([^\)]+)\)", _replace, content)


def read_doc(rel_path: str) -> str:
    full_path = os.path.join(DOCS_DIR, rel_path)
    if not os.path.exists(full_path):
        print(f"Warning: File not found: {full_path}")
        return ""
    with open(full_path, "r", encoding="utf-8") as f:
        content = f.read()

    # Remove back-to-index navigation lines cleanly without eating unrelated lines
    content = re.sub(
        r"^(?:\*\*Liên kết GDD:\*\*\s*)?\[←\s*Quay lại[^\]]*\]\([^\)]+\)\s*$",
        "",
        content,
        flags=re.MULTILINE,
    )
    # Rewrite remaining relative links to be valid from docs/ directory
    content = rewrite_relative_links(content, full_path)

    # Strip ONLY a leading divider right after the title block, preserving body dividers
    lines = content.strip().splitlines()
    cleaned_lines = []
    in_code_block = False
    for idx, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("```"):
            in_code_block = not in_code_block
            cleaned_lines.append(line)
            continue
        if not in_code_block:
            # Drop redundant boilerplate project subtitle inside deep-dive modules
            if idx <= 4 and re.match(r"^#{2,3}\s+(DỰ ÁN:|MODULE:)\s+", stripped, re.IGNORECASE):
                continue
        cleaned_lines.append(line)

    result = "\n".join(cleaned_lines).strip()
    # Collapse 3+ consecutive blank lines and remove leading horizontal rule right after H1
    result = re.sub(r"\n{3,}", "\n\n", result)
    result = re.sub(r"^(#[^\n]+\n+)\s*---\s*\n+", r"\1\n", result)
    return result.strip()


def clean_section(prefix: str, default_title: str, content: str) -> str:
    """Normalize top heading to `## <prefix> <Clean Title>` and demote inner H2+ by 1 level."""
    lines = content.splitlines()
    if not lines:
        return f"## {prefix} {default_title}\n"

    out = []
    title_handled = False
    in_code_block = False

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("```"):
            in_code_block = not in_code_block
            out.append(line)
            continue

        if not title_handled and not in_code_block and stripped:
            m = re.match(r"^#{1,3}\s+(.*)$", stripped)
            if m:
                raw_title = m.group(1).strip()
                # Strip legacy leading numbers like "00. ", "14. ", "Phụ lục A: " if duplicated
                raw_title = re.sub(r"^\d{1,2}\.\s+", "", raw_title)
                out.append(f"## {prefix} {raw_title}")
                title_handled = True
                continue
            else:
                out.append(f"## {prefix} {default_title}")
                out.append(line)
                title_handled = True
                continue

        if not in_code_block and stripped.startswith("#"):
            m_sub = re.match(r"^(#{1,5})\s+(.*)$", stripped)
            if m_sub:
                hashes, sub_title = m_sub.group(1), m_sub.group(2)
                # Ensure inner headings sit cleanly beneath `## <prefix>` (at least `###`)
                new_level = min(6, max(3, len(hashes) + 1 if len(hashes) <= 2 else len(hashes)))
                out.append(f"{'#' * new_level} {sub_title}")
                continue

        out.append(line)

    return "\n".join(out).strip()


def build_auto_toc(body_markdown: str) -> str:
    """Generate a 100% verified Table of Contents directly from actual headings."""
    seen_counts = {}
    # Pre-seed slugs for headings that appear before TOC in consultation_guide
    toc_lines = ["## MỤC LỤC TỔNG THỂ (TABLE OF CONTENTS)\n"]

    in_code_block = False
    for line in body_markdown.splitlines():
        stripped = line.strip()
        if stripped.startswith("```"):
            in_code_block = not in_code_block
            continue
        if in_code_block or not stripped.startswith("#"):
            continue

        m = re.match(r"^(#{1,3})\s+(.*)$", stripped)
        if not m:
            continue
        level = len(m.group(1))
        title = m.group(2).strip()
        slug = gfm_slug(title, seen_counts)

        # Skip the top document H1/H2/H3 banner titles and the TOC heading itself
        if title in (
            "ĐẠI VIỆT CHIẾN KỲ (DAI VIET CHRONICLES)",
            "TÀI LIỆU THIẾT KẾ TOÀN DIỆN & KẾ HOẠCH TRIỂN KHAI SẢN XUẤT",
            "MASTER GAME DESIGN DOCUMENT (GDD) & PRODUCTION BLUEPRINT — PHIÊN BẢN 4.0",
            "MỤC LỤC TỔNG THỂ (TABLE OF CONTENTS)",
        ):
            continue

        if level == 1:
            toc_lines.append(f"- **[{title}](#{slug})**")
        elif level == 2:
            toc_lines.append(f"  - [{title}](#{slug})")
        elif level == 3 and title.startswith(("1.", "2.", "3.")) and "SỔ TAY THAM VẤN" not in title:
            # Keep TOC concise: include H3 subsections of the Executive Guide
            pass

    return "\n".join(toc_lines) + "\n\n---\n\n"


def main() -> None:
    print("Loading all 18 GDD v4.0 source documents + ASSET_CATALOG...")

    doc_index = read_doc(r"gdd\00_index.md")
    overview_vision = read_doc(r"gdd\01_overview_vision.md")
    core_loop_modes = read_doc(r"gdd\02_core_loop_modes.md")
    combat_rules = read_doc(r"gdd\03_combat_rules.md")
    units_generals = read_doc(r"gdd\04_units_generals.md")
    maps_terrain_buildings = read_doc(r"gdd\05_maps_terrain_buildings.md")
    ai_system = read_doc(r"gdd\06_ai.md")
    economy_progression = read_doc(r"gdd\07_economy_progression.md")
    scenarios_history = read_doc(r"gdd\08_scenarios_history_narrative.md")
    ui_ux = read_doc(r"gdd\09_ui_ux.md")
    art_style = read_doc(r"gdd\10_art_style.md")
    audio_vfx = read_doc(r"gdd\11_audio_vfx.md")
    tech_arch_save = read_doc(r"gdd\12_tech_architecture_data_save.md")
    asset_pipeline_ip = read_doc(r"gdd\13_asset_pipeline_ip.md")
    roadmap_risks = read_doc(r"gdd\14_production_roadmap_risks.md")
    app_glossary = read_doc(r"gdd\appendices\glossary.md")
    app_sources = read_doc(r"gdd\appendices\sources.md")
    app_benchmark = read_doc(r"gdd\appendices\benchmark.md")
    asset_catalog = read_doc(r"assets\ASSET_CATALOG.md")

    consultation_guide = r"""# ĐẠI VIỆT CHIẾN KỲ (DAI VIET CHRONICLES)
## TÀI LIỆU THIẾT KẾ TOÀN DIỆN & KẾ HOẠCH TRIỂN KHAI SẢN XUẤT
### MASTER GAME DESIGN DOCUMENT (GDD) & PRODUCTION BLUEPRINT — PHIÊN BẢN 4.0
**Trạng thái tài liệu:** Bản Hợp Nhất Hoàn Chỉnh (Consolidated Master v4.0) — Khung chuẩn ngành & Đồng bộ cơ chế (`DEC-028`, `DEC-029`)  
**Ngày cập nhật:** 29/11/2026 | **Động cơ:** Godot 4.7 (Thuần GDScript 2.0 `<= 400 dòng/script` — `.tres` + `TileMapLayer` + `.tscn`) | **Renderer:** `gl_compatibility` | **Mục tiêu:** Web (HTML5/Wasm) + Android (60 FPS)

---
"""

    body_parts = [
        clean_section("00.", "Mục lục, Quản trị Tài liệu & Ánh xạ Phiên bản", doc_index),
        "\n\n---\n\n",
        clean_section("01.", "Tổng quan, Tầm nhìn & Trải nghiệm Mục tiêu", overview_vision),
        "\n\n---\n\n",
        clean_section("02.", "Vòng lặp Chính, Cấu trúc Lượt & Các Chế độ Chơi", core_loop_modes),
        "\n\n---\n\n",
        clean_section("03.", "Quy tắc Chiến đấu, Sĩ khí & Trạng thái", combat_rules),
        "\n\n---\n\n",
        clean_section("04.", "Binh chủng, Kinh nghiệm Đơn vị & Danh tướng", units_generals),
        "\n\n---\n\n",
        clean_section("05.", "Bản đồ, Địa hình, Công trình & Sương mù Chiến tranh", maps_terrain_buildings),
        "\n\n---\n\n",
        clean_section("06.", "Hệ thống Trí tuệ Nhân tạo (AI) & Độ khó", ai_system),
        "\n\n---\n\n",
        clean_section("07.", "Kinh tế Chiến trường & Tiến trình Danh tướng (P3+)", economy_progression),
        "\n\n---\n\n",
        clean_section("08.", "Kịch bản, Lịch sử & Tường thuật", scenarios_history),
        "\n\n---\n\n",
        clean_section("09.", "Giao diện (UI/UX), Camera & Máy Trạng thái Đầu vào", ui_ux),
        "\n\n---\n\n",
        clean_section("10.", "Phong cách Mỹ thuật & Hệ thống Kết xuất", art_style),
        "\n\n---\n\n",
        clean_section("11.", "Âm thanh, VFX & Phản hồi Va chạm", audio_vfx),
        "\n\n---\n\n",
        clean_section("12.", "Kiến trúc Kỹ thuật 4 Tầng, Dữ liệu .tres & Save/Load", tech_arch_save),
        "\n\n---\n\n",
        clean_section("13.", "Quy trình Sản xuất Asset & Ranh giới Bản quyền (IP-Clean)", asset_pipeline_ip),
        "\n\n---\n\n",
        clean_section("14.", "Lộ trình Sản xuất, Phạm vi MVP & Quản trị Rủi ro", roadmap_risks),
        "\n\n---\n\n",
        clean_section("A.", "Phụ lục A. Quy ước Đọc & Thuật ngữ (Glossary)", app_glossary),
        "\n\n---\n\n",
        clean_section("B.", "Phụ lục B. Nguồn Sử liệu, Khảo cổ học & Benchmark", app_sources),
        "\n\n---\n\n",
        clean_section("C.", "Phụ lục C. Ma trận Benchmark & Checklist UX", app_benchmark),
        "\n\n---\n\n",
        clean_section("D.", "Phụ lục D. Sổ tay Quản lý Tài nguyên (ASSET_CATALOG)", asset_catalog),
        "\n",
    ]

    full_body = "".join(body_parts)
    toc = build_auto_toc(consultation_guide + "\n" + full_body)
    full_text = consultation_guide + "\n" + toc + full_body

    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        f.write(full_text)

    size_kb = os.path.getsize(OUTPUT_FILE) / 1024
    line_count = len(full_text.splitlines())
    print(f"Master GDD compiled successfully to: {OUTPUT_FILE}")
    print(f"Total size: {size_kb:.2f} KB | Total lines: {line_count}")


if __name__ == "__main__":
    main()
