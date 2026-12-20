#!/usr/bin/env python3
"""Build a compact Brazzaville GeoJSON extract from Geofabrik's free Congo PBF.

The country extract contains the Republic of the Congo only (not Kinshasa).
We then clip it to the Brazzaville working bbox with osmium-tool.
"""
from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from pathlib import Path

import requests

SOUTH, WEST, NORTH, EAST = -4.40, 15.10, -4.10, 15.40
PBF_URL = "https://download.geofabrik.de/africa/congo-brazzaville-latest.osm.pbf"
ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Assets" / "MapData" / "brazzaville_osm.geojson"
PBF_FILE = ROOT / "congo-brazzaville.osm.pbf"
CLIPPED_PBF = ROOT / "brazzaville-clipped.osm.pbf"
RAW_GEOJSON = ROOT / "brazzaville-raw.geojson"
MAX_BUILDINGS = 12000
MAX_AREAS = 2500
MAX_ROADS = 12000
MAX_POIS = 3000

USEFUL_TAGS = {
    "building", "building:part", "building:levels", "height", "name", "highway", "surface",
    "oneway", "lanes", "maxspeed", "landuse", "natural", "leisure",
    "water", "waterway", "aeroway", "railway", "amenity", "shop",
    "tourism", "place", "healthcare", "historic", "addr:street",
    "addr:housenumber",
}


def run_osmium(*args: str) -> None:
    print("+ osmium " + " ".join(args), flush=True)
    subprocess.run(["osmium", *args], check=True)


def download_pbf() -> None:
    print(f"Downloading Republic of the Congo OSM extract: {PBF_URL}", flush=True)
    response = requests.get(
        PBF_URL,
        headers={"User-Agent": "CONGO-LIFE-map-research/0.3 (OpenStreetMap educational game prototype)"},
        stream=True,
        timeout=(30, 300),
    )
    response.raise_for_status()
    total = 0
    with PBF_FILE.open("wb") as target:
        for chunk in response.iter_content(chunk_size=1024 * 1024):
            if chunk:
                target.write(chunk)
                total += len(chunk)
                print(f"Downloaded {total / 1024 / 1024:.1f} MiB", flush=True)
    if total < 1_000_000:
        raise RuntimeError(f"Downloaded PBF is unexpectedly small ({total} bytes)")


def stable_key(feature: dict) -> str:
    return hashlib.sha256(str(feature.get("id", "")).encode("utf-8")).hexdigest()


def main() -> int:
    ROOT.joinpath("Assets", "MapData").mkdir(parents=True, exist_ok=True)
    try:
        download_pbf()
        run_osmium(
            "extract", "-b",
            f"{WEST},{SOUTH},{EAST},{NORTH}",
            "-s", "simple", "-o", str(CLIPPED_PBF), "--overwrite", str(PBF_FILE),
        )
        run_osmium("export", str(CLIPPED_PBF), "-o", str(RAW_GEOJSON), "--overwrite")
        raw = json.loads(RAW_GEOJSON.read_text(encoding="utf-8"))
    except Exception as exc:
        print(f"Geofabrik/osmium processing failed: {exc}", file=sys.stderr)
        return 1

    buildings: list[dict] = []
    areas: list[dict] = []
    roads: list[dict] = []
    pois: list[dict] = []

    for feature in raw.get("features", []):
        geom = feature.get("geometry") or {}
        kind = geom.get("type")
        props = feature.get("properties") or {}
        tags = {key: value for key, value in props.items() if key in USEFUL_TAGS and value not in (None, "")}
        if not tags or kind not in {"Point", "LineString", "Polygon", "MultiPolygon"}:
            continue
        compact = {
            "type": "Feature",
            "id": str(feature.get("id", "")),
            "properties": tags,
            "geometry": geom,
        }
        if ("building" in tags or "building:part" in tags) and kind in {"Polygon", "MultiPolygon"}:
            buildings.append(compact)
        elif kind in {"Polygon", "MultiPolygon"} and any(k in tags for k in ("landuse", "natural", "leisure", "water", "aeroway")):
            areas.append(compact)
        elif kind == "LineString" and any(k in tags for k in ("highway", "aeroway", "waterway", "railway")):
            roads.append(compact)
        elif kind == "Point" and any(k in tags for k in ("amenity", "shop", "tourism", "place", "healthcare", "historic", "aeroway")):
            pois.append(compact)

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
