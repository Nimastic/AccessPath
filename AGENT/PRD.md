# AccessPath — Swift Student Challenge MVP (Kent Ridge + UTown)

## 0) One-liner
An offline NUS route preference explorer: pick start/destination, toggle constraints (Shortest, Wheelchair/Step-free, Avoid Stairs, Covered, Low Slope/Effort), and instantly see the route + a “why this route” explanation.

## 1) Goals
### Primary goal (judge experience)
In < 3 minutes, demonstrate:
- Inclusive design: step-free routing option + accessibility-friendly UI
- Technical competence: graph routing (Dijkstra/A*) + clean state management
- Product clarity: obvious route differences across toggles + clear explanation card

### Secondary goals
- Offline-first, tiny assets, fast load
- Polished “Apple-clean” UI

## 2) Non-goals (explicitly out of scope for MVP)
- GPS navigation, turn-by-turn
- Live crowds/weather, network calls
- Full NUS-wide coverage beyond Kent Ridge + UTown
- Map tiles / MapKit online rendering
- Precise real-world navigation accuracy

## 3) Target users (story)
- Students/new visitors navigating campus
- People carrying heavy items or injured (avoid stairs / low effort)
- Wheelchair users / mobility constraints (step-free)
- Rainy-day commuters (covered paths)

## 4) Key constraints (must satisfy)
- Must run offline; no network required at runtime.
- Submission is an app playground (.swiftpm) zipped; total zip ≤ 25MB.
- Built with Swift Playgrounds 4.6+ or Xcode 26+.
- All content in English.
- Solo submission; OSS allowed with credit + rationale.

## 5) MVP scope (what we will build)
### Campuses
- Kent Ridge (12 POIs)
- UTown (12 POIs)

### Single-screen core loop
1) Select campus (Kent Ridge / UTown)
2) Tap POI pins to set Start and Destination (with list fallback)
3) Choose routing mode via toggles
4) Route animates on the schematic map
5) “Why” card shows tradeoffs (numbers + plain language)

### Routing modes (MVP)
- Shortest (baseline button; resets penalties)
- Wheelchair / Step-free (hard constraint: no stairs edges)
- Avoid Stairs (soft penalty)
- Covered (soft penalty)
- Low Slope/Effort (soft penalty)

## 6) User stories
- As a user, I can tap a POI pin to set Start.
- As a user, I can tap another POI to set Destination.
- As a user, I can also choose Start/Destination from a list (accessibility).
- As a user, I can toggle “Wheelchair/Step-free” and see a different route.
- As a user, I can toggle “Covered” and see a more sheltered route.
- As a user, I can toggle “Low effort” and see a route avoiding steep links.
- As a user, I can press “Show Shortest” to compare against constraints.
- As a user, I can read a simple summary explaining why this route was chosen.

## 7) UX spec (single screen)
### Header
- Title: “AccessPath”
- Campus picker: Segmented control (Kent Ridge / UTown)

### Map canvas (center)
- Schematic map drawn with SwiftUI Canvas.
- Pins for POIs.
- Route polyline overlay with animation.

### Selection controls (below map)
- Start row: “Start” + selected POI name + (Change) opens list; also “Pick on map” hint
- Destination row: same

Selection behavior:
- Default: first pin tap sets Start; second sets Destination.
- After both are set: tapping a pin sets whichever selector is “active” (toggle via small Start/End chips).

### Mode toggles
- Wheelchair/Step-free (ON/OFF)
- Avoid Stairs (ON/OFF)
- Covered (ON/OFF)
- Low Slope/Effort (ON/OFF)
- Button: “Show Shortest” (temporarily computes with all toggles OFF)

### “Why this route” card
Always visible once route computed.
Contents (both plain + numbers):
- Plain: “Step-free route” / “Avoids stairs where possible” / “Prioritizes covered paths” / “Lower effort route”
- Distance: ___ m
- Stairs: ___ (0 for step-free)
- Covered: ___% (average of edges weighted by distance)
- Effort: Low/Med/High (based on distance-weighted effort score)
- Note line if route is longer than shortest: “+___ m vs shortest”

### Footer attribution (small text)
- If using OSM-derived data: “© OpenStreetMap contributors (ODbL).”
- “POI names referenced from NUS campus map PDFs.”

## 8) Data model (offline JSON) — schema
We will ship 2 files:
- Resources/Graphs/kent_ridge.json
- Resources/Graphs/utown.json

