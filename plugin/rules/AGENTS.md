# CAD Studio & 3D Printing Rules

When creating, editing, or refining 3D CAD models (`.scad`) in a CAD Studio workspace:

1. **Always verify geometry and dimensions programmatically.** After editing any `design.scad`, run `tools/cad_tool.py verify <design>` and confirm the measured $X \times Y \times Z$ bounding box matches requested dimensions, the mesh is watertight, and it fits the target printer bed (`printer_profile.json`).
2. **Always visually inspect your work before presenting it.** Run `tools/cad_tool.py sheet <design>` and view the rendered 4-view PNG contact sheet with `view_file` to catch orientation mistakes, misaligned holes, seam notches, or floating parts.
3. **Separate Design from Production Refinement.**
   - In **Phase 1 (Design)**, prioritize clean parametric geometry, BOSL2 primitives, accurate dimensions, and clear Customizer sliders.
   - Once the user is happy with the design (or asks to make it printable), run **Phase 2 (`3dp-production-refinement`)** targeting the configured printer (`Original Prusa MK3.9S HF0.4`, `250 × 210 × 220 mm`).
4. **Surface the interactive CAD Studio viewer.** Whenever a design is created or updated and the `cad-studio` plugin is enabled, include a clickable `[CAD Studio](sidecar://cad-studio/viewer/)` link so the user can inspect the 3D model and tweak sliders live.
