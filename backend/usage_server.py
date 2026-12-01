import json
import ssl
import hmac
import sys
import time
import threading
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

BASE = Path(__file__).resolve().parent
KEY = (BASE / "access_key.txt").read_text().strip()
PORT = 8765

REFRESH_LOCK = threading.Lock()
LAST_REFRESH = 0.0
REFRESH_INTERVAL = 30


class UsageHandler(BaseHTTPRequestHandler):

    def do_POST(self):
        global LAST_REFRESH

        if self.path != "/refresh":
            self.send_error(404)
            return

        provided = self.headers.get("Authorization", "")
        expected = "Bearer " + KEY

        if not hmac.compare_digest(provided, expected):
            self.send_error(401, "Unauthorized")
            return

        if not REFRESH_LOCK.acquire(blocking=False):
            self.send_error(429, "Refresh already running")
            return

        try:
            if time.monotonic() - LAST_REFRESH < REFRESH_INTERVAL:
                self.send_error(429, "Refresh rate limited")
                return

            LAST_REFRESH = time.monotonic()

            before = json.loads(
                (BASE / "usage.json").read_text()
            ).get("updatedAt")

            result = subprocess.run(
                [sys.executable, str(BASE / "collect_usage.py")],
                cwd=str(BASE),
                stdout=subprocess.DEVNULL,
                stderr=None,
                timeout=20
            )

            if result.returncode == 75:
                self.send_error(429, "Collection already running")
                return

            if result.returncode != 0:
                self.send_error(503, "Collection failed")
                return

            after = json.loads(
                (BASE / "usage.json").read_text()
            ).get("updatedAt")

            if not after or after == before:
                self.send_error(503, "No new snapshot")
                return

            self.path = "/usage"
            self.do_GET()

        except subprocess.TimeoutExpired:
            self.send_error(504, "Collection timed out")

        except (OSError, ValueError):
            self.send_error(503, "Collection unavailable")

        finally:
            REFRESH_LOCK.release()

    def do_GET(self):
        if self.path != "/usage":
            self.send_error(404)
            return

        provided = self.headers.get("Authorization", "")
        expected = "Bearer " + KEY

        if not hmac.compare_digest(provided, expected):
            self.send_error(401, "Unauthorized")
            return

        try:
            raw = json.loads((BASE / "usage.json").read_text())

            allowed = [
                "updatedAt",
                "provider",
                "plan",
                "lifetimeTokens",
                "peakDailyTokens",
                "currentStreakDays",
                "longestStreakDays",
                "longestRunningTurnSec",
                "primaryLimit",
                "secondaryLimit",
                "availableResets",
                "claude", "dailyUsage"
            ]

            clean = {
                key: raw[key]
                for key in allowed
                if key in raw
            }

            payload = json.dumps(clean).encode("utf-8")

            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(payload)

        except (OSError, ValueError):
            self.send_error(503, "Usage data unavailable")

    def log_message(self, format, *args):
        pass

server = ThreadingHTTPServer(("REPLACE_WITH_TAILSCALE_IP", PORT), UsageHandler)

context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.minimum_version = ssl.TLSVersion.TLSv1_2

context.load_cert_chain(
    certfile=str(BASE / "server-cert.pem"),
    keyfile=str(BASE / "server-key.pem")
)

server.socket = context.wrap_socket(
    server.socket,
    server_side=True
)

print("Private usage server running.", flush=True)
print(f"https://YOUR_MAC_HOSTNAME:{PORT}/usage", flush=True)

server.serve_forever()
