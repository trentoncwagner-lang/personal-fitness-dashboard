import XCTest
import SwiftData
import FitnessCore
@testable import Momentum

@MainActor final class PersistenceTests:XCTestCase {
    func container(inMemory:Bool=true,url:URL?=nil) throws -> ModelContainer {
        let schema=Schema(versionedSchema:MomentumSchemaV1.self)
        let config:ModelConfiguration
        if let url { config=ModelConfiguration(schema:schema,url:url) } else { config=ModelConfiguration(schema:schema,isStoredInMemoryOnly:inMemory) }
        return try ModelContainer(for:schema,migrationPlan:MomentumMigrationPlan.self,configurations:[config])
    }
    func testMealPersistsAcrossReopenAndDeletionCascades() throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:directory)}
        let url=directory.appendingPathComponent("test.store")
        let id=UUID()
        do {
            let c=try container(inMemory:false,url:url),context=c.mainContext
            context.insert(Meal(id:id,name:"Breakfast",category:"Breakfast",date:Date(),foods:[.init(name:"Banana",nutrients:.init(calories:105,protein:1,carbs:27))]));try context.save()
        }
        let c=try container(inMemory:false,url:url),context=c.mainContext
        let meals=try context.fetch(FetchDescriptor<Meal>())
        XCTAssertEqual(meals.count,1);XCTAssertEqual(meals[0].id,id);XCTAssertEqual(meals[0].total.calories,105)
        meals[0].items[0].quantity=2;try context.save();XCTAssertEqual(meals[0].total.calories,210)
        context.delete(meals[0]);try context.save();XCTAssertTrue(try context.fetch(FetchDescriptor<FoodItem>()).isEmpty)
    }
    func testDemoIsIsolatedAndExportHasNoCredentials() throws {
        let real=try container(),demo=try DemoData.container()
        XCTAssertTrue(try real.mainContext.fetch(FetchDescriptor<Meal>()).isEmpty)
        let demoMeals=try demo.mainContext.fetch(FetchDescriptor<Meal>())
        XCTAssertEqual(demoMeals.count,5);XCTAssertTrue(demoMeals.allSatisfy(\.isDemo))
        let export=try DataExport.data(context:demo.mainContext)
        let object=try JSONSerialization.jsonObject(with:export) as! [String:Any]
        XCTAssertEqual((object["meals"] as? [Any])?.count,5)
        XCTAssertNil(object["token"]);XCTAssertNil(object["apiKey"])
        let totals=demoMeals.reduce(Nutrients.zero){$0+$1.total}
        XCTAssertEqual(totals.calories,1110);XCTAssertEqual(totals.protein,45);XCTAssertEqual(totals.carbs,137);XCTAssertEqual(totals.fat,45)
        try DataExport.deleteAll(context:demo.mainContext)
        XCTAssertTrue(try demo.mainContext.fetch(FetchDescriptor<Meal>()).isEmpty)
    }
    func testEstimateValidationRejectsInvalidFood() throws {
        let raw="""
        {"name":"Food","items":[{"name":"Food","quantity":-1,"servingUnit":"serving","calories":100,"protein":1,"carbs":20,"fat":1,"confidence":"low","assumptions":"estimate"}],"notes":"","clarification":""}
        """
        let estimate=try JSONDecoder().decode(MealEstimate.self,from:Data(raw.utf8))
        XCTAssertThrowsError(try estimate.draft(method:"AI"))
    }
    func testWorkoutImportIsIdempotentAndReconcilesEditsDeletes() throws {
        let c=try container(),context=c.mainContext,date=Date()
        var fixture=WorkoutSample(identifier:"health-1",sourceBundle:"com.example.lyfta",sourceName:"Lyfta",start:date,end:date.addingTimeInterval(3000),type:"Strength training",duration:3000,energy:242)
        try HealthReconciler.workouts(samples:[fixture,fixture],deleted:[],context:context);try context.save()
        var rows=try context.fetch(FetchDescriptor<Workout>());XCTAssertEqual(rows.count,1)
        rows[0].notes="Upper body";fixture.duration=3072
        try HealthReconciler.workouts(samples:[fixture],deleted:[],context:context);try context.save()
        rows=try context.fetch(FetchDescriptor<Workout>());XCTAssertEqual(rows[0].durationSeconds,3072);XCTAssertEqual(rows[0].notes,"Upper body")
        try HealthReconciler.workouts(samples:[],deleted:["health-1"],context:context);try context.save()
        XCTAssertTrue(try context.fetch(FetchDescriptor<Workout>()).isEmpty)
    }
    func testEmptyReadDoesNotEraseUnchangedSamplesAndWeightDeduplicates() throws {
        let c=try container(),context=c.mainContext
        let sample=WeightSample(identifier:"weight-1",date:Date(),kilograms:61,source:"Health")
        try HealthReconciler.weights(samples:[sample,sample],deleted:[],context:context);try context.save()
        try HealthReconciler.weights(samples:[],deleted:[],context:context);try context.save()
        XCTAssertEqual(try context.fetch(FetchDescriptor<BodyWeightEntry>()).count,1)
        try HealthReconciler.weights(samples:[],deleted:["weight-1"],context:context);try context.save()
        XCTAssertTrue(try context.fetch(FetchDescriptor<BodyWeightEntry>()).isEmpty)
    }

    func testMealConfirmationRetriesDoNotDuplicateAndEditsRequireExplicitRecord() throws {
        let c=try container(),context=c.mainContext,id=UUID(),date=Date()
        let food=FoodValue(name:"Milk",nutrients:.init(calories:150,protein:8))
        let first=try MealRepository.confirm(id:id,editing:nil,name:"Breakfast",category:"Breakfast",date:date,foods:[food],method:"Manual",notes:"",photo:nil,isDemo:false,context:context)
        try context.save()
        _ = try MealRepository.confirm(id:id,editing:nil,name:"Unconfirmed overwrite",category:"Breakfast",date:date,foods:[food],method:"Manual",notes:"",photo:nil,isDemo:false,context:context)
        try context.save();XCTAssertEqual(try context.fetch(FetchDescriptor<Meal>()).count,1);XCTAssertEqual(first.name,"Breakfast")
        var larger=food;larger.quantity=2
        _ = try MealRepository.confirm(id:id,editing:first,name:"Breakfast edited",category:"Breakfast",date:date,foods:[larger],method:"Manual",notes:"Portion corrected",photo:nil,isDemo:false,context:context)
        try context.save();XCTAssertEqual(first.total.calories,300);XCTAssertEqual(try context.fetch(FetchDescriptor<FoodItem>()).count,1)
    }

}
