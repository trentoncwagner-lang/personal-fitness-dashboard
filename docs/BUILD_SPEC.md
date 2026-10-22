# BUILD SPECIFICATION: PERSONAL AI FITNESS & NUTRITION TRACKER

## 1. Your role

Act as a senior iOS software engineer, SwiftUI interface designer, Apple HealthKit integration engineer, AI application architect, and technical product lead.

Build a functional, private, native iPhone fitness application.

This is a real software development project, not a concept-only mockup.

Plan the implementation, create the actual project files, develop working features, test the logic, and document the setup process.

Prioritize working functionality, clean architecture, accurate calculations, privacy, and ease of daily use.

Do not build a Google Sheets tracker or a website wrapped inside an iPhone application.

Use native iOS technologies.

## 2. Product vision

Create a personal AI-powered fitness dashboard focused on muscle growth, nutrition consistency, workout tracking, and body weight progression.

The primary experience should take seconds rather than minutes.

The user should open the application and immediately understand:

- How many calories they have eaten today.
- How much protein, carbohydrates, and fat they have consumed.
- How much of each macro target remains.
- Whether they completed a workout today.
- Their current Apple Health step count.
- Their latest recorded body weight.
- How their current week compares with previous weeks.
- Whether their habits are supporting their weight-gain goals.

The user should be able to photograph a meal or describe it conversationally, review the estimated nutrition, and save it to their daily log.

An integrated AI assistant should answer questions about logged nutrition, body weight history, fitness routines, and available Apple Health data.

The product should feel like a personalized fitness dashboard with conversational controls rather than a traditional calorie-counting application.

## 3. Product scope

This application is initially for a single person.

Do not build subscriptions, advertisements, public profiles, social feeds, leaderboards, payment processing, or unnecessary multi-user functionality.

Prioritize personal ownership of data and reliable operation.

The application must be usable on a real iPhone without publishing it publicly to the App Store.

Design the architecture so additional features are possible without requiring a complete rewrite.

## 4. Starting user profile and goals

Use the following editable starting configuration:

Current working body weight: 135 lbs
Target body weight: 150 lbs
Primary fitness goal: Lean muscle gain
Daily calorie target: 2,700 kcal
Daily protein target: 140 grams
Daily carbohydrate target: 350 grams
Daily fat target: 80 grams

Training routine: Approximately four strength-training sessions per week.

Training structure: Upper/lower split.

Use these figures as initial application settings, not permanent values.

Note that the calorie and macro targets are approximate and should be customizable independently. Their rounded energy contributions are not required to sum to exactly 2,700 kcal.

Provide settings for:

- Current weight
- Target weight
- Calorie target
- Protein target
- Carbohydrate target
- Fat target
- Preferred weight unit
- Weight-gain pace
- Daily nutrition reporting preferences
- Notification preferences
- Apple Health integration preferences

Initially assume the user wants to gain approximately 0.25 to 0.5 pounds per week, subject to adjustment using observed weight trends.

Never automatically change nutrition goals without showing the proposed change and obtaining confirmation.

## 5. Technology requirements

Preferred architecture:

Native application:
- Swift
- SwiftUI
- Current stable iOS SDK
- Xcode project
- iOS Charts using Apple's Charts framework
- SwiftData for persistent local storage
- HealthKit for authorized Apple Health data
- PhotosUI and AVFoundation where appropriate
- URLSession for network requests
- Swift Concurrency for asynchronous workflows

AI:
- OpenAI API
- Vision-capable model for meal photographs
- Structured Outputs for nutrition responses
- Tool/function calling for assistant access to application data
- Secure backend proxy for any production API requests

Keep AI provider configuration modular.

Do not hardcode API keys in the application, source files, or version control.

For the initial version, use an offline-first, local-data architecture.

If a backend is needed, create a minimal secure service specifically for AI requests. Avoid adding a large backend database unless a confirmed feature requires it.

Include a dependency and architecture diagram in the project documentation.

## 6. Application navigation

Create five primary destinations.

