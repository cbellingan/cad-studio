#!/usr/bin/env python3
"""Likeness eval: avatar vs. Gromit model, head-and-shoulders view.

Compares the active avatar image against an orthographic 3/4 render of the
model and scores the difference objectively:

  * silhouette IoU of the head-and-shoulders crops (aligned by bbox)
  * width-profile MAE: per-row silhouette width, normalised, 100 rows
  * key width ratios at fixed heights (helmet, eyes, cheek, scarf, shoulders)
  * avatar colour landmarks (eyes / beak / helmet) vs. model parameters

The avatar is a near-front 3/4 view, head turned ~15 deg to the bird's left,
camera slightly above eye level. The model render matches that with the
OpenSCAD camera string "0,0,0,80,0,195,0" (see cad_tool.py camera notes:
the string is a view direction; 90,0,180 is the true front).

Head-and-shoulders framing: the top 55% of each silhouette's bounding box
(head + scarf + upper chest). That is the whole eval — feet and tail are
out of scope by design.

Usage:  python3 eval_likeness.py [--tag v4]
Writes: eval/<tag>_side_by_side.png, eval/<tag>_report.json
Prints: a short human-readable scorecard.
"""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
DESIGN_DIR = HERE.parent
REPO = DESIGN_DIR.parent.parent
AVATAR = Path.home() / "workspace" / "avatars" / "avatar-1796829295679712554-0.webp"
OPENSCAD = Path.home() / ".local" / "bin" / "openscad"
CAMERA = "0,0,0,80,0,195,0"  # 3/4 front, head turned to bird's left, slightly above
HS_FRAC = 0.55  # head-and-shoulders = top 55% of the silhouette bbox
NORM_H = 500  # normalised crop height for comparison


def row_fill(mask: np.ndarray) -> np.ndarray:
    """Fill each row between its first and last set pixel (solid silhouette)."""
    out = np.zeros_like(mask)
    for y in range(mask.shape[0]):
        xs = np.flatnonzero(mask[y])
        if len(xs):
            out[y, xs[0] : xs[-1] + 1] = True
    return out


def silhouette(im: np.ndarray, kind: str) -> np.ndarray:
    if kind == "avatar":
        mask = im.min(axis=2) < 248
    else:  # render: teal model on white — saturation separates it
        mask = (im.max(axis=2) - im.min(axis=2)) > 25
    return row_fill(mask)


def bbox(mask: np.ndarray):
    ys, xs = np.nonzero(mask)
    return xs.min(), ys.min(), xs.max(), ys.max()


def hs_crop(mask: np.ndarray) -> np.ndarray:
    """Head-and-shoulders crop: top HS_FRAC of the silhouette bbox."""
    x0, y0, x1, y1 = bbox(mask)
    h = y1 - y0
    y_cut = y0 + int(h * HS_FRAC)
    return mask[y0:y_cut, x0 : x1 + 1]


def normalise(crop: np.ndarray) -> np.ndarray:
    """Resize a boolean crop to NORM_H rows, keeping aspect."""
    im = Image.fromarray((crop * 255).astype(np.uint8))
    w = max(1, int(round(crop.shape[1] * NORM_H / crop.shape[0])))
    im = im.resize((w, NORM_H), Image.NEAREST)
    return np.array(im) > 127


def align(a: np.ndarray, b: np.ndarray):
    """Centre both masks on their bbox centre-x and top edge, same canvas."""
    h = max(a.shape[0], b.shape[0])
    w = max(a.shape[1], b.shape[1]) + 40
    ca = np.zeros((h, w), bool)
    cb = np.zeros((h, w), bool)
    for canvas, m in ((ca, a), (cb, b)):
        ys, xs = np.nonzero(m)
        cx = (xs.min() + xs.max()) // 2
        x_off = w // 2 - cx
        canvas[0 : m.shape[0], x_off : x_off + m.shape[1]] |= m
    return ca, cb


def width_profile(mask: np.ndarray, n: int = 100) -> np.ndarray:
    """Per-row width as a fraction of the mask's max width, n samples."""
    rows = np.linspace(0, mask.shape[0] - 1, n).astype(int)
    widths = np.array([mask[r].sum() for r in rows], float)
    mx = widths.max() or 1.0
    return widths / mx


def key_widths(mask: np.ndarray):
    """Silhouette width at fixed fractions of the head-and-shoulders height."""
    prof = width_profile(mask, 100)
    return {f"h{int(f * 100)}": round(float(prof[int(f * 99)]), 3)
            for f in (0.08, 0.20, 0.30, 0.42, 0.50, 0.65, 0.80, 0.95)}


def avatar_landmarks(rgb: np.ndarray) -> dict:
    """Colour landmarks in the avatar. All ratios use head width as the unit.

    Every measurement is restricted to the face band (35-60% of the full
    silhouette height) so the feet, chin strap and scarf shadows cannot
    contaminate it — the first version of this code measured the whole
    image and the orange "beak" turned out to be the feet.
    """
    a = rgb.astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mask = row_fill(a.min(axis=2) < 248)
    x0, y0, x1, y1 = bbox(mask)
    H = float(y1 - y0)
    head_w = float(x1 - x0)
    cx = (x0 + x1) / 2.0
    out: dict = {"head_width_px": head_w}

    def band(f0: float, f1: float):
        return slice(int(y0 + H * f0), int(y0 + H * f1))

    def widest_gap_split(xs: np.ndarray):
        """Split 1-D points at their widest gap; returns (left, right) masks."""
        ux = np.unique(xs)
        if len(ux) < 2:
            return None
        i = int(np.argmax(np.diff(ux)))
        return xs < ux[i + 1], xs >= ux[i + 1]

    # eyes: pupils are the near-black (<45) pixels; the lid lines are
    # dark brown and drop out at this threshold. Eye width comes from the
    # near-white eye whites inside the yellow face.
    dark = (r < 45) & (g < 45) & (b < 45)
    sub = dark[band(0.35, 0.55), :]
    ys, xs = np.nonzero(sub)
    if len(xs) > 20:
        split = widest_gap_split(xs)
        if split is not None:
            lm_, rm_ = split
            if lm_.sum() > 5 and rm_.sum() > 5:
                out["eye_spacing_px"] = float(xs[rm_].mean() - xs[lm_].mean())
                out["eye_spacing_over_head_w"] = round(out["eye_spacing_px"] / head_w, 3)
                out["eye_y_frac"] = round(float(ys.mean() + H * 0.35) / H, 3)
    white = (a.min(axis=2) > 235)
    sub = white[band(0.35, 0.55), :]
    # keep only white pixels inside the face (not the background): they must
    # have yellow neighbours, i.e. lie within the silhouette's x-range
    ys, xs = np.nonzero(sub)
    inside = (xs > x0 + 0.05 * head_w) & (xs < x1 - 0.05 * head_w)
    ys, xs = ys[inside], xs[inside]
    if len(xs) > 20:
        split = widest_gap_split(xs)
        if split is not None:
            lm_, rm_ = split
            if lm_.sum() > 5 and rm_.sum() > 5:
                w = max(xs[lm_].max() - xs[lm_].min(),
                        xs[rm_].max() - xs[rm_].min())
                out["eye_width_px"] = float(w)
                out["eye_width_over_head_w"] = round(w / head_w, 3)

    # beak: saturated orange, right of the silhouette centre (it points
    # to the bird's left / image right). The loose filter also catches the
    # helmet leather, which lives left of centre.
    orange = (r > 190) & (g > 90) & (g < 180) & (b < 130) & ((r - g) > 50)
    sub = orange[band(0.35, 0.60), :]
    ys, xs = np.nonzero(sub)
    keep = xs > cx
    ys, xs = ys[keep], xs[keep]
    if len(xs) > 20:
        out["beak_len_px"] = float(xs.max() - xs.min())
        out["beak_len_over_head_w"] = round(out["beak_len_px"] / head_w, 3)
        out["beak_h_px"] = float(ys.max() - ys.min())
        out["beak_h_over_head_w"] = round(out["beak_h_px"] / head_w, 3)

    # helmet: brown pixels in the top 40% (the chin strap is brown too)
    brown = (r > 80) & (r < 170) & (g > 45) & (g < 120) & (b < 90) & (r > g) & (g > b)
    sub = brown[band(0.0, 0.40), :]
    ys, xs = np.nonzero(sub)
    if len(xs) > 20:
        out["helmet_top_frac"] = round(float(ys.min()) / H, 3)
        out["helmet_bottom_frac"] = round(float(ys.max()) / H, 3)
    return out


