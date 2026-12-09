// Backend for the CAD Studio Antigravity UI Extension.
//
// Serves a Three.js parametric 3D viewer, compiles local OpenSCAD designs using
// OpenSCAD Nightly (--backend=Manifold), extracts Customizer parameters,
// computes verified dimensions & overhang printability metrics, saves parameter
// updates/presets, forks designs, and exports directly to PrusaSlicer.

import { execFileSync, spawn } from 'node:child_process';
import {
  cpSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  statSync,
  unlinkSync,
  writeFileSync,
} from 'node:fs';
import { homedir } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Response, SidecarApp } from 'sidecar_sdk';

const HERE = dirname(fileURLToPath(import.meta.url));
const DATA_DIR = process.env.ANTIGRAVITY_EXECUTABLE_DATA_DIR || join(HERE, '.data');

const DEFAULT_PRINTER = {
  name: 'Original Prusa MK3.9S HF0.4 nozzle',
  bed_mm: { x: 250, y: 210, z: 220 },
  nozzle_mm: 0.4,
  extrusion_width_mm: 0.45,
  overhang_max_deg: 45,
  overhang_severe_deg: 60,
};

const app = new SidecarApp();

// ---------------------------------------------------------------------------
// Static & Vendor Assets
// ---------------------------------------------------------------------------

const readLocal = (rel) => readFileSync(join(HERE, rel), 'utf8');

app.page('/', () => readLocal('index.html'));
app.page('/three-bundle.js', () => readLocal('three-bundle.js'));
app.page('/app.js', () => readLocal('app.js'));
app.api(
  '/styles.css',
  () => new Response(readLocal('styles.css'), { contentType: 'text/css; charset=utf-8' }),
  'GET'
);

// ---------------------------------------------------------------------------
// Tool & Path Helpers
// ---------------------------------------------------------------------------

function findOpenSCAD() {
  const candidates = [
    process.env.OPENSCAD_BIN,
    '/Applications/OpenSCAD (Nightly).app/Contents/MacOS/OpenSCAD',
    '/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD',
    '/opt/homebrew/bin/openscad',
    '/usr/local/bin/openscad',
    '/usr/bin/openscad',
  ].filter(Boolean);

  for (const c of candidates) {
    if (existsSync(c)) return c;
  }
  return 'openscad';
}

function findPrusaSlicerApp() {
  const candidates = [
    '/Applications/Original Prusa Drivers/PrusaSlicer.app',
    '/Applications/PrusaSlicer.app',
  ];
  for (const c of candidates) {
    if (existsSync(c)) return c;
  }
  return null;
}

const LAST_WS_FILE = join(DATA_DIR, 'last_workspace.json');

function saveLastWorkspace(dirPath) {
  try {
    mkdirSync(DATA_DIR, { recursive: true });
    writeFileSync(LAST_WS_FILE, JSON.stringify({ workspaceDir: dirPath }), 'utf8');
  } catch {
    // Ignore persistence errors
  }
}

function discoverFallbackWorkspace() {
  if (existsSync(LAST_WS_FILE)) {
    try {
      const saved = JSON.parse(readFileSync(LAST_WS_FILE, 'utf8'));
      if (saved?.workspaceDir && existsSync(saved.workspaceDir)) {
        return saved.workspaceDir;
      }
    } catch {
      // Ignore corrupt file
    }
  }
  const agyRoot = join(homedir(), 'Documents', 'antigravity');
  if (existsSync(agyRoot)) {
    let bestDir = null;
    let bestMtime = -1;
    for (const entry of readdirSync(agyRoot, { withFileTypes: true })) {
      if (!entry.isDirectory()) continue;
      const candidate = join(agyRoot, entry.name);
      const designs = listWorkspaceDesigns(candidate);
      if (designs.length > 0 && designs[0].mtimeMs > bestMtime) {
        bestMtime = designs[0].mtimeMs;
        bestDir = candidate;
      }
    }
    if (bestDir) return bestDir;
  }
  return null;
}

