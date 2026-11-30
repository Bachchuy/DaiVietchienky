#!/usr/bin/env python3
"""Offline GC Rome -> Godot 4.7 placeholder asset converter (P0-T2).

Reads raw BILE/XML/WebP/Audio assets from Great Conqueror: Rome and outputs
clean, snake_case Godot-ready textures, audio files, and a temporary build
manifest, then invokes Godot headless to generate native .tres resources
(SpriteFrames, AnimationLibrary, AtlasTexture, StyleBoxTexture, AudioStreamRandomizer).

No .bin/.xml/.json files are ever placed inside assets_placeholder/gc_rome/.
"""

from __future__ import annotations

import argparse
import json
import math
import pathlib
import shutil
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Tuple

from PIL import Image


CELL_W = 400
CELL_H = 360
ORIGIN_XY: Tuple[float, float] = (CELL_W * 0.5, CELL_H * 0.5)
MAX_FRAMES_PER_CLIP = 8
SHEET_COLS = 8

UNIT_SPECS: List[Tuple[str, str]] = [
    ("infantry_spearman", "辅助步兵 6"),
    ("infantry_swordsman", "剑士 6"),
    ("infantry_heavy", "重装步兵 6"),
    ("archer_bow", "弓箭手 6"),
    ("archer_crossbow", "弩兵"),
    ("cavalry_light", "轻骑兵 6"),
    ("cavalry_heavy", "铁甲骑兵"),
    ("cavalry_archer", "弓骑兵"),
    ("cavalry_elephant", "战象"),
    ("navy_light_boat", "战船"),
    ("navy_galley", "三列桨战船"),
    ("navy_heavy_ship", "五列桨战船"),
    ("siege_ballista", "弩炮"),
    ("siege_catapult", "投石车"),
]

TERRAIN_EXPORTS: List[Tuple[str, str]] = [
    ("hill_high_1", "H_1_10.png"),
    ("hill_high_2", "H_1_11.png"),
    ("hill_med_1", "M_1_6.png"),
    ("hill_med_2", "M_1_7.png"),
    ("rock_low_1", "L_1_1.png"),
    ("forest_1", "树1_10.png"),
    ("forest_2", "树2_10.png"),
    ("forest_3", "树3_10.png"),
    ("swamp_1", "沼泽1.png"),
    ("swamp_2", "沼泽2.png"),
    ("reef_1", "礁石1.png"),
    ("reef_2", "礁石2.png"),
    ("whirlpool_1", "漩涡1.png"),
    # Multi-hex ranges, peaks, escarpments, karst, foothills & woodland belts
    ("mountain_range_1", "H_1_12.png"),
    ("mountain_range_2", "H_2_12.png"),
    ("mountain_peak_2", "H_2_10.png"),
    ("mountain_cluster_2", "H_2_11.png"),
    ("mountain_lush_1", "H_4_10.png"),
    ("mountain_lush_2", "H_4_12.png"),
    ("karst_range_1", "H_3_12.png"),
    ("karst_peak_1", "H_3_11.png"),
    ("karst_peak_2", "H_5_11.png"),
    ("karst_range_2", "H_5_12.png"),
    ("hill_bowl_1", "M_1_8.png"),
    ("hill_bowl_2", "M_1_9.png"),
    ("escarpment_1", "M_2_7.png"),
    ("escarpment_2", "M_3_7.png"),
    ("escarpment_3", "M_5_9.png"),
    ("karst_outcrop_1", "M_3_9.png"),
    ("karst_outcrop_2", "M_5_8.png"),
    ("foothill_1", "L_1_4.png"),
    ("foothill_2", "L_1_5.png"),
    ("foothill_3", "L_2_4.png"),
    ("plateau_stone_1", "L_3_1.png"),
    ("plateau_stone_2", "L_5_4.png"),
    ("forest_belt_1", "树1_12.png"),
    ("forest_belt_2", "树2_12.png"),
    ("forest_belt_pine", "树3_12.png"),
    ("forest_belt_tropical", "树5_12.png"),
    ("forest_tropical_1", "树5_10.png"),
    ("forest_tropical_2", "树4_10.png"),
    ("grove_1", "树1_6.png"),
    ("grove_2", "树4_6.png"),
    ("grove_pine", "树3_6.png"),
    ("tuft_1", "树1_4.png"),
    ("tuft_tropical", "树5_5.png"),
    ("swamp_3", "沼泽3.png"),
    ("reef_3", "礁石5.png"),
    ("reef_4", "礁石6.png"),
    # Clean Biome 1 & 2 olive/moss greens
    ("hill_med_green_1", "M_2_6.png"),
    ("hill_med_green_2", "M_2_8.png"),
    ("hill_bowl_green_1", "M_2_9.png"),
    ("foothill_green_1", "L_2_1.png"),
    ("foothill_green_2", "L_2_5.png"),
    ("forest_canopy_1", "树1_11.png"),
    ("forest_canopy_2", "树2_11.png"),
    ("grove_green_1", "树2_6.png"),
    ("tree_single_1", "树1_1.png"),
    ("tree_single_2", "树1_2.png"),
    ("tree_single_3", "树1_3.png"),
    ("tuft_2", "树1_5.png"),
    ("tuft_3", "树2_4.png"),
    ("tuft_4", "树2_5.png"),
    ("grove_3", "树1_7.png"),
    ("grove_4", "树1_8.png"),
    ("grove_5", "树2_7.png"),
    ("grove_6", "树2_8.png"),
    ("forest_tall_1", "树1_9.png"),
    ("forest_tall_2", "树2_9.png"),
]

