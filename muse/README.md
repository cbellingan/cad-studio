# CAD Studio on Muse

The same parametric CAD and 3D-printing workflow as the Antigravity plugin,
adapted for Muse. The Antigravity tree under `plugin/` is untouched; this
directory is the Muse counterpart, mirroring its shape.

```text
muse/
├── README.md                          # This file: setup and mapping
├── rules/AGENTS.md                    # Rules Muse follows on CAD work
└── skills/
    ├── cad-design/SKILL.md            # Phase 1: parametric design
    └── 3dp-production-refinement/SKILL.md  # Phase 2: printability (DFM)
```

## Mapping to the Antigravity plugin

| Antigravity (`plugin/`) | Muse (`muse/`) | Notes |
| --- | --- | --- |
| `skills/cad-design/SKILL.md` | `skills/cad-design/SKILL.md` | Same design method; Muse paths and presentation adapted |
| `skills/3dp-production-refinement/SKILL.md` | `skills/3dp-production-refinement/SKILL.md` | Same DFM method; Muse paths and presentation adapted |
| `rules/AGENTS.md` | `rules/AGENTS.md` | Same verify-then-inspect loop; no sidecar link in Muse |
| `sidecars/viewer/` | — | Antigravity-only. In Muse, present the 4-view contact sheet image and the exported STL files instead |
| `plugin.json` | — | Antigravity plugin manifest; Muse skills are installed as custom skills (below) |

## Setup

### 1. Toolchain

Muse needs the same local toolchain Antigravity uses: OpenSCAD Nightly
(Manifold backend), BOSL2, and the Python verifier dependencies.

```bash
# OpenSCAD Nightly (Manifold backend) + BOSL2 + Python venv
# macOS: brew install --cask openscad@snapshot (same as Antigravity)
# Linux VM (verified): OpenSCAD nightly AppImage, extracted, with libEGL/libOpenGL
#   available, then:
export OPENSCAD_BIN=$HOME/.local/bin/openscad

# BOSL2 (same as install.sh step 2)
mkdir -p libraries
curl -fsSL -L https://github.com/BelfrySCAD/BOSL2/archive/refs/heads/master.zip -o /tmp/bosl2.zip
unzip -q -o /tmp/bosl2.zip -d libraries && mv libraries/BOSL2-master libraries/BOSL2

# Python verifier
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

### 2. Install the Muse skills

Copy this directory's skills into Muse's custom skills:

```bash
cp -R muse/skills/cad-design muse/skills/3dp-production-refinement ~/workspace/custom-skills/
```

Each skill ships with a `skill.yaml` (name, description, prompt inclusion)
beside its `SKILL.md`, matching the Muse custom-skill layout.

### 3. Verify

```bash
export OPENSCAD_BIN=$HOME/.local/bin/openscad   # or wherever OpenSCAD lives
.venv/bin/python tools/cad_tool.py verify demo-bracket --mode print_plate \
  --expect-x 45 --expect-y 60 --expect-z 55
xvfb-run -a .venv/bin/python tools/cad_tool.py sheet demo-bracket --mode print_plate
```

The `sheet` command renders PNGs with OpenGL, so it needs a display. On a
headless Linux machine run it under `xvfb-run -a`. On macOS it renders
directly. The `verify` command (STL compile plus mesh analysis) needs no
display.

### 4. Rules

Load `muse/rules/AGENTS.md` as the standing rules for CAD work: verify
programmatically after every `design.scad` edit, visually inspect the 4-view
contact sheet before presenting, keep Phase 1 (design) separate from Phase 2
(production refinement), and hand the user the contact sheet plus STL files.

## Keeping the two trees in sync

When the CAD method changes (new BOSL2 convention, new DFM rule, new
verifier check), update **both** `plugin/skills/...` and
`muse/skills/...`, and both `plugin/rules/AGENTS.md` and
`muse/rules/AGENTS.md`. Only the agent-specific parts differ (tool names,
install paths, and how results are presented); the geometry and printability
knowledge is shared.