1. Today
2. Nutrition
3. Progress
4. Activity
5. AI Assistant

Use a native bottom tab bar.

Include a prominent quick-add action available from appropriate screens.

The primary quick-add menu should offer:

- Scan food
- Describe a meal
- Search food
- Scan a barcode
- Manual nutrition entry
- Log weight

Prioritize a small number of taps and avoid multi-screen forms for routine tasks.

## 7. Today dashboard

This is the primary screen.

Design it for the user to understand their status within three seconds.

Top section:
- Today's weekday and date
- Small profile or settings icon
- Last successful HealthKit refresh
- Brief personalized greeting

Primary nutrition card:
- Total calories eaten today
- Daily calorie target
- Calories remaining
- Large animated calorie progress indicator
- Clear distinction between eaten calories and exercise expenditure

Macro section:
- Protein consumed and target
- Carbohydrates consumed and target
- Fat consumed and target
- Individual progress bars
- Remaining grams for every macro

Use separate colors for the three macronutrients.

Meal section:
- Breakfast
- Lunch
- Dinner
- Snacks
- Quick-add button
- Meal thumbnails when available
- Calories and protein displayed beside each meal
- Ability to edit, duplicate, or delete entries

Activity section:
- Whether a workout is recorded today
- Workout type
- Workout start and end times
- Workout duration
- Reported workout calories
- Today's steps
- Relevant activity totals when available

Weight section:
- Most recent body weight
- Date of measurement
- Total progress toward goal
- Seven-day weight average when enough data exists
- Button to record a weight

Weekly section:
- Compact seven-day calorie graph
- Average protein intake
- Workout count
- Small link to detailed progress analytics

Handle the following states:

- No meals recorded
- Partial day
- Goals exceeded
- No HealthKit permission
- No workout
- No weight measurement
- Offline mode
- Sync in progress
- Data not yet available

Do not treat missing data as zero intake or zero activity.

## 8. Nutrition logging

Meal logging is the most important daily interaction.

Support six approaches:

A. Photo analysis

The user takes a photograph of a meal or selects one from the photo library.

Send the image through a secure AI request.

Return:
- Recognized food items
- Estimated portions
- Estimated calories
- Protein
- Carbohydrates
- Fat
- Assumptions
- Confidence indicators
- Estimated uncertainty range when useful

Display these results in an editable confirmation screen.

Do not immediately save unreviewed AI estimates.

The user must approve the meal entry.

B. Conversational logging

Example:
"I ate half of a bacon breakfast burrito, one banana, and a large apple."

Parse the description into separate food items.

Identify ambiguous portions.

Ask a short clarification only when the uncertainty meaningfully affects the result.

Allow the user to accept the estimate without excessive follow-up questions.

C. Restaurant lookup

Allow a user to enter a restaurant and menu item.

Prefer confirmed restaurant nutrition information when a supported and authorized source is available.

Label official menu data separately from AI estimates.

Do not invent official nutrition values or imply internet search succeeded when it did not.

D. Barcode scanning

Use the camera to read common food product barcodes.

Integrate a food-product database or an approved lookup service if available.

Distinguish verified product information from incomplete crowdsourced listings.

Provide a manual fallback for unidentified barcodes.

E. Manual entry

Allow direct entry of:
- Food name
- Serving size
- Calories
- Protein
- Carbs
- Fat
- Meal category
- Date and time

F. Saved meals

Allow repeated meals to be saved as favorites.

Support:
- Duplicate previous meal
- Copy yesterday's breakfast
- Save recurring meals
- Modify serving sizes
- Recalculate nutrition by portion multiplier

## 9. AI meal-analysis behavior

The AI should estimate food composition using available image evidence and accompanying descriptions.

It must not claim exact weight from a photograph alone.

Where reasonable, account for:
- Food dimensions
- Plate size
- Portion count
- Visible ingredients
- Cooking method
- Condiments
- Oil and sauce uncertainty
- Restaurant-specific context
- Partially consumed portions

Ask whether the image shows the original portion or the amount actually eaten when this is ambiguous.

