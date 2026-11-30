#!/usr/bin/env python3
"""Fetch & convert public Vietnam hex map data from sycu8/vnciv (MIT) into tools/_build_vnciv_map_manifest.json."""

from __future__ import annotations

import json
import math
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE_DIR = ROOT / "tools" / "_cache"
MANIFEST_PATH = ROOT / "tools" / "_build_vnciv_map_manifest.json"

WORLD_URL = "https://raw.githubusercontent.com/sycu8/vnciv/main/web/data/world.json"
CITIES_URL = "https://raw.githubusercontent.com/sycu8/vnciv/main/web/data/cities.json"

# BattleMapState.TerrainType enum mapping
TERRAIN_PLAINS = 0
TERRAIN_FOREST = 1
TERRAIN_HILLS = 2
TERRAIN_SWAMP = 3
TERRAIN_SHALLOW_RIVER = 4
TERRAIN_DEEP_WATER = 5
TERRAIN_HIGH_MOUNTAIN = 9

# WorldMapDef.Landform enum mapping
LF_WATER = 0
LF_ALLUVIAL_PLAIN = 1
LF_WETLAND_MANGROVE = 2
LF_BAMBOO_WOODLAND = 3
LF_MIDLAND_BOWL_HILL = 4
LF_VALLEY_CORRIDOR = 5
LF_PLATEAU_TOP = 6
LF_PLATEAU_ESCARPMENT = 7
LF_KARST_LIMESTONE = 8
LF_MOUNTAIN_SLOPE = 9
LF_MOUNTAIN_RIDGE = 10

KARST_ZONES = (
    (41, 52, 45, 55),  # Ninh Binh - Hoa Lu - Tam Diep
    (50, 62, 22, 33),  # Bac Son - Chi Lang
    (59, 74, 35, 46),  # Ha Long - Van Don - Cat Ba
    (36, 58, 4, 21),   # Ha Giang - Cao Bang - Bac Kan
    (52, 65, 86, 99),  # Phong Nha - Ke Bang
)


