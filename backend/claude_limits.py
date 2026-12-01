import json
import sys
import os
import tempfile
from pathlib import Path
from datetime import datetime, timezone

root = Path.home() / "AIUsageWidget"
destination = root / "claude_limits.json"

try:
    data = json.load(sys.stdin)
    limits = data.get("rate_limits") or {}

    result = {
        "updatedAt": datetime.now(timezone.utc).isoformat()
    }

    for source, target, minutes in [
        ("five_hour", "primaryLimit", 300),
        ("seven_day", "secondaryLimit", 10080)
    ]:
        window = limits.get(source) or {}

        percent = window.get("used_percentage")
        reset = window.get("resets_at")

        if isinstance(percent, (int, float)) and isinstance(reset, (int, float)):
            result[target] = {
                "usedPercent": percent,
                "resetsAt": reset,
                "windowDurationMins": minutes
            }

    if len(result) > 1:
        with tempfile.NamedTemporaryFile(
            mode="w", dir=root, delete=False
        ) as file:
            json.dump(result, file, indent=2)
            temporary = file.name

        os.replace(temporary, destination)

    parts = []

    if "primaryLimit" in result:
        parts.append(
            f"5h: {result['primaryLimit']['usedPercent']:.0f}%"
        )

    if "secondaryLimit" in result:
        parts.append(
            f"7d: {result['secondaryLimit']['usedPercent']:.0f}%"
        )

    print(" | ".join(parts) or "Usage unavailable")

except Exception:
    print("Usage unavailable")
