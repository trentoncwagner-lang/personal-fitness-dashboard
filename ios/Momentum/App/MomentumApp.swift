import SwiftUI
import SwiftData

@main struct MomentumApp: App {
    private let container: ModelContainer
    init() {
        do {
            let schema=Schema(versionedSchema:MomentumSchemaV1.self)
            let config=ModelConfiguration("Momentum",schema:schema,isStoredInMemoryOnly:false,cloudKitDatabase:.none)
            container=try ModelContainer(for:schema,migrationPlan:MomentumMigrationPlan.self,configurations:[config])
        } catch { fatalError("Local database could not open. Do not delete the app; preserve its data and contact support.") }
    }
    var body: some Scene { WindowGroup { RootView().preferredColorScheme(.dark).tint(Theme.accent) }.modelContainer(container) }
}
