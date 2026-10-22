import SwiftUI
import SwiftData
import FitnessCore

struct NutritionView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.modelContext) private var context
    @Query(sort:\Meal.consumedAt,order:.reverse) private var meals:[Meal]
    var profile:UserSettings
    var body: some View {
        @Bindable var store=store
        List {
            DatePicker("Day",selection:$store.selectedDate,in:...Date(),displayedComponents:.date)
            Section("Recorded meals") {
                let selected=meals.filter { Calendar.current.isDate($0.consumedAt,inSameDayAs:store.selectedDate) }
                if selected.isEmpty { Text("No entries for this day.").foregroundStyle(Theme.muted) }
                ForEach(selected) { meal in NavigationLink { MealDetailView(meal:meal) } label:{MealRow(meal:meal)} }
            }
            Section("Favorites") {
                let favorites=meals.filter(\.favorite)
                if favorites.isEmpty { Text("Save a meal as a favorite from its details.").font(.caption) }
                ForEach(favorites) { meal in Button { duplicate(meal,to:store.selectedDate) } label:{Label("Log \(meal.name)",systemImage:"plus.circle")} }
            }
            Section {
                Button("Copy yesterday’s breakfast") {
                    let yesterday=Calendar.current.date(byAdding:.day,value:-1,to:store.selectedDate)!
                    let breakfast=meals.filter { $0.mealCategory == "Breakfast" && Calendar.current.isDate($0.consumedAt,inSameDayAs:yesterday) }
                    guard !breakfast.isEmpty else { store.error="No breakfast entries were recorded yesterday.";return }
                    for meal in breakfast { duplicate(meal,to:store.selectedDate) }
                }
            }
        }.appBackground().navigationTitle("Nutrition").toolbar { QuickAddMenu() }
    }
    private func duplicate(_ meal:Meal,to date:Date) {
        let foods=meal.items.map { item -> FoodValue in var f=item.value;f.id=UUID();return f }
        context.insert(Meal(name:meal.name,category:meal.mealCategory,date:date,foods:foods,method:"Copied",notes:meal.notes,photo:meal.photo,isDemo:store.isDemo));_ = store.commit(context)
    }
}
struct MealRow: View {
    let meal:Meal
    var body:some View {
        HStack(spacing:12) {
            if let data=meal.photo,let image=UIImage(data:data) { Image(uiImage:image).resizable().scaledToFill().frame(width:44,height:44).clipShape(RoundedRectangle(cornerRadius:9)).accessibilityHidden(true) }
            else { Image(systemName:"fork.knife").foregroundStyle(Theme.carbs).frame(width:35) }
            VStack(alignment:.leading,spacing:5) { Text(meal.name).font(.subheadline.bold());Text("\(meal.mealCategory) · \(meal.consumedAt.formatted(date:.omitted,time:.shortened))\(meal.isDemo ? " · DEMO":"")").font(.caption).foregroundStyle(Theme.muted) }
            Spacer()
            VStack(alignment:.trailing) { Text("\(meal.total.calories.formatted(.number.precision(.fractionLength(0)))) kcal");Text("\(meal.total.protein.formatted(.number.precision(.fractionLength(0)))) g protein").foregroundStyle(Theme.protein) }.font(.caption)
        }.padding(.vertical,5).accessibilityElement(children:.combine)
    }
}
struct MealDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    @Bindable var meal:Meal
    @State private var edit=false
    @State private var delete=false
    var body:some View {
        List {
            MealRow(meal:meal)
            ForEach(meal.items) { item in
                VStack(alignment:.leading,spacing:6) {
                    Text(item.name).font(.headline)
                    Text("\(item.quantity.formatted()) × \(item.referenceServing)")
                    Text("\(item.value.total.calories.formatted()) kcal · P \(item.value.total.protein.formatted()) · C \(item.value.total.carbs.formatted()) · F \(item.value.total.fat.formatted())")
                    Text("Source: \(item.nutritionSource) · \(item.confidence)").font(.caption).foregroundStyle(Theme.muted)
                    if !item.assumptions.isEmpty { Text(item.assumptions).font(.caption).foregroundStyle(Theme.muted) }
                }
            }
            if !meal.notes.isEmpty { Text(meal.notes) }
            Toggle("Favorite meal",isOn:$meal.favorite).onChange(of:meal.favorite) { _,_ in meal.updatedAt=Date();_ = store.commit(context) }
            Button("Edit meal / portions") { edit=true }
            Button("Duplicate for now") {
                let foods=meal.items.map { item -> FoodValue in var f=item.value;f.id=UUID();return f }
                context.insert(Meal(name:meal.name,category:meal.mealCategory,date:Date(),foods:foods,method:"Duplicated",notes:meal.notes,photo:meal.photo,isDemo:store.isDemo));if store.commit(context) { dismiss() }
            }
            Button("Delete meal",role:.destructive) { delete=true }
        }.appBackground().navigationTitle("Meal details")
            .sheet(isPresented:$edit) { NavigationStack { MealEditor(meal:meal) }.environment(store) }
            .confirmationDialog("Delete this meal and its saved photo?",isPresented:$delete,titleVisibility:.visible) { Button("Delete",role:.destructive) { context.delete(meal);if store.commit(context) { dismiss() } } }
    }
}
struct MealDraft: Identifiable {
    var id=UUID();var name="Meal";var items:[FoodValue];var notes="";var method="Manual";var photo:Data?
}
struct MealEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    let meal:Meal?
    @State private var submissionID: UUID
    @State private var name:String
    @State private var category:String
    @State private var date:Date
    @State private var foods:[FoodValue]
    @State private var notes:String
    @State private var photo:Data?
    @State private var saving=false
    private let method:String
    init(meal:Meal? = nil,draft:MealDraft? = nil,date:Date = Date()) {
        self.meal=meal;_submissionID=State(initialValue:meal?.id ?? draft?.id ?? UUID());_name=State(initialValue:draft?.name ?? meal?.name ?? "");_category=State(initialValue:meal?.mealCategory ?? "Breakfast");_date=State(initialValue:meal?.consumedAt ?? date);_foods=State(initialValue:draft?.items ?? meal?.items.map(\.value) ?? [.init(name:"",nutrients:.zero)]);_notes=State(initialValue:draft?.notes ?? meal?.notes ?? "");_photo=State(initialValue:meal?.photo ?? draft?.photo);method=draft?.method ?? meal?.loggingMethod ?? "Manual"
    }
    var body:some View {
        Form {
            if method != "Manual" { Section { Text("Review every item and portion before saving. Nutrition estimates are not exact measurements.").font(.callout).foregroundStyle(Theme.carbs) } }
            Section("Meal") {
                TextField("Meal name",text:$name)
                Picker("Category",selection:$category) { ForEach(["Breakfast","Lunch","Dinner","Snacks"],id:\.self) { Text($0) } }
                DatePicker("Eaten at",selection:$date,in:...Date())
            }
            ForEach($foods) { $food in FoodEditor(food:$food) }
            Section {
                Button("Add another food") { foods.append(.init(name:"",nutrients:.zero)) }
                if foods.count>1 { Button("Remove last food",role:.destructive) { foods.removeLast() } }
            }
            Section("Review total") {
                let total=foods.reduce(Nutrients.zero) { $0+$1.total }
                Text("\(total.calories.formatted()) kcal · \(total.protein.formatted()) g protein")
                Text("\(total.carbs.formatted()) g carbs · \(total.fat.formatted()) g fat")
                TextField("Notes / corrections",text:$notes,axis:.vertical)
            }
            if let photo,let image=UIImage(data:photo) { Section("Photo saved locally") { Image(uiImage:image).resizable().scaledToFit();Button("Remove saved photo",role:.destructive) { self.photo=nil } } }
            Button(meal == nil ? "Confirm and save meal":"Save changes",action:save).disabled(saving || name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !foods.allSatisfy(\.isValid) || foods.isEmpty)
        }.appBackground().navigationTitle(meal == nil ? "Review meal":"Edit meal").toolbar { ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } } }
    }
    private func save() {
        guard !saving,date<=Date(),foods.allSatisfy(\.isValid),!foods.isEmpty else { return };saving=true
        do {
            _ = try MealRepository.confirm(id:submissionID,editing:meal,name:name,category:category,date:date,foods:foods,method:method,notes:notes,photo:photo,isDemo:store.isDemo,context:context)
            if store.commit(context) { dismiss();store.quickAdd=nil } else { saving=false }
        } catch { saving=false;store.error=error.localizedDescription }
    }
}
struct FoodEditor: View {
    @Binding var food:FoodValue
    var body:some View {
        Section("Food · amounts per reference serving") {
            TextField("Food name",text:$food.name)
            HStack { Text("Portion multiplier");Spacer();TextField("Quantity",value:$food.quantity,format:.number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            TextField("Reference serving (e.g. 100 g, sandwich)",text:$food.servingUnit)
            numeric("Calories (kcal)",value:$food.nutrients.calories)
            numeric("Protein (g)",value:$food.nutrients.protein)
            numeric("Carbohydrates (g)",value:$food.nutrients.carbs)
            numeric("Fat (g)",value:$food.nutrients.fat)
            Text("Source: \(food.source) · \(food.confidence)").font(.caption).foregroundStyle(Theme.muted)
            if !food.assumptions.isEmpty { Text(food.assumptions).font(.caption).foregroundStyle(Theme.carbs) }
        }
    }
    private func numeric(_ title:String,value:Binding<Double>) -> some View { HStack { Text(title);Spacer();TextField(title,value:value,format:.number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }.accessibilityElement(children:.contain) }
}
struct WeightEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    var profile:UserSettings
    @State private var value:Double = 0
    @State private var date=Date()
    var body:some View {
        Form {
            Section("Manual measurement") { TextField("Weight (\(profile.preferredUnits))",value:$value,format:.number).keyboardType(.decimalPad);DatePicker("Measured at",selection:$date,in:...Date());Text("Saved locally. This version does not request HealthKit write access.").font(.caption).foregroundStyle(Theme.muted) }
            Button("Save weight") { context.insert(BodyWeightEntry(date:date,kg:profile.preferredUnits == "lb" ? WeightValue.kilograms(pounds:value):value,source:store.isDemo ? "DEMO":"Manual"));if store.commit(context) { dismiss();store.quickAdd=nil } }.disabled(!value.isFinite || value<=0 || value>1500)
        }.appBackground().navigationTitle("Log weight").toolbar { Button("Cancel") { dismiss() } }
    }
}
struct QuickAddView:View {
    let action:QuickAction;let profile:UserSettings
    @Environment(AppStore.self) private var store
    var body:some View {
        switch action { case .manual:MealEditor(date:store.selectedDate);case .weight:WeightEditor(profile:profile);default:IntelligenceEntryView(action:action,profile:profile) }
    }
}
