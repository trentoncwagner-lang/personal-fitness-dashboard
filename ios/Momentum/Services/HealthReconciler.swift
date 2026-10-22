import Foundation
import SwiftData

// Value fixtures make import behavior testable without permission to the system Health store.
struct WorkoutSample {
    var identifier:String;var sourceBundle:String;var sourceName:String
    var start:Date;var end:Date;var type:String;var duration:Double;var energy:Double?
}
struct WeightSample { var identifier:String;var date:Date;var kilograms:Double;var source:String }
@MainActor enum HealthReconciler {
    static func workouts(samples:[WorkoutSample],deleted:Set<String>,context:ModelContext) throws {
        let saved=try context.fetch(FetchDescriptor<Workout>())
        var index=Dictionary(uniqueKeysWithValues:saved.map{($0.healthKitIdentifier,$0)})
        for key in deleted {if let row=index.removeValue(forKey:key){context.delete(row)}}
        for s in samples {
            let row=index[s.identifier] ?? Workout(healthID:s.identifier,sourceBundle:s.sourceBundle,sourceName:s.sourceName,start:s.start,end:s.end,type:s.type,duration:s.duration,energy:s.energy)
            if row.modelContext == nil {context.insert(row)};index[s.identifier]=row
            row.sourceBundleIdentifier=s.sourceBundle;row.sourceName=s.sourceName;row.startAt=s.start;row.endAt=s.end;row.activityType=s.type;row.durationSeconds=s.duration;row.reportedEnergyKcal=s.energy
            // User notes are retained during source revisions.
        }
    }
    static func weights(samples:[WeightSample],deleted:Set<String>,context:ModelContext) throws {
        let saved=try context.fetch(FetchDescriptor<BodyWeightEntry>())
        var index=Dictionary(uniqueKeysWithValues:saved.map{($0.externalKey,$0)})
        for key in deleted {if let row=index.removeValue(forKey:key){context.delete(row)}}
        for s in samples {
            let row=index[s.identifier] ?? BodyWeightEntry(date:s.date,kg:s.kilograms,source:s.source,healthID:s.identifier)
            if row.modelContext == nil {context.insert(row)};index[s.identifier]=row
            row.measuredAt=s.date;row.kilograms=s.kilograms;row.source=s.source
        }
    }
}