STYLEBOX_SPECS: List[Tuple[str, str, str, int]] = [
    ("panel_modal", "ui_atlas_1.webp", "win_background.png", 24),
    ("panel_hud", "ui_atlas_1.webp", "unit_bg_model.png", 14),
    ("panel_unit_info", "ui_atlas_1.webp", "unit_bg_info.png", 20),
    ("button_primary", "ui_atlas_3.webp", "ginfo_btn_long.png", 16),
    ("button_action", "ui_atlas_3.webp", "btn_brown.png", 16),
]

PORTRAIT_CHOICES: List[str] = [
    "Chen.webp",
    "Wei.webp",
    "Huo.webp",
    "Li.webp",
    "Pacorus.webp",
    "Surena.webp",
    "Orodes.webp",
    "Phraates.webp",
    "Mithridates.webp",
    "Tigranes.webp",
    "Hannibal.webp",
    "Scipio.webp",
]

AUDIO_FILES: List[Tuple[str, str]] = [
    ("bgm.mp3", "bgm_battle.mp3"),
    ("victory.wav", "sfx_victory.wav"),
    ("defeat.wav", "sfx_defeat.wav"),
    ("sfx_knife1.wav", "sfx_sword_1.wav"),
    ("sfx_knife2.wav", "sfx_sword_2.wav"),
    ("sfx_knife3.wav", "sfx_sword_3.wav"),
    ("sfx_lancer1.wav", "sfx_spear_1.wav"),
    ("sfx_lancer2.wav", "sfx_spear_2.wav"),
    ("sfx_lancer3.wav", "sfx_spear_3.wav"),
    ("sfx_archery.wav", "sfx_bow_1.wav"),
    ("sfx_archery2.wav", "sfx_bow_2.wav"),
    ("sfx_archery3.wav", "sfx_bow_3.wav"),
    ("sfx_leg.wav", "sfx_infantry_move.wav"),
    ("sfx_cavalrymove.wav", "sfx_cavalry_move.wav"),
    ("sfx_naval.wav", "sfx_naval_move.wav"),
    ("sfx_shiphit.wav", "sfx_ship_hit.wav"),
    ("sfx_rockmachine.wav", "sfx_siege_fire.wav"),
    ("sfx_burn.wav", "sfx_fire_burn.wav"),
    ("sfx_horn.wav", "sfx_horn.wav"),
    ("sfx_click.wav", "sfx_ui_click.wav"),
    ("sfx_cancel.wav", "sfx_ui_cancel.wav"),
    ("sfx_build.wav", "sfx_build.wav"),
    ("sfx_occupy.wav", "sfx_occupy.wav"),
    ("sfx_up.wav", "sfx_morale_up.wav"),
    ("sfx_down.wav", "sfx_morale_down.wav"),
    ("sfx_chaos.wav", "sfx_chaos.wav"),
    ("sfx_lvup.wav", "sfx_level_up.wav"),
]

AUDIO_RANDOMIZERS: List[Tuple[str, List[str], float]] = [
    ("sfx_melee_sword_rand", ["sfx_sword_1.wav", "sfx_sword_2.wav", "sfx_sword_3.wav"], 1.08),
    ("sfx_melee_spear_rand", ["sfx_spear_1.wav", "sfx_spear_2.wav", "sfx_spear_3.wav"], 1.08),
    ("sfx_ranged_bow_rand", ["sfx_bow_1.wav", "sfx_bow_2.wav", "sfx_bow_3.wav"], 1.08),
]


@dataclass
class Track:
    bele_index: int
    element_index: int


@dataclass
class Frame:
    slot: int
    tracks: List[Track] = field(default_factory=list)


@dataclass
class Channel:
    frames: List[Frame] = field(default_factory=list)


@dataclass
class Element:
    index: int
    name: str
    pos: Tuple[float, float]
    has_texture: bool
    is_colour: bool
    frame_count: int
    channel_count: int
    channels: List[Channel] = field(default_factory=list)


@dataclass
class Keyframe:
    # Column vectors + origin matching Godot Transform2D(x_axis, y_axis, origin)
    xx: float
    xy: float
    yx: float
    yy: float
    ox: float
    oy: float
    color: Tuple[float, float, float, float]


@dataclass
class BileData:
    version: int
    fps: float
    elements: List[Element]
    keyframes: List[Keyframe]
    el_map: Dict[str, Element]


def mat_mul(a: Tuple[float, ...], b: Tuple[float, ...]) -> Tuple[float, ...]:
    """Multiply two 2x3 affine matrices represented as (m00, m01, m02, m10, m11, m12)."""
    return (
        a[0] * b[0] + a[1] * b[3],
        a[0] * b[1] + a[1] * b[4],
        a[0] * b[2] + a[1] * b[5] + a[2],
        a[3] * b[0] + a[4] * b[3],
        a[3] * b[1] + a[4] * b[4],
        a[3] * b[2] + a[4] * b[5] + a[5],
    )


