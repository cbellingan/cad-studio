# Gromit — Canary Test Pilot Figurine

A desk figurine of Gromit: a plump, grumpy little yellow canary wearing a
brown leather aviator helmet with goggles pushed up, a beige scarf, folded
wings, tail feathers, and three-toed feet. Modelled from the active avatar
(`workspace/avatars/avatar-1796829295679712554-0.webp`): pale yellow body and
head, orange beak, heavy brow angled down toward the centre, helmet with ear
flaps and chin strap + buckle, scarf knot with two tails at the chest.

## Verified dimensions (Dec 9, 2026 — v13)

| Mode | Bounding Box (X × Y × Z) | Watertight | Bodies | Bed Fit | Mass |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `assembled` | `46.96 × 51.94 × 84.20 mm` | Yes | 1 | PASS | ~46 g PLA @ 20% infill |
| `print_plate` (on 68 mm base disc) | `68.00 × 68.00 × 87.20 mm` | Yes | 1 | PASS | ~51 g PLA @ 20% infill |

## Likeness eval (see `eval/`)

`eval/eval_likeness.py` scores the model against the active avatar in a
head-and-shoulders view: silhouette IoU, width-profile MAE, key widths at
8 heights, and colour landmarks (pupil spacing, eye width, beak) in
head-width units. It drove the v5–v13 iterations:

| | v4 (baseline) | v13 |
| :--- | :--- | :--- |
| Silhouette IoU | 0.851 | **0.872** |
| Width-profile MAE | 0.165 | **0.085** |
| Beak length delta | +0.266 (2.7× too long) | +0.065 |
| Eye spacing delta | +0.178 | 0.000 |

What the eval caught: the beak was 2.7× too long (16 → 9 mm), the eyes
were too far apart (±9.5 → ±6.6), the head was narrower than the body
(head r 19 → 20.5, body r 21 → 17.5), the brow was a fat bar (r 2.7 →
1.9), the scarf was a fat collar, and — the best catch — the goggle rings
were lying flat: a torus lies horizontal by default, so `rotate([18,0,0])`
left them near-horizontal and they read as thin arcs for seven versions.
Standing them up needs `rotate([115,0,0])` (90° + 25° lean-back). Then
Carl's note (Dec 9): the rings still read as eyebrows — too low and too
thin. v12/v13 moved them up onto the dome (z 70 → 74), made them bigger
(14 mm) and filled them with solid lens discs (5 mm thick so they stand
proud of the dome instead of vanishing flush with it). Now they read as
aviation goggles.

Known remaining differences (structural, accepted): the avatar's helmet
is wider at the very crown (h8 −0.10) and its chest tapers much faster
below the scarf (h95 +0.32) — the model stays a plump bird.

## Production Print Plan (Phase 2, Dec 9, 2026 — v14)

**Verdict: printable as a single piece, no supports, no split.** The bird
fits the bed with huge margin (47 × 52 × 84 mm vs 250 × 210 × 220 mm),
is watertight, one body, and every severe overhang patch was traced to its
source (see the overhang section above): all of them are narrow rings or
strips (face-opening ceiling, strap/scarf undersides — each a ≤5 mm bridge,
well under the 25 mm max) or smooth convex curves (belly bottom 163 mm²,
tail tip), plus the foot pads at the bed. No flat ledge anywhere wider
than a bridge span. The 4.98% severe-overhang figure is above the skill's
1–2% guideline for flat ledges, but it measures curved organic surface,
not ledges — explicitly noted, not hidden.

**No split.** A neck split (under the scarf, where a seam would hide)
was considered and rejected: the overhangs are one-sided and smooth, the
head's jaw underside is not a significant patch, and a split would add
alignment pins, glue-up, and a second print for no measured gain.

