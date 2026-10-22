import Observation
import Foundation
import Network

@MainActor @Observable final class Connectivity {
    private let monitor=NWPathMonitor()
    var isOnline=true
    init() {
        monitor.pathUpdateHandler={ [weak self] path in
            let available=path.status == .satisfied
            Task { @MainActor in self?.isOnline=available }
        }
        monitor.start(queue:DispatchQueue(label:"Momentum.Connectivity"))
    }
    deinit { monitor.cancel() }
}
