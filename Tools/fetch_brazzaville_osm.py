#!/usr/bin/env python3
"""Download a compact administrative-area extract for the CONGO LIFE prototype.

The preferred query uses the OpenStreetMap administrative area named Brazzaville,
which avoids including Kinshasa across the Congo River. A broad bbox fallback is
kept only for cases where Overpass has no Brazzaville area available.
"""
from __future__ import annotations

import hashlib
import json
import os
import sys
import time
from pathlib import Path

import requests

SOUTH, WEST, NORTH, EAST = -4.40, 15.10, -4.10, 15.40
DEFAULT_OVERPASS_ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://overpass.nchc.org.tw/api/interpreter",
]
OVERPASS_ENDPOINTS = [
    url.strip() for url in os.getenv("OVERPASS_ENDPOINTS", ",".join(DEFAULT_OVERPASS_ENDPOINTS)).split(",")
    if url.strip()
]
OUTPUT = Path(__file__).resolve().parents[1] / "Assets" / "MapData" / "brazzaville_osm.geojson"
MAX_BUILDINGS = 12000
MAX_AREAS = 2500
MAX_ROADS = 12000
MAX_POIS = 3000

CITY_QUERY = """
[out:json][timeout:180];
area["name"="Brazzaville"]["boundary"="administrative"]["admin_level"~"5|6|7"]->.city;
(
  way[highway](area.city);
  way[building](area.city);
  way[landuse](area.city);
  way[natural](area.city);
  way[leisure](area.city);
  way[waterway](area.city);
  way[water](area.city);
  way[aeroway](area.city);
  way[railway](area.city);
  node[place](area.city);
  node[amenity](area.city);
  node[shop](area.city);
  node[tourism](area.city);
  node[healthcare](area.city);
  node[historic](area.city);
);
out geom;
"""

BBOX_QUERY = f"""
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
  node[place]({SOUTH},{WEST},{NORTH},{EAST});
  node[amenity]({SOUTH},{WEST},{NORTH},{EAST});
  node[shop]({SOUTH},{WEST},{NORTH},{EAST});
  node[tourism]({SOUTH},{WEST},{NORTH},{EAST});
  node[healthcare]({SOUTH},{WEST},{NORTH},{EAST});
  node[historic]({SOUTH},{WEST},{NORTH},{EAST});
);
out geom;
"""

def feature_from_element(element: dict) -> dict | None:
    tags = element.get("tags", {})
    kind = element.get("type")
    if kind == "node" and "lon" in element and "lat" in element:
        geometry = {"type": "Point", "coordinates": [element["lon"], element["lat"]]}
    elif kind == "way" and "geometry" in element:
        coords = [[p["lon"], p["lat"]] for p in element["geometry"]]
        is_area = len(coords) >= 4 and coords[0] == coords[-1] and any(
            key in tags for key in ("building", "landuse", "natural", "leisure", "aeroway", "waterway", "water")
        )
        geometry = ({"type": "Polygon", "coordinates": [coords]} if is_area
                    else {"type": "LineString", "coordinates": coords})
    else:
        return None

    # Keep only tags consumed by the game importer or useful for later detail.
    useful = {
        "building", "building:levels", "height", "name", "highway", "surface",
        "oneway", "lanes", "maxspeed", "landuse", "natural", "leisure",
        "water", "waterway", "aeroway", "railway", "amenity", "shop",
        "tourism", "place", "healthcare", "historic", "osm_type", "osm_id",
        "addr:street", "addr:housenumber",
    }
    props = {k: v for k, v in tags.items() if k in useful}
    props["osm_type"] = kind
    props["osm_id"] = element["id"]
    return {
        "type": "Feature",
        "id": f"{kind}/{element['id']}",
        "properties": props,
        "geometry": geometry,
    }

def stable_key(feature: dict) -> str:
    return hashlib.sha256(str(feature["id"]).encode("utf-8")).hexdigest()

