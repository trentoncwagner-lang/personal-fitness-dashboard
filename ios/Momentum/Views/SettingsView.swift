import SwiftUI
import SwiftData
import FitnessCore

struct ProfileDraft {
    var current:Double;var target:Double;var units:String;var calories:Double;var protein:Double;var carbs:Double;var fat:Double;var pace:Double
    var ai:Bool;var url:String;var meal:Bool;var weight:Bool;var proteinReminder:Bool;var weekly:Bool;var reporting:String
    init(_ p:UserSettings){current=p.currentWeight;target=p.targetWeight;units=p.preferredUnits;calories=p.dailyCalorieTarget;protein=p.dailyProteinTarget;carbs=p.dailyCarbTarget;fat=p.dailyFatTarget;pace=p.gainPace;ai=p.aiEnabled;url=p.proxyURL;meal=p.mealReminder;weight=p.weightReminder;proteinReminder=p.proteinReminder;weekly=p.weeklyReminder;reporting=p.reportPreference}
    var valid:Bool { [current,target,calories,protein,carbs,fat,pace].allSatisfy{$0.isFinite && $0>0 && $0<=100000} && current<1500 && target<1500 && pace<=2 }
    func apply(_ p:UserSettings){p.currentWeight=current;p.targetWeight=target;p.preferredUnits=units;p.dailyCalorieTarget=calories;p.dailyProteinTarget=protein;p.dailyCarbTarget=carbs;p.dailyFatTarget=fat;p.gainPace=pace;p.aiEnabled=ai;p.proxyURL=url.trimmingCharacters(in:.whitespacesAndNewlines);p.mealReminder=meal;p.weightReminder=weight;p.proteinReminder=proteinReminder;p.weeklyReminder=weekly;p.reportPreference=reporting;p.timezone=TimeZone.current.identifier;p.updatedAt=Date()}
}
struct SettingsView:View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    let profile:UserSettings
    let onDemo:()->Void
    @State private var draft:ProfileDraft
    @State private var token=""
    @State private var tokenPresent=false
    @State private var export:JSONDocument?
    @State private var exporting=false
    @State private var deleting=false
    @State private var processing=false
    init(profile:UserSettings,onDemo:@escaping()->Void){self.profile=profile;self.onDemo=onDemo;_draft=State(initialValue:ProfileDraft(profile))}
    var body:some View {
        Form {
            Section("Lean muscle gain · upper/lower split") {
                Picker("Weight unit",selection:$draft.units) { Text("Pounds").tag("lb");Text("Kilograms").tag("kg") }.onChange(of:draft.units) { old,new in guard old != new else{return};draft.current=new == "kg" ? WeightValue.kilograms(pounds:draft.current):WeightValue.pounds(kilograms:draft.current);draft.target=new == "kg" ? WeightValue.kilograms(pounds:draft.target):WeightValue.pounds(kilograms:draft.target) }
                number("Working weight (\(draft.units))",value:$draft.current);number("Target weight (\(draft.units))",value:$draft.target);number("Gain pace (lb/week)",value:$draft.pace)
                Text("Initial pace: 0.25–0.5 lb/week. Approximately four strength sessions weekly. Goal changes are always yours to confirm.").font(.caption).foregroundStyle(Theme.muted)
            }
            Section("Independent daily nutrition targets") {
                number("Calories (kcal)",value:$draft.calories);number("Protein (g)",value:$draft.protein);number("Carbs (g)",value:$draft.carbs);number("Fat (g)",value:$draft.fat)
                Text("Rounded macro energy need not equal the calorie target. Exercise calories are shown separately.").font(.caption)
                Picker("Daily reporting",selection:$draft.reporting){Text("Recorded days").tag("Recorded days");Text("Emphasize data gaps").tag("Emphasize data gaps")}
                Text("All averages exclude missing days. The gap preference adds a reminder on the dashboard.").font(.caption)
            }
            Section("Apple Health · read only") {
                Text(store.health.message).font(.caption)
                Button(profile.healthEnabled ? "Review permissions & refresh":"Connect Apple Health") { Task { await connectHealth() } }.disabled(processing)
                if profile.healthEnabled { Button("Stop automatic Health refresh") { profile.healthEnabled=false;store.health.stop();_ = store.commit(context) } }
                Text("Read steps, body mass, workouts, active energy, walking/running distance. Lyfta summaries are imported through Health. Sets and reps may be unavailable. Permission details remain private to Apple Health.").font(.caption).foregroundStyle(Theme.muted)
            }
            Section("Private AI connection") {
                Toggle("Enable AI features",isOn:$draft.ai)
                TextField("HTTPS proxy URL",text:$draft.url).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                SecureField(tokenPresent ? "Replace private access token (optional)":"Private proxy access token",text:$token).textInputAutocapitalization(.never).autocorrectionDisabled()
                Text("This is your proxy’s access token, not an OpenAI API key. The OpenAI key belongs only on the backend. The token is stored in this device’s Keychain. Photos leave the device only after Analyze; assistant data leaves only after Send.").font(.caption).foregroundStyle(Theme.muted)
                Button("Remove stored proxy token",role:.destructive) { SecureToken.clear();tokenPresent=false;token="" }
            }
            Section("Optional local reminders") { Toggle("Meal check-in · noon",isOn:$draft.meal);Toggle("Morning weight · 8am",isOn:$draft.weight);Toggle("Protein review · 7pm",isOn:$draft.proteinReminder);Toggle("Weekly review · Sunday 6pm",isOn:$draft.weekly) }
            Section("Your data") {
                Button("Explore isolated demo") { dismiss();onDemo() }
                Button("Export all local data and photos") { do { export=JSONDocument(data:try DataExport.data(context:context));exporting=true } catch {store.error="Export could not be created."} }
                Text("Exports contain private health information. Store them securely. Import/restore is not implemented yet.").font(.caption).foregroundStyle(Theme.muted)
                Button("Delete all local data",role:.destructive){deleting=true}
            }
            Section { Button("Save settings") { Task { await save() } }.disabled(!draft.valid || processing) }
        }.appBackground().navigationTitle("Settings").toolbar { Button("Cancel") { dismiss() } }
            .task { tokenPresent=(try? SecureToken.read()) != nil }
            .fileExporter(isPresented:$exporting,document:export,contentType:.json,defaultFilename:"momentum-private-export") { result in if case .failure = result {store.error="Export was not saved."} }
            .confirmationDialog("Delete all local records, photos, conversations, settings and proxy token? Apple Health originals will not be changed. Reconnecting Health imports readable originals again.",isPresented:$deleting,titleVisibility:.visible) { Button("Delete all local data",role:.destructive) { store.health.stop();Reminders.clear();do { try DataExport.deleteAll(context:context);SecureToken.clear();dismiss() } catch {context.rollback();store.error="Deletion failed. Please try again."} } }
    }
    private func number(_ title:String,value:Binding<Double>)->some View { HStack {Text(title);Spacer();TextField(title,value:value,format:.number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)} }
    private func connectHealth() async {
        processing=true;defer{processing=false}
        do { try await store.health.authorize(context:context);profile.healthEnabled=true;_ = store.commit(context) } catch {store.error=error.localizedDescription}
    }
    private func save() async {
        guard draft.valid else{return}
        if draft.ai { guard let url=URL(string:draft.url),url.scheme=="https",url.host != nil,url.user==nil,url.password==nil,url.query==nil,url.fragment==nil else {store.error="Use your private service’s HTTPS URL without credentials, query or fragment.";return};guard (token.isEmpty && tokenPresent) || token.count>=32 else{store.error="Enter your private proxy access token (at least 32 characters).";return} }
        processing=true;defer{processing=false}
        do { if !token.isEmpty {try SecureToken.save(token)};draft.apply(profile);guard store.commit(context) else{return};try await Reminders.configure(profile);dismiss() } catch {store.error=error.localizedDescription}
    }
}
