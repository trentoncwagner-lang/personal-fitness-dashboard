import XCTest
#if MOMENTUM_APP_TESTS
@testable import Momentum
#else
@testable import FitnessCore
#endif
final class NutritionTests: XCTestCase {
    var calendar: Calendar { var c=Calendar(identifier:.gregorian); c.timeZone=TimeZone(identifier:"America/Phoenix")!; return c }
    func date(_ value: String) -> Date { ISO8601DateFormatter().date(from:value)! }
    func testPortionAndLabelCalories() {
        let f=FoodValue(name:"Half sandwich",quantity:0.5,nutrients:.init(calories:570,protein:30,carbs:44,fat:30))
        XCTAssertEqual(f.total.calories,285); XCTAssertEqual(f.total.protein,15)
        XCTAssertNotEqual(f.nutrients.calories,f.nutrients.macroEnergy)
    }
    func testRemainingCanBeNegative() { XCTAssertEqual(NutritionEngine.remaining(target:.init(calories:2700), consumed:.init(calories:2800)).calories,-100) }
    func testMissingDaysAreNotZeros() {
        let result=NutritionEngine.observedAverage([.init(calories:2000),nil,.init(calories:3000)])
        XCTAssertEqual(result.days,2); XCTAssertEqual(result.value?.calories,2500)
        XCTAssertNil(NutritionEngine.observedAverage([nil]).value)
    }
    func testLocalDayAndTimezoneChange() {
        let m=MealValue(date:date("2026-10-22T06:30:00Z"),items:[.init(name:"Banana",nutrients:.init(calories:100))])
        XCTAssertEqual(NutritionEngine.daily([m],on:date("2026-10-21T12:00:00Z"),calendar:calendar)?.calories,100)
        var utc=calendar;utc.timeZone=TimeZone(secondsFromGMT:0)!
        XCTAssertNil(NutritionEngine.daily([m],on:date("2026-10-21T12:00:00Z"),calendar:utc))
    }
    func testEditsAndDeletesRecalculate() {
        var meals=[MealValue(date:Date(),items:[.init(name:"Milk",nutrients:.init(calories:150))])]
        meals[0].items[0].quantity=2
        XCTAssertEqual(NutritionEngine.daily(meals,on:Date())?.calories,300)
        meals.removeAll();XCTAssertNil(NutritionEngine.daily(meals,on:Date()))
    }
    func testWeightConversionAndObservedDayAverage() {
        XCTAssertEqual(WeightValue.pounds(kilograms:WeightValue.kilograms(pounds:135)),135,accuracy:0.0001)
        let weights=[WeightValue(date:date("2026-10-20T12:00:00Z"),kilograms:60),WeightValue(date:date("2026-10-20T13:00:00Z"),kilograms:62),WeightValue(date:date("2026-10-21T12:00:00Z"),kilograms:63)]
        XCTAssertEqual(TrendEngine.rollingAverage(weights,on:date("2026-10-21T12:00:00Z"),calendar:calendar)!,62,accuracy:0.001)
        XCTAssertNil(TrendEngine.rollingAverage([],on:Date()))
    }
    func testInvalidFoodRejected() { XCTAssertFalse(FoodValue(name:"",nutrients:.zero).isValid); XCTAssertFalse(FoodValue(name:"Bad",quantity:-1,nutrients:.zero).isValid) }
    func testRateUsesObservedDaysAndRequiresSpan() {
        let values=[WeightValue(date:date("2026-10-01T12:00:00Z"),kilograms:60),WeightValue(date:date("2026-10-08T12:00:00Z"),kilograms:60.2),WeightValue(date:date("2026-10-15T12:00:00Z"),kilograms:60.4)]
        XCTAssertEqual(TrendEngine.weeklyRate(values,calendar:calendar)!,0.2,accuracy:0.0001)
        XCTAssertNil(TrendEngine.weeklyRate(Array(values.prefix(2)),calendar:calendar))
    }

}
