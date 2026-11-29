#!/usr/bin/env python3
"""Build Packages/LumiCore/Sources/LumiCore/Resources/cities.tsv from GeoNames data.

Input is either of:
  * cities15000.txt from https://download.geonames.org/export/dump/cities15000.zip
    (the official tab-separated dump), or
  * cities15000.json from the `geonamescache` Python package, which repackages
    the same dump.

Output columns, tab-separated, one city per line, sorted by GeoNames id:
  geonameid, name, country code, admin1 code, latitude, longitude, population

GeoNames data is licensed under Creative Commons Attribution 4.0.

Usage:
  python3 tools/build_cities.py path/to/cities15000.txt
"""
import json
import sys
from pathlib import Path

OUTPUT = Path(__file__).resolve().parent.parent / "Packages/LumiCore/Sources/LumiCore/Resources/cities.tsv"


def from_dump(path):
    # Columns of the official dump: 0 id, 1 name, 4 lat, 5 lon, 8 country, 10 admin1, 14 population.
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            f = line.rstrip("\n").split("\t")
            yield int(f[0]), f[1], f[8], f[10], float(f[4]), float(f[5]), int(f[14] or 0)


def from_geonamescache(path):
    with open(path, encoding="utf-8") as handle:
        for c in json.load(handle).values():
            yield (int(c["geonameid"]), c["name"], c["countrycode"], c.get("admin1code", ""),
                   float(c["latitude"]), float(c["longitude"]), int(c.get("population") or 0))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    source = sys.argv[1]
    rows = sorted(from_geonamescache(source) if source.endswith(".json") else from_dump(source))
    with open(OUTPUT, "w", encoding="utf-8", newline="\n") as out:
        for gid, name, country, admin1, lat, lon, population in rows:
            if "\t" in name or "\n" in name:
                sys.exit(f"Unexpected whitespace in name for {gid}")
            out.write(f"{gid}\t{name}\t{country}\t{admin1}\t{lat:.5f}\t{lon:.5f}\t{population}\n")
    print(f"Wrote {len(rows)} cities to {OUTPUT}")


if __name__ == "__main__":
    main()
