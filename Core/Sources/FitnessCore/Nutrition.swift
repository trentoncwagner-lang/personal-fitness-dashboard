import Foundation

public struct Nutrients: Codable, Equatable, Sendable {
    public var calories: Double
    public var protein: Double
    public var carbs: Double
    public var fat: Double
    public init(calories: Double = 0, protein: Double = 0, carbs: Double = 0, fat: Double = 0) {
        self.calories = calories; self.protein = protein; self.carbs = carbs; self.fat = fat
    }
    public static let zero = Nutrients()
    public static func + (l: Self, r: Self) -> Self { .init(calories: l.calories+r.calories, protein: l.protein+r.protein, carbs: l.carbs+r.carbs, fat: l.fat+r.fat) }
    public static func - (l: Self, r: Self) -> Self { .init(calories: l.calories-r.calories, protein: l.protein-r.protein, carbs: l.carbs-r.carbs, fat: l.fat-r.fat) }
    public func scaled(by amount: Double) -> Self { .init(calories: calories*amount, protein: protein*amount, carbs: carbs*amount, fat: fat*amount) }
    public var isValid: Bool { [calories, protein, carbs, fat].allSatisfy { $0.isFinite && $0 >= 0 && $0 <= 100_000 } }
    public var macroEnergy: Double { protein*4 + carbs*4 + fat*9 }
}
public struct FoodValue: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var quantity: Double
    public var servingUnit: String
    public var nutrients: Nutrients // per reference serving, never a second model-generated total
    public var source: String
    public var confidence: String
    public var assumptions: String
    public init(id: UUID = UUID(), name: String, quantity: Double = 1, servingUnit: String = "serving", nutrients: Nutrients, source: String = "Manual entry", confidence: String = "User supplied", assumptions: String = "") {
        self.id=id; self.name=name; self.quantity=quantity; self.servingUnit=servingUnit; self.nutrients=nutrients; self.source=source; self.confidence=confidence; self.assumptions=assumptions
    }
    public var total: Nutrients { nutrients.scaled(by: quantity) }
    public var isValid: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 200 && quantity.isFinite && quantity > 0 && quantity <= 1000 && nutrients.isValid }
}
public struct MealValue: Codable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public var items: [FoodValue]
    public init(id: UUID = UUID(), date: Date, items: [FoodValue]) { self.id=id; self.date=date; self.items=items }
    public var total: Nutrients { items.reduce(.zero) { $0 + $1.total } }
}
public enum NutritionEngine {
    public static func daily(_ meals: [MealValue], on date: Date, calendar: Calendar = .current) -> Nutrients? {
        let entries = meals.filter { calendar.isDate($0.date, inSameDayAs: date) }
        return entries.isEmpty ? nil : entries.reduce(.zero) { $0 + $1.total }
    }
    public static func remaining(target: Nutrients, consumed: Nutrients) -> Nutrients { target-consumed }
    public static func observedAverage(_ values: [Nutrients?]) -> (value: Nutrients?, days: Int) {
        let actual = values.compactMap { $0 }
        return (actual.isEmpty ? nil : actual.reduce(.zero,+).scaled(by: 1/Double(actual.count)),actual.count)
    }
}
public struct WeightValue: Codable, Sendable {
    public var date: Date
    public var kilograms: Double
    public init(date: Date, kilograms: Double) { self.date=date; self.kilograms=kilograms }
    public static func kilograms(pounds: Double) -> Double { pounds * 0.45359237 }
    public static func pounds(kilograms: Double) -> Double { kilograms / 0.45359237 }
}
public enum TrendEngine {
    // Average each measured day first so frequent same-day weigh-ins do not dominate.
    public static func weightAverage(_ weights: [WeightValue], from start: Date, to end: Date, calendar: Calendar = .current) -> Double? {
        let grouped = Dictionary(grouping: weights.filter { $0.date >= start && $0.date < end }, by: { calendar.startOfDay(for: $0.date) })
        let days = grouped.values.map { entries in entries.reduce(0) { $0 + $1.kilograms } / Double(entries.count) }
        return days.isEmpty ? nil : days.reduce(0,+)/Double(days.count)
    }
    public static func rollingAverage(_ weights: [WeightValue], on date: Date, calendar: Calendar = .current) -> Double? {
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))!
        let start = calendar.date(byAdding: .day, value: -7, to: end)!
        return weightAverage(weights, from:start, to:end, calendar:calendar)
    }
    // Least-squares rate across observed daily means; do not infer from two adjacent weigh-ins.
    public static func weeklyRate(_ weights:[WeightValue],calendar:Calendar = .current) -> Double? {
        let grouped=Dictionary(grouping:weights,by:{calendar.startOfDay(for:$0.date)})
        let dates=grouped.keys.sorted()
        guard dates.count>=3,let first=dates.first,let last=dates.last,(calendar.dateComponents([.day],from:first,to:last).day ?? 0) >= 7 else{return nil}
        let points=dates.map { day -> (Double,Double) in
            let values=grouped[day]!
            return (Double(calendar.dateComponents([.day],from:first,to:day).day!),values.reduce(0){$0+$1.kilograms}/Double(values.count))
        }
        let mx=points.reduce(0){$0+$1.0}/Double(points.count),my=points.reduce(0){$0+$1.1}/Double(points.count)
        let denominator=points.reduce(0){$0+($1.0-mx)*($1.0-mx)}
        return denominator>0 ? points.reduce(0){$0+($1.0-mx)*($1.1-my)}/denominator*7:nil
    }

}
