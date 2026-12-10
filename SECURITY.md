# Security Notice

## Current security level

UNREACHABLE Core 0.1 is an educational prototype for local testing and trusted, isolated LAN experiments only. It is **not safe for public-internet deployment**.

Known limitations:
- HTTP is not encrypted; bearer tokens and task data can be observed on an untrusted network.
- The coordinator stores task state in memory and loses it on restart.
- There is no production-grade node identity, TLS, sandbox, rate limiting, persistent audit log, or robust task lease/heartbeat recovery.
- A worker executes the prototype's built-in deterministic task; do not adapt it to execute arbitrary code or untrusted payloads.
- The coordinator independently recomputes this demonstration's result. A SHA-256 digest alone does not prove a result is correct.

## Safe local testing

- Bind to `127.0.0.1` unless you are deliberately testing on a trusted private LAN.
- Set `XIQ_NODE_TOKEN` to a random secret of at least 32 characters on the coordinator and every worker.
- Never commit the token, place it in screenshots, or share it in chat.
- Do not forward the coordinator port from a router or expose it through a public tunnel.
- Use only computers and networks you control.

## Before any public deployment

The project needs, at minimum: TLS with certificate validation, robust authentication and per-node identities, authorization, sandboxed execution, resource quotas, input and output limits, persistent storage, task leases and recovery, replay protection, audit logging, dependency and code review, automated security tests, and an independent security assessment.

Report suspected vulnerabilities privately to the repository maintainer rather than publishing exploit details.
