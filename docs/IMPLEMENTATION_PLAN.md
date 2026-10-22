# Native implementation plan

The supplied build specification replaces the earlier browser prototype as the product definition. The existing prototype remains available for reference; it is not the native app and will not be wrapped in a web view.

1. Foundation: iOS 17+ SwiftUI, five tabs, dark design tokens, SwiftData V1 models, editable profile, isolated demo store, first-run permissions.
2. Daily workflow: deterministic food-item totals; manual/edit/duplicate/favorite meals; date selection; weight entry; local persistence and export/deletion.
3. Health: read only steps, body mass, workouts, energy, distance; foreground aggregate queries and anchored workout/weight reconciliation; observer refresh; source metadata. No direct Lyfta API.
4. Intelligence: minimal authenticated Node proxy, provider-independent client protocol, structured photo/text estimates, editable confirmation, barcode lookup, controlled assistant tools and confirmed write proposals.
5. Analytics: native Charts, observed-day weekly/monthly summaries, weight averages and comparisons, missing-data labels.
6. Quality: deterministic core tests, proxy integration tests, native persistence tests; document unverified device capabilities and precise installation/signing steps.

## Repository structure

- `ios/Momentum.xcodeproj`: native iPhone app and native tests
- `ios/Momentum`: SwiftUI screens, SwiftData models, HealthKit, camera, AI, reminders
- `Core`: dependency-free Swift package for deterministic calculations and tests
- `backend`: authenticated AI proxy, food lookup, and integration tests
- `docs`: architecture, privacy, device QA and setup limitations
- Root web files: earlier local prototype, separate from the iPhone app

## Validation limits

The cloud machine is Linux with Node 24, and has no Swift compiler, Xcode, Apple SDK, signing or iPhone. Execute proxy tests here; ship actual Swift tests and project for Xcode validation. Do not claim iOS compilation, simulator, HealthKit or physical-device behavior was tested here.