The confirmation interface must display editable amounts.

Example:

Food: Roast beef sandwich
Portion eaten: 0.5 sandwich
Calories: 570 kcal
Protein: 30 g
Carbs: 44 g
Fat: 30 g
Source: Restaurant nutrition or estimate, as appropriate

Store the source, uncertainty, and user corrections.

Avoid reporting unsupported precision.

All meal totals must be computed from the saved food items rather than from a second AI-generated total.

AI must never overwrite saved meals silently.

## 10. Nutrition calculation engine

Use deterministic calculations for all stored data.

Daily calories = Sum of calories in saved food entries for the selected local calendar day.

Daily protein = Sum of protein across the same entries.

Daily carbs = Sum of carbohydrates.

Daily fat = Sum of fat.

Remaining calories = Calorie target minus calories consumed.

Remaining protein = Protein target minus protein consumed.

Use equivalent formulas for remaining carbs and fats.

Allow negative remaining values when the target has been exceeded.

Do not silently clamp them to zero.

For macro-derived calorie estimates:
- Protein: approximately 4 kcal per gram
- Carbohydrates: approximately 4 kcal per gram
- Fat: approximately 9 kcal per gram

Respect verified food-label calories when available. Rounding, fiber, and other factors may create differences.

Keep nutrition intake and exercise expenditure separate by default.

Do not automatically subtract exercise calories from food totals or increase calorie targets based on a single workout.

## 11. Apple Health integration

Automatic Apple Health access is a core requirement.

Use Apple's HealthKit framework.

Request only the specific read permissions needed for the features being implemented.

Start with:
- Step count
- Body mass
- Workouts
- Active energy burned
- Walking and running distance

Add other metrics only when a product feature requires them.

Provide a clear initial HealthKit permissions experience.

Support partial or unavailable permissions without blocking food logging.

When the app opens:
- Refresh relevant current-day metrics.
- Load today's workouts.
- Load the latest weight measurement.
- Reconcile modified or deleted HealthKit samples.
- Update the Today dashboard.

Where supported, use HealthKit observer queries and anchored queries to process changes.

Register for authorized background delivery where appropriate.

Do not promise instant or continuous background syncing. The operating system controls background execution.

Display a last-refreshed timestamp.

Provide a manual refresh action.

Never silently invent activity values.

Ensure local calendar-day boundaries and time-zone behavior are correct.

For steps and other cumulative activity metrics, use appropriate HealthKit aggregation queries and handle overlapping sources.

For weight, display the measurement date and mark older readings as stale rather than pretending they were recorded today.

## 12. Lyfta workout compatibility

The user logs gym workouts in Lyfta.

Lyfta workouts are visible in their existing Apple Health data as strength-training sessions.

Treat Apple Health as the initial interoperability source.

The application should query workouts stored in HealthKit and inspect their source information.

If the source identifies Lyfta, display:
- Lyfta source label
- Workout date
- Start time
- End time
- Workout duration
- Workout type
- Reported energy expenditure when available

Store the HealthKit workout identifier and source metadata for duplicate prevention.

Do not claim to have a direct Lyfta API integration.

Do not assume HealthKit contains each exercise, set, rep, or weight recorded inside Lyfta.

If those details are unavailable, display the workout summary and explain that detailed exercises were not provided by the source.

Allow optional manual workout notes.

Potential future feature:
Import a supported Lyfta export containing exercise names, sets, repetitions, and weights.

Do not implement speculative third-party scraping.

Workout imports must be idempotent.

Deleted or edited HealthKit workouts should be reconciled in local storage.

## 13. Weight tracking

Make body weight progression a central feature.

Provide:
- Manual weight logging
- Latest HealthKit weight
- Historical weight measurements
- Seven-day rolling average
- Weekly average comparisons
- Weight change since tracking began
- Progress toward the target
- Estimated rate of gain

Allow users to see measurements by:
- Seven days
- Thirty days
- Ninety days
- One year
- All time

Prefer weekly average body weight rather than interpreting single-day fluctuations as a lasting change.