function resolveWorkspaceDir(workspaceUri) {
  if (workspaceUri && typeof workspaceUri === 'string' && workspaceUri.trim()) {
    const dirPath = workspaceUri.startsWith('file://')
      ? fileURLToPath(workspaceUri)
      : resolve(workspaceUri);
    if (existsSync(dirPath)) {
      saveLastWorkspace(dirPath);
      return dirPath;
    }
  }
  const fallback = discoverFallbackWorkspace();
  if (fallback) return fallback;
  throw new Error('No CAD workspace found. Open a workspace containing designs/<name>/design.scad.');
}

function loadPrinterProfile(workspaceDir) {
  const profilePath = join(workspaceDir, 'printer_profile.json');
  if (existsSync(profilePath)) {
    try {
      return { ...DEFAULT_PRINTER, ...JSON.parse(readFileSync(profilePath, 'utf8')) };
    } catch {
      return DEFAULT_PRINTER;
    }
  }
  return DEFAULT_PRINTER;
}

function listWorkspaceDesigns(workspaceDir) {
  const designsRoot = join(workspaceDir, 'designs');
  const results = [];

  if (existsSync(designsRoot)) {
    for (const entry of readdirSync(designsRoot, { withFileTypes: true })) {
      if (!entry.isDirectory()) continue;
      const scadPath = join(designsRoot, entry.name, 'design.scad');
      if (!existsSync(scadPath)) continue;
      const st = statSync(scadPath);
      results.push({
        id: entry.name,
        label: entry.name,
        scadPath,
        dirPath: join(designsRoot, entry.name),
        mtimeMs: st.mtimeMs,
      });
    }
  }

  // Fallback: top-level .scad files directly inside workspace
  if (results.length === 0 && existsSync(workspaceDir)) {
    for (const entry of readdirSync(workspaceDir, { withFileTypes: true })) {
      if (!entry.isFile() || !entry.name.endsWith('.scad')) continue;
      const scadPath = join(workspaceDir, entry.name);
      const st = statSync(scadPath);
      results.push({
        id: entry.name,
        label: entry.name,
        scadPath,
        dirPath: workspaceDir,
        mtimeMs: st.mtimeMs,
      });
    }
  }

  results.sort((a, b) => b.mtimeMs - a.mtimeMs);
  return results;
}

function resolveDesignPaths(workspaceDir, designId) {
  const all = listWorkspaceDesigns(workspaceDir);
  const found = all.find((d) => d.id === designId);
  if (!found) {
    throw new Error(`Design "${designId}" not found in workspace.`);
  }
  return found;
}

function buildOpenSCADEnv(workspaceDir) {
  const env = { ...process.env };
  const libPaths = [];
  const wsLibs = join(workspaceDir, 'libraries');
  if (existsSync(wsLibs)) libPaths.push(wsLibs);
  const userLibs = join(homedir(), 'Documents', 'OpenSCAD', 'libraries');
  if (existsSync(userLibs)) libPaths.push(userLibs);
  if (env.OPENSCADPATH) libPaths.push(env.OPENSCADPATH);
  env.OPENSCADPATH = libPaths.join(process.platform === 'win32' ? ';' : ':');
  return env;
}

function formatScadOverride(val) {
  if (typeof val === 'boolean') return val ? 'true' : 'false';
  if (typeof val === 'number' && Number.isFinite(val)) return String(val);
  const str = String(val ?? '');
  if (str === 'true' || str === 'false') return str;
  if (str !== '' && !Number.isNaN(Number(str)) && /^-?\d+(\.\d+)?$/.test(str.trim())) {
    return str.trim();
  }
  const escaped = str.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
  return `"${escaped}"`;
}

// ---------------------------------------------------------------------------
// OpenSCAD Customizer Parameter Parser & Writer
// ---------------------------------------------------------------------------

