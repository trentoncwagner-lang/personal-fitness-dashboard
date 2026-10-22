# Delivery status and incomplete work

## Implemented source (native compilation still required)

- Native five-tab SwiftUI app, dark palette, semantic Dynamic Type typography, accessible controls, VoiceOver labels, no motion-heavy visual effects.
- SwiftData V1 models/migration plan, local food/meal/weight/workout/chat/settings persistence, external JPEG storage, profile defaults, isolated in-memory demo.
- Deterministic item/portion totals, negative remaining targets, local calendar days, observed-day averages and weight unit conversion.
- Manual multi-food entry, date/category/portion edits, delete, duplicate, favorites, copy yesterday's breakfast; review before AI save; duplicate draft prevention.
- Manual dated weight, source/history, rolling average and range charts (7/30/90/365/all/custom), weekly/monthly reports and comparisons, local data export/deletion.
- Foreground HealthKit refresh, aggregated steps/energy/distance for 90 days, archived anchors, workout/weight reconciliation, source metadata, observer/background-delivery requests, notes retained on workout revisions.
- Photo picker/camera and native barcode scanner with manual fallbacks; secure URLSession client; backend Structured Outputs and explicit assistant functions; native confirmation for proposed writes.
- Configurable opt-in local reminders, offline notice, no network needed for manual records/reports.
- Backend authentication/limits, mock-provider HTTP tests; Swift core/native fixture tests and CI workflow.

## External prerequisites and unverified acceptance

1. **Xcode build and all Swift tests are unrun.** The current machine is Debian Linux with no Swift/Xcode/Apple SDK. Swift grammar and project metadata checks are not compilation, UI tests or SDK/API validation. Compile/test on a Mac and address any SDK/type-checking/signing issues before use.
2. **Physical-iPhone HealthKit/Lyfta acceptance is unrun.** Requires appropriate team entitlements, user authorization, readable records, Lyfta writing them to Health, and foreground/background/device testing. No direct Lyfta connection exists.
3. **OpenAI live photo/text/chat is unrun.** `FITNESS_AI_API_KEY` and a real private backend token are not configured. Deploy a private HTTPS service with protected secrets, enter its URL/token on the phone, and test real output. Provider tests here use fixtures only.
4. **Live barcode database access is unverified.** The cloud check returned DNS `EAI_AGAIN`. Fixture-based lookup passes. Cloud draft domain additions are configuration only until applied/published; a deployed backend needs outbound HTTPS to Open Food Facts and OpenAI.
5. Camera/scanner, notification permissions/delivery, VoiceOver, larger Dynamic Type, reduced motion, export sharing and persistent-store protection need physical/simulator QA. UI controls are implemented, but no UI automation or device interaction ran here.
6. There is no deployed backend, public preview, signed IPA, TestFlight release or App Store listing. Files are local changes until explicitly committed/pushed. Saving an environment draft does not publish the app or run CI.

## Deliberate limitations / follow-up work

- Official restaurant nutrition search/provider integration is not implemented. Search food provides an explicitly labeled AI estimate or manual entry; it does not pretend to be official menu data.
- No restore/import UI, Health write-back, exercise-set imports, direct Lyfta API, cloud sync, accounts or social features.
- Step/energy/distance backfill is limited to 90 days. Older data displays unavailable, not zero. Workout/weight anchored imports cover all readable history.
- Recorded nutrition days can be partial; no end-of-day completeness marker. Reports label this limitation and do not use missing days as zeros.
- Assistant history stays local by default. An explicit toggle can share up to eight previous messages (4,000 characters each) for follow-ups. There is no automatic full transcript upload or provider-side persistent session.
- Weekly practical suggestions are deterministic local observations. The assistant may explain trends via shared tools, but there is no background AI-generated report or automated goal adjustment.
- Export is a full private snapshot but not an automated backup/restore system. Photo exports are built in memory; very large long-lived libraries should be tested and changed to streaming export if necessary.
- V1 migration structure is present; no invented migration from a nonexistent older native release.
- No independent penetration/security audit or full iOS accessibility audit has been performed. Review the privacy manifest/disclosures against actual deployed provider retention before distribution.