def mat_inv(m: Tuple[float, ...]) -> Optional[Tuple[float, ...]]:
    a, b, c, d, e, f = m
    det = a * e - b * d
    if abs(det) < 1e-6:
        return None
    inv_det = 1.0 / det
    ia = e * inv_det
    ib = -b * inv_det
    id_ = -d * inv_det
    ie = a * inv_det
    ic = -(ia * c + ib * f)
    if_ = -(id_ * c + ie * f)
    return (ia, ib, ic, id_, ie, if_)


def apply_mat(m: Tuple[float, ...], x: float, y: float) -> Tuple[float, float]:
    return (m[0] * x + m[1] * y + m[2], m[3] * x + m[4] * y + m[5])


def parse_xml_atlas(xml_path: pathlib.Path) -> Dict[str, Tuple[int, int, int, int, int, int]]:
    text = xml_path.read_text(encoding="utf-8-sig")
    root = ET.fromstring(f"<Root>{text}</Root>")
    rects: Dict[str, Tuple[int, int, int, int, int, int]] = {}
    for el in root.findall(".//Image"):
        name = el.attrib["name"]
        rects[name] = (
            int(float(el.attrib["x"])),
            int(float(el.attrib["y"])),
            int(float(el.attrib["w"])),
            int(float(el.attrib["h"])),
            int(float(el.attrib.get("refx", "0"))),
            int(float(el.attrib.get("refy", "0"))),
        )
    return rects


def resolve_atlas_rect(
    rects: Dict[str, Tuple[int, int, int, int, int, int]], name: str
) -> Optional[Tuple[int, int, int, int, int, int]]:
    if name in rects:
        return rects[name]
    if f"{name}.png" in rects:
        return rects[f"{name}.png"]
    if name.endswith(".png") and name[:-4] in rects:
        return rects[name[:-4]]
    return None


def parse_bile_bin(bin_path: pathlib.Path) -> BileData:
    data = bin_path.read_bytes()
    if len(data) < 20 or data[:4] != b"BILE":
        raise ValueError(f"Invalid BILE file: {bin_path}")
    version = struct.unpack_from("<I", data, 4)[0]
    if version not in (3, 4):
        raise ValueError(f"Unsupported BILE version {version} in {bin_path}")
    first_sec, sec_count = struct.unpack_from("<HH", data, 12)
    fps = struct.unpack_from("<f", data, 16)[0]

    secs: Dict[str, Tuple[int, int, int]] = {}
    off = first_sec
    for _ in range(sec_count):
        tag = data[off : off + 4].decode("ascii")
        size, count = struct.unpack_from("<II", data, off + 4)
        data_off = off + (12 if tag == "BRTS" else 16)
        secs[tag] = (size, count, data_off)
        off += size

    keyframes: List[Keyframe] = []
    _, bele_count, bele_off = secs["BELE"]
    for i in range(bele_count):
        r = bele_off + i * 44
        xx, xy, yx, yy, ox, oy = struct.unpack_from("<6f", data, r)
        if version == 3:
            alpha = max(0.0, min(1.0, struct.unpack_from("<f", data, r + 24)[0]))
            col = (1.0, 1.0, 1.0, alpha)
        else:
            argb = struct.unpack_from("<I", data, r + 24)[0]
            col = (
                ((argb >> 16) & 0xFF) / 255.0,
                ((argb >> 8) & 0xFF) / 255.0,
                (argb & 0xFF) / 255.0,
                ((argb >> 24) & 0xFF) / 255.0,
            )
        keyframes.append(Keyframe(xx, xy, yx, yy, ox, oy, col))

    brts_size, _, brts_off = secs.get("BRTS", (0, 0, 0))
    brts_buf = data[brts_off : brts_off + max(0, brts_size - 12)]

    def read_cstr(start: int) -> str:
        end = brts_buf.find(b"\x00", start)
        if end < 0:
            end = len(brts_buf)
        return brts_buf[start:end].decode("utf-8", errors="replace")

    elements: List[Element] = []
    _, bmti_count, bmti_off = secs["BMTI"]
    for i in range(bmti_count):
        r = bmti_off + i * 56
        idx, name_off = struct.unpack_from("<II", data, r)
        px, py = struct.unpack_from("<ff", data, r + 8)
        has_tex = struct.unpack_from("<I", data, r + 0x18)[0] != 0
        frame_count, ch_count = struct.unpack_from("<II", data, r + 0x1C)
        name = read_cstr(name_off)
        is_col = ("colour" in name) or ("color" in name)
        elements.append(Element(idx, name, (px, py), has_tex, is_col, frame_count, ch_count))

    byal_off = secs["BYAL"][2]
    bmrf_off = secs["BMRF"][2]
    bxdi_off = secs["BXDI"][2]
    p_byal = p_bmrf = p_bxdi = 0
    for el in elements:
        for _ in range(el.channel_count):
            ch = Channel()
            fc = struct.unpack_from("<I", data, byal_off + p_byal * 8)[0]
            for _k in range(fc):
                slot, tc = struct.unpack_from("<HH", data, bmrf_off + p_bmrf * 8)
                fr = Frame(slot)
                for _t in range(tc):
                    bele_idx, elem_idx = struct.unpack_from("<Ii", data, bxdi_off + p_bxdi * 8)
                    fr.tracks.append(Track(bele_idx, elem_idx))
                    p_bxdi += 1
                ch.frames.append(fr)
                p_bmrf += 1
            el.channels.append(ch)
            p_byal += 1

    el_map = {el.name: el for el in elements if not el.has_texture and el.name}
    return BileData(version, fps, elements, keyframes, el_map)