function parseCustomizerParams(scadText) {
  const params = [];
  let section = 'Parameters';
  let pendingDesc = [];

  const tabRe = /^\s*\/\*\s*\[([^\]]+)\]\s*\*\/\s*$/;
  const assignRe = /^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([^;]+?)\s*;\s*(?:\/\/\s*(.*))?$/;
  const stopRe = /^\s*(module|function)\s+/;

  const lines = scadText.split(/\r?\n/);
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (stopRe.test(line)) break;

    const mTab = tabRe.exec(line);
    if (mTab) {
      const name = mTab[1].trim();
      if (name.toLowerCase() === 'hidden') break;
      section = name;
      pendingDesc = [];
      continue;
    }

    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('include ') || trimmed.startsWith('use ')) {
      if (!trimmed) pendingDesc = [];
      continue;
    }
    if (trimmed.startsWith('//')) {
      pendingDesc.push(trimmed.replace(/^\/+\s*/, '').trim());
      continue;
    }

    const m = assignRe.exec(line);
    if (!m) {
      pendingDesc = [];
      continue;
    }

    const name = m[1];
    const rawVal = m[2].trim();
    const trailing = (m[3] || '').trim();
    if (name.startsWith('$') || name.startsWith('_')) {
      pendingDesc = [];
      continue;
    }

    const param = {
      name,
      section,
      line: i + 1,
      description: pendingDesc.join(' ').trim(),
    };
    pendingDesc = [];

    if (rawVal === 'true' || rawVal === 'false') {
      param.type = 'boolean';
      param.value = rawVal === 'true';
    } else if (
      (rawVal.startsWith('"') && rawVal.endsWith('"')) ||
      (rawVal.startsWith("'") && rawVal.endsWith("'"))
    ) {
      param.type = 'string';
      param.value = rawVal.slice(1, -1);
    } else if (/^-?\d+(\.\d+)?$/.test(rawVal)) {
      param.type = 'number';
      param.value = Number(rawVal);
    } else {
      // Derived expression — not a user-editable parameter
      continue;
    }

    const mAnn = /\[([^\]]+)\]/.exec(trailing);
    if (mAnn) {
      const inner = mAnn[1].trim();
      if (inner.includes(':') && param.type === 'number') {
        const parts = inner.split(':').map((s) => Number(s.trim()));
        if (parts.length === 2 && parts.every(Number.isFinite)) {
          param.min = parts[0];
          param.max = parts[1];
          param.step = Number.isInteger(param.value) ? 1 : 0.5;
        } else if (parts.length === 3 && parts.every(Number.isFinite)) {
          param.min = parts[0];
          param.step = parts[1];
          param.max = parts[2];
        }
      } else if (inner.includes(',')) {
        const opts = inner.split(',').map((item) => {
          const clean = item.trim();
          const colonIdx = clean.indexOf(':');
          if (colonIdx !== -1) {
            return {
              value: clean.slice(0, colonIdx).trim().replace(/^["']|["']$/g, ''),
              label: clean.slice(colonIdx + 1).trim().replace(/^["']|["']$/g, ''),
            };
          }
          const v = clean.replace(/^["']|["']$/g, '');
          return { value: v, label: v };
        });
        if (opts.length > 0) {
          param.type = 'select';
          param.options = opts;
        }
      } else if (Number.isFinite(Number(inner)) && param.type === 'number') {
        param.step = Number(inner);
      }
    }

    const note = trailing.replace(/\[[^\]]+\]/g, '').trim();
    if (note && !param.description) {
      param.description = note;
    }

    params.push(param);
  }

  return params;
}

function updateScadParams(scadText, updates) {
  const lines = scadText.split(/\r?\n/);
  const assignRe = /^(\s*)([A-Za-z_][A-Za-z0-9_]*)(\s*=\s*)([^;]+)(;.*)$/;
  const stopRe = /^\s*(module|function)\s+/;
  const tabRe = /^\s*\/\*\s*\[([^\]]+)\]\s*\*\/\s*$/;

  let changed = 0;
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (stopRe.test(line)) break;
    const mTab = tabRe.exec(line);
    if (mTab && mTab[1].trim().toLowerCase() === 'hidden') break;

    const m = assignRe.exec(line);
    if (!m) continue;
    const name = m[2];
    if (!Object.prototype.hasOwnProperty.call(updates, name)) continue;
    const formatted = formatScadOverride(updates[name]);
    lines[i] = `${m[1]}${name}${m[3]}${formatted}${m[5]}`;
    changed++;
  }

  return { text: lines.join('\n'), changed };
}

// ---------------------------------------------------------------------------
// Fast Binary STL Analyzer (Dimensions, Volume, Bed Fit, Overhangs)
// ---------------------------------------------------------------------------

function analyzeBinaryStl(buf, printerProfile) {
  if (buf.length < 84) {
    throw new Error('Compiled STL is empty.');
  }

  const triCount = buf.readUInt32LE(80);
  const expectedLen = 84 + triCount * 50;
  if (triCount === 0 || buf.length < expectedLen) {
    throw new Error(`Invalid binary STL (triangles=${triCount}, bytes=${buf.length}).`);
  }

  let minX = Infinity,
    minY = Infinity,
    minZ = Infinity;
  let maxX = -Infinity,
    maxY = -Infinity,
    maxZ = -Infinity;

  // Pass 1: bounding box + signed volume
  let signedVol6 = 0;
  for (let i = 0; i < triCount; i++) {
    const off = 84 + i * 50;
    const x1 = buf.readFloatLE(off + 12);
    const y1 = buf.readFloatLE(off + 16);
    const z1 = buf.readFloatLE(off + 20);
    const x2 = buf.readFloatLE(off + 24);
    const y2 = buf.readFloatLE(off + 28);
    const z2 = buf.readFloatLE(off + 32);
    const x3 = buf.readFloatLE(off + 36);
    const y3 = buf.readFloatLE(off + 40);
    const z3 = buf.readFloatLE(off + 44);

    if (x1 < minX) minX = x1;
    if (x2 < minX) minX = x2;
    if (x3 < minX) minX = x3;
    if (x1 > maxX) maxX = x1;
    if (x2 > maxX) maxX = x2;
    if (x3 > maxX) maxX = x3;

    if (y1 < minY) minY = y1;
    if (y2 < minY) minY = y2;
    if (y3 < minY) minY = y3;
    if (y1 > maxY) maxY = y1;
    if (y2 > maxY) maxY = y2;
    if (y3 > maxY) maxY = y3;

    if (z1 < minZ) minZ = z1;
    if (z2 < minZ) minZ = z2;
    if (z3 < minZ) minZ = z3;
    if (z1 > maxZ) maxZ = z1;
    if (z2 > maxZ) maxZ = z2;
    if (z3 > maxZ) maxZ = z3;

    signedVol6 +=
      x1 * (y2 * z3 - y3 * z2) -
      y1 * (x2 * z3 - x3 * z2) +
      z1 * (x2 * y3 - x3 * y2);
  }

  // Pass 2: surface area, bed contact, and overhangs (>45° and >60°)
  const maxDeg = Number(printerProfile.overhang_max_deg ?? 45);
  const severeDeg = Number(printerProfile.overhang_severe_deg ?? 60);
  const sinMax = Math.sin((maxDeg * Math.PI) / 180);
  const sinSevere = Math.sin((severeDeg * Math.PI) / 180);
  const bedZThreshold = minZ + 0.05;

  let totalArea = 0;
  let bedContactArea = 0;
  let overhangArea = 0;
  let severeArea = 0;

  // Collect severe (>60°) triangles for connected-patch clustering so small
  // bridgeable screw holes don't trigger false-positive support warnings.
  const severeTris = [];

  for (let i = 0; i < triCount; i++) {
    const off = 84 + i * 50;
    const x1 = buf.readFloatLE(off + 12);
    const y1 = buf.readFloatLE(off + 16);
    const z1 = buf.readFloatLE(off + 20);
    const x2 = buf.readFloatLE(off + 24);
    const y2 = buf.readFloatLE(off + 28);
    const z2 = buf.readFloatLE(off + 32);
    const x3 = buf.readFloatLE(off + 36);
    const y3 = buf.readFloatLE(off + 40);
    const z3 = buf.readFloatLE(off + 44);

    const ax = x2 - x1,
      ay = y2 - y1,
      az = z2 - z1;
    const bx = x3 - x1,
      by = y3 - y1,
      bz = z3 - z1;
    const cx = ay * bz - az * by;
    const cy = az * bx - ax * bz;
    const cz = ax * by - ay * bx;
    const normLen = Math.hypot(cx, cy, cz);
    if (normLen <= 1e-12) continue;

    const area = 0.5 * normLen;
    totalArea += area;

    const onBed = z1 <= bedZThreshold && z2 <= bedZThreshold && z3 <= bedZThreshold;
    if (onBed) {
      bedContactArea += area;
      continue;
    }

    const nz = cz / normLen;
    if (nz < -sinMax) {
      overhangArea += area;
      if (nz < -sinSevere) {
        severeArea += area;
        severeTris.push({ x1, y1, z1, x2, y2, z2, x3, y3, z3, area });
      }
    }
  }

  // Cluster severe overhang triangles by shared quantized vertices (0.05 mm grid)
  const nSev = severeTris.length;
  const parent = new Int32Array(nSev);
  for (let i = 0; i < nSev; i++) parent[i] = i;
  const findRoot = (a) => {
    while (parent[a] !== a) {
      parent[a] = parent[parent[a]];
      a = parent[a];
    }
    return a;
  };
  const unionIdx = (a, b) => {
    const ra = findRoot(a);
    const rb = findRoot(b);
    if (ra !== rb) parent[ra] = rb;
  };
  const vertMap = new Map();
  const qKey = (x, y, z) => `${Math.round(x * 20)},${Math.round(y * 20)},${Math.round(z * 20)}`;
  for (let i = 0; i < nSev; i++) {
    const t = severeTris[i];
    for (const k of [qKey(t.x1, t.y1, t.z1), qKey(t.x2, t.y2, t.z2), qKey(t.x3, t.y3, t.z3)]) {
      const prev = vertMap.get(k);
      if (prev !== undefined) unionIdx(i, prev);
      else vertMap.set(k, i);
    }
  }

  const patchMap = new Map();
  for (let i = 0; i < nSev; i++) {
    const r = findRoot(i);
    const t = severeTris[i];
    let p = patchMap.get(r);
    if (!p) {
      p = { area: 0, minX: Infinity, maxX: -Infinity, minY: Infinity, maxY: -Infinity };
      patchMap.set(r, p);
    }
    p.area += t.area;
    p.minX = Math.min(p.minX, t.x1, t.x2, t.x3);
    p.maxX = Math.max(p.maxX, t.x1, t.x2, t.x3);
    p.minY = Math.min(p.minY, t.y1, t.y2, t.y3);
    p.maxY = Math.max(p.maxY, t.y1, t.y2, t.y3);
  }

  const patches = [...patchMap.values()].map((p) => {
    const spanX = p.maxX - p.minX;
    const spanY = p.maxY - p.minY;
    const minSpan = Math.min(spanX, spanY);
    const maxSpan = Math.max(spanX, spanY);
    const significant = p.area >= 45 || (minSpan >= 6 && p.area >= 25) || maxSpan >= 18;
    return {
      areaMm2: Number(p.area.toFixed(1)),
      spanX: Number(spanX.toFixed(1)),
      spanY: Number(spanY.toFixed(1)),
      minSpan: Number(minSpan.toFixed(1)),
      maxSpan: Number(maxSpan.toFixed(1)),
      significant,
    };
  });
  patches.sort((a, b) => b.areaMm2 - a.areaMm2);

  const significantPatches = patches.filter((p) => p.significant);
  const largestPatch = patches[0] || null;
  const largestSignificant = significantPatches[0] || null;
  const totalSignificantArea = significantPatches.reduce((acc, p) => acc + p.areaMm2, 0);

  let overhangSeverity = 'ok';
  if (
    largestSignificant &&
    (largestSignificant.areaMm2 >= 120 ||
      largestSignificant.minSpan >= 10 ||
      totalSignificantArea >= 200)
  ) {
    overhangSeverity = 'severe';
  } else if (largestSignificant) {
    overhangSeverity = 'moderate';
  }

  const dx = maxX - minX;
  const dy = maxY - minY;
  const dz = maxZ - minZ;
  const volumeCm3 = Math.abs(signedVol6 / 6.0) / 1000.0;
  const estPlaGrams = volumeCm3 * 1.24 * 0.45;

  const bed = printerProfile.bed_mm || { x: 250, y: 210, z: 220 };
  const fitsBed = dx <= bed.x + 1e-3 && dy <= bed.y + 1e-3 && dz <= bed.z + 1e-3;
  const fitsBedRotated = dy <= bed.x + 1e-3 && dx <= bed.y + 1e-3 && dz <= bed.z + 1e-3;
  const seatedOnZ0 = Math.abs(minZ) <= 0.05;

  const overhangPct = totalArea > 0 ? (overhangArea / totalArea) * 100 : 0;
  const severePct = totalArea > 0 ? (severeArea / totalArea) * 100 : 0;

  const warnings = [];
  if (!fitsBed && fitsBedRotated) {
    warnings.push(`Fits ${printerProfile.name} bed if rotated 90° on Z.`);
  } else if (!fitsBed) {
    warnings.push(`Exceeds ${bed.x}×${bed.y}×${bed.z} mm build volume — split required.`);
  }
  if (!seatedOnZ0) {
    warnings.push(`Bottom sits at Z=${minZ.toFixed(2)} mm (not Z=0).`);
  }
  if (overhangSeverity === 'severe' && largestSignificant) {
    warnings.push(
      `Unsupported overhang (>${severeDeg}°): largest patch ${largestSignificant.spanX}×${largestSignificant.spanY} mm (${largestSignificant.areaMm2} mm²) — re-orient, split, or add supports.`
    );
  } else if (overhangSeverity === 'moderate' && largestSignificant) {
    warnings.push(
      `Moderate overhang (>${severeDeg}°): largest patch ${largestSignificant.spanX}×${largestSignificant.spanY} mm (${largestSignificant.areaMm2} mm²) — consider chamfer, teardrop, or re-orientation.`
    );
  }

  return {
    dimensions: { x: Number(dx.toFixed(2)), y: Number(dy.toFixed(2)), z: Number(dz.toFixed(2)) },
    bounds: {
      min: [Number(minX.toFixed(2)), Number(minY.toFixed(2)), Number(minZ.toFixed(2))],
      max: [Number(maxX.toFixed(2)), Number(maxY.toFixed(2)), Number(maxZ.toFixed(2))],
    },
    triangles: triCount,
    volumeCm3: Number(volumeCm3.toFixed(2)),
    estPlaGrams: Number(estPlaGrams.toFixed(1)),
    bedContactMm2: Number(bedContactArea.toFixed(1)),
    seatedOnZ0,
    fitsBed,
    fitsBedRotated,
    overhangMm2: Number(overhangArea.toFixed(1)),
    overhangPct: Number(overhangPct.toFixed(2)),
    severeOverhangMm2: Number(severeArea.toFixed(1)),
    severeOverhangPct: Number(severePct.toFixed(2)),
    overhangSeverity,
    overhangPatchCount: patches.length,
    significantOverhangPatchCount: significantPatches.length,
    largestOverhangPatch: largestPatch,
    largestSignificantPatch: largestSignificant,
    warnings,
  };
}

// ---------------------------------------------------------------------------
// API Routes
// ---------------------------------------------------------------------------

app.api(
  '/api/designs',
  (data) => {
    try {
      const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
      const designs = listWorkspaceDesigns(workspaceDir).map((d) => ({
        id: d.id,
        label: d.label,
        mtimeMs: d.mtimeMs,
      }));
      const printerProfile = loadPrinterProfile(workspaceDir);
      const oscad = findOpenSCAD();
      return {
        workspaceDir,
        workspaceUri: `file://${workspaceDir}`,
        designs,
        printerProfile,
        openscadBin: oscad,
        openscadFound: oscad === 'openscad' || existsSync(oscad),
        prusaslicerFound: Boolean(findPrusaSlicerApp()),
      };
    } catch (err) {
      return new Response(JSON.stringify({ error: err.message }), {
        contentType: 'application/json',
        status: 400,
      });
    }
  },
  'GET'
);

app.api(
  '/api/design',
  (data) => {
    try {
      const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
      const design = resolveDesignPaths(workspaceDir, data.design);
      const scadText = readFileSync(design.scadPath, 'utf8');
      const params = parseCustomizerParams(scadText);
      const presetsPath = join(design.dirPath, 'presets.json');
      let presets = {};
      if (existsSync(presetsPath)) {
        try {
          presets = JSON.parse(readFileSync(presetsPath, 'utf8'));
        } catch {
          presets = {};
        }
      }
      return {
        design: design.id,
        scadPath: design.scadPath,
        mtimeMs: statSync(design.scadPath).mtimeMs,
        params,
        presets,
      };
    } catch (err) {
      return new Response(JSON.stringify({ error: err.message }), {
        contentType: 'application/json',
        status: 400,
      });
    }
  },
  'GET'
);

app.api(
  '/api/watch',
  (data) => {
    try {
      const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
      const design = resolveDesignPaths(workspaceDir, data.design);
      return { mtimeMs: statSync(design.scadPath).mtimeMs };
    } catch (err) {
      return new Response(JSON.stringify({ error: err.message }), {
        contentType: 'application/json',
        status: 404,
      });
    }
  },
  'GET'
);

app.api('/api/compile', (data) => {
  mkdirSync(DATA_DIR, { recursive: true });
  const tmpOut = join(DATA_DIR, `preview_${Date.now()}_${Math.random().toString(36).slice(2, 8)}.stl`);

  try {
    const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
    const design = resolveDesignPaths(workspaceDir, data.design);
    const printerProfile = loadPrinterProfile(workspaceDir);
    const oscad = findOpenSCAD();

    const args = ['--backend=Manifold', '--export-format=binstl', '-o', tmpOut];
    const overrides = data.params && typeof data.params === 'object' ? data.params : {};
    for (const [k, v] of Object.entries(overrides)) {
      if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(k)) continue;
      args.push('-D', `${k}=${formatScadOverride(v)}`);
    }
    args.push(design.scadPath);

    const t0 = Date.now();
    const stdout = execFileSync(oscad, args, {
      env: buildOpenSCADEnv(workspaceDir),
      timeout: 60000,
      maxBuffer: 10 * 1024 * 1024,
      encoding: 'utf8',
    });
    const compileMs = Date.now() - t0;

    if (!existsSync(tmpOut)) {
      throw new Error(`OpenSCAD produced no STL output.\n${stdout}`);
    }

    const buf = readFileSync(tmpOut);
    const metrics = analyzeBinaryStl(buf, printerProfile);
    const logLines = String(stdout || '')
      .split(/\r?\n/)
      .map((l) => l.trim())
      .filter((l) => l.startsWith('ECHO:') || l.startsWith('WARNING:') || l.startsWith('ERROR:'));

    return {
      ok: true,
      compileMs,
      metrics,
      logLines,
      stlBase64: buf.toString('base64'),
    };
  } catch (err) {
    const detail = (err.stderr ? String(err.stderr) : '') || err.message || String(err);
    return new Response(JSON.stringify({ error: detail.trim() }), {
      contentType: 'application/json',
      status: 422,
    });
  } finally {
    try {
      if (existsSync(tmpOut)) unlinkSync(tmpOut);
    } catch {
      // Ignore cleanup error
    }
  }
});

