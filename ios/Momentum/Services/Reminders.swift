import Foundation
import UserNotifications

@MainActor enum Reminders {
    static func configure(_ settings:UserSettings) async throws {
        let center=UNUserNotificationCenter.current()
        let ids=["meal","weight","protein","weekly"]
        center.removePendingNotificationRequests(withIdentifiers:ids)
        guard settings.mealReminder || settings.weightReminder || settings.proteinReminder || settings.weeklyReminder else {return}
        guard try await center.requestAuthorization(options:[.alert,.sound]) else { throw ReminderFailure.denied }
        let values:[(String,Bool,Int,String)]=[("meal",settings.mealReminder,12,"A moment to record your meal, when you’re ready."),("weight",settings.weightReminder,8,"Your morning weight check-in is ready."),("protein",settings.proteinReminder,19,"Review your logged protein and plan dinner."),("weekly",settings.weeklyReminder,18,"Your weekly progress review is ready.")]
        for (id,enabled,hour,text) in values where enabled {
            let content=UNMutableNotificationContent();content.title="Momentum";content.body=text;content.sound = .default
            var components=DateComponents();components.hour=hour;components.minute=0;if id=="weekly"{components.weekday=1}
            try await center.add(UNNotificationRequest(identifier:id,content:content,trigger:UNCalendarNotificationTrigger(dateMatching:components,repeats:true)))
        }
    }
    static func clear(){UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["meal","weight","protein","weekly"])}
}
enum ReminderFailure:LocalizedError { case denied;var errorDescription:String?{"Notifications are disabled in iPhone Settings. Your fitness settings were saved, but reminders could not be scheduled."} }
