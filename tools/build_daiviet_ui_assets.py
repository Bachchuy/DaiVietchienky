#!/usr/bin/env python3
"""
Offline generator for Dai Viet Stylized Historical UI Kit (Mau B):
- 15 9-slice PNG textures + StyleBoxTexture .tres resources in res://assets_clean/daiviet/ui/styles/
- 1 6x6 unified 36-icon atlas (384x384, 64x64 cells, 4x supersampled) + 36 AtlasTexture .tres in icons/
Palette: Dark Lacquer Wood (#1C1512), Gold Trim (#C9A24B / #F2D57E),
         Warm Do Parchment (#E8DCC4 / #7A5C38), Imperial Vermilion (#8B1E1B).
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets_clean" / "daiviet" / "ui"
STYLES_DIR = UI_DIR / "styles"
ICONS_DIR = UI_DIR / "icons"

STYLES_DIR.mkdir(parents=True, exist_ok=True)
ICONS_DIR.mkdir(parents=True, exist_ok=True)

# Deterministic color palette
C_LACQUER = (28, 21, 18, 240)
C_LACQUER_TOP = (38, 28, 23, 245)
C_LACQUER_BOT = (20, 15, 13, 245)
C_MODAL_TOP = (44, 33, 27, 250)
C_MODAL_BOT = (24, 18, 15, 250)
C_CARD_TOP = (52, 39, 31, 245)
C_CARD_BOT = (32, 24, 19, 245)
C_PILL_TOP = (30, 22, 18, 232)
C_PILL_BOT = (18, 13, 11, 232)

C_GOLD = (201, 162, 75, 255)
C_GOLD_BRIGHT = (242, 213, 126, 255)
C_GOLD_DARK = (122, 92, 42, 255)
C_BRONZE_INNER = (74, 54, 34, 220)

C_PARCH_TOP = (238, 227, 203, 252)
C_PARCH_BOT = (220, 204, 174, 252)
C_PARCH_BORDER = (122, 92, 56, 255)
C_PARCH_INNER = (170, 138, 92, 200)

C_CRIMSON_TOP = (158, 36, 31, 255)
C_CRIMSON_BOT = (112, 22, 19, 255)
C_CRIMSON_HOV_TOP = (188, 48, 40, 255)
C_CRIMSON_HOV_BOT = (138, 29, 24, 255)
C_CRIMSON_PRS_TOP = (95, 18, 16, 255)
C_CRIMSON_PRS_BOT = (72, 13, 12, 255)

C_SEC_TOP = (72, 54, 41, 250)
C_SEC_BOT = (45, 34, 26, 250)
C_SEC_HOV_TOP = (96, 72, 52, 255)
C_SEC_HOV_BOT = (62, 46, 34, 255)
C_SEC_PRS_TOP = (44, 33, 25, 255)
C_SEC_PRS_BOT = (30, 22, 17, 255)

C_DANGER_TOP = (132, 34, 30, 255)
C_DANGER_BOT = (88, 20, 18, 255)
C_DANGER_HOV_TOP = (162, 44, 38, 255)
C_DANGER_HOV_BOT = (110, 26, 22, 255)
C_DANGER_PRS_TOP = (82, 18, 16, 255)
C_DANGER_PRS_BOT = (58, 12, 11, 255)

C_DIS_TOP = (58, 53, 49, 215)
C_DIS_BOT = (40, 36, 33, 215)
C_DIS_BORDER = (102, 94, 84, 190)

C_LOCK_TOP = (48, 45, 44, 230)
C_LOCK_BOT = (32, 30, 29, 230)
C_LOCK_BORDER = (112, 104, 92, 210)


def lerp_rgba(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))


def make_vertical_gradient(w, h, top_col, bot_col, noise_amp=0):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        base = lerp_rgba(top_col, bot_col, t)
        for x in range(w):
            if noise_amp > 0:
                # Deterministic subtle paper/wood grain
                n = ((x * 37 + y * 91) ^ (x * 13 - y * 17)) % (noise_amp * 2 + 1) - noise_amp
                r = max(0, min(255, base[0] + n))
                g = max(0, min(255, base[1] + n))
                b = max(0, min(255, base[2] + n))
                px[x, y] = (r, g, b, base[3])
            else:
                px[x, y] = base
    return img


def rounded_mask(w, h, radius):
    scale = 4
    m = Image.new("L", (w * scale, h * scale), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, w * scale - 1, h * scale - 1], radius=radius * scale, fill=255)
    return m.resize((w, h), Image.Resampling.LANCZOS)


def draw_corner_frets(draw, w, h, color, inset=8, arm=12, thick=2):
    # Subtle Dai Viet geometric corner bracket accents
    pts_list = [
        [(inset, inset + arm), (inset, inset), (inset + arm, inset)],
        [(w - 1 - inset - arm, inset), (w - 1 - inset, inset), (w - 1 - inset, inset + arm)],
        [(inset, h - 1 - inset - arm), (inset, h - 1 - inset), (inset + arm, h - 1 - inset)],
        [(w - 1 - inset - arm, h - 1 - inset), (w - 1 - inset, h - 1 - inset), (w - 1 - inset, h - 1 - inset - arm)],
    ]
    for pts in pts_list:
        draw.line(pts, fill=color, width=thick)


def build_panel_tex(
    name,
    w,
    h,
    top_col,
    bot_col,
    outer_border,
    inner_border,
    radius=10,
    border_w=3,
    corner_frets=True,
    noise_amp=2,
    texture_margin=16,
    content_margin=(12, 10, 12, 10),
    top_bevel=True,
):
    grad = make_vertical_gradient(w, h, top_col, bot_col, noise_amp=noise_amp)
    mask = rounded_mask(w, h, radius)
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    base.paste(grad, (0, 0), mask)

    # Draw crisp borders at 2x then downsample
    s = 2
    overlay = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    if top_bevel:
        d.line(
            [(radius * s, (border_w + 1) * s), ((w - radius) * s, (border_w + 1) * s)],
            fill=(255, 244, 210, 48),
            width=2,
        )
    if inner_border is not None:
        pad = (border_w + 2) * s
        d.rounded_rectangle(
            [pad, pad, w * s - 1 - pad, h * s - 1 - pad],
            radius=max(2, (radius - 3) * s),
            outline=inner_border,
            width=2,
        )
    d.rounded_rectangle(
        [s, s, w * s - 1 - s, h * s - 1 - s],
        radius=radius * s,
        outline=outer_border,
        width=border_w * s,
    )
    if corner_frets:
        draw_corner_frets(d, w * s, h * s, outer_border, inset=(border_w + 5) * s, arm=10 * s, thick=2 * s)

    overlay_sm = overlay.resize((w, h), Image.Resampling.LANCZOS)
    final = Image.alpha_composite(base, overlay_sm)

    png_path = STYLES_DIR / f"{name}.png"
    final.save(png_path)
    write_stylebox_tres(name, texture_margin, content_margin)


def write_stylebox_tres(name, tm, cm):
    cl, ct, cr, cb = cm
    tres = f"""[gd_resource type="StyleBoxTexture" format=3]

