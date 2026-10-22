import Foundation
import SwiftData
import FitnessCore

@MainActor enum MealRepository {
    // Returns the same record on repeated confirmation of a draft UUID. Only an explicit
    // editing record authorizes mutation of an existing meal.
    static func confirm(id:UUID,editing meal:Meal?,name:String,category:String,date:Date,foods:[FoodValue],method:String,notes:String,photo:Data?,isDemo:Bool,context:ModelContext) throws -> Meal {
        guard !name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,name.count<=200,!foods.isEmpty,foods.count<=100,foods.allSatisfy(\.isValid),date<=Date(),["Breakfast","Lunch","Dinner","Snacks"].contains(category) else {throw MealFailure.invalid}
        let existing=try context.fetch(FetchDescriptor<Meal>()).first{$0.id==id}
        if let meal {
            guard meal.id==id,existing != nil else{throw MealFailure.invalid}
            let old=meal.items,index=Dictionary(uniqueKeysWithValues:meal.items.map{($0.id,$0)})
            let kept=Set(foods.map(\.id))
            meal.items=foods.map {value in
                if let item=index[value.id]{item.apply(value);return item}
                let item=FoodItem(value);context.insert(item);return item
            }
            for item in old where !kept.contains(item.id){context.delete(item)}
            meal.name=name;meal.mealCategory=category;meal.consumedAt=date;meal.loggingMethod=method;meal.notes=notes;meal.photo=photo;meal.updatedAt=Date();meal.reviewedByUser=true;meal.nutritionSource=foods.map(\.source).joined(separator:"; ")
            return meal
        }
        if let existing{return existing}
        let record=Meal(id:id,name:name,category:category,date:date,foods:foods,method:method,notes:notes,photo:photo,isDemo:isDemo)
        context.insert(record);return record
    }
}
enum MealFailure:LocalizedError {case invalid;var errorDescription:String?{"Check the meal name, date, category, positive portions and nonnegative nutrient values, then try again."}}
