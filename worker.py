#!/usr/bin/env python3
"""UNREACHABLE Core 0.1 worker node."""
import argparse, hashlib, json, os, time
from urllib.request import Request, urlopen
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
import ipaddress

TOKEN = os.environ.get("XIQ_NODE_TOKEN")

def request(url, method="GET", data=None):
    body = None if data is None else json.dumps(data).encode()
    req = Request(url, data=body, method=method,
                  headers={"Authorization": "Bearer " + TOKEN,
                           "Content-Type": "application/json"})
    try:
        with urlopen(req, timeout=15) as response:
            if response.status == 204:
                return None
            raw = response.read()
            return json.loads(raw) if raw else {}
    except HTTPError as exc:
        if exc.code == 204:
            return None
        detail = exc.read().decode(errors="replace")
        raise RuntimeError(f"HTTP {exc.code}: {detail}") from exc

def run_task(task):
    if task.get("type") != "sum_squares":
        raise ValueError("unsupported task type")
    start, stop = int(task["start"]), int(task["stop"])
    result = sum(i * i for i in range(start, stop))
    digest = hashlib.sha256(str(result).encode()).hexdigest()
    return result, digest

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--coordinator", required=True, help="Example: http://192.168.1.10:8765")
    p.add_argument("--poll", type=float, default=2.0)
    args = p.parse_args()
    if args.poll <= 0:
        p.error('--poll must be greater than zero.')
    if not TOKEN or len(TOKEN) < 32:
        p.error("Set XIQ_NODE_TOKEN to the same random secret of at least 32 characters used by the coordinator.")
    base = args.coordinator.rstrip("/")
    parsed = urlsplit(base)
    if parsed.scheme not in ("http", "https") or not parsed.hostname:
        p.error("Coordinator URL must use http:// or https:// and include a hostname.")
    if parsed.scheme == "http":
        host = parsed.hostname.lower()
        try:
            ip = ipaddress.ip_address(host)
            private_host = ip.is_private or ip.is_loopback
        except ValueError:
            private_host = host == "localhost"
        if not private_host:
            p.error("Plain HTTP is allowed only for localhost or a private LAN IP. Use HTTPS for other networks.")
    print("UNREACHABLE worker started; waiting for tasks.")
    while True:
        try:
            response = request(base + "/task/next")
            task = response.get("task") if response else None
            if not task:
                time.sleep(max(0.5, args.poll))
                continue
            print(f"Executing {task['id']}: [{task['start']}, {task['stop']})")
            result, digest = run_task(task)
            accepted = request(base + f"/task/{task['id']}/result", "POST",
                               {"result": result, "sha256": digest})
            print("Verified by coordinator:", accepted)
        except (URLError, RuntimeError, ValueError, KeyError) as exc:
            print("Worker warning:", exc)
            time.sleep(3)

if __name__ == "__main__":
    main()