def fetch_cached(url: str, filename: str) -> dict | list:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    dest = CACHE_DIR / filename
    if not dest.exists():
        print(f"Downloading {url} ...")
        req = urllib.request.Request(url, headers={"User-Agent": "VietNamHistoryStrategy-MapImporter/1.0"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            dest.write_bytes(resp.read())
    return json.loads(dest.read_text(encoding="utf-8"))


def _point_line_dist(pt: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    if dx == 0.0 and dy == 0.0:
        return math.hypot(pt[0] - a[0], pt[1] - a[1])
    t = max(0.0, min(1.0, ((pt[0] - a[0]) * dx + (pt[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(pt[0] - (a[0] + t * dx), pt[1] - (a[1] + t * dy))


def douglas_peucker(pts: list[tuple[float, float]], tol: float) -> list[tuple[float, float]]:
    if len(pts) <= 2:
        return pts
    max_d = 0.0
    idx = 0
    for i in range(1, len(pts) - 1):
        d = _point_line_dist(pts[i], pts[0], pts[-1])
        if d > max_d:
            max_d = d
            idx = i
    if max_d > tol:
        left = douglas_peucker(pts[: idx + 1], tol)
        right = douglas_peucker(pts[idx:], tol)
        return left[:-1] + right
    return [pts[0], pts[-1]]


def odd_r_neighbors(c: int, r: int, cols: int, rows: int) -> list[tuple[int, int]]:
    deltas = (
        ((1, 0), (1, -1), (0, -1), (-1, 0), (0, 1), (1, 1))
        if (r & 1)
        else ((1, 0), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1))
    )
    out: list[tuple[int, int]] = []
    for dc, dr in deltas:
        nc, nr = c + dc, r + dr
        if 0 <= nc < cols and 0 <= nr < rows:
            out.append((nc, nr))
    return out


def build_river_spatial_grid(rivers_raw: list[dict], cell_size: float = 2.0) -> dict[tuple[int, int], list[tuple[tuple[float, float], tuple[float, float]]]]:
    grid: dict[tuple[int, int], list[tuple[tuple[float, float], tuple[float, float]]]] = {}
    for rv in rivers_raw:
        pts = rv["pts"]
        for k in range(len(pts) - 1):
            a, b = pts[k], pts[k + 1]
            min_gx = int(math.floor(min(a[0], b[0]) / cell_size)) - 1
            max_gx = int(math.floor(max(a[0], b[0]) / cell_size)) + 1
            min_gy = int(math.floor(min(a[1], b[1]) / cell_size)) - 1
            max_gy = int(math.floor(max(a[1], b[1]) / cell_size)) + 1
            for gx in range(min_gx, max_gx + 1):
                for gy in range(min_gy, max_gy + 1):
                    grid.setdefault((gx, gy), []).append((a, b))
    return grid


def is_near_river(c: int, r: int, river_grid: dict, threshold: float = 0.72, cell_size: float = 2.0) -> bool:
    px = math.sqrt(3.0) * (c + 0.5 * (r & 1))
    py = 1.5 * r
    gx = int(math.floor(px / cell_size))
    gy = int(math.floor(py / cell_size))
    segs = river_grid.get((gx, gy))
    if not segs:
        return False
    for a, b in segs:
        if _point_line_dist((px, py), a, b) <= threshold:
            return True
    return False


def in_karst_zone(c: int, r: int) -> bool:
    for c0, c1, r0, r1 in KARST_ZONES:
        if c0 <= c <= c1 and r0 <= r <= r1:
            return True
    return False


def _closest_point_on_segment(p: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float, float]:
    dx, dy = b[0] - a[0], b[1] - a[1]
    l2 = dx * dx + dy * dy
    if l2 <= 1e-12:
        return a[0], a[1], math.hypot(p[0] - a[0], p[1] - a[1])
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2))
    qx, qy = a[0] + t * dx, a[1] + t * dy
    return qx, qy, math.hypot(p[0] - qx, p[1] - qy)


def snap_river_junctions(rivers_pts: list[dict], snap_radius: float = 1.6) -> int:
    snapped = 0
    for i, rv in enumerate(rivers_pts):
        pts = rv["pts"]
        for end_idx, min_ratio, max_dist in ((-1, 0.75, snap_radius), (0, 0.75, 1.0)):
            pt = pts[end_idx]
            best_dist = max_dist
            best_proj = None
            for j, other in enumerate(rivers_pts):
                if i == j or other["dis1"] < rv["dis1"] * min_ratio:
                    continue
                opts = other["pts"]
                for k in range(len(opts) - 1):
                    qx, qy, d = _closest_point_on_segment(pt, opts[k], opts[k + 1])
                    if d < best_dist:
                        best_dist = d
                        best_proj = (qx, qy)
            if best_proj is not None and best_dist > 1e-3:
                if best_dist > 0.55:
                    if end_idx == -1:
                        pts.append(best_proj)
                    else:
                        pts.insert(0, best_proj)
                else:
                    pts[end_idx] = best_proj
                snapped += 1
    return snapped


def main() -> None:
    world = fetch_cached(WORLD_URL, "vnciv_world.json")
    _cities = fetch_cached(CITIES_URL, "vnciv_cities.json")

    grid = world["grid"]
    radius = float(grid["radius"])
    cols = int(grid["cols"])
    rows = int(grid["rows"])
    total = cols * rows

    water_arr = world["water"]
    relief_arr = world["relief"]
    cover_arr = world["cover"]
    owner_arr = world["owner"]
    elev_arr = world.get("elev", [0] * total)
    elev_max_arr = world.get("elev_max", elev_arr)

    water_class: list[int] = []
    relief_class: list[int] = []
    cover_class: list[int] = []
    region_id: list[int] = []
    elevation_u8: list[int] = []

    for i in range(total):
        w = int(water_arr[i] or 0)
        rel = int(relief_arr[i] or 0)
        cov = int(cover_arr[i] or 0)
        own = int(owner_arr[i]) if owner_arr[i] is not None else -1
        el = max(0, int(elev_arr[i] or 0))

        water_class.append(max(0, min(255, w)))
        relief_class.append(max(0, min(255, rel)))
        cover_class.append(max(0, min(255, cov)))
        if w > 0:
            elevation_u8.append(0)
        else:
            norm_e = min(1.0, el / 2600.0)
            elevation_u8.append(min(255, int(round(math.sqrt(norm_e) * 250.0)) + 5))
        if own == -1 or w > 0:
            region_id.append(0)
        elif own == -2:
            region_id.append(1)
        else:
            region_id.append(min(255, own + 2))

    # Filter & simplify rivers (normalized by hex radius km)
    rivers_raw: list[dict] = []
    for rv in world.get("rivers", []):
        rank = int(rv.get("rank", 9))
        dis0 = float(rv.get("dis0_m3s", 10.0) or 10.0)
        dis1 = float(rv.get("dis_m3s", 0.0) or 0.0)
        raw_pts = rv.get("pts", [])
        if len(raw_pts) < 4:
            continue
        pts_norm = [(float(raw_pts[k]) / radius, float(raw_pts[k + 1]) / radius) for k in range(0, len(raw_pts) - 1, 2)]
        # Keep major rivers plus key northern delta rivers (Red River / Bach Dang area)
        in_north_delta = any(60.0 <= p[0] <= 120.0 and 38.0 <= p[1] <= 75.0 for p in pts_norm)
        if rank > 5 and dis1 < 60.0 and not (in_north_delta and dis1 >= 20.0):
            continue
        simp = douglas_peucker(pts_norm, 0.12)
        if len(simp) < 2:
            continue
        rivers_raw.append({
            "name": str(rv.get("name", "")),
            "rank": rank,
            "dis0": round(dis0, 1),
            "dis1": round(max(dis0, dis1), 1),
            "pts": simp,
        })
    rivers_raw.sort(key=lambda r: (r["rank"], -r["dis1"], -len(r["pts"])))
    rivers_raw = rivers_raw[:150]
    snapped_count = snap_river_junctions(rivers_raw, 1.6)
    print(f"Snapped {snapped_count} river junctions across Vietnam")
    river_grid = build_river_spatial_grid(rivers_raw)
    near_river_mask = [is_near_river(i % cols, i // cols, river_grid) for i in range(total)]
    rivers_out = [
        {
            "name": r["name"],
            "rank": r["rank"],
            "dis0": r["dis0"],
            "dis1": r["dis1"],
            "points": [round(v, 3) for pt in r["pts"] for v in pt],
        }
        for r in rivers_raw
    ]

    # Province centroids for map labels
    prov_sum: dict[int, list[float]] = {}
    for i, own in enumerate(owner_arr):
        if own is not None and own >= 0 and water_arr[i] == 0:
            c, r = i % cols, i // cols
            acc = prov_sum.setdefault(int(own), [0.0, 0.0, 0.0])
            acc[0] += c
            acc[1] += r
            acc[2] += 1.0

    provinces_out: list[dict] = []
    for idx, st in enumerate(world.get("states", [])):
        acc = prov_sum.get(idx)
        lc = round(acc[0] / acc[2]) if acc and acc[2] > 0 else 0
        lr = round(acc[1] / acc[2]) if acc and acc[2] > 0 else 0
        provinces_out.append({
            "id": idx + 2,
            "name": str(st.get("name", "")),
            "abbr": str(st.get("abbr", "")),
            "label_odd_r": [lc, lr],
        })

    # Archipelago coordinates from world.json if available
    hs_odd_r = [125, 92]
    ts_odd_r = [132, 168]
    for arch in world.get("archipelagos", []):
        ax_km = float(arch.get("x", 0.0))
        ay_km = float(arch.get("y", 0.0))
        row_g = max(0, min(rows - 1, round((ay_km / radius) / 1.5)))
        col_g = max(0, min(cols - 1, round((ax_km / radius) / math.sqrt(3.0) - 0.5 * (row_g & 1))))
        aid = str(arch.get("id", "")).lower()
        if "hoang" in aid or "paracel" in aid:
            hs_odd_r = [col_g, row_g]
        elif "truong" in aid or "spratly" in aid:
            ts_odd_r = [col_g, row_g]

    landmarks_out = [
        {"id": "thang_long", "name": "Thăng Long", "odd_r": [47, 38], "tier": 1, "stage_id": 10103},
        {"id": "binh_le_nguyen", "name": "Bình Lệ Nguyên", "odd_r": [44, 34], "tier": 1, "stage_id": 10101},
        {"id": "bach_hac", "name": "Bạch Hạc", "odd_r": [41, 34], "tier": 2, "stage_id": 10101},
        {"id": "phu_lo", "name": "Phù Lỗ", "odd_r": [47, 35], "tier": 2, "stage_id": 10102},
        {"id": "van_kiep", "name": "Vạn Kiếp", "odd_r": [52, 36], "tier": 2, "stage_id": 10201},
        {"id": "bach_dang", "name": "Sông Bạch Đằng", "odd_r": [58, 39], "tier": 1, "stage_id": 10303},
        {"id": "van_don", "name": "Vân Đồn", "odd_r": [65, 39], "tier": 2, "stage_id": 10302},
        {"id": "chi_lang", "name": "Ải Chi Lăng", "odd_r": [56, 28], "tier": 2, "stage_id": 10304},
        {"id": "hoa_lu", "name": "Hoa Lư", "odd_r": [49, 49], "tier": 2, "stage_id": 0},
        {"id": "phu_xuan", "name": "Phú Xuân (Huế)", "odd_r": [68, 106], "tier": 1, "stage_id": 0},
        {"id": "da_nang", "name": "Đà Nẵng", "odd_r": [76, 112], "tier": 2, "stage_id": 0},
        {"id": "gia_dinh", "name": "Gia Định", "odd_r": [57, 189], "tier": 1, "stage_id": 0},
        {"id": "can_tho", "name": "Tây Đô (Cần Thơ)", "odd_r": [45, 201], "tier": 2, "stage_id": 0},
        {"id": "hoang_sa", "name": "Quần đảo Hoàng Sa", "odd_r": hs_odd_r, "tier": 1, "stage_id": 0},
        {"id": "truong_sa", "name": "Quần đảo Trường Sa", "odd_r": ts_odd_r, "tier": 1, "stage_id": 0},
    ]
    protected_cells = {tuple(lm["odd_r"]) for lm in landmarks_out}

    landform_class: list[int] = [LF_ALLUVIAL_PLAIN] * total
    prom_arr: list[int] = [0] * total
    for r in range(rows):
        for c in range(cols):
            i = r * cols + c
            w = water_class[i]
            if w > 0:
                landform_class[i] = LF_WATER
                continue
            rel = relief_class[i]
            cov = cover_class[i]
            el = int(elev_arr[i] or 0)
            emax = int(elev_max_arr[i] or el)
            prom = max(0, emax - el)
            prom_arr[i] = prom
            nbs = odd_r_neighbors(c, r, cols, rows)
            nb_elevs = [int(elev_arr[nr * cols + nc] or 0) for nc, nr in nbs]
            min_nb = min(nb_elevs) if nb_elevs else el
            max_nb = max(nb_elevs) if nb_elevs else el
            avg_nb = (sum(nb_elevs) / len(nb_elevs)) if nb_elevs else float(el)
            drop = el - min_nb
            high_nb_dirs = sum(1 for ne in nb_elevs if ne - el >= 180)
            near_rv = near_river_mask[i]

            if el >= 420 and prom < 460 and drop >= 230:
                lf = LF_PLATEAU_ESCARPMENT
            elif el >= 450 and prom < 310 and drop < 230:
                lf = LF_PLATEAU_TOP
            elif (near_rv and max_nb >= 320 and el < max_nb - 120 and prom < 480) or (
                max_nb - el >= 240 and high_nb_dirs >= 2 and prom < 420
            ):
                lf = LF_VALLEY_CORRIDOR
            elif in_karst_zone(c, r) and (
                rel >= 2
                or prom >= 155
                or (
                    59 <= c <= 74
                    and 35 <= r <= 46
                    and prom >= 65
                    and any(water_class[nr * cols + nc] > 0 for nc, nr in nbs)
                )
            ):
                lf = LF_KARST_LIMESTONE
            elif (rel >= 2 or prom >= 360) and (
                prom >= 520 or emax >= 1350 or (el >= avg_nb + 40 and prom >= 340)
            ):
                lf = LF_MOUNTAIN_RIDGE
            elif rel >= 2 or (el >= 320 and prom >= 180):
                lf = LF_MOUNTAIN_SLOPE
            elif rel == 1 or (prom >= 110 and el >= 30) or (el >= 55 and prom >= 75):
                lf = LF_MIDLAND_BOWL_HILL
            elif cov == 8:
                lf = LF_WETLAND_MANGROVE
            elif cov in (1, 2, 3):
                lf = LF_BAMBOO_WOODLAND
            else:
                lf = LF_ALLUVIAL_PLAIN
            landform_class[i] = lf

    # Candidate HIGH_MOUNTAIN cells, then thin interior solid blocks to preserve ridge structure
    hm_cand: list[bool] = [False] * total
    for r in range(rows):
        for c in range(cols):
            i = r * cols + c
            if water_class[i] > 0 or (c, r) in protected_cells or near_river_mask[i]:
                continue
            rel = relief_class[i]
            emax = int(elev_max_arr[i] or 0)
            prom = prom_arr[i]
            lf = landform_class[i]
            if (
                rel == 3
                or (lf == LF_MOUNTAIN_RIDGE and ((emax >= 1650 and prom >= 460) or (emax >= 980 and prom >= 660)))
                or (lf == LF_KARST_LIMESTONE and prom >= 460 and emax >= 580)
            ):
                hm_cand[i] = True

    hm_final: list[bool] = list(hm_cand)
    for r in range(rows):
        for c in range(cols):
            i = r * cols + c
            if not hm_cand[i]:
                continue
            nbs = odd_r_neighbors(c, r, cols, rows)
            if len(nbs) == 6 and all(hm_cand[nr * cols + nc] for nc, nr in nbs):
                emax = int(elev_max_arr[i] or 0)
                max_nb_emax = max(int(elev_max_arr[nr * cols + nc] or 0) for nc, nr in nbs)
                if emax < max_nb_emax:
                    hm_final[i] = False

    terrain_cells: list[int] = [TERRAIN_PLAINS] * total
    for i in range(total):
        w = water_class[i]
        if w in (1, 2):
            terrain_cells[i] = TERRAIN_DEEP_WATER
            continue
        if w == 3:
            terrain_cells[i] = TERRAIN_SHALLOW_RIVER
            continue
        if hm_final[i]:
            terrain_cells[i] = TERRAIN_HIGH_MOUNTAIN
            continue
        lf = landform_class[i]
        cov = cover_class[i]
        prom = prom_arr[i]
        if lf == LF_PLATEAU_TOP:
            if cov in (1, 2, 3):
                terrain_cells[i] = TERRAIN_FOREST
            elif prom >= 165:
                terrain_cells[i] = TERRAIN_HILLS
            else:
                terrain_cells[i] = TERRAIN_PLAINS
        elif lf == LF_VALLEY_CORRIDOR:
            if cov == 8:
                terrain_cells[i] = TERRAIN_SWAMP
            elif cov in (1, 2, 3):
                terrain_cells[i] = TERRAIN_FOREST
            else:
                terrain_cells[i] = TERRAIN_PLAINS
        elif lf in (LF_MOUNTAIN_SLOPE, LF_MIDLAND_BOWL_HILL):
            if cov in (1, 2, 3) and prom < 220:
                terrain_cells[i] = TERRAIN_FOREST
            else:
                terrain_cells[i] = TERRAIN_HILLS
        elif lf in (LF_PLATEAU_ESCARPMENT, LF_KARST_LIMESTONE, LF_MOUNTAIN_RIDGE):
            terrain_cells[i] = TERRAIN_HILLS
        elif lf == LF_WETLAND_MANGROVE:
            terrain_cells[i] = TERRAIN_SWAMP
        elif lf == LF_BAMBOO_WOODLAND:
            terrain_cells[i] = TERRAIN_FOREST
        else:
            terrain_cells[i] = TERRAIN_PLAINS

    manifest = {
        "map_id": "vietnam_5km",
        "display_name": "Đại Việt (Bản đồ Lịch sử)",
        "hex_radius_km": radius,
        "cols": cols,
        "rows": rows,
        "terrain_cells": terrain_cells,
        "water_class": water_class,
        "relief_class": relief_class,
        "cover_class": cover_class,
        "region_id": region_id,
        "elevation_u8": elevation_u8,
        "landform_class": landform_class,
        "rivers": rivers_out,
        "provinces": provinces_out,
        "landmarks": landmarks_out,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote {MANIFEST_PATH} ({cols}x{rows}, {len(rivers_out)} rivers, {len(landmarks_out)} landmarks)")


if __name__ == "__main__":
    main()
