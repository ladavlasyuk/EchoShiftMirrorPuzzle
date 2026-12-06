import PhotosUI
import SwiftUI

struct ProfilePage: View {
    @EnvironmentObject var hub: Hub
    var best: [Level] {
        hub.levels.filter { hub.progress.results[$0.id] != nil }.sorted {
            (hub.progress.results[$0.id]?.moves ?? 0) < (hub.progress.results[$1.id]?.moves ?? 0)
        }
    }
    var body: some View {
        ContentPage {
            HStack {
                BrandMark().frame(width: 31, height: 27)
                Micro("Player archive", Paint.paper)
                Spacer()
                KeyButton(icon: "pencil", label: "Edit profile") { hub.navigate(.editProfile) }
            }
            PageTitle(tag: "Local identity", text: "PLAYER PROFILE")
            ZStack(alignment: .bottomLeading) {
                Plate(number: 1)
                LinearGradient(
                    colors: [Paint.base.opacity(0.18), Paint.base.opacity(0.90)], startPoint: .top, endPoint: .bottom)
                FrameMarks()
                HStack(alignment: .center, spacing: 13) {
                    Avatar(image: hub.photo, size: 59)
                    VStack(alignment: .leading, spacing: 1) {
                        Micro("Operator", Paint.ice, 9)
                        Text(hub.profile.name).font(sans(24, true)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }.padding(18)
            }.frame(height: 163).box()
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    Micro("Campaign progress")
                    Spacer()
                    Micro("\(hub.progress.percent)%", Paint.ice)
                }
                Ticks(count: 30, filled: hub.progress.campaignCount / 2)
                HStack {
                    Metric(value: "\(hub.progress.campaignCount)/60", label: "Fields solved")
                    Metric(value: duration(hub.progress.totalSeconds), label: "Play time")
                    Metric(value: two(hub.progress.discoveries.count), label: "Awards", color: Paint.ice)
                }
            }.padding(16).box()
            LineRow(
                icon: "seal", title: "Achievements",
                note: "\(hub.progress.discoveries.count) of \(Achievement.all.count) discovered"
            ) { hub.navigate(.awards) }
            SectionLine(text: "Best results")
            if best.isEmpty {
                Text("Solve a campaign field to record your first result.").font(sans(14)).foregroundColor(Paint.muted)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).box()
            }
            ForEach(best) { l in
                if let r = hub.progress.results[l.id] {
                    HStack {
                        VStack(alignment: .leading) {
                            Micro(l.id, Paint.ice, 9)
                            Text(l.name).font(sans(15, true))
                        }
                        Spacer()
                        Micro("\(r.moves) moves · \(duration(r.seconds))")
                    }.padding(13).box()
                }
            }
        }
    }
}

struct AwardsPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            PageTop(label: "Player archive", right: "\(hub.progress.discoveries.count) / \(Achievement.all.count)")
            PageTitle(tag: "Mechanic mastery", text: "ACHIEVEMENTS")
            ForEach(Achievement.all) { a in
                let has = hub.progress.discoveries.contains(a.name)
                HStack(spacing: 13) {
                    Image(systemName: a.icon).font(.system(size: 20)).frame(width: 40, height: 43).foregroundColor(
                        has ? Paint.fire : Paint.muted
                    ).background(Paint.lifted).clipShape(RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(a.name).font(sans(16, true))
                        Text(a.detail).font(sans(12)).foregroundColor(Paint.muted)
                    }
                    Spacer()
                    Image(systemName: has ? "checkmark.circle.fill" : "lock").font(.system(size: 12)).foregroundColor(
                        has ? Paint.ice : Paint.muted)
                }.padding(12).box()
            }
        }
    }
}

