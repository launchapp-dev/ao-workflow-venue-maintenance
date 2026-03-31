#!/usr/bin/env bash
# generate-event-calendar.sh
# Creates a sample event calendar for the current month + next month.
# Outputs data/event-calendar.json
#
# Usage: ./scripts/generate-event-calendar.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_FILE="${SCRIPT_DIR}/../data/event-calendar.json"

YEAR=$(date +%Y)
MONTH=$(date +%m)

# Generate sample events for current and next month
python3 - <<EOF
import json
from datetime import date, timedelta

year = ${YEAR}
month = ${MONTH}

# Sample events (realistic for venue operations)
events = [
    {
        "event_id": "EVT-{year}-001".format(year=year),
        "venue": "Meridian Concert Hall",
        "name": "Portland Symphony Orchestra — Spring Gala",
        "date": "{year}-{month:02d}-05".format(year=year, month=month),
        "start_time": "19:30",
        "end_time": "23:00",
        "setup_begins": "{year}-{month:02d}-05T14:00:00".format(year=year, month=month),
        "teardown_ends": "{year}-{month:02d}-06T02:00:00".format(year=year, month=month),
        "expected_attendance": 1600,
        "blackout_window": {
            "start": "{year}-{month:02d}-05T10:00:00".format(year=year, month=month),
            "end": "{year}-{month:02d}-06T02:00:00".format(year=year, month=month)
        }
    },
    {
        "event_id": "EVT-{year}-002".format(year=year),
        "venue": "Cascade Conference Center",
        "name": "Pacific NW Tech Summit",
        "date": "{year}-{month:02d}-12".format(year=year, month=month),
        "start_time": "08:00",
        "end_time": "18:00",
        "setup_begins": "{year}-{month:02d}-11T16:00:00".format(year=year, month=month),
        "teardown_ends": "{year}-{month:02d}-12T20:00:00".format(year=year, month=month),
        "expected_attendance": 550,
        "blackout_window": {
            "start": "{year}-{month:02d}-11T12:00:00".format(year=year, month=month),
            "end": "{year}-{month:02d}-12T20:00:00".format(year=year, month=month)
        }
    },
    {
        "event_id": "EVT-{year}-003".format(year=year),
        "venue": "Riverfront Banquet Hall",
        "name": "Morrison Wedding Reception",
        "date": "{year}-{month:02d}-20".format(year=year, month=month),
        "start_time": "17:00",
        "end_time": "24:00",
        "setup_begins": "{year}-{month:02d}-20T10:00:00".format(year=year, month=month),
        "teardown_ends": "{year}-{month:02d}-21T02:00:00".format(year=year, month=month),
        "expected_attendance": 380,
        "blackout_window": {
            "start": "{year}-{month:02d}-20T06:00:00".format(year=year, month=month),
            "end": "{year}-{month:02d}-21T02:00:00".format(year=year, month=month)
        }
    },
    {
        "event_id": "EVT-{year}-004".format(year=year),
        "venue": "Meridian Concert Hall",
        "name": "Jazz Festival Night 1",
        "date": "{year}-{month:02d}-26".format(year=year, month=month),
        "start_time": "20:00",
        "end_time": "23:30",
        "setup_begins": "{year}-{month:02d}-26T13:00:00".format(year=year, month=month),
        "teardown_ends": "{year}-{month:02d}-27T01:00:00".format(year=year, month=month),
        "expected_attendance": 1800,
        "blackout_window": {
            "start": "{year}-{month:02d}-26T09:00:00".format(year=year, month=month),
            "end": "{year}-{month:02d}-27T01:00:00".format(year=year, month=month)
        }
    }
]

result = {
    "generated": "{year}-{month:02d}-01".format(year=year, month=month),
    "venues_covered": ["concert-hall", "conference-center", "outdoor-amphitheater", "banquet-hall"],
    "events": events
}

print(json.dumps(result, indent=2))
EOF > "${OUTPUT_FILE}"

echo "Event calendar generated: ${OUTPUT_FILE}"
