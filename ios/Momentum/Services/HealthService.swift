import Observation
import Foundation
import HealthKit
import SwiftData

@MainActor @Observable final class HealthService {
    private let store=HKHealthStore()
    private var observers:[HKObserverQuery]=[]
    private var epoch=0
    private var observerContext:ModelContext?
    var refreshing=false
    var message="Connect Apple Health in Settings. Food logging works without Health access."
    var lastRefresh: Date?
    static let steps=HKQuantityType.quantityType(forIdentifier:.stepCount)!
    static let mass=HKQuantityType.quantityType(forIdentifier:.bodyMass)!
    static let energy=HKQuantityType.quantityType(forIdentifier:.activeEnergyBurned)!
    static let distance=HKQuantityType.quantityType(forIdentifier:.distanceWalkingRunning)!
    private var readable: Set<HKObjectType> { [Self.steps,Self.mass,Self.energy,Self.distance,HKObjectType.workoutType()] }
    func authorize(context: ModelContext) async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthFailure.unavailable }
        try await store.requestAuthorization(toShare:[],read:readable)
        // HealthKit does not reveal whether individual read permissions were granted.
        registerObservers(context:context)
        await refresh(context:context)
    }
    func registerObservers(context: ModelContext) {
        guard observers.isEmpty,HKHealthStore.isHealthDataAvailable() else { return }
        observerContext=context
        let registrationEpoch=epoch
        let types:[HKSampleType]=[Self.steps,Self.mass,Self.energy,Self.distance,HKObjectType.workoutType()]
        for type in types {
            let query=HKObserverQuery(sampleType:type,predicate:nil) { [weak self] _,completion,error in
                guard error == nil else { completion();return }
                Task { @MainActor in
                    if let self,self.epoch == registrationEpoch,let context=self.observerContext { await self.refresh(context:context) }
                    completion()
                }
            }
            store.execute(query);observers.append(query)
            store.enableBackgroundDelivery(for:type,frequency:.hourly) { _,_ in }
        }
    }
    func stop() {
        epoch += 1
        observerContext=nil
        for query in observers { store.stop(query) };observers=[]
        store.disableAllBackgroundDelivery { _,_ in }
        message="Health refresh disabled. Previously imported records are retained until deleted."
    }
    func refresh(context: ModelContext) async {
        guard !refreshing,HKHealthStore.isHealthDataAvailable() else { return }
        let generation=epoch
        refreshing=true;defer { refreshing=false }
        do {
            try await syncSamples(type:HKObjectType.workoutType(),metric:"workouts",generation:generation,context:context)
            try await syncSamples(type:Self.mass,metric:"weight",generation:generation,context:context)
            let calendar=Calendar.current,today=calendar.startOfDay(for:Date())
            let start=calendar.date(byAdding:.day,value:-89,to:today)!
            let end=calendar.date(byAdding:.day,value:1,to:today)!
            let stepValues=try await statistics(type:Self.steps,unit:.count(),start:start,end:end)
            let energyValues=try await statistics(type:Self.energy,unit:.kilocalorie(),start:start,end:end)
            let distanceValues=try await statistics(type:Self.distance,unit:.meter(),start:start,end:end)
            guard epoch == generation else {throw CancellationError()}
            let existing=try context.fetch(FetchDescriptor<HealthSyncState>())
            for offset in 0..<90 {
                let date=calendar.date(byAdding:.day,value:offset,to:start)!
                let key="day-\(Self.dayKey(date))"
                let row=existing.first { $0.metricType == key } ?? HealthSyncState(metric:key)
                if row.modelContext == nil { context.insert(row) }
                row.day=date;row.steps=stepValues[date];row.activeEnergy=energyValues[date];row.distanceMeters=distanceValues[date];row.lastRefreshAt=Date();row.syncStatus="Refreshed";row.lastError=nil
            }
            try context.save();lastRefresh=Date()
            message="Refresh completed. Empty metrics may mean no records or unavailable read permission."
        } catch is CancellationError {
            context.rollback()
        } catch {
            context.rollback();message="Health refresh did not finish. Check access in Health and try again. Previously saved data is retained."
        }
    }
    private func statistics(type: HKQuantityType,unit: HKUnit,start: Date,end: Date) async throws -> [Date:Double] {
        try await withCheckedThrowingContinuation { continuation in
            let predicate=HKQuery.predicateForSamples(withStart:start,end:end,options:.strictStartDate)
            let query=HKStatisticsCollectionQuery(quantityType:type,quantitySamplePredicate:predicate,options:.cumulativeSum,anchorDate:start,intervalComponents:DateComponents(day:1))
            query.initialResultsHandler={ _,result,error in
                if let error { continuation.resume(throwing:error);return }
                var values:[Date:Double]=[:]
                result?.enumerateStatistics(from:start,to:end.addingTimeInterval(-1)) { stat,_ in
                    if let sum=stat.sumQuantity() { values[stat.startDate]=sum.doubleValue(for:unit) }
                }
                continuation.resume(returning:values)
            }
            store.execute(query)
        }
    }
    private func syncSamples(type: HKSampleType,metric: String,generation:Int,context: ModelContext) async throws {
        let sync=(try context.fetch(FetchDescriptor<HealthSyncState>())).first { $0.metricType == metric } ?? HealthSyncState(metric:metric)
        if sync.modelContext == nil { context.insert(sync) }
        let anchor: HKQueryAnchor?
        if let data=sync.anchor { anchor=try NSKeyedUnarchiver.unarchivedObject(ofClass:HKQueryAnchor.self,from:data) } else { anchor=nil }
        let result: ([HKSample],[HKDeletedObject],HKQueryAnchor?)=try await withCheckedThrowingContinuation { continuation in
            let query=HKAnchoredObjectQuery(type:type,predicate:nil,anchor:anchor,limit:HKObjectQueryNoLimit) { _,samples,deleted,next,error in
                if let error { continuation.resume(throwing:error) } else { continuation.resume(returning:(samples ?? [],deleted ?? [],next)) }
            }
            store.execute(query)
        }
        guard epoch == generation else {throw CancellationError()}
        let deleted=Set(result.1.map { $0.uuid.uuidString })
        if metric == "workouts" {
            let samples=result.0.compactMap { $0 as? HKWorkout }.map { sample in
                WorkoutSample(identifier:sample.uuid.uuidString,sourceBundle:sample.sourceRevision.source.bundleIdentifier,sourceName:sample.sourceRevision.source.name,start:sample.startDate,end:sample.endDate,type:Self.workoutName(sample.workoutActivityType),duration:sample.duration,energy:sample.statistics(for:Self.energy)?.sumQuantity()?.doubleValue(for:.kilocalorie()))
            }
            try HealthReconciler.workouts(samples:samples,deleted:deleted,context:context)
        } else {
            let samples=result.0.compactMap { $0 as? HKQuantitySample }.map { sample in
                WeightSample(identifier:sample.uuid.uuidString,date:sample.startDate,kilograms:sample.quantity.doubleValue(for:.gramUnit(with:.kilo)),source:sample.sourceRevision.source.name)
            }
            try HealthReconciler.weights(samples:samples,deleted:deleted,context:context)
        }
        sync.anchor=try result.2.map { try NSKeyedArchiver.archivedData(withRootObject:$0,requiringSecureCoding:true) }
        sync.lastRefreshAt=Date();sync.syncStatus="Refreshed";sync.lastError=nil
        try context.save() // samples and the anchor are committed together
    }
    static func dayKey(_ date: Date) -> String { let f=DateFormatter();f.calendar=Calendar(identifier:.gregorian);f.locale=Locale(identifier:"en_US_POSIX");f.timeZone = .current;f.dateFormat="yyyy-MM-dd";return f.string(from:date) }
    static func workoutName(_ type: HKWorkoutActivityType) -> String {
        switch type { case .traditionalStrengthTraining,.functionalStrengthTraining: "Strength training";case .running:"Running";case .walking:"Walking";case .cycling:"Cycling";case .swimming:"Swimming";case .yoga:"Yoga";default:"Workout" }
    }
}
enum HealthFailure: LocalizedError { case unavailable;var errorDescription: String? { "Apple Health is unavailable on this device. Continue with manual logging." } }