### JSON structure
{
  "campusId": "kent_ridge",
  "campusName": "Kent Ridge",
  "boundsHint": { "minX": 0, "minY": 0, "maxX": 1, "maxY": 1 },
  "nodes": [
    { "id": "poi_com2", "name": "COM2", "kind": "poi", "x": 0.42, "y": 0.58 },
    { "id": "j_1", "name": "", "kind": "junction", "x": 0.40, "y": 0.55 }
  ],
  "edges": [
    {
      "from": "poi_com2",
      "to": "j_1",
      "distance_m": 120,
      "stairs_count": 0,
      "covered_ratio": 0.7,
      "effort": 1
    }
  ]
}

Node.kind:
- "poi" = selectable pin
- "junction" = invisible routing vertex

Edge fields:
- distance_m: positive number
- stairs_count: integer >= 0
- covered_ratio: 0..1
- effort: 0..3 (0 flat, 3 steep)

## 9) Routing algorithm
### Baseline
- Use Dijkstra for reliability and simplicity (A* optional later).

### Effective edge cost
base = distance_m

Hard constraint:
- If Wheelchair/Step-free ON and stairs_count > 0 → edge is NOT allowed.

Soft penalties (applied if toggle is ON):
- Avoid Stairs: + stairs_count * 250
- Covered: + (1 - covered_ratio) * distance_m * 1.2
- Low Effort: + effort * 120

Notes:
- Keep weights obvious so route changes are visible with small graphs.

## 10) Route metrics computation (“Why card”)
Given path edges E:
- totalDistance = sum(distance_m)
- stairsTotal = sum(stairs_count)
- coveredPct = (sum(distance_m * covered_ratio) / totalDistance) * 100
- effortAvg = sum(distance_m * effort) / totalDistance
- effortLabel: 0..1 = Low, 1..2 = Med, 2..3 = High

Shortest comparison:
- Compute shortest route cost with all toggles OFF (cached per start/end).
- Show deltaDistance = totalDistance - shortestDistance.

## 11) Accessibility requirements (MVP)
- VoiceOver labels for every control, pin, and summary
- Dynamic Type for all text
- Respect Reduce Motion (fallback to no route animation if enabled)
- High contrast-friendly styling (no low-contrast tiny text)

## 12) Technical requirements
- No runtime network calls
- No heavy dependencies; keep zip small (< 25MB)
- Load JSON via bundled resources (SwiftPM Bundle.module)
- SwiftUI + Canvas for drawing

## 13) Risks & mitigations
- Risk: building “whole NUS” is too large → scope to 2 campuses with 12 POIs each.
- Risk: drawing real map artwork (copyright) → draw custom schematic.
- Risk: unclear route differences → ensure weights produce visible deltas and have “Show Shortest”.

## 14) Milestones (suggested)
M1 (Day 1): Project compiles; UI skeleton; campus switch; placeholder pins
M2 (Day 2): JSON loading; graph model; pin selection + list fallback
M3 (Day 3): Dijkstra routing; route drawing + animation
M4 (Day 4): Toggles + penalties; “Show Shortest” compare
M5 (Day 5): Why card metrics; accessibility labels; Reduce Motion handling
M6 (Day 6): Populate real POIs + edges for Kent Ridge + UTown; polish
M7 (Day 7): Submission packaging; final pass for size/offline

## 15) Submission checklist (MVP)
- [ ] Runs fully offline
- [ ] Zip ≤ 25MB
- [ ] App playground (.swiftpm) builds/runs
- [ ] 2 campuses, 12 POIs each, routes work
- [ ] Wheelchair constraint works (no stairs)
- [ ] Why card accurate and readable
- [ ] Attribution present (if OSM-derived data used)
# context.md

You are an AI coding agent building a Swift Student Challenge submission.

## Non-negotiable constraints
- Must run offline; do not use runtime network calls.
- Submission format is an app playground (.swiftpm) placed in a ZIP.
- Keep total ZIP size under 25MB.
- Build using Xcode 26+ (SwiftUI).
- All UI text/content in English.

## Product
AccessPath: an offline route preference explorer for NUS campuses (Kent Ridge + UTown).
Single screen, Apple-clean UI, quick to understand in <3 minutes.

## Deliverable
A compiling Swift package app playground (.swiftpm) with:
- SwiftUI single-screen app
- Canvas-based schematic map
- 2 campus datasets bundled as JSON resources
- Dijkstra routing with toggle-based constraints/penalties
- “Why this route” summary + “Show Shortest” button
- Accessibility basics (VoiceOver labels, Dynamic Type, Reduce Motion)

