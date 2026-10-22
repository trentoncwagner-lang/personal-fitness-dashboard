import Foundation
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct JSONDocument:FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data:Data
    init(data:Data){self.data=data}
    init(configuration:ReadConfiguration) throws { data=configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}
@MainActor enum DataExport {
    static func data(context:ModelContext) throws -> Data {
        let meals=try context.fetch(FetchDescriptor<Meal>()),weights=try context.fetch(FetchDescriptor<BodyWeightEntry>()),workouts=try context.fetch(FetchDescriptor<Workout>()),health=try context.fetch(FetchDescriptor<HealthSyncState>()),messages=try context.fetch(FetchDescriptor<AIInteraction>()),settings=try context.fetch(FetchDescriptor<UserSettings>())
        func date(_ d:Date)->String { ISO8601DateFormatter().string(from:d) }
        func optional(_ value:Any?)->Any { value ?? NSNull() }
        let payload:[String:Any]=[
            "schemaVersion":1,"exportedAt":date(Date()),"note":"Private health data. Photos are base64 JPEG. Proxy credentials are excluded. Dates use UTC instants; daily views use the device calendar timezone.",
            "settings":settings.map { ["currentWeight":$0.currentWeight,"targetWeight":$0.targetWeight,"calories":$0.dailyCalorieTarget,"protein":$0.dailyProteinTarget,"carbs":$0.dailyCarbTarget,"fat":$0.dailyFatTarget,"units":$0.preferredUnits,"timezone":$0.timezone,"gainPaceLbPerWeek":$0.gainPace,"reportPreference":$0.reportPreference,"healthEnabled":$0.healthEnabled,"aiEnabled":$0.aiEnabled,"reminders":["meal":$0.mealReminder,"weight":$0.weightReminder,"protein":$0.proteinReminder,"weekly":$0.weeklyReminder]] as [String:Any] },
            "meals":meals.map { meal in ["id":meal.id.uuidString,"name":meal.name,"category":meal.mealCategory,"consumedAt":date(meal.consumedAt),"createdAt":date(meal.createdAt),"updatedAt":date(meal.updatedAt),"photoBase64":optional(meal.photo?.base64EncodedString()),"notes":meal.notes,"method":meal.loggingMethod,"source":meal.nutritionSource,"reviewed":meal.reviewedByUser,"favorite":meal.favorite,"demo":meal.isDemo,"items":meal.items.map { item in ["id":item.id.uuidString,"name":item.name,"quantity":item.quantity,"unit":item.servingUnit,"referenceServing":item.referenceServing,"calories":item.calories,"protein":item.proteinGrams,"carbs":item.carbsGrams,"fat":item.fatGrams,"source":item.nutritionSource,"confidence":item.confidence,"assumptions":item.assumptions] as [String:Any] }] as [String:Any] },
            "weights":weights.map { ["id":$0.id.uuidString,"measuredAt":date($0.measuredAt),"kg":$0.kilograms,"source":$0.source,"externalKey":$0.externalKey,"createdAt":date($0.createdAt)] as [String:Any] },
            "workouts":workouts.map { ["id":$0.id.uuidString,"healthKitID":$0.healthKitIdentifier,"sourceName":$0.sourceName,"sourceBundle":$0.sourceBundleIdentifier,"start":date($0.startAt),"end":date($0.endAt),"type":$0.activityType,"seconds":$0.durationSeconds,"reportedKcal":optional($0.reportedEnergyKcal),"notes":$0.notes] as [String:Any] },
            "healthSync":health.map { ["metric":$0.metricType,"lastRefresh":optional($0.lastRefreshAt.map(date)),"day":optional($0.day.map(date)),"steps":optional($0.steps),"activeEnergy":optional($0.activeEnergy),"distanceMeters":optional($0.distanceMeters),"status":$0.syncStatus,"error":optional($0.lastError)] as [String:Any] },
            "conversations":messages.map { ["id":$0.id.uuidString,"createdAt":date($0.createdAt),"role":$0.role,"content":$0.content,"relatedEntities":$0.relatedEntityIdentifiers] as [String:Any] }
        ]
        return try JSONSerialization.data(withJSONObject:payload,options:[.prettyPrinted,.sortedKeys])
    }
    static func deleteAll(context:ModelContext) throws {
        try context.delete(model:Meal.self);try context.delete(model:FoodItem.self);try context.delete(model:BodyWeightEntry.self);try context.delete(model:Workout.self);try context.delete(model:HealthSyncState.self);try context.delete(model:AIInteraction.self);try context.delete(model:UserSettings.self);try context.save()
    }
}
