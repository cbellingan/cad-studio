// Frontend for CAD Studio sidecar panel (Three.js + live OpenSCAD sliders).
(function () {
'use strict';

const { THREE, OrbitControls, STLLoader } = window.CADThree || {};
const sidecar = window.sidecar;
const $ = (id) => document.getElementById(id);

function showFatal(msg) {
  const el = $('vp-error');
  if (el) {
    el.textContent = String(msg);
    el.hidden = false;
  }
}

window.addEventListener('error', (e) => showFatal(e.message || String(e)));
window.addEventListener('unhandledrejection', (e) =>
  showFatal(e.reason?.message || String(e.reason))
);

if (!THREE || !OrbitControls || !STLLoader) {
  showFatal('Three.js bundle failed to load.');
  return;
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

const state = {
  workspaceUri: null,
  printerProfile: {
    name: 'Original Prusa MK3.9S HF0.4 nozzle',
    bed_mm: { x: 250, y: 210, z: 220 },
    overhang_max_deg: 45,
    overhang_severe_deg: 60,
  },
  prusaslicerFound: false,
  designs: [],
  currentDesign: null,
  currentMtimeMs: 0,
  paramSchema: [],
  savedValues: {},
  values: {},
  presets: {},
  dirty: false,
  lastMetrics: null,
  showBed: true,
  showOverhangs: false,
  showWireframe: false,
  showSlice: false,
  sliceFraction: 1.0,
  compileSeq: 0,
  compileTimer: null,
  hasCameraFramed: false,
};

// ---------------------------------------------------------------------------
// API & Toast Helpers
// ---------------------------------------------------------------------------

async function apiGet(path, query = {}) {
  const qs = new URLSearchParams(query).toString();
  const url = qs ? `${path}?${qs}` : path;
  const res = await sidecar.fetch(url, { method: 'GET' });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || `${res.status} ${res.statusText}`);
  return data;
}

async function apiPost(path, body = {}) {
  const res = await sidecar.fetch(path, {
    method: 'POST',
    body: JSON.stringify(body),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || `${res.status} ${res.statusText}`);
  return data;
}

let toastTimer;
function toast(message, isError = false) {
  const el = $('toast');
  el.textContent = message;
  el.classList.toggle('error', isError);
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    el.hidden = true;
  }, 3200);
}

function promptModal({ title, desc, placeholder, initial = '' }) {
  return new Promise((resolve) => {
    const dlg = $('prompt-dialog');
    $('prompt-title').textContent = title;
    $('prompt-desc').textContent = desc || '';
    const input = $('prompt-input');
    input.value = initial;
    input.placeholder = placeholder || '';

    const cleanup = (val) => {
      dlg.removeEventListener('close', onClose);
      $('prompt-cancel').removeEventListener('click', onCancel);
      resolve(val);
    };
    const onClose = () => cleanup(dlg.returnValue === 'ok' ? input.value.trim() : null);
    const onCancel = () => {
      dlg.returnValue = 'cancel';
      dlg.close();
    };
    dlg.returnValue = 'cancel';
    dlg.querySelector('form').onsubmit = (e) => {
      e.preventDefault();
      dlg.returnValue = 'ok';
      dlg.close();
    };
    dlg.addEventListener('close', onClose);
    $('prompt-cancel').addEventListener('click', onCancel);
    dlg.showModal();
    input.focus();
    input.select();
  });
}

// ---------------------------------------------------------------------------
// Three.js Z-Up CAD Scene
// ---------------------------------------------------------------------------

THREE.Object3D.DEFAULT_UP.set(0, 0, 1);

const container = $('viewport');
const scene = new THREE.Scene();

const camera = new THREE.PerspectiveCamera(38, 1, 0.5, 4000);
camera.up.set(0, 0, 1);
camera.position.set(130, -145, 110);

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
renderer.localClippingEnabled = true;
container.appendChild(renderer.domElement);

const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.target.set(0, 0, 20);

// Studio 3-point lighting
scene.add(new THREE.HemisphereLight(0xf6f9ff, 0x3b4452, 0.95));
const keyLight = new THREE.DirectionalLight(0xffffff, 1.05);
keyLight.position.set(140, -160, 240);
scene.add(keyLight);
const fillLight = new THREE.DirectionalLight(0xd8e6ff, 0.45);
fillLight.position.set(-180, 160, 120);
scene.add(fillLight);

// Z Clipping plane for cross-section inspection
const clipPlane = new THREE.Plane(new THREE.Vector3(0, 0, -1), 1000);

// Groups
const bedGroup = new THREE.Group();
scene.add(bedGroup);

let modelMesh = null;
let wireMesh = null;
let currentGeometry = null;
let currentBounds = null;

function rebuildBedGrid() {
  while (bedGroup.children.length > 0) {
    const child = bedGroup.children.pop();
    child.geometry?.dispose();
    child.material?.dispose();
  }

  const bed = state.printerProfile.bed_mm || { x: 250, y: 210, z: 220 };
  const bx = bed.x;
  const by = bed.y;
  const bz = bed.z;

  // Build plate subtle surface centered at (0, 0, -0.05)
  const plateGeo = new THREE.PlaneGeometry(bx, by);
  const plateMat = new THREE.MeshBasicMaterial({
    color: 0x3a4a5e,
    transparent: true,
    opacity: 0.08,
    side: THREE.DoubleSide,
    depthWrite: false,
  });
  const plate = new THREE.Mesh(plateGeo, plateMat);
  plate.position.set(0, 0, -0.08);
  bedGroup.add(plate);

  // 10 mm grid lines
  const gridVerts = [];
  const halfX = bx / 2;
  const halfY = by / 2;
  for (let x = -halfX; x <= halfX + 0.01; x += 10) {
    gridVerts.push(x, -halfY, -0.04, x, halfY, -0.04);
  }
  for (let y = -halfY; y <= halfY + 0.01; y += 10) {
    gridVerts.push(-halfX, y, -0.04, halfX, y, -0.04);
  }
  const gridGeo = new THREE.BufferGeometry();
  gridGeo.setAttribute('position', new THREE.Float32BufferAttribute(gridVerts, 3));
  const gridMat = new THREE.LineBasicMaterial({ color: 0x6b7c93, transparent: true, opacity: 0.28 });
  bedGroup.add(new THREE.LineSegments(gridGeo, gridMat));

  // Build volume wireframe outline (X × Y × Z)
  const boxGeo = new THREE.BoxGeometry(bx, by, bz);
  const edgesGeo = new THREE.EdgesGeometry(boxGeo);
  boxGeo.dispose();
  const boxMat = new THREE.LineBasicMaterial({ color: 0x4b83c3, transparent: true, opacity: 0.35 });
  const boxLines = new THREE.LineSegments(edgesGeo, boxMat);
  boxLines.position.set(0, 0, bz / 2);
  bedGroup.add(boxLines);

  // Compact X/Y/Z origin triad
  bedGroup.add(new THREE.AxesHelper(28));
  bedGroup.visible = state.showBed;
}

function applyMeshColors(geometry, overhangMode) {
  const pos = geometry.getAttribute('position');
  const norm = geometry.getAttribute('normal');
  const count = pos.count;
  const colors = new Float32Array(count * 3);

  const minZ = currentBounds ? currentBounds.min.z : 0;
  const bedTol = minZ + 0.06;
  const sinMax = Math.sin(((state.printerProfile.overhang_max_deg ?? 45) * Math.PI) / 180);
  const sinSevere = Math.sin(((state.printerProfile.overhang_severe_deg ?? 60) * Math.PI) / 180);

  // Base CAD teal/slate color
  const base = new THREE.Color(0x2d8fa3);
  const amber = new THREE.Color(0xf59e0b);
  const red = new THREE.Color(0xef4444);

  for (let i = 0; i < count; i += 3) {
    let col = base;
    if (overhangMode) {
      const z0 = pos.getZ(i);
      const z1 = pos.getZ(i + 1);
      const z2 = pos.getZ(i + 2);
      const onBed = z0 <= bedTol && z1 <= bedTol && z2 <= bedTol;
      if (!onBed) {
        const nz = (norm.getZ(i) + norm.getZ(i + 1) + norm.getZ(i + 2)) / 3;
        if (nz < -sinSevere) {
          col = red;
        } else if (nz < -sinMax) {
          col = amber;
        }
      }
    }
    for (let k = 0; k < 3; k++) {
      const idx = (i + k) * 3;
      colors[idx] = col.r;
      colors[idx + 1] = col.g;
      colors[idx + 2] = col.b;
    }
  }

  geometry.setAttribute('color', new THREE.BufferAttribute(colors, 3));
}

function updateSlicePlane() {
  if (!currentBounds || !state.showSlice) {
    clipPlane.constant = 1e6;
    return;
  }
  const minZ = currentBounds.min.z;
  const maxZ = currentBounds.max.z;
  const zCut = minZ + (maxZ - minZ) * state.sliceFraction + 0.05;
  clipPlane.constant = zCut;
  $('slice-val').textContent = `${zCut.toFixed(1)} mm`;
}

function loadStlBase64(stlBase64, autoFrame) {
  const binary = atob(stlBase64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }

  const loader = new STLLoader();
  const geometry = loader.parse(bytes.buffer);
  geometry.computeVertexNormals();
  geometry.computeBoundingBox();

  // Center X/Y onto the build plate for viewing, keeping exact Z height
  const rawBox = geometry.boundingBox.clone();
  const cx = (rawBox.min.x + rawBox.max.x) / 2;
  const cy = (rawBox.min.y + rawBox.max.y) / 2;
  geometry.translate(-cx, -cy, 0);
  geometry.computeBoundingBox();

  if (modelMesh) {
    scene.remove(modelMesh);
    modelMesh.geometry.dispose();
    modelMesh.material.dispose();
  }
  if (wireMesh) {
    scene.remove(wireMesh);
    wireMesh.geometry.dispose();
    wireMesh.material.dispose();
  }

  currentGeometry = geometry;
  currentBounds = geometry.boundingBox.clone();
  applyMeshColors(geometry, state.showOverhangs);

  const mat = new THREE.MeshStandardMaterial({
    vertexColors: true,
    roughness: 0.42,
    metalness: 0.08,
    side: THREE.DoubleSide,
    clippingPlanes: [clipPlane],
  });
  modelMesh = new THREE.Mesh(geometry, mat);
  scene.add(modelMesh);

  const wireGeo = new THREE.WireframeGeometry(geometry);
  const wireMat = new THREE.LineBasicMaterial({
    color: 0x0f172a,
    transparent: true,
    opacity: 0.25,
    clippingPlanes: [clipPlane],
  });
  wireMesh = new THREE.LineSegments(wireGeo, wireMat);
  wireMesh.visible = state.showWireframe;
  scene.add(wireMesh);

  updateSlicePlane();

  if (autoFrame || !state.hasCameraFramed) {
    setCameraView('iso');
    state.hasCameraFramed = true;
  }
}

function setCameraView(view) {
  const box = currentBounds || new THREE.Box3(new THREE.Vector3(-30, -30, 0), new THREE.Vector3(30, 30, 40));
  const center = new THREE.Vector3();
  const size = new THREE.Vector3();
  box.getCenter(center);
  box.getSize(size);
  const maxDim = Math.max(size.x, size.y, size.z, 20);
  const dist = maxDim * 1.9;

  controls.target.copy(center);
  if (view === 'front') {
    camera.position.set(center.x, center.y - dist, center.z);
  } else if (view === 'right') {
    camera.position.set(center.x + dist, center.y, center.z);
  } else if (view === 'top') {
    camera.position.set(center.x, center.y - 0.01, center.z + dist);
  } else {
    // iso / fit
    camera.position.set(center.x + dist * 0.72, center.y - dist * 0.78, center.z + dist * 0.58);
  }
  controls.update();
}

function resizeRenderer() {
  const w = container.clientWidth || 360;
  const h = container.clientHeight || 300;
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  renderer.setSize(w, h, false);
}

new ResizeObserver(resizeRenderer).observe(container);
resizeRenderer();

(function animate() {
  requestAnimationFrame(animate);
  controls.update();
  renderer.render(scene, camera);
})();

// ---------------------------------------------------------------------------
// UI Rendering: Mode Bar, HUD, Warnings, Presets, Parameter Sliders
// ---------------------------------------------------------------------------

function syncRangeCssVars(rangeEl, unit = '') {
  rangeEl.style.setProperty('--attr-min', rangeEl.min || '0');
  rangeEl.style.setProperty('--attr-max', rangeEl.max || '100');
  rangeEl.style.setProperty('--control-value', rangeEl.value);
  rangeEl.setAttribute('aria-valuetext', unit ? `${rangeEl.value} ${unit}` : rangeEl.value);
}

function updateDirtyState() {
  let dirty = false;
  for (const p of state.paramSchema) {
    if (String(state.values[p.name]) !== String(state.savedValues[p.name])) {
      dirty = true;
      break;
    }
  }
  state.dirty = dirty;
  $('btn-save').disabled = !dirty;
}

function renderModeBar() {
  const bar = $('mode-bar');
  const modeParam = state.paramSchema.find((p) => p.name === 'render_mode' && p.options?.length);
  if (!modeParam) {
    bar.hidden = true;
    return;
  }
  bar.innerHTML = '';
  bar.hidden = false;
  const activeVal = state.values.render_mode;
  for (const opt of modeParam.options) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `mode-pill${opt.value === activeVal ? ' active' : ''}`;
    btn.textContent = opt.label;
    btn.addEventListener('click', () => {
      state.values.render_mode = opt.value;
      renderModeBar();
      const selectEl = document.querySelector('[data-param="render_mode"]');
      if (selectEl) selectEl.value = opt.value;
      updateDirtyState();
      scheduleCompile(true);
    });
    bar.appendChild(btn);
  }
}

function renderPresets() {
  const bar = $('presets-bar');
  const sel = $('preset-select');
  const names = Object.keys(state.presets || {});
  bar.hidden = !state.currentDesign;
  sel.innerHTML = '<option value="">— Select preset —</option>';
  for (const name of names) {
    const opt = document.createElement('option');
    opt.value = name;
    opt.textContent = name;
    sel.appendChild(opt);
  }
}

function renderParams() {
  const root = $('params-container');
  if (!state.paramSchema.length) {
    root.innerHTML = '<p class="empty-msg muted">No top-level Customizer parameters found in this <code>design.scad</code>.</p>';
    return;
  }

  // Group by /* [Section] */
  const groups = new Map();
  for (const p of state.paramSchema) {
    if (!groups.has(p.section)) groups.set(p.section, []);
    groups.get(p.section).push(p);
  }

  root.innerHTML = '';
  for (const [sectionName, items] of groups.entries()) {
    const details = document.createElement('details');
    details.className = 'param-group';
    details.open = true;

    const summary = document.createElement('summary');
    summary.textContent = sectionName;
    details.appendChild(summary);

    const list = document.createElement('div');
    list.className = 'param-list';

    for (const p of items) {
      const item = document.createElement('div');
      item.className = 'param-item';
      const inputId = `param-${p.name}`;

      if (p.type === 'boolean') {
        const label = document.createElement('label');
        label.className = 'cb-row';
        label.htmlFor = inputId;
        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.id = inputId;
        cb.checked = Boolean(state.values[p.name]);
        cb.addEventListener('change', () => {
          state.values[p.name] = cb.checked;
          updateDirtyState();
          scheduleCompile();
        });
        const span = document.createElement('span');
        span.className = 'param-label';
        span.textContent = p.name.replace(/_/g, ' ');
        label.append(cb, span);
        item.appendChild(label);
        if (p.description) {
          const desc = document.createElement('div');
          desc.className = 'param-desc';
          desc.textContent = p.description;
          item.appendChild(desc);
        }
      } else if (p.type === 'select' && p.options?.length) {
        const head = document.createElement('div');
        head.className = 'param-head';
        const lbl = document.createElement('label');
        lbl.className = 'param-label';
        lbl.htmlFor = inputId;
        lbl.textContent = p.name.replace(/_/g, ' ');
        head.appendChild(lbl);
        item.appendChild(head);

        const sel = document.createElement('select');
        sel.id = inputId;
        sel.className = 'param-select';
        sel.dataset.param = p.name;
        for (const opt of p.options) {
          const o = document.createElement('option');
          o.value = opt.value;
          o.textContent = opt.label;
          if (String(opt.value) === String(state.values[p.name])) o.selected = true;
          sel.appendChild(o);
        }
        sel.addEventListener('change', () => {
          state.values[p.name] = sel.value;
          if (p.name === 'render_mode') renderModeBar();
          updateDirtyState();
          scheduleCompile(p.name === 'render_mode');
        });
        item.appendChild(sel);
        if (p.description) {
          const desc = document.createElement('div');
          desc.className = 'param-desc';
          desc.textContent = p.description;
          item.appendChild(desc);
        }
      } else if (p.type === 'number') {
        const head = document.createElement('div');
        head.className = 'param-head';
        const lbl = document.createElement('label');
        lbl.className = 'param-label';
        lbl.htmlFor = inputId;
        lbl.textContent = p.name.replace(/_/g, ' ');
        head.appendChild(lbl);
        item.appendChild(head);

        if (p.description) {
          const desc = document.createElement('div');
          desc.className = 'param-desc';
          desc.textContent = p.description;
          item.appendChild(desc);
        }

        const row = document.createElement('div');
        row.className = 'param-row';

        const hasRange = Number.isFinite(p.min) && Number.isFinite(p.max);
        const step = Number.isFinite(p.step) ? p.step : 1;
        const unitMatch = /\((mm|deg|°|%)\)/i.exec(p.description || '');
        const unit = unitMatch ? unitMatch[1] : '';

        const num = document.createElement('input');
        num.type = 'number';
        num.className = 'param-num';
        num.step = String(step);
        if (hasRange) {
          num.min = String(p.min);
          num.max = String(p.max);
        }
        num.value = String(state.values[p.name]);
        num.setAttribute('aria-label', `${p.name} numeric value`);

        if (hasRange) {
          const range = document.createElement('input');
          range.type = 'range';
          range.id = inputId;
          range.className = 'cad-range';
          range.min = String(p.min);
          range.max = String(p.max);
          range.step = String(step);
          range.value = String(state.values[p.name]);
          syncRangeCssVars(range, unit);

          range.addEventListener('input', () => {
            const v = Number(range.value);
            state.values[p.name] = v;
            num.value = String(v);
            syncRangeCssVars(range, unit);
            updateDirtyState();
            scheduleCompile();
          });

          num.addEventListener('change', () => {
            const v = Number(num.value);
            if (!Number.isFinite(v)) return;
            state.values[p.name] = v;
            range.value = String(Math.min(p.max, Math.max(p.min, v)));
            syncRangeCssVars(range, unit);
            updateDirtyState();
            scheduleCompile();
          });

          row.append(range, num);
        } else {
          num.id = inputId;
          num.addEventListener('change', () => {
            const v = Number(num.value);
            if (!Number.isFinite(v)) return;
            state.values[p.name] = v;
            updateDirtyState();
            scheduleCompile();
          });
          row.append(num);
        }
        item.appendChild(row);
      } else {
        const lbl = document.createElement('label');
        lbl.className = 'param-label';
        lbl.htmlFor = inputId;
        lbl.textContent = p.name.replace(/_/g, ' ');
        const txt = document.createElement('input');
        txt.type = 'text';
        txt.id = inputId;
        txt.className = 'param-select';
        txt.value = String(state.values[p.name] ?? '');
        txt.addEventListener('change', () => {
          state.values[p.name] = txt.value;
          updateDirtyState();
          scheduleCompile();
        });
        item.append(lbl, txt);
      }

      list.appendChild(item);
    }

    details.appendChild(list);
    root.appendChild(details);
  }
}

