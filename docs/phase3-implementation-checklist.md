# Phase 3 — Service Expansion

## Baseline and design decisions

- Audited baseline: `43502b688c44d08cc030eeb05e3ca0de2f7e5010` (main/production).
- Working branch: `feature/phase-3-service-expansion`.
- Existing unrelated open PR #3 is untouched.
- Reused the Phase 2 fleet/workforce service and sen-based ledger; Phase 3 adds a versioned service-management payload instead of another workforce or accounting store.
- Service IDs and balancing assumptions live in `scripts/services/service_expansion_config.gd`. Rates, investments, reputation thresholds, permits, vehicle capacity, categories, commitments, ride classes, pricing elasticity and booking limits are simulated game settings, not representations of official tariffs or legal requirements.
- Legacy active services without a Phase 3 permit record are grandfathered as simulated-valid during migration; migration does not charge activation fees.

## Approved component status

- [x] 3.1 Service registry, activation prerequisites, suspension/reactivation and service-specific lifecycle state.
- [x] 3.2 Parcel categories/capacity, Economy/Standard/Scheduled commitments, route tracking, proof, failure/retry and return-to-sender paths.
- [x] 3.3 Restaurant onboarding, bounded restaurant demand, prep-ready pickup and delivery service accounting.
- [x] 3.4 Passenger seats/classes, vehicle/permit checks, pickup and trip settlement.
- [x] 3.5 Merchant onboarding/contracts, recurring shipments, contract-rate snapshots, receivables, due dates and idempotent settlement.
- [x] 3.6 Express premium rates and shared-queue priority without interrupting active work.
- [x] 3.7 Central integer-sen quote policy, editable future pricing, price-sensitive bounded demand and quote snapshots.
- [x] 3.8 Unified dispatch eligibility, real-road nearest partner recommendations, partner acceptance/rejection and one active booking per worker.
- [x] 3.9 Ledger-backed service history, daily through yearly reports, actual operational rates and unavailable values as N/A.
- [x] 3.10 Adaptive Operations → Company pages for Services, Bookings, Pricing, Analytics and Merchants, plus Finance receivables integration.
- [x] Additive, idempotent save migration and state persistence.
- [x] Godot Web export and local browser smoke checks.
- [ ] Production deployment (pending PR review, merge and Pages workflow).

## Automated validation

- **Godot:** 1,430 assertions passed, 0 failed across Phase 3, company setup, save profiles, Phase 1/2 fleet/finance/UI, map/routing/camera, navigation, safe-area and gameplay integration suites. This includes the OSM road-router acceptance (22/0) and full road-dispatch, delivery, breakdown recovery and accounting integration (27/0).
- **Phase 3:** Service/analytics (55/0), finance (9/0), adaptive UI (61/0), five-service workflow (35/0), pricing (25/0), and company setup (20/0).
- **Other regressions:** Fleet/workforce (102/0), financial periods (10/0), performance scale (4/0), fleet UI (193/0), save management (52/0), save profiles (12/0), HUD (57/0), navigation (285/0), bookings (89/0), speed (57/0), map controls (117/0), safe-area (4/0), routes (29/0), camera (9/0), main menu (98/0), dense UI (13/0), base harness (45/0).
- **Browser source checks:** 889 assertions passed, 0 failed across map attribution/overlay/order/color/visibility, vehicle tracking, viewport, loading shell, asset identity and branding checks.
- **Service aggregation:** 5,000 completed records aggregated in 37 ms on this local headless environment; not a browser or physical-device performance guarantee.
- **Fleet performance baseline:** existing benchmark reports 10/100/500/1,000 workers with 0.12/1.05/4.55/12.01 ms summary/index updates and serialized save sizes of 6.8/53.5/262.0/522.7 KB.
- **Web export:** Godot 4.5.1 Web release export succeeded. Build contains versioned 37 MB WASM and 7.5 MB PCK.

## Browser and visual QA

Chromium with SwiftShader/WebGL2 loaded the actual Godot Web export. At 360×640, 375×667, 390×844, 393×852, 430×932, 768×1024, 1366×768 and 1920×1080, the canvas matched the CSS viewport and document scroll dimensions matched the viewport (no page overflow). The browser logged no application errors and no failed non-map requests in the smoke run.

Screenshots, inspected at 390×844, cover:

- [Main menu](chromium-menu-390x844.png)
- [Company creation](web-newgame-final-390x844.png)
- [Map](web-map-final-390x844.png)
- [Operations overview](web-operations-final-390x844.png)
- [Company services](web-company-services-final-390x844.png)
- [Waiting bookings and dispatch actions](waiting-bookings-390x844.png)
- [Finance overview with merchant receivables](web-finance-final-390x844.png)

Responsive map captures for all eight sizes are in this directory (`map-<width>x<height>.png`). The map, Operations, Company services and Finance pages were visually inspected. The booking list displays live booking identifiers, service, status, fare, distance, ETA, nearest-partner suggestion and dispatch controls.

## Known scope limits

- Malaysia demand/localities and OSM routes reuse the existing KL/Selangor map data; no new paid or live market, weather, traffic, licensing, pricing or routing API was added.
- Service activation permits and market-reference rates are simulated, not current legal guidance or official company tariffs.
- Analytics use recorded completed booking transactions and saved operational history, bounded to 5,000 completed records and 20,000 booking outcomes. There are no custom date ranges, exports, market forecasts or automated recommendations, per approved scope.
- Service heat maps, real-world demand estimates and city/state expansion were not introduced; they were outside this Phase 3 selection.
- Headless Godot test cleanup emits non-fatal renderer/object leak warnings after several UI tests; all test assertions and process exit codes passed.
- Chromium mobile emulation is not physical Safari/Home Screen testing. No physical iPhone test was performed in this environment.
