# CAD Studio

A lightweight, local **AI-powered parametric CAD & 3D-printing studio** built for **Antigravity**, **OpenSCAD Nightly (Manifold)**, and **BOSL2** — inspired by [CADAM](https://github.com/Adam-CAD/CADAM), without any cloud backend, database, or external LLM API keys.

Describe objects in natural language, drop in reference photos or hand sketches, verify exact millimeter dimensions programmatically, refine parts for support-free 3D printing, tweak live parameter sliders right next to chat, and send models straight to **PrusaSlicer** in one click.

---

## Key Features

- **Natural Language, Photos & Hand Sketches → Parametric OpenSCAD + BOSL2** — deterministic, exact-millimeter geometry you can diff, version, and fork cleanly in Git.
- **Interactive Antigravity Sidecar Panel (`CAD Studio`)**:
  - Offline **Three.js** 3D viewport with camera presets (`Iso`, `Front`, `Right`, `Top`, `Fit`).
  - Toggleable **printer build-volume grid** (default: **Original Prusa MK3.9S HF0.4** `250 × 210 × 220 mm`).
  - **Patch-based Overhang Inspector**: clusters contiguous $>60^\circ$ triangles so small bridgeable screw holes stay quiet while real unsupported shelves/ledges warn with exact patch dimensions (`W × L mm`), plus a 3D overhang heatmap overlay.
  - **Z Cross-Section Slicer** plane to inspect internal walls, spars, ribs, and clearances.
  - **Auto-extracted Parametric Sliders** from OpenSCAD Customizer annotations — live-compiles in ~200 ms via OpenSCAD's Manifold engine, saves back to `design.scad`, manages `presets.json`, and forks designs.
  - **One-click Open in PrusaSlicer** — compiles your active mode & slider settings to binary STL and opens it directly in your local PrusaSlicer app.
  - **Live Auto-Reload** whenever your agent edits `design.scad` in chat.
- **Built-in Two-Phase 3D Printing Workflow (Bundled Agent Skills)**:
  1. **Phase 1 (`cad-design`)**: Turns descriptions/sketches into parametric BOSL2 models, verifies exact $X \times Y \times Z$ dimensions with `trimesh`, and renders a 4-view (`ISO / FRONT / RIGHT / TOP`) contact sheet for visual self-inspection before presenting to you.
  2. **Phase 2 (`3dp-production-refinement`)**: Dedicated DFM pass for your printer — audits overhangs, bed fit, extrusion-width wall multiples, clearances, and orientation; splits hard-to-print models with alignment joinery (dovetails, 1.75 mm filament dowel sockets, rabbet lips); converts horizontal holes to 45° teardrops; and exports verified printable STLs.

### Included Demo: `demo-bracket`

| Upright Single-Piece (`print_plate`, `0.0 mm²` severe overhang) | Max-Strength Split (`print_plate_strong`, 1.75 mm filament dowel pins) |
| :---: | :---: |
| ![Demo Bracket Upright](designs/demo-bracket/renders/demo-bracket_print_plate_sheet.png) | ![Demo Bracket Split](designs/demo-bracket/renders/demo-bracket_print_plate_strong_sheet.png) |

### More designs

- **`gromit`** — a canary test-pilot figurine (the assistant's avatar), built
  Dec 9, 2026. `47.0 × 51.9 × 84.2 mm`, watertight, single body, ~46 g PLA,
  printable support-free via `print_plate` (68 mm base disc). Includes a
  likeness evaluator (`designs/gromit/eval/`) that scores the model against
  the avatar in a head-and-shoulders view (silhouette IoU 0.872,
  width-profile error 0.085) and drove the iterations from v4 to v14.
  Presets: desk-buddy 1.25×, mini 0.6×.
- **WebCAD ports** (`designs/webcad-*`, Dec 9, 2026) — four WebCAD
  ArchScript samples translated to OpenSCAD/BOSL2, with the lessons folded
  back into the `cad-design` skill (see `webcad-samples/README.md`):
  - `webcad-bracket-family` — parametric flat bracket, small/medium/large
    presets (40/60/80 mm), counterbored mounting hole.
  - `webcad-gear-pair` — 20T/40T spur pair, module 2. The WebCAD original
    FAILS its own build (5 mm tooth interference); the port fixes the mesh
    with true BOSL2 involute teeth, corrected center distance 60.5 mm,
    0.3 mm backlash and 4.5° half-pitch phasing — zero overlap verified
    numerically on the exported STL.
  - `webcad-m12-bolt-nut` — M12 × 1.75 printable bolt and nut (BOSL2
    threading, 0.20 mm diametral clearance). The WebCAD build never
    returned for this one (thread geometry exceeds the build timeout).
  - `webcad-wall-bracket` — L-bracket with rib; print plate laid on its
    back for zero overhang. WebCAD FEA reference: 7.49 MPa max von Mises,
    0.124 mm displacement at 200 N tip load (Al 6061, SF ~37).

The `cessna-c152` design (assembled 234.8 × 303.9 × 83.5 mm, 23 bodies)
exceeds the bed and still needs its Phase 2 split before printing.

---

## Installation

### Prerequisites
- **macOS** (tested on Apple Silicon with Homebrew; Linux/Windows also work with manual OpenSCAD install)
- **Python 3.10+**
- **[Antigravity](https://antigravity.google/)** (for the interactive sidecar panel and bundled skills)
- **PrusaSlicer** *(optional — enables one-click **Open in PrusaSlicer**)*

### Quick Install (Recommended)

```bash
git clone https://github.com/cbellingan/cad-studio.git
cd cad-studio
chmod +x install.sh
./install.sh
```

> **Tip for plugin development:** Run `./install.sh --symlink` instead of `./install.sh` to symlink `~/.gemini/config/plugins/cad-studio` directly to `./plugin` so edits inside this repo take effect immediately.

What `install.sh` does:
1. Installs **OpenSCAD Nightly** (`brew install --cask openscad@snapshot`) with the fast **Manifold** geometry backend.
2. Downloads **BOSL2** into `libraries/BOSL2/`.
3. Creates a local Python `.venv` and installs `trimesh`, `numpy`, and `pillow` (`requirements.txt`).
4. Installs the **`cad-studio` Antigravity plugin** (sidecar viewer + `cad-design` & `3dp-production-refinement` skills + rules) into `~/.gemini/config/plugins/cad-studio/`.
5. Runs a verification smoke test on `designs/demo-bracket`.

### Enable the Plugin in Antigravity

1. Open **Plugins** (or **Customizations**) in the left sidebar and go to the **Installed** tab.
2. Find **`cad-studio`** and enable it. *(If this is a fresh install, restart Antigravity once so the newly discovered bundled skills load.)*
3. Open this repository as your workspace, open the **⋮** menu in the top right of a conversation, and select **Extensions → CAD Studio** to open the live 3D viewer in the side pane.

### Using CAD Studio with Muse

The same workflow runs under Muse, from `muse/` — a mirror of the Antigravity
plugin with the same two skills (`cad-design`, `3dp-production-refinement`)
and the same verify-then-inspect rules, adapted for Muse. The Antigravity
sidecar viewer has no Muse equivalent; Muse presents the 4-view contact sheet
image and the exported STL files instead.

```bash
# 1. Toolchain: OpenSCAD Nightly (Manifold) + BOSL2 + Python venv
#    (same steps as the manual install above; on a headless Linux box,
#    point OPENSCAD_BIN at the OpenSCAD binary and run sheet renders
#    under xvfb-run -a — see muse/README.md)
# 2. Install the Muse skills
cp -R muse/skills/cad-design muse/skills/3dp-production-refinement ~/workspace/custom-skills/
# 3. Verify
.venv/bin/python tools/cad_tool.py verify demo-bracket --mode print_plate --expect-x 45 --expect-y 60 --expect-z 55
```

A root `AGENTS.md` routes agents to the right tree (`plugin/` for Antigravity,
`muse/` for Muse). When the CAD method changes, update both trees — only the
agent-specific parts (tool names, install paths, presentation) differ.

### Manual Installation (Alternative)

If you prefer installing each component manually:

```bash
# 1. Install OpenSCAD Nightly (Manifold backend)
brew install --cask openscad@snapshot

# 2. Download BOSL2
mkdir -p libraries
curl -fsSL -L https://github.com/BelfrySCAD/BOSL2/archive/refs/heads/master.zip -o /tmp/bosl2.zip
unzip -q /tmp/bosl2.zip -d libraries && mv libraries/BOSL2-master libraries/BOSL2 && rm /tmp/bosl2.zip

# 3. Create Python venv
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt

# 4. Install Antigravity plugin
mkdir -p ~/.gemini/config/plugins
cp -R plugin ~/.gemini/config/plugins/cad-studio
```

---

## Configuring Your 3D Printer

Edit [`printer_profile.json`](printer_profile.json) to match your machine. Defaults are extracted from PrusaSlicer for an **Original Prusa MK3.9S (`HF0.4` nozzle)**:

- **Build Volume**: `250 × 210 × 220 mm`
- **Nozzle / Extrusion Width**: `0.40 mm` / `0.45 mm`
- **Clearances**: `0.12 mm` press-fit, `0.20 mm` snug joint, `0.30 mm` sliding fit

Both the sidecar 3D bed grid and `tools/cad_tool.py verify` read `printer_profile.json` automatically.

---

## Repository Structure

```text
cad-studio/
├── AGENTS.md                          # Agent router: plugin/ for Antigravity, muse/ for Muse
├── install.sh                         # One-command local setup & plugin installer
├── requirements.txt                   # Python verification dependencies (trimesh, numpy, pillow)
├── printer_profile.json               # Printer bed volume, nozzle, extrusion widths & clearances
├── tools/
│   └── cad_tool.py                    # CLI: build, verify, sheet, params, export-parts, fork
├── designs/
│   ├── demo-bracket/                  # Starter verified design (upright & split print modes)
│   │   ├── design.scad
│   │   ├── spec.md
│   │   ├── presets.json
│   │   └── renders/
│   ├── gromit/                        # Canary test-pilot figurine + likeness evaluator
│   ├── cessna-c152/                   # C152 model (assembled, exceeds bed — Phase 2 pending)
│   ├── webcad-bracket-family/         # WebCAD port: parametric bracket family
│   ├── webcad-gear-pair/              # WebCAD port: 20T/40T spur pair (mesh fixed)
│   ├── webcad-m12-bolt-nut/           # WebCAD port: M12 printable bolt + nut
│   └── webcad-wall-bracket/           # WebCAD port: L-bracket (FEA reference in spec)
├── webcad-samples/                    # WebCAD ArchScript sources + build verdicts (see its README)
├── libraries/                         # BOSL2 downloaded here by install.sh (gitignored)
├── plugin/                            # Antigravity plugin source (installed to ~/.gemini/config/plugins/cad-studio)
│   ├── plugin.json
│   ├── assets/logo.svg
│   ├── rules/AGENTS.md
│   ├── skills/
│   │   ├── cad-design/SKILL.md
│   │   └── 3dp-production-refinement/SKILL.md
│   └── sidecars/viewer/               # Offline Three.js + Node.js SidecarApp panel
│       ├── sidecar.json
│       ├── main.mjs
│       ├── index.html
│       ├── app.js
│       ├── styles.css
│       └── three-bundle.js
└── muse/                              # Muse mirror of the Antigravity plugin (same skills + rules, Muse-adapted)
    ├── README.md
    ├── rules/AGENTS.md
    └── skills/
        ├── cad-design/SKILL.md
        └── 3dp-production-refinement/SKILL.md
```

---

## CLI Quick Reference

```bash
# List designs in designs/
.venv/bin/python tools/cad_tool.py list

# Verify dimensions, watertightness, bed fit, and contiguous overhang patches
.venv/bin/python tools/cad_tool.py verify demo-bracket --mode print_plate --expect-x 45 --expect-y 60 --expect-z 55

# Render 4-view inspection contact sheet (ISO / FRONT / RIGHT / TOP)
.venv/bin/python tools/cad_tool.py sheet demo-bracket --mode print_plate

# Export and verify all printable modes in design.scad
.venv/bin/python tools/cad_tool.py export-parts demo-bracket

# Fork an existing design into a new independent variant
.venv/bin/python tools/cad_tool.py fork demo-bracket heavy-bracket
```
