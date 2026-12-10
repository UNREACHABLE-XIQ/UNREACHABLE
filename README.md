# UNREACHABLE — Distributed Computing Research Prototype

**UNREACHABLE** is an early-stage open-source project exploring a distributed-computing architecture in which multiple worker computers can receive, process, and return computational tasks to a coordinator. The project’s long-term research direction includes resource-aware scheduling and potential AI-assisted orchestration.

- **Project:** UNREACHABLE
- **Ticker concept:** XIQ (proposed; no token has been deployed)
- **Current software status:** Core 0.1 educational prototype
- **Primary language:** Python
- **Repository:** https://github.com/UNREACHABLE-XIQ/UNREACHABLE

> **Status and risk notice:** This repository contains an experimental LAN prototype, not a production distributed-computing network. AI scheduling, GPU workloads, quantum-computing integrations, public node participation, token utilities, and blockchain deployment are future research or planning items; they are not implemented in this release. No XIQ token contract, public sale, liquidity pool, or exchange listing is currently live. Do not send funds or treat any proposed token price or allocation as an active offer.

## What the current prototype demonstrates

- A coordinator divides a deterministic workload into tasks.
- Worker processes request tasks and execute them.
- Workers submit results with a SHA-256 integrity digest.
- The coordinator independently recomputes each answer before accepting it.
- Multiple workers can connect to one coordinator.

**Important:** This is an educational LAN prototype, not a production network. It uses HTTP, has no TLS, persistent database, robust lease/heartbeat recovery, sandboxing, or production-grade identity management. Do not expose it to the public internet or run untrusted tasks. Use only computers and networks you control. The SHA-256 digest detects accidental changes; correctness is checked by independently recomputing this specific task.

## Documentation

- [Technical architecture](TECHNICAL_ARCHITECTURE.md)
- [Core engine notes](CORE_ENGINE.md)
- [Project roadmap](ROADMAP.md)
- [Research whitepaper](WHITEPAPER.md)

## Requirements

- Python 3.10 or newer
- No third-party packages

## 1. Set a shared development token

Choose a long random token and set it on the coordinator and every worker.

Linux/macOS:
```bash
export XIQ_NODE_TOKEN='replace-with-a-long-random-secret'
```

Windows PowerShell:
```powershell
$env:XIQ_NODE_TOKEN = "replace-with-a-long-random-secret"
```

## 2. Start the coordinator

On the computer acting as the coordinator:
```bash
python coordinator.py --host 0.0.0.0 --port 8765
```

Allow inbound TCP port 8765 only on your trusted private network. Find the coordinator's private LAN IP from that computer's network settings.

## 3. Start one or more workers

On each worker computer, set the same `XIQ_NODE_TOKEN`, then run:
```bash
python worker.py --coordinator http://COORDINATOR_LAN_IP:8765
```

Replace `COORDINATOR_LAN_IP` with the coordinator's private LAN IP.

## 4. Submit a test workload

Open a second terminal on the coordinator computer. Set the same token, then run:

Linux/macOS:
```bash
curl -X POST http://127.0.0.1:8765/task \
  -H "Authorization: Bearer $XIQ_NODE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"start":0,"stop":1000000,"chunk_size":100000}'
```

Windows PowerShell:
```powershell
$headers = @{ Authorization = "Bearer $env:XIQ_NODE_TOKEN" }
$body = '{"start":0,"stop":1000000,"chunk_size":100000}'
Invoke-RestMethod -Uri http://127.0.0.1:8765/task -Method Post -Headers $headers -ContentType "application/json" -Body $body
```

The coordinator console shows task requests and result submissions. Worker consoles show the tasks they execute. The coordinator verifies each result.

## Current limitations

- Only the `sum_squares` demonstration task is supported.
- Task state is held in memory and is lost when the coordinator stops.
- A worker crash after claiming a task can leave it marked as running until restart.
- HTTP bearer-token authentication is not encrypted; use only on a trusted LAN.
- No automatic node discovery, AI scheduler, GPU execution, quantum hardware, or token integration is implemented.
- This prototype does not mine cryptocurrency or generate XIQ tokens.

## Next engineering steps

1. Add task leases and automatic re-queue after worker timeout.
2. Add persistent task storage.
3. Add TLS and per-node cryptographic identities.
4. Add sandboxed, allow-listed task types.
5. Add benchmarks and resource-aware scheduling.
6. Add automated tests and reproducible performance reports.