def active_frame(ch: Channel, t: float) -> Optional[Frame]:
    for fr in reversed(ch.frames):
        if fr.slot <= t:
            return fr
    return None


def collect_draw_items(
    bile: BileData,
    rects: Dict[str, Tuple[int, int, int, int, int, int]],
    el: Element,
    t: float,
    parent_mat: Tuple[float, ...],
    parent_col: Tuple[float, float, float, float],
    items: List[Tuple[Tuple[float, ...], Tuple[int, int, int, int], Tuple[float, float], Tuple[float, float, float, float]]],
    depth: int = 0,
) -> None:
    if depth > 24:
        return
    if el.has_texture:
        rect = resolve_atlas_rect(rects, el.name)
        if rect and rect[2] > 0 and rect[3] > 0:
            x, y, w, h, rx, ry = rect
            pivot = (el.pos[0] - rx, el.pos[1] - ry)
            items.append((parent_mat, (x, y, w, h), pivot, parent_col))
        return

    for ch in reversed(el.channels):
        fr = active_frame(ch, t)
        if fr is None:
            continue
        for tr in fr.tracks:
            if tr.element_index < 0 or tr.element_index >= len(bile.elements):
                continue
            if tr.bele_index < 0 or tr.bele_index >= len(bile.keyframes):
                continue
            kf = bile.keyframes[tr.bele_index]
            child_mat = (kf.xx, kf.yx, kf.ox, kf.xy, kf.yy, kf.oy)
            xf = mat_mul(parent_mat, child_mat)
            col = (
                parent_col[0] * kf.color[0],
                parent_col[1] * kf.color[1],
                parent_col[2] * kf.color[2],
                parent_col[3] * kf.color[3],
            )
            sub = bile.elements[tr.element_index]
            if sub.has_texture:
                rect = resolve_atlas_rect(rects, sub.name)
                if rect and rect[2] > 0 and rect[3] > 0:
                    x, y, w, h, rx, ry = rect
                    pivot = (sub.pos[0] - rx, sub.pos[1] - ry)
                    items.append((xf, (x, y, w, h), pivot, col))
            else:
                collect_draw_items(bile, rects, sub, t, xf, col, items, depth + 1)


def tint_image(img: Image.Image, col: Tuple[float, float, float, float]) -> Image.Image:
    if all(abs(c - 1.0) < 1e-3 for c in col):
        return img
    r, g, b, a = img.split()
    channels = []
    for ch, factor in zip((r, g, b, a), col):
        f = max(0.0, min(1.0, factor))
        if abs(f - 1.0) < 1e-3:
            channels.append(ch)
        else:
            lut = [int(round(i * f)) for i in range(256)]
            channels.append(ch.point(lut))
    return Image.merge("RGBA", channels)


def sample_indices(frame_count: int, max_samples: int = MAX_FRAMES_PER_CLIP) -> List[int]:
    fc = max(1, frame_count)
    if fc <= max_samples:
        return list(range(fc))
    return [int(round(i * (fc - 1) / (max_samples - 1))) for i in range(max_samples)]


def render_clip_items(
    bile: BileData,
    rects: Dict[str, Tuple[int, int, int, int, int, int]],
    el: Element,
) -> List[List[Tuple[Tuple[float, ...], Tuple[int, int, int, int], Tuple[float, float], Tuple[float, float, float, float]]]]:
    ident = (1.0, 0.0, 0.0, 0.0, 1.0, 0.0)
    frames_items = []
    for t in sample_indices(el.frame_count):
        items: List[Tuple[Tuple[float, ...], Tuple[int, int, int, int], Tuple[float, float], Tuple[float, float, float, float]]] = []
        collect_draw_items(bile, rects, el, float(t), ident, (1.0, 1.0, 1.0, 1.0), items)
        frames_items.append(items)
    return frames_items