app.api('/api/save-params', (data) => {
  try {
    const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
    const design = resolveDesignPaths(workspaceDir, data.design);
    const current = readFileSync(design.scadPath, 'utf8');
    const { text, changed } = updateScadParams(current, data.params || {});
    writeFileSync(design.scadPath, text, 'utf8');
    return {
      ok: true,
      changed,
      mtimeMs: statSync(design.scadPath).mtimeMs,
    };
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      contentType: 'application/json',
      status: 400,
    });
  }
});

app.api('/api/save-preset', (data) => {
  try {
    const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
    const design = resolveDesignPaths(workspaceDir, data.design);
    const presetName = String(data.presetName || '').trim();
    if (!presetName) throw new Error('Preset name is required.');

    const presetsPath = join(design.dirPath, 'presets.json');
    let presets = {};
    if (existsSync(presetsPath)) {
      try {
        presets = JSON.parse(readFileSync(presetsPath, 'utf8'));
      } catch {
        presets = {};
      }
    }
    presets[presetName] = data.params || {};
    writeFileSync(presetsPath, JSON.stringify(presets, null, 2) + '\n', 'utf8');
    return { ok: true, presets };
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      contentType: 'application/json',
      status: 400,
    });
  }
});

app.api('/api/export', (data) => {
  try {
    const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
    const design = resolveDesignPaths(workspaceDir, data.design);
    const format = data.format === '3mf' ? '3mf' : 'stl';
    const overrides = data.params && typeof data.params === 'object' ? data.params : {};
    const modeTag = overrides.render_mode ? `_${String(overrides.render_mode).replace(/[^a-zA-Z0-9_-]/g, '')}` : '';
    const exportsDir = join(design.dirPath, 'exports');
    mkdirSync(exportsDir, { recursive: true });
    const outPath = join(exportsDir, `${design.id}${modeTag}.${format}`);

    const oscad = findOpenSCAD();
    const args = ['--backend=Manifold'];
    if (format === 'stl') args.push('--export-format=binstl');
    args.push('-o', outPath);
    for (const [k, v] of Object.entries(overrides)) {
      if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(k)) continue;
      args.push('-D', `${k}=${formatScadOverride(v)}`);
    }
    args.push(design.scadPath);

    execFileSync(oscad, args, {
      env: buildOpenSCADEnv(workspaceDir),
      timeout: 60000,
      maxBuffer: 10 * 1024 * 1024,
      encoding: 'utf8',
    });

    let openedInSlicer = false;
    if (data.openInSlicer) {
      if (process.platform === 'darwin') {
        const slicerApp = findPrusaSlicerApp();
        if (slicerApp) {
          execFileSync('open', ['-a', slicerApp, outPath], { timeout: 10000 });
          openedInSlicer = true;
        }
      } else {
        const profile = loadPrinterProfile(workspaceDir);
        const bin = profile.prusaslicer_bin || 'prusa-slicer';
        const child = spawn(bin, [outPath], { detached: true, stdio: 'ignore' });
        child.unref();
        openedInSlicer = true;
      }
    }

    return {
      ok: true,
      outPath,
      fileName: basename(outPath),
      openedInSlicer,
    };
  } catch (err) {
    const detail = (err.stderr ? String(err.stderr) : '') || err.message || String(err);
    return new Response(JSON.stringify({ error: detail.trim() }), {
      contentType: 'application/json',
      status: 422,
    });
  }
});

