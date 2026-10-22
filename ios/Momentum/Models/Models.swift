import Foundation
import SwiftData
import FitnessCore

enum MomentumSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(1,0,0) }
    static var models: [any PersistentModel.Type] { [UserSettings.self,Meal.self,FoodItem.self,BodyWeightEntry.self,Workout.self,HealthSyncState.self,AIInteraction.self] }
}
enum MomentumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [MomentumSchemaV1.self] }
    static var stages: [MigrationStage] { [] } // Add an explicit migration before changing this released schema.
}
@Model final class UserSettings {
    @Attribute(.unique) var id: String = "profile"
    var currentWeight: Double = 135 // preferred display unit; initial working baseline, not a measured entry
    var targetWeight: Double = 150
    var dailyCalorieTarget: Double = 2700
    var dailyProteinTarget: Double = 140
    var dailyCarbTarget: Double = 350
    var dailyFatTarget: Double = 80
    var preferredUnits: String = "lb"
    var timezone: String = TimeZone.current.identifier
    var gainPace: Double = 0.375 // lb per week
    var reportPreference: String = "Recorded days"
    var healthEnabled: Bool = false
    var aiEnabled: Bool = false
    var proxyURL: String = ""
    var onboardingComplete: Bool = false
    var mealReminder: Bool = false
    var weightReminder: Bool = false
    var proteinReminder: Bool = false
    var weeklyReminder: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    init() {}
    var targets: Nutrients { .init(calories:dailyCalorieTarget,protein:dailyProteinTarget,carbs:dailyCarbTarget,fat:dailyFatTarget) }
    var targetKG: Double { preferredUnits == "lb" ? WeightValue.kilograms(pounds:targetWeight) : targetWeight }
    var baselineKG: Double { preferredUnits == "lb" ? WeightValue.kilograms(pounds:currentWeight) : currentWeight }
    func displayWeight(_ kg: Double) -> Double { preferredUnits == "lb" ? WeightValue.pounds(kilograms:kg) : kg }
}
@Model final class Meal {
    @Attribute(.unique) var id: UUID
    var name: String
    var mealCategory: String
    var consumedAt: Date
    var createdAt: Date
    var updatedAt: Date
    @Attribute(.externalStorage) var photo: Data?
    var notes: String
    var loggingMethod: String
    var nutritionSource: String
    var reviewedByUser: Bool
    var favorite: Bool
    var isDemo: Bool
    @Relationship(deleteRule:.cascade, inverse:\FoodItem.meal) var items: [FoodItem] = []
    init(id: UUID = UUID(),name: String, category: String, date: Date, foods: [FoodValue], method: String = "Manual", notes: String = "", photo: Data? = nil, isDemo: Bool = false) {
        self.id=id;self.name=name;mealCategory=category;consumedAt=date;createdAt=Date();updatedAt=Date();self.notes=notes;loggingMethod=method;nutritionSource=foods.map(\.source).joined(separator:"; ");reviewedByUser=true;favorite=false;self.isDemo=isDemo;self.photo=photo
        items=foods.map(FoodItem.init)
    }
    var value: MealValue { .init(id:id,date:consumedAt,items:items.map(\.value)) }
    var total: Nutrients { value.total }
}
@Model final class FoodItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var quantity: Double
    var servingUnit: String
    var calories: Double
    var proteinGrams: Double
    var carbsGrams: Double
    var fatGrams: Double
    var referenceServing: String
    var confidence: String
    var nutritionSource: String
    var assumptions: String
    var meal: Meal?
    init(_ value: FoodValue) {
        id=value.id;name=value.name;quantity=value.quantity;servingUnit=value.servingUnit;calories=value.nutrients.calories;proteinGrams=value.nutrients.protein;carbsGrams=value.nutrients.carbs;fatGrams=value.nutrients.fat;referenceServing="1 \(value.servingUnit)";confidence=value.confidence;nutritionSource=value.source;assumptions=value.assumptions
    }
    func apply(_ value:FoodValue) {
        name=value.name;quantity=value.quantity;servingUnit=value.servingUnit;calories=value.nutrients.calories;proteinGrams=value.nutrients.protein;carbsGrams=value.nutrients.carbs;fatGrams=value.nutrients.fat;referenceServing="1 \(value.servingUnit)";confidence=value.confidence;nutritionSource=value.source;assumptions=value.assumptions
    }
    var value: FoodValue { .init(id:id,name:name,quantity:quantity,servingUnit:servingUnit,nutrients:.init(calories:calories,protein:proteinGrams,carbs:carbsGrams,fat:fatGrams),source:nutritionSource,confidence:confidence,assumptions:assumptions) }
}
@Model final class BodyWeightEntry {
    @Attribute(.unique) var id: UUID
    var measuredAt: Date
    var kilograms: Double
    var source: String
    @Attribute(.unique) var externalKey: String
    var createdAt: Date
    init(id: UUID = UUID(),date: Date,kg: Double,source: String = "Manual",healthID: String? = nil) {
        self.id=id;measuredAt=date;kilograms=kg;self.source=source;externalKey=healthID ?? "manual-\(id.uuidString)";createdAt=Date()
    }
    var value: WeightValue { .init(date:measuredAt,kilograms:kilograms) }
}
@Model final class Workout {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var healthKitIdentifier: String
    var sourceBundleIdentifier: String
    var sourceName: String
    var startAt: Date
    var endAt: Date
    var activityType: String
    var durationSeconds: Double
    var reportedEnergyKcal: Double?
    var notes: String
    init(healthID: String,sourceBundle: String,sourceName: String,start: Date,end: Date,type: String,duration: Double,energy: Double?) {
        id=UUID();healthKitIdentifier=healthID;sourceBundleIdentifier=sourceBundle;self.sourceName=sourceName;startAt=start;endAt=end;activityType=type;durationSeconds=duration;reportedEnergyKcal=energy;notes=""
    }
}
@Model final class HealthSyncState {
    @Attribute(.unique) var metricType: String
    var lastRefreshAt: Date?
    var anchor: Data?
    var syncStatus: String = "Not refreshed"
    var lastError: String?
    // Day-level observed statistics; nil means unavailable, never invent zero.
    var day: Date?
    var steps: Double?
    var activeEnergy: Double?
    var distanceMeters: Double?
    init(metric: String) { metricType=metric }
}
@Model final class AIInteraction {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var role: String
    var content: String
    var relatedEntityIdentifiers: [String]
    init(role: String,content: String,related: [String] = []) { id=UUID();createdAt=Date();self.role=role;self.content=content;relatedEntityIdentifiers=related }
}