def main() -> int:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    headers = {"User-Agent": "CONGO-LIFE-map-research/0.2 (OpenStreetMap data; educational game prototype)"}
    payload = None
    last_error = None
    transient_statuses = {429, 500, 502, 503, 504}

    for endpoint in OVERPASS_ENDPOINTS:
        # Retry once on the same instance, then fail over to the next one.
        for attempt, delay in enumerate((0, 8), start=1):
            if delay:
                print(f"Retrying {endpoint} in {delay}s (attempt {attempt}/2)...", flush=True)
                time.sleep(delay)
            print(f"Requesting Brazzaville OSM data from {endpoint} (attempt {attempt}/2)...", flush=True)
            try:
                response = requests.post(
                    endpoint, data={"data": CITY_QUERY}, headers=headers, timeout=(20, 240)
                )
                if response.status_code in transient_statuses:
                    raise requests.HTTPError(
                        f"HTTP {response.status_code} from {endpoint}: {response.text[:300]}",
                        response=response,
                    )
                response.raise_for_status()
                payload = response.json()
                break
            except (requests.Timeout, requests.ConnectionError, requests.HTTPError, ValueError) as exc:
                last_error = exc
                print(f"Overpass instance unavailable: {exc}", file=sys.stderr, flush=True)
                # A non-transient HTTP error usually means the query itself is invalid.
                if isinstance(exc, requests.HTTPError) and exc.response is not None:
                    if exc.response.status_code not in transient_statuses:
                        return 1
        if payload is not None:
            break

    if payload is None:
        print(f"All Overpass instances failed. Last error: {last_error}", file=sys.stderr)
        return 1

    elements = payload.get("elements", [])
    if not elements:
        print("No Brazzaville urban administrative area (admin_level 5-7) was returned. Refusing to use the broad bbox because it can include Kinshasa.", file=sys.stderr)
        return 1

    buildings: list[dict] = []
    areas: list[dict] = []
    roads: list[dict] = []
    pois: list[dict] = []

    for element in elements:
        feature = feature_from_element(element)
        if feature is None:
            continue
        props = feature["properties"]
        geom = feature["geometry"]
        if "building" in props and geom["type"] == "Polygon":
            buildings.append(feature)
        elif geom["type"] == "Polygon" and any(k in props for k in ("landuse", "natural", "leisure", "water", "aeroway")):
            areas.append(feature)
        elif geom["type"] == "LineString" and any(k in props for k in ("highway", "aeroway", "waterway", "railway")):
            roads.append(feature)
        elif geom["type"] == "Point" and any(k in props for k in ("amenity", "shop", "tourism", "place", "healthcare", "historic")):
            pois.append(feature)

    # Deterministic sampling keeps building coverage distributed rather than
    # taking only the first 12,000 ways returned by Overpass.
    buildings = sorted(buildings, key=stable_key)[:MAX_BUILDINGS]
    areas = sorted(areas, key=stable_key)[:MAX_AREAS]
    roads = sorted(roads, key=stable_key)[:MAX_ROADS]
    pois = sorted(pois, key=stable_key)[:MAX_POIS]

    features = buildings + areas + roads + pois
    collection = {
        "type": "FeatureCollection",
        "name": "Brazzaville OpenStreetMap prototype extract",
        "source": "© OpenStreetMap contributors",
        "license": "Open Database License (ODbL)",
        "features": features,
    }
    OUTPUT.write_text(json.dumps(collection, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Saved {len(features)} compact OSM features to {OUTPUT}")
    print(f"Buildings: {len(buildings)} / max {MAX_BUILDINGS}")
    print(f"Areas: {len(areas)} / max {MAX_AREAS}")
    print(f"Roads and linear features: {len(roads)} / max {MAX_ROADS}")
    print(f"POIs: {len(pois)} / max {MAX_POIS}")
    print(f"File size: {OUTPUT.stat().st_size / 1024 / 1024:.2f} MiB")
    print("Source: © OpenStreetMap contributors. ODbL attribution is required.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