function renderHud(metrics, compileMs) {
  const hud = $('vp-hud');
  const warnBox = $('warnings-box');
  if (!metrics) {
    hud.hidden = true;
    warnBox.hidden = true;
    return;
  }

  hud.hidden = false;
  const d = metrics.dimensions;
  $('hud-dims').textContent = `${d.x} × ${d.y} × ${d.z} mm`;

  const bedEl = $('hud-bed');
  if (metrics.fitsBed) {
    bedEl.textContent = 'Fits MK3.9S ✓';
    bedEl.className = 'hud-pill ok';
  } else if (metrics.fitsBedRotated) {
    bedEl.textContent = 'Fits Rotated 90°';
    bedEl.className = 'hud-pill warn';
  } else {
    bedEl.textContent = 'Exceeds Bed!';
    bedEl.className = 'hud-pill err';
  }

  const ovEl = $('hud-overhang');
  const lp = metrics.largestSignificantPatch;
  if (metrics.overhangSeverity === 'severe' && lp) {
    ovEl.textContent = `Overhang ${lp.spanX}×${lp.spanY}mm`;
    ovEl.className = 'hud-pill err';
    ovEl.title = `Unsupported >60° overhang patch: ${lp.areaMm2} mm² (${metrics.significantOverhangPatchCount} region(s))`;
  } else if (metrics.overhangSeverity === 'moderate' && lp) {
    ovEl.textContent = `Overhang ${lp.spanX}×${lp.spanY}mm`;
    ovEl.className = 'hud-pill warn';
    ovEl.title = `Moderate >60° overhang patch: ${lp.areaMm2} mm²`;
  } else {
    ovEl.textContent = 'Overhangs ✓';
    ovEl.className = 'hud-pill ok';
    ovEl.title =
      metrics.severeOverhangMm2 > 0
        ? `Only small self-bridging features (e.g. screw holes): ${metrics.severeOverhangMm2} mm² across ${metrics.overhangPatchCount} minor patch(es)`
        : 'No severe (>60°) overhangs';
  }

  $('hud-mass').textContent = `~${metrics.estPlaGrams}g PLA`;
  $('hud-time').textContent = `${compileMs}ms`;

  if (metrics.warnings?.length) {
    warnBox.hidden = false;
    warnBox.innerHTML = `<ul>${metrics.warnings.map((w) => `<li>${w}</li>`).join('')}</ul>`;
  } else {
    warnBox.hidden = true;
  }
}

