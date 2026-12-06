import Combine
import SwiftUI

@main struct EchoShiftApp: App {
    @UIApplicationDelegateAdaptor(AppOrientation.self) private var orientation
    @StateObject private var hub: Hub
    @StateObject private var startup: StartupViewModel
    init() {
        #if DEBUG
            if let key = ProcessInfo.processInfo.environment["ECHO_TEST_SESSION"], let id = UUID(uuidString: key) {
                let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
                    id.uuidString, isDirectory: true)
                let defaults = UserDefaults(suiteName: id.uuidString) ?? .standard
                _startup = StateObject(wrappedValue: StartupViewModel(store: EntryStore(storage: defaults), client: TestEntryClient(), parameters: SystemParameters.current))
                _hub = StateObject(
                    wrappedValue: Hub(
                        store: PersistenceService(directory: directory),
                        defaults: defaults))
                return
            }
        #endif
        _startup = StateObject(wrappedValue: StartupViewModel(store: EntryStore(), client: EntryClient(), parameters: SystemParameters.current))
        _hub = StateObject(wrappedValue: Hub())
    }
    var body: some Scene {
        WindowGroup {
            Group {
                switch startup.route {
                case .loading: StartPage().task { await startup.start() }
                case .game: RootView()
                case .content(let address):
                    ContentScreen(model: ContentViewModel(address: address, location: ContentLocationStore(initialAddress: address, storage: hub.defaults)), openGame: startup.openGame)
                        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                            ContentSession.shared.saveForBackground()
                        }
                }
            }.environmentObject(hub).environment(\.locale, Locale(identifier: "en_US")).preferredColorScheme(
                .dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var hub: Hub
    @State private var showsPolicy = false
    private let policyAddress = "https://echoshift-mirrorpuzzle.top"
    @Environment(\.scenePhase) var phase
    @Environment(\.accessibilityReduceMotion) var reduce
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            Paint.base.ignoresSafeArea()
            if showsPolicy {
                ContentScreen(model: ContentViewModel(address: policyAddress, location: nil), openGame: {})
                    .overlay(alignment: .topTrailing) {
                        Button("Done") { showsPolicy = false }
                            .font(.headline).foregroundStyle(.white).padding(.horizontal, 16)
                            .frame(minHeight: 44).background(.black.opacity(0.85), in: Capsule())
                            .padding(8)
                    }
            } else {
                gameLayout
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

    private var gameLayout: some View {
        VStack(spacing: 0) {
            Group {
                switch hub.screen {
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
            if hub.screen == .home {
                Button { showsPolicy = true } label: {
                    Label("Privacy Policy", systemImage: "hand.raised")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Paint.ice)
                        .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
            }
            if [.home, .chapters, .profile, .settings].contains(hub.screen) { TabStrip() }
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
        }.foregroundStyle(Paint.paper)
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