def rasterize_items(
    atlas_img: Image.Image,
    crop_cache: Dict[Tuple[int, int, int, int], Image.Image],
    items: List[Tuple[Tuple[float, ...], Tuple[int, int, int, int], Tuple[float, float], Tuple[float, float, float, float]]],
    scale: float,
    origin_xy: Tuple[float, float],
    dx_offset: float = 0.0,
    alpha_mul: float = 1.0,
) -> Image.Image:
    canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    canvas_mat = (scale, 0.0, origin_xy[0] + dx_offset, 0.0, scale, origin_xy[1])
    for xf, region, pivot, col in items:
        effective_col = (col[0], col[1], col[2], col[3] * alpha_mul)
        if effective_col[3] <= 0.01:
            continue
        x, y, w, h = region
        part = crop_cache.get(region)
        if part is None:
            part = atlas_img.crop((x, y, x + w, y + h))
            crop_cache[region] = part
        part_tinted = tint_image(part, effective_col)
        pivot_mat = (1.0, 0.0, pivot[0], 0.0, 1.0, pivot[1])
        fwd = mat_mul(canvas_mat, mat_mul(xf, pivot_mat))
        inv = mat_inv(fwd)
        if inv is None:
            continue
        warped = part_tinted.transform(
            (CELL_W, CELL_H),
            Image.Transform.AFFINE,
            inv,
            resample=Image.Resampling.BICUBIC,
        )
        canvas = Image.alpha_composite(canvas, warped)
    return canvas


