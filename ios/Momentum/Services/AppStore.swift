import Observation
import SwiftUI
import SwiftData
import FitnessCore

@MainActor @Observable final class AppStore {
    var error: String?
    var quickAdd: QuickAction?
    var showSettings=false
    var selectedDate=Date()
    var isDemo=false
    var health=HealthService()
    var network=Connectivity()
    func commit(_ context: ModelContext) -> Bool {
        do { try context.save();return true } catch { context.rollback();self.error="Changes could not be saved. Please try again.";return false }
    }
}
enum QuickAction: String,Identifiable,CaseIterable {
    case photo="Scan food", describe="Describe a meal", search="Search food", barcode="Scan a barcode", manual="Manual nutrition entry", weight="Log weight"
    var id: String { rawValue }
    var icon: String { switch self { case .photo: "camera";case .describe:"text.bubble";case .search:"magnifyingglass";case .barcode:"barcode.viewfinder";case .manual:"square.and.pencil";case .weight:"scalemass" } }
}
@MainActor enum DemoData {
    static func container() throws -> ModelContainer {
        let schema=Schema(versionedSchema:MomentumSchemaV1.self)
        let container=try ModelContainer(for:schema,configurations:[ModelConfiguration(schema:schema,isStoredInMemoryOnly:true)])
        let c=container.mainContext,s=UserSettings();s.onboardingComplete=true;c.insert(s)
        var dc=DateComponents();dc.year=2026;dc.month=10;dc.day=21;dc.hour=12
        let date=Calendar.current.date(from:dc)!
        let foods:[(String,Double,Double,Double,Double)]=[("Half bacon breakfast burrito",450,20,40,24),("Half roast beef and cheddar sandwich",430,23,37,21),("Large apple",115,0.5,31,0),("Zero-sugar energy drink",10,0,2,0),("Banana",105,1.5,27,0)]
        // Illustrative working estimates, not product or official nutrition data.
        for (i,f) in foods.enumerated() { c.insert(Meal(name:f.0,category:i==0 ? "Breakfast":"Snacks",date:date,foods:[.init(name:f.0,nutrients:.init(calories:f.1,protein:f.2,carbs:f.3,fat:f.4),source:"DEMO estimate",confidence:"Illustrative")],isDemo:true)) }
        c.insert(Workout(healthID:"demo-workout",sourceBundle:"demo.lyfta",sourceName:"Lyfta · DEMO",start:date,end:date.addingTimeInterval(3072),type:"Strength training",duration:3072,energy:242))
        c.insert(BodyWeightEntry(date:date,kg:WeightValue.kilograms(pounds:135),source:"DEMO"))
        let stats=HealthSyncState(metric:"day-2026-10-21");stats.day=Calendar.current.startOfDay(for:date);stats.steps=8144;stats.lastRefreshAt=date;stats.syncStatus="DEMO";c.insert(stats)
        try c.save();return container
    }
}
