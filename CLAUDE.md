# Venue Maintenance Manager — Agent Context

## What This Repo Is

An automated facility maintenance pipeline for a mid-size events company operating four venues:
- **Meridian Concert Hall** (1,800 capacity, indoor)
- **Cascade Conference Center** (600 capacity, indoor)
- **Hillside Amphitheater** (5,000 capacity, outdoor/seasonal)
- **Riverfront Banquet Hall** (400 capacity, indoor)

The system runs on a weekly inspection cycle plus on-demand emergency response, monthly PM scheduling, and quarterly reporting. It is autonomous — no human intervention needed for routine operations.

## Priority Levels (CRITICAL — enforce these)

| Level | Name | Response | Examples |
|---|---|---|---|
| P1 | Emergency | 4 hours | Gas leak, fire system failure, structural damage, power outage |
| P2 | High | 24 hours | HVAC failure, plumbing backup, elevator out, electrical hazard |
| P3 | Routine | 7 days | Lighting replacement, minor cosmetic damage, slow drain |
| P4 | Deferrable | Next PM window | Paint touch-up, non-critical landscaping |

## Key Rules Agents Must Follow

1. **P1 issues are non-negotiable** — generate work order AND dispatch contractor within 4 hours. If no contractor available, flag ESCALATION REQUIRED.

2. **Compliance deadlines cannot be missed** — NFPA 101, ADA, OSHA, and local codes have regulatory deadlines. Track them in `data/compliance-status.json`.

3. **Event blackout windows** — Check `data/event-calendar.json` before scheduling any work. Never schedule disruptive maintenance during an event or within 4 hours before.

4. **Budget gates** — Single WO > $5,000 requires `budget_flagged: true`. If committing > 90% of remaining annual budget, set `approval_required: true`.

5. **Certification matching** — Only dispatch contractors whose certifications match the work type. Wrong certification = liability exposure.

6. **Every action is audited** — Commit all changes to git with descriptive messages. This is the regulatory audit trail.

## File Ownership

| File | Who Writes It |
|---|---|
| `data/inspection-log.json` | inspector agent |
| `data/work-orders/WO-*.json` | dispatcher agent |
| `data/compliance-status.json` | compliance-officer agent |
| `data/contractor-dispatch.json` | dispatcher agent |
| `data/maintenance-history.json` | dispatcher agent (close phase) |
| `data/budget-tracker.json` | dispatcher agent |
| `reports/*.md` | reporter agent |
| `config/*.yaml` | Static — read-only during operation |

## Work Order Numbering

Format: `WO-YYYY-NNN` (e.g., `WO-2026-005`)

Check `data/work-orders/` to find the highest existing number and use the next sequential number. Emergency work orders use the same format with `"emergency": true` in the JSON.

## Compliance Status Codes

| Status | Meaning | Automatic Action |
|---|---|---|
| `compliant` | Current, no findings | None |
| `due-soon` | Inspection due within 30 days | Schedule in next weekly cycle |
| `overdue` | Past inspection due date | Auto-generate P2 work order |
| `violation` | Failed inspection or missed corrective deadline | Auto-generate P1 work order, check if regulatory notification required |

## Contractor Selection Logic

1. Filter by `certifications` matching `required_certification` on work order
2. Among qualified: sort by `rating` (desc), then `availability` match, then `hourly_rate` (asc)
3. For P1 emergencies: use `emergency_response_hours` to filter — must be ≤ 4 hours
4. Never dispatch a contractor for a system type outside their `specialties`

## Regulatory Contacts (for violation notifications)

- **Fire Marshal**: Oregon State Fire Marshal, notify within 8 hours of fire system impairment
- **Building Dept**: City of Portland BDS, notify within 24 hours of structural damage
- **Health Dept**: Multnomah County Environmental Health, notify within 4 hours of kitchen safety issues
- **Elevator**: Oregon Building Codes Division, notify within 24 hours of any elevator incident
- **ADA**: Internal legal counsel + facilities director, notify within 4 hours of accessible route failure during event