Highlight missing weight data rather than interpolating it as if measured.

Do not duplicate imported HealthKit readings.

Keep manually recorded weight and HealthKit measurements distinguishable by source.

If the user manually records a weight, provide an optional explicit action to write it to Apple Health. Request write permission only if this feature is implemented.

## 14. Progress analytics

Build useful visual reports.

Daily analytics:
- Calorie intake
- Protein intake
- Carbs and fats
- Workouts
- Steps
- Body weight when measured

Weekly analytics:
- Average daily calories
- Average daily protein
- Days meeting calorie target
- Days meeting protein target
- Workout count
- Total training duration
- Step average
- Weight trend

Monthly analytics:
- Average calorie intake
- Protein consistency
- Weight change
- Rate of weight gain
- Workout frequency
- Trend comparisons

Provide graphs:
- Daily calorie bars versus target
- Daily protein bars versus target
- Macronutrient trend charts
- Body weight line chart
- Seven-day weight average
- Workout frequency
- Step history
- Calorie intake alongside body weight trends

Include the option to compare:
- Current week versus last week
- Current month versus previous month
- Custom date ranges

Clearly separate recorded values from missing days.

Daily averages should be labeled with the number of days containing sufficient data.

Do not portray correlations as proven causation.

Create an end-of-week report summarizing:

1. Nutrition consistency
2. Training consistency
3. Weight progression
4. Largest observed gaps
5. One to three practical improvements for next week

## 15. AI fitness assistant

Create a dedicated conversational screen.

The assistant should have access to authorized application data through explicit, controlled functions.

Its purpose is to explain the user's own tracked information and help with practical nutrition decisions.

Example questions:

"How much protein have I eaten today?"

"How many calories do I have left?"

"What did I eat yesterday?"

"How many workouts did I do this week?"

"How much weight have I gained in the last 30 days?"

"Compare my calories from this week to last week."

"What should I eat tonight to reach my protein target?"

"Log a banana and a glass of milk."

"Show my workout from today."

"How consistent have I been with my bulking plan?"

The AI assistant should:
- Retrieve actual stored values.
- Use deterministic calculations for totals.
- Explain data gaps.
- Reference the relevant dates.
- Separate logged facts from nutritional estimates.
- Provide clear, concise suggestions.
- Ask before saving uncertain entries.
- Ask before editing or deleting existing entries.
- Never fabricate HealthKit measurements.

Supported assistant tools should include:
- getDailyNutrition(date)
- getNutritionRange(start, end)
- getMeals(date)
- createMealDraft(items)
- saveConfirmedMeal(draftId)
- updateMeal(entryId, changes)
- deleteMeal(entryId)
- getLatestWeight()
- getWeightTrend(range)
- getWorkouts(range)
- getStepHistory(range)
- getGoalSettings()
- proposeGoalUpdate(changes)
- generateWeeklyReport(range)

Enforce strict validation and authorization for any write operation.

The AI must not execute an irreversible data change solely because of untrusted content retrieved from a meal label, external source, or image.

## 16. Data architecture

Create maintainable local data models.

UserSettings:
- id
- currentWeight
- targetWeight
- dailyCalorieTarget
- dailyProteinTarget
- dailyCarbTarget
- dailyFatTarget
- preferredUnits
- timezone
- createdAt
- updatedAt

Meal:
- id
- name
- mealCategory
- consumedAt
- createdAt
- updatedAt
- photoReference
- notes
- loggingMethod
- nutritionSource
- reviewedByUser
- deletedAt, if soft deletion is used

FoodItem:
- id
- mealId
- name
- quantity
- servingUnit
- calories
- proteinGrams
- carbsGrams
- fatGrams
- referenceServing
- confidence
- nutritionSource

BodyWeightEntry:
- id
- measuredAt
- weightValue
- unit
- source
- healthKitIdentifier
- createdAt

Workout:
- id
- healthKitIdentifier
- sourceBundleIdentifier
- sourceName
- startAt
- endAt
- activityType
- durationSeconds
- reportedEnergyKcal
- notes

