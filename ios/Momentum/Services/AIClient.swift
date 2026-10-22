import Foundation
import Security
import FitnessCore

protocol NutritionAIProvider {
    func analyze(description:String,image:Data?) async throws -> MealEstimate
    func assistant(message:String,context:[String:Any]) async throws -> AssistantResponse
}
struct EstimatedFood:Codable {
    let name:String;let quantity:Double;let servingUnit:String
    let calories:Double;let protein:Double;let carbs:Double;let fat:Double
    let confidence:String;let assumptions:String
    func value(source:String) -> FoodValue { .init(name:name,quantity:quantity,servingUnit:servingUnit,nutrients:.init(calories:calories,protein:protein,carbs:carbs,fat:fat),source:source,confidence:confidence,assumptions:assumptions) }
}
struct MealEstimate:Codable {
    let name:String;let items:[EstimatedFood];let notes:String;let clarification:String
    func draft(method:String,photo:Data? = nil) throws -> MealDraft {
        let source=method == "Barcode" ? "Open Food Facts (crowdsourced, unverified)":"AI estimate (not official nutrition)"
        let values=items.map { $0.value(source:source) }
        guard !name.isEmpty,name.count<=200,!values.isEmpty,values.count<=30,values.allSatisfy(\.isValid) else { throw AIFailure.invalid }
        return MealDraft(name:name,items:values,notes:[notes,clarification].filter{!$0.isEmpty}.joined(separator:"\n"),method:method,photo:photo)
    }
}
struct AssistantProposal:Codable,Identifiable {
    let id:String;let kind:String;let estimate:MealEstimate?;let goals:Nutrients?;let entryId:String?
}
struct AssistantResponse:Codable { let answer:String;let proposals:[AssistantProposal] }
struct ChatTurn {var role:String;var content:String}
struct AIClient:NutritionAIProvider {
    let base:URL
    let token:String
    init(profile:UserSettings) throws {
        guard profile.aiEnabled,let url=URL(string:profile.proxyURL),url.scheme=="https",url.host != nil,url.user==nil,url.password==nil,url.query==nil,url.fragment==nil,let token=try SecureToken.read(),!token.isEmpty else { throw AIFailure.configuration }
        self.base=url;self.token=token
    }
    func post<T:Decodable>(_ route:String,body:[String:Any]) async throws -> T {
        var request=URLRequest(url:base.appendingPathComponent(route));request.httpMethod="POST";request.timeoutInterval=180
        request.setValue("Bearer \(token)",forHTTPHeaderField:"Authorization");request.setValue("application/json",forHTTPHeaderField:"Content-Type");request.httpBody=try JSONSerialization.data(withJSONObject:body)
        let (data,response)=try await URLSession.shared.data(for:request)
        guard let response=response as? HTTPURLResponse else { throw AIFailure.invalid }
        guard (200..<300).contains(response.statusCode) else {
            let message=(try? JSONDecoder().decode(ProxyError.self,from:data))?.error ?? "Service unavailable. Nothing was saved."
            throw AIFailure.server(message)
        }
        return try JSONDecoder().decode(T.self,from:data)
    }
    func analyze(description:String,image:Data?) async throws -> MealEstimate {
        var body:[String:Any]=["description":description]
        if let image { body["image"]="data:image/jpeg;base64,\(image.base64EncodedString())" }
        return try await post("analyze",body:body)
    }
    func barcode(_ value:String) async throws -> MealEstimate { try await post("barcode",body:["barcode":value]) }
    func assistant(message:String,context:[String:Any]) async throws -> AssistantResponse { try await assistant(message:message,context:context,history:[]) }
    func assistant(message:String,context:[String:Any],history:[ChatTurn]) async throws -> AssistantResponse { try await post("assistant",body:["message":message,"context":context,"history":history.map{["role":$0.role,"content":$0.content]}]) }
}
struct ProxyError:Decodable { let error:String }
enum AIFailure:LocalizedError {
    case configuration,invalid,server(String)
    var errorDescription:String? { switch self { case .configuration:"Enable AI and configure your HTTPS proxy URL and private access token in Settings. Manual logging remains available.";case .invalid:"The response could not be validated. No meal was saved.";case .server(let message):message } }
}
enum SecureToken {
    private static var query:[String:Any] { [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"Momentum.PrivateProxy",kSecAttrAccount as String:"access"] }
    static func read() throws -> String? {
        var q=query;q[kSecReturnData as String]=true;q[kSecMatchLimit as String]=kSecMatchLimitOne
        var result:CFTypeRef?;let status=SecItemCopyMatching(q as CFDictionary,&result)
        if status==errSecItemNotFound{return nil};guard status==errSecSuccess,let data=result as? Data else { throw AIFailure.configuration }
        return String(data:data,encoding:.utf8)
    }
    static func save(_ token:String) throws {
        if token.isEmpty { clear();return }
        let data=Data(token.utf8),status=SecItemUpdate(query as CFDictionary,[kSecValueData as String:data] as CFDictionary)
        if status==errSecItemNotFound { var q=query;q[kSecValueData as String]=data;q[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly;guard SecItemAdd(q as CFDictionary,nil)==errSecSuccess else { throw AIFailure.configuration } }
        else if status != errSecSuccess { throw AIFailure.configuration }
    }
    static func clear() { SecItemDelete(query as CFDictionary) }
}