struct EditProfilePage: View {
    @EnvironmentObject var hub: Hub
    @State private var name = ""
    @State private var item: PhotosPickerItem?
    @State private var source: UIImage?
    @State private var changed = false
    @State private var loading = false
    @State private var zoom: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var error: String?
    @GestureState private var drag = CGSize.zero
    private let side: CGFloat = 188
    func bounded(_ value: CGSize) -> CGSize {
        guard let source else { return .zero }
        return PortraitCrop.clamp(value, image: source, side: side, zoom: zoom)
    }
    var body: some View {
        ContentPage {
            PageTop(label: "Player profile")
            PageTitle(tag: "Local identity", text: "EDIT PROFILE")
            VStack(spacing: 13) {
                if let source {
                    let dist = bounded(CGSize(width: offset.width + drag.width, height: offset.height + drag.height))
                    let scale = side / min(source.size.width, source.size.height) * zoom
                    ZStack {
                        Image(uiImage: source).resizable().frame(
                            width: source.size.width * scale, height: source.size.height * scale
                        ).offset(dist)
                    }.frame(width: side, height: side).clipped().overlay(
                        Rectangle().strokeBorder(Paint.ice, lineWidth: 1)
                    ).contentShape(Rectangle())
                        .gesture(
                            DragGesture().updating($drag) { v, state, _ in state = v.translation }.onEnded { v in
                                offset = bounded(
                                    CGSize(
                                        width: offset.width + v.translation.width,
                                        height: offset.height + v.translation.height))
                                changed = true
                            })
                    HStack {
                        Image(systemName: "minus.magnifyingglass")
                        Slider(value: $zoom, in: 1...3).onChange(of: zoom) { _ in
                            changed = true
                            offset = bounded(offset)
                        }
                        Image(systemName: "plus.magnifyingglass")
                    }.foregroundColor(Paint.ice)
                    Micro("Drag to crop · Slide to zoom", Paint.muted, 9)
                } else {
                    Avatar(image: nil, size: 100)
                }
                HStack(spacing: 16) {
                    PhotosPicker(selection: $item, matching: .images, photoLibrary: .shared()) {
                        Label(source == nil ? "Choose photo" : "Replace photo", systemImage: "photo").font(
                            sans(13, true))
                    }.disabled(loading)
                    if source != nil {
                        Button("Remove") {
                            source = nil
                            changed = true
                            item = nil
                            offset = .zero
                            zoom = 1
                        }.font(sans(13, true)).foregroundColor(Paint.fire)
                    }
                }
                if loading { ProgressView().tint(Paint.ice) }
                if let error { Text(error).font(sans(12)).foregroundColor(Paint.fire) }
            }.frame(maxWidth: .infinity).padding(16).box()
            VStack(alignment: .leading, spacing: 8) {
                Micro("Display name")
                TextField("Player", text: $name).font(sans(18, true)).padding(12).background(Paint.lifted).clipShape(
                    RoundedRectangle(cornerRadius: 6)
                ).submitLabel(.done).onChange(of: name) { v in if v.count > 28 { name = String(v.prefix(28)) } }
            }.padding(15).box()
            MainButton(title: "Save profile", icon: "checkmark") {
                hub.saveProfile(name: name, image: changed ? cropped() : nil, changed: changed)
            }.disabled(loading)
        }
        .onAppear {
            name = hub.profile.name
            source = hub.photo
        }
        .task(id: item) {
            guard let selection = item else {
                loading = false
                return
            }
            loading = true
            error = nil
            do {
                guard let data = try await selection.loadTransferable(type: Data.self) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let image = try PortraitCrop.decode(data)
                try Task.checkCancellation()
                source = image
                changed = true
                offset = .zero
                zoom = 1
            } catch { if !Task.isCancelled { self.error = "This image could not be loaded. Choose another photo." } }
            if !Task.isCancelled { loading = false }
        }
    }
    func cropped() -> UIImage? {
        guard let source else { return nil }
        return PortraitCrop.render(source, side: side, zoom: zoom, offset: offset)
    }
}

