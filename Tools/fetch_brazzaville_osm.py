#!/usr/bin/env python3
"""Download a small OpenStreetMap extract for CONGO LIFE.

Usage:
  python fetch_brazzaville_osm.py

The output is GeoJSON and remains a source-data file; it is not a finished 3D city.
It uses the public Overpass API and requires Python 3 + requests.
"""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

import requests

# Broad city bounding box; refine the final game boundary from OSM administrative
# relations rather than treating this rectangle as the municipal boundary.
SOUTH, WEST, NORTH, EAST = -4.40, 15.10, -4.10, 15.40
OVERPASS_URL = "https://overpass-api.de/api/interpreter"
OUTPUT = Path(__file__).resolve().parents[1] / "Assets" / "MapData" / "brazzaville_osm.geojson"

QUERY = f"""
[out:json][timeout:180];
(
  way[highway]({SOUTH},{WEST},{NORTH},{EAST});
  way[building]({SOUTH},{WEST},{NORTH},{EAST});
  way[landuse]({SOUTH},{WEST},{NORTH},{EAST});
  way[natural]({SOUTH},{WEST},{NORTH},{EAST});
  way[leisure]({SOUTH},{WEST},{NORTH},{EAST});
  way[waterway]({SOUTH},{WEST},{NORTH},{EAST});
  way[water]({SOUTH},{WEST},{NORTH},{EAST});
  way[aeroway]({SOUTH},{WEST},{NORTH},{EAST});
  way[railway]({SOUTH},{WEST},{NORTH},{EAST});
  relation[boundary=administrative][name~"Brazzaville",i]({SOUTH},{WEST},{NORTH},{EAST});
  node[place]({SOUTH},{WEST},{NORTH},{EAST});
  node[amenity]({SOUTH},{WEST},{NORTH},{EAST});
  node[shop]({SOUTH},{WEST},{NORTH},{EAST});
  node[tourism]({SOUTH},{WEST},{NORTH},{EAST});
  node[healthcare]({SOUTH},{WEST},{NORTH},{EAST});
  node[historic]({SOUTH},{WEST},{NORTH},{EAST});
);
out geom;
"""

def main() -> int:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    headers = {"User-Agent": "CONGO-LIFE-map-research/0.1 (OpenStreetMap data; educational game prototype)"}
    try:
        response = requests.post(OVERPASS_URL, data={"data": QUERY}, headers=headers, timeout=240)
        response.raise_for_status()
        payload = response.json()
    except Exception as exc:
        print(f"OSM download failed: {exc}", file=sys.stderr)
        return 1

    features = []
    for element in payload.get("elements", []):
        tags = element.get("tags", {})
        if element["type"] == "node":
            geometry = {"type": "Point", "coordinates": [element["lon"], element["lat"]]}
        elif element["type"] == "way" and "geometry" in element:
            coords = [[p["lon"], p["lat"]] for p in element["geometry"]]
            is_area = len(coords) >= 4 and coords[0] == coords[-1] and any(
                key in tags for key in ("building", "landuse", "natural", "leisure", "aeroway", "waterway", "water")
            )
            geometry = ({"type": "Polygon", "coordinates": [coords]} if is_area
                        else {"type": "LineString", "coordinates": coords})
        else:
            # Relation geometry can be large/complex; preserve its tags in a
            # separate properties-only record for later boundary processing.
            continue
        features.append({
            "type": "Feature",
            "id": f"{element['type']}/{element['id']}",
            "properties": {"osm_type": element["type"], "osm_id": element["id"], **tags},
            "geometry": geometry,
        })

    collection = {
        "type": "FeatureCollection",
        "name": "Brazzaville OpenStreetMap extract",
        "source": "© OpenStreetMap contributors",
        "license": "Open Database License (ODbL)",
        "features": features,
    }
    OUTPUT.write_text(json.dumps(collection, ensure_ascii=False), encoding="utf-8")
    print(f"Saved {len(features)} OSM features to {OUTPUT}")
    print("Review the extract and OSM attribution before using it in a release.")
    time.sleep(0.2)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