// ---------------------------------------------------------------------------
// Compilation & Live Auto-Reload
// ---------------------------------------------------------------------------

function scheduleCompile(autoFrame = false) {
  clearTimeout(state.compileTimer);
  state.compileTimer = setTimeout(() => runCompile(autoFrame), 160);
}

async function runCompile(autoFrame = false) {
  if (!state.workspaceUri || !state.currentDesign) return;
  const seq = ++state.compileSeq;
  $('vp-status').hidden = false;
  $('vp-error').hidden = true;

  try {
    const res = await apiPost('/api/compile', {
      workspaceUri: state.workspaceUri,
      design: state.currentDesign,
      params: state.values,
    });
    if (seq !== state.compileSeq) return; // superseded by newer slider drag
    state.lastMetrics = res.metrics;
    loadStlBase64(res.stlBase64, autoFrame);
    renderHud(res.metrics, res.compileMs);
  } catch (err) {
    if (seq !== state.compileSeq) return;
    $('vp-error').textContent = err.message;
    $('vp-error').hidden = false;
  } finally {
    if (seq === state.compileSeq) {
      $('vp-status').hidden = true;
    }
  }
}

async function loadDesign(designId, { autoFrame = true } = {}) {
  state.currentDesign = designId;
  state.hasCameraFramed = !autoFrame;
  const data = await apiGet('/api/design', {
    workspaceUri: state.workspaceUri,
    design: designId,
  });
  state.currentMtimeMs = data.mtimeMs;
  state.paramSchema = data.params || [];
  state.presets = data.presets || {};
  state.savedValues = {};
  state.values = {};
  for (const p of state.paramSchema) {
    state.savedValues[p.name] = p.value;
    state.values[p.name] = p.value;
  }
  updateDirtyState();
  renderModeBar();
  renderPresets();
  renderParams();
  await runCompile(autoFrame);
}

