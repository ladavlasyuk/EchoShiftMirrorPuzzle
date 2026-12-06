import SwiftUI

struct ModeCover: View {
    var art: Int
    var tag: String
    var name: String
    var color: Color
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Plate(number: art)
            LinearGradient(
                stops: [.init(color: .clear, location: 0.38), .init(color: Paint.base.opacity(0.92), location: 1)],
                startPoint: .top, endPoint: .bottom)
            FrameMarks(color: color)
            VStack(alignment: .leading, spacing: 0) {
                Micro(tag, color, 9)
                Text(name).font(display(53)).tracking(-2.2)
            }.padding(19)
        }.frame(height: 275).box()
    }
}
struct DriftPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            PageTop(label: "Game modes", right: "02 / 03")
            ModeCover(art: 7, tag: "Procedural mode", name: "ENDLESS", color: Paint.ice)
            Text("A new pair of dimensions with every transmission. Each field has a verified route to alignment.")
                .font(sans(16)).foregroundColor(Paint.muted)
            HStack {
                Metric(value: two(hub.progress.drifts), label: "Fields solved")
                Metric(value: "∞", label: "Possible drifts", color: Paint.ice)
            }.padding(17).box()
            MainButton(
                title: hub.working ? "Finding a route…" : (hub.hasDrift ? "Resume drift" : "Generate field"),
                icon: "waveform.path", tint: Paint.ice
            ) { hub.drift(new: false) }.disabled(hub.working)
            if hub.hasDrift {
                LineRow(icon: "shuffle", title: "Generate another field", note: "Replaces the current Endless field.") {
                    hub.drift(new: true)
                }.disabled(hub.working)
            }
            LineRow(icon: "hand.draw", title: "Flight school") { hub.navigate(.tutorial) }
        }
    }
}

struct WorkshopPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            PageTop(label: "Game modes", right: "03 / 03")
            ModeCover(art: 8, tag: "Level editor", name: "WORKSHOP", color: Paint.violet)
            Text("Build a pair of fields, place your mechanisms, and test the connection.").font(sans(16))
                .foregroundColor(Paint.muted)
            MainButton(title: "Create field", icon: "plus", tint: Paint.violet) { hub.edit() }
            LineRow(icon: "square.stack.3d.up", title: "My fields", note: "\(hub.customs.count) saved on this device") {
                hub.navigate(.library)
            }
        }
    }
}
struct LibraryPage: View {
    @EnvironmentObject var hub: Hub
    var body: some View {
        ContentPage {
            PageTop(label: "Workshop")
            PageTitle(tag: "Local collection", text: "MY FIELDS")
            if hub.customs.isEmpty {
                ModeCover(art: 8, tag: "Local library", name: "NO FIELDS YET", color: Paint.violet)
            } else {
                ForEach(hub.customs) { l in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(l.name).font(sans(17, true))
                            Micro("Verified · \(l.par) moves", Paint.ice, 9)
                        }
                        Spacer()
                        KeyButton(icon: "pencil", label: "Edit " + l.name) { hub.edit(l) }
                        KeyButton(icon: "play.fill", label: "Play " + l.name) { hub.start(l) }
                    }.padding(13).box()
                }
            }
            MainButton(title: "Create field", icon: "plus", tint: Paint.violet) { hub.edit() }
        }
    }
}

