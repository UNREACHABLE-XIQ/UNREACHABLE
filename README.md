# UNREACHABLE

**Beyond the limits of a single machine.**

UNREACHABLE is an early-stage, open research and engineering project exploring distributed computing, AI-assisted workload coordination, quantum-computing research workflows, and post-quantum security.

## Current status — read this first

This repository contains an educational coordinator/worker prototype. It is **not** a production distributed-computing network.

Implemented in the current prototype:
- A coordinator divides a deterministic `sum_squares` workload into chunks.
- Worker processes request and execute those chunks.
- Workers submit results with a SHA-256 digest.
- The coordinator independently recomputes each result before accepting it.

Not implemented yet:
- AI model integration or AI-driven scheduling.
- GPU execution or a public network of computing nodes.
- Quantum hardware integration or production quantum simulation.
- Persistent task storage, robust leases/heartbeats, sandboxing, TLS, production identity, or a production security model.
- XIQ token contract, token minting, token distribution, payment, or exchange listing.

The project does not mine cryptocurrency and does not currently generate or distribute XIQ.

## Quick start

Requirements: Python 3.10+, standard library only.

Generate a strong random development secret and set it on the coordinator and every worker. Do not publish or commit this secret.

Linux/macOS:
```bash
export XIQ_NODE_TOKEN="$(python -c 'import secrets; print(secrets.token_urlsafe(48))')"
```

Windows PowerShell:
```powershell
$env:XIQ_NODE_TOKEN = python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Start the coordinator (localhost only by default):
```bash
python coordinator.py
```

Start a worker in another terminal using the same secret:
```bash
python worker.py --coordinator http://127.0.0.1:8765
```

For a trusted private LAN experiment only, the coordinator can be explicitly bound to a private interface:
```bash
python coordinator.py --host 192.168.1.10 --port 8765
```
Use the coordinator's private LAN address in the worker command. This prototype uses plain HTTP; **never expose it to the public internet**. See [SECURITY.md](SECURITY.md).

## Development principles

1. Clearly distinguish implemented features from proposals.
2. Publish reproducible benchmarks before making performance claims.
3. Verify computational outputs using workload-appropriate methods; a hash alone proves data integrity, not mathematical correctness.
4. Do not request or expose unnecessary personal or machine data from node operators.
5. Do not claim quantum advantage, AI capability, production security, or cryptocurrency utility without working implementations and independent evidence.

## XIQ token status

XIQ is a proposed digital asset, not a deployed token. The whitepaper currently describes a proposed maximum supply of 3,500,000 XIQ on TRON (TRC-20). No contract address is published in this repository, and no token sale, liquidity pool, exchange listing, or token utility is currently implemented. The supply and network remain proposals until a contract is deployed, independently verified, and publicly documented.

A fixed supply does not guarantee price, demand, liquidity, or returns. Do not send funds to anyone claiming to sell official XIQ before the project publishes a verifiable contract address and complete sale terms.

## Roadmap

See [ROADMAP.md](ROADMAP.md), [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md), [CORE_ENGINE.md](CORE_ENGINE.md), and [WHITEPAPER.md](WHITEPAPER.md). Roadmap items are intentions, not completed milestones or guaranteed delivery dates.

## Contributing

Contributions, issue reports, reproducible tests, and technical reviews are welcome. Please do not submit secrets, private keys, wallet seed phrases, or personal data.

## Disclaimer

UNREACHABLE is experimental research software. It is provided without warranties and is not intended for production, safety-critical, financial, or security-critical use. Nothing in this repository is an offer, guarantee, or promise of investment returns.
