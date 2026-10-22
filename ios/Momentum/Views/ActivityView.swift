import SwiftUI
import SwiftData

struct ActivityView:View {
    @Environment(AppStore.self) private var store
    @Environment(\.modelContext) private var context
    @Query(sort:\Workout.startAt,order:.reverse) private var workouts:[Workout]
    @State private var selected:Workout?
    var body:some View {
        List {
            Section { Text(store.health.message).font(.caption);if let refresh=store.health.lastRefresh { Text("Last successful refresh: \(refresh.formatted())").font(.caption) };Button(store.health.refreshing ? "Refreshing…":"Refresh Apple Health") { Task { await store.health.refresh(context:context) } }.disabled(store.health.refreshing || store.isDemo) }
            Section("Recorded workouts") {
                if workouts.isEmpty { Text("No readable workouts yet. Allow access in Apple Health and make sure Lyfta has exported its session. Sync timing is controlled by iOS.") }
                ForEach(workouts) { workout in Button { selected=workout } label:{WorkoutRow(workout:workout)}.buttonStyle(.plain) }
            }
            Section { Text("Apple Health provides workout summaries. Individual Lyfta exercises, sets, reps and loads may not be included. There is no direct Lyfta API connection.").font(.caption).foregroundStyle(Theme.muted) }
        }.appBackground().navigationTitle("Activity").sheet(item:$selected) { workout in NavigationStack { WorkoutNotesView(workout:workout).environment(store) } }
    }
}
struct WorkoutRow:View {
    let workout:Workout
    var body:some View { VStack(alignment:.leading,spacing:7) {
        HStack { Image(systemName:"figure.strengthtraining.traditional").foregroundStyle(Theme.accent);Text(workout.activityType).font(.headline);Spacer() }
        Text(workout.sourceName.lowercased().contains("lyfta") || workout.sourceBundleIdentifier.lowercased().contains("lyfta") ? "Lyfta via Apple Health · \(workout.sourceName)" : workout.sourceName).font(.caption).foregroundStyle(Theme.muted)
        Text("\(workout.startAt.formatted(date:.abbreviated,time:.shortened)) – \(workout.endAt.formatted(date:.omitted,time:.shortened))").font(.caption)
        Text("\(Int(workout.durationSeconds)/60)m \(Int(workout.durationSeconds)%60)s · \(workout.reportedEnergyKcal.map { "\($0.formatted(.number.precision(.fractionLength(0)))) kcal reported" } ?? "Energy unavailable")").font(.subheadline)
    }.padding(.vertical,6).accessibilityElement(children:.combine) }
}
struct WorkoutNotesView:View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppStore.self) private var store
    let workout:Workout
    @State private var notes=""
    var body:some View { Form { WorkoutRow(workout:workout);Text("Exercise details were not provided by this import.").font(.caption);TextField("Your workout notes",text:$notes,axis:.vertical);Button("Save notes") { workout.notes=notes;if store.commit(context) { dismiss() } } }.appBackground().navigationTitle("Workout").onAppear { notes=workout.notes }.toolbar { Button("Cancel") { dismiss() } } }
}