**Changes in v14 (Phase 2):** the `print_plate` base disc got a 0.4 mm
45° bottom chamfer (elephant's-foot lip). The assembled model is
unchanged from v13 — the likeness eval scores carry over.

**Recommended print:** `print_plate` mode (bird on the 68 mm base disc).
The assembled mode's bed contact is only the feet (59 mm²) — if printing
it bare, use a brim.

| | |
|---|---|
| Slicer preset | `0.20mm STRUCTURAL @MK4S HF0.4` |
| Material | PLA |
| Perimeters | 3 (1.35 mm walls; thinnest feature is the 2.0 mm goggle strap) |
| Infill | 20% gyroid |
| Supports | None |
| Brim | None on `print_plate`; brim if printing `assembled` bare |
| Bed contact | 3,537 mm² (`print_plate`), 59 mm² (`assembled`) |
| Mass | ~52 g PLA @ 20% (`print_plate`), ~46 g (`assembled`) |
| Assembly | None — single piece (plus the base disc in `print_plate` mode) |

**Print settings note:** the goggle lens discs are tilted 25° and their
lower rims are the steepest small overhang on the model; expect a faint
layer line there, not a failure. The belly bottom and scarf underside may
show minor roughness on their lowest layers.

## Overhang evaluation (measured, not guessed)

`verify` reports SEVERE: 740 mm² >60° (v13; was 837 mm² at v4). Patch-level analysis
(`overhang_patches.py` in `~/workspace/cad-space-data/`, run against the
assembled STL) locates every significant patch:

- **198 mm² — belly bottom** (17.2×16.4 mm): the bottom cap of
  the body ellipsoid. Smooth convex curve, 2.4 mm tall — prints support-free
  on FDM with only cosmetic roughness on the lowest layers (each layer steps
  out <0.2 mm). Not a flat ledge.
- **212 mm² — scarf underside** (z 43.9–44.5): the bottom of the scarf tube.
  Same story: a 0.6 mm-tall band of a small curved tube, prints fine.
- **57 mm² ×2 — foot-pad bottom edges** (z 0–1.1): right at the bed, first-
  layer squish handles it.
- **42 mm² — tail tip underside; 24 mm² — goggle-strap underside;
  19 mm² — beak underside; 15 mm² ×2 — wing bottom tips; 13 mm² ×2 —
  helmet face-opening rim; 9 mm² — toes.** All small curved patches.

No flat horizontal ledges anywhere. Verdict: printable as-is, no supports
required, with minor roughness possible under the belly and scarf. If Carl
wants a guaranteed-clean print, Phase 2 (`3dp-production-refinement`) is the
next step: supports strategy, orientation, or a split.

## Render notes

- The contact sheet's `FRONT (+Y)` panel actually shows the **back** of the
  model: `cad_tool.py`'s camera strings are view directions, so `(90,0,0)`
  puts the camera at −Y. The true front view (camera `90,0,180`) was rendered
  separately and shows the grumpy face (brow + eyes) clearly. The beak is
  nearly invisible head-on — a forward-pointing cone foreshortens to its tip
  disc under flat light — but reads clearly in ISO / side views. Not a model
  defect.
- The thin brown streak on the left cheek in ISO renders is the shadow in the
  tight groove where the helmet's face-opening rim meets the head — a real
  panel line, not a mesh error.

## Modes

- `assembled` — the bird upright, standing on its feet (single part).
- `print_plate` — same bird on a flat 68 mm base disc for bed adhesion.

## Print notes (Phase 1 — design only, Phase 2 refinement still to do)

- Designed upright, single merged body; all features overlap 0.2–0.5 mm
  into their neighbours so the mesh is one watertight part.
- Known overhang risks to check in verify: beak underside, tail underside,
  helmet skirt at the back, scarf torus underside. All are small patches;
  if severe (>60°) area is large, raise the tail angle / flatten the scarf.
- Single material. Eyes, brow, goggles and buckle are raised geometry, so
  they read in one colour; a multi-material / painted version would use
  separate parts for helmet, scarf and beak.
- Feet and toes are ≥ 2.4 mm thick (≥ 5 extrusion widths at 0.45 mm).

## Presets

- `default` — scale 1.0, everything on.
- `desk-buddy` — scale 1.25 (~106 mm tall).
- `mini` — scale 0.6 (~51 mm tall).
