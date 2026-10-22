import SwiftUI
import SwiftData
import Charts

struct ProgressScreen:View {
    @Environment(\.modelContext) private var context
    @Environment(AppStore.self) private var store
    @State private var deletingWeight:BodyWeightEntry?
    @Query(sort:\Meal.consumedAt) private var meals:[Meal]
    @Query(sort:\BodyWeightEntry.measuredAt) private var weights:[BodyWeightEntry]
    @Query(sort:\Workout.startAt) private var workouts:[Workout]
    @Query private var sync:[HealthSyncState]
    var profile:UserSettings
    @State private var range=30
    @State private var end=Date()
    @State private var customStart=Calendar.current.date(byAdding:.day,value:-30,to:Date())!
    private var calendar:Calendar { .current }
    private var endExclusive:Date { calendar.date(byAdding:.day,value:1,to:calendar.startOfDay(for:end))! }
    private var start:Date { range == 0 ? calendar.startOfDay(for:customStart) : range == -1 ? calendar.startOfDay(for:([meals.first?.consumedAt,weights.first?.measuredAt,workouts.first?.startAt].compactMap{$0}.min() ?? end)) : calendar.date(byAdding:.day,value:1-range,to:calendar.startOfDay(for:end))! }
    private var days:[Date] { let count=max(0,calendar.dateComponents([.day],from:start,to:endExclusive).day ?? 0);return (0..<min(count,3660)).compactMap { calendar.date(byAdding:.day,value:$0,to:start) } }
    private var filteredWeights:[BodyWeightEntry] { weights.filter { $0.measuredAt>=start && $0.measuredAt<endExclusive } }
    var body:some View {
        ScrollView {
            VStack(spacing:18) {
                Picker("Range",selection:$range) { Text("7D").tag(7);Text("30D").tag(30);Text("90D").tag(90);Text("1Y").tag(365);Text("All").tag(-1);Text("Custom").tag(0) }.pickerStyle(.segmented)
                if range == 0 { DatePicker("From",selection:$customStart,in:...end,displayedComponents:.date) }
                if range == 0 { DatePicker("Through",selection:$end,in:customStart...Date(),displayedComponents:.date) } else { DatePicker("Through",selection:$end,in:...Date(),displayedComponents:.date) }
                nutritionPanel
                weightPanel
                activityPanel
                Panel { weeklyReport }
                Panel { monthlyReport }
                Panel { weightHistory }
            }.padding()
        }.background(Theme.background).navigationTitle("Progress")
            .confirmationDialog("Delete this manual weight entry?",isPresented:Binding(get:{deletingWeight != nil},set:{if !$0 {deletingWeight=nil}}),titleVisibility:.visible) { Button("Delete",role:.destructive) { if let row=deletingWeight {context.delete(row);_ = store.commit(context)};deletingWeight=nil } }
    }
    private var nutritionPanel:some View {
        Panel {
            Text("Nutrition consistency").font(.headline)
            Chart(days,id:\.self) { day in
                if let total=NutritionEngine.daily(meals.map(\.value),on:day) { BarMark(x:.value("Day",day,unit:.day),y:.value("Calories",total.calories)).foregroundStyle(Theme.accent) }
                RuleMark(y:.value("Calorie target",profile.dailyCalorieTarget)).lineStyle(StrokeStyle(dash:[3])).foregroundStyle(Theme.muted)
            }.frame(height:160).chartXScale(domain:start...endExclusive).accessibilityLabel("Calories on recorded days, with target line")
            let average=NutritionEngine.observedAverage(days.map { NutritionEngine.daily(meals.map(\.value),on:$0) })
            Text("\(average.days) of \(days.count) days have logs. A logged day may still be incomplete; averages use recorded days only.").font(.caption).foregroundStyle(Theme.muted)
            HStack { Metric(title:"Average kcal",value:average.value?.calories.formatted(.number.precision(.fractionLength(0))) ?? "—");Metric(title:"Average protein",value:average.value.map { "\($0.protein.formatted(.number.precision(.fractionLength(0)))) g" } ?? "—") }
            Chart(days,id:\.self) { day in
                if let total=NutritionEngine.daily(meals.map(\.value),on:day) {
                    BarMark(x:.value("Day",day,unit:.day),y:.value("Grams",total.protein)).foregroundStyle(by:.value("Macro","Protein"))
                    BarMark(x:.value("Day",day,unit:.day),y:.value("Grams",total.carbs)).foregroundStyle(by:.value("Macro","Carbs"))
                    BarMark(x:.value("Day",day,unit:.day),y:.value("Grams",total.fat)).foregroundStyle(by:.value("Macro","Fat"))
                }
            }.chartForegroundStyleScale(["Protein":Theme.protein,"Carbs":Theme.carbs,"Fat":Theme.fat]).frame(height:150).chartXScale(domain:start...endExclusive)
            Text("Stacked macro grams; blank days have no nutrition entries.").font(.caption).foregroundStyle(Theme.muted)
        }
    }
    private var weightPanel:some View {
        Panel {
            Text("Body weight").font(.headline)
            if filteredWeights.isEmpty { Text("No measurements in this range.").foregroundStyle(Theme.muted) }
            else {
                Chart {
                    ForEach(filteredWeights) { weight in PointMark(x:.value("Date",weight.measuredAt),y:.value(profile.preferredUnits,profile.displayWeight(weight.kilograms))).foregroundStyle(Theme.text).symbolSize(25) }
                    ForEach(days,id:\.self) { day in
                        if weights.contains(where:{calendar.isDate($0.measuredAt,inSameDayAs:day)}),let average=TrendEngine.rollingAverage(weights.map(\.value),on:day) { LineMark(x:.value("Date",day),y:.value("7-day average",profile.displayWeight(average))).foregroundStyle(Theme.positive) }
                    }
                    RuleMark(y:.value("Target",profile.targetWeight)).lineStyle(StrokeStyle(dash:[4])).foregroundStyle(Theme.muted)
                }.frame(height:180).chartYScale(domain:.automatic(includesZero:false)).chartXScale(domain:start...endExclusive)
                if let rate=TrendEngine.weeklyRate(filteredWeights.map(\.value)) { Text("Estimated observed-day rate: \(profile.displayWeight(rate).formatted(.number.precision(.fractionLength(2)))) \(profile.preferredUnits)/week. At least 3 measured days across 7+ days; short trends can fluctuate.").font(.caption) }
                Text("Dots are measured values; green line connects observed 7-day averages. Gaps have no invented measurements.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }
    private var activityPanel:some View {
        Panel {
            Text("Activity").font(.headline)
            Chart(days,id:\.self) { day in
                if let stats=sync.first(where:{$0.day.map { calendar.isDate($0,inSameDayAs:day) } ?? false}),let steps=stats.steps { BarMark(x:.value("Day",day,unit:.day),y:.value("Steps",steps)).foregroundStyle(Theme.positive) }
            }.frame(height:130).chartXScale(domain:start...endExclusive)
            let selected=workouts.filter {$0.startAt>=start && $0.startAt<endExclusive}
            HStack { Metric(title:"Recorded workouts",value:"\(selected.count)");Metric(title:"Training minutes",value:(selected.reduce(0){$0+$1.durationSeconds}/60).formatted(.number.precision(.fractionLength(0)))) }
            Text("Health aggregates cover the latest 90 days after refresh. Older or unreadable steps remain unavailable.").font(.caption).foregroundStyle(Theme.muted)
        }
    }
    @ViewBuilder
    private var weeklyReport:some View {
        let currentWeek=calendar.dateInterval(of:.weekOfYear,for:end)!
        let previousStart=calendar.date(byAdding:.day,value:-7,to:currentWeek.start)!
        let currentDays=(0..<7).compactMap { calendar.date(byAdding:.day,value:$0,to:currentWeek.start) }.filter {$0<endExclusive}
        let previousDays=(0..<7).compactMap { calendar.date(byAdding:.day,value:$0,to:previousStart) }
        let now=NutritionEngine.observedAverage(currentDays.map { NutritionEngine.daily(meals.map(\.value),on:$0) })
        let previous=NutritionEngine.observedAverage(previousDays.map { NutritionEngine.daily(meals.map(\.value),on:$0) })
        Text("Weekly review").font(.headline)
        Text("\(currentWeek.start.formatted(date:.abbreviated,time:.omitted)) – \(min(end,currentWeek.end.addingTimeInterval(-1)).formatted(date:.abbreviated,time:.omitted))").font(.caption).foregroundStyle(Theme.muted)
        Text("Nutrition: \(now.days) days logged. \(now.value.map { "Average \($0.calories.formatted(.number.precision(.fractionLength(0)))) kcal and \($0.protein.formatted(.number.precision(.fractionLength(0)))) g protein." } ?? "Not enough logged data for an average.")")
        let totals=currentDays.compactMap { NutritionEngine.daily(meals.map(\.value),on:$0) }
        Text("Targets met on recorded days: calories \(totals.filter{$0.calories>=profile.dailyCalorieTarget}.count), protein \(totals.filter{$0.protein>=profile.dailyProteinTarget}.count).")
        Text("Last week: \(previous.days) recorded days, \(previous.value?.calories.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") kcal average. Partial weeks are not directly comparable.")
        let training=workouts.filter {$0.startAt>=currentWeek.start && $0.startAt<min(endExclusive,currentWeek.end)}
        Text("Training: \(training.count) workouts recorded; \((training.reduce(0){$0+$1.durationSeconds}/60).formatted(.number.precision(.fractionLength(0)))) minutes. Goal: approximately 4 strength sessions weekly.")
        let steps=sync.filter { ($0.day ?? .distantPast)>=currentWeek.start && ($0.day ?? .distantFuture)<min(endExclusive,currentWeek.end) }.compactMap(\.steps)
        Text("Steps: \(steps.isEmpty ? "unavailable" : (steps.reduce(0,+)/Double(steps.count)).formatted(.number.precision(.fractionLength(0)))) average over \(steps.count) readable days.")
        let weightNow=TrendEngine.weightAverage(weights.map(\.value),from:currentWeek.start,to:min(endExclusive,currentWeek.end))
        let weightBefore=TrendEngine.weightAverage(weights.map(\.value),from:previousStart,to:currentWeek.start)
        if let weightNow,let weightBefore { Text("Weekly average weight change: \(profile.displayWeight(weightNow-weightBefore).formatted(.number.precision(.fractionLength(2)))) \(profile.preferredUnits). Working pace: \(profile.gainPace.formatted()) lb/week. A single week does not establish a lasting trend.") } else { Text("Weight: insufficient measured days for weekly comparison.") }
        if let consumed=now.value {
            Text("Observed daily gaps to targets: \((profile.dailyCalorieTarget-consumed.calories).formatted(.number.precision(.fractionLength(0)))) kcal, \((profile.dailyProteinTarget-consumed.protein).formatted(.number.precision(.fractionLength(0)))) g protein. Negative values mean above target; missing logs can exaggerate gaps.")
        }
        Divider()
        Text("Next week").font(.subheadline.bold())
        Text(now.days<currentDays.count ? "• Log consistently to make comparisons more useful.":"• Keep reviewing portions and recording meals.")
        if let protein=now.value?.protein,protein<profile.dailyProteinTarget { Text("• Consider a protein-rich snack to close the observed protein gap.") }
        Text("• Record morning weight on several days and compare averages.")
        Text("These are practical observations, not automatic goal changes or proof of cause and effect.").font(.caption).foregroundStyle(Theme.muted)
    }
    @ViewBuilder
    private var monthlyReport:some View {
        let month=calendar.dateInterval(of:.month,for:end)!
        let previous=calendar.dateInterval(of:.month,for:month.start.addingTimeInterval(-1))!
        let recorded=meals.filter{$0.consumedAt>=month.start && $0.consumedAt<min(month.end,endExclusive)}
        let before=meals.filter{$0.consumedAt>=previous.start && $0.consumedAt<previous.end}
        let dates=Set(recorded.map{calendar.startOfDay(for:$0.consumedAt)})
        let priorDates=Set(before.map{calendar.startOfDay(for:$0.consumedAt)})
        let average=NutritionEngine.observedAverage(dates.map{NutritionEngine.daily(recorded.map(\.value),on:$0)})
        let priorAverage=NutritionEngine.observedAverage(priorDates.map{NutritionEngine.daily(before.map(\.value),on:$0)})
        Text("Month comparison").font(.headline)
        Text(month.start.formatted(.dateTime.month(.wide).year())).font(.subheadline.bold())
        Text("This month: \(average.value?.calories.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") kcal, \(average.value?.protein.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") g protein average over \(average.days) logged days.")
        Text("Previous month: \(priorAverage.value?.calories.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") kcal, \(priorAverage.value?.protein.formatted(.number.precision(.fractionLength(0))) ?? "unavailable") g protein over \(priorAverage.days) logged days.")
        let count=workouts.filter{$0.startAt>=month.start && $0.startAt<min(month.end,endExclusive)}.count
        Text("\(count) workouts recorded this month. Missing or partial days limit comparisons; associations are not proof of cause and effect.").font(.caption).foregroundStyle(Theme.muted)
    }
    @ViewBuilder
    private var weightHistory:some View {
        Text("Measured weight history").font(.headline)
        ForEach(filteredWeights.reversed()) { weight in
            HStack {
                VStack(alignment:.leading) { Text("\(profile.displayWeight(weight.kilograms).formatted(.number.precision(.fractionLength(1)))) \(profile.preferredUnits)");Text("\(weight.measuredAt.formatted(date:.abbreviated,time:.shortened)) · \(weight.source)").font(.caption).foregroundStyle(Theme.muted) }
                Spacer()
                if weight.externalKey.hasPrefix("manual-") { Button(role:.destructive) {deletingWeight=weight} label:{Image(systemName:"trash")}.accessibilityLabel("Delete manual weight entry") }
            }
        }
        Text("Imported weight measurements are maintained by Apple Health. Edit or delete their originals there, then refresh.").font(.caption).foregroundStyle(Theme.muted)
    }

}
