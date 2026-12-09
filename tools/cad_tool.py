#!/usr/bin/env python3
"""Local CAD Studio CLI: compile OpenSCAD, verify 3D-printability & dimensions,
render 4-view inspection sheets, extract Customizer parameters, and fork designs.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from typing import Any

WORKSPACE = Path(__file__).resolve().parent.parent
DESIGNS_DIR = WORKSPACE / "designs"
LIBRARIES_DIR = WORKSPACE / "libraries"
PRINTER_PROFILE_PATH = WORKSPACE / "printer_profile.json"


def find_openscad() -> str:
    env_bin = os.environ.get("OPENSCAD_BIN")
    if env_bin and os.access(env_bin, os.X_OK):
        return env_bin
    candidates = [
        "/Applications/OpenSCAD (Nightly).app/Contents/MacOS/OpenSCAD",
        "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD",
        "/opt/homebrew/bin/openscad",
        "/usr/local/bin/openscad",
        shutil.which("openscad") or "",
    ]
    for c in candidates:
        if c and os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    raise FileNotFoundError(
        "OpenSCAD binary not found. Install via `brew install --cask openscad@snapshot` or set OPENSCAD_BIN."
    )


def load_printer_profile() -> dict[str, Any]:
    if PRINTER_PROFILE_PATH.exists():
        return json.loads(PRINTER_PROFILE_PATH.read_text(encoding="utf-8"))
    return {
        "name": "Original Prusa MK3.9S HF0.4 nozzle",
        "bed_mm": {"x": 250, "y": 210, "z": 220},
        "nozzle_mm": 0.4,
        "extrusion_width_mm": 0.45,
        "overhang_max_deg": 45,
        "overhang_severe_deg": 60,
    }


def resolve_design(target: str) -> tuple[Path, Path]:
    """Return (design_dir, scad_path) from a design name, directory, or .scad file."""
    p = Path(target)
    if p.is_file() and p.suffix == ".scad":
        return p.parent.resolve(), p.resolve()
    if p.is_dir() and (p / "design.scad").exists():
        return p.resolve(), (p / "design.scad").resolve()
    candidate = DESIGNS_DIR / target
    if candidate.is_dir() and (candidate / "design.scad").exists():
        return candidate.resolve(), (candidate / "design.scad").resolve()
    raise FileNotFoundError(f"Could not locate design.scad for '{target}'")


def openscad_env() -> dict[str, str]:
    env = os.environ.copy()
    paths = [str(LIBRARIES_DIR)]
    user_libs = Path.home() / "Documents" / "OpenSCAD" / "libraries"
    if user_libs.exists():
        paths.append(str(user_libs))
    if env.get("OPENSCADPATH"):
        paths.append(env["OPENSCADPATH"])
    env["OPENSCADPATH"] = os.pathsep.join(paths)
    return env


def format_scad_value(raw: str) -> str:
    """Format a CLI k=v value for OpenSCAD -D flag."""
    s = raw.strip()
    if s in ("true", "false"):
        return s
    try:
        float(s)
        return s
    except ValueError:
        pass
    if (s.startswith('"') and s.endswith('"')) or (s.startswith("[") and s.endswith("]")):
        return s
    escaped = s.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def parse_customizer_params(scad_path: Path) -> list[dict[str, Any]]:
    """Parse top-level OpenSCAD Customizer variables before the first module/function."""
    text = scad_path.read_text(encoding="utf-8")
    params: list[dict[str, Any]] = []
    section = "Parameters"
    pending_desc: list[str] = []

    tab_re = re.compile(r"^\s*/\*\s*\[([^\]]+)\]\s*\*/\s*$")
    assign_re = re.compile(
        r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([^;]+?)\s*;\s*(?://\s*(.*))?$"
    )
    stop_re = re.compile(r"^\s*(module|function)\s+")

    for lineno, line in enumerate(text.splitlines(), start=1):
        if stop_re.match(line):
            break
        m_tab = tab_re.match(line)
        if m_tab:
            tab_name = m_tab.group(1).strip()
            if tab_name.lower() == "hidden":
                break
            section = tab_name
            pending_desc = []
            continue

        stripped = line.strip()
        if not stripped or stripped.startswith("include ") or stripped.startswith("use "):
            if not stripped:
                pending_desc = []
            continue
        if stripped.startswith("//"):
            pending_desc.append(stripped.lstrip("/ ").strip())
            continue

        m = assign_re.match(line)
        if not m:
            pending_desc = []
            continue

        name, raw_val, trailing = m.group(1), m.group(2).strip(), (m.group(3) or "").strip()
        if name.startswith("$") or name.startswith("_"):
            pending_desc = []
            continue

        param: dict[str, Any] = {
            "name": name,
            "section": section,
            "line": lineno,
            "description": " ".join(pending_desc).strip(),
        }
        pending_desc = []

        # Determine type and value
        if raw_val in ("true", "false"):
            param["type"] = "boolean"
            param["value"] = raw_val == "true"
        elif (raw_val.startswith('"') and raw_val.endswith('"')) or (
            raw_val.startswith("'") and raw_val.endswith("'")
        ):
            param["type"] = "string"
            param["value"] = raw_val[1:-1]
        else:
            try:
                num = float(raw_val)
                param["type"] = "number"
                param["value"] = int(num) if num.is_integer() and "." not in raw_val else num
            except ValueError:
                # Derived expression (e.g. `inner_r = outer_r - wall;`) — skip as editable param
                continue

        # Parse trailing Customizer annotation `[...]`
        m_ann = re.search(r"\[([^\]]+)\]", trailing)
        if m_ann:
            inner = m_ann.group(1).strip()
            if ":" in inner and param["type"] == "number":
                parts = [p.strip() for p in inner.split(":")]
                try:
                    if len(parts) == 2:
                        param["min"] = float(parts[0])
                        param["max"] = float(parts[1])
                        param["step"] = 1 if float(param["value"]).is_integer() else 0.5
                    elif len(parts) == 3:
                        param["min"] = float(parts[0])
                        param["step"] = float(parts[1])
                        param["max"] = float(parts[2])
                except ValueError:
                    pass
            elif "," in inner:
                opts = []
                for item in inner.split(","):
                    item = item.strip()
                    if ":" in item:
                        val_part, label_part = item.split(":", 1)
                        val_part = val_part.strip().strip('"').strip("'")
                        label_part = label_part.strip().strip('"').strip("'")
                        opts.append({"value": val_part, "label": label_part})
                    else:
                        clean = item.strip('"').strip("'")
                        opts.append({"value": clean, "label": clean})
                if opts:
                    param["type"] = "select"
                    param["options"] = opts
            else:
                try:
                    param["step"] = float(inner)
                except ValueError:
                    pass

        # Extract unit hint from trailing comment outside [...]
        note = re.sub(r"\[[^\]]+\]", "", trailing).strip()
        if note and not param["description"]:
            param["description"] = note

        params.append(param)

    return params


def compile_scad(
    scad_path: Path,
    out_path: Path,
    mode: str | None = None,
    overrides: dict[str, str] | None = None,
) -> tuple[float, str]:
    oscad = find_openscad()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [oscad, "--backend=Manifold"]
    if out_path.suffix.lower() == ".stl":
        cmd.append("--export-format=binstl")
    cmd.extend(["-o", str(out_path)])
    if mode:
        cmd.extend(["-D", f"render_mode={format_scad_value(mode)}"])
    for k, v in (overrides or {}).items():
        cmd.extend(["-D", f"{k}={format_scad_value(v)}"])
    cmd.append(str(scad_path))

    t0 = time.perf_counter()
    proc = subprocess.run(cmd, env=openscad_env(), capture_output=True, text=True)
    elapsed = time.perf_counter() - t0
    combined_log = (proc.stdout + "\n" + proc.stderr).strip()
    if proc.returncode != 0 or not out_path.exists():
        raise RuntimeError(f"OpenSCAD build failed ({proc.returncode}):\n{combined_log}")
    return elapsed, combined_log


def verify_mesh(
    stl_path: Path,
    profile: dict[str, Any],
    expect: dict[str, float] | None = None,
    tol: float = 0.25,
) -> dict[str, Any]:
    import numpy as np
    import trimesh

    mesh = trimesh.load(str(stl_path), force="mesh")
    if not isinstance(mesh, trimesh.Trimesh) or len(mesh.faces) == 0:
        raise RuntimeError(f"Empty or invalid mesh: {stl_path}")

    bounds = mesh.bounds  # [[minx, miny, minz], [maxx, maxy, maxz]]
    extents = mesh.extents  # [dx, dy, dz]
    min_pt, max_pt = bounds[0], bounds[1]

    # Connected bodies via lightweight Union-Find (no scipy/networkx required)
    n_faces = len(mesh.faces)
    parent = list(range(n_faces))

    def find(x: int) -> int:
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for a, b in mesh.face_adjacency:
        ra, rb = find(int(a)), find(int(b))
        if ra != rb:
            parent[ra] = rb
    body_count = len({find(i) for i in range(n_faces)})

    # Volume (mm^3 -> cm^3)
    volume_mm3 = float(abs(mesh.volume)) if mesh.is_watertight else float(abs(mesh.volume))
    volume_cm3 = volume_mm3 / 1000.0
    # PLA density ~1.24 g/cm^3; typical printed part (~20% infill + walls) ~0.42x solid mass heuristic
    est_solid_g = volume_cm3 * 1.24
    est_printed_g = volume_cm3 * 1.24 * 0.45

    # Overhang analysis:
    # Build plate is Z-up. A face normal with nz < 0 points downward.
    # Angle from vertical wall = asin(-nz). Overhang angle from vertical = 90 - angle_from_horizontal.
    # Equivalently, angle from horizontal build plate: a horizontal ceiling has nz = -1 (90 deg overhang from vertical!).
    # Wait: in 3D printing convention:
    #   0 deg overhang = vertical wall (nz = 0)
    #   45 deg overhang = 45 deg tilted downward (nz = -sin(45 deg) = -0.7071)
    #   60 deg overhang = 60 deg tilted downward (nz = -sin(60 deg) = -0.8660)
    #   90 deg overhang = flat horizontal ceiling (nz = -1.0)
    # Exclude bottom faces resting on the build plate (all 3 vertices within 0.05 mm of min_z).
    normals = mesh.face_normals
    areas = mesh.area_faces
    tri_z = mesh.vertices[mesh.faces][:, :, 2]  # shape (F, 3)
    on_bed = np.all(tri_z <= (min_pt[2] + 0.05), axis=1)

    max_deg = float(profile.get("overhang_max_deg", 45))
    severe_deg = float(profile.get("overhang_severe_deg", 60))
    sin_max = math.sin(math.radians(max_deg))
    sin_severe = math.sin(math.radians(severe_deg))

    downward = (~on_bed) & (normals[:, 2] < -sin_max)
    severe = (~on_bed) & (normals[:, 2] < -sin_severe)

    total_area = float(np.sum(areas))
    overhang_area = float(np.sum(areas[downward]))
    severe_area = float(np.sum(areas[severe]))
    overhang_pct = (overhang_area / total_area * 100.0) if total_area > 0 else 0.0
    severe_pct = (severe_area / total_area * 100.0) if total_area > 0 else 0.0

    # Cluster contiguous severe (>60°) faces by shared vertices so small bridgeable
    # screw holes don't trigger false-positive support warnings.
    severe_indices = np.flatnonzero(severe)
    patches: list[dict[str, Any]] = []
    if len(severe_indices) > 0:
        idx_map = {int(f): i for i, f in enumerate(severe_indices)}
        p_parent = list(range(len(severe_indices)))

        def p_find(x: int) -> int:
            while p_parent[x] != x:
                p_parent[x] = p_parent[p_parent[x]]
                x = p_parent[x]
            return x

        vert_owner: dict[tuple[int, int, int], int] = {}
        for local_i, face_idx in enumerate(severe_indices):
            for v_idx in mesh.faces[face_idx]:
                v = mesh.vertices[v_idx]
                key = (round(float(v[0]) * 20), round(float(v[1]) * 20), round(float(v[2]) * 20))
                prev = vert_owner.get(key)
                if prev is not None:
                    ra, rb = p_find(local_i), p_find(prev)
                    if ra != rb:
                        p_parent[ra] = rb
                else:
                    vert_owner[key] = local_i

        grouped: dict[int, list[int]] = {}
        for local_i, face_idx in enumerate(severe_indices):
            grouped.setdefault(p_find(local_i), []).append(int(face_idx))

        for face_list in grouped.values():
            f_arr = np.array(face_list, dtype=int)
            pts = mesh.vertices[mesh.faces[f_arr]].reshape(-1, 3)
            span_x = float(pts[:, 0].max() - pts[:, 0].min())
            span_y = float(pts[:, 1].max() - pts[:, 1].min())
            min_span = min(span_x, span_y)
            max_span = max(span_x, span_y)
            p_area = float(np.sum(areas[f_arr]))
            significant = bool(p_area >= 45.0 or (min_span >= 6.0 and p_area >= 25.0) or max_span >= 18.0)
            patches.append(
                {
                    "area_mm2": round(p_area, 1),
                    "span_x_mm": round(span_x, 1),
                    "span_y_mm": round(span_y, 1),
                    "min_span_mm": round(min_span, 1),
                    "max_span_mm": round(max_span, 1),
                    "significant": significant,
                }
            )
        patches.sort(key=lambda p: p["area_mm2"], reverse=True)

    significant_patches = [p for p in patches if p["significant"]]
    largest_significant = significant_patches[0] if significant_patches else None
    total_sig_area = sum(p["area_mm2"] for p in significant_patches)
    overhang_severity = "ok"
    if largest_significant and (
        largest_significant["area_mm2"] >= 120.0
        or largest_significant["min_span_mm"] >= 10.0
        or total_sig_area >= 200.0
    ):
        overhang_severity = "severe"
    elif largest_significant:
        overhang_severity = "moderate"

    bed = profile["bed_mm"]
    fits_bed = bool(
        extents[0] <= bed["x"] + 1e-3
        and extents[1] <= bed["y"] + 1e-3
        and extents[2] <= bed["z"] + 1e-3
    )
    fits_bed_rotated = bool(
        extents[1] <= bed["x"] + 1e-3
        and extents[0] <= bed["y"] + 1e-3
        and extents[2] <= bed["z"] + 1e-3
    )

    bed_contact_area = float(np.sum(areas[on_bed]))
    seated_on_z0 = abs(float(min_pt[2])) <= 0.05

    checks: list[dict[str, Any]] = []
    all_passed = True
    for axis, idx in (("x", 0), ("y", 1), ("z", 2)):
        if expect and expect.get(axis) is not None:
            target = float(expect[axis])
            actual = float(extents[idx])
            diff = actual - target
            ok = abs(diff) <= tol
            if not ok:
                all_passed = False
            checks.append(
                {
                    "axis": axis.upper(),
                    "expected_mm": target,
                    "actual_mm": round(actual, 3),
                    "diff_mm": round(diff, 3),
                    "tolerance_mm": tol,
                    "pass": ok,
                }
            )

    warnings: list[str] = []
    if not mesh.is_watertight:
        warnings.append("Mesh is NOT watertight (non-manifold edges or holes detected).")
    if not fits_bed and fits_bed_rotated:
        warnings.append(
            f"Exceeds default X/Y bed ({bed['x']}×{bed['y']} mm) but fits if rotated 90° on Z."
        )
    elif not fits_bed:
        warnings.append(
            f"EXCEEDS {profile['name']} build volume ({bed['x']}×{bed['y']}×{bed['z']} mm) — consider splitting!"
        )
    if not seated_on_z0:
        warnings.append(f"Model bottom is at Z={min_pt[2]:.2f} mm (not seated at Z=0).")
    if overhang_severity == "severe" and largest_significant:
        warnings.append(
            f"Unsupported overhang (>{severe_deg:.0f}°): largest patch {largest_significant['span_x_mm']}×{largest_significant['span_y_mm']} mm "
            f"({largest_significant['area_mm2']} mm²) — re-orient, split, or add supports."
        )
    elif overhang_severity == "moderate" and largest_significant:
        warnings.append(
            f"Moderate overhang (>{severe_deg:.0f}°): largest patch {largest_significant['span_x_mm']}×{largest_significant['span_y_mm']} mm "
            f"({largest_significant['area_mm2']} mm²) — consider chamfer, teardrop, or re-orientation."
        )
    if bed_contact_area < 25.0:
        warnings.append(
            f"Small bed contact area ({bed_contact_area:.1f} mm²) — may need brim or flat-face re-orientation."
        )

    return {
        "file": str(stl_path),
        "printer": profile["name"],
        "dimensions_mm": {
            "x": round(float(extents[0]), 3),
            "y": round(float(extents[1]), 3),
            "z": round(float(extents[2]), 3),
        },
        "bounds_mm": {
            "min": [round(float(v), 3) for v in min_pt],
            "max": [round(float(v), 3) for v in max_pt],
        },
        "seated_on_z0": seated_on_z0,
        "bed_contact_area_mm2": round(bed_contact_area, 2),
        "fits_bed": fits_bed,
        "fits_bed_rotated_90": fits_bed_rotated,
        "triangles": int(len(mesh.faces)),
        "body_count": body_count,
        "is_watertight": bool(mesh.is_watertight),
        "is_winding_consistent": bool(mesh.is_winding_consistent),
        "volume_cm3": round(volume_cm3, 2),
        "est_pla_mass_g": {
            "solid_100pct": round(est_solid_g, 1),
            "typical_20pct_infill": round(est_printed_g, 1),
        },
        "overhangs": {
            "threshold_deg": max_deg,
            "area_mm2": round(overhang_area, 2),
            "percent_of_surface": round(overhang_pct, 2),
            "severe_threshold_deg": severe_deg,
            "severe_area_mm2": round(severe_area, 2),
            "severe_percent_of_surface": round(severe_pct, 2),
            "severity": overhang_severity,
            "patch_count": len(patches),
            "significant_patch_count": len(significant_patches),
            "largest_significant_patch": largest_significant,
        },
        "dimension_checks": checks,
        "dimension_checks_passed": all_passed,
        "warnings": warnings,
    }


def render_contact_sheet(
    scad_path: Path,
    out_path: Path,
    mode: str | None = None,
    overrides: dict[str, str] | None = None,
    size: int = 560,
) -> Path:
    from PIL import Image, ImageDraw

    oscad = find_openscad()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    views = [
        ("ISO", "0,0,0,60,0,145,0"),
        ("FRONT (+Y)", "0,0,0,90,0,0,0"),
        ("RIGHT (-X)", "0,0,0,90,0,90,0"),
        ("TOP (-Z)", "0,0,0,0,0,0,0"),
    ]

    with tempfile.TemporaryDirectory() as tmpdir:
        imgs = []
        for label, cam in views:
            frame_path = Path(tmpdir) / f"{label.split()[0].lower()}.png"
            cmd = [
                oscad,
                "--backend=Manifold",
                "--render",
                "--autocenter",
                "--viewall",
                "--projection=ortho",
                "--colorscheme=Tomorrow",
                f"--imgsize={size},{size}",
                f"--camera={cam}",
                "-o",
                str(frame_path),
            ]
            if mode:
                cmd.extend(["-D", f"render_mode={format_scad_value(mode)}"])
            for k, v in (overrides or {}).items():
                cmd.extend(["-D", f"{k}={format_scad_value(v)}"])
            cmd.append(str(scad_path))

            proc = subprocess.run(cmd, env=openscad_env(), capture_output=True, text=True)
            err_text = (proc.stdout + "\n" + proc.stderr).strip()
            if proc.returncode != 0 or not frame_path.exists() or "ERROR:" in err_text or "Current top level object is empty" in err_text:
                raise RuntimeError(
                    f"Failed rendering {label} view:\n{err_text}"
                )
            im = Image.open(frame_path).convert("RGB")
            draw = ImageDraw.Draw(im)
            draw.rectangle([8, 8, 128, 32], fill=(24, 28, 36))
            draw.text((16, 14), label, fill=(245, 247, 250))
            imgs.append(im)

        pad = 8
        sheet = Image.new("RGB", (size * 2 + pad * 3, size * 2 + pad * 3), (225, 229, 235))
        positions = [
            (pad, pad),
            (size + pad * 2, pad),
            (pad, size + pad * 2),
            (size + pad * 2, size + pad * 2),
        ]
        for im, pos in zip(imgs, positions):
            sheet.paste(im, pos)
        sheet.save(out_path)
    return out_path


def parse_kv(items: list[str] | None) -> dict[str, str]:
    out: dict[str, str] = {}
    for item in items or []:
        if "=" not in item:
            raise ValueError(f"Expected key=value, got '{item}'")
        k, v = item.split("=", 1)
        out[k.strip()] = v.strip()
    return out


def cmd_list(_args: argparse.Namespace) -> int:
    if not DESIGNS_DIR.exists():
        print("No designs/ directory yet.")
        return 0
    found = sorted(p.parent.name for p in DESIGNS_DIR.glob("*/design.scad"))
    if not found:
        print("No designs found in designs/.")
        return 0
    for name in found:
        print(name)
    return 0


def cmd_params(args: argparse.Namespace) -> int:
    _, scad_path = resolve_design(args.design)
    params = parse_customizer_params(scad_path)
    print(json.dumps(params, indent=2))
    return 0


def cmd_build(args: argparse.Namespace) -> int:
    design_dir, scad_path = resolve_design(args.design)
    ext = args.format.lower().lstrip(".")
    suffix = f"_{args.mode}" if args.mode else ""
    out_path = (
        Path(args.out).resolve()
        if args.out
        else design_dir / "exports" / f"{design_dir.name}{suffix}.{ext}"
    )
    elapsed, log = compile_scad(scad_path, out_path, mode=args.mode, overrides=parse_kv(args.param))
    print(f"Built {out_path} in {elapsed:.2f}s")
    if log:
        for line in log.splitlines():
            if "ECHO:" in line or "WARNING:" in line or "ERROR:" in line:
                print(f"  {line}")
    return 0


def cmd_verify(args: argparse.Namespace) -> int:
    profile = load_printer_profile()
    target = Path(args.target)
    if target.is_file() and target.suffix.lower() in (".stl", ".3mf"):
        stl_path = target.resolve()
    else:
        design_dir, scad_path = resolve_design(args.target)
        suffix = f"_{args.mode}" if args.mode else ""
        stl_path = design_dir / "exports" / f"{design_dir.name}{suffix}.stl"
        compile_scad(scad_path, stl_path, mode=args.mode, overrides=parse_kv(args.param))

    expect = {
        "x": args.expect_x,
        "y": args.expect_y,
        "z": args.expect_z,
    }
    report = verify_mesh(stl_path, profile, expect=expect, tol=args.tol)
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        d = report["dimensions_mm"]
        ov = report["overhangs"]
        print(f"=== Mesh Verification: {Path(report['file']).name} ===")
        print(f"Printer:     {report['printer']}")
        print(f"Dimensions:  {d['x']:.2f} × {d['y']:.2f} × {d['z']:.2f} mm (X × Y × Z)")
        print(f"Z Bounds:    {report['bounds_mm']['min'][2]:.2f} .. {report['bounds_mm']['max'][2]:.2f} mm (seated={report['seated_on_z0']})")
        print(f"Bed Fit:     {'PASS' if report['fits_bed'] else ('PASS if rotated 90°' if report['fits_bed_rotated_90'] else 'FAIL — exceeds bed')}")
        print(f"Integrity:   watertight={report['is_watertight']}, bodies={report['body_count']}, triangles={report['triangles']}")
        print(f"Mass (PLA):  {report['volume_cm3']} cm³ (~{report['est_pla_mass_g']['typical_20pct_infill']} g @ 20% infill)")
        print(f"Bed Contact: {report['bed_contact_area_mm2']} mm²")
        print(
            f"Overhangs:   status={ov['severity'].upper()} | >{ov['threshold_deg']:.0f}°: {ov['area_mm2']} mm² ({ov['percent_of_surface']}%) | "
            f">{ov['severe_threshold_deg']:.0f}°: {ov['severe_area_mm2']} mm² ({ov['significant_patch_count']}/{ov['patch_count']} significant patches)"
        )
        for chk in report["dimension_checks"]:
            status = "PASS" if chk["pass"] else "FAIL"
            print(
                f"Check {chk['axis']}:     {status} (expected {chk['expected_mm']} mm, got {chk['actual_mm']} mm, diff {chk['diff_mm']:+.3f} mm)"
            )
        if report["warnings"]:
            print("Warnings:")
            for w in report["warnings"]:
                print(f"  - {w}")
        else:
            print("Warnings:    None — looks clean for printing!")

    return 0 if report["dimension_checks_passed"] else 2


def cmd_sheet(args: argparse.Namespace) -> int:
    design_dir, scad_path = resolve_design(args.design)
    suffix = f"_{args.mode}" if args.mode else ""
    out_path = (
        Path(args.out).resolve()
        if args.out
        else design_dir / "renders" / f"{design_dir.name}{suffix}_sheet.png"
    )
    render_contact_sheet(
        scad_path, out_path, mode=args.mode, overrides=parse_kv(args.param), size=args.size
    )
    print(f"Rendered 4-view contact sheet: {out_path}")
    return 0


def cmd_export_parts(args: argparse.Namespace) -> int:
    design_dir, scad_path = resolve_design(args.design)
    params = parse_customizer_params(scad_path)
    mode_param = next((p for p in params if p["name"] == "render_mode"), None)
    modes = ["assembled"]
    if mode_param and mode_param.get("options"):
        modes = [opt["value"] for opt in mode_param["options"]]
    printable = [m for m in modes if m != "assembled"] or modes

    profile = load_printer_profile()
    ext = args.format.lower().lstrip(".")
    for mode in printable:
        out_path = design_dir / "exports" / f"{design_dir.name}_{mode}.{ext}"
        elapsed, _ = compile_scad(scad_path, out_path, mode=mode, overrides=parse_kv(args.param))
        print(f"Exported {out_path.name} ({elapsed:.2f}s)")
        if ext == "stl":
            rep = verify_mesh(out_path, profile)
            d = rep["dimensions_mm"]
            print(
                f"  -> {d['x']:.2f}×{d['y']:.2f}×{d['z']:.2f} mm | watertight={rep['is_watertight']} | "
                f"fits_bed={rep['fits_bed']} | severe_overhang={rep['overhangs']['severe_area_mm2']} mm²"
            )
    return 0


def cmd_fork(args: argparse.Namespace) -> int:
    src_dir, _ = resolve_design(args.source)
    new_slug = re.sub(r"[^a-zA-Z0-9_-]+", "-", args.new_name.strip()).strip("-").lower()
    if not new_slug:
        raise ValueError("Invalid new design name")
    dst_dir = DESIGNS_DIR / new_slug
    if dst_dir.exists():
        raise FileExistsError(f"Design already exists: {dst_dir}")

    shutil.copytree(src_dir, dst_dir, ignore=shutil.ignore_patterns("exports", "renders", ".cache"))
    (dst_dir / "exports").mkdir(exist_ok=True)
    (dst_dir / "renders").mkdir(exist_ok=True)

    spec_path = dst_dir / "spec.md"
    if spec_path.exists():
        spec = spec_path.read_text(encoding="utf-8")
        note = f"\n\n> Forked from `{src_dir.name}` on {time.strftime('%Y-%m-%d %H:%M')}.\n"
        spec_path.write_text(spec + note, encoding="utf-8")

    print(f"Forked {src_dir.name} -> {dst_dir}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Local 3D-Printing CAD Studio CLI")
    sub = parser.add_subparsers(dest="cmd", required=True)

    sub.add_parser("list", help="List designs in designs/")

    p_params = sub.add_parser("params", help="Extract OpenSCAD Customizer parameters as JSON")
    p_params.add_argument("design")

    p_build = sub.add_parser("build", help="Compile design.scad to STL or 3MF")
    p_build.add_argument("design")
    p_build.add_argument("--mode", help="Override render_mode parameter")
    p_build.add_argument("--param", action="append", help="Override parameter (key=value)")
    p_build.add_argument("--format", default="stl", choices=["stl", "3mf"])
    p_build.add_argument("--out")

    p_verify = sub.add_parser("verify", help="Verify mesh dimensions, watertightness, and printability")
    p_verify.add_argument("target", help="Design name/dir or path to .stl")
    p_verify.add_argument("--mode", help="Override render_mode when compiling from design")
    p_verify.add_argument("--param", action="append", help="Override parameter (key=value)")
    p_verify.add_argument("--expect-x", type=float)
    p_verify.add_argument("--expect-y", type=float)
    p_verify.add_argument("--expect-z", type=float)
    p_verify.add_argument("--tol", type=float, default=0.25)
    p_verify.add_argument("--json", action="store_true")

    p_sheet = sub.add_parser("sheet", help="Render 4-view (iso/front/right/top) contact sheet PNG")
    p_sheet.add_argument("design")
    p_sheet.add_argument("--mode", help="Override render_mode")
    p_sheet.add_argument("--param", action="append", help="Override parameter (key=value)")
    p_sheet.add_argument("--size", type=int, default=560)
    p_sheet.add_argument("--out")

    p_exp = sub.add_parser("export-parts", help="Export all printable render_mode parts and verify each")
    p_exp.add_argument("design")
    p_exp.add_argument("--param", action="append", help="Override parameter (key=value)")
    p_exp.add_argument("--format", default="stl", choices=["stl", "3mf"])

    p_fork = sub.add_parser("fork", help="Fork an existing design into a new directory")
    p_fork.add_argument("source")
    p_fork.add_argument("new_name")

    args = parser.parse_args()
    handlers = {
        "list": cmd_list,
        "params": cmd_params,
        "build": cmd_build,
        "verify": cmd_verify,
        "sheet": cmd_sheet,
        "export-parts": cmd_export_parts,
        "fork": cmd_fork,
    }
    try:
        return handlers[args.cmd](args)
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
