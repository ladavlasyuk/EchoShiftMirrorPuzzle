import ImageIO
import UIKit
import UniformTypeIdentifiers
import XCTest

@testable import Echo_Shift_Drift

final class EchoShiftTests: XCTestCase {
    private func level(_ a: [String], _ b: [String]) -> Level {
        Level(id: "C01-01", name: "Test", chapter: 0, alpha: a, beta: b, par: 3, note: "")
    }
    private func store() -> PersistenceService {
        PersistenceService(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    }
    func testMirrorAndVerticalMovement() {
        let e = GameEngine(level(["A..", "..E"], ["..A", "E.."]))
        let a = e.step(e.initial, .right)
        XCTAssertEqual(a.alpha, 1)
        XCTAssertEqual(a.beta, 1)
        let b = e.step(a, .down)
        XCTAssertEqual(b.alpha, 4)
        XCTAssertEqual(b.beta, 4)
    }
    func testIndependentWallCollision() {
        let e = GameEngine(level(["A#.", "..E"], ["..A", "E.."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.alpha, 0)
        XCTAssertEqual(n.beta, 1)
    }
    func testPortalTransfersOncePerEntry() {
        let e = GameEngine(level(["Ap..", "..pE"], ["...A", "E..."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.alpha, 6)
        XCTAssertEqual(e.step(n, .down).alpha, 6)
    }
    func testSwitchOpensOppositeDoorOnFollowingTurn() {
        let e = GameEngine(level(["As.E", "...."], ["E.dA", "...."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.switches, 1)
        XCTAssertEqual(n.beta, 3)
        XCTAssertEqual(e.step(n, .right).beta, 2)
    }
    func testPressurePlateChecksPreviousState() {
        let e = GameEngine(level(["Ab.E", "...."], ["E.dA", "...."]))
        let first = e.step(e.initial, .right)
        XCTAssertTrue(e.doorOpen(1, first))
        let second = e.step(first, .right)
        XCTAssertEqual(second.beta, 2)
        XCTAssertFalse(e.doorOpen(1, second))
    }
    func testTrapOnThirdTurnRestoresSignals() {
        let e = GameEngine(level(["AtE", "..."], ["..A", "E.."]))
        var s = e.step(e.initial, .right)
        s = e.step(s, .up)
        XCTAssertEqual(s.phase, 2)
        XCTAssertEqual(e.step(s, .up), e.initial)
    }
    func testIceStopsAtWallAndBound() {
        let e = GameEngine(level(["Aii#", "...E"], [".iiA", "E..."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.alpha, 2)
        XCTAssertEqual(n.beta, 0)
    }
    func testOneWayEntry() {
        let e = GameEngine(level(["A<E", "..."], ["E<A", "..."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.alpha, 0)
        XCTAssertEqual(n.beta, 1)
    }
    func testMovingPlatformAndClock() {
        let e = GameEngine(level(["AmmE", "...."], ["...A", "E..."]))
        let n = e.step(e.initial, .right)
        XCTAssertEqual(n.alpha, 2)
        XCTAssertEqual(n.phase, 1)
        XCTAssertEqual(e.step(n, .up).alpha, 1)
    }
    func testInverterChangesMirrorAxis() {
        let e = GameEngine(level(["Ar.E", "...."], ["...A", "E..."]))
        let n = e.step(e.initial, .right)
        XCTAssertTrue(n.vertical)
        XCTAssertEqual(e.step(n, .right).beta, 3)
    }
    func testAnchorReleasesAfterTwoMoves() {
        let e = GameEngine(level(["Aa.E", "...."], ["...A", "E..."]))
        var s = e.step(e.initial, .right)
        XCTAssertEqual(s.holdA, 2)
        s = e.step(s, .right)
        s = e.step(s, .right)
        XCTAssertEqual(s.alpha, 1)
        XCTAssertEqual(s.holdA, 0)
        XCTAssertEqual(e.step(s, .right).alpha, 2)
    }
    func testUndoRestoresCompleteState() {
        let l = level(["ArE", "..."], ["taA", "E.."])
        let e = GameEngine(l)
        var r = Run(l)
        for d in [Direction.right, .down, .left] {
            r.history.append(r.state)
            r.state = e.step(r.state, d)
        }
        for _ in 0..<3 { r.undo() }
        XCTAssertEqual(r.state, e.initial)
        XCTAssertTrue(r.history.isEmpty)
    }
    func testBothExitsRequired() {
        let e = GameEngine(level(["AE.", "..."], ["E.A", "..."]))
        let one = e.step(e.initial, .right)
        XCTAssertFalse(e.won(one))
        XCTAssertTrue(e.won(FieldState(alpha: e.a.goal, beta: e.b.goal)))
    }
    func testCampaignIsUniqueAndOptimallySolvable() throws {
        let levels = LevelLoader.load()
        XCTAssertEqual(levels.count, 60)
        XCTAssertEqual(Set(levels.map(\.id)).count, 60)
        XCTAssertEqual(Set(levels.map { ($0.alpha + $0.beta).joined(separator: "/") }).count, 60)
        for ch in 0..<6 { XCTAssertEqual(levels.filter { $0.chapter == ch }.count, 10) }
        for l in levels {
            XCTAssertNil(LevelValidator.issue(l), l.id)
            let e = GameEngine(l)
            guard case .solved(let path) = LevelSolver.search(e, from: e.initial) else {
                XCTFail(l.id)
                continue
            }
            XCTAssertEqual(path.count, l.par, l.id)
            XCTAssertTrue(e.won(path.reduce(e.initial) { e.step($0, $1) }), l.id)
        }
    }
    func testGeneratorReproducibleAndSolvable() throws {
        var layouts = Set<[String]>()
        for seed in 100...104 {
            let l = try XCTUnwrap(LevelGenerator.endless(seed: UInt64(seed)))
            let e = GameEngine(l)
            guard case .solved(let path) = LevelSolver.search(e, from: e.initial) else {
                XCTFail()
                return
            }
            XCTAssertEqual(path.count, l.par)
            layouts.insert(l.alpha + l.beta)
        }
        XCTAssertEqual(layouts.count, 5)
        XCTAssertEqual(LevelGenerator.endless(seed: 101), LevelGenerator.endless(seed: 101))
    }
    func testEditorValidationAndUnsolvableField() {
        XCTAssertNotNil(LevelValidator.issue(level(["ApE", "..."], ["A..", "..E"])))
        XCTAssertNotNil(LevelValidator.issue(level(["A..", "..E"], ["A..", ".E"])))
        XCTAssertNotNil(LevelValidator.issue(level(["AmE", "..."], ["A..", "..E"])))
        let e = GameEngine(level(["A#E", ".#."], ["A..", "..E"]))
        if case .impossible = LevelSolver.search(e, from: e.initial) {} else { XCTFail() }
    }
    func testProgressRoundTripAndBackupRecovery() throws {
        let store = store()
        var p = Progress()
        p.results["C01-01"] = Record(moves: 3, seconds: 10)
        try store.write(p, "progress")
        p.totalSeconds = 13
        try store.write(p, "progress")
        XCTAssertEqual(store.read(Progress.self, "progress"), p)
        try Data([0, 5, 9]).write(to: store.directory.appendingPathComponent("progress.json"))
        XCTAssertEqual(store.read(Progress.self, "progress")?.results, p.results)
    }
    func testProfilePhotoStorageReplacementAndRemoval() throws {
        let service = ProfileService(store: store())
        XCTAssertEqual(service.load().name, "Player")
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format).image { c in
            UIColor.cyan.setFill()
            c.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
        }
        let p = try service.save(name: "  Vega ", image: image, replacing: true, prior: service.load())
        XCTAssertEqual(service.load().name, "Vega")
        XCTAssertEqual(service.photo(p)?.size.width, 512)
        let q = try service.save(name: "Signal", image: image, replacing: true, prior: p)
        XCTAssertNotEqual(p.portrait, q.portrait)
        XCTAssertNil(service.photo(p))
        let removed = try service.save(name: "Signal", image: nil, replacing: true, prior: q)
        XCTAssertNil(service.photo(removed))
        XCTAssertEqual(service.load(), removed)
    }
    func testPortraitOrientationZoomAndEdgeClamping() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let wide = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200), format: format).image { c in
            UIColor.red.setFill()
            c.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            UIColor.blue.setFill()
            c.fill(CGRect(x: 200, y: 0, width: 200, height: 200))
        }
        let bytes = NSMutableData()
        let out = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(out, try XCTUnwrap(wide.cgImage), [kCGImagePropertyOrientation: 6] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(out))
        let upright = try PortraitCrop.decode(bytes as Data)
        XCTAssertEqual(upright.size, CGSize(width: 200, height: 400))
        XCTAssertEqual(upright.imageOrientation, .up)
        XCTAssertThrowsError(try PortraitCrop.decode(Data([1, 2, 3])))
        XCTAssertEqual(
            PortraitCrop.clamp(CGSize(width: 999, height: 999), image: wide, side: 100, zoom: 1),
            CGSize(width: 50, height: 0))
        let left = PortraitCrop.render(wide, side: 100, zoom: 2, offset: CGSize(width: 150, height: 0))
        let right = PortraitCrop.render(wide, side: 100, zoom: 2, offset: CGSize(width: -150, height: 0))
        XCTAssertEqual(left.size, CGSize(width: 512, height: 512))
        func pixel(_ img: UIImage) throws -> [UInt8] {
            var bytes = [UInt8](repeating: 0, count: 4)
            let ctx = try XCTUnwrap(
                CGContext(
                    data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.draw(try XCTUnwrap(img.cgImage), in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return bytes
        }
        XCTAssertGreaterThan(try pixel(left)[0], 245)
        XCTAssertGreaterThan(try pixel(right)[2], 245)
    }
    @MainActor func testCheckpointRestoreUnlockAndProfilePreservingReset() throws {
        let persistence = store()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: UUID().uuidString))
        let h = Hub(store: persistence, defaults: defaults)
        let l = try XCTUnwrap(h.levels.first)
        h.prefs.sound = false
        h.prefs.haptics = false
        h.start(l)
        h.step(.right)
        h.pause()
        let other = Hub(store: persistence, defaults: defaults)
        other.continueCampaign()
        XCTAssertEqual(other.run?.history.count, 1)
        XCTAssertEqual(other.run?.state, h.run?.state)
        other.step(.right)
        other.step(.up)
        XCTAssertEqual(other.screen, .complete)
        XCTAssertEqual(other.progress.campaignCount, 1)
        XCTAssertTrue(other.unlocked(other.levels[1]))
        let restored = Hub(store: persistence, defaults: defaults)
        XCTAssertEqual(restored.progress.campaignCount, 1)
        restored.saveProfile(name: "Vega", image: nil, changed: false)
        restored.resetProgress()
        XCTAssertEqual(restored.profile.name, "Vega")
        XCTAssertEqual(restored.progress.campaignCount, 0)
    }
    @MainActor func testEntireCampaignUnlocksAllChaptersAndThemes() throws {
        let persistence = store()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: UUID().uuidString))
        let hub = Hub(store: persistence, defaults: defaults)
        hub.prefs.sound = false
        hub.prefs.haptics = false
        hub.continueCampaign()
        for level in hub.levels {
            XCTAssertTrue(hub.unlocked(level))
            XCTAssertEqual(hub.run?.level.id, level.id)
            let engine = GameEngine(level)
            guard case .solved(let path) = LevelSolver.search(engine, from: engine.initial) else {
                XCTFail(level.id)
                return
            }
            for direction in path { hub.step(direction) }
            XCTAssertEqual(hub.screen, .complete)
            XCTAssertEqual(hub.progress.results[level.id]?.moves, level.par)
            hub.nextField()
        }
        let restored = Hub(store: persistence, defaults: defaults)
        XCTAssertEqual(restored.progress.percent, 100)
        XCTAssertEqual(restored.progress.campaignCount, 60)
        for theme in 0...6 { XCTAssertTrue(restored.themeUnlocked(theme)) }
    }

}
