# Venue Maintenance Manager

Automated facility maintenance pipeline for a multi-venue events company — inspection scheduling, work order generation, priority triage, contractor dispatch, and compliance documentation.

## Overview

This example manages the full maintenance lifecycle across four venues (Concert Hall, Conference Center, Outdoor Amphitheater, Banquet Hall). Inspectors log findings, dispatchers generate work orders and coordinate contractors, and a compliance officer tracks regulatory obligations — all autonomously on a weekly/monthly/quarterly schedule.

## Workflow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                     WEEKLY INSPECTION                           │
└─────────────────────────────────────────────────────────────────┘

  inspect-venues ──► triage-findings ──► [emergency] ──► generate-work-orders
  (inspector)         (inspector)         [action-needed] ─►  (dispatcher)
                           │                                      │
                           └──► [clear] ──► update-compliance ◄──┘
                                            (compliance-officer)
                                                   │
                                           review-compliance
                                           (compliance-officer)
                                                   │
                                    ┌──────────────┴──────────────┐
                                    │              │               │
                                 compliant   action-required    rework ──► inspect-venues

┌─────────────────────────────────────────────────────────────────┐
│                    EMERGENCY RESPONSE                           │
└─────────────────────────────────────────────────────────────────┘

  assess-emergency ──► emergency-dispatch ──► [dispatched] ──► create-emergency-wo
  (inspector)           (dispatcher)                               │
                              │                            log-compliance-impact
                              │                            (compliance-officer)
                    ┌─────────┴─────────┐
                    │                   │
                  escalate           downgrade
               (manual alert)    (route to weekly)

┌─────────────────────────────────────────────────────────────────┐
│                   MONTHLY PM CYCLE                              │
└─────────────────────────────────────────────────────────────────┘

  generate-pm-schedule ──► dispatch-pm-work ──► review-pm-plan
  (dispatcher)              (dispatcher)         (compliance-officer)
         ▲                                               │
         └──────────────── [rework] ───────────────────┘
                          [approve | flag] → done

┌─────────────────────────────────────────────────────────────────┐
│                   CLOSE WORK ORDERS                             │
└─────────────────────────────────────────────────────────────────┘

  verify-completion ──► assess-quality ──► [accepted] ──► close-and-archive
  (inspector)            (inspector)                        (dispatcher)
                               │                                  │
                    ┌──────────┴──────────┐              update-compliance-records
                    │                     │              (compliance-officer)
                deficient             rejected
           (rework same contractor) (new contractor)
```

## Quick Start

```bash
cd examples/venue-maintenance
ao daemon start

# Run weekly inspection immediately
ao workflow run weekly-inspection

# Trigger emergency response
ao queue enqueue \
  --title "emergency-response" \
  --description "Concert Hall — mechanical room gas smell near HVAC unit AHU-5" \
  --workflow-ref emergency-response

# Check status
ao status
ao daemon stream --pretty
```

## Agents

| Agent | Model | Role |
|---|---|---|
| **inspector** | claude-sonnet-4-6 | Zone-by-zone inspections, finding severity ratings, work quality verification |
| **dispatcher** | claude-sonnet-4-6 | Work order generation, contractor matching by certification, event-aware scheduling, budget tracking |
| **compliance-officer** | claude-opus-4-6 | Regulatory analysis (NFPA/ADA/OSHA), corrective-action deadline tracking, compliance status updates |
| **reporter** | claude-haiku-4-5 | KPI aggregation, compliance summaries, quarterly management reports |

## Schedules

| Schedule | When | Workflow |
|---|---|---|
| Weekly Inspection | Every Monday 07:00 | `weekly-inspection` |
| Monthly PM Cycle | 1st of month 06:00 | `monthly-pm-cycle` |
| Quarterly Report | Jan/Apr/Jul/Oct 1st 08:00 | `quarterly-report` |

## AO Features Demonstrated

- **Scheduled workflows** — Weekly/monthly/quarterly automation via cron
- **Decision contracts** — Inspector triage (emergency/action-needed/clear), compliance review (compliant/action-required/rework), quality assessment (accepted/deficient/rejected)
- **Rework loops** — Re-inspect when compliance review finds incomplete coverage; re-generate PM schedule when items are missing
- **Multi-agent pipeline** — 4 agents with distinct responsibilities and models
- **Conditional routing** — `triage-findings` verdict short-circuits work order generation when inspection is clear
- **Sequential-thinking MCP** — Priority triage and multi-regulation compliance analysis
- **Git audit trail** — Every inspection, work order, and compliance update committed for regulatory traceability
- **Post-success merge** — Automated squash merge to main after each workflow

## Requirements

### MCP Servers (auto-installed via npx)
- `@modelcontextprotocol/server-filesystem` — read/write config, data, reports
- `@modelcontextprotocol/server-sequential-thinking` — structured reasoning for triage

### No API Keys Required
This example uses only filesystem and sequential-thinking — both run locally with no external API keys. Git commits are handled automatically by AO's `requires_commit` phase capability.

### Optional Setup
```bash
# Generate a sample event calendar (prevents scheduling conflicts)
./scripts/generate-event-calendar.sh

# View current maintenance KPIs
./scripts/calculate-metrics.sh
```

## Data Files

| File | Purpose |
|---|---|
| `config/venues.yaml` | Venue registry (zones, capacity, operating hours) |
| `config/inspection-schedule.yaml` | Inspection cadences with regulatory references |
| `config/contractors.yaml` | Approved contractor roster with certs and rates |
| `config/compliance-requirements.yaml` | Regulatory standards by jurisdiction |
| `config/preventive-maintenance.yaml` | PM task templates with frequencies |
| `data/inspection-log.json` | Inspection findings (appended each cycle) |
| `data/work-orders/` | Individual work order files (WO-YYYY-NNN.json) |
| `data/compliance-status.json` | Per-venue per-system compliance tracker |
| `data/contractor-dispatch.json` | Contractor assignment log |
| `data/maintenance-history.json` | Completed work archive |
| `data/budget-tracker.json` | Annual budget with utilization |
| `reports/` | Generated management reports |
