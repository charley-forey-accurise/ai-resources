# 09 — Network Topology

> Andrew's rule: **networking first — everything else hangs off it.** In the cloud
> nothing talks to anything by default; every path is explicit (source → dest,
> port, protocol, direction).

The three diagrams below are the **canonical** Connect network design (team-authored,
in [`diagrams/`](diagrams/)). The [`network-topology.drawio`](diagrams/network-topology.drawio)
file is the editable working copy — keep it in sync with these.

---

## 1. VNet overview — `vnet-connect` 10.20.0.0/16

![Connect VNet overview](diagrams/vnet-connect-overview.png)

A single VNet per environment, four purpose-built subnets, VM with **no public
IP** (the App Gateway is the only public entry point):

- **snet-ingress `10.20.1.0/24`** — Application Gateway + WAF on a dedicated
  subnet. Terminates TLS (1.2 min) and is the single public entry.
- **snet-app `10.20.2.0/24`** — `connect-vm` (**arm64**) running the api + worker.
  Compute-delegated subnet.
- **snet-data `10.20.3.0/24`** — **PostgreSQL 16 with pgvector**, delegated
  (Azure Database for PostgreSQL Flexible Server, VNet-injected — not on the VM).
- **snet-pe `10.20.4.0/24`** — private endpoints for blob, dfs, vault, openai.
- **NAT gateway** — static egress IP for outbound to Procore, ACC, Syncify.

## 2. Subnet flow &amp; ports

![Subnet flow and ports](diagrams/subnet-flow-and-ports.png)

Ingress sources are **Syncify webhooks** and **users/apps**; both land on the
App Gateway/WAF, never directly on the VM. The allowed flows:

| From | To | Port | Notes |
| --- | --- | --- | --- |
| Users/apps, Syncify webhooks | snet-ingress (App Gateway/WAF) | 443 | TLS 1.2 min |
| snet-ingress | snet-app | 8080 | App Gateway → connect-api |
| snet-app | snet-data | 5432 | Postgres 16 / pgvector |
| snet-app | snet-pe | 443 | Azure OpenAI, storage (private) |
| snet-app | NAT gateway → Procore, ACC, Syncify | 443 | Static egress IP, allow-listed |

Everything is one-directional app → dependency; AI/storage never initiate back.
Default NSG posture is **deny-all**; only the rows above are opened. Cross-env
traffic is denied.

## 3. VM runtime composition

![VM runtime composition](diagrams/vm-runtime-composition.png)

Inside `connect-vm`:

- **connect-api service** — port 8080, health endpoint, 30s graceful drain.
- **connect-worker service** — job leasing, heartbeat, backoff.
- **DuckDB, in-process (cgo)** — analytical query engine tuned via
  `memory_limit`, `threads`, `temp_directory`. (Postgres/pgvector is the system
  of record in snet-data; DuckDB is the in-process analytics/query layer.)
- **Managed identity** — no secrets in env (see [03](03-identity-and-keys.md) / [10](10-security-and-governance.md)).
- **Local ephemeral disk** — DuckDB spill + parquet staging.
- **Host tuning** — `nofile 65535`, swap off, architecture pinned.

---

## Canonical address plan

Per-environment VNet (dev shown; qa/uat/prd mirror with distinct second octet /
VNet, kept globally non-overlapping for future peering).

| Subnet | Range | Role | Delegation |
| --- | --- | --- | --- |
| `snet-ingress` | `10.20.1.0/24` | App Gateway + WAF | App Gateway |
| `snet-app` | `10.20.2.0/24` | VM (api + worker) | compute |
| `snet-data` | `10.20.3.0/24` | Postgres 16 + pgvector | PostgreSQL Flexible Server |
| `snet-pe` | `10.20.4.0/24` | Private endpoints (blob, dfs, vault, openai) | — |

Private DNS zones (`privatelink.openai.azure.com`, `…blob.core.windows.net`,
`…dfs.core.windows.net`, `…vaultcore.azure.net`, plus Document Intelligence /
Speech / Search) linked to the VNet so PE FQDNs resolve privately.

## Decisions surfaced by these diagrams

| # | Item | Note |
| --- | --- | --- |
| 🔶 1 | **VM architecture = arm64** | Diagram says `connect-vm, arm64`. `B4as_v2` in [02](02-azure-resources-checklist.md) is **AMD x86** — pick an Ampere/Cobalt ARM SKU (e.g. `Dpds_v5` / `Bpsv2`) instead, and confirm all Docker images (pyannote, DuckDB, Go) have arm64 builds. Resolve before provisioning. |
| 🔶 2 | **Postgres is managed + delegated**, not on the VM | Supersedes the earlier "in-VM Postgres for dev" note — snet-data runs Flexible Server (pgvector) VNet-injected. |
| 🔶 3 | **Public ingress via App Gateway + WAF** | Supersedes "private-only at launch" — public clients enter through the WAF in snet-ingress; the VM itself still has no public IP. |
| 🔶 4 | **DuckDB in-process** alongside Postgres | Two data engines: Postgres/pgvector (system of record) + DuckDB (in-process analytics). Size the VM's ephemeral disk for DuckDB spill. |

> **Hub &amp; spoke:** these diagrams detail one environment's VNet. Across
> environments/businesses we still front them with a shared hub (egress firewall,
> Bastion, private DNS) — see the `.drawio` working copy and [13](13-decisions-and-next-steps.md).
>
> **Verify at build (Azure MCP / MS Learn):** arm64 SKU availability + quota in
> East US 2, PostgreSQL Flexible Server VNet-delegation requirements, and PE DNS
> zone names for the current API versions.
