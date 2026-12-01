# Phase 2 Fleet and Workforce — implementation record

Branch: `feature/phase-2-fleet-workforce`
Pull request: [#56](https://github.com/UphyRaop/idle-delivery-manager/pull/56)
Baseline audited: `fc664bbd3f6e7c051c081279e353a0362f7131af` (production/PR #55).

## Architecture and compatibility

- `IDMFleetEconomyConfig` owns versioned shared balancing assumptions; currency is integer sen. Vehicle purchase, fuel, toll and parking assumptions are simulated estimates, not current quotations.
- `IDMFleetWorkforceService` owns partner/employee records, company vehicles, candidates, campaigns, compensation, recurring costs, maintenance, training, availability, performance and workforce accounting. Existing map riders are kept as the route adapter and linked by stable rider ID.
- Workforce data is stored in a separate versioned `fleet_workforce` save section. Migration is additive and idempotent. Legacy riders become independent partners; migration does not fabricate company vehicles, debt or historic dates. Existing save paths and the three manual slots/autosave remain unchanged.
- Simulation events use persisted simulation-time boundaries and idempotent journal IDs. Ledger values use integer sen and timestamped entries. Schema 1 journal times are retained as game-start/unknown-era timestamps rather than fabricated dates.
- Map, routing, cameras, simulation speeds and the four primary navigation tabs are unchanged.

## Stage status

- [x] 0 — audit, local baseline, Phase 2 branch.
- [x] 1 — shared workforce/vehicle models, save migration, ledger/config foundation.
- [x] 2 — employee and partner hiring, candidate screening, open campaigns, campaign cancellation/refund.
- [x] 3 — cash/used/financed/leased company vehicles, assignments, resale, lease expiry and financing obligations.
- [x] 4 — partner share/allowances, incentives, payroll accrual, payout schedules and settlement history.
- [x] 5 — mileage fuel, simulated toll/parking, recurring costs, depreciation, financing and three reconciled financial statements with periods and journal pagination.
- [x] 6 — condition wear, service/repair, workshop downtime, partner-paid maintenance, breakdown interruption, cargo preservation and replacement routing.
- [x] 7 — completion/on-time/rating/reliability/utilization metrics, training, bounded experience, coaching, warning, improvement plans, retention alerts and persisted performance snapshots.
- [x] 8 — balanced partner participation, employee shifts including overnight shifts, breaks and attendance. The explicitly excluded fatigue, overtime, leave and roster-optimization systems were not added.
- [x] 9 — seven Operations sections, candidate/worker/vehicle/performance pagination, controls, maintenance/recovery, compensation actions, retention view and connected Finance views.
- [x] 10 — full automated regression, responsive browser review, financial reconciliation, migration coverage, fleet scaling benchmark and local Web smoke complete.
- [ ] 11 — consolidated PR validation, merge, Pages deployment and production smoke verification.

## Accounting decisions

- Independent partner transactions collect gross customer payment, recognize only platform commission as platform revenue, and accrue partner payables. Partner-paid fuel, toll, parking and personal vehicle maintenance are shown as partner economics, not platform costs.
- Employee-operated bookings recognize gross revenue and company fuel/toll/parking costs. Salary and employer contributions accrue to payables and settle on the configured payroll cadence.
- Company vehicle purchases are assets; finance principal is a liability; principal repayment is financing cash flow; interest is expense; depreciation is non-cash. Leased vehicles do not become owned assets; deposits remain assets and are refunded at lease expiry. Expired vehicles become unavailable.
- Recruitment budget is reserved as prepaid advertising; each candidate generation recognizes actual simulated advertising spend. Cancelling an active campaign returns its unused reserve. Schema 1 active campaign balances are reclassified to prepaid expense during migration without changing cash.
- Campaign budget is RM250, candidate generation uses RM50 increments (both configurable/arcade balancing assumptions in the service logic).
- Financial presentation derives from the same timestamped journal. Period cash flow reconciles opening cash + movement = closing cash. Balance sheet includes prepaid recruitment and lease deposits in assets.

## Current local evidence

- Baseline tests before implementation: `tests/run_tests.gd` — 45 passed, 0 failed.
- Automated Godot, Node, shell and Python checks: 2,130 assertions passed across 32 suites, 0 failed in the final split run. The route integration test was made deterministic and then passed twice (27/27 each), covering actual delivery, vehicle breakdown, saved partial-road recovery and one-time settlement.
- Workforce: 98 passed; finance periods: 10; performance scale: 4; fleet UI: 171; navigation: 285; booking UI: 89; routing: 22; route simulation: 29; camera: 9; company creation: 20; main menu: 98; save management: 52. Map/route/safe-area UI and bridge suites also passed.
- Performance benchmark: indexed workforce summary update at 10/100/500/1,000 workers measured 0.25/1.41/8.06/24.72 ms; serialized workforce state measured 6.8/53.5/262.0/522.7 KB. These are local headless measurements, not mobile frame-time claims.
- Godot 4.5.1 Web export and loading-shell (9), viewport-sync (27), build-identity/cache-busting (20) and branding (7) checks passed.
- Chromium smoke at 390×844, 430×932 and 1366×768 returned HTTP 200, exact viewport-sized canvas/map containers, no document overflow and no page or console errors. Screenshots: [company setup](screenshots/company-setup-390x844.png), [map](screenshots/map-390x844.png), [Operations overview](screenshots/operations-overview-390x844.png), [Operations workforce](screenshots/operations-workforce-390x844.png), [Finance overview](screenshots/finance-overview-390x844.png), [Finance statements](screenshots/finance-statements-390x844.png).
- Screenshots were visually inspected at the mobile layout. Physical iPhone Safari, standalone Home Screen and WebKit are not verified.

## Remaining verification / limitations

- The end-to-end route integration test uses a fixed test seed and controlled vehicle state for repeatability. Its successful-delivery and forced breakdown/recovery journeys both passed in repeated runs.
- Offer accept/reject is simulation-resolved immediately with persisted outcomes; there is no player-facing timed acceptance countdown/timeout window.
- Toll and parking values are simplified, configurable per-km/per-stop estimates; no live toll or parking data provider is used.
- Full Phase 2 gameplay has not been physically tested on iPhone Safari. Chromium viewport emulation does not substitute for that device test.
- Headless Godot UI tests emit RID/ObjectDB cleanup warnings at process shutdown despite passing assertions; the warnings appear in isolated headless tests as well. No browser runtime exception was observed.