[ext_resource type="Texture2D" path="res://assets_clean/daiviet/ui/styles/{name}.png" id="1_tex"]

[resource]
content_margin_left = {float(cl)}
content_margin_top = {float(ct)}
content_margin_right = {float(cr)}
content_margin_bottom = {float(cb)}
texture = ExtResource("1_tex")
texture_margin_left = {float(tm)}
texture_margin_top = {float(tm)}
texture_margin_right = {float(tm)}
texture_margin_bottom = {float(tm)}
"""
    (STYLES_DIR / f"{name}.tres").write_text(tres, encoding="utf-8")


def generate_all_styleboxes():
    # Panels
    build_panel_tex("panel_hud_dark", 96, 96, C_LACQUER_TOP, C_LACQUER_BOT, C_GOLD, C_BRONZE_INNER, radius=10, border_w=2, corner_frets=True, noise_amp=2, texture_margin=20, content_margin=(12, 8, 12, 8))
    build_panel_tex("panel_modal", 112, 112, C_MODAL_TOP, C_MODAL_BOT, C_GOLD, C_GOLD_DARK, radius=12, border_w=3, corner_frets=True, noise_amp=2, texture_margin=24, content_margin=(14, 12, 14, 12))
    build_panel_tex("panel_parchment", 96, 96, C_PARCH_TOP, C_PARCH_BOT, C_PARCH_BORDER, C_PARCH_INNER, radius=8, border_w=2, corner_frets=True, noise_amp=4, texture_margin=20, content_margin=(14, 10, 14, 10), top_bevel=False)
    build_panel_tex("panel_pill", 64, 48, C_PILL_TOP, C_PILL_BOT, C_GOLD_DARK, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=14, content_margin=(10, 4, 10, 4))
    build_panel_tex("panel_card_dark", 96, 96, C_CARD_TOP, C_CARD_BOT, C_GOLD_DARK, C_BRONZE_INNER, radius=9, border_w=2, corner_frets=False, noise_amp=2, texture_margin=18, content_margin=(10, 8, 10, 8))
    build_panel_tex("header_ribbon", 128, 56, C_CRIMSON_TOP, C_CRIMSON_BOT, C_GOLD_BRIGHT, C_GOLD_DARK, radius=6, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(14, 6, 14, 6))

    # Buttons: Primary (Crimson + Gold)
    build_panel_tex("btn_primary_normal", 96, 56, C_CRIMSON_TOP, C_CRIMSON_BOT, C_GOLD, C_GOLD_DARK, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(14, 8, 14, 8))
    build_panel_tex("btn_primary_hover", 96, 56, C_CRIMSON_HOV_TOP, C_CRIMSON_HOV_BOT, C_GOLD_BRIGHT, C_GOLD, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(14, 8, 14, 8))
    build_panel_tex("btn_primary_pressed", 96, 56, C_CRIMSON_PRS_TOP, C_CRIMSON_PRS_BOT, C_GOLD_DARK, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(14, 9, 14, 7), top_bevel=False)

    # Buttons: Secondary (Lacquer Wood + Bronze)
    build_panel_tex("btn_secondary_normal", 96, 56, C_SEC_TOP, C_SEC_BOT, C_GOLD_DARK, C_BRONZE_INNER, radius=8, border_w=2, corner_frets=False, noise_amp=2, texture_margin=16, content_margin=(12, 7, 12, 7))
    build_panel_tex("btn_secondary_hover", 96, 56, C_SEC_HOV_TOP, C_SEC_HOV_BOT, C_GOLD_BRIGHT, C_GOLD, radius=8, border_w=2, corner_frets=False, noise_amp=2, texture_margin=16, content_margin=(12, 7, 12, 7))
    build_panel_tex("btn_secondary_pressed", 96, 56, C_SEC_PRS_TOP, C_SEC_PRS_BOT, C_GOLD, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(12, 8, 12, 6), top_bevel=False)

    # Buttons: Danger
    build_panel_tex("btn_danger_normal", 96, 56, C_DANGER_TOP, C_DANGER_BOT, C_GOLD_DARK, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(12, 7, 12, 7))
    build_panel_tex("btn_danger_hover", 96, 56, C_DANGER_HOV_TOP, C_DANGER_HOV_BOT, C_GOLD_BRIGHT, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(12, 7, 12, 7))
    build_panel_tex("btn_danger_pressed", 96, 56, C_DANGER_PRS_TOP, C_DANGER_PRS_BOT, C_GOLD_DARK, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(12, 8, 12, 6), top_bevel=False)

    # Buttons: Disabled
    build_panel_tex("btn_disabled", 96, 56, C_DIS_TOP, C_DIS_BOT, C_DIS_BORDER, None, radius=8, border_w=2, corner_frets=False, noise_amp=1, texture_margin=16, content_margin=(12, 7, 12, 7), top_bevel=False)

    # End Turn Seal Button (Royal Crimson + Bright Gold Double Rim)
    build_panel_tex("btn_end_turn_normal", 96, 68, (172, 34, 28, 255), (108, 18, 16, 255), C_GOLD_BRIGHT, C_GOLD, radius=12, border_w=3, corner_frets=True, noise_amp=1, texture_margin=20, content_margin=(12, 8, 12, 8))
    build_panel_tex("btn_end_turn_hover", 96, 68, (200, 46, 36, 255), (134, 24, 20, 255), (255, 232, 160, 255), C_GOLD_BRIGHT, radius=12, border_w=3, corner_frets=True, noise_amp=1, texture_margin=20, content_margin=(12, 8, 12, 8))
    build_panel_tex("btn_end_turn_pressed", 96, 68, (112, 20, 18, 255), (80, 14, 12, 255), C_GOLD, None, radius=12, border_w=3, corner_frets=True, noise_amp=1, texture_margin=20, content_margin=(12, 9, 12, 7), top_bevel=False)

    # Campaign Stage Markers
    build_panel_tex("btn_stage_open", 96, 56, (152, 34, 28, 248), (94, 20, 17, 248), C_GOLD_BRIGHT, C_GOLD, radius=10, border_w=2, corner_frets=True, noise_amp=1, texture_margin=18, content_margin=(14, 8, 14, 8))
    build_panel_tex("btn_stage_locked", 96, 56, C_LOCK_TOP, C_LOCK_BOT, C_LOCK_BORDER, None, radius=10, border_w=2, corner_frets=False, noise_amp=1, texture_margin=18, content_margin=(14, 8, 14, 8), top_bevel=False)


# 37 Unified Vector Icons (drawn at 256x256, downsampled to 64x64)
ICON_NAMES = [
    "sword", "shield", "boots", "bow", "eye", "coin",
    "food", "tech", "mana", "hourglass", "scroll", "city",
    "reinforce", "plunder", "tactic", "skill", "undo", "wait",
    "next_unit", "end_turn", "pause", "fast_ai", "settings", "audio",
    "codex", "court", "map", "lock", "star", "gift",
    "trophy", "close", "back", "info", "bag", "market",
    "general",
]

FG = (248, 229, 176, 255)       # Warm cream gold
FG_BRIGHT = (255, 246, 212, 255)
ACCENT = (212, 165, 68, 255)    # Burnished bronze
RED_ACC = (214, 72, 60, 255)
TEAL_ACC = (86, 186, 198, 255)
GREEN_ACC = (146, 208, 108, 255)
PURPLE_ACC = (182, 144, 242, 255)
OUTLINE = (24, 16, 12, 235)


def draw_icon(name):
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = S // 2, S // 2

    if name == "sword":
        # Diagonal imperial saber / broadsword
        d.polygon([(196, 44), (212, 60), (104, 168), (88, 152)], fill=FG_BRIGHT, outline=OUTLINE, width=5)
        d.line([(68, 128), (128, 188)], fill=ACCENT, width=16)
        d.line([(86, 170), (50, 206)], fill=ACCENT, width=14)
        d.ellipse([38, 194, 64, 220], fill=RED_ACC, outline=OUTLINE, width=4)
    elif name == "shield":
        pts = [(cx, 36), (204, 64), (192, 150), (cx, 218), (64, 150), (52, 64)]
        d.polygon(pts, fill=ACCENT, outline=OUTLINE, width=7)
        inner = [(cx, 54), (186, 78), (176, 144), (cx, 198), (80, 144), (70, 78)]
        d.polygon(inner, fill=RED_ACC, outline=FG, width=5)
        d.ellipse([cx - 18, 106, cx + 18, 142], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "boots":
        pts = [(82, 48), (138, 48), (138, 144), (204, 164), (204, 202), (72, 202), (72, 150)]
        d.polygon(pts, fill=FG, outline=OUTLINE, width=6)
        d.rectangle([74, 48, 142, 76], fill=ACCENT, outline=OUTLINE, width=5)
        d.rectangle([70, 186, 206, 206], fill=ACCENT, outline=OUTLINE, width=4)
    elif name == "bow":
        d.arc([58, 42, 186, 214], start=-72, end=72, fill=ACCENT, width=16)
        d.line([(134, 46), (134, 210)], fill=FG, width=5)
        d.line([(56, cy), (204, cy)], fill=FG_BRIGHT, width=9)
        d.polygon([(216, cy), (184, cy - 18), (184, cy + 18)], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "eye":
        d.polygon([(28, cy), (82, 78), (174, 78), (228, cy), (174, 178), (82, 178)], fill=FG, outline=OUTLINE, width=6)
        d.ellipse([cx - 42, cy - 42, cx + 42, cy + 42], fill=TEAL_ACC, outline=OUTLINE, width=5)
        d.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=OUTLINE)
        d.ellipse([cx - 26, cy - 26, cx - 8, cy - 8], fill=FG_BRIGHT)
    elif name == "coin":
        res_path = UI_DIR / "resources" / "res_coin.png"
        if res_path.exists():
            return Image.open(res_path).convert("RGBA").resize((64, 64), Image.Resampling.LANCZOS)
        # Ancient Vietnamese square-hole bronze coin (Dong Tien)
        d.ellipse([36, 36, 220, 220], fill=ACCENT, outline=OUTLINE, width=7)
        d.ellipse([54, 54, 202, 202], fill=FG, outline=ACCENT, width=6)
        d.rectangle([cx - 28, cy - 28, cx + 28, cy + 28], fill=(0, 0, 0, 0), outline=OUTLINE, width=7)
        # Clear square hole
        d.rectangle([cx - 22, cy - 22, cx + 22, cy + 22], fill=(24, 18, 14, 220))
    elif name == "food":
        res_path = UI_DIR / "resources" / "res_food.png"
        if res_path.exists():
            return Image.open(res_path).convert("RGBA").resize((64, 64), Image.Resampling.LANCZOS)
        # Golden rice sheaf (Bo Lua)
        for dx, ang in [(-24, -14), (0, 0), (24, 14)]:
            d.line([(cx + dx * 0.4, 208), (cx + dx * 1.4, 62)], fill=ACCENT, width=10)
            for k in range(4):
                yy = 66 + k * 24
                xx = cx + int(dx * (1.2 - k * 0.15))
                d.ellipse([xx - 14, yy - 8, xx + 14, yy + 10], fill=FG_BRIGHT, outline=OUTLINE, width=3)
        d.rectangle([cx - 32, 152, cx + 32, 170], fill=RED_ACC, outline=OUTLINE, width=4)
    elif name == "tech":
        # Anvil / Forging gear
        d.polygon([(46, 98), (210, 98), (186, 138), (160, 138), (174, 196), (82, 196), (96, 138), (64, 130)], fill=TEAL_ACC, outline=OUTLINE, width=6)
        d.rectangle([104, 50, 176, 84], fill=FG_BRIGHT, outline=OUTLINE, width=5)
        d.line([(56, 68), (112, 68)], fill=ACCENT, width=12)
    elif name == "mana":
        # Imperial Jade/Amethyst Seal / Flame
        pts = [(cx, 32), (192, 92), (174, 196), (cx, 224), (82, 196), (64, 92)]
        d.polygon(pts, fill=PURPLE_ACC, outline=OUTLINE, width=6)
        inner = [(cx, 58), (166, 102), (152, 180), (cx, 202), (104, 180), (90, 102)]
        d.polygon(inner, fill=FG_BRIGHT, outline=PURPLE_ACC, width=4)
    elif name == "hourglass":
        d.rectangle([58, 38, 198, 56], fill=ACCENT, outline=OUTLINE, width=5)
        d.rectangle([58, 200, 198, 218], fill=ACCENT, outline=OUTLINE, width=5)
        d.polygon([(74, 56), (182, 56), (cx + 12, cy), (182, 200), (74, 200), (cx - 12, cy)], fill=FG, outline=OUTLINE, width=5)
        d.polygon([(92, 194), (164, 194), (cx, 146)], fill=ACCENT)
    elif name == "scroll":
        d.rectangle([62, 52, 194, 204], fill=FG, outline=OUTLINE, width=6)
        d.rectangle([48, 42, 208, 68], fill=ACCENT, outline=OUTLINE, width=5)
        d.rectangle([48, 188, 208, 214], fill=ACCENT, outline=OUTLINE, width=5)
        for yy in (94, 124, 154):
            d.line([(84, yy), (172, yy)], fill=OUTLINE, width=8)
    elif name == "city":
        # Curved-eave Vietnamese Citadel roof + gate
        d.polygon([(30, 104), (cx, 44), (226, 104), (198, 114), (58, 114)], fill=RED_ACC, outline=OUTLINE, width=6)
        d.rectangle([58, 114, 198, 208], fill=FG, outline=OUTLINE, width=6)
        d.pieslice([100, 144, 156, 212], start=180, end=360, fill=OUTLINE)
        d.rectangle([100, 176, 156, 208], fill=OUTLINE)
    elif name == "reinforce":
        # Shield/Banner with bold +
        d.rounded_rectangle([46, 46, 210, 210], radius=28, fill=GREEN_ACC, outline=OUTLINE, width=6)
        d.rectangle([110, 70, 146, 186], fill=FG_BRIGHT, outline=OUTLINE, width=4)
        d.rectangle([70, 110, 186, 146], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "plunder":
        # Stylized war flame
        d.polygon([(cx, 32), (176, 94), (196, 152), (166, 212), (90, 212), (60, 152), (86, 92)], fill=RED_ACC, outline=OUTLINE, width=6)
        d.polygon([(cx, 84), (156, 138), (144, 198), (112, 198), (100, 142)], fill=FG_BRIGHT)
    elif name == "tactic":
        # Feather fan / stratagem scroll
        d.pieslice([44, 46, 212, 214], start=205, end=335, fill=FG_BRIGHT, outline=OUTLINE, width=6)
        d.line([(cx, 130), (cx, 218)], fill=ACCENT, width=14)
        d.line([(cx, 130), (74, 78)], fill=ACCENT, width=6)
        d.line([(cx, 130), (182, 78)], fill=ACCENT, width=6)
    elif name == "skill":
        # Crossed spears / starburst
        d.line([(54, 202), (202, 54)], fill=FG_BRIGHT, width=14)
        d.line([(202, 202), (54, 54)], fill=FG_BRIGHT, width=14)
        d.polygon([(cx, 44), (150, 106), (212, cy), (150, 150), (cx, 212), (106, 150), (44, cy), (106, 106)], fill=ACCENT, outline=OUTLINE, width=5)
    elif name == "undo":
        d.arc([58, 66, 202, 202], start=200, end=60, fill=FG_BRIGHT, width=22)
        d.polygon([(44, 112), (96, 68), (96, 148)], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "wait":
        # Halted shield / rest mark (two vertical bronze pillars)
        d.rounded_rectangle([62, 54, 112, 202], radius=12, fill=FG, outline=OUTLINE, width=6)
        d.rounded_rectangle([144, 54, 194, 202], radius=12, fill=FG, outline=OUTLINE, width=6)
    elif name == "next_unit":
        # Double war chevron >>
        d.polygon([(48, 56), (124, cy), (48, 200), (84, 200), (160, cy), (84, 56)], fill=FG_BRIGHT, outline=OUTLINE, width=5)
        d.polygon([(114, 56), (190, cy), (114, 200), (150, 200), (226, cy), (150, 56)], fill=ACCENT, outline=OUTLINE, width=5)
    elif name == "end_turn":
        # Dong Son Bronze Drum Sunburst (Trong Dong)
        d.ellipse([36, 36, 220, 220], fill=ACCENT, outline=OUTLINE, width=6)
        d.ellipse([54, 54, 202, 202], fill=RED_ACC, outline=FG_BRIGHT, width=5)
        for i in range(8):
            ang = i * math.pi / 4.0
            x1 = cx + math.cos(ang) * 26
            y1 = cy + math.sin(ang) * 26
            x2 = cx + math.cos(ang) * 68
            y2 = cy + math.sin(ang) * 68
            d.line([(x1, y1), (x2, y2)], fill=FG_BRIGHT, width=9)
        d.ellipse([cx - 24, cy - 24, cx + 24, cy + 24], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "pause":
        d.rounded_rectangle([68, 52, 112, 204], radius=8, fill=FG_BRIGHT, outline=OUTLINE, width=6)
        d.rounded_rectangle([144, 52, 188, 204], radius=8, fill=FG_BRIGHT, outline=OUTLINE, width=6)
    elif name == "fast_ai":
        d.polygon([(142, 34), (66, 138), (122, 138), (108, 222), (192, 114), (134, 114)], fill=FG_BRIGHT, outline=OUTLINE, width=6)
    elif name == "settings":
        for i in range(8):
            ang = i * math.pi / 4.0
            px = cx + math.cos(ang) * 76
            py = cy + math.sin(ang) * 76
            d.ellipse([px - 18, py - 18, px + 18, py + 18], fill=ACCENT, outline=OUTLINE, width=4)
        d.ellipse([64, 64, 192, 192], fill=FG, outline=OUTLINE, width=6)
        d.ellipse([98, 98, 158, 158], fill=(24, 18, 14, 220), outline=OUTLINE, width=5)
    elif name == "audio":
        d.polygon([(46, 98), (94, 98), (146, 52), (146, 204), (94, 158), (46, 158)], fill=FG_BRIGHT, outline=OUTLINE, width=6)
        d.arc([134, 80, 184, 176], start=-55, end=55, fill=ACCENT, width=12)
        d.arc([148, 56, 214, 200], start=-55, end=55, fill=FG, width=12)
    elif name == "codex":
        d.rounded_rectangle([52, 42, 204, 214], radius=12, fill=RED_ACC, outline=OUTLINE, width=6)
        d.rectangle([52, 42, 84, 214], fill=ACCENT, outline=OUTLINE, width=5)
        d.rectangle([104, 78, 180, 126], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "court":
        # Palace gate / triple pillars
        d.polygon([(32, 92), (cx, 40), (224, 92)], fill=RED_ACC, outline=OUTLINE, width=6)
        d.rectangle([48, 92, 208, 114], fill=ACCENT, outline=OUTLINE, width=5)
        for xx in (66, 118, 170):
            d.rectangle([xx, 114, xx + 20, 192], fill=FG, outline=OUTLINE, width=4)
        d.rectangle([42, 192, 214, 214], fill=ACCENT, outline=OUTLINE, width=5)
    elif name == "map":
        d.polygon([(40, 62), (98, 46), (158, 66), (216, 46), (216, 194), (158, 210), (98, 190), (40, 210)], fill=FG, outline=OUTLINE, width=6)
        d.line([(98, 48), (98, 190)], fill=ACCENT, width=5)
        d.line([(158, 66), (158, 210)], fill=ACCENT, width=5)
        d.line([(66, 146), (118, 112), (186, 134)], fill=RED_ACC, width=10)
    elif name == "lock":
        d.arc([76, 40, 180, 146], start=180, end=360, fill=FG, width=20)
        d.rounded_rectangle([58, 108, 198, 212], radius=16, fill=ACCENT, outline=OUTLINE, width=6)
        d.ellipse([cx - 16, 138, cx + 16, 170], fill=OUTLINE)
        d.rectangle([cx - 7, 160, cx + 7, 190], fill=OUTLINE)
    elif name == "star":
        pts = []
        for i in range(10):
            ang = -math.pi / 2.0 + i * math.pi / 5.0
            rad = 94 if i % 2 == 0 else 42
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        d.polygon(pts, fill=FG_BRIGHT, outline=OUTLINE, width=6)
    elif name == "gift":
        d.rounded_rectangle([52, 92, 204, 208], radius=10, fill=RED_ACC, outline=OUTLINE, width=6)
        d.rounded_rectangle([42, 68, 214, 102], radius=8, fill=ACCENT, outline=OUTLINE, width=6)
        d.rectangle([114, 68, 142, 208], fill=FG_BRIGHT, outline=OUTLINE, width=4)
        d.ellipse([78, 36, 124, 72], fill=FG_BRIGHT, outline=OUTLINE, width=4)
        d.ellipse([132, 36, 178, 72], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "trophy":
        d.polygon([(68, 48), (188, 48), (170, 134), (cx, 156), (86, 134)], fill=FG_BRIGHT, outline=OUTLINE, width=6)
        d.arc([42, 56, 86, 114], start=90, end=270, fill=ACCENT, width=10)
        d.arc([170, 56, 214, 114], start=270, end=90, fill=ACCENT, width=10)
        d.rectangle([114, 152, 142, 192], fill=ACCENT, outline=OUTLINE, width=4)
        d.rectangle([76, 190, 180, 212], fill=ACCENT, outline=OUTLINE, width=5)
    elif name == "close":
        d.line([(66, 66), (190, 190)], fill=FG_BRIGHT, width=26)
        d.line([(190, 66), (66, 190)], fill=FG_BRIGHT, width=26)
    elif name == "back":
        d.polygon([(52, cy), (132, 54), (132, 98), (206, 98), (206, 158), (132, 158), (132, 202)], fill=FG_BRIGHT, outline=OUTLINE, width=6)
    elif name == "info":
        d.ellipse([40, 40, 216, 216], fill=ACCENT, outline=OUTLINE, width=6)
        d.ellipse([cx - 16, 66, cx + 16, 98], fill=FG_BRIGHT, outline=OUTLINE, width=4)
        d.rounded_rectangle([cx - 14, 112, cx + 14, 188], radius=8, fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "bag":
        d.polygon([(70, 88), (186, 88), (206, 208), (50, 208)], fill=ACCENT, outline=OUTLINE, width=6)
        d.arc([86, 42, 170, 114], start=180, end=360, fill=FG, width=14)
        d.rectangle([108, 114, 148, 144], fill=FG_BRIGHT, outline=OUTLINE, width=4)
    elif name == "market":
        d.polygon([(38, 102), (62, 52), (194, 52), (218, 102)], fill=RED_ACC, outline=OUTLINE, width=6)
        d.rectangle([52, 102, 204, 206], fill=FG, outline=OUTLINE, width=6)
        d.rectangle([94, 134, 162, 206], fill=ACCENT, outline=OUTLINE, width=5)
    elif name == "general":
        # Crested Dai Viet commander helmet silhouette
        d.polygon([(112, 34), (144, 34), (138, 72), (118, 72)], fill=RED_ACC, outline=OUTLINE, width=5)
        d.chord([64, 62, 192, 178], start=180, end=360, fill=FG_BRIGHT, outline=OUTLINE, width=6)
        d.rectangle([54, 114, 202, 136], fill=ACCENT, outline=OUTLINE, width=5)
        d.polygon([(64, 136), (92, 136), (104, 206), (72, 194)], fill=FG, outline=OUTLINE, width=5)
        d.polygon([(164, 136), (192, 136), (184, 194), (152, 206)], fill=FG, outline=OUTLINE, width=5)
        d.polygon([(112, 136), (144, 136), (136, 176), (120, 176)], fill=ACCENT, outline=OUTLINE, width=4)
        d.ellipse([cx - 10, 80, cx + 10, 100], fill=RED_ACC, outline=OUTLINE, width=4)

    return img.resize((64, 64), Image.Resampling.LANCZOS)


def generate_icon_atlas():
    cols, rows = 6, 7
    cell = 64
    atlas = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
    for idx, name in enumerate(ICON_NAMES):
        c = idx % cols
        r = idx // cols
        icon_img = draw_icon(name)
        atlas.paste(icon_img, (c * cell, r * cell))
        tres = f"""[gd_resource type="AtlasTexture" format=3]