def export_units(src: pathlib.Path, out_root: pathlib.Path) -> Dict[str, dict]:
    units_dir = out_root / "units"
    units_dir.mkdir(parents=True, exist_ok=True)
    motion_index: Dict[str, dict] = json.loads(
        (src / "data" / "unit_motion_index.json").read_text(encoding="utf-8")
    )

    bile_cache: Dict[str, Tuple[BileData, Dict[str, Tuple[int, int, int, int, int, int]], Image.Image, Dict[Tuple[int, int, int, int], Image.Image]]] = {}
    for res_name in ("unit_infantry", "unit_cavalry", "unit_navy"):
        bile = parse_bile_bin(src / "bile" / f"{res_name}.bin")
        rects = parse_xml_atlas(src / "bile" / f"{res_name}.xml")
        img = Image.open(src / "bile" / f"{res_name}.webp").convert("RGBA")
        bile_cache[res_name] = (bile, rects, img, {})

    units_manifest: Dict[str, dict] = {}
    state_map = [
        ("idle", "standby", True, 10.0),
        ("move", "move", True, 10.0),
        ("attack", "attack", False, 12.0),
        ("hurt", "hurt", False, 12.0),
        ("die", "die", False, 12.0),
    ]

    for slug, unit_key in UNIT_SPECS:
        entry = motion_index[unit_key]
        res_name = entry["res"]
        bile, rects, atlas_img, crop_cache = bile_cache[res_name]
        motions = entry["motions"]

        raw_clips: Dict[str, List[List[tuple]]] = {}
        for anim_name, src_key, _loop, _fps in state_map:
            clip_list = motions.get(src_key, [])
            el = None
            for cand in clip_list:
                el = bile.el_map.get(cand["name"])
                if el is not None:
                    break
            if el is not None:
                raw_clips[anim_name] = render_clip_items(bile, rects, el)

        if "idle" not in raw_clips:
            raise RuntimeError(f"Unit '{unit_key}' ({slug}) missing standby/idle element")

        scale = float(entry.get("scale", 1.0))
        origin_xy = ORIGIN_XY
        rendered_anims: Dict[str, List[Image.Image]] = {}
        for anim_name in raw_clips:
            rendered_anims[anim_name] = [
                rasterize_items(atlas_img, crop_cache, items, scale, origin_xy)
                for items in raw_clips[anim_name]
            ]

        if "move" not in rendered_anims:
            rendered_anims["move"] = [img.copy() for img in rendered_anims["idle"][:4]]
        if "hurt" not in rendered_anims:
            base_items = raw_clips["idle"][0]
            rendered_anims["hurt"] = [
                rasterize_items(atlas_img, crop_cache, base_items, scale, origin_xy, dx_offset=dx)
                for dx in (-4.0, 4.0, -2.0, 0.0)
            ]
        if "die" not in rendered_anims:
            base_items = raw_clips.get("hurt", raw_clips["idle"])[-1]
            rendered_anims["die"] = [
                rasterize_items(atlas_img, crop_cache, base_items, scale, origin_xy, alpha_mul=a)
                for a in (1.0, 0.65, 0.35, 0.12)
            ]

        all_frames: List[Image.Image] = []
        anim_meta: Dict[str, dict] = {}
        for anim_name, _src_key, loop, out_fps in state_map:
            frames = rendered_anims[anim_name]
            non_empty = any(fr.getbbox() is not None for fr in frames)
            if not non_empty:
                raise RuntimeError(f"Empty rendered frames for {slug}.{anim_name}")
            indices = list(range(len(all_frames), len(all_frames) + len(frames)))
            all_frames.extend(frames)
            anim_meta[anim_name] = {
                "loop": loop,
                "fps": out_fps,
                "frames": [
                    {
                        "x": (idx % SHEET_COLS) * CELL_W,
                        "y": (idx // SHEET_COLS) * CELL_H,
                        "w": CELL_W,
                        "h": CELL_H,
                    }
                    for idx in indices
                ],
            }

        rows = max(1, math.ceil(len(all_frames) / SHEET_COLS))
        sheet = Image.new("RGBA", (SHEET_COLS * CELL_W, rows * CELL_H), (0, 0, 0, 0))
        for idx, fr in enumerate(all_frames):
            col_i = idx % SHEET_COLS
            row_i = idx // SHEET_COLS
            sheet.paste(fr, (col_i * CELL_W, row_i * CELL_H))

        sheet_rel = f"units/{slug}_sheet.webp"
        sheet.save(out_root / sheet_rel, format="WEBP", lossless=True)
        units_manifest[slug] = {
            "sheet": f"res://assets_placeholder/gc_rome/{sheet_rel}",
            "frames_tres": f"res://assets_placeholder/gc_rome/units/{slug}_frames.tres",
            "anims": anim_meta,
        }
        print(f"  [unit] {slug}: {len(all_frames)} frames -> {sheet_rel}")

    return units_manifest


def crop_padded(
    img: Image.Image,
    rect: Tuple[int, int, int, int, int, int],
    pad: int = 4,
) -> Image.Image:
    x, y, w, h, _, _ = rect
    crop = img.crop((x, y, x + w, y + h))
    out = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    out.alpha_composite(crop, (pad, pad))
    return out


def render_building_composite(
    raw_els: List[dict],
    bld_img: Image.Image,
    bld_rects: Dict[str, Tuple[int, int, int, int, int, int]],
    pivots: Dict[str, List[float]],
    pad: int = 4,
) -> Image.Image:
    canvas_size = 480
    cx = canvas_size * 0.5
    cy = canvas_size * 0.5
    indexed = []
    for i, el in enumerate(raw_els):
        entry = dict(el)
        entry["_ord"] = i
        indexed.append(entry)
    indexed.sort(key=lambda a: (-int(a.get("layer", 0)), int(a["_ord"])))

    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    for el in indexed:
        sp_name = str(el.get("name", ""))
        rect = resolve_atlas_rect(bld_rects, sp_name)
        if not rect or rect[2] <= 0 or rect[3] <= 0:
            continue
        x, y, w, h, _, _ = rect
        crop = bld_img.crop((x, y, x + w, y + h))
        pv = pivots.get(sp_name, [0.0, 0.0])
        pvx, pvy = float(pv[0]), float(pv[1])
        if pvx == 0.0 and pvy == 0.0:
            pvx = w * 0.5
            pvy = h * 0.5
        else:
            pvx *= 2.0
            pvy *= 2.0
        dx = int(round(cx + float(el.get("tx", 0.0)) * 2.0 - pvx))
        dy = int(round(cy + float(el.get("ty", 0.0)) * 2.0 - pvy))
        canvas.alpha_composite(crop, (dx, dy))

    bb = canvas.getbbox()
    if bb is None:
        raise RuntimeError("Empty building composite")
    cropped = canvas.crop(bb)
    out = Image.new("RGBA", (cropped.width + 2 * pad, cropped.height + 2 * pad), (0, 0, 0, 0))
    out.alpha_composite(cropped, (pad, pad))
    return out


def pack_rgba_atlas(
    sprites: List[Tuple[str, Image.Image]],
    out_atlas_path: pathlib.Path,
    atlas_res_path: str,
    spacing: int = 4,
    max_width: int = 1024,
) -> List[dict]:
    cur_x = spacing
    cur_y = spacing
    row_h = 0
    placed: List[Tuple[str, Image.Image, int, int]] = []
    sheet_w = 0
    for name, im in sprites:
        w, h = im.size
        if cur_x + w + spacing > max_width and cur_x > spacing:
            cur_x = spacing
            cur_y += row_h + spacing
            row_h = 0
        placed.append((name, im, cur_x, cur_y))
        sheet_w = max(sheet_w, cur_x + w + spacing)
        cur_x += w + spacing
        row_h = max(row_h, h)
    sheet_h = cur_y + row_h + spacing
    sheet = Image.new("RGBA", (max(1, sheet_w), max(1, sheet_h)), (0, 0, 0, 0))
    entries: List[dict] = []
    for name, im, px, py in placed:
        sheet.alpha_composite(im, (px, py))
        entries.append({
            "atlas": atlas_res_path,
            "out": f"res://assets_placeholder/gc_rome/facilities/{name}.tres",
            "rect": [px, py, im.width, im.height],
        })
    sheet.save(out_atlas_path, format="WEBP", lossless=True)
    return entries


def build_district_elements(raw_list: List[dict], center_sprite_name: str) -> List[dict]:
    out_list: List[dict] = []
    center_sprite = {"name": center_sprite_name, "tx": 0.0, "ty": 0.0, "layer": 1}
    inserted = False
    prev_layer = 2
    for el in raw_list:
        cur_layer = int(el.get("layer", 0))
        if not inserted and cur_layer == 0 and prev_layer == 1:
            out_list.append(center_sprite)
            inserted = True
        out_list.append(el)
        prev_layer = cur_layer
    if not inserted:
        out_list.append(center_sprite)
    return out_list


def export_terrain_atlases(src: pathlib.Path, out_root: pathlib.Path) -> List[dict]:
    atlases: List[dict] = []
    terrain_dir = out_root / "terrain"
    terrain_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src / "sprites" / "terrain_hd.webp", terrain_dir / "terrain_atlas.webp")
    shutil.copy2(src / "sprites" / "fog.webp", terrain_dir / "fog_overlay.webp")
    terrain_rects = parse_xml_atlas(src / "sprites" / "terrain_hd.xml")
    for out_name, xml_key in TERRAIN_EXPORTS:
        x, y, w, h, _, _ = terrain_rects[xml_key]
        atlases.append({
            "atlas": "res://assets_placeholder/gc_rome/terrain/terrain_atlas.webp",
            "out": f"res://assets_placeholder/gc_rome/terrain/{out_name}.tres",
            "rect": [x, y, w, h],
        })
    return atlases