struct EditorPage: View {
    @EnvironmentObject var hub: Hub
    @State private var beta = false
    @State private var tool = Tile.wall
    @State private var category = 0
    @FocusState private var naming: Bool
    let groups: [[Tile]] = [
        [.floor, .wall, .spawn, .exit, .ice], [.portal, .latch, .plate, .gate, .trap, .rail, .reverse, .anchor],
        [.north, .east, .south, .west],
    ]
    var body: some View {
        if let l = hub.draft {
            let rows = beta ? l.beta : l.alpha
            ContentPage {
                PageTop(label: "Workshop", right: "FIELD EDITOR")
                VStack(alignment: .leading, spacing: 6) {
                    Micro("Field name", Paint.violet, 9)
                    HStack {
                        TextField(
                            "Field name",
                            text: Binding(
                                get: { hub.draft?.name ?? "" }, set: { hub.draft?.name = String($0.prefix(28)) })
                        ).font(display(32)).focused($naming).submitLabel(.done).accessibilityLabel("Field name")
                        Button {
                            naming.toggle()
                        } label: {
                            Image(systemName: "pencil").foregroundColor(Paint.muted)
                        }.accessibilityLabel("Rename field")
                    }
                }
                HStack(spacing: 6) {
                    ForEach([false, true], id: \.self) { b in
                        Button {
                            beta = b
                            naming = false
                        } label: {
                            HStack {
                                Image(systemName: b ? "triangle.fill" : "diamond.fill").font(.system(size: 8))
                                Micro(b ? "Dimension B" : "Dimension A", beta == b ? Paint.base : Paint.muted, 9)
                            }.foregroundColor(beta == b ? Paint.base : Paint.muted).frame(maxWidth: .infinity).frame(
                                height: 35
                            ).background(beta == b ? (b ? Paint.fire : Paint.ice) : Paint.panel).clipShape(
                                RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Color.clear.frame(width: 15, height: 1)
                        ForEach(0..<(rows.first?.count ?? 0), id: \.self) { x in
                            Micro(two(x + 1), Paint.muted, 8).frame(maxWidth: .infinity)
                        }
                    }
                    ForEach(rows.indices, id: \.self) { y in
                        HStack(spacing: 4) {
                            Micro(String(UnicodeScalar(65 + y) ?? "A"), Paint.muted, 8).frame(width: 15)
                            ForEach(Array(rows[y].enumerated()), id: \.offset) { x, c in
                                let tile = Tile(rawValue: String(c)) ?? .floor
                                let color = beta ? Paint.fire : Paint.ice
                                Button {
                                    place(x, y)
                                    naming = false
                                } label: {
                                    Text(tile.glyph).font(
                                        .system(size: tile == .floor ? 14 : 22, weight: .medium, design: .monospaced)
                                    ).foregroundColor(tile == .floor ? Paint.line : color).frame(maxWidth: .infinity)
                                        .frame(height: 36).background(
                                            tile == .wall ? color.opacity(0.23) : color.opacity(0.055)
                                        ).overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(color.opacity(0.27)))
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                }.accessibilityLabel("Cell \(x+1), \(y+1), \(tile.name)")
                            }
                        }
                    }
                }.padding(13).box()
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Micro("Tile palette", Paint.violet)
                        Spacer()
                        Micro(tool.name, Paint.paper, 9)
                    }
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { i in
                            Button {
                                category = i
                                tool = groups[i][0]
                            } label: {
                                Text(["Terrain", "Devices", "Passages"][i]).font(sans(12, true)).padding(
                                    .horizontal, 11
                                ).frame(height: 27).background(category == i ? Paint.lifted : .clear).clipShape(
                                    Capsule()
                                ).foregroundColor(category == i ? Paint.paper : Paint.muted)
                            }
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 5) {
                        ForEach(groups[category], id: \.self) { t in
                            Button {
                                tool = t
                            } label: {
                                VStack(spacing: 2) {
                                    Text(t.glyph).font(.system(size: 18, design: .monospaced))
                                    Text(t.name).font(sans(9, true)).lineLimit(1).minimumScaleFactor(0.7)
                                }.foregroundColor(tool == t ? Paint.base : Paint.paper).frame(maxWidth: .infinity)
                                    .frame(height: 44).background(tool == t ? Paint.violet : Paint.lifted).clipShape(
                                        RoundedRectangle(cornerRadius: 5))
                            }.accessibilityLabel("Select " + t.name)
                        }
                    }
                    Text(tileHelp(tool)).font(sans(12)).foregroundColor(Paint.muted)
                }.padding(13).box()
                HStack(spacing: 9) {
                    MainButton(title: "Test", icon: "play.fill", tint: Paint.ice) { hub.verifyDraft(test: true) }
                    MainButton(title: "Save", icon: "checkmark", tint: Paint.violet) { hub.verifyDraft(test: false) }
                }.disabled(hub.working)
                if hub.working { Micro("Checking solvability…", Paint.ice) }
            }
        }
    }
    private func place(_ x: Int, _ y: Int) {
        guard var l = hub.draft else { return }
        var field = (beta ? l.beta : l.alpha).map(Array.init)
        let char = Character(tool.rawValue)
        if tool == .spawn || tool == .exit {
            for j in field.indices { for i in field[j].indices where field[j][i] == char { field[j][i] = "." } }
        }
        field[y][x] = char
        let rows = field.map { String($0) }
        if beta { l.beta = rows } else { l.alpha = rows }
        hub.draft = l
    }
}
