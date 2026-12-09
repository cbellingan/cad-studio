# Demo Bracket — Phase 2 Production Specification

A parametric gusseted 90° mounting bracket refined for support-free printing on the **Original Prusa MK3.9S (`HF0.4` nozzle)**.

## Verified Dimensions & Printability Audit

| Mode | Bounding Box (X × Y × Z) | Watertight | MK3.9S Bed Fit (250×210×220) | Severe Overhangs (>60°) |
| :--- | :--- | :---: | :---: | :---: |
| `print_plate` (Upright, Single-Piece) | `45.00 × 60.00 × 55.00 mm` | Yes | PASS | **0.0 mm² (0.0%)** |
| `print_plate_strong` (Max-Strength Split) | `120.00 × 60.00 × 22.50 mm` | Yes | PASS | **0.0 mm² (0.0%)** |
| `part_left` / `part_right` (Individual Halves) | `55.00 × 60.00 × 22.50 mm` | Yes | PASS | **0.0 mm² (0.0%)** |

## What Was Refined in Phase 2 (DFM)

1. **Eliminated Gusset Undercut Shelf (`29.14 mm²` → `0.00 mm²`)**: Re-seated both side gussets cleanly inside the base chamfer margin so zero mid-air ledges remain above the bottom relief chamfer.
2. **Added Inner 90° Corner Stress-Relief Rib**: Reduces stress concentration at the inside root of the L-bend.
3. **45° Teardrop Horizontal Mounting Holes**: Every horizontally printed bore uses a 45° teardrop crest pointing upward (`+Z`) on the build plate so M4/M5 hardware slides in cleanly with no top-arc droop.
4. **Added Max-Strength Split Option (`print_plate_strong`)**:
   - Splits symmetrically down the centerline into `part_left` and `part_right`, laying both halves flat on their outer gusset faces so continuous X-Y perimeters wrap around the 90° corner (maximum cantilever bending strength).
   - Includes **5 alignment pin sockets** (`pin_hole_diameter = 1.90 mm`, `6 mm` deep per half) sized for snippets of raw `1.75 mm` filament as precision dowel pins during CA/epoxy glue-up.
   - Replaces the vertical curved corner radius with a self-supporting 45° chamfer on the bed edge so severe overhangs stay at `0.00 mm²`.

## Recommended PrusaSlicer Settings (MK3.9S HF0.4)

- **Print Preset**: `0.20mm STRUCTURAL @MK4S HF0.4`
- **Perimeters**: `4` (`1.80 mm` walls; flange thickness `5.4 mm` = 12 extrusion widths)
- **Infill**: `20%–25% Gyroid`
- **Supports / Brim**: **None**
- **Material**: PLA (rigid/indoor) or PETG (functional/tougher)
- **Assembly (`print_plate_strong`)**: Cut five `10–11 mm` snippets of raw `1.75 mm` filament, dry-fit both halves on the pins, then bond along the flat centerline seam with medium CA glue or 2-part epoxy.