def export_atlases(src: pathlib.Path, out_root: pathlib.Path) -> Tuple[List[dict], List[dict]]:
    atlases: List[dict] = export_terrain_atlases(src, out_root)

    # Facilities (composited transparent isometric map buildings + forts)
    fac_dir = out_root / "facilities"
    fac_dir.mkdir(parents=True, exist_ok=True)
    for stale_stem in ("cities_atlas", "forts_atlas", "buildings_atlas"):
        for suffix in (".webp", ".webp.import"):
            stale_p = fac_dir / f"{stale_stem}{suffix}"
            if stale_p.exists():
                stale_p.unlink()

    bld_img = Image.open(src / "sprites" / "buildings_hd.webp").convert("RGBA")
    bld_rects = parse_xml_atlas(src / "sprites" / "buildings_hd.xml")
    br_img = Image.open(src / "sprites" / "battleres_hd.webp").convert("RGBA")
    br_rects = parse_xml_atlas(src / "sprites" / "battleres_hd.xml")
    building_elements: Dict[str, List[dict]] = json.loads(
        (src / "data" / "building_elements.json").read_text(encoding="utf-8")
    )
    building_pivots: Dict[str, List[float]] = json.loads(
        (src / "data" / "building_pivots.json").read_text(encoding="utf-8")
    )

    camp_ea_raw = building_elements.get("6-1-1", [])
    camp_ea_els = build_district_elements(camp_ea_raw, "b_t5.png") if camp_ea_raw else [
        {"name": "b_t5.png", "tx": 0.0, "ty": 0.0, "layer": 1}
    ]

    facility_sprites: List[Tuple[str, Image.Image]] = [
        ("city_tier_1", render_building_composite(building_elements["6-city1"], bld_img, bld_rects, building_pivots)),
        ("city_tier_2", render_building_composite(building_elements["6-city2"], bld_img, bld_rects, building_pivots)),
        ("city_tier_3", render_building_composite(building_elements["6-city3"], bld_img, bld_rects, building_pivots)),
        ("city_tier_4", render_building_composite(building_elements["6-city4"], bld_img, bld_rects, building_pivots)),
        ("city_landmark", crop_padded(bld_img, bld_rects["b_196.png"])),
        ("camp_east_asian", render_building_composite(camp_ea_els, bld_img, bld_rects, building_pivots)),
        ("camp_nomad", render_building_composite(building_elements["7-city1"], bld_img, bld_rects, building_pivots)),
        ("fort_tier_1", crop_padded(br_img, br_rects["facility_fench.png"])),
        ("fort_tier_2", crop_padded(br_img, br_rects["facility_trench.png"])),
        ("fort_tier_3", crop_padded(br_img, br_rects["facility_wall.png"])),
        ("dock_ship_1", crop_padded(bld_img, bld_rects["b_s1_t7.png"])),
        ("facility_farm", crop_padded(bld_img, bld_rects["b_171_1.png"])),
        ("facility_market", crop_padded(bld_img, bld_rects["b_t2.png"])),
        ("facility_mine", crop_padded(bld_img, bld_rects["b_173.png"])),
        ("facility_academy", crop_padded(bld_img, bld_rects["b_t3.png"])),
    ]
    atlases.extend(
        pack_rgba_atlas(
            facility_sprites,
            fac_dir / "facilities_atlas.webp",
            "res://assets_placeholder/gc_rome/facilities/facilities_atlas.webp",
        )
    )

    # UI Atlases + Icons
    ui_dir = out_root / "ui"
    ui_dir.mkdir(parents=True, exist_ok=True)
    ui_copies = [
        ("image_ui_hd", "ui_atlas_1"),
        ("image_ui_hd2", "ui_atlas_2"),
        ("image_ui_hd3", "ui_atlas_3"),
        ("image_skill_hd", "skill_icons_atlas"),
        ("image_tactics_hd", "tactic_cards_atlas"),
        ("image_features_hd", "status_icons_atlas"),
    ]
    ui_xml_cache: Dict[str, Dict[str, Tuple[int, int, int, int, int, int]]] = {}
    for src_stem, dst_stem in ui_copies:
        shutil.copy2(src / "sprites" / f"{src_stem}.webp", ui_dir / f"{dst_stem}.webp")
        ui_xml_cache[f"{dst_stem}.webp"] = parse_xml_atlas(src / "sprites" / f"{src_stem}.xml")

    for idx in range(1, 9):
        x, y, w, h, _, _ = ui_xml_cache["skill_icons_atlas.webp"][f"Skill_{idx}.png"]
        atlases.append({
            "atlas": "res://assets_placeholder/gc_rome/ui/skill_icons_atlas.webp",
            "out": f"res://assets_placeholder/gc_rome/ui/skill_{idx:02d}.tres",
            "rect": [x, y, w, h],
        })
        fx, fy, fw, fh, _, _ = ui_xml_cache["status_icons_atlas.webp"][f"Feature_{idx}.png"]
        atlases.append({
            "atlas": "res://assets_placeholder/gc_rome/ui/status_icons_atlas.webp",
            "out": f"res://assets_placeholder/gc_rome/ui/status_{idx:02d}.tres",
            "rect": [fx, fy, fw, fh],
        })
    for idx in range(1, 7):
        x, y, w, h, _, _ = ui_xml_cache["tactic_cards_atlas.webp"][f"Card_{idx}.png"]
        atlases.append({
            "atlas": "res://assets_placeholder/gc_rome/ui/tactic_cards_atlas.webp",
            "out": f"res://assets_placeholder/gc_rome/ui/tactic_{idx:02d}.tres",
            "rect": [x, y, w, h],
        })

    styleboxes: List[dict] = []
    for sb_name, atlas_file, xml_key, margin in STYLEBOX_SPECS:
        x, y, w, h, _, _ = ui_xml_cache[atlas_file][xml_key]
        styleboxes.append({
            "atlas": f"res://assets_placeholder/gc_rome/ui/{atlas_file}",
            "out": f"res://assets_placeholder/gc_rome/ui/{sb_name}.tres",
            "rect": [x, y, w, h],
            "margin": margin,
        })

    return atlases, styleboxes