async function refreshDesigns(preferredId = null) {
  const query = state.workspaceUri ? { workspaceUri: state.workspaceUri } : {};
  const data = await apiGet('/api/designs', query);
  if (!state.workspaceUri && data.workspaceUri) {
    state.workspaceUri = data.workspaceUri;
  }
  state.designs = data.designs || [];
  state.printerProfile = data.printerProfile || state.printerProfile;
  state.prusaslicerFound = Boolean(data.prusaslicerFound);

  const slicerBtn = $('btn-slicer');
  slicerBtn.disabled = !state.prusaslicerFound || !state.designs.length;
  if (!state.prusaslicerFound) {
    slicerBtn.title = 'PrusaSlicer not found in /Applications';
  }
  rebuildBedGrid();

  const sel = $('design-select');
  sel.innerHTML = '';
  if (!state.designs.length) {
    const opt = document.createElement('option');
    opt.value = '';
    opt.textContent = 'No designs found';
    sel.appendChild(opt);
    state.currentDesign = null;
    $('params-container').innerHTML =
      '<p class="empty-msg muted">Ask Antigravity to design something! Models will appear in <code>designs/&lt;name&gt;/design.scad</code>.</p>';
    return;
  }

  for (const d of state.designs) {
    const opt = document.createElement('option');
    opt.value = d.id;
    opt.textContent = d.label;
    sel.appendChild(opt);
  }

  const target =
    (preferredId && state.designs.some((d) => d.id === preferredId) && preferredId) ||
    (state.currentDesign && state.designs.some((d) => d.id === state.currentDesign) && state.currentDesign) ||
    state.designs[0].id;
  sel.value = target;
  await loadDesign(target, { autoFrame: true });
}

// Poll active file mtime so edits made by Antigravity auto-update live
setInterval(async () => {
  if (!state.workspaceUri || !state.currentDesign) return;
  try {
    const res = await apiGet('/api/watch', {
      workspaceUri: state.workspaceUri,
      design: state.currentDesign,
    });
    if (res.mtimeMs && res.mtimeMs > state.currentMtimeMs + 5) {
      await loadDesign(state.currentDesign, { autoFrame: false });
      toast('Reloaded updated design.scad');
    }
  } catch {
    // Ignore transient poll errors
  }
}, 1500);

// ---------------------------------------------------------------------------
// Event Wiring
// ---------------------------------------------------------------------------

function wireEvents() {
  $('design-select').addEventListener('change', async (e) => {
    if (e.target.value) await loadDesign(e.target.value, { autoFrame: true });
  });

  $('btn-refresh').addEventListener('click', () => refreshDesigns(state.currentDesign));

  // Camera buttons
  document.querySelectorAll('[data-view]').forEach((btn) => {
    btn.addEventListener('click', () => setCameraView(btn.dataset.view));
  });

  // Display toggles
  $('toggle-bed').addEventListener('click', (e) => {
    state.showBed = !state.showBed;
    bedGroup.visible = state.showBed;
    e.currentTarget.classList.toggle('active', state.showBed);
    e.currentTarget.setAttribute('aria-pressed', String(state.showBed));
  });

  $('toggle-overhangs').addEventListener('click', (e) => {
    state.showOverhangs = !state.showOverhangs;
    e.currentTarget.classList.toggle('active', state.showOverhangs);
    e.currentTarget.setAttribute('aria-pressed', String(state.showOverhangs));
    if (currentGeometry) {
      applyMeshColors(currentGeometry, state.showOverhangs);
      currentGeometry.attributes.color.needsUpdate = true;
    }
  });

  $('toggle-wire').addEventListener('click', (e) => {
    state.showWireframe = !state.showWireframe;
    e.currentTarget.classList.toggle('active', state.showWireframe);
    e.currentTarget.setAttribute('aria-pressed', String(state.showWireframe));
    if (wireMesh) wireMesh.visible = state.showWireframe;
  });

  $('toggle-slice').addEventListener('click', (e) => {
    state.showSlice = !state.showSlice;
    e.currentTarget.classList.toggle('active', state.showSlice);
    e.currentTarget.setAttribute('aria-pressed', String(state.showSlice));
    $('slice-bar').hidden = !state.showSlice;
    updateSlicePlane();
  });

  const sliceSlider = $('slice-slider');
  syncRangeCssVars(sliceSlider, '%');
  sliceSlider.addEventListener('input', () => {
    state.sliceFraction = Number(sliceSlider.value) / 100;
    syncRangeCssVars(sliceSlider, '%');
    updateSlicePlane();
  });

  // Save params back to design.scad
  $('btn-save').addEventListener('click', async () => {
    try {
      const res = await apiPost('/api/save-params', {
        workspaceUri: state.workspaceUri,
        design: state.currentDesign,
        params: state.values,
      });
      state.currentMtimeMs = res.mtimeMs;
      state.savedValues = { ...state.values };
      updateDirtyState();
      toast(`Saved ${res.changed} parameter(s) to design.scad`);
    } catch (err) {
      toast(err.message, true);
    }
  });

  // Reset sliders
  $('btn-reset').addEventListener('click', () => {
    state.values = { ...state.savedValues };
    updateDirtyState();
    renderModeBar();
    renderParams();
    scheduleCompile();
  });

  // Presets
  $('preset-select').addEventListener('change', (e) => {
    const name = e.target.value;
    if (!name || !state.presets[name]) return;
    Object.assign(state.values, state.presets[name]);
    updateDirtyState();
    renderModeBar();
    renderParams();
    scheduleCompile();
    toast(`Applied preset "${name}"`);
  });

  $('btn-save-preset').addEventListener('click', async () => {
    const name = await promptModal({
      title: 'Save Parameter Preset',
      desc: 'Save the current slider values into presets.json.',
      placeholder: 'e.g. heavy-duty-m5',
    });
    if (!name) return;
    try {
      const res = await apiPost('/api/save-preset', {
        workspaceUri: state.workspaceUri,
        design: state.currentDesign,
        presetName: name,
        params: state.values,
      });
      state.presets = res.presets;
      renderPresets();
      $('preset-select').value = name;
      toast(`Saved preset "${name}"`);
    } catch (err) {
      toast(err.message, true);
    }
  });

  // Export STL & Open in PrusaSlicer
  $('btn-export-stl').addEventListener('click', async () => {
    try {
      const res = await apiPost('/api/export', {
        workspaceUri: state.workspaceUri,
        design: state.currentDesign,
        params: state.values,
        format: 'stl',
        openInSlicer: false,
      });
      toast(`Exported exports/${res.fileName}`);
    } catch (err) {
      toast(err.message, true);
    }
  });

  $('btn-slicer').addEventListener('click', async () => {
    if (!state.currentDesign) return;
    const btn = $('btn-slicer');
    const labelSpan = btn.querySelector('span');
    const prevLabel = labelSpan ? labelSpan.textContent : 'Open in PrusaSlicer';
    btn.disabled = true;
    if (labelSpan) labelSpan.textContent = 'Opening…';
    try {
      const res = await apiPost('/api/export', {
        workspaceUri: state.workspaceUri,
        design: state.currentDesign,
        params: state.values,
        format: 'stl',
        openInSlicer: true,
      });
      toast(
        res.openedInSlicer
          ? `Opened ${res.fileName} in PrusaSlicer`
          : `Exported ${res.fileName} (PrusaSlicer not found)`,
        !res.openedInSlicer
      );
    } catch (err) {
      toast(err.message, true);
    } finally {
      btn.disabled = !state.prusaslicerFound;
      if (labelSpan) labelSpan.textContent = prevLabel;
    }
  });

  // Fork design
  $('btn-fork').addEventListener('click', async () => {
    if (!state.currentDesign) return;
    const newName = await promptModal({
      title: `Fork "${state.currentDesign}"`,
      desc: 'Create an independent copy under designs/<new-name>/ to iterate on.',
      placeholder: `${state.currentDesign}-v2`,
      initial: `${state.currentDesign}-v2`,
    });
    if (!newName) return;
    try {
      const res = await apiPost('/api/fork', {
        workspaceUri: state.workspaceUri,
        design: state.currentDesign,
        newName,
      });
      toast(`Forked -> designs/${res.newDesign}`);
      await refreshDesigns(res.newDesign);
    } catch (err) {
      toast(err.message, true);
    }
  });

  // Send Phase 2 Production Refinement trigger to active Antigravity agent
  if (sidecar?.conversationId) {
    const refineBtn = $('btn-refine');
    refineBtn.hidden = false;
    refineBtn.addEventListener('click', async () => {
      if (!state.currentDesign) return;
      const msg =
        `Run Phase 2 (3D Printing Production Refinement) on designs/${state.currentDesign}/design.scad ` +
        `for my ${state.printerProfile.name}. Audit overhangs, bed fit, tolerances, and split parts with alignment joinery if needed so it prints cleanly without supports.`;
      try {
        await sidecar.agent.sendMessage(msg);
        toast('Sent Production Refinement request to chat');
      } catch (err) {
        toast(`Could not message agent: ${err.message}`, true);
      }
    });
  }
}

// ---------------------------------------------------------------------------
// Startup
// ---------------------------------------------------------------------------

async function init() {
  wireEvents();
  rebuildBedGrid();

  if (!sidecar) {
    toast('Open this panel inside Antigravity to connect to your workspace.', true);
    return;
  }

  const applyUris = async (uris) => {
    const next = Array.isArray(uris) && uris.length > 0 ? uris[0] : null;
    if (next && next !== state.workspaceUri) {
      state.workspaceUri = next;
      await refreshDesigns();
    } else if (!next && !state.currentDesign) {
      // Fallback on New Conversation screen: let backend use saved/discovered CAD workspace
      try {
        await refreshDesigns();
      } catch (err) {
        toast(err.message, true);
      }
    }
  };

  try {
    const uris = await Promise.race([
      sidecar.getWorkspaceUris(),
      new Promise((resolve) => setTimeout(() => resolve([]), 1200)),
    ]);
    await applyUris(uris);
  } catch (err) {
    toast(`Workspace lookup failed: ${err.message}`, true);
  }

  if (typeof sidecar.onWorkspaceChange === 'function') {
    sidecar.onWorkspaceChange(applyUris);
  }
}

init();
})();
