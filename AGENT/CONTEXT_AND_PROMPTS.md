# AccessPath — Full Context & Parallel Agent Prompts

Use this file as the single source of truth for another agent working in parallel. It contains product context, technical spec, current state, and copy-paste prompts for independent workstreams.

---

## Part 1: Product & Constraints

### What we are building
**AccessPath** is an offline NUS route preference explorer for **Kent Ridge** and **UTown**. It is a Swift Student Challenge submission as an **app playground** (`.swiftpm`) that can be zipped and submitted.

- User picks campus, taps POIs to set Start and Destination (list fallback), toggles route constraints, sees route on a schematic map and a “Why this route” summary card.
- One-liner: *Pick start/destination, toggle constraints (Shortest, Wheelchair/Step-free, Avoid Stairs, Covered, Low Slope/Effort), see route + “why this route” explanation.*

### Hard constraints (must comply)
- **Offline only**: no runtime network calls, no map tiles, no remote APIs.
- Build with **Xcode 26+** (or Swift Playgrounds 4.6+); output must compile and run.
- Project is an **app playground** (`.swiftpm`); zip must stay **under 25MB**.
- All content in **English**.
- **Minimal dependencies** (prefer none).

### MVP scope (non-negotiable)
- **2 campuses**: Kent Ridge, UTown.
- **Exactly 12 POIs per campus** (selectable).
- **Single screen** with:
  - Campus switch (segmented).
  - Schematic map via **SwiftUI Canvas**.
  - Tap POI pins → set Start then Destination; list fallback sheets.
  - Mode toggles: Wheelchair/Step-free (hard), Avoid stairs, Covered, Low slope/effort.
  - **Show Shortest** button (baseline, all toggles off).
  - “Why this route” card: plain language + distance (m), stairs, covered %, effort label, delta vs shortest.

---

## Part 2: Data & Schema

### JSON location
- `AccessPath.swiftpm/Resources/Graphs/kent_ridge.json`
- `AccessPath.swiftpm/Resources/Graphs/utown.json`

### JSON schema (each file)
```json
{
  "campusId": "kent_ridge",
  "campusName": "Kent Ridge",
  "boundsHint": { "minX": 0, "minY": 0, "maxX": 1, "maxY": 1 },
  "nodes": [
    { "id": "poi_1", "name": "POI Name", "kind": "poi", "x": 0.2, "y": 0.3 },
    { "id": "j_1", "name": "", "kind": "junction", "x": 0.25, "y": 0.35 }
  ],
  "edges": [
    {
      "from": "poi_1",
      "to": "j_1",
      "distance_m": 120,
      "stairs_count": 0,
      "covered_ratio": 0.7,
      "effort": 1
    }
  ]
}
```

- **Coordinates**: x, y normalized to [0, 1] for Canvas scaling.
- **Node kinds**: `"poi"` = selectable pin; `"junction"` = routing vertex only.
- **Edge attributes**: `distance_m` (Double > 0), `stairs_count` (Int ≥ 0), `covered_ratio` (0..1), `effort` (0..3).

### Dataset requirements (must enforce)
- Graph connected so most POI pairs are routable.
- At least one Start/End pair where: step-free, covered, low effort, and avoid-stairs each produce a **different** route than shortest.
- Some edges with `stairs_count > 0`.
- `covered_ratio` and `effort` must **vary** across edges (not all equal).

---

## Part 3: Routing

- **Algorithm**: Dijkstra on adjacency list (bidirectional edges).
- **Edge allowed**: If Wheelchair/Step-free ON → disallow any edge with `stairs_count > 0`.
- **Effective cost**:  
  - base = `distance_m`  
  - If Avoid stairs ON: + `stairs_count * 250`  
  - If Covered ON: + `(1 - covered_ratio) * distance_m * 1.2`  
  - If Low effort ON: + `effort * 120`
- **Compute**: shortest route (all toggles OFF) cached per start/end; constrained route with current toggles; delta distance vs shortest for the “Why” card.

---

## Part 4: UI & Accessibility

- **UI**: Apple-clean, one screen. Map: POI pins + labels (e.g. on selection only), route polyline (animate unless Reduce Motion). First tap = Start, second = Destination; after both set, taps set the “active” selector (Start/End chips). List fallback = sheet of POIs with optional search. Why card: plain language + numbers; covered % = distance-weighted average of `covered_ratio`; effort label from distance-weighted effort: ≤1 Low, ≤2 Medium, else High.
- **Accessibility**: Dynamic Type; VoiceOver labels for toggles, each POI pin (e.g. “Start: COM2”, “Set destination to UCC”), and one combined label for the why card; respect Reduce Motion (no route animation when enabled).
- **Footer**: “POI names referenced from NUS campus maps.” (If OSM-derived data is used later, add “© OpenStreetMap contributors”.)

