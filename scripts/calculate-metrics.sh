#!/usr/bin/env bash
# calculate-metrics.sh
# Aggregates maintenance KPIs from data files and prints a summary.
#
# Usage: ./scripts/calculate-metrics.sh [--json]
#
# Outputs a human-readable KPI summary or JSON if --json flag is passed.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${SCRIPT_DIR}/../data"
JSON_OUTPUT=false

if [[ "${1:-}" == "--json" ]]; then
    JSON_OUTPUT=true
fi

python3 - "${DATA_DIR}" "${JSON_OUTPUT}" <<'EOF'
import sys
import json
import os
from datetime import date, datetime

data_dir = sys.argv[1]
json_output = sys.argv[2] == "True"

# Load data files
def load_json(path):
    if os.path.exists(path):
        with open(path) as f:
            return json.load(f)
    return None

history = load_json(os.path.join(data_dir, "maintenance-history.json")) or []
compliance = load_json(os.path.join(data_dir, "compliance-status.json")) or {}
budget = load_json(os.path.join(data_dir, "budget-tracker.json")) or {}
dispatch = load_json(os.path.join(data_dir, "contractor-dispatch.json")) or []

# Load work orders
wo_dir = os.path.join(data_dir, "work-orders")
work_orders = []
if os.path.exists(wo_dir):
    for f in os.listdir(wo_dir):
        if f.endswith(".json"):
            wo = load_json(os.path.join(wo_dir, f))
            if wo:
                work_orders.append(wo)

# ── Work Order Metrics ─────────────────────────────────────────────────────────
wo_by_status = {}
wo_by_priority = {}
for wo in work_orders:
    s = wo.get("status", "unknown")
    p = wo.get("priority", "unknown")
    wo_by_status[s] = wo_by_status.get(s, 0) + 1
    wo_by_priority[p] = wo_by_priority.get(p, 0) + 1

# ── Compliance Metrics ─────────────────────────────────────────────────────────
compliance_counts = {"compliant": 0, "due-soon": 0, "overdue": 0, "violation": 0}
venues_data = compliance.get("venues", {})
for venue_id, systems in venues_data.items():
    for system, info in systems.items():
        status = info.get("status", "unknown")
        if status in compliance_counts:
            compliance_counts[status] += 1

# ── Budget Metrics ─────────────────────────────────────────────────────────────
budget_total = budget.get("annual_allocation", {}).get("total", 0)
budget_spent = budget.get("spent_to_date", {}).get("total", 0)
budget_committed = budget.get("committed", {}).get("total", 0)
budget_util_pct = round((budget_spent / budget_total * 100), 1) if budget_total > 0 else 0

# ── Contractor Performance ─────────────────────────────────────────────────────
contractor_ratings = {}
for record in history:
    cid = record.get("contractor_id", "unknown")
    rating = record.get("quality_rating", 0)
    if cid not in contractor_ratings:
        contractor_ratings[cid] = []
    contractor_ratings[cid].append(rating)

avg_ratings = {cid: round(sum(r)/len(r), 2) for cid, r in contractor_ratings.items()}

# ── Assemble Results ───────────────────────────────────────────────────────────
metrics = {
    "generated_date": date.today().isoformat(),
    "work_orders": {
        "total": len(work_orders),
        "by_status": wo_by_status,
        "by_priority": wo_by_priority
    },
    "compliance": {
        "total_systems_tracked": sum(compliance_counts.values()),
        "by_status": compliance_counts,
        "health_pct": round(compliance_counts["compliant"] / max(sum(compliance_counts.values()), 1) * 100, 1)
    },
    "budget": {
        "annual_allocation": budget_total,
        "spent_to_date": budget_spent,
        "committed": budget_committed,
        "available": budget_total - budget_spent - budget_committed,
        "utilization_pct": budget_util_pct
    },
    "contractor_performance": {
        "average_ratings": avg_ratings,
        "total_jobs_in_history": len(history)
    }
}

if json_output:
    print(json.dumps(metrics, indent=2))
else:
    print("=" * 60)
    print("  FACILITY MAINTENANCE KPI DASHBOARD")
    print(f"  Generated: {metrics['generated_date']}")
    print("=" * 60)
    print()
    print("WORK ORDERS")
    print(f"  Total Open:   {len(work_orders)}")
    for status, count in sorted(wo_by_status.items()):
        print(f"  {status:<12} {count}")
    print()
    print("COMPLIANCE STATUS")
    total_sys = metrics["compliance"]["total_systems_tracked"]
    print(f"  Total Systems: {total_sys}")
    for status, count in sorted(compliance_counts.items()):
        icon = "✅" if status == "compliant" else ("⚠️ " if status == "due-soon" else "🚨")
        print(f"  {icon} {status:<12} {count}")
    print(f"  Health Score:  {metrics['compliance']['health_pct']}%")
    print()
    print("BUDGET (FY2026)")
    print(f"  Annual Budget: ${budget_total:>10,.0f}")
    print(f"  Spent:         ${budget_spent:>10,.0f}  ({budget_util_pct}%)")
    print(f"  Committed:     ${budget_committed:>10,.0f}")
    print(f"  Available:     ${budget_total - budget_spent - budget_committed:>10,.0f}")
    print()
    print("CONTRACTOR PERFORMANCE")
    for cid, rating in sorted(avg_ratings.items(), key=lambda x: -x[1]):
        bar = "★" * int(rating)
        print(f"  {cid:<30} {rating:.1f} {bar}")
    print()
    print("=" * 60)
EOF
