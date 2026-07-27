# 12 — CI/CD &amp; Infrastructure-as-Code

Direction agreed in principle; sequencing is [open question C-5](13-decisions-and-next-steps.md).
Principle: **buy vs build** — don't babysit pipelines or tie releases to a laptop.

## Infrastructure — Terraform

- **All infrastructure as Terraform**, declarative, in its own pipeline separate
  from app CI/CD. State is the source of truth; changes (a new NSG port, an extra
  data disk) are code, applied uniformly across every environment → **no drift**.
- **Manual-first for the very first VNet** as a learning exercise, then hand the
  repeatable rest to Terraform.
- Per-environment via workspaces / tfvars so dev/qa/uat/prd stay **mirrors** of
  each other (avoids "works in QA, breaks in UAT" surprises).
- Use the **Terraform MCP** + provider docs and **verify against current provider
  versions** — do not rely on stale model training (Andrew's standing rule).

## App delivery — GitHub Actions (target)

- Today: custom deploy path (Tailscale + a laptop/cron-tied "deploy bus"). Works,
  fine for immediate time-to-market — but doesn't scale and ties a person to
  every release.
- Target: **GitHub Actions** on a **dedicated build runner** (not developer
  machines). Prod releases are **scheduled, already tested through dev/qa/uat**,
  and only **notify on failure**. Nobody babysits a pipeline.
- Incoming DevOps hire (~mid-August) will help stand this up and be a second set
  of eyes on the infra.

## Testing gates

- **Tests first (TDD).** Unit tests run in the pipeline on every change.
- **Regression suite once per release**, run against **UAT** — the dress rehearsal
  for prod. New cases continuously enrich the regression suite.
- Dev/QA are for liberty and iteration; **prod has none** — it must be closely
  mirrored by UAT.

## Self-review discipline

After each change, adversarially review: *where are the weak points, what's
missing, what won't scale?* Verify every pivotal decision against current Azure /
Terraform / Foundry facts via MCP + Microsoft Learn, not model memory.
