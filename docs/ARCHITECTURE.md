# Architecture

```mermaid
flowchart TD
    UI[Native SwiftUI: Today / Nutrition / Progress / Activity / Assistant]
    DB[(SwiftData V1: private local records + JPEGs)]
    CORE[FitnessCore: deterministic nutrients / portions / local days / weight averages]
    HK[HealthKit reader + anchored reconciliation]
    HEALTH[Apple Health: steps / weight / workouts / active energy / distance]
    LYFTA[Lyfta writes workout summaries to Health]
    REVIEW[Editable meal review / separate write confirmation]
    CLIENT[URLSession + Keychain proxy access token]
    PROXY[Private authenticated Node service behind HTTPS]
    AI[OpenAI Responses: vision / Structured Outputs / function tools]
    FOOD[Open Food Facts: unverified product labels]
    UI --> DB
    UI --> CORE
    UI --> HK
    HK --> HEALTH
    LYFTA --> HEALTH
    UI --> CLIENT
    CLIENT --> PROXY
    PROXY --> AI
    PROXY --> FOOD
    CLIENT --> REVIEW
    REVIEW --> DB
```

The Swift package has no Apple-only dependencies and can be tested on any supported Swift toolchain. The iPhone app compiles the same `Core/Sources/FitnessCore` files directly into its app target. This keeps their architecture and SDK identical to the app and avoids a separately compiled package module. The standalone package remains available for independent core tests. The iOS target uses SwiftUI, SwiftData, Charts, HealthKit, PhotosUI, UIKit camera capture, VisionKit barcode recognition, AVFoundation permissions, Network connectivity, UserNotifications, Security Keychain and URLSession. No third-party iOS libraries are required. The backend requires Node 20+, uses built-in HTTP/fetch/crypto, and has no runtime npm dependencies.

## Source of truth

Each food stores nutrients per reference serving plus a portion multiplier. Meal and day totals are reductions of stored food values. Calories from a food label are not replaced by macro-derived energy. Remaining targets may be negative. Exercise energy never increases the nutrition target. A day without meals is `nil`, not an assumed zero. Recorded-day averages may still be incomplete and are labeled with their denominator. Weight averages first average measurements within each observed day, then average the observed days.

All date filtering uses `Calendar.current` and the current local time zone. UTC instants are stored and exported. Changing the device zone changes which local day contains a timestamp. The profile captures a timezone label when saved; it does not pin historical day calculations to that label. Day-level Health aggregates are refreshed for the latest 90 days to reflect source edits and local boundaries.

## Persistence and migration

SwiftData uses `MomentumSchemaV1` and `MomentumMigrationPlan`, with CloudKit explicitly disabled. New releases must add a versioned schema and migration stage before changing persisted fields. Persistent storage failures preserve the store rather than silently resetting it. Meals own their food items with cascade deletion; photographs use external storage. Saved corrections, source and uncertainty are retained in items and notes. Editing reuses food IDs; duplicates use fresh IDs. A draft UUID and disabled in-flight Save prevent duplicate submissions.

Workout and weight sample UUIDs have unique constraints. Anchors are archived with secure coding, and committed with the corresponding imported samples. `HealthReconciler` applies value snapshots and explicit deletion UUIDs. Empty anchored results are not deletion instructions. Manual weight records have independent keys. Source revisions retain local workout notes. Stopping Health increments a generation counter so an in-flight query cannot repopulate a just-deleted local store.

## Sync lifecycle

Foreground open and manual refresh run aggregate HealthKit statistics for steps/energy/distance and anchored queries for all readable workout/weight changes. Observer queries request hourly background delivery with the HealthKit entitlement. Background wake timing and permissions are controlled by iOS; continuous or instant sync is not promised. Individual read authorization cannot be inferred from an empty result. Lyfta is identified from the stored source name/bundle, not through a Lyfta API. Detailed exercise records are not fabricated.

## AI boundary

`NutritionAIProvider` separates the native UI from `AIClient`. Only the proxy knows the OpenAI key. Photo analysis requires an explicit tap; images are resized and rendered into JPEG to remove original EXIF metadata. A strict JSON schema describes item estimates, confidence, assumptions and clarification. Both backend and native client validate food values before review. Results cannot silently replace existing meals.

The assistant advertises explicit read tools and proposal-only write tools. For each Send, the client shares selected-day totals, meal names/IDs, goals, latest weight and selected activity summaries; a separate toggle authorizes the last 30 days. No full Health history or photos are included. Unshared data returns an explicit gap. Read tools return the shared scope (including its dates) and never fetch an external user's database. The backend tool loop is bounded. Native sheets or alerts are the only persistence authority for proposed meals, edits, deletions and goals. The `saveConfirmedMeal` model tool explicitly returns `saved: false`; an AI claim cannot substitute for a UI confirmation.

The backend is stateless and does not retain photos, conversations or health records. `store:false` is passed to OpenAI; this does not override the provider's contractual abuse-monitoring/retention rules. Authentication uses a private bearer token, timing-safe comparison, request size limits, per-address rate limiting, an active-request cap and provider timeouts. It is a single-person service: use an HTTPS reverse proxy, restrict access and set spending controls. No arbitrary URL fetching or scripting tools exist. Labels/images/tool output are treated as untrusted data.

## Demo isolation

Demo uses a separate in-memory `ModelContainer`, a fixed October 21, 2026 date and visible DEMO labels. It never runs Health syncing or changes the persistent user's profile. Sample food figures are illustrative estimates chosen to reproduce the specification's working total; they are not official nutrition claims. Exiting drops the demo store.
