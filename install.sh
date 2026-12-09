#!/usr/bin/env bash
set -euo pipefail

# Local installation script for CAD Studio (OpenSCAD Nightly + BOSL2 + Python verifier + Antigravity plugin)
# Usage:
#   ./install.sh            # Copy plugin into ~/.gemini/config/plugins/cad-studio
#   ./install.sh --symlink  # Symlink plugin/ into ~/.gemini/config/plugins/cad-studio (great for hacking on the plugin)

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DEST="${HOME}/.gemini/config/plugins/cad-studio"
USE_SYMLINK=0

if [[ "${1:-}" == "--symlink" ]]; then
  USE_SYMLINK=1
fi

echo "==> 1. Checking OpenSCAD..."
if command -v openscad >/dev/null 2>&1 || [[ -x "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD" ]] || [[ -x "/Applications/OpenSCAD (Nightly).app/Contents/MacOS/OpenSCAD" ]]; then
  echo "    OpenSCAD already installed."
else
  if [[ "$(uname -s)" == "Darwin" ]] && command -v brew >/dev/null 2>&1; then
    echo "    Installing OpenSCAD Nightly (Manifold backend) via Homebrew..."
    brew install --cask openscad@snapshot
  else
    echo "    WARNING: OpenSCAD not found. Install OpenSCAD Nightly (with Manifold backend) from https://openscad.org/downloads.html#snapshots"
  fi
fi

echo "==> 2. Checking BOSL2 library..."
if [[ -f "${REPO_DIR}/libraries/BOSL2/std.scad" ]]; then
  echo "    BOSL2 already present at libraries/BOSL2/."
else
  echo "    Downloading BOSL2 into libraries/BOSL2/..."
  mkdir -p "${REPO_DIR}/libraries"
  TMP_ZIP="$(mktemp /tmp/bosl2.XXXXXX.zip)"
  curl -fsSL -L "https://github.com/BelfrySCAD/BOSL2/archive/refs/heads/master.zip" -o "${TMP_ZIP}"
  unzip -q -o "${TMP_ZIP}" -d "${REPO_DIR}/libraries"
  rm -rf "${REPO_DIR}/libraries/BOSL2"
  mv "${REPO_DIR}/libraries/BOSL2-master" "${REPO_DIR}/libraries/BOSL2"
  rm -f "${TMP_ZIP}"
  echo "    BOSL2 installed."
fi

echo "==> 3. Setting up Python virtual environment (.venv)..."
if [[ ! -d "${REPO_DIR}/.venv" ]]; then
  python3 -m venv "${REPO_DIR}/.venv"
fi
"${REPO_DIR}/.venv/bin/pip" install --quiet --upgrade pip
"${REPO_DIR}/.venv/bin/pip" install --quiet -r "${REPO_DIR}/requirements.txt"
echo "    Python dependencies installed."

echo "==> 4. Installing Antigravity plugin -> ${PLUGIN_DEST}..."
mkdir -p "$(dirname "${PLUGIN_DEST}")"
if [[ "${USE_SYMLINK}" == "1" ]]; then
  rm -rf "${PLUGIN_DEST}"
  ln -s "${REPO_DIR}/plugin" "${PLUGIN_DEST}"
  echo "    Symlinked ${PLUGIN_DEST} -> ${REPO_DIR}/plugin"
else
  rm -rf "${PLUGIN_DEST}"
  cp -R "${REPO_DIR}/plugin" "${PLUGIN_DEST}"
  echo "    Copied plugin to ${PLUGIN_DEST}"
fi

echo "==> 5. Running verification smoke test on demo-bracket..."
"${REPO_DIR}/.venv/bin/python" "${REPO_DIR}/tools/cad_tool.py" verify demo-bracket --mode print_plate --expect-x 45 --expect-y 60 --expect-z 55

echo ""
echo "✅ CAD Studio installed!"
echo ""
echo "Next steps in Antigravity:"
echo "  1. Open Customizations / Plugins -> Installed"
echo "  2. Enable 'cad-studio' (restart Antigravity once if this is a fresh install so bundled skills load)"
echo "  3. Open the ⋮ menu in any conversation -> Extensions -> CAD Studio"
