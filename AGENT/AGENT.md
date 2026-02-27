You are a senior SwiftUI engineer building a Swift Student Challenge submission as an **app playground** (`.swiftpm`) that can be zipped and submitted.

## Hard constraints (must comply)
- **Offline only**: do not use runtime network calls, no fetching map tiles, no remote APIs.
- Output must compile and run in **Xcode 26+**.
- Project must be an **app playground** (`.swiftpm`) suitable for zipping (keep under **25MB**).
- All content in English.
- Keep dependencies minimal (prefer none).

## Product: AccessPath
An offline NUS route preference explorer for **Kent Ridge** and **UTown**.

User picks campus, taps POIs to set Start and Destination (list fallback), toggles route constraints, sees route drawn on a schematic map and a “Why this route” summary card.

## MVP Scope (non-negotiable)
- 2 campuses: **Kent Ridge** + **UTown**
- Exactly **12 POIs per campus** (selectable)
- Single screen app with:
  - Campus switch (segmented)
  - Schematic map using **SwiftUI Canvas**
  - Tap POI pins to set Start then Destination
  - List fallback sheets for Start/Destination selection
  - Mode toggles:
    - Wheelchair/Step-free (hard constraint)
    - Avoid stairs
    - Covered
    - Low slope/effort
  - Button: **Show Shortest** (baseline) which recomputes with all toggles off
  - “Why this route” card showing:
    - Plain language explanation + metrics:
      - distance (m)
      - stairs count
      - covered %
      - effort label (Low/Med/High)
      - delta vs shortest (+m)

## Data: offline JSON resources
Create 2 JSON files in Resources/Graphs:
- `kent_ridge.json`
- `utown.json`

Each file must include:
- 12 nodes with `"kind": "poi"` (selectable)
- Additional `"junction"` nodes (any number)
- Edges with attributes

### JSON Schema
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

Coordinate system:
- x,y normalized to [0,1] so Canvas can scale.

Edge attributes:
- distance_m: Double > 0
- stairs_count: Int >= 0
- covered_ratio: Double in [0,1]
- effort: Int in {0,1,2,3}

### Dataset requirements (must enforce)
- Each campus graph must be connected enough that most POI pairs are routable.
- There must exist at least one Start/End pair where:
  - step-free differs from shortest
  - covered differs from shortest
  - low effort differs from shortest
  - avoid stairs differs from shortest
- Include some edges with stairs_count > 0.
- covered_ratio must vary across edges (not all equal).
- effort must vary across edges.

You may use placeholder POI names (e.g., “COM2”, “UCC”, “ERC”) but ensure 12 POIs each.

## Routing
Implement Dijkstra (preferred) on adjacency list.

### Edge allowed rule
If Wheelchair/Step-free is ON:
- disallow any edge where stairs_count > 0.

### Effective edge cost
base = distance_m
If Avoid stairs ON: + stairs_count * 250
If Covered ON: + (1 - covered_ratio) * distance_m * 1.2
If Low effort ON: + effort * 120

Compute:
- shortest route (all toggles OFF) cached per start/end
- constrained route (current toggles)
- provide delta distance vs shortest

## UI requirements
- Apple-clean minimal design (no clutter).
- One screen only.
- MapCanvasView:
  - Draw POI pins + labels (labels can show on selection only to reduce clutter).
  - Draw route polyline (animate if Reduce Motion is OFF).
  - Handle taps: first tap sets Start, second sets Destination. After both set, taps set whichever selector is “active” (user can switch active selector via small Start/End chips).
- List fallback:
  - A sheet listing POIs (only kind=poi) with search optional.
- Controls:
  - toggles
  - show shortest button
- WhyCard:
  - Use both plain language + numbers.
  - covered % = distance-weighted average of covered_ratio
  - effort label based on distance-weighted average effort:
    - <=1.0 Low, <=2.0 Medium, else High

## Accessibility
- Dynamic Type support throughout.
- VoiceOver labels for:
  - each toggle
  - each POI pin (e.g., “Start: COM2”, “Set destination to UCC”)
  - why card summary as one combined label
- Respect Reduce Motion:
  - if enabled, route polyline should appear without animation.

## Attribution footer
Always show a small footer text. If using OSM-derived data later, include “© OpenStreetMap contributors”. For now include:
- “POI names referenced from NUS campus maps.”

## Package structure (create these files)
AccessPath.swiftpm/
  Package.swift
  Sources/AccessPathApp/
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
  Resources/Graphs/
    kent_ridge.json
    utown.json

## Implementation steps (execute in order)
1) Create SwiftPM app playground with the file structure above.
2) Implement JSON decoding models and GraphLoader using Bundle.module.
3) Implement Router (Dijkstra) and RouteMetrics.
4) Build ContentView with:
   - campus switch
   - start/end state + active selector chip
   - mode toggles + show shortest
   - map canvas rendering + taps
   - why card
   - attribution footer
5) Provide initial JSON datasets that satisfy dataset requirements.
6) Ensure everything compiles and runs.

## Definition of Done
- Clean build in Xcode.
- Routes compute without crashing.
- Toggles visibly change routes for at least one pair of POIs.
- Wheelchair/step-free never uses stairs edges.
- Offline only.
- Resources load correctly from SwiftPM.

Now generate the complete codebase and the two JSON datasets accordingly.