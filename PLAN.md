# Venue Maintenance Manager — Agent Context

## What This Project Is

An automated venue/facility maintenance pipeline for a mid-size events company operating 4 venues (concert hall, conference center, outdoor amphitheater, banquet hall). The system manages the full maintenance lifecycle: scheduled inspections, work order generation, priority triage, contractor dispatch, compliance documentation, and preventive maintenance calendars.

Facility management is a $1.5T global market. Venues face unique challenges: high foot traffic causes rapid wear, events create hard deadlines for completion, safety codes (fire, structural, ADA) require strict compliance, and deferred maintenance compounds quickly. This pipeline demonstrates AO handling physical-operations management with regulatory gates, priority triage, and contractor coordination.

## Data Model — What's in Each File

| File | What It Contains | Who Reads It | Who Writes It |
|---|---|---|---|
| `config/venues.yaml` | Venue registry: name, type, capacity, square footage, zones, last-renovation date, operating hours | All agents | Never modified (static) |
| `config/inspection-schedule.yaml` | Inspection cadences by system: HVAC (monthly), fire safety (quarterly), structural (annual), ADA (annual), plumbing (quarterly), electrical (semi-annual) | inspector, compliance-officer | Never modified (static regulatory data) |
| `config/contractors.yaml` | Approved contractor list: company name, specialties, hourly rate, availability windows, certifications, rating, contact info | dispatcher | dispatcher (updates ratings) |
| `config/compliance-requirements.yaml` | Regulatory requirements by jurisdiction: fire code (NFPA 101), ADA standards, OSHA requirements, local building codes, inspection frequencies, documentation requirements | compliance-officer | Never modified (static reference) |
| `config/preventive-maintenance.yaml` | PM calendar templates: system, task, frequency, estimated hours, required certifications, parts/supplies needed | inspector, dispatcher | Never modified (static reference) |
| `data/inspection-log.json` | Inspection records: venue, zone, system, inspector notes, findings, severity, photos-referenced, date | inspector, dispatcher, compliance-officer | inspect-venue phase |
| `data/work-orders/` | Individual work order files (WO-YYYY-NNN.json): venue, zone, system, description, priority, assigned contractor, estimated cost, due date, status | dispatcher, compliance-officer | generate-work-orders phase |
| `data/compliance-status.json` | Per-venue compliance tracker: system, last-inspection date, next-due date, status (compliant/due-soon/overdue/violation), findings | compliance-officer, inspector | update-compliance phase |
| `data/contractor-dispatch.json` | Dispatch log: work order ref, contractor, dispatch date, scheduled date, confirmed, completion status | dispatcher | dispatch-contractors phase |
| `data/maintenance-history.json` | Completed maintenance archive: work order ref, venue, system, description, contractor, cost, completion date, quality rating | All agents (trend analysis) | close-work-order phase |
| `data/budget-tracker.json` | Maintenance budget: annual allocation per venue, spent-to-date, committed (open WOs), remaining, by-category breakdown | dispatcher, reporter | Updated by dispatch and close phases |
| `reports/` | Weekly maintenance reports, compliance summaries, budget reports (markdown) | Management reference | reporter |

## Domain Terminology

**Zone** — A discrete area within a venue: stage, seating area, lobby, restrooms, loading dock, parking, mechanical room, kitchen/catering, green room. Each zone has different maintenance needs and inspection requirements.

**Priority Levels:**
- **Emergency (P1)** — Safety hazard or venue cannot operate. Must be addressed within 4 hours. Examples: gas leak, structural damage, fire system failure, power outage.
- **High (P2)** — Major system degraded, upcoming event at risk. Must be addressed within 24 hours. Examples: HVAC failure in summer, plumbing backup, elevator out of service.
- **Routine (P3)** — Standard maintenance or minor repair. Schedule within 7 days. Examples: lighting replacement, minor cosmetic damage, squeaky door.
- **Deferrable (P4)** — Can be batched with next scheduled maintenance window. Examples: cosmetic touch-ups, non-critical landscaping, paint refresh.

**Preventive Maintenance (PM)** — Scheduled maintenance performed to prevent equipment failure. Follows manufacturer recommendations and regulatory requirements. PM compliance rate is a key facility health metric.

**Work Order** — A formal maintenance request documenting what needs to be done, where, by whom, at what cost, and by when. Each WO has a unique number, priority, and lifecycle (open → assigned → in-progress → completed → closed).

**Compliance Inspection** — A formal evaluation against regulatory standards (fire code, ADA, OSHA, building code). Results in pass/fail/conditional findings that may require corrective action within specified timeframes.

**Corrective Action** — Work required to address a compliance finding. Has a regulatory deadline that cannot be extended without formal variance approval.

**NFPA 101** — Life Safety Code governing fire protection requirements in assembly occupancies (venues). Covers exits, fire alarms, sprinklers, emergency lighting.

**ADA** — Americans with Disabilities Act. Requires accessible routes, restrooms, seating, and signage in public venues.

## Key Invariants Agents Must Respect

1. **Emergency priority is non-negotiable**: P1 issues must generate a work order and dispatch a contractor within 4 hours. If no contractor is available, escalate immediately.

2. **Compliance deadlines are hard limits**: Corrective actions from compliance inspections must be completed by their regulatory deadline. Overdue items trigger violation status and potential fines.

3. **Event-aware scheduling**: Never schedule disruptive maintenance during an event or within 4 hours before an event. Check the venue's event calendar before dispatching.

4. **Budget awareness**: Work orders exceeding $5,000 require explicit approval (flagged in dispatch). Never commit more than 90% of remaining annual budget without flagging.

5. **Contractor certification match**: Only dispatch contractors whose certifications match the work required. Fire system work requires licensed fire protection contractors. Electrical work requires licensed electricians.

6. **Inspection frequency compliance**: Each system must be inspected at its mandated frequency. Overdue inspections trigger automatic P2 work orders.

7. **Documentation trail**: Every inspection finding, work order, dispatch, and completion must be logged with dates, responsible parties, and outcomes. This is the audit trail for regulatory inspectors.

## Agents

| Agent | Model | Role |
|---|---|---|
| **inspector** | claude-sonnet-4-6 | Eyes on the ground — conducts scheduled inspections, logs findings by zone/system, assigns severity ratings. Uses sequential-thinking for complex multi-system assessments. |
| **dispatcher** | claude-sonnet-4-6 | Operations coordinator — generates work orders from findings, matches contractors by specialty/availability/cost, manages scheduling around events, tracks budget. |
| **compliance-officer** | claude-opus-4-6 | Regulatory brain — evaluates inspection findings against compliance requirements, tracks corrective-action deadlines, generates compliance reports. Uses sequential-thinking for multi-regulation analysis. |
| **reporter** | claude-haiku-4-5 | Analytics — compiles weekly maintenance status, compliance summaries, budget reports, PM completion rates, contractor performance metrics. |

## Workflows

### 1. `weekly-inspection` (scheduled: every Monday at 07:00)
Conduct routine inspections across all venues, log findings, generate work orders for any issues found, and update compliance status.

**Phases:**
1. `inspect-venues` (agent: inspector) — Walk through each venue zone-by-zone. Check all systems against the inspection schedule. Log findings with severity ratings. Flag anything past-due for compliance inspection.
2. `triage-findings` (agent: inspector, decision) — Review all findings from inspection. Categorize by priority (P1-P4). Verdict: `emergency` (P1 items found — immediate dispatch needed), `action-needed` (P2/P3 items found — work orders needed), `clear` (no issues or P4 only — defer to next PM window).
3. `generate-work-orders` (agent: dispatcher) — Create work orders for all P1/P2/P3 findings. Match each to appropriate contractor specialty. Estimate costs. Check budget availability.
4. `dispatch-contractors` (agent: dispatcher) — Assign contractors to work orders based on availability, certification, and cost. Schedule around venue events. Log dispatch records.
5. `update-compliance` (agent: compliance-officer) — Update compliance status for all inspected systems. Flag any overdue inspections or corrective actions approaching deadline.
6. `review-compliance` (agent: compliance-officer, decision) — Review overall compliance posture. Verdict: `compliant` (all systems current), `action-required` (overdue items exist, corrective actions needed), `rework` (inspection data incomplete, re-inspect).

### 2. `emergency-response` (on-demand, triggered by emergency report)
Handle urgent facility issues that cannot wait for weekly inspection cycle.

**Phases:**
1. `assess-emergency` (agent: inspector) — Evaluate the reported emergency: what system, what zone, what's the impact, is the venue safe to occupy. Assign P1 or P2 priority.
2. `emergency-dispatch` (agent: dispatcher, decision) — Find available contractor with matching certification. If no contractor available within 4 hours, verdict: `escalate` (manual intervention needed). If available, verdict: `dispatched` (contractor assigned). If not a true emergency after assessment, verdict: `downgrade` (reclassify and route to weekly cycle).
3. `create-emergency-wo` (agent: dispatcher) — Generate emergency work order with expedited timeline. Flag budget impact.
4. `log-compliance-impact` (agent: compliance-officer) — Assess whether the emergency affects any compliance certifications. Document regulatory notifications required.

### 3. `monthly-pm-cycle` (scheduled: 1st of each month at 06:00)
Execute preventive maintenance tasks for the month, track completion, update maintenance history.

**Phases:**
1. `generate-pm-schedule` (agent: dispatcher) — Pull PM tasks due this month from the preventive-maintenance calendar. Generate work orders for each. Batch by venue and contractor specialty for efficiency.
2. `dispatch-pm-work` (agent: dispatcher) — Assign contractors to PM work orders. Schedule across the month, avoiding event conflicts. Optimize for contractor travel (group same-venue tasks).
3. `review-pm-plan` (agent: compliance-officer, decision) — Review the PM schedule for completeness. Verdict: `approve` (all required PM tasks covered), `rework` (missing required tasks or scheduling conflicts), `flag` (budget insufficient for all PM tasks — prioritization needed).

### 4. `close-work-orders` (on-demand, triggered when work is completed)
Verify completed work, update records, close work orders, rate contractors.

**Phases:**
1. `verify-completion` (agent: inspector) — Review contractor's completion report. Verify work meets specifications and quality standards.
2. `assess-quality` (agent: inspector, decision) — Rate the completed work. Verdict: `accepted` (work meets standards), `deficient` (work needs remediation — rework by contractor), `rejected` (work unacceptable — new contractor needed).
3. `close-and-archive` (agent: dispatcher) — Close the work order, update contractor rating, record actual cost, move to maintenance history. Update budget tracker.
4. `update-compliance-records` (agent: compliance-officer) — If the work was compliance-related, update compliance status and document corrective action completion.

### 5. `quarterly-report` (scheduled: 1st of Jan/Apr/Jul/Oct at 08:00)
Comprehensive facility health and compliance report for management.

**Phases:**
1. `compile-metrics` (agent: reporter) — Aggregate maintenance data: total work orders (open/closed), average response time by priority, PM completion rate, budget utilization, contractor performance scores.
2. `compile-compliance-summary` (agent: compliance-officer) — Produce compliance status across all venues: systems in compliance, upcoming inspections, overdue items, corrective actions pending.
3. `generate-quarterly-report` (agent: reporter) — Produce the quarterly report combining maintenance metrics, compliance status, budget analysis, and recommendations.

## Phase Routing Summary

```
weekly-inspection:
  inspect-venues → triage-findings → generate-work-orders → dispatch-contractors → update-compliance → review-compliance
    triage-findings verdicts:
      emergency → generate-work-orders (P1 items flagged for immediate dispatch)
      action-needed → generate-work-orders
      clear → update-compliance (skip work order generation)
    review-compliance verdicts:
      compliant → done
      action-required → done (findings logged, corrective actions tracked)
      rework → inspect-venues (re-inspect incomplete areas)

emergency-response:
  assess-emergency → emergency-dispatch → create-emergency-wo → log-compliance-impact
    emergency-dispatch verdicts:
      dispatched → create-emergency-wo
      escalate → done (manual intervention flagged)
      downgrade → done (reclassified, routed to weekly cycle)

monthly-pm-cycle:
  generate-pm-schedule → dispatch-pm-work → review-pm-plan
    review-pm-plan verdicts:
      approve → done
      rework → generate-pm-schedule (fix gaps)
      flag → done (budget prioritization needed, flagged for management)

close-work-orders:
  verify-completion → assess-quality → close-and-archive → update-compliance-records
    assess-quality verdicts:
      accepted → close-and-archive
      deficient → done (rework dispatched to same contractor)
      rejected → done (new work order created for different contractor)

quarterly-report:
  compile-metrics → compile-compliance-summary → generate-quarterly-report
```

## Supporting Files to Create

### Config files:
- `config/venues.yaml` — 4 venues with zones, capacity, square footage, operating hours
- `config/inspection-schedule.yaml` — Inspection cadences by system type with regulatory references
- `config/contractors.yaml` — 8-10 approved contractors with specialties, rates, certifications
- `config/compliance-requirements.yaml` — Fire code, ADA, OSHA, building code requirements
- `config/preventive-maintenance.yaml` — PM task templates by system with frequencies and requirements

### Sample data:
- `data/inspection-log.json` — Recent inspection records across venues
- `data/compliance-status.json` — Current compliance status per venue per system
- `data/contractor-dispatch.json` — Recent dispatch history
- `data/maintenance-history.json` — Completed work archive (last 6 months)
- `data/budget-tracker.json` — Annual budget with current utilization
- `data/work-orders/` — 3-4 sample open work orders

### Scripts:
- `scripts/generate-event-calendar.sh` — Creates a sample event calendar for scheduling awareness
- `scripts/calculate-metrics.sh` — Aggregates maintenance KPIs from data files

### Directories:
- `data/work-orders/` — Active work order files
- `data/history/` — Archived completed work orders and old reports
- `reports/` — Generated maintenance and compliance reports

## MCP Servers Used

| Server | Purpose |
|---|---|
| `filesystem` | Read/write all config, data, and report files |
| `sequential-thinking` | Complex priority triage (inspector), multi-regulation compliance analysis (compliance-officer) |
| `git` | Audit trail — every inspection, work order, and compliance update committed for traceability |

## Work Order Numbering

Format: `WO-YYYY-NNN` (e.g., `WO-2026-001`)
- Use current year and next sequential number
- Check existing files in `data/work-orders/` to determine next number
- Emergency work orders use same format but include `"emergency": true` flag

## Compliance Status Codes

| Status | Meaning | Action Required |
|---|---|---|
| `compliant` | System inspected within required interval, no open findings | None — next inspection per schedule |
| `due-soon` | Next inspection due within 30 days | Schedule inspection in next weekly cycle |
| `overdue` | Inspection past due date | Auto-generate P2 work order, flag compliance-officer |
| `violation` | Failed inspection or corrective action past deadline | Auto-generate P1 work order, regulatory notification may be required |
