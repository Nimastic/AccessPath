#!/usr/bin/env python3
"""
Validate bundled campus graph JSONs for AccessPath.

Run from the repo root:
  python3 AGENT/validate_graphs.py
"""

from __future__ import annotations

import heapq
import itertools
import json
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Tuple


REPO_ROOT = Path(__file__).resolve().parent.parent
GRAPHS_DIR = REPO_ROOT / "AccessPath.swiftpm" / "Resources" / "Graphs"
GRAPH_FILES = ("kent_ridge.json", "utown.json")


MODES = {
    "shortest": {
        "stepFree": False,
        "avoidStairs": False,
        "covered": False,
        "lowEffort": False,
    },
    "stepFree": {
        "stepFree": True,
        "avoidStairs": False,
        "covered": False,
        "lowEffort": False,
    },
    "avoidStairs": {
        "stepFree": False,
        "avoidStairs": True,
        "covered": False,
        "lowEffort": False,
    },
    "covered": {
        "stepFree": False,
        "avoidStairs": False,
        "covered": True,
        "lowEffort": False,
    },
    "lowEffort": {
        "stepFree": False,
        "avoidStairs": False,
        "covered": False,
        "lowEffort": True,
    },
}


@dataclass(frozen=True)
class Route:
    node_path: Tuple[str, ...]
    cost: float


def load_graph(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def build_adjacency(edges: Iterable[dict]) -> Dict[str, List[Tuple[str, dict]]]:
    adjacency: Dict[str, List[Tuple[str, dict]]] = {}
    for edge in edges:
        adjacency.setdefault(edge["from"], []).append((edge["to"], edge))
        adjacency.setdefault(edge["to"], []).append((edge["from"], edge))
    return adjacency


def edge_allowed(edge: dict, mode: dict) -> bool:
    return not (mode["stepFree"] and edge["stairs_count"] > 0)


def edge_cost(edge: dict, mode: dict) -> float:
    distance = float(edge["distance_m"])
    cost = distance
    if mode["avoidStairs"]:
        cost += float(edge["stairs_count"]) * 250.0
    if mode["covered"]:
        cost += (1.0 - float(edge["covered_ratio"])) * distance * 1.2
    if mode["lowEffort"]:
        cost += float(edge["effort"]) * 120.0
    return cost


def dijkstra(graph: dict, start: str, destination: str, mode: dict) -> Optional[Route]:
    nodes = {node["id"] for node in graph["nodes"]}
    if start not in nodes or destination not in nodes:
        return None
    if start == destination:
        return Route(node_path=(start,), cost=0.0)

    adjacency = build_adjacency(graph["edges"])
    best_cost: Dict[str, float] = {start: 0.0}
    previous: Dict[str, Tuple[str, dict]] = {}
    queue: List[Tuple[float, str]] = [(0.0, start)]

    while queue:
        current_cost, node_id = heapq.heappop(queue)
        if current_cost != best_cost.get(node_id):
            continue
        if node_id == destination:
            break

        for next_id, edge in adjacency.get(node_id, []):
            if not edge_allowed(edge, mode):
                continue
            next_cost = current_cost + edge_cost(edge, mode)
            if next_cost < best_cost.get(next_id, float("inf")):
                best_cost[next_id] = next_cost
                previous[next_id] = (node_id, edge)
                heapq.heappush(queue, (next_cost, next_id))

    if destination not in best_cost:
        return None

    path: List[str] = []
    cursor = destination
    while True:
        path.append(cursor)
        if cursor == start:
            break
        cursor, _ = previous[cursor]
    path.reverse()

    return Route(node_path=tuple(path), cost=best_cost[destination])


def validate_graph(graph: dict, source_name: str) -> List[str]:
    errors: List[str] = []

    nodes = graph.get("nodes", [])
    edges = graph.get("edges", [])
    poi_nodes = [node for node in nodes if node.get("kind") == "poi"]
    if len(poi_nodes) != 12:
        errors.append(f"{source_name}: expected exactly 12 POIs, found {len(poi_nodes)}")

    if not any(int(edge.get("stairs_count", 0)) > 0 for edge in edges):
        errors.append(f"{source_name}: expected at least one edge with stairs_count > 0")

    covered_values = {float(edge.get("covered_ratio", 0.0)) for edge in edges}
    effort_values = {int(edge.get("effort", 0)) for edge in edges}
    if len(covered_values) <= 1:
        errors.append(f"{source_name}: covered_ratio does not vary across edges")
    if len(effort_values) <= 1:
        errors.append(f"{source_name}: effort does not vary across edges")

    poi_ids = [node["id"] for node in poi_nodes]

    unroutable_pairs: List[Tuple[str, str]] = []
    differing_pair_by_mode: Dict[str, Optional[Tuple[str, str]]] = {
        mode_name: None for mode_name in MODES if mode_name != "shortest"
    }

    for start, destination in itertools.combinations(poi_ids, 2):
        shortest = dijkstra(graph, start, destination, MODES["shortest"])
        if shortest is None:
            unroutable_pairs.append((start, destination))
            continue

        for mode_name, mode in MODES.items():
            if mode_name == "shortest":
                continue
            if differing_pair_by_mode[mode_name] is not None:
                continue
            routed = dijkstra(graph, start, destination, mode)
            if routed is not None and routed.node_path != shortest.node_path:
                differing_pair_by_mode[mode_name] = (start, destination)

    if unroutable_pairs:
        errors.append(
            f"{source_name}: {len(unroutable_pairs)} POI pairs are not routable in shortest mode"
        )

    for mode_name, pair in differing_pair_by_mode.items():
        if pair is None:
            errors.append(
                f"{source_name}: no POI pair produced a different route for mode '{mode_name}'"
            )

    print(f"{source_name}: {len(nodes)} nodes, {len(edges)} edges, {len(poi_nodes)} POIs")
    for mode_name, pair in differing_pair_by_mode.items():
        if pair:
            print(f"  {mode_name}: differing pair {pair[0]} -> {pair[1]}")

    return errors


def main() -> int:
    all_errors: List[str] = []

    for filename in GRAPH_FILES:
        path = GRAPHS_DIR / filename
        if not path.exists():
            all_errors.append(f"Missing graph file: {path}")
            continue
        graph = load_graph(path)
        all_errors.extend(validate_graph(graph, filename))

    if all_errors:
        print("\nValidation failed:")
        for error in all_errors:
            print(f"- {error}")
        return 1

    print("\nAll graph checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
