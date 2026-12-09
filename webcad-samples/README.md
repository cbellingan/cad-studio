# WebCAD samples — built Dec 9, 2026

Purpose: learn from WebCAD's ArchScript examples to improve our own
`cad-design` skill (OpenSCAD + BOSL2). The skill update is in
`muse/skills/cad-design/SKILL.md` and `plugin/skills/cad-design/SKILL.md`
("Lessons borrowed from WebCAD").

Connector: WebCAD (Muse connector `webcad`; Free plan).
Builds, validation and pictures cost 0 credits. STEP export = 1 AI credit;
single-part stress study = 5 sim credits. Free plan: 10 AI + 10 sim,
renew Jan 1, 2027. Builds are serial, one per account.

## Samples

### 1. bracket_interface_family — PASS (5 s)
One parametric component (`Bracket(width, thickness, bore)` with defaults)
instantiated three times (small/medium/large) with overrides. Named holes
with counterbore, connectors published as datums.
Verdict: PASS, no problems. Note: "SMELL — connectors declared but never
mated" (assembly under-constrained) — the smell check our skill adopted.
Full result: `bracket_interface_family` build output (not saved to file;
rerun to reproduce).

### 2. engineering_gear_pair — FAIL
20T/40T spur pair, module 2, on a frame with keyed shafts, `gear_mesh`
coupling and `require` checks (mounting centers, transmission ratio).
The `require` checks pass, but the build FAILS: the gears penetrate 5 mm
at the mesh ("pinion_gear reaches 5mm inside wheel_gear at [17.5, 20,
1.3]"). Center distance 60.3 mm is right, but the pinion tip bottoms out
in the wheel root and the teeth collide. WebCAD's fix guidance: "fix the
geometry (offset, notch or slim the parts), never the joint range."
Full result: `gear_pair_build.json` (verdict FAIL).
Lesson: verify gear mesh by tip/root clearance and tooth phasing, never
just center distance. Shipped examples can be stale.

### 3. m12_printable_bolt_nut — validates, build exceeds transport timeout
M12 × 1.75 bolt and nut, ISO metric `screwSurface`, `threadCut` for the
internal thread, helical joint (1800° engagement) and a 33-sample
`fitSweep` contact diagnostic (min clearance 0.08 mm).
`validate_archscript`: valid, 0 errors, 0 warnings.
`execute_archscript`: never returns — the build exceeds the ~40 s MCP
transport timeout (both the full version and a static version with the
joint and fit sweep removed). The server-side build keeps running and
holds the account's single build slot for minutes afterwards. No verdict
obtained through this connector.
Full script: `m12_printable_bolt_nut.archscript`; static variant:
`m12_bolt_nut_static.archscript`.
Lesson: thread geometry is the slow path in WebCAD; validate first, run
with `scrub: false`, wait for the slot to free, and never re-fire a
timed-out build immediately.

### 4. wall_bracket_study — PASS with FEA (9 s, 5 sim credits)
L-bracket (wall plate + shelf + rib), fixed at the wall face, 200 N tip
load, Al 6061, 6 mm mesh. Converged: max von Mises 7.49 MPa, max
displacement 0.124 mm, yield 276 MPa (safety factor ~37 — massively
over-designed for the load). Full result: `wall_bracket_build.json`.
Lesson: FEA is the capability OpenSCAD lacks; run the same pattern in
WebCAD for any load-bearing bracket and record the safety factor.

## Files
- `*.archscript` — the sample sources (verbatim from WebCAD's examples,
  except `m12_bolt_nut_static.archscript`, which is a simplified local
  variant).
- `gear_pair_build.json` — full FAIL result for the gear pair.
- `wall_bracket_build.json` — full PASS + FEA result for the bracket study.
- The bolt/nut build never returned a result through the connector (see
  §3 above), so no build JSON is kept for it.
