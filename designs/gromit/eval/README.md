# Likeness eval — avatar vs. model, head and shoulders

`eval_likeness.py` scores how close the model is to the active avatar
(`~/workspace/avatars/avatar-1796829295679712554-0.webp`) and is the thing
that drove the v5–v11 likeness iterations. It measures shape only, never
colour — the model is single-colour, the avatar is not.

## What it measures

1. **Silhouette IoU** — the head-and-shoulders crops (top 55% of each
   silhouette's bounding box: head + scarf + upper chest) are normalised to
   the same height, aligned by bbox centre-x and top edge, and overlapped.
   1.0 is identical.
2. **Width-profile MAE** — per-row silhouette width as a fraction of each
   mask's own max width, 100 rows, mean absolute difference. 0.0 is
   identical. This is the most sensitive number: it caught the head/body
   proportion error that IoU alone smoothed over.
3. **Key widths** at 8 heights (h8 = near the crown … h95 = chest) as
   model-minus-avatar deltas. + means the model is too wide there.
4. **Colour landmarks in the avatar** vs. the model's parameters, all in
   head-width units: pupil spacing (near-black pixels, eye band),
   eye width (near-white eye whites inside the yellow face), beak length
   and height (saturated orange, right of centre — the beak points to the
   bird's left). The first version of this code measured the whole image
   and the "beak" turned out to be the feet; every landmark is now
   restricted to the face band (35–60% of the silhouette height).

The model is rendered for the eval with the OpenSCAD camera
`0,0,0,80,0,195,0`: a 3/4 front view, head turned ~15° to the bird's left,
slightly above eye level — matching the avatar's pose. (See `cad_tool.py`
camera notes: the string is a view direction, so `90,0,180` is the true
front.)

## How to run it

```
cd designs/gromit/eval
../../../.venv/bin/python eval_likeness.py --tag v12
```

Writes `<tag>_render.png`, `<tag>_side_by_side.png` and
`<tag>_report.json` in this directory. The `model_params` block in the
script is hard-coded from `design.scad` — update it when the design's
head radius, eye positions, or beak change, or the landmark deltas lie.

## Score history (head-and-shoulders)

| tag | IoU | profile MAE | what changed |
|-----|-----|-------------|--------------|
| v4  | 0.851 | 0.165 | baseline: beak 2.7× too long, eyes too far apart, fat body |
| v5  | 0.887 | 0.100 | bigger head (r 20.5), slimmer body, stubby beak, close-set eyes, thin brow |
| v6  | 0.859 | 0.086 | ellipsoid helmet dome, slimmer body + scarf, tucked wings |
| v7  | 0.870 | 0.084 | dome 1.08 → 1.05 (aspect), chunkier goggle rims, bigger eyes |
| v8  | 0.869 | 0.085 | brow lowered out from behind the helmet rim |
| v9  | 0.870 | 0.104 | partial strap torus (regressed: strap too fat, X 49 mm) |
| v10 | 0.872 | 0.086 | thin strap at goggle height, rings from measured positions |
| v11 | 0.872 | 0.085 | **the bug**: torus lies flat by default — rings need `rotate([115,0,0])`, not `[18,0,0]`, to stand up and face forward. Goggles finally read as rings. |
| v12 | 0.872 | 0.085 | rings moved up (z 70 → 74) and made bigger, but the 2 mm lens discs sat flush with the dome and vanished — rings still read as empty circles |
| v13 | 0.872 | 0.085 | lens discs 2 → 5 mm thick so their backs reach into the dome and their fronts stand proud: solid aviation goggles, high on the forehead, no longer eyebrows |

The silhouette numbers plateaued at IoU ≈ 0.87 / MAE ≈ 0.085 from v6 on.
The two stubborn rows are structural, not fixable by tuning:

- **h8 ≈ −0.10** — the avatar's helmet is wider at the very crown than
  any sphere/ellipsoid; widening the dome further costs more IoU (aspect)
  than it buys in profile.
- **h95 ≈ +0.32** — the avatar's chest tapers to 0.55 of its max width at
  the crop bottom; the model's plump body is 0.87. Closing that gap would
  mean a radically slimmer body and would break the plump-bird look and
  the wing/tail/leg attachments. Accepted as a stylistic difference.

Landmark deltas at v11 (model − avatar, head-width units): eye spacing
0.000, eye width −0.030, beak length +0.065, beak height +0.019.
