import Combine
import SwiftUI

enum Screen: Hashable {
    case start, home, modes, chapters
    case levels(Int)
    case play, pause, complete, tutorial, endless, workshop, library, editor, profile, editProfile, awards, settings,
        about
}

struct Checkpoints: Codable {
    var campaign: Run?
    var endless: Run?
}

@MainActor final class Hub: ObservableObject {
    @Published var stack: [Screen] = [.start]
    @Published var progress: Progress
    @Published var profile: PlayerProfile
    @Published var photo: UIImage?
    @Published var prefs: Preferences {
        didSet { if let d = try? JSONEncoder().encode(prefs) { defaults.set(d, forKey: "EchoPreferences") } }
    }
    @Published var run: Run?
    @Published var hint: String?
    @Published var working = false
    @Published var problem: String?
    @Published var customs: [Level]
    @Published var draft: Level?
    let levels: [Level]
    let store: PersistenceService
    let profiles: ProfileService
    let defaults: UserDefaults
    private let audio = AudioService()
    private var engine: GameEngine?
    private var saves: Checkpoints
    private var activeSince: Date?
    private var job = UUID()
    var screen: Screen { stack.last ?? .home }
    init(store: PersistenceService = PersistenceService(), defaults: UserDefaults = .standard) {
        self.store = store
        self.defaults = defaults
        profiles = ProfileService(store: store)
        let player = profiles.load()
        profile = player
        photo = profiles.photo(player)
        progress = store.read(Progress.self, "progress") ?? Progress()
        customs = (store.read([Level].self, "workshop") ?? []).filter { LevelValidator.issue($0) == nil }
        saves = store.read(Checkpoints.self, "checkpoints") ?? Checkpoints()
        prefs =
            defaults.data(forKey: "EchoPreferences").flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) }
            ?? Preferences()
        levels = LevelLoader.load()
        if !(0...6).contains(prefs.theme) || !themeUnlocked(prefs.theme) { prefs.theme = 0 }
    }
    var next: Level? { levels.first { progress.results[$0.id] == nil } ?? levels.last }
    var currentCampaign: Level? { saves.campaign.flatMap { saved in levels.first { $0 == saved.level } } ?? next }
    func unlocked(_ l: Level) -> Bool {
        guard let i = levels.firstIndex(where: { $0.id == l.id }) else { return false }
        return i == 0 || progress.results[levels[i - 1].id] != nil || progress.results[l.id] != nil
    }
    func themeUnlocked(_ index: Int) -> Bool {
        index == 0 || levels.filter { $0.chapter == index - 1 && progress.results[$0.id] != nil }.count == 10
    }
    func write<T: Codable>(_ value: T, _ key: String) {
        do { try store.write(value, key) } catch {
            problem = "Your changes could not be saved. Check the available storage and try again."
        }
    }
    func navigate(_ page: Screen) {
        hint = nil
        job = UUID()
        working = false
        stack.append(page)
    }
    func tab(_ page: Screen) {
        stopClock()
        hint = nil
        job = UUID()
        working = false
        stack = [.home]
        if page != .home { stack.append(page) }
    }
    func back() {
        guard stack.count > 1 else {
            tab(.home)
            return
        }
        job = UUID()
        working = false
        hint = nil
        stack.removeLast()
    }
    func start(_ level: Level, restore: Bool = false) {
        guard LevelValidator.issue(level) == nil else {
            problem = "This field could not be opened."
            return
        }
        stopClock()
        let e = GameEngine(level)
        let saved = level.id.hasPrefix("endless-") ? saves.endless : saves.campaign
        if restore, let saved, saved.level == level, e.valid(saved.state), saved.history.allSatisfy(e.valid),
            !e.won(saved.state)
        {
            run = saved
        } else {
            run = Run(level)
        }
        engine = e
        hint = nil
        stack.removeAll { [.play, .pause, .complete].contains($0) }
        navigate(.play)
        activeSince = Date()
        checkpoint()
    }
    func continueCampaign() { if let l = currentCampaign { start(l, restore: true) } }
    func step(_ direction: Direction) {
        guard screen == .play, var r = run, let engine else { return }
        job = UUID()
        working = false
        hint = nil
        let initial = r.state
        let turn = engine.resolve(initial, direction)
        let state = turn.state
        if turn.hitTrap { hint = "Pulse triggered. Both signals returned to their starts." }
        r.history.append(initial)
        r.state = state
        for (board, old, new) in [(engine.a, initial.alpha, state.alpha), (engine.b, initial.beta, state.beta)]
        where old != new {
            let names: [Tile: String] = [
                .portal: "Fold walker", .latch: "Circuit closer", .plate: "Circuit closer", .reverse: "Axis shifter",
                .anchor: "Still life", .rail: "Ferryman",
            ]
            if let name = names[board.tiles[new]] { r.discoveries.insert(name) }
        }
        run = r
        let won = engine.won(state)
        if prefs.sound { audio.play(win: won, volume: prefs.volume) }
        if prefs.haptics { HapticService.fire(win: won) }
        if won {
            stopClock()
            if let finished = run { progress.finish(finished) }
            if r.level.id.hasPrefix("C") { saves.campaign = nil }
            if r.level.id.hasPrefix("endless-") { saves.endless = nil }
            write(progress, "progress")
            write(saves, "checkpoints")
            navigate(.complete)
        } else {
            checkpoint()
        }
    }
    func undo() {
        guard screen == .play else { return }
        job = UUID()
        working = false
        run?.undo()
        hint = nil
        checkpoint()
    }
    func restart() { if let l = run?.level { start(l) } }
    func askHint() {
        guard let engine, let r = run else { return }
        let token = UUID()
        job = token
        working = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { LevelSolver.search(engine, from: r.state) }
                .value
            guard job == token else { return }
            working = false
            switch result {
            case .solved(let path):
                hint = path.first.map { "Move \($0.name.lowercased()) · \(path.count) to alignment" }
            case .impossible: hint = "No route from here. Undo or restart."
            case .limit: hint = "Search limit reached. Try undoing a move."
            }
        }
    }
    func accountTime() {
        guard let since = activeSince else { return }
        let now = Date()
        let dt = max(0, now.timeIntervalSince(since))
        run?.seconds += dt
        progress.totalSeconds += dt
        activeSince = now
    }
    func stopClock() {
        if activeSince != nil {
            accountTime()
            activeSince = nil
            checkpoint()
            write(progress, "progress")
        }
    }
    func tick() {
        if activeSince != nil {
            accountTime()
            checkpoint()
            write(progress, "progress")
        }
    }
    func resumeClock() { if screen == .play { activeSince = Date() } }
    func pause() {
        guard screen == .play else { return }
        stopClock()
        navigate(.pause)
    }
    func resume() {
        back()
        activeSince = Date()
    }
    func checkpoint() {
        guard let r = run else { return }
        if r.level.id.hasPrefix("C") {
            saves.campaign = r
        } else if r.level.id.hasPrefix("endless-") {
            saves.endless = r
        } else {
            return
        }
        write(saves, "checkpoints")
    }
    var hasDrift: Bool { saves.endless != nil }
    func drift(new: Bool) {
        if !new, let saved = saves.endless {
            start(saved.level, restore: true)
            return
        }
        guard !working else { return }
        let seed = UInt64.random(in: 1...UInt64.max)
        let token = UUID()
        job = token
        working = true
        Task {
            let level = await Task.detached(priority: .userInitiated) { LevelGenerator.endless(seed: seed) }.value
            guard job == token else { return }
            working = false
            if let level { start(level) } else { problem = "Could not verify this field. Generate a new one." }
        }
    }
    func leaveField() {
        stopClock()
        stack.removeAll { [.play, .pause, .complete].contains($0) }
        if stack.isEmpty { stack = [.home] }
    }
    func nextField() {
        guard let l = run?.level else { return }
        if l.id.hasPrefix("endless-") {
            drift(new: true)
        } else if let i = levels.firstIndex(of: l), i + 1 < levels.count {
            start(levels[i + 1])
        } else {
            leaveField()
        }
    }
    func resetProgress() {
        stopClock()
        progress = Progress()
        saves = Checkpoints()
        run = nil
        prefs.theme = 0
        write(progress, "progress")
        write(saves, "checkpoints")
    }
    func saveProfile(name: String, image: UIImage?, changed: Bool) {
        do {
            profile = try profiles.save(name: name, image: image, replacing: changed, prior: profile)
            photo = profiles.photo(profile)
            back()
        } catch { problem = "The profile could not be saved. Please try again." }
    }
    func edit(_ level: Level? = nil) {
        draft =
            level
            ?? Level(
                id: "custom-" + UUID().uuidString, name: "Untitled field", chapter: 0,
                alpha: ["......", "....E.", ".A....", "......"], beta: ["......", ".E....", "....A.", "......"], par: 0,
                note: "A local workshop field.")
        navigate(.editor)
    }
    func verifyDraft(test: Bool) {
        guard !working, let snapshot = draft else { return }
        var l = snapshot
        l.name = String(l.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
        if l.name.isEmpty { l.name = "Untitled field" }
        if let issue = LevelValidator.issue(l) {
            problem = issue
            return
        }
        let token = UUID()
        job = token
        working = true
        let engine = GameEngine(l)
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                LevelSolver.search(engine, from: engine.initial)
            }.value
            guard job == token else { return }
            working = false
            switch result {
            case .solved(let path):
                guard draft == snapshot else {
                    problem = "The field changed during verification. Try again."
                    return
                }
                l.par = path.count
                draft = l
                if test {
                    start(l)
                } else {
                    var updated = customs.filter { $0.id != l.id }
                    updated.append(l)
                    do {
                        try store.write(updated, "workshop")
                        customs = updated
                        progress.discoveries.insert("Field architect")
                        write(progress, "progress")
                        stack = [.home, .workshop, .library]
                    } catch { problem = "Your field could not be saved." }
                }
            case .impossible: problem = "The two exits cannot be reached together. Adjust the tiles and test again."
            case .limit: problem = "This field exceeds the search limit. Simplify a mechanism and test again."
            }
        }
    }
}