def render_model(out_png: Path) -> None:
    # Inherit the ambient environment: the OpenSCAD wrapper needs the
    # caller's PATH/LD_LIBRARY_PATH, and cad_tool.py runs the same way.
    env = dict(os.environ)
    env["OPENSCADPATH"] = str(REPO / "libraries")
    cmd = ["xvfb-run", "-a", str(OPENSCAD),
           "--backend=Manifold", "--render", "--autocenter", "--viewall",
           "--projection=ortho", "--colorscheme=Tomorrow",
           "--imgsize=800,800", f"--camera={CAMERA}",
           "-o", str(out_png), str(DESIGN_DIR / "design.scad")]
    subprocess.run(cmd, check=True, capture_output=True, env=env)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", default="v4")
    args = ap.parse_args()
    tag = args.tag

    # 1. render the model
    render_png = HERE / f"{tag}_render.png"
    render_model(render_png)

    # 2. masks
    avatar_rgb = np.array(Image.open(AVATAR).convert("RGB"))
    render_rgb = np.array(Image.open(render_png).convert("RGB"))
    a_mask = hs_crop(silhouette(avatar_rgb, "avatar"))
    m_mask = hs_crop(silhouette(render_rgb, "render"))

    # 3. align + compare
    a_n, m_n = normalise(a_mask), normalise(m_mask)
    ca, cm = align(a_n, m_n)
    inter = (ca & cm).sum()
    union = (ca | cm).sum()
    iou = float(inter / union)
    pa, pm = width_profile(a_n), width_profile(m_n)
    prof_mae = float(np.abs(pa - pm).mean())
    kw_a, kw_m = key_widths(a_n), key_widths(m_n)

    # 4. landmarks vs. model parameters (from design.scad — update per version)
    lm = avatar_landmarks(avatar_rgb)
    model_params = {
        "head_width_mm": 41.0,            # head_radius 20.5 * 2 (v5)
        "eye_spacing_over_head_w": round(13.2 / 41.0, 3),  # eyes at x +-6.6
        "eye_width_over_head_w": round(10.0 / 41.0, 3),     # eye r 5 (v7)
        "beak_len_over_head_w": round(9.0 / 41.0, 3),       # beak_length 9
        "beak_h_over_head_w": round(11.0 / 41.0, 3),        # beak base d1 11
    }

    report = {
        "tag": tag,
        "iou": round(iou, 3),
        "profile_mae": round(prof_mae, 3),
        "key_widths_avatar": kw_a,
        "key_widths_model": kw_m,
        "key_width_deltas": {k: round(kw_m[k] - kw_a[k], 3) for k in kw_a},
        "avatar_landmarks": lm,
        "model_params": model_params,
        "landmark_deltas": {
            k: round(model_params[k] - lm[k], 3)
            for k in ("eye_spacing_over_head_w", "eye_width_over_head_w",
                      "beak_len_over_head_w", "beak_h_over_head_w")
            if k in lm
        },
    }
    (HERE / f"{tag}_report.json").write_text(json.dumps(report, indent=2))

    # 5. side-by-side for the human eye
    def crop_img(rgb, mask_full):
        x0, y0, x1, y1 = bbox(mask_full)
        return Image.fromarray(rgb).crop((x0, y0, x1, y0 + int((y1 - y0) * HS_FRAC)))

    av_mask_full = silhouette(avatar_rgb, "avatar")
    md_mask_full = silhouette(render_rgb, "render")
    av_img = crop_img(avatar_rgb, av_mask_full)
    md_img = crop_img(render_rgb, md_mask_full)
    H = 600
    av_img = av_img.resize((int(av_img.width * H / av_img.height), H), Image.LANCZOS)
    md_img = md_img.resize((int(md_img.width * H / md_img.height), H), Image.LANCZOS)
    sheet = Image.new("RGB", (av_img.width + md_img.width + 30, H + 40), "white")
    sheet.paste(av_img, (0, 30))
    sheet.paste(md_img, (av_img.width + 30, 30))
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "AVATAR", fill="black")
    d.text((av_img.width + 40, 8), f"MODEL {tag}", fill="black")
    sheet.save(HERE / f"{tag}_side_by_side.png")

    print(f"IoU:              {iou:.3f}")
    print(f"profile MAE:      {prof_mae:.3f}")
    print("key width deltas (model - avatar, + = model too wide):")
    for k, v in report["key_width_deltas"].items():
        print(f"  {k}: {v:+.3f}")
    print("landmark deltas (model - avatar, in head-width units):")
    for k, v in report["landmark_deltas"].items():
        print(f"  {k}: {v:+.3f}")
    print(f"wrote {HERE}/{tag}_report.json and {tag}_side_by_side.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