## Repository / package structure (recommended)
AccessPath.swiftpm/
  Package.swift
  Sources/
    AccessPathApp/
      AppMain.swift
      ContentView.swift
      Models/
        CampusGraph.swift
        Node.swift
        Edge.swift
        RouteMode.swift
        RouteResult.swift
      Services/
        GraphLoader.swift
        Router.swift
        RouteMetrics.swift
      UI/
        MapCanvasView.swift
        PoiPinView.swift
        ModePanelView.swift
        WhyCardView.swift
        SelectorSheetView.swift
        AttributionFooterView.swift
      Utils/
        Geometry.swift
  Resources/
    Graphs/
      kent_ridge.json
      utown.json

## SwiftPM resources
- Add Resources via Package.swift using `.process("Resources")`
- Load JSON using `Bundle.module.url(forResource:..., withExtension:...)`

## Core data structures (Swift)
- Node: id, name, kind (poi|junction), x, y (0..1 normalized)
- Edge: from, to, distance_m, stairs_count, covered_ratio(0..1), effort(0..3)
- CampusGraph: campusId, campusName, nodes[], edges[]

## Interaction requirements
- Tap POIs on map to set Start then Destination.
- Provide list fallback (sheet) for Start/Destination selection.
- Campus switch loads corresponding graph and resets route selection.

## Routing requirements
- Implement Dijkstra on adjacency list.
- Edge allowed check:
  - if step-free ON and stairs_count>0 => disallow edge.
- Soft penalties:
  - avoidStairs: + stairs_count * 250
  - covered: + (1 - covered_ratio) * distance_m * 1.2
  - lowEffort: + effort * 120
- “Show Shortest” button:
  - compute route with all toggles OFF (baseline)
  - show overlay or just recompute and update summary to indicate baseline

## Rendering requirements
- MapCanvasView draws:
  - campus outline (optional simple rectangle/shape)
  - edges faintly (optional)
  - POI pins (selectable)
  - highlighted route polyline (animated unless Reduce Motion)
- Coordinates are normalized: x,y in [0,1] mapped to Canvas size.

## “Why” metrics
Compute:
- totalDistance
- stairsTotal
- coveredPct = distance-weighted average
- effortAvg = distance-weighted average; map to Low/Med/High
Also compute shortestDistance for comparison and show delta.

## Accessibility requirements
- Use Dynamic Type fonts.
- Add accessibility labels:
  - pins: “Start/End: <POI>”
  - toggles: describe behavior
  - why card: read full summary
- Respect Reduce Motion:
  - if Reduce Motion enabled, do not animate route draw.

## Testing (lightweight)
- Unit test Router on a tiny hardcoded graph (optional).
- Manual sanity checks:
  - Step-free ON never uses stairs edges
  - Covered ON prefers higher covered_ratio when alternatives exist

## Implementation steps (order)
1) Create package app with ContentView scaffold.
2) Implement Models + JSON decoding.
3) Implement GraphLoader (Bundle.module).
4) Implement Router (Dijkstra) + RouteMode cost function.
5) Implement MapCanvasView (draw pins, handle taps, draw route).
6) Implement mode toggles + “Show Shortest”.
7) Implement WhyCard metrics + attribution footer.
8) Populate real datasets for Kent Ridge + UTown (12 POIs each).
9) Final polish + ensure no network usage + package as .swiftpm zip.

## Do NOT do
- No MapKit online tiles.
- No fetching OSM/NUS data at runtime.
- No large images or audio that risk size cap.
# data-collation.md

Goal: build two small offline graphs (Kent Ridge + UTown), 12 POIs each, with edges annotated for stairs/covered/effort.

## A) What you must collate (inputs)
For each campus:
1) 12 POIs (names + rough placement)
2) A set of junction nodes (usually 6–20) to make the graph route-able
3) Edges connecting POIs/junctions with attributes:
   - distance_m
   - stairs_count
   - covered_ratio (0..1)
   - effort (0..3)

## B) Recommended POI selection recipe (12 POIs)
Pick a balanced set:
- 4 academic / faculties / key buildings
- 3 food hubs
- 3 transit/landmarks (bus stop, MRT-ish anchor, major junction)
- 2 “student life” (sports / hall / event spaces)

Use the NUS PDFs to pick official names consistently.

## C) How to keep it simple (MVP-friendly)
- Treat stairs_count as 0 or 1 (binary) unless you have strong reason to count.
- covered_ratio can be one of: 0.0, 0.5, 1.0 (coarse buckets).
- effort can be one of: 0,1,2,3 by eyeballing slope/terrain.
- Distance can be approximate (meters) — consistency matters more than perfect accuracy.

