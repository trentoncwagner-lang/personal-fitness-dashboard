import SwiftUI
import SwiftData
import Charts
import FitnessCore

struct TodayView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.modelContext) private var context
    @Query(sort:\Meal.consumedAt) private var meals:[Meal]
    @Query(sort:\BodyWeightEntry.measuredAt,order:.reverse) private var weights:[BodyWeightEntry]
    @Query(sort:\Workout.startAt,order:.reverse) private var workouts:[Workout]
    @Query private var sync:[HealthSyncState]
    var profile: UserSettings
    private var daily: Nutrients? { NutritionEngine.daily(meals.map(\.value),on:store.selectedDate) }
    private var todayWorkouts:[Workout] { workouts.filter { Calendar.current.isDate($0.startAt,inSameDayAs:store.selectedDate) } }
    private var dayStats: HealthSyncState? { sync.first { $0.day.map { Calendar.current.isDate($0,inSameDayAs:store.selectedDate) } ?? false } }
    private var selectedMeals:[Meal] { meals.filter { Calendar.current.isDate($0.consumedAt,inSameDayAs:store.selectedDate) } }
    var body: some View {
        @Bindable var store=store
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                if !store.network.isOnline { Text("Offline · manual meals, saved favorites and local reports still work. AI requests need a connection.").font(.caption).foregroundStyle(Theme.carbs) }
                DatePicker("Viewing",selection:$store.selectedDate,in:...Date(),displayedComponents:.date).font(.subheadline)
                Text("BUILD YOUR MOMENTUM").font(.caption.bold()).tracking(2).foregroundStyle(Theme.muted)
                Text("Fuel your next rep.").font(.largeTitle.bold())
                Text(store.isDemo ? "Illustrative data only" : (store.health.refreshing ? "Refreshing Apple Health…" : "Health: \(store.health.lastRefresh?.formatted(date:.abbreviated,time:.shortened) ?? "not refreshed this session")")).font(.caption).foregroundStyle(Theme.muted)
                Panel { calorieCard }
                Panel {
                    MacroBar(label:"Protein",eaten:daily?.protein,target:profile.dailyProteinTarget,color:Theme.protein)
                    MacroBar(label:"Carbohydrates",eaten:daily?.carbs,target:profile.dailyCarbTarget,color:Theme.carbs)
                    MacroBar(label:"Fat",eaten:daily?.fat,target:profile.dailyFatTarget,color:Theme.fat)
                }
                Panel {
                    HStack { Text("Your meals").font(.headline);Spacer();QuickAddMenu() }
                    if profile.reportPreference == "Emphasize data gaps" { Text("Only recorded values are shown. Partial meal logs may understate actual intake.").font(.caption).foregroundStyle(Theme.carbs) }
                    if selectedMeals.isEmpty { Text("No meals recorded for this date. Missing logs don’t mean you skipped a meal.").font(.subheadline).foregroundStyle(Theme.muted) }
                    ForEach(["Breakfast","Lunch","Dinner","Snacks"],id:\.self) { category in
                        let group=selectedMeals.filter { $0.mealCategory == category }
                        if !group.isEmpty { Text(category.uppercased()).font(.caption.bold()).foregroundStyle(Theme.muted);ForEach(group) { meal in NavigationLink { MealDetailView(meal:meal) } label:{MealRow(meal:meal)}.buttonStyle(.plain) } }
                    }
                }
                Panel {
                    Text("Move with purpose").font(.headline)
                    HStack { Metric(title:"Steps",value:dayStats?.steps.map { $0.formatted(.number.precision(.fractionLength(0))) } ?? "Unavailable");Metric(title:"Workouts",value:todayWorkouts.isEmpty ? "None recorded" : "\(todayWorkouts.count)") }
                    if let energy=dayStats?.activeEnergy { Text("Active energy: \(energy.formatted(.number.precision(.fractionLength(0)))) kcal · separate from food intake").font(.caption).foregroundStyle(Theme.muted) }
                    if let distance=dayStats?.distanceMeters { Text("Walking + running: \((distance/1000).formatted(.number.precision(.fractionLength(2)))) km").font(.caption).foregroundStyle(Theme.muted) }
                    ForEach(todayWorkouts) { workout in WorkoutRow(workout:workout) }
                    if !profile.healthEnabled && !store.isDemo { Text("Connect Apple Health in Settings to read steps and Lyfta workout summaries.").font(.caption).foregroundStyle(Theme.muted) }
                }
                Panel {
                    HStack { Text("Weight journey").font(.headline);Spacer();Button { store.quickAdd = .weight } label:{Image(systemName:"plus.circle")} }
                    if let latest=weights.first {
                        Metric(title:"Latest measurement",value:"\(profile.displayWeight(latest.kilograms).formatted(.number.precision(.fractionLength(1)))) \(profile.preferredUnits)",footnote:"\(latest.measuredAt.formatted(date:.abbreviated,time:.omitted)) · \(latest.source)")
                        if Date().timeIntervalSince(latest.measuredAt)>7*86400 { Text("Older than 7 days — record a new measurement.").font(.caption).foregroundStyle(Theme.carbs) }
                        let avg=TrendEngine.rollingAverage(weights.map(\.value),on:store.selectedDate)
                        Text(avg.map { "7-day observed average: \(profile.displayWeight($0).formatted(.number.precision(.fractionLength(1)))) \(profile.preferredUnits)" } ?? "No measurements in this seven-day window.").font(.caption).foregroundStyle(Theme.muted)
                        let denominator=profile.targetKG-profile.baselineKG
                        let progress=denominator == 0 ? (latest.kilograms == profile.targetKG ? 1.0:0.0) : (latest.kilograms-profile.baselineKG)/denominator
                        ProgressView(value:min(max(progress,0),1)).tint(Theme.positive).accessibilityLabel("Weight goal progress").accessibilityValue("\(Int(min(max(progress,0),1)*100)) percent")
                        Text("Target: \(profile.targetWeight.formatted()) \(profile.preferredUnits) · \(profile.displayWeight(latest.kilograms-profile.baselineKG).formatted(.number.precision(.fractionLength(1)))) \(profile.preferredUnits) from working baseline").font(.caption)
                    } else { Text("No weight measurements. Your initial 135 lb profile is a working baseline, not a recorded weigh-in.").font(.subheadline).foregroundStyle(Theme.muted) }
                }
                Panel { WeeklyCompact(meals:meals,workouts:workouts,date:store.selectedDate,target:profile.dailyCalorieTarget) }
            }.padding()
        }.background(Theme.background).navigationTitle("Today").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement:.topBarLeading) { QuickAddMenu() };ToolbarItem(placement:.topBarTrailing) { Button { store.showSettings=true } label:{Image(systemName:"gearshape")} } }
            .refreshable { if profile.healthEnabled && !store.isDemo { await store.health.refresh(context:context) } }
    }
    private var calorieCard: some View {
        HStack(spacing:20) {
            ZStack {
                Circle().stroke(Theme.secondary,lineWidth:12)
                Circle().trim(from:0,to:min((daily?.calories ?? 0)/max(profile.dailyCalorieTarget,1),1)).stroke(Theme.accent,style:StrokeStyle(lineWidth:12,lineCap:.round)).rotationEffect(.degrees(-90))
                Image(systemName:"flame.fill").font(.title).foregroundStyle(Theme.accent)
            }.frame(width:85,height:85).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4) {
                Text("CALORIES EATEN").font(.caption.bold()).foregroundStyle(Theme.muted)
                Text(daily?.calories.formatted(.number.precision(.fractionLength(0))) ?? "Not logged").font(.system(.largeTitle,design:.rounded,weight:.bold)).minimumScaleFactor(0.7).monospacedDigit()
                Text("of \(profile.dailyCalorieTarget.formatted()) kcal").font(.caption).foregroundStyle(Theme.muted)
                if let daily { Text("\((profile.dailyCalorieTarget-daily.calories).formatted(.number.precision(.fractionLength(0)))) kcal remaining").font(.caption.bold()).foregroundStyle(daily.calories > profile.dailyCalorieTarget ? Theme.carbs : Theme.text) }
            }
        }
    }
}
struct WeeklyCompact: View {
    let meals:[Meal];let workouts:[Workout];let date:Date;let target:Double
    var days:[Date] { let c=Calendar.current;let end=c.startOfDay(for:date);return (0..<7).compactMap { c.date(byAdding:.day,value:$0-6,to:end) } }
    var body: some View {
        Text("The last seven days").font(.headline)
        Chart(days,id:\.self) { day in
            if let total=NutritionEngine.daily(meals.map(\.value),on:day) { BarMark(x:.value("Date",day,unit:.day),y:.value("Calories",total.calories)).foregroundStyle(Theme.accent) }
            RuleMark(y:.value("Target",target)).foregroundStyle(Theme.muted).lineStyle(StrokeStyle(dash:[4]))
        }.frame(height:110).chartXScale(domain:days.first!...Calendar.current.date(byAdding:.day,value:1,to:days.last!)!)
        let avg=NutritionEngine.observedAverage(days.map { NutritionEngine.daily(meals.map(\.value),on:$0) })
        Text("\(avg.days) days with logs · Average protein: \(avg.value?.protein.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") g").font(.caption).foregroundStyle(Theme.muted)
        Text("\(workouts.filter { $0.startAt >= days.first! && $0.startAt < Calendar.current.date(byAdding:.day,value:1,to:days.last!)! }.count) workouts recorded · Missing days are gaps, not zeros.").font(.caption).foregroundStyle(Theme.muted)
    }
}
