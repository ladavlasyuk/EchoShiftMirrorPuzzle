import Foundation
import XCTest
@testable import Echo_Shift_Drift

nonisolated enum StubOutcome: Sendable {
    case response(Int, Data)
    case failure(URLError.Code)
}

nonisolated final class StubControl: @unchecked Sendable {
    private let lock = NSLock()
    private var outcome: StubOutcome = .response(200, Data())
    private var requests: [URLRequest] = []

    func configure(_ value: StubOutcome) {
        lock.lock()
        defer { lock.unlock() }
        outcome = value
        requests = []
    }

    func record(_ request: URLRequest) -> StubOutcome {
        lock.lock()
        defer { lock.unlock() }
        requests.append(request)
        return outcome
    }

    var recorded: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return requests
    }
}

nonisolated final class TransportStub: URLProtocol, @unchecked Sendable {
    static let control = StubControl()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        switch Self.control.record(request) {
        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        case .response(let status, let body):
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["Cache-Control": "public, max-age=3600"])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .allowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() { }
}


@MainActor
final class BrowserTests: XCTestCase {
    func testStartupTransportAndRouting() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = EntryStore(storage: defaults)
        let config = RequestPolicy.configuration()
        config.protocolClasses = [TransportStub.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        func launch() -> StartupViewModel {
            StartupViewModel(store: store, client: EntryClient(session: session), parameters: SystemParameters.current)
        }
        defaults.set(Data("corrupt".utf8), forKey: "savedEntry")
        for outcome: StubOutcome in [.failure(.timedOut), .failure(.notConnectedToInternet), .response(500, Data()), .response(200, Data("native".utf8)), .response(200, Data("t#http://example.test".utf8))] {
            TransportStub.control.configure(outcome)
            let model = launch()
            await model.start()
            XCTAssertEqual(model.route, .game)
            XCTAssertNil(store.load())
        }
        let address = "https://example.test/path#section"
        TransportStub.control.configure(.response(200, Data(("token#" + address).utf8)))
        let first = launch()
        async let start: Void = first.start()
        await first.start()
        await start
        XCTAssertEqual(first.route, .content(address))
        XCTAssertEqual(store.load(), SavedEntry(token: "token", address: address))
        XCTAssertEqual(TransportStub.control.recorded.count, 1)
        let request = try XCTUnwrap(TransportStub.control.recorded.first)
        let components = try XCTUnwrap(URLComponents(url: XCTUnwrap(request.url), resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.host, "gtappinfo.top")
        XCTAssertEqual(components.path, "/ios-vdm-35/server.php")
        XCTAssertEqual(components.queryItems, [URLQueryItem(name: "token", value: Data(SystemParameters.current.payload.utf8).base64EncodedString())])
        TransportStub.control.configure(.failure(.notConnectedToInternet))
        let next = launch()
        XCTAssertEqual(next.route, .content(address))
        await next.start()
        XCTAssertTrue(TransportStub.control.recorded.isEmpty)
    }
}