## D) Two ways to build the dataset
### Option 1 (fastest, recommended): hand-curated schematic graph
1) Pick your 12 POIs and place them on a schematic (normalized x,y).
2) Add junction nodes wherever paths intersect.
3) Add edges along plausible walking paths.
4) Annotate each edge with attributes.

Pros: fastest, no tooling, stays copyright-safe, great for a 3-minute demo.
Cons: not geospatially accurate.

### Option 2 (OSM-assisted): extract paths with Overpass, then simplify
Use Overpass Turbo to export GeoJSON for footways/steps/covered tags, then manually simplify into your JSON graph.

Pros: more “real”.
Cons: more work; still must simplify heavily.

## E) Overpass Turbo query templates (optional)
Open Overpass Turbo, zoom to your campus area, then run:

Template 1: footways + steps + paths (uses current map bbox)
[out:json][timeout:25];
(
  way["highway"~"footway|path|steps|pedestrian"]({{bbox}});
);
out body;
>;
out skel qt;

Template 2: only steps
[out:json][timeout:25];
(
  way["highway"="steps"]({{bbox}});
);
out body;
>;
out skel qt;

Template 3: covered footways (common tagging)
[out:json][timeout:25];
(
  way["highway"~"footway|path|pedestrian"]["covered"]({{bbox}});
);
out body;
>;
out skel qt;

Then Export → GeoJSON in Overpass Turbo.

## F) Coordinate placement strategy (for schematic Canvas)
- Store x,y as normalized (0..1).
- Start with rough placements based on the PDF map.
- Iterate visually: tweak x,y until pins look reasonable.

## G) Data QA checklist
For each campus JSON:
- [ ] Exactly 12 nodes with kind="poi"
- [ ] Graph is connected (route exists between most POIs)
- [ ] There is at least ONE route where:
  - step-free differs from shortest
  - covered differs from shortest
  - low effort differs from shortest
  - avoid stairs differs from shortest
- [ ] At least one “stairs edge” exists so toggles have meaning
- [ ] covered_ratio not identical everywhere
- [ ] effort not identical everywhere

## H) Attribution note
If you derived any attributes from OpenStreetMap tags/data:
- Include visible attribution in the app footer.
- Keep attribution visible without requiring clicks.
# resources.md

## Apple — Swift Student Challenge (rules + submission format)
- https://developer.apple.com/swift-student-challenge/
- https://developer.apple.com/swift-student-challenge/eligibility/
- https://developer.apple.com/swift-student-challenge/policy/
- https://developer.apple.com/swift-student-challenge/get-ready/
- https://developer.apple.com/news/?id=f0xw4t5r
- https://developer.apple.com/forums/thread/806582

## NUS campus map PDFs (POI naming + reference)
- https://map.nus.edu.sg/
- Kent Ridge full version PDF:
  https://map.nus.edu.sg/assets/campusmap/pdf/campus_map_full_version.pdf
- UTown map PDF:
  https://map.nus.edu.sg/download/University-Town-Map.pdf

## OpenStreetMap tags (if you use OSM-derived attributes)
- Covered key: https://wiki.openstreetmap.org/wiki/Key:covered
- Steps: https://wiki.openstreetmap.org/wiki/Tag:highway=steps
- Incline: https://wiki.openstreetmap.org/wiki/Key:incline
- Wheelchair: https://wiki.openstreetmap.org/wiki/Key:wheelchair
- Sheltered walkways in SG (patterns): https://wiki.openstreetmap.org/wiki/Add_sheltered_walkways_in_Singapore

## Overpass Turbo (optional extraction to GeoJSON)
- https://overpass-turbo.eu/
- GeoJSON export doc: https://wiki.openstreetmap.org/wiki/Overpass_turbo/GeoJSON

## OSM licensing / attribution (if using OSM-derived data)
- https://www.openstreetmap.org/copyright
- https://osmfoundation.org/wiki/Licence/Attribution_Guidelines

## Swift / SwiftUI implementation references
- SwiftUI Canvas: https://developer.apple.com/documentation/swiftui/canvas
- WWDC “Add rich graphics to your SwiftUI app” (Canvas patterns):
  https://developer.apple.com/videos/play/wwdc2021/10021/
- SwiftPM resources (Bundle.module):
  https://developer.apple.com/documentation/xcode/bundling-resources-with-a-swift-package
- WWDC “Swift packages: Resources and localization”:
  https://developer.apple.com/videos/play/wwdc2020/10169/