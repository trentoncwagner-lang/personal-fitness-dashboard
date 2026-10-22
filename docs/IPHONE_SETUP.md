# Running on your own iPhone

No public App Store release is required. **A Mac running Xcode and a real iPhone are required for native/device validation.** This Linux cloud machine cannot sign or install an iPhone app.

1. Transfer the repository changes to your Mac (push to GitHub once reviewed, or transfer the source directory). Open `ios/Momentum.xcodeproj`, not the legacy web project.
2. Install the current stable Xcode with its iOS SDK. The app's deployment target is iOS 17.0. The project has no third-party iOS package downloads; the calculation source under `Core/Sources/FitnessCore` compiles directly with the app. Keep the entire repository directory together.
3. Select the Momentum target → Signing & Capabilities. Choose your Apple developer team and a unique bundle identifier. Do the same for the test target if running signed tests. Confirm **HealthKit** and **HealthKit Background Delivery** are supported/provisioned for that team. Team eligibility may require Apple Developer Program membership; let Xcode's signing diagnostics establish that. Do not remove Health entitlements and claim Health integration is validated.
4. Select an installed iPhone simulator first; Product → Test compiles and runs logic, persistence and reconciliation tests. Health behavior in the simulator does not establish physical-device integration. Simulator camera/scanner support differs from a phone.
5. Connect the iPhone, trust the Mac, enable Developer Mode if iOS requests it, select the device as the run destination and run. Resolve signing/provisioning with your team. Personal installation certificates/profiles can expire and require reinstalling from Xcode.
6. Complete onboarding. For manual validation, skip Health and log a manual meal and weight. Close/reopen the app and verify persistence and deterministic totals. Then explore the isolated demo.
7. Connect Health via the in-app flow. In Apple Health, review Momentum's read access for steps, body mass, workouts, active energy and walking/running distance. Partial access is supported. HealthKit does not tell the app which reads you declined.
8. In Lyfta, enable its Apple Health workout export. Confirm a strength session exists in Apple Health, then open/refresh Momentum. Verify source label, time, duration and reported energy against the original. Detailed exercises may not be included. Source timing and OS background scheduling can delay display.
9. Follow `backend/README.md` for a private HTTPS proxy. In Momentum Settings, enable AI, enter its base URL and private access token, Save. Only the proxy stores the OpenAI API key. Start with a text estimate; then pick/take a photo, explicitly Analyze, correct portions and Confirm. Unconfigured/offline AI should not block manual meals.
10. Follow `docs/QA.md` before relying on this daily. Back up your data using Settings → Export. No import/restore UI exists yet.

Build from command line after selecting the installed Xcode with `xcode-select`:

```sh
xcodebuild -list -project ios/Momentum.xcodeproj
xcrun simctl list devices available
swift test --package-path Core --jobs 4
xcodebuild test -project ios/Momentum.xcodeproj -scheme Momentum \
  -destination 'platform=iOS Simulator,id=<available simulator UUID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

The shared scheme includes app/native tests and the core package tests. If you add/remove Swift files, regenerate with `python3 scripts/generate_xcode_project.py`. Project-level signing edits should be made after generation; do not regenerate over your own Xcode project edits without preserving them.