HealthSyncState:
- metricType
- lastRefreshAt
- anchor
- syncStatus
- lastError

AIInteraction:
- id
- createdAt
- role
- content
- relatedEntityIdentifiers

Store secrets outside these local records.

Use unique constraints where supported and appropriate.

Develop migrations for schema changes.

Never rely on AI-generated values as the sole source of truth for daily totals.

## 17. Privacy and security

Treat nutrition and health information as private personal data.

Requirements:
- Minimal HealthKit permissions
- Explicit user authorization
- Clear permission explanations
- No advertising trackers
- No selling health information
- No unnecessary third-party analytics
- Secure local storage
- Secure network transport
- API secrets stored on a protected backend
- No health information included in debug logs
- Local data deletion
- Full data export
- Clear AI image-processing disclosures
- Ability to turn AI features off
- Ability to remove saved meal photographs

Do not transmit the complete HealthKit history to an AI provider by default.

Send only the minimum information necessary for a specific authorized request.

A meal photograph should be transmitted only after the user initiates analysis.

Prefer local-first operations for anything that does not require AI.

Implement graceful offline functionality.

## 18. Visual design system

Create a premium athletic interface.

Style:
- Dark mode
- High contrast
- Minimal visual clutter
- Sport-inspired typography
- Structured cards
- Sharp data visualization
- Smooth native animations
- Bold but readable statistics

Primary background: #0B0D12
Secondary background: #151922
Card background: #1C222D
Primary text: #F8FAFC
Secondary text: #9CA3AF
Main accent red: #EF4444
Secondary accent orange: #F97316
Protein indicator: #60A5FA
Carbohydrate indicator: #F59E0B
Fat indicator: #A78BFA
Positive progress indicator: #22C55E

Use red sparingly for selected actions and major highlights.

Use green primarily for successful progress states.

Do not use excessive neon glows, gradients, shadows, or glass effects.

Use native iOS font sizing and accessibility behavior.

Numbers are the most visually important elements on the dashboard.

Include:
- Compact date navigation
- Large daily calorie display
- Slim macro progress bars
- Rounded rectangular content cards
- Clear icons
- Minimal tab navigation
- Touch-friendly buttons
- Clean charts
- Subtle screen transitions

Design for common modern iPhone sizes.

Ensure adequate contrast, Dynamic Type support, VoiceOver labels, and Reduce Motion compatibility.

## 19. Notification system

Support optional local reminders.

Examples:
- Log a meal
- Record morning weight
- Check remaining protein
- Review weekly progress

Notifications must be opt-in and individually configurable.

Avoid guilt-based language.

Never imply missing food entries mean the user skipped meals.

Do not create a complicated engagement or gamification system.

## 20. Important first-run experience

On first launch:

Screen 1:
Short product introduction.

Screen 2:
Review starting weight and target weight.

Screen 3:
Review editable daily nutrition goals.

Screen 4:
Explain Apple Health integration.

Screen 5:
Request authorized HealthKit access.

Screen 6:
Display the initial dashboard.

The user should be able to skip HealthKit integration and begin manual nutrition logging.

Do not request camera, photo-library, and notification access before the relevant feature is used.

## 21. Example seed data

Include an optional demo-data mode for testing.

Use October 21, 2026 as an illustrative test day.

Nutrition entries:
- Half bacon breakfast burrito
- Half toasted roast beef and cheddar sandwich
- Large apple
- Zero-sugar energy drink
- Banana

Working estimated total:
1,110 kcal
45 g protein
137 g carbs
45 g fat

Example workout:
Strength training
Duration: 51 minutes, 12 seconds
Reported workout energy: 242 kcal
Source label: Lyfta

Example step count:
8,144 steps

Mark all example entries as demo data.

Never merge demo records into the user's real HealthKit history.

Do not use demonstration values when real synced metrics are absent.

## 22. Development phases

