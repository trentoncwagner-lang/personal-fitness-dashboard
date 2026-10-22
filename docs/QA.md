# QA evidence and release gate

## Executed in this session

Machine: Debian 13 Linux, Node v24.19.0 / npm 11.9.0, Python 3. No Swift, Xcode, Apple SDK, simulator, signing or physical iPhone was available.

- `npm ci --prefix backend`: passed, no runtime npm packages.
- `npm test --prefix backend`: **17 passed, 0 failed, 0 skipped**. Tests run actual HTTP requests to ephemeral loopback servers and mock only external OpenAI/Open Food Facts responses. Coverage: authentication, structured estimate validation, malformed images/output, provider errors, barcode missing/provenance behavior, deterministic tool reads, missing scope, proposal-only writes, native-only save confirmation, unshared-ID rejection, prototype-property tool rejection and invalid goal changes and opt-in bounded conversation role validation.
- `python3 scripts/validate_project.py`: passed. Checks Swift references, object references, local package path, plist/entitlement/privacy XML and scheme XML. **Not an SDK build.**
- All Swift sources were parsed with tree-sitter-swift 0.7.4: no grammar errors. This is syntax analysis only; it cannot establish Swift type-checking, Apple API availability, actor correctness or SwiftUI runtime behavior.
- The generated `.pbxproj` was parsed with the independent Python `pbxproj` parser. No Apple build tools were invoked.
- Live Open Food Facts check: failed DNS resolution, `EAI_AGAIN`. Required destination is documented and added to the cloud configuration draft. A saved policy does not prove active connectivity.
- Required backend variable names were checked for presence only: `FITNESS_AI_API_KEY` and `FITNESS_BACKEND_TOKEN` were absent. No credential values were read or logged. Live OpenAI analysis/chat was not attempted.

## Authored but NOT executed here

Core tests (8 cases): per-serving multipliers/label energy, negative remaining targets, absent-day averages, local-day boundaries/timezone changes, edit/delete recalculation, weight conversions/observed-day averages, invalid foods and weight rate/span requirements.

Native tests (6 cases): persistent store reopen/cascade deletion, demo isolation/full export and deletion, invalid AI items, workout duplicate/revision/deletion fixtures with retained notes, and weight empty-result/duplicate/deletion behavior, and duplicate meal-confirmation retries versus explicit edits.

The GitHub workflow runs backend and Xcode simulator checks after these changes are pushed. It has not run from this session. There are no passing iOS UI automation or device results to report.

## Mac/simulator checklist — required before calling the native app ready

- Run `swift test --package-path Core --jobs 4` and Product → Test in the Momentum scheme; verify test counts and no missing sources.
- Launch all five tabs with empty data. Verify first-run goals, skip Health and complete onboarding without camera/notification permission prompts.
- Log a breakfast with two items and a 0.5 portion. Check totals, edit portion, duplicate, favorite/copy breakfast and delete. Force close/reopen and check all values.
- Verify no-meal days show gaps, exceeded targets have negative remaining values, and exercise energy never changes food totals/targets.
- Test around local midnight, DST changes and device timezone changes. Confirm the same UTC instant is assigned to the appropriate current local day and weekly denominators exclude absent days.
- Log weights on multiple dates in both units; inspect sources and stale dates, averages, rate thresholds and date filters.
- Change settings, cancel edits (no changes), save edits (changes persist), approve/cancel assistant target changes.
- Toggle each notification preference; grant/decline permissions and verify no reminder is silently presented as scheduled after denial.
- Enable/disable network; manual meals/reports should work offline while failed AI requests leave no saved meal.
- Export data including photos, inspect backup completeness privately, delete all data and verify local deletion without removing Apple Health originals.
- Explore demo, edit it and exit. Confirm no real records changed and no Health requests occurred.
- Use VoiceOver, large accessibility text, Reduce Motion and small iPhone sizes. Fix any clipped controls and labels before use.

## Physical-iPhone integration checklist — required for HealthKit/Lyfta acceptance

- Verify signing/team supports HealthKit/background delivery; install and run on the intended iOS version.
- No permissions, partial permissions and all permissions: nutrition remains usable; missing Health values are never filled with demo numbers or assumed zeros.
- Compare aggregate steps/energy/distance and measurement timestamps to Health with overlapping device sources.
- Log a Lyfta workout, confirm it exists in Health, foreground-refresh. Match source, start/end, 51m12s-style duration and optional reported kcal. No fabricated sets/reps.
- Refresh twice without duplicates. Revise/delete a Health workout or weight; refresh and verify local reconciliation. Check local workout notes survive revisions.
- Background/foreground changes over multiple hours/days: observe permitted refresh behavior without claiming continuous sync.
- Stop Health and delete all local data during an in-flight refresh; verify query completion cannot repopulate the deleted store.
- Camera denial, selected photo, camera capture, photo metadata stripping, barcode scanning on supported hardware, unknown product fallback.

## Live AI acceptance — requires a secured HTTPS service and user credentials

- Authenticated `/health` succeeds; invalid token fails. Missing/expired provider credentials fail without data loss or logged secrets.
- Text meal and actual photo analysis return validated editable items, assumptions/confidence; clarify portions when needed. Adjust and explicitly confirm; relaunch to verify persistence.
- Barcode live response is labeled crowdsourced, uses 100 g reference serving and allows multiplier adjustment.
- Ask current calorie/protein remaining and compare to deterministic local values. Ask a date outside shared scope; expect an honest data gap. Enable 30-day scope and compare logged ranges.
- Ask for dinner suggestions and a meal draft. Verify no food is logged until review. Attempt prompt injection in food text/image labels; no automatic write or deletion may occur.
- Propose meal update/deletion and target changes; cancel then confirm. Confirm only explicitly authorized local IDs can change. Provider/network timeout/retry must not duplicate entries.

## Simulator module compatibility repair

A user-reported Xcode build failed because the separately built `FitnessCore.swiftmodule` was incompatible with the selected simulator target; Clean Build Folder did not resolve it. The app now compiles the shared calculation source directly in its own Sources build phase, with no FitnessCore package/module import. The standalone Swift package remains for independent tests. Xcode tests use the app's compiled types through `@testable import Momentum`; the validator checks source membership and guards against restoring stale package imports. This change was structurally validated on Linux; a simulator build still requires the user's Mac.

## SwiftUI report builders and Health observer isolation

The user's subsequent Xcode compile exposed missing result-builder annotations on `weeklyReport`, `monthlyReport`, and `weightHistory`. These helpers contain multiple sibling views and now explicitly use `@ViewBuilder`; the other view helpers were reviewed for the same pattern. The HealthKit observer no longer captures a non-Sendable `ModelContext` in its callback: the context is retained/accessed on the main-actor service, while the callback captures only the actor-isolated service and a generation number. Stopping observers clears that context and invalidates queued callbacks. Structural and Swift grammar checks pass on Linux; the user's Xcode build is required to verify these compiler fixes against the Apple SDK.