[ext_resource type="Texture2D" path="res://assets_clean/daiviet/ui/ui_icons_atlas.png" id="1_atlas"]

[resource]
atlas = ExtResource("1_atlas")
region = Rect2({c * cell}, {r * cell}, {cell}, {cell})
"""
        (ICONS_DIR / f"ic_{name}.tres").write_text(tres, encoding="utf-8")
    atlas.save(UI_DIR / "ui_icons_atlas.png")


def generate_general_silhouette():
    w, h = 320, 420
    scale = 4
    sw, sh = w * scale, h * scale
    img = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = (58, 52, 42, 220)
    cx = sw // 2

    # Helmet crest & plume silhouette
    d.polygon([
        (cx - 28 * scale, 18 * scale),
        (cx + 18 * scale, 10 * scale),
        (cx + 34 * scale, 48 * scale),
        (cx - 18 * scale, 52 * scale),
    ], fill=col)
    # Helmet dome & brim
    d.chord([cx - 66 * scale, 40 * scale, cx + 66 * scale, 168 * scale], start=180, end=360, fill=col)
    d.ellipse([cx - 72 * scale, 96 * scale, cx + 72 * scale, 122 * scale], fill=col)
    # Head, jaw & cheek guards
    d.rounded_rectangle([cx - 54 * scale, 98 * scale, cx + 54 * scale, 206 * scale], radius=24 * scale, fill=col)
    # Neck & collar
    d.rectangle([cx - 42 * scale, 196 * scale, cx + 42 * scale, 248 * scale], fill=col)
    # Armored shoulders & torso tapering flush to bottom
    d.polygon([
        (cx - 46 * scale, 226 * scale),
        (cx - 126 * scale, 266 * scale),
        (cx - 150 * scale, sh),
        (cx + 150 * scale, sh),
        (cx + 126 * scale, 266 * scale),
        (cx + 46 * scale, 226 * scale),
    ], fill=col)
    # Shoulder pauldrons
    d.ellipse([cx - 146 * scale, 248 * scale, cx - 54 * scale, 354 * scale], fill=col)
    d.ellipse([cx + 54 * scale, 248 * scale, cx + 146 * scale, 354 * scale], fill=col)

    out = img.resize((w, h), Image.Resampling.LANCZOS)
    out.save(UI_DIR / "general_slot_silhouette.png")


if __name__ == "__main__":
    generate_all_styleboxes()
    generate_icon_atlas()
    generate_general_silhouette()
    print(f"Generated {len(list(STYLES_DIR.glob('*.tres')))} styles, {len(ICON_NAMES)} icons, and general silhouette.")
