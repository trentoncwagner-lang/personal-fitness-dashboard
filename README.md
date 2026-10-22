# Momentum — private iPhone fitness & nutrition tracker

A native SwiftUI application for lean muscle gain: food logging, daily calorie/macronutrient totals, weight trends, Apple Health activity, Lyfta workout summaries, and a private AI assistant. The supplied native-iPhone build specification is the product definition. The earlier browser prototype is isolated under `legacy-web/`; it is not the iPhone application.

**Status:** native source and Xcode project created; backend tests and structural/syntax checks passed on Linux. **Not yet compiled with Xcode or tested on an iPhone.** Photo AI, live barcode lookup and live AI answers require a configured HTTPS service. Do not treat this source delivery as a verified daily-use iPhone release.

## Start here

1. On a Mac, install the current stable Xcode and iOS SDK.
2. Open [`ios/Momentum.xcodeproj`](ios/Momentum.xcodeproj).
3. Select the **Momentum** scheme and an iPhone simulator. Run **Product → Test** to compile and run the included tests, then **Product → Run**.
4. Follow onboarding, review the editable 135 → 150 lb working baseline and 2,700 kcal / 140 g protein / 350 g carbs / 80 g fat targets. Skip Health and AI to use manual nutrition and weight logging first.
5. Use Settings → **Explore isolated demo** for the visibly labeled October 21, 2026 sample dashboard. Demo never touches your real Health history.
6. For real activity, connect a physical iPhone and follow [personal iPhone setup](docs/IPHONE_SETUP.md). HealthKit and Lyfta acceptance requires that device.
7. For photos, conversational food estimates and AI questions, deploy the private proxy using [backend setup](backend/README.md), then enter its HTTPS URL and private access token in the app's Settings. The OpenAI key stays on the backend.

## Your daily workflow

- **Morning:** Today shows the latest dated weight, steps, recorded activity and remaining nutrition targets. Quick add → Scan food opens camera/library capture; Analyze produces an editable meal draft. Confirm to save. Without AI, use manual food entry or a favorite.
- **After the gym:** Lyfta must first write a workout to Apple Health. On opening/refreshing Momentum, readable HealthKit changes are imported by sample UUID, including the source label, duration and reported energy. iOS controls background timing. No direct Lyfta API or invented exercise details.
- **During the day:** add manual meals, AI descriptions/photos, or favorites; duplicate a prior meal or copy yesterday's breakfast. Food items and portion multipliers determine totals. Remaining macros can go negative; exercise calories stay separate.
- **Evening:** Assistant → ask for dinner ideas. Send shares selected-day records and goals; optionally enable the 30-day scope for trend questions. Every proposed write is reviewed separately.
- **Weekly:** Progress includes calorie/macro charts, workouts, observed steps, weight readings/rolling averages and a written weekly review, with recorded-day counts and missing-data labels. Month comparison is available below it.

## Layout

| Directory | Purpose |
|---|---|
| `ios/Momentum` | Five native tabs, SwiftData, HealthKit, camera, AI client, settings, reminders |
| `ios/Momentum.xcodeproj` | App/test targets, shared scheme, directly compiled shared core source |
| `Core` | Deterministic nutrition/day-boundary/weight logic and Swift tests |
| `backend` | Authenticated stateless AI proxy, Structured Outputs, controlled tools, barcode lookup |
| `ios/MomentumTests` | Native persistence, export/deletion, isolated demo, Health import fixtures |
| `docs` | Architecture, permissions, device setup, QA and incomplete work |
| `legacy-web` | Earlier browser prototype; separate and not used by iOS |

## Validation

```sh
# Linux or Mac, Node 20+ and Python 3
npm ci --prefix backend
npm test --prefix backend
python3 scripts/validate_project.py

# Mac / supported Swift toolchain
swift test --package-path Core --jobs 4
xcodebuild test -project ios/Momentum.xcodeproj -scheme Momentum \
  -destination 'platform=iOS Simulator,name=<an installed iPhone simulator>' \
  CODE_SIGNING_ALLOWED=NO
```

The checked-in GitHub workflow runs proxy tests and iOS simulator tests **after the changes are pushed**. It has not been executed from this session. [Validation status and device checklist](docs/QA.md) distinguishes executed checks from unrun native tests.

No third-party iOS dependencies or backend npm runtime packages. Native persistence is offline-first. Exports include private photos and health records; store securely. Import/restore and official restaurant lookup are not implemented. Read the [architecture](docs/ARCHITECTURE.md), [privacy](docs/PRIVACY.md), and [remaining work](docs/STATUS.md) before deployment.