struct SettingsPage: View {
    @EnvironmentObject var hub: Hub
    @State private var confirm = false
    var body: some View {
        ContentPage {
            HStack {
                BrandMark().frame(width: 31, height: 27)
                Micro("System console", Paint.paper)
                Spacer()
            }.frame(height: 37)
            PageTitle(tag: "Preferences", text: "SETTINGS")
            VStack(alignment: .leading, spacing: 13) {
                Micro("Feedback", Paint.ice)
                Toggle("Sound effects", isOn: $hub.prefs.sound)
                HStack {
                    Text("Volume").foregroundColor(Paint.muted)
                    Slider(value: $hub.prefs.volume, in: 0...1).disabled(!hub.prefs.sound)
                    Micro("\(Int(hub.prefs.volume*100))%", Paint.muted, 9)
                }
                Divider()
                Toggle("Haptics", isOn: $hub.prefs.haptics)
                Toggle("Reduce effects", isOn: $hub.prefs.reduced)
            }.font(sans(15, true)).padding(16).box()
            VStack(alignment: .leading, spacing: 10) {
                Micro("Controls", Paint.ice)
                HStack(spacing: 4) {
                    ForEach(ControlMode.allCases, id: \.self) { mode in
                        Button {
                            hub.prefs.controls = mode
                        } label: {
                            Text(mode.rawValue).font(sans(13, true)).foregroundColor(
                                mode == hub.prefs.controls ? Paint.base : Paint.paper
                            ).frame(maxWidth: .infinity).frame(height: 33).background(
                                mode == hub.prefs.controls ? Paint.ice : Paint.lifted
                            ).clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                    }
                }
            }.padding(16).box()
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Micro("Field theme", Paint.ice)
                    Spacer()
                    Text((Chapter.names + ["Resonance"])[hub.prefs.theme]).font(sans(13, true))
                }
                HStack(spacing: 7) {
                    ForEach(0..<7, id: \.self) { i in
                        Button {
                            hub.prefs.theme = i
                        } label: {
                            ZStack {
                                Color.clear
                                Plate(number: i + 1)
                                if !hub.themeUnlocked(i) {
                                    Color.black.opacity(0.5)
                                    Image(systemName: "lock.fill").font(.system(size: 11))
                                }
                                if hub.prefs.theme == i {
                                    RoundedRectangle(cornerRadius: 5).strokeBorder(Paint.ice, lineWidth: 2)
                                }
                            }.frame(height: 34).clipShape(RoundedRectangle(cornerRadius: 5))
                        }.disabled(!hub.themeUnlocked(i)).accessibilityLabel(
                            (Chapter.names + ["Resonance"])[i] + " theme")
                    }
                }
                Text("Complete chapters to unlock field colors.").font(sans(12)).foregroundColor(Paint.muted)
            }.padding(16).box()
            LineRow(icon: "hand.draw", title: "Flight school") { hub.navigate(.tutorial) }
            LineRow(icon: "info.circle", title: "About Echo Shift", note: "Version 1.0 · English") {
                hub.navigate(.about)
            }
            Button("Reset game progress") { confirm = true }.font(sans(13, true)).foregroundColor(Paint.fire).padding(
                .vertical, 4)
        }.alert("Reset game progress?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Reset progress", role: .destructive) { hub.resetProgress() }
        } message: {
            Text(
                "Clears campaign results, active fields, play time and achievements. Your profile and workshop fields are kept."
            )
        }
    }
}
struct AboutPage: View {
    var body: some View {
        ContentPage {
            PageTop(label: "System console")
            ModeCover(art: 1, tag: "Spatial puzzle · Version 1.0", name: "ECHO SHIFT", color: Paint.ice)
            Text(
                "Two signals inhabit parallel dimensions. Each command moves them together across different terrain. Bring both to their exit rings on the same turn."
            ).font(sans(16)).foregroundColor(Paint.paper)
            HStack {
                Metric(value: "06", label: "Chapters")
                Metric(value: "60", label: "Fields")
                Metric(value: "02", label: "Dimensions", color: Paint.ice)
            }.padding(16).box()
            Text("Campaign progress, workshop fields and your optional profile photo are stored on this device.").font(
                sans(14)
            ).foregroundColor(Paint.muted)
        }
    }
}
