import Foundation
import XCTest
@testable import Echo_Shift_Drift

struct ContentSessionFailure: Error, CustomStringConvertible {
    let description: String
}

@MainActor
final class MemoryCookieStorage: CookieSnapshotStorage {
    var data: Data?
    var writes = 0

    func read() throws -> Data? { data }
    func write(_ data: Data) throws { self.data = data; writes += 1 }
}

@MainActor
final class MemoryCookieJar: ContentCookieJar {
    var values: [HTTPCookie]
    var setCount = 0
    var holdReads = false
    var pending: [CheckedContinuation<[HTTPCookie], Never>] = []

    init(_ values: [HTTPCookie] = []) { self.values = values }

    func allCookies() async -> [HTTPCookie] {
        if holdReads {
            return await withCheckedContinuation { pending.append($0) }
        }
        await Task.yield()
        return values
    }

    func setCookie(_ cookie: HTTPCookie) async {
        setCount += 1
        values.removeAll { $0.name == cookie.name && $0.domain == cookie.domain && $0.path == cookie.path }
        values.append(cookie)
    }
}

@MainActor
final class ContentSessionChecks: XCTestCase {
    static func require(_ condition: Bool, _ message: String) throws {
        if !condition { throw ContentSessionFailure(description: message) }
    }

    static func cookie(_ value: String, attributes: String = "") throws -> HTTPCookie {
        let result = HTTPCookie.cookies(withResponseHeaderFields: ["Set-Cookie": "language=\(value); Path=/; Secure; HttpOnly; SameSite=Lax\(attributes)"], for: URL(string: "https://example.test")!)
        guard let cookie = result.first else { throw ContentSessionFailure(description: "Invalid fixture") }
        return cookie
    }

    static func checkArchive() throws {
        let original = try cookie("fr")
        let data = try CookieSnapshot.encode([original])
        let restored = CookieSnapshot.decode(data)
        try require(restored.count == 1, "Session cookie disappeared")
        let result = restored[0]
        try require(result.value == "fr" && result.name == original.name && result.domain == original.domain && result.path == original.path, "Cookie identity changed")
        try require(result.isSecure && result.isHTTPOnly && result.isSessionOnly, "Cookie flags changed")
        try require(result.sameSitePolicy == original.sameSitePolicy, "Cookie policy changed")
        let expiring = try cookie("de", attributes: "; Max-Age=3600")
        let snapshot = try CookieSnapshot.encode([expiring])
        let expiry = expiring.expiresDate!
        let active = CookieSnapshot.decode(snapshot, now: expiry.addingTimeInterval(-1))
        try require(active.count == 1 && abs(active[0].expiresDate!.timeIntervalSince(expiry)) < 1, "Restoration extended cookie lifetime")
        try require(CookieSnapshot.decode(snapshot, now: expiry.addingTimeInterval(1)).isEmpty, "Expired cookie was restored")
        try require(CookieSnapshot.decode(Data("invalid".utf8)).isEmpty && CookieSnapshot.decode(nil).isEmpty, "Invalid archive was accepted")
        print("PASS: session cookies, identity, security flags, expiry, and invalid archives")
    }

    static func checkRestoration() async throws {
        let storage = MemoryCookieStorage()
        storage.data = try CookieSnapshot.encode([cookie("fr")])
        let jar = MemoryCookieJar()
        let session = CookieSession(jar: jar, storage: storage)
        async let first: Void = session.prepare()
        async let second: Void = session.prepare()
        _ = await (first, second)
        try require(jar.setCount == 1 && jar.values.first?.value == "fr", "Cookies were not restored exactly once before use")
        jar.values = [try cookie("es")]
        await session.capture()
        let nextJar = MemoryCookieJar()
        let next = CookieSession(jar: nextJar, storage: storage)
        await next.prepare()
        try require(nextJar.values.first?.value == "es", "Changed language did not survive a new session")
        let currentJar = MemoryCookieJar([try cookie("en")])
        await CookieSession(jar: currentJar, storage: storage).prepare()
        try require(currentJar.setCount == 0 && currentJar.values.first?.value == "en", "Stale snapshot replaced a current cookie")
        nextJar.values = []
        await next.capture()
        let clearedJar = MemoryCookieJar()
        await CookieSession(jar: clearedJar, storage: storage).prepare()
        try require(clearedJar.values.isEmpty, "Deleted cookie reappeared")
        print("PASS: restore before use, changed language, current cookie precedence, and deletion")
    }

    static func checkConcurrentSnapshots() async throws {
        let storage = MemoryCookieStorage()
        let jar = MemoryCookieJar()
        let session = CookieSession(jar: jar, storage: storage)
        await session.prepare()
        jar.holdReads = true
        let first = Task { await session.capture() }
        for _ in 0..<100 where jar.pending.count < 1 { await Task.yield() }
        let second = Task { await session.capture() }
        for _ in 0..<100 where jar.pending.count < 2 { await Task.yield() }
        try require(jar.pending.count == 2, "Concurrent fixtures did not start")
        jar.pending[1].resume(returning: [try cookie("es")])
        await second.value
        jar.pending[0].resume(returning: [try cookie("ru")])
        await first.value
        try require(CookieSnapshot.decode(storage.data).first?.value == "es" && storage.writes == 1, "An older callback replaced newer cookies")
        print("PASS: out-of-order cookie snapshots preserve the newest values")
    }

    static func checkLocation() throws {
        let suite = "ColorThief.ContentSessionChecks." + UUID().uuidString
        let storage = UserDefaults(suiteName: suite)!
        defer { storage.removePersistentDomain(forName: suite) }
        let initial = "https://example.test/ru"
        let location = ContentLocationStore(initialAddress: initial, storage: storage)
        let model = ContentViewModel(address: initial, location: location)
        try require(model.address == initial, "Initial destination changed")
        model.complete(address: "https://example.test/es")
        let next = ContentViewModel(address: initial, location: ContentLocationStore(initialAddress: initial, storage: storage))
        try require(next.address == "https://example.test/es" && next.entryAddress == initial, "Language path did not survive restart")
        next.complete(address: "https://example.test/")
        try require(location.restore() == "https://example.test/", "English root was replaced with the initial language")
        try require(location.remember("https://example.test/fr?secret=one#fragment") == "https://example.test/fr", "Transient parameters were saved")
        for address in ["https://other.test/es", "http://example.test/es", "https://example.test:8443/es", "not an address"] {
            try require(location.remember(address) == nil, "A different origin was accepted")
        }
        try require(location.restore() == "https://example.test/fr", "Ignored navigation changed the stored address")
        let separate = ContentLocationStore(initialAddress: "https://other.test", storage: storage)
        try require(separate.restore() == "https://other.test", "Different sites shared a location")
        print("PASS: language paths, English root, transient parameters, and origin separation")
    }

    func testCookieAndLocationRestoration() async throws {
        try Self.checkArchive()
        try await Self.checkRestoration()
        try await Self.checkConcurrentSnapshots()
        try Self.checkLocation()
        print("PASS: content session checks completed without launching the iOS application")
    }
}
