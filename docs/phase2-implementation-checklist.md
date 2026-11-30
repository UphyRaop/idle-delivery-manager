# Phase 2 implementation checklist

Baseline audited: `fc664bbd3f6e7c051c081279e353a0362f7131af` (PR #55). The checkout was clean and matched `origin/main` before this branch. Existing Godot 4.5.1 export, `IDMRouteSimulation`, fixed-step clock, MapLibre bridge, v1 save path/catalog, and current double-entry journal were inspected. Baseline `tests/run_tests.gd`: **45 passed, 0 failed**.

## Shared contracts and migration

- `IDMFleetEconomyConfig`: versioned, centralized balancing values. Monetary costs are integer sen. Vehicle fuel efficiencies and maintenance values follow the approved assumptions. Vehicle purchase prices and fuel price are explicitly arcade estimates, not market quotations.
- `IDMFleetWorkforceService`: sole owner for employee/partner, vehicle registry, candidates, recruitment, compensation, expenses, maintenance, training, availability and financial statements. Existing `riders` remains the route/MapLibre adapter; each legacy rider maps to one worker record by stable rider ID.
- Save compatibility: add an independently versioned `fleet_workforce` section to the existing v1 envelope. Old saves migrate additively from current rider records, preserve cash/jobs/company/map coordinates, and do not invent company assets or liabilities. The source save schema and path remain intact.
- Simulation contract: call the service with fixed simulation time, not render delta. Payroll, recurring bills, campaign generation, maintenance and training use persisted simulation-time boundaries and idempotent ledger event IDs.
- UI contract: keep Map / Operations / Finance / Settings as the four primary tabs. Operations uses seven internal views; no primary navigation or MapLibre behavior changes.

## Stages

- [x] Stage 0 — audit, baseline tests, create `feature/phase-2-fleet-workforce`.
- [x] Stage 1 — shared models, v1 additive save migration, ledger and configuration.
- [x] Stage 2 — recruitment campaigns, candidate generation/selection, partner and employee records.
- [x] Stage 3 — company vehicles, financing/leasing/resale, assignment and asset accounting.
- [x] Stage 4 — partner commission/payout accrual, employee payroll, settlement and policies.
- [x] Stage 5 — mileage fuel, recurring operating expenses, depreciation and statements.
- [~] Stage 6 — company vehicle condition, mileage intervals, routine/repair costs, workshop time and threshold/budget/capacity maintenance; interrupted-booking breakdown recovery and replacement dispatch remain.
- [~] Stage 7 — delivery metrics, bounded skill progression with fuel/rating/wear effects, coaching and confirm-before-suspend/terminate; performance bonuses, retention probability/alerts, warnings and improvement plans remain.
- [x] Stage 8 — balanced partner online/offline/break availability, employee shift/overnight eligibility, attendance, simulation participation and peak-period incentive caps. Advanced fatigue, custom rosters, leave, overtime and forecasting policies are intentionally excluded.
- [~] Stage 9 — seven Operations sections, connected statements, recruiting/vehicle/maintenance actions, worker search/filter and paged worker/vehicle/performance lists; advanced candidate/booking pagination, complete compensation history/policy editing and statement period selection remain.
- [ ] Stage 10 — migrations, accounting invariants, integration, responsive/browser and performance tests.
- [ ] Stage 11 — Godot export, one consolidated PR, merge, Pages deploy and production smoke test.

Each stage is an internal commit checkpoint on this feature branch. No intermediate production deployments are planned.

Accounting uses integer sen. Independent-partner bookings settle gross customer cash, recognize platform commission, accrue partner payables, and exclude partner-paid fuel from company expenses. Employee bookings recognize gross revenue and company fuel expense. Vehicle purchases capitalize assets; principal reduces liabilities, interest is an expense, and depreciation is non-cash. Leases use a refundable deposit asset and operating lease expense.

## Current acceptance limitations

This branch is an integration increment, not a complete Phase 2 release. Do not merge or deploy as the full Phase 2 framework until these remaining approved requirements are addressed and tested:

- Breakdown detection/recovery, interrupted cargo location preservation, replacement partner routing, toll/parking cost models and partner vehicle maintenance workflows.
- A real partner offer/accept/reject lifecycle, payroll and partner payout history UI, configurable individual/effective-dated compensation, approved allowances, bonuses, and recruitment campaign cancellation/refund treatment.
- Complete performance/retention analytics and actions, including historical periods, alerts, warnings and improvement plans.
- Candidate, active booking, maintenance queue and finance tables need complete large-data pagination/filtering; Finance still lacks period selectors and detailed transaction/history views.
- Expanded accounting stress tests and WebKit/Safari standalone browser validation. Physical iPhone Safari was not tested.
