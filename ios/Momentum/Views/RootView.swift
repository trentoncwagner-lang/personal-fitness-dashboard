import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var settings:[UserSettings]
    @State private var store=AppStore()
    @State private var demoContainer: ModelContainer?
    var body: some View {
        Group {
            if let profile=settings.first {
                DashboardTabs(profile:profile)
                .environment(store)
                .sheet(item:$store.quickAdd) { action in NavigationStack { QuickAddView(action:action,profile:profile) }.environment(store) }
                .sheet(isPresented:$store.showSettings) { NavigationStack { SettingsView(profile:profile,onDemo:openDemo) }.environment(store) }
                .fullScreenCover(isPresented:Binding(get:{!profile.onboardingComplete},set:{_ in})) { OnboardingView(profile:profile).environment(store) }
                .task { if profile.healthEnabled && !store.isDemo { store.health.registerObservers(context:context);await store.health.refresh(context:context) } }
                .onChange(of:scenePhase) { _,phase in if phase == .active && profile.healthEnabled && !store.isDemo { Task { await store.health.refresh(context:context) } } }
            } else { ProgressView().task { context.insert(UserSettings());_ = store.commit(context) } }
        }
        .alert("Unable to complete action",isPresented:Binding(get:{store.error != nil},set:{if !$0 { store.error=nil }})) { Button("OK") { store.error=nil } } message:{Text(store.error ?? "")}
        .fullScreenCover(isPresented:Binding(get:{demoContainer != nil},set:{if !$0 { demoContainer=nil }})) { if let demoContainer { DemoRoot().modelContainer(demoContainer) } }
    }
    private func openDemo() {
        do { demoContainer=try DemoData.container() } catch { store.error="Demo data could not be opened." }
    }
}
struct DemoRoot: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var settings:[UserSettings]
    @State private var store=AppStore()
    var body: some View {
        if let profile=settings.first {
            DashboardTabs(profile:profile)
                .safeAreaInset(edge:.top) { HStack { Text("DEMO · OCT 21, 2026").font(.caption.bold());Spacer();Button("Exit demo") { dismiss() } }.padding().background(Theme.secondary) }
                .environment(store)
                .task { store.isDemo=true;var c=DateComponents();c.year=2026;c.month=10;c.day=21;store.selectedDate=Calendar.current.date(from:c)! }
                .sheet(item:$store.quickAdd) { action in NavigationStack { QuickAddView(action:action,profile:profile) }.environment(store) }
                .sheet(isPresented:$store.showSettings) { NavigationStack { Text("Demo data is isolated in memory. Exit demo to change your real profile.").padding().toolbar { Button("Done") { store.showSettings=false } } } }
        }
    }
}
struct QuickAddMenu: View {
    @Environment(AppStore.self) private var store
    var body: some View { Menu { ForEach(QuickAction.allCases) { action in Button { store.quickAdd=action } label:{Label(action.rawValue,systemImage:action.icon)} } } label:{Label("Quick add",systemImage:"plus.circle.fill")}.accessibilityLabel("Quick add food or weight") }
}

struct DashboardTabs:View {
    let profile:UserSettings
    var body:some View {
        TabView {
            NavigationStack {TodayView(profile:profile)}.tabItem{Label("Today",systemImage:"square.grid.2x2")}
            NavigationStack {NutritionView(profile:profile)}.tabItem{Label("Nutrition",systemImage:"fork.knife")}
            NavigationStack {ProgressScreen(profile:profile)}.tabItem{Label("Progress",systemImage:"chart.xyaxis.line")}
            NavigationStack {ActivityView()}.tabItem{Label("Activity",systemImage:"figure.strengthtraining.traditional")}
            NavigationStack {AssistantView(profile:profile)}.tabItem{Label("Assistant",systemImage:"bubble.left.and.bubble.right")}
        }
    }
}