def export_portraits_and_audio(src: pathlib.Path, out_root: pathlib.Path) -> List[dict]:
    port_dir = out_root / "portraits"
    port_dir.mkdir(parents=True, exist_ok=True)
    for idx, src_name in enumerate(PORTRAIT_CHOICES, start=1):
        shutil.copy2(src / "portraits" / src_name, port_dir / f"portrait_{idx:02d}.webp")

    audio_dir = out_root / "audio"
    audio_dir.mkdir(parents=True, exist_ok=True)
    for src_name, dst_name in AUDIO_FILES:
        shutil.copy2(src / "audio" / src_name, audio_dir / dst_name)

    randomizers = [
        {
            "out": f"res://assets_placeholder/gc_rome/audio/{name}.tres",
            "streams": [f"res://assets_placeholder/gc_rome/audio/{s}" for s in streams],
            "random_pitch": pitch,
        }
        for name, streams, pitch in AUDIO_RANDOMIZERS
    ]
    return randomizers


def run_godot(repo_root: pathlib.Path, args: List[str]) -> None:
    godot_cmd = repo_root / "godot.cmd"
    cmd = ["cmd.exe", "/c", str(godot_cmd), *args]
    res = subprocess.run(cmd, cwd=repo_root)
    if res.returncode != 0:
        raise RuntimeError(f"Godot command failed ({res.returncode}): {' '.join(args)}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Convert GC Rome assets into Godot placeholders.")
    parser.add_argument(
        "--source",
        default=r"D:\code\great-conqueror-rome\rome_godot_game\assets",
        help="Path to GC Rome assets directory",
    )
    parser.add_argument(
        "--output",
        default="assets_placeholder/gc_rome",
        help="Destination relative to repo root",
    )
    parser.add_argument("--skip-godot", action="store_true", help="Only generate textures/audio/manifest")
    parser.add_argument("--terrain-only", action="store_true", help="Only regenerate terrain AtlasTexture resources")
    args = parser.parse_args()

    repo_root = pathlib.Path(__file__).resolve().parent.parent
    src = pathlib.Path(args.source)
    out_root = (repo_root / args.output).resolve()
    manifest_path = repo_root / "tools" / "_build_placeholder_manifest.json"

    if not src.exists():
        print(f"ERROR: Source assets folder not found: {src}", file=sys.stderr)
        return 1

    print(f"Converting GC Rome placeholders from {src} -> {out_root}")
    if args.terrain_only:
        atlases = export_terrain_atlases(src, out_root)
        manifest = {
            "units": {},
            "atlases": atlases,
            "styleboxes": [],
            "randomizers": [],
            "common_anims_out": "",
        }
    else:
        units_manifest = export_units(src, out_root)
        atlases, styleboxes = export_atlases(src, out_root)
        randomizers = export_portraits_and_audio(src, out_root)
        manifest = {
            "units": units_manifest,
            "atlases": atlases,
            "styleboxes": styleboxes,
            "randomizers": randomizers,
            "common_anims_out": "res://assets_placeholder/gc_rome/units/unit_common_anims.tres",
        }
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    if not args.skip_godot:
        try:
            run_godot(repo_root, ["--headless", "--editor", "--quit"])
            run_godot(repo_root, ["--headless", "--script", "res://tools/build_placeholder_tres.gd"])
            run_godot(repo_root, ["--headless", "--editor", "--quit"])
        finally:
            if manifest_path.exists():
                manifest_path.unlink()

    print("Placeholder asset conversion completed successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