app.api('/api/fork', (data) => {
  try {
    const workspaceDir = resolveWorkspaceDir(data.workspaceUri);
    const source = resolveDesignPaths(workspaceDir, data.design);
    const slug = String(data.newName || '')
      .trim()
      .toLowerCase()
      .replace(/[^a-z0-9_-]+/g, '-')
      .replace(/^-+|-+$/g, '');
    if (!slug) throw new Error('Enter a valid name for the forked design.');

    const dstDir = join(workspaceDir, 'designs', slug);
    if (existsSync(dstDir)) {
      throw new Error(`Design "${slug}" already exists.`);
    }

    cpSync(source.dirPath, dstDir, {
      recursive: true,
      filter: (src) => {
        const base = basename(src);
        return base !== 'exports' && base !== 'renders' && base !== '.cache';
      },
    });
    mkdirSync(join(dstDir, 'exports'), { recursive: true });
    mkdirSync(join(dstDir, 'renders'), { recursive: true });

    const specPath = join(dstDir, 'spec.md');
    if (existsSync(specPath)) {
      const spec = readFileSync(specPath, 'utf8');
      writeFileSync(
        specPath,
        `${spec}\n\n> Forked from \`${source.id}\` on ${new Date().toISOString().slice(0, 10)}.\n`,
        'utf8'
      );
    }

    return { ok: true, newDesign: slug };
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      contentType: 'application/json',
      status: 400,
    });
  }
});

app.run();
