import Foundation
import Combine

@MainActor
final class ContentViewModel: ObservableObject {
    let entryAddress: String
    var restoresSession: Bool { location != nil }
    private(set) var address: String
    private let location: ContentLocationStore?
    @Published private(set) var loading = ContentLoadState()
    @Published private(set) var attempt = 0

    init(address: String, location: ContentLocationStore?) {
        entryAddress = address
        self.location = location
        self.address = location?.restore() ?? address
    }

    func begin() { loading.begin() }
    func complete(address: String? = nil) {
        if let address, let saved = location?.remember(address) { self.address = saved }
        loading.complete()
    }
    func fail(cancelled: Bool = false) { loading.fail(cancelled: cancelled) }
    func dismissFailure() { loading.dismissFailure() }

    func retry() {
        loading.begin()
        attempt += 1
    }
}
