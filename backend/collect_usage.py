import json
import fcntl
import subprocess
import threading
import queue
import os
import time
from pathlib import Path
from datetime import datetime, timezone

BASE = Path(__file__).resolve().parent
OUTPUT = BASE / "usage.json"


# Prevent concurrent scheduled and manual collection.
os.umask(0o077)

lock_fd = os.open(
    str(BASE / "collector.lock"),
    os.O_CREAT | os.O_RDWR,
    0o600
)

try:
    fcntl.flock(
        lock_fd,
        fcntl.LOCK_EX | fcntl.LOCK_NB
    )
except BlockingIOError:
    print("Collection already running.")
    os.close(lock_fd)
    raise SystemExit(75)



p = subprocess.Popen(
    ["codex", "app-server"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    text=True,
    bufsize=1
)

messages = queue.Queue()

def reader():
    for line in p.stdout:
        try:
            messages.put(json.loads(line))
        except ValueError:
            pass

threading.Thread(target=reader, daemon=True).start()

def send(message):
    p.stdin.write(json.dumps(message) + "\n")
    p.stdin.flush()

def request(method, request_id, params=None):
    message = {"method": method, "id": request_id}

    if params is not None:
        message["params"] = params

    send(message)
    deadline = time.monotonic() + 45

    while time.monotonic() < deadline:
        try:
            response = messages.get(
                timeout=max(0.01, deadline - time.monotonic())
            )
        except queue.Empty:
            break

        if response.get("id") != request_id:
            continue

        if "error" in response:
            raise RuntimeError(f"{method} failed")

        return response["result"]

    raise TimeoutError(method)

try:
    request("initialize", 1, {
        "clientInfo": {
            "name": "private_usage_widget",
            "title": "Private AI Usage",
            "version": "1.0.0"
        },
        "capabilities": {
            "experimentalApi": True
        }
    })

    send({"method": "initialized"})

    usage = request("account/usage/read", 2)
    limits = request("account/rateLimits/read", 3)

    summary = usage["summary"]
    rates = limits["rateLimits"]

    def clean_limit(limit):
        if not limit:
            return None
        return {
            "usedPercent": limit.get("usedPercent"),
            "windowDurationMins": limit.get("windowDurationMins"),
            "resetsAt": limit.get("resetsAt")
        }

    data = {
        "updatedAt": datetime.now(timezone.utc).isoformat(),
        "provider": "OpenAI",
        "plan": rates.get("planType"),
        "lifetimeTokens": summary.get("lifetimeTokens"),
        "peakDailyTokens": summary.get("peakDailyTokens"),
        "currentStreakDays": summary.get("currentStreakDays"),
        "longestStreakDays": summary.get("longestStreakDays"),
        "longestRunningTurnSec": summary.get("longestRunningTurnSec"),
        "primaryLimit": clean_limit(rates.get("primary")),
        "secondaryLimit": clean_limit(rates.get("secondary")),
        "availableResets": (
            limits.get("rateLimitResetCredits") or {}
        ).get("availableCount"),
        "dailyUsage": [
            {
                "startDate": bucket["startDate"],
                "tokens": bucket["tokens"]
            }
            for bucket in usage.get("dailyUsageBuckets", [])
        ]
    }

    try:
        from collect_claude import collect_claude
        data["claude"] = collect_claude()
    except Exception:
        data["claude"] = None

    os.umask(0o077)
    temp = BASE / "usage.json.tmp"
    temp.write_text(json.dumps(data, indent=2))
    temp.chmod(0o600)
    temp.replace(OUTPUT)

    print("Usage data successfully updated.")
    print(f"Saved to: {OUTPUT}")
    print(f"Lifetime tokens: {data['lifetimeTokens']:,}")
    weekly = data.get("secondaryLimit") or {}
    print("Weekly limit:", weekly.get("usedPercent", "Unavailable"))

finally:
    p.terminate()
    try:
        p.wait(timeout=5)
    except subprocess.TimeoutExpired:
        p.kill()
        p.wait()
