#!/usr/bin/env python3
"""UNREACHABLE Core 0.1 — local-first distributed computation coordinator.

Prototype only. Uses Python standard library. Run on a trusted LAN.
Do not expose this unauthenticated-by-TLS prototype to the public internet.
"""
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
from urllib.parse import urlparse
import argparse, json, os, secrets, threading, time, uuid, hashlib

TASKS = {}
LOCK = threading.Lock()
TOKEN = os.environ.get("XIQ_NODE_TOKEN")
HOST = "127.0.0.1"

def sha256_text(value):
    return hashlib.sha256(value.encode("utf-8")).hexdigest()

def make_chunks(start, stop, chunk_size):
    return [(a, min(a + chunk_size, stop)) for a in range(start, stop, chunk_size)]

def sum_squares(start, stop):
    # Sum of i*i for i in [start, stop). Deterministic verification is possible.
    return sum(i * i for i in range(start, stop))

def expected_result(start, stop):
    return sum_squares(start, stop)

class Handler(BaseHTTPRequestHandler):
    server_version = "UNREACHABLE-Core/0.1"

    def send_json(self, status, data):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def authorized(self):
        return secrets.compare_digest(self.headers.get("Authorization", ""),
                                      "Bearer " + TOKEN)

    def do_GET(self):
        if not self.authorized():
            return self.send_json(401, {"error": "unauthorized"})
        path = urlparse(self.path).path
        if path == "/health":
            return self.send_json(200, {"status": "ok", "service": "UNREACHABLE Core 0.1"})
        if path == "/task/next":
            with LOCK:
                for task in TASKS.values():
                    if task["status"] == "queued":
                        task["status"] = "running"
                        task["worker"] = self.client_address[0]
                        task["claimed_at"] = time.time()
                        return self.send_json(200, {"task": task})
            return self.send_json(204, {})
        return self.send_json(404, {"error": "not found"})

    def do_POST(self):
        if not self.authorized():
            return self.send_json(401, {"error": "unauthorized"})
        path = urlparse(self.path).path
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 1_000_000:
                return self.send_json(400, {"error": "invalid body size"})
            payload = json.loads(self.rfile.read(length))
        except Exception:
            return self.send_json(400, {"error": "invalid JSON"})

        if path == "/task":
            try:
                start, stop, chunk_size = int(payload["start"]), int(payload["stop"]), int(payload.get("chunk_size", 10000))
                if start < 0 or stop <= start or stop > 10**12 or not 1 <= chunk_size <= 10**7 or ((stop - start + chunk_size - 1) // chunk_size) > 1000:
                    raise ValueError()
            except Exception:
                return self.send_json(400, {"error": "require 0 <= start < stop <= 1e12 and chunk_size 1..1e7"})
            chunks = make_chunks(start, stop, chunk_size)
            created = []
            with LOCK:
                for a, b in chunks:
                    tid = str(uuid.uuid4())
                    task = {"id": tid, "type": "sum_squares", "start": a, "stop": b,
                            "status": "queued", "worker": None, "result": None}
                    TASKS[tid] = task
                    created.append(tid)
            return self.send_json(201, {"created": len(created), "task_ids": created})

        if path.startswith("/task/") and path.endswith("/result"):
            tid = path.split("/")[2]
            with LOCK:
                task = TASKS.get(tid)
                if not task:
                    return self.send_json(404, {"error": "unknown task"})
                if task["status"] == "completed":
                    return self.send_json(409, {"error": "already completed"})
                try:
                    result = int(payload["result"])
                    claimed_hash = str(payload["sha256"])
                    actual_hash = sha256_text(str(result))
                    if not secrets.compare_digest(claimed_hash, actual_hash):
                        return self.send_json(400, {"error": "result hash mismatch"})
                    verified = result == expected_result(task["start"], task["stop"])
                    if not verified:
                        task["status"] = "queued"
                        task["worker"] = None
                        return self.send_json(422, {"error": "verification failed; task requeued"})
                    task["result"] = result
                    task["status"] = "completed"
                    task["completed_at"] = time.time()
                    return self.send_json(200, {"accepted": True, "verified": True})
                except Exception:
                    return self.send_json(400, {"error": "invalid result"})
        return self.send_json(404, {"error": "not found"})

    def log_message(self, fmt, *args):
        print("[coordinator]", fmt % args)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default=HOST)
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    if not TOKEN or len(TOKEN) < 32:
        parser.error("Set XIQ_NODE_TOKEN to a random secret of at least 32 characters.")
    if args.host not in ("127.0.0.1", "localhost"):
        print("WARNING: This prototype uses plain HTTP. Bind only on a trusted, isolated LAN; never expose it to the public internet.")
    print(f"UNREACHABLE Core 0.1 coordinator on http://{args.host}:{args.port}")
    print("Development token is configured through XIQ_NODE_TOKEN.")
    ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()

if __name__ == "__main__":
    main()