---

## Part 5: Package structure (existing)

```
AccessPath.swiftpm/
  Package.swift
  Sources/AccessPathApp/
    AppMain.swift
    ContentView.swift
    Models/
      CampusGraph.swift, Node.swift, Edge.swift, RouteMode.swift, RouteResult.swift
    Services/
      GraphLoader.swift, Router.swift, RouteMetrics.swift
    UI/
      MapCanvasView.swift, PoiPinView.swift, ModePanelView.swift,
      WhyCardView.swift, SelectorSheetView.swift, AttributionFooterView.swift
    Utils/
      Geometry.swift
  Resources/Graphs/
    kent_ridge.json
    utown.json
```

---

## Part 6: Current state (what’s already built)

- **Package**: SwiftPM app playground with `.iOSApplication` (Swift 6.0); resources via `.process("Resources")`.
- **Models**: `Node`, `Edge`, `CampusGraph`, `RouteMode`, `RouteResult`; JSON decoding with `CodingKeys` for snake_case.
- **Services**: `GraphLoader` (Bundle.module, subdirectory `Graphs`); `Router` (Dijkstra, allows/effectiveCost from `RouteMode`); `RouteMetrics` (WhyCardData, explanation, effort label, accessibility summary).
- **UI**: `ContentView` with campus picker, map, Start/Destination chips and list sheets, mode toggles, Show Shortest, why card, attribution footer. `MapCanvasView`: Canvas (base edges + route polyline), POI buttons with `PoiPinView`, tap handling, route animation gated by `accessibilityReduceMotion`. `ModePanelView`, `WhyCardView`, `SelectorSheetView` (searchable), `AttributionFooterView`. `Geometry.swift`: normalized → Canvas point.
- **Data**: `kent_ridge.json` and `utown.json` each have 12 POIs, junction nodes, edges with varied stairs/covered/effort; validated: all POI pairs routable, and step-free / avoid-stairs / covered / low-effort each differ from shortest for at least one pair.

**Not yet verified in this environment**: Full Xcode build/run (CLI `swift package` on this machine uses an older toolchain that doesn’t support `.iOSApplication`). Linting on the Swift sources reports no issues.

---

## Part 7: Definition of done

- [ ] Clean build in Xcode (open `AccessPath.swiftpm`).
- [ ] Routes compute without crashing; toggles visibly change routes for at least one POI pair.
- [ ] Wheelchair/step-free never uses stairs edges.
- [ ] Offline only; resources load via SwiftPM.
- [ ] Why card shows correct metrics and readable explanation; Show Shortest works.
- [ ] Accessibility: Dynamic Type, VoiceOver labels, Reduce Motion for route animation.
- [ ] Attribution footer present; zip ≤ 25MB.

---

## Part 8: Parallel agent prompts (copy-paste)

Give one prompt per agent; each is self-contained with context reference.

---

### Prompt A — Build verification & small fixes

**Context**: Read `AGENT/CONTEXT_AND_PROMPTS.md` (Parts 1–7). AccessPath is an offline NUS route explorer app playground in `AccessPath.swiftpm/`.

**Task**:  
1. Open the package in Xcode (open `AccessPath.swiftpm` folder). Ensure it builds for an iOS target (simulator or “My Mac (Designed for iPad)”).  
2. Fix any build or runtime errors you find (e.g. missing imports, wrong API usage, resource loading).  
3. Do **not** change the JSON schema or routing formulas; only fix Swift/package issues.  
4. Confirm: app launches, campus switch works, selecting Start and Destination shows a route, toggles and “Show Shortest” change or reset the route, Why card updates, and step-free never uses stairs.  
5. If the project uses Swift 6 and your Xcode is older, either document the minimum Xcode version or suggest a single minimal change to the manifest that keeps it an app playground while allowing the build (only if necessary).

**Output**: Short report: build success/failure, list of changes made, and any remaining issues or version notes.

---

### Prompt B — Accessibility & polish pass

**Context**: Read `AGENT/CONTEXT_AND_PROMPTS.md` (Parts 1–7). AccessPath is an offline NUS route explorer app playground in `AccessPath.swiftpm/`.

**Task**:  
1. Review all UI text and controls in `Sources/AccessPathApp/UI/` and `ContentView.swift`. Ensure every interactive element has an appropriate `accessibilityLabel` (and hint if needed).  
2. Ensure all text uses Dynamic Type (e.g. semantic or scalable fonts where appropriate).  
3. Verify Reduce Motion: when `accessibilityReduceMotion` is true, the route polyline must not animate (instant draw).  
4. Add a single combined VoiceOver label for the “Why this route” card so the whole card is read as one summary (see `WhyCardData.accessibilitySummary` and `WhyCardView`).  
5. Check contrast and touch targets; avoid low-contrast or tiny-only text.  
6. Do not change routing logic or JSON; only UI and accessibility.

