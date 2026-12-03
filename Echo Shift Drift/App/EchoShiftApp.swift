import Combine
import SwiftUI

@main struct EchoShiftApp: App {
    @StateObject private var hub: Hub
    init() {
        #if DEBUG
            if let key = ProcessInfo.processInfo.environment["ECHO_TEST_SESSION"], let id = UUID(uuidString: key) {
                let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
                    id.uuidString, isDirectory: true)
                _hub = StateObject(
                    wrappedValue: Hub(
                        store: PersistenceService(directory: directory),
                        defaults: UserDefaults(suiteName: id.uuidString) ?? .standard))
                return
            }
        #endif
        _hub = StateObject(wrappedValue: Hub())
    }
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(hub).environment(\.locale, Locale(identifier: "en_US")).preferredColorScheme(
                .dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var hub: Hub
    @Environment(\.scenePhase) var phase
    @Environment(\.accessibilityReduceMotion) var reduce
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            Paint.base.ignoresSafeArea()
            VStack(spacing: 0) {
                Group {
                    switch hub.screen {
                    case .start: StartPage()
                    case .home: HomePage()
                    case .modes: ModesPage()
                    case .chapters: AtlasPage()
                    case .levels(let ch): LevelsPage(chapter: ch)
                    case .play: PlayPage()
                    case .pause: IntermissionPage(won: false)
                    case .complete: IntermissionPage(won: true)
                    case .tutorial: TutorialPage()
                    case .endless: DriftPage()
                    case .workshop: WorkshopPage()
                    case .library: LibraryPage()
                    case .editor: EditorPage()
                    case .profile: ProfilePage()
                    case .editProfile: EditProfilePage()
                    case .awards: AwardsPage()
                    case .settings: SettingsPage()
                    case .about: AboutPage()
                    }
                }.id(hub.screen).transition(.opacity).frame(maxWidth: .infinity, maxHeight: .infinity)
                if [.home, .chapters, .profile, .settings].contains(hub.screen) { TabStrip() }
            }
        }
        .animation(reduce || hub.prefs.reduced ? nil : .easeOut(duration: 0.16), value: hub.screen)
        .foregroundColor(Paint.paper).buttonStyle(.plain).tint(Paint.ice)
        .statusBarHidden(true)
        .onChange(of: phase) { p in if p != .active { hub.pause() } }
        .onReceive(timer) { _ in hub.tick() }
        .alert(
            "Field message", isPresented: Binding(get: { hub.problem != nil }, set: { if !$0 { hub.problem = nil } })
        ) {
            Button("OK") { hub.problem = nil }
        } message: {
            Text(hub.problem ?? "")
        }
    }
}
struct StartPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ZStack {
            Plate(number: 1).ignoresSafeArea()
            Color.black.opacity(0.22).ignoresSafeArea()
            VStack(spacing: 14) {
                BrandMark().frame(width: 56, height: 48)
                Text("ECHO SHIFT").font(display(61)).tracking(-3)
                Micro("Spatial puzzle", Paint.paper)
            }
        }.task {
            try? await Task.sleep(nanoseconds: 750_000_000)
            if hub.screen == .start { hub.tab(.home) }
        }
    }
}
struct TabStrip: View {
    @EnvironmentObject var hub: Hub
    let items: [(Screen, String, String)] = [
        (.home, "square.grid.2x2", "Home"), (.chapters, "square.3.layers.3d", "Chapters"),
        (.profile, "person.crop.circle", "Profile"), (.settings, "slider.horizontal.3", "Settings"),
    ]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                let active = hub.screen == item.0
                Button {
                    hub.tab(item.0)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: item.1).font(.system(size: 18, weight: active ? .semibold : .regular))
                        Micro(item.2, active ? Paint.fire : Paint.muted, 9)
                    }
                    .foregroundColor(active ? Paint.fire : Paint.muted).frame(maxWidth: .infinity).frame(height: 55)
                    .contentShape(Rectangle())
                }.accessibilityLabel(item.2)
            }
        }.padding(.top, 5).padding(.horizontal, 12).overlay(
            Rectangle().fill(Paint.line).frame(height: 1), alignment: .top)
    }
}
