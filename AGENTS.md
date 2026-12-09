# CAD Studio — Agent Router

This repo ships the same CAD workflow for two agents. Pick the tree that matches
the agent you are, and ignore the other one.

- **Google Antigravity** — use `plugin/` (plugin manifest, bundled skills,
  rules, and the sidecar 3D viewer). Install with `./install.sh`. See
  `README.md` for the Antigravity setup.
- **Muse** — use `muse/` (Muse-adapted skills and rules). See
  `muse/README.md` for setup. The Antigravity sidecar viewer does not exist
  in Muse; present the 4-view contact sheet image and the exported STL files
  instead.

Shared, agent-neutral parts of the repo (same for both):

- `tools/cad_tool.py` — the verification CLI both agents drive
  (`verify`, `sheet`, `export-parts`, `fork`, `params`, `build`).
- `designs/` — parametric designs (`design.scad`, `spec.md`, `presets.json`,
  `renders/`, `exports/`).
- `printer_profile.json` — the target printer both agents build for
  (Prusa MK3.9S HF0.4, 250 x 210 x 220 mm).

Rules that apply in either tree: after every edit to a `design.scad`, run
`tools/cad_tool.py verify` and `tools/cad_tool.py sheet`, and visually inspect
the rendered 4-view contact sheet before presenting the design to the user.
