#!/usr/bin/env python3
"""Write fixtures/sample-library.json: a small made-up photo library.

The library holds no real photos or real coordinates of anyone's home. It
describes a person living in central Sydney from December 2025 to the end of
2026, and exists so the grouping pipeline can be run and eyeballed end to end:

  swift run --package-path Packages/LumiCore lumi-preview fixtures/sample-library.json

The output is deterministic. Re-run this script only to change the scenario,
then update fixtures/sample-library.expected.json to match.
"""
import json
from datetime import datetime, timedelta, timezone
from pathlib import Path

OUTPUT = Path(__file__).resolve().parent.parent / "fixtures/sample-library.json"

SYDNEY = (-33.8688, 151.2093)
BONDI = (-33.8908, 151.2743)
MELBOURNE = (-37.8136, 144.9631)
BEIJING = (39.9042, 116.4074)
XIAN = (34.3416, 108.9398)
SHANGHAI = (31.2304, 121.4737)
TOKYO = (35.6762, 139.6503)

records = []


def add(prefix, count, place, start, step_minutes, labels=None, label_every=1, kind="photo", favorite_every=0):
    first = datetime.fromisoformat(start).replace(tzinfo=timezone.utc)
    for i in range(count):
        record = {
            "id": f"{prefix}-{i:03d}",
            "takenAt": (first + timedelta(minutes=i * step_minutes)).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "labels": [],
            "kind": kind,
            "isFavorite": bool(favorite_every and i % favorite_every == 0),
        }
        if place:
            # Spread photos a few hundred metres around the spot, deterministically.
            record["location"] = {
                "latitude": round(place[0] + ((i * 7) % 11 - 5) * 0.0004, 6),
                "longitude": round(place[1] + ((i * 5) % 13 - 6) * 0.0004, 6),
            }
        if labels and i % label_every == 0:
            record["labels"] = [{"identifier": name, "confidence": 0.9} for name in labels]
        records.append(record)


special_spans = []


def special(prefix, count, place, start, step_minutes, **kwargs):
    before = len(records)
    add(prefix, count, place, start, step_minutes, **kwargs)
    times = [datetime.strptime(r["takenAt"], "%Y-%m-%dT%H:%M:%SZ") for r in records[before:]]
    special_spans.append((min(times) - timedelta(hours=36), max(times) + timedelta(hours=36)))


# Japan over Christmas and New Year: one trip, no separate holiday albums.
special("japan", 100, TOKYO, "2025-12-20T01:00:00", 240, favorite_every=10)
# Lunar New Year at home (first day 17 February 2026).
special("tet", 24, SYDNEY, "2026-02-17T01:00:00", 6, labels=["lantern"], label_every=3)
# A beach afternoon.
special("beach", 22, BONDI, "2026-03-07T02:00:00", 7, labels=["beach", "ocean"], label_every=1)
# Two Melbourne trips in the same month.
special("melbourne-a", 20, MELBOURNE, "2026-05-02T00:00:00", 180)
special("melbourne-b", 20, MELBOURNE, "2026-05-20T00:00:00", 180)
# A handful of scattered photos that should not become an album.
special("lunch", 6, SYDNEY, "2026-06-10T02:00:00", 100, labels=["food"])
# Nine days in China across three cities, with photos received in a chat that carry no location.
special("beijing", 60, BEIJING, "2026-10-01T02:00:00", 60, favorite_every=12)
special("china-chat", 40, None, "2026-10-03T05:00:00", 30)
special("xian", 60, XIAN, "2026-10-04T02:00:00", 60)
special("shanghai", 60, SHANGHAI, "2026-10-07T02:00:00", 60)
# Halloween party with pumpkins.
special("halloween", 18, SYDNEY, "2026-10-31T08:00:00", 6, labels=["pumpkin"], label_every=2)
# Christmas Eve and Christmas morning at home.
special("christmas-eve", 15, SYDNEY, "2026-12-24T08:00:00", 5, labels=["christmas_tree"], label_every=2)
special("christmas-day", 15, SYDNEY, "2026-12-24T22:00:00", 5, labels=["christmas_tree"], label_every=2)
# Screenshots are ignored.
add("screenshot", 12, None, "2026-03-07T02:03:00", 9, kind="screenshot")

# Everyday life at home: one photo every second day, except around the occasions above.
day = datetime(2025, 12, 1, 2, 0)
index = 0
while day < datetime(2026, 12, 31):
    if not any(start <= day <= end for start, end in special_spans):
        add(f"everyday-{index:03d}", 1, SYDNEY, day.isoformat(), 1)
        index += 1
    day += timedelta(days=2)

records.sort(key=lambda r: (r["takenAt"], r["id"]))
OUTPUT.write_text(json.dumps(records, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"Wrote {len(records)} records to {OUTPUT}")
