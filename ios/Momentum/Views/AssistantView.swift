import SwiftUI
import SwiftData
import FitnessCore

struct AssistantView:View {
    @Environment(\.modelContext) private var context
    @Environment(AppStore.self) private var store
    @Query(sort:\AIInteraction.createdAt) private var messages:[AIInteraction]
    @Query private var meals:[Meal]
    @Query(sort:\BodyWeightEntry.measuredAt,order:.reverse) private var weights:[BodyWeightEntry]
    @Query private var workouts:[Workout]
    @Query private var health:[HealthSyncState]
    let profile:UserSettings
    @State private var input=""
    @State private var shareHistory=false
    @State private var shareConversation=false
    @State private var busy=false
    @State private var failure:String?
    @State private var proposals:[AssistantProposal]=[]
    @State private var resolved: Set<String> = []
    @State private var draft:MealDraft?
    @State private var editingMeal:Meal?
    @State private var confirmProposal:AssistantProposal?
    var body:some View {
        VStack(spacing:0) {
            VStack(alignment:.leading,spacing:8) {
                Text("Sends the selected day’s nutrition totals, meal names, targets and latest recorded weight and selected activity summaries through your private AI proxy only when you tap Send. Photos and complete Health history are not shared.").font(.caption).foregroundStyle(Theme.muted)
                Toggle("Share last 30 days for trend questions",isOn:$shareHistory).font(.caption)
                Toggle("Include up to 8 previous chat messages",isOn:$shareConversation).font(.caption)
                Text("Selected day: \(store.selectedDate.formatted(date:.abbreviated,time:.omitted))").font(.caption)
            }.padding().background(Theme.secondary)
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment:.leading,spacing:14) {
                        if messages.isEmpty { Text("Ask about your logged meals, remaining protein, or weekly progress. Answers use only the data you choose to share.").foregroundStyle(Theme.muted).padding() }
                        ForEach(messages) { message in
                            VStack(alignment:.leading,spacing:6) { Text(message.role == "user" ? "YOU":"MOMENTUM").font(.caption2.bold()).foregroundStyle(message.role == "user" ? Theme.accent:Theme.protein);Text(message.content).textSelection(.enabled);Text(message.createdAt.formatted(date:.abbreviated,time:.shortened)).font(.caption2).foregroundStyle(Theme.muted) }.padding().frame(maxWidth:.infinity,alignment:.leading).background(Theme.card,in:RoundedRectangle(cornerRadius:14)).id(message.id)
                        }
                        ForEach(proposals.filter{!resolved.contains($0.id)}) { proposal in
                            Panel { Text("Proposed change · not saved").font(.headline);Button(proposal.kind == "delete" ? "Review deletion":proposal.kind == "goals" ? "Review goal changes":"Review meal draft") { review(proposal) } }
                        }
                        if busy { ProgressView("Thinking…") }
                        if let failure { Text(failure).foregroundStyle(Theme.carbs) }
                    }.padding()
                }.onChange(of:messages.count) { _,_ in if let last=messages.last { reader.scrollTo(last.id,anchor:.bottom) } }
            }
            HStack(alignment:.bottom) { TextField("What should I eat tonight?",text:$input,axis:.vertical).lineLimit(1...5).textFieldStyle(.roundedBorder);Button { Task { await send() } } label:{Image(systemName:"arrow.up.circle.fill").font(.title)}.accessibilityLabel("Send to AI").disabled(busy || input.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !profile.aiEnabled) }.padding()
            if !profile.aiEnabled { Button("Configure AI in Settings") { store.showSettings=true }.padding(.bottom) }
        }.background(Theme.background).navigationTitle("AI Assistant")
            .sheet(item:$draft,onDismiss:{editingMeal=nil}) { draft in NavigationStack { MealEditor(meal:editingMeal,draft:draft,date:store.selectedDate) }.environment(store) }
            .alert(confirmProposal?.kind == "delete" ? "Delete this saved meal?":"Apply proposed nutrition goals?",isPresented:Binding(get:{confirmProposal != nil},set:{if !$0 { confirmProposal=nil }})) {
                Button("Cancel",role:.cancel) { confirmProposal=nil }
                Button("Confirm",role:confirmProposal?.kind == "delete" ? .destructive:nil) { applyConfirmed() }
            } message:{Text(proposalExplanation)}
    }
    private var proposalExplanation:String {
        guard let p=confirmProposal else { return "" }
        if p.kind == "delete",let meal=meals.first(where:{$0.id.uuidString == p.entryId}) { return "\(meal.name) · \(meal.consumedAt.formatted()) · \(meal.total.calories.formatted()) kcal. This removes it from the local log." }
        if let g=p.goals { return "Calories: \(profile.dailyCalorieTarget.formatted()) → \(g.calories.formatted()) kcal\nProtein: \(profile.dailyProteinTarget.formatted()) → \(g.protein.formatted()) g\nCarbs: \(profile.dailyCarbTarget.formatted()) → \(g.carbs.formatted()) g\nFat: \(profile.dailyFatTarget.formatted()) → \(g.fat.formatted()) g" }
        return "This proposal is no longer available."
    }
    private func review(_ proposal:AssistantProposal) {
        do {
            if proposal.kind == "meal",let estimate=proposal.estimate { editingMeal=nil;draft=try estimate.draft(method:"AI assistant");resolved.insert(proposal.id) }
            else if proposal.kind == "update",let estimate=proposal.estimate,let meal=meals.first(where:{$0.id.uuidString == proposal.entryId}) { editingMeal=meal;draft=try estimate.draft(method:"AI assistant edit");resolved.insert(proposal.id) }
            else if ["goals","delete"].contains(proposal.kind) { confirmProposal=proposal }
        } catch { failure=error.localizedDescription }
    }
    private func applyConfirmed() {
        guard let p=confirmProposal else { return };defer {confirmProposal=nil}
        if p.kind == "delete",let meal=meals.first(where:{$0.id.uuidString == p.entryId}) { context.delete(meal) }
        else if p.kind == "goals",let g=p.goals,g.isValid,[g.calories,g.protein,g.carbs,g.fat].allSatisfy({$0>0}) { profile.dailyCalorieTarget=g.calories;profile.dailyProteinTarget=g.protein;profile.dailyCarbTarget=g.carbs;profile.dailyFatTarget=g.fat;profile.updatedAt=Date() }
        else { failure="Proposal is no longer valid.";return }
        if store.commit(context) { resolved.insert(p.id) }
    }
    private func send() async {
        let question=input.trimmingCharacters(in:.whitespacesAndNewlines);guard !question.isEmpty else{return}
        busy=true;failure=nil;defer{busy=false}
        do {
            let client=try AIClient(profile:profile)
            // No implicit send on opening this screen. A tap authorizes this selected scope only.
            let history=shareConversation ? messages.suffix(8).map{ChatTurn(role:$0.role,content:String($0.content.prefix(4000)))}:[]
            let response=try await client.assistant(message:question,context:sharedContext(),history:history)
            context.insert(AIInteraction(role:"user",content:question));context.insert(AIInteraction(role:"assistant",content:response.answer))
            if store.commit(context) { input="";proposals.append(contentsOf:response.proposals) }
        } catch { failure=error.localizedDescription }
    }
    private func json<T:Encodable>(_ value:T) -> Any { (try? JSONSerialization.jsonObject(with:JSONEncoder().encode(value))) ?? NSNull() }
    private func sharedContext() -> [String:Any] {
        let c=Calendar.current,day=c.startOfDay(for:store.selectedDate),end=c.date(byAdding:.day,value:1,to:day)!,start=shareHistory ? c.date(byAdding:.day,value:-29,to:day)!:day
        let count=shareHistory ? 30:1
        var totals:[String:Any]=[:],entries:[String:Any]=[:]
        for i in 0..<count {
            let d=c.date(byAdding:.day,value:i,to:start)!,key=HealthService.dayKey(d)
            totals[key]=NutritionEngine.daily(meals.map(\.value),on:d).map(json) ?? NSNull()
            entries[key]=meals.filter{c.isDate($0.consumedAt,inSameDayAs:d)}.map { ["id":$0.id.uuidString,"name":$0.name,"category":$0.mealCategory,"totals":json($0.total)] as [String:Any] }
        }
        var data:[String:Any]=["getDailyNutrition":totals,"getMeals":entries,"getGoalSettings":["targets":json(profile.targets),"workingWeight":profile.currentWeight,"targetWeight":profile.targetWeight,"units":profile.preferredUnits,"gainPaceLbPerWeek":profile.gainPace,"goal":"Lean muscle gain; about four upper/lower strength sessions weekly"]]
        if shareHistory {
            data["getNutritionRange"]=["start":HealthService.dayKey(start),"end":HealthService.dayKey(day),"days":totals]
            data["getWeightTrend"]=weights.filter{$0.measuredAt>=start && $0.measuredAt<end}.map{["date":HealthService.dayKey($0.measuredAt),"kg":$0.kilograms] as [String:Any]}
            data["generateWeeklyReport"]=["scope":"Last 30 selected local days; use getNutritionRange/getWorkouts/getStepHistory/getWeightTrend. Daily averages must exclude nulls; partial logged days can be incomplete."]
        }
            data["getWorkouts"]=workouts.filter{$0.startAt>=start && $0.startAt<end}.map{["date":HealthService.dayKey($0.startAt),"type":$0.activityType,"minutes":$0.durationSeconds/60,"source":$0.sourceName] as [String:Any]}
            data["getStepHistory"]=health.filter{($0.day ?? .distantPast)>=start && ($0.day ?? .distantFuture)<end}.map{["date":HealthService.dayKey($0.day!),"steps":$0.steps.map{ $0 as Any } ?? NSNull()] as [String:Any]}
        if let weight=weights.first { data["getLatestWeight"]=["kg":weight.kilograms,"date":HealthService.dayKey(weight.measuredAt)] }
        return data
    }
}