PHASE 1: Foundation
- Initialize the native Xcode project.
- Implement the design system.
- Build navigation.
- Create SwiftData models.
- Implement profile settings.
- Create seed data.
- Build the Today dashboard.

Acceptance:
The project runs with functional navigation and local demo data.

PHASE 2: Manual nutrition tracking
- Meal CRUD operations
- Manual food entry
- Favorites
- Serving adjustments
- Daily macro engine
- Historical daily totals

Acceptance:
Meals persist after restarting the application, and totals recalculate correctly.

PHASE 3: Apple Health and Lyfta
- HealthKit capability
- Permissions flow
- Steps
- Weight
- Workouts
- Workout source detection
- Refresh states
- Duplicate prevention
- Foreground syncing
- Supported background delivery

Acceptance:
Real HealthKit metrics display on a physical iPhone when permissions and data are available.

PHASE 4: Nutrition intelligence
- Photo picker and camera
- Secure AI service
- Food identification
- Structured nutrition output
- Editable meal confirmation
- Conversational logging
- Restaurant nutrition fallback
- Barcode lookup

Acceptance:
The user enters a meal via a photo or text, corrects estimates, and saves it successfully.

PHASE 5: Progress analytics
- Daily graphs
- Weekly reports
- Monthly reports
- Weight trends
- Workout frequency
- Goal adherence
- Date filters

Acceptance:
Graphs reflect actual saved data and correctly identify missing days.

PHASE 6: AI assistant
- Chat UI
- Authorized read tools
- Confirmed write tools
- Nutrition questions
- Workout questions
- Weekly review
- Personalized suggestions

Acceptance:
The assistant answers questions from actual application records, and write operations require confirmation.

PHASE 7: Polish
- Offline functionality
- Error states
- Accessibility
- Notifications
- Data export
- Performance
- Security review
- Real-device testing

Acceptance:
The application is usable daily without requiring developer interaction.

## 23. Quality assurance

Create tests for:
- Nutrition totals
- Portion multipliers
- Editing and deleting meals
- Day-boundary behavior
- Time-zone changes
- Weekly averages
- Missing-day handling
- Weight unit conversions
- HealthKit duplicate import prevention
- Workout revisions and deletions
- Missing permissions
- Empty HealthKit results
- AI response validation
- Duplicate meal submission prevention
- API failure recovery
- Offline behavior
- Persistent storage
- Export and deletion

Do not treat a screenshot of the interface as evidence that the application works.

Test both business logic and real user flows.

Use native mocks and fixtures for automated HealthKit tests.

Explicitly distinguish simulator testing from physical-iPhone testing.

## 24. Deliverables

Produce:

1. Native iOS Xcode project.
2. Organized Swift source files.
3. Reusable SwiftUI components.
4. Functional persistence layer.
5. Nutrition calculation engine.
6. HealthKit service.
7. AI meal-analysis integration.
8. AI assistant integration.
9. Analytics charts.
10. Demo data.
11. Automated tests.
12. Project README.
13. Architecture overview.
14. Privacy and permissions documentation.
15. Setup instructions for running on a personal iPhone.
16. Clear list of incomplete features or external credentials required.

Avoid placeholders disguised as finished functionality.

Every implemented control should perform its advertised action.

If external setup is required, implement the rest of the feature and document the exact remaining step.

## 25. Execution instructions

Begin by inspecting the development environment and existing repository.

Check:
- Operating system
- Xcode availability
- Available iOS SDKs
- Swift version
- Build and signing capabilities
- Existing project structure

If a macOS/Xcode environment is available, create the native project and proceed with implementation.

If native compilation is unavailable, still produce the real Swift source code, project structure, tests, and documentation. Clearly identify anything that requires Xcode or a physical iPhone to verify.

Before coding, create a concise implementation plan and repository structure.

Then begin Phase 1.

Do not stop at a written plan or ask whether implementation should start.

Build incrementally and maintain a working project after each phase.

Prioritize dependable daily usage over adding features prematurely.

The ultimate goal is a private iPhone application that makes tracking nutrition, muscle-gain progress, and workouts easy enough to use every day.