import json
from collections import defaultdict
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path.home() / ".claude" / "projects"


def collect_claude_limits():
    path = Path.home() / "AIUsageWidget" / "claude_limits.json"

    try:
        data = json.loads(path.read_text())

        return {
            "limitsUpdatedAt": data.get("updatedAt"),
            "primaryLimit": data.get("primaryLimit"),
            "secondaryLimit": data.get("secondaryLimit")
        }
    except (OSError, ValueError):
        return {
            "limitsUpdatedAt": None,
            "primaryLimit": None,
            "secondaryLimit": None
        }

def collect_claude():
    if not ROOT.is_dir():
        return None

    records = {}

    fields = (
        "input_tokens",
        "output_tokens",
        "cache_creation_input_tokens",
        "cache_read_input_tokens"
    )

    for path in ROOT.rglob("*.jsonl"):
        if path.is_symlink():
            continue

        try:
            with path.open("r", errors="replace") as file:
                for line in file:
                    try:
                        row = json.loads(line)

                        if row.get("type") != "assistant":
                            continue

                        message = row.get("message") or {}
                        usage = message.get("usage") or {}

                        message_id = message.get("id")
                        request_id = row.get("requestId")

                        if not message_id or not usage:
                            continue

                        timestamp = datetime.fromisoformat(
                            row["timestamp"].replace("Z", "+00:00")
                        ).astimezone()

                        tokens = sum(
                            max(0, int(usage.get(field) or 0))
                            for field in fields
                        )

                        key = (message_id, request_id or "")

                        previous = records.get(key)

                        if previous is None or tokens >= previous[1]:
                            records[key] = (
                                timestamp.date(),
                                tokens
                            )

                    except (ValueError, TypeError, KeyError, AttributeError):
                        continue

        except OSError:
            continue

    daily = defaultdict(int)

    for day, tokens in records.values():
        if tokens > 0:
            daily[day] += tokens

    if not daily:
        return None

    days = sorted(daily)
    longest = 0
    streak = 0
    previous = None

    for day in days:
        if previous and day == previous + timedelta(days=1):
            streak += 1
        else:
            streak = 1

        longest = max(longest, streak)
        previous = day

    today = datetime.now().date()

    if days[-1] in (today, today - timedelta(days=1)):
        current = streak
    else:
        current = 0

    return {
        "provider": "Claude Code",
        **collect_claude_limits(),
        "lifetimeTokens": sum(daily.values()),
        "peakDailyTokens": max(daily.values()),
        "currentStreakDays": current,
        "longestStreakDays": longest,
        "dailyUsage": [
            {
                "startDate": day.isoformat(),
                "tokens": daily[day]
            }
            for day in days
        ]
    }

if __name__ == "__main__":
    result = collect_claude()
    print(json.dumps(result, indent=2))
