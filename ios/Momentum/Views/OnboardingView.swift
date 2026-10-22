import SwiftUI
import SwiftData

struct OnboardingView:View {
    @Environment(\.modelContext) private var context
    @Environment(AppStore.self) private var store
    let profile:UserSettings
    @State private var step=0
    @State private var draft:ProfileDraft
    @State private var connecting=false
    @State private var permissionError:String?
    init(profile:UserSettings){self.profile=profile;_draft=State(initialValue:ProfileDraft(profile))}
    var body:some View {
        NavigationStack {
            VStack(alignment:.leading,spacing:24) {
                Text("MOMENTUM").font(.caption.bold()).tracking(3).foregroundStyle(Theme.accent)
                ProgressView(value:Double(step+1),total:5).tint(Theme.accent)
                Group {
                    switch step {
                    case 0:
                        Image(systemName:"figure.strengthtraining.traditional").font(.system(size:68)).foregroundStyle(Theme.accent).accessibilityHidden(true)
                        Text("Fuel strength.\nTrack what matters.").font(.largeTitle.bold())
                        Text("A private, native space for your meals, workouts and muscle-gain progress. Food logging works offline. You choose if and when to use Apple Health or AI.").foregroundStyle(Theme.muted)
                    case 1:
                        Text("Your weight journey").font(.title.bold())
                        Form { field("Working weight (lb)",value:$draft.current);field("Target weight (lb)",value:$draft.target);Text("Starts at 135 → 150 lb. This profile is not a measured weigh-in. You can change units and pace later in Settings.").font(.caption) }.scrollContentBackground(.hidden)
                    case 2:
                        Text("Your daily fuel").font(.title.bold())
                        Form {field("Calories (kcal)",value:$draft.calories);field("Protein (g)",value:$draft.protein);field("Carbs (g)",value:$draft.carbs);field("Fat (g)",value:$draft.fat);Text("Targets are independent and editable. We won’t change them automatically.").font(.caption)}.scrollContentBackground(.hidden)
                    case 3:
                        Text("Apple Health, on your terms.").font(.largeTitle.bold())
                        Text("Read steps, weight, workouts, active energy and walking/running distance. Your Lyfta strength sessions appear after Lyfta writes them to Health and iOS makes them readable. Detailed sets and reps may not be provided.").foregroundStyle(Theme.muted)
                        Text("No Health access is needed for nutrition logging. Background updates are controlled by iOS and are not instant.").font(.callout)
                    default:
                        Text("Connect when you’re ready.").font(.largeTitle.bold())
                        Text("You can choose individual Health permissions. We cannot tell whether each read permission was denied or there simply isn’t data.").foregroundStyle(Theme.muted)
                        Button("Choose Apple Health permissions") { Task { connecting=true;defer{connecting=false};do {try await store.health.authorize(context:context);profile.healthEnabled=true;_ = store.commit(context)} catch {permissionError=error.localizedDescription} } }.buttonStyle(.borderedProminent).disabled(connecting)
                        if connecting {ProgressView()}
                        if let permissionError {Text(permissionError).font(.caption).foregroundStyle(Theme.carbs)}
                    }
                }
                Spacer(minLength:0)
                HStack {if step>0 {Button("Back"){step-=1}};Spacer();Button(step==4 ? "Open dashboard":"Continue") { if step<4 {step+=1}else{draft.apply(profile);profile.onboardingComplete=true;_ = store.commit(context)} }.buttonStyle(.borderedProminent).disabled(!draft.valid || connecting)}
                if step==4 {Text("Opening the dashboard without connecting skips Health access.").font(.caption).foregroundStyle(Theme.muted)}
            }.padding(24).background(Theme.background).navigationBarHidden(true)
        }.preferredColorScheme(.dark)
    }
    private func field(_ title:String,value:Binding<Double>)->some View {HStack {Text(title);Spacer();TextField(title,value:value,format:.number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)}}
}