**Output**: List of files and changes made; confirm VoiceOver and Reduce Motion behavior.

---

### Prompt C — Dataset validation script & docs

**Context**: Read `AGENT/CONTEXT_AND_PROMPTS.md` (Parts 1–7). AccessPath uses two JSON graphs in `AccessPath.swiftpm/Resources/Graphs/` (kent_ridge.json, utown.json).

**Task**:  
1. Add a small validation script (e.g. Python or Swift script runnable from the repo root) that:  
   - Loads both JSON files.  
   - Checks each has exactly 12 nodes with `kind == "poi"`.  
   - Verifies at least one edge has `stairs_count > 0`.  
   - Verifies `covered_ratio` and `effort` vary (not all same).  
   - Optionally checks that the graph is connected and that for each mode (step-free, avoid-stairs, covered, low-effort) at least one POI pair yields a different path than shortest.  
2. Place the script in `AGENT/` (e.g. `validate_graphs.py` or `validate_graphs.swift`) and add a short README or comment in this context file describing how to run it.  
3. Do not modify the JSON content unless you are only fixing a typo or an invalid value that breaks the schema.

**Output**: Script path, how to run it, and a one-line summary of what it checks.

---

### Prompt D — UX copy & Why card wording

**Context**: Read `AGENT/CONTEXT_AND_PROMPTS.md` (Parts 1–7). AccessPath is an offline NUS route explorer; the “Why this route” card and mode toggles need clear, consistent English.

**Task**:  
1. Review `RouteMetrics.buildWhyCard` (and related explanation strings) in `Sources/AccessPathApp/Services/RouteMetrics.swift` and any user-facing strings in `ModePanelView`, `WhyCardView`, and `ContentView`.  
2. Propose or apply short, plain-language improvements for:  
   - Toggle labels (e.g. “Wheelchair / Step-free”, “Avoid stairs”, “Covered”, “Low slope / effort”).  
   - Why card explanation lines (e.g. step-free, avoid stairs, covered, low effort, shortest).  
   - Button “Show Shortest” and any “Pick on map” or list sheet titles.  
3. Keep tone friendly and accessible; avoid jargon. Do not change routing logic or data schema.

**Output**: List of string changes (file + old → new) and, if applicable, a short copy guideline for future edits.

---

### Prompt E — Submission packaging & size

**Context**: Read `AGENT/CONTEXT_AND_PROMPTS.md` (Parts 1–7). AccessPath must be submitted as a zipped app playground, zip ≤ 25MB.

**Task**:  
1. From the repo root, create a zip of `AccessPath.swiftpm` (e.g. `AccessPath.zip` containing the folder `AccessPath.swiftpm/`).  
2. Report the zip size; if over 25MB, identify large assets (e.g. in Resources) and suggest removals or alternatives (no network, no MapKit tiles).  
3. Add to `AGENT/` or the repo root a short “Submission” section or file with: how to build in Xcode, how to create the zip, and the 25MB checklist item.  
4. Do not add binary assets or network calls; keep the app offline.

**Output**: Zip size, steps to reproduce the zip, and any size-reduction suggestions if needed.

---

## Part 9: Reference — Key file roles

| File | Role |
|------|------|
| `Package.swift` | App playground manifest; `.process("Resources")` for JSON. |
| `AppMain.swift` | `@main` entry; ContentView in WindowGroup. |
| `ContentView.swift` | Campus picker, map, start/dest state, chips, sheets, mode binding, Show Shortest, why card, footer; loads graph on appear/campus change; recomputes route on mode/selection change. |
| `GraphLoader.swift` | Loads JSON from Bundle.module, subdirectory "Graphs". |
| `Router.swift` | Dijkstra; uses RouteMode.allows(edge) and effectiveCost(for:). |
| `RouteMetrics.swift` | Builds WhyCardData (explanation, distance, stairs, covered%, effort label, delta vs shortest). |
| `MapCanvasView.swift` | Canvas (edges + route), POI buttons, tap → onPOITap; route animation when !reduceMotion. |
| `RouteMode.swift` | stepFree, avoidStairs, covered, lowEffort; allows(edge), effectiveCost(for:). |
| `kent_ridge.json` / `utown.json` | 12 POIs + junctions + edges; normalized coords; varied stairs/covered/effort. |

---

End of context and prompts. When handing off, point the agent to this file and assign one of the prompts (A–E) so work can proceed in parallel without overlapping core logic or data schema.
