import SwiftUI

struct BoardCard: View {
    @EnvironmentObject var hub: Hub
    @Environment(\.accessibilityReduceMotion) var reduce
    var rows: [String]
    var position: Int
    var beta: Bool
    var open: Bool = false
    var phase: Int = 0
    var hold: Int = 0
    var body: some View {
        let color = beta ? Paint.fire : Paint.ice
        let b = Board(rows)
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: beta ? "triangle.fill" : "diamond.fill").font(.system(size: 8))
                Micro(beta ? "Dimension B" : "Dimension A", color, 9)
                Spacer()
                Micro(
                    hold > 0 ? "HOLD · \(hold)" : "\(two(position%b.width+1)) : \(two(position/b.width+1))",
                    Paint.muted, 9)
            }.foregroundColor(color).padding(.horizontal, 13).padding(.top, 10)
            ZStack {
                Canvas { ctx, s in
                    for y in stride(from: 7.0, to: s.height, by: 13) {
                        for x in stride(from: 8.0, to: s.width, by: 13) {
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: x, y: y, width: 0.9, height: 0.9)),
                                with: .color(color.opacity(0.26)))
                        }
                    }
                }
                RadialGradient(colors: [color.opacity(0.07), .clear], center: .center, startRadius: 5, endRadius: 150)
                FieldView(
                    rows: rows, position: position, beta: beta, open: open, phase: phase,
                    reduced: reduce || hub.prefs.reduced, theme: hub.prefs.theme)
                FrameMarks(color: color)
            }
        }.background(LinearGradient(colors: [color.opacity(0.045), .clear], startPoint: .leading, endPoint: .trailing))
            .box()
            .accessibilityElement(children: .ignore).accessibilityLabel(
                "Dimension \(beta ? "B":"A"), column \(position%b.width+1), row \(position/b.width+1). Exit at column \(b.goal%b.width+1), row \(b.goal/b.width+1)."
            )
    }
}

struct PlayPage: View {
    @EnvironmentObject var hub: Hub
    @State private var showGuide = false
    var body: some View {
        GeometryReader { geo in
            if let r = hub.run {
                let engine = GameEngine(r.level)
                let isCampaign = r.level.id.hasPrefix("C")
                let h = max(122, min(219, (geo.size.height - 272) / 2))
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 9) {
                            BrandMark().frame(width: 30, height: 26)
                            Micro(
                                isCampaign
                                    ? Chapter.names[r.level.chapter]
                                    : (r.level.id.hasPrefix("custom") ? "Workshop" : "Endless"), Paint.paper)
                            Spacer()
                            Button {
                                showGuide = true
                            } label: {
                                Image(systemName: "questionmark.circle").font(.system(size: 19)).frame(
                                    width: 32, height: 37)
                            }.accessibilityLabel("Field guide")
                            KeyButton(icon: "pause.fill", label: "Pause") { hub.pause() }
                        }
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 1) {
                                Micro(
                                    isCampaign
                                        ? "FIELD  " + r.level.id.dropFirst().replacingOccurrences(of: "-", with: ".")
                                        : "Linked field", Paint.fire, 9)
                                Text(r.level.name.uppercased()).font(display(39)).tracking(-1.6).lineLimit(1)
                                    .minimumScaleFactor(0.6)
                            }
                            Spacer(minLength: 6)
                            HStack(spacing: 12) {
                                VStack(spacing: 0) {
                                    Micro("Moves", Paint.muted, 8)
                                    Text(two(r.history.count)).font(display(25))
                                }
                                VStack(spacing: 0) {
                                    Micro("Par", Paint.muted, 8)
                                    Text(two(r.level.par)).font(display(25)).foregroundColor(Paint.ice)
                                }
                            }
                        }.padding(.bottom, 1)
                        VStack(spacing: 7) {
                            BoardCard(
                                rows: r.level.alpha, position: r.state.alpha, beta: false,
                                open: engine.doorOpen(0, r.state), phase: r.state.phase, hold: r.state.holdA
                            ).frame(height: h)
                            HStack(spacing: 7) {
                                Rectangle().fill(Paint.line).frame(height: 1)
                                Image(systemName: r.state.vertical ? "arrow.up.and.down" : "arrow.left.and.right").font(
                                    .system(size: 10, weight: .bold)
                                ).foregroundColor(Paint.muted)
                                Micro(r.state.vertical ? "Vertical mirror" : "Horizontal mirror", Paint.muted, 8)
                                Rectangle().fill(Paint.line).frame(height: 1)
                            }.padding(.horizontal, 8)
                            BoardCard(
                                rows: r.level.beta, position: r.state.beta, beta: true,
                                open: engine.doorOpen(1, r.state), phase: r.state.phase, hold: r.state.holdB
                            ).frame(height: h)
                        }.contentShape(Rectangle()).simultaneousGesture(
                            DragGesture(minimumDistance: 16).onEnded { v in
                                guard hub.prefs.controls != .buttons else { return }
                                let t = v.translation
                                hub.step(
                                    abs(t.width) > abs(t.height)
                                        ? (t.width > 0 ? .right : .left) : (t.height > 0 ? .down : .up))
                            })
                        HStack(spacing: 7) {
                            Image(systemName: hub.hint == nil ? "scope" : "lightbulb.fill").foregroundColor(Paint.ice)
                            Text(hub.hint ?? fieldTip(r, engine)).font(sans(12)).foregroundColor(Paint.muted)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 3)
                        if hub.prefs.controls != .swipe {
                            HStack(spacing: 7) {
                                ForEach([Direction.left, .up, .down, .right], id: \.self) { d in
                                    Button {
                                        hub.step(d)
                                    } label: {
                                        Image(systemName: d.symbol).font(.system(size: 19, weight: .semibold))
                                            .foregroundColor(Paint.paper).frame(maxWidth: .infinity).frame(height: 43)
                                            .box(8)
                                    }.accessibilityLabel("Move " + d.name.lowercased())
                                }
                            }
                        } else {
                            Micro("Swipe a field to move", Paint.ice).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        HStack {
                            tool("arrow.uturn.backward", "Undo", r.history.isEmpty) { hub.undo() }
                            Spacer()
                            tool("arrow.counterclockwise", "Restart", false) { hub.restart() }
                            Spacer()
                            tool("lightbulb", hub.working ? "Solving…" : "Hint", hub.working) { hub.askHint() }
                        }.padding(.horizontal, 4)
                    }.padding(.horizontal, 20).padding(.top, 5).padding(.bottom, 8).frame(maxWidth: 580)
                }.frame(maxWidth: .infinity)
                    .sheet(isPresented: $showGuide, onDismiss: { if hub.screen == .play { hub.resumeClock() } }) {
                        GuideSheet(level: r.level).environmentObject(hub).presentationDetents([.medium, .large])
                            .preferredColorScheme(.dark)
                    }
                    .onChange(of: showGuide) { if $0 { hub.stopClock() } }
            }
        }
    }
    private func fieldTip(_ run: Run, _ engine: GameEngine) -> String {
        if run.history.isEmpty && run.level.id.hasPrefix("C") {
            return [
                "Left and right are mirrored. Align both exit rings.",
                "Enter arrow gates in the marked direction.",
                "Use a switch to open the other field’s door.",
                "A portal jumps to its partner in the same field.",
                "An inverter changes which axis is mirrored.",
                "Combine mechanisms to align both signals.",
            ][run.level.chapter]
        }
        if engine.period > 1 { return "Cycle \(run.state.phase+1) / \(engine.period) · Align both signals." }
        return "Guide both signals to the exit rings."
    }
    private func tool(_ icon: String, _ text: String, _ disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(text).font(sans(13, true))
            }.font(.system(size: 13)).foregroundColor(disabled ? Paint.muted.opacity(0.42) : Paint.muted).padding(
                .vertical, 9)
        }.disabled(disabled)
    }
}
struct GuideSheet: View {
    let level: Level
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ContentPage {
            HStack {
                PageTitle(tag: "Field manual", text: "FIELD GUIDE")
                Button("Done") { dismiss() }.font(sans(15, true))
            }
            Text(level.note).font(sans(15)).foregroundColor(Paint.muted)
            ForEach(
                Tile.allCases.filter {
                    [.spawn, .exit, .wall].contains($0)
                        || (level.alpha + level.beta).joined().contains($0.rawValue) && $0 != .floor
                }, id: \.self
            ) { t in
                HStack(spacing: 14) {
                    Text(t.glyph).font(.system(size: 22, design: .monospaced)).foregroundColor(Paint.ice).frame(
                        width: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(t.name).font(sans(15, true))
                        Text(tileHelp(t)).font(sans(12)).foregroundColor(Paint.muted)
                    }
                    Spacer()
                }
            }
        }.padding(.top, 15).background(Paint.base).foregroundColor(Paint.paper)
    }
}

func tileHelp(_ t: Tile) -> String {
    switch t {
    case .floor: return "An open cell."
    case .spawn: return "The starting position of a signal."
    case .exit: return "Both signals must finish on their rings together."
    case .wall: return "Stops this signal while its twin can continue."
    case .portal: return "Teleports to the matching portal in this field."
    case .ice: return "Slides in the same direction until solid ground."
    case .gate: return "Opens from a switch or plate in the opposite field."
    case .latch: return "Toggles the other field’s door when entered."
    case .plate: return "Holds the other door open while occupied."
    case .trap: return "Resets both signals on every third turn if occupied."
    case .rail: return "Carries a signal to the other platform cell each turn."
    case .reverse: return "Swaps horizontal and vertical mirroring."
    case .anchor: return "Fixes this signal in place for two moves."
    default: return "Allows entry only in the arrow’s direction."
    }
}

struct Resonance: View {
    var won: Bool
    var body: some View {
        Canvas { ctx, s in
            let c = CGPoint(x: s.width / 2, y: s.height / 2)
            let r = min(s.width, s.height) * 0.39
            for i in 1...8 {
                let k = r * CGFloat(i) / 7
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: c.x - k, y: c.y - k, width: k * 2, height: k * 2)),
                    with: .color(Paint.ice.opacity(i == 6 ? 0.6 : 0.14)), lineWidth: i == 6 ? 1.4 : 0.7)
            }
            for i in 0..<90 {
                let a = Double(i) * 2 * Double.pi / 90
                let t = i % 5 == 0 ? 9.0 : 3.0
                var p = Path()
                p.move(to: CGPoint(x: c.x + cos(a) * (r + 2), y: c.y + sin(a) * (r + 2)))
                p.addLine(to: CGPoint(x: c.x + cos(a) * (r + 2 + t), y: c.y + sin(a) * (r + 2 + t)))
                ctx.stroke(p, with: .color(Paint.ice.opacity(i % 5 == 0 ? 0.9 : 0.4)), lineWidth: 1)
            }
            for i in 0..<2 {
                let col = i == 0 ? Paint.ice : Paint.fire
                var p = Path()
                for j in 0...340 {
                    let x = CGFloat(j) / 340 * s.width
                    let a = (x - c.x) / r
                    let y = c.y + sin(a * (won ? 7 : 4) + CGFloat(i) * 1.3) * r * exp(-a * a * 2) * 0.74
                    if j == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(p, with: .color(col.opacity(0.12)), lineWidth: 8)
                ctx.stroke(p, with: .color(col), lineWidth: 1.6)
            }
        }
    }
}
struct IntermissionPage: View {
    @EnvironmentObject var hub: Hub
    var won: Bool
    var body: some View {
        if let r = hub.run {
            ContentPage {
                HStack {
                    BrandMark().frame(width: 36, height: 31)
                    Micro("Echo Shift", Paint.paper)
                    Spacer()
                    Micro(won ? "SYNC COMPLETE" : "STANDBY", won ? Paint.ice : Paint.fire)
                }.frame(height: 40)
                ZStack {
                    Plate(number: r.level.chapter + 1)
                    Paint.base.opacity(0.78)
                    VStack(spacing: 4) {
                        Spacer()
                        Resonance(won: won).frame(height: 150)
                        Spacer()
                        Micro(won ? "Transmission received" : "Transmission suspended", Paint.ice, 9)
                        Text(won ? "IN SYNC" : "PAUSED").font(display(64)).tracking(-3)
                        Text(r.level.name).font(sans(17, true))
                        Spacer()
                    }.padding(.vertical, 18)
                    FrameMarks()
                }.frame(height: 304).box()
                HStack {
                    Metric(value: two(r.history.count), label: "Moves")
                    Metric(value: two(r.level.par), label: "Optimal", color: Paint.ice)
                    Metric(value: duration(r.seconds), label: "Time")
                }.padding(16).box()
                if won {
                    let efficiency = 100 * r.level.par / max(1, r.history.count)
                    HStack {
                        Image(systemName: "scope").foregroundColor(Paint.ice)
                        Text(efficiency == 100 ? "Perfect alignment" : "Signal efficiency").font(sans(15, true))
                        Spacer()
                        Micro("\(efficiency)%", Paint.ice)
                    }.padding(14).box()
                    MainButton(
                        title: r.level.id.hasPrefix("custom-")
                            ? "Return to workshop"
                            : (r.level.id.hasPrefix("endless-")
                                ? "Generate next field"
                                : (r.level.id == hub.levels.last?.id ? "Finish campaign" : "Next field"))
                    ) { hub.nextField() }
                } else {
                    MainButton(title: "Resume field", icon: "play.fill") { hub.resume() }
                }
                LineRow(icon: "arrow.counterclockwise", title: "Replay field") { hub.restart() }
                LineRow(icon: "arrow.left", title: "Leave field") { hub.leaveField() }
            }
        }
    }
}
struct TutorialPage: View {
    @EnvironmentObject var hub: Hub
    @State private var moves = 0
    @State private var message = ""
    private let expected: [Direction] = [.right, .right, .up]
    var body: some View {
        if let l = hub.levels.first {
            let engine = GameEngine(l)
            let s = expected.prefix(moves).reduce(engine.initial) { engine.step($0, $1) }
            ContentPage {
                PageTop(label: "Interactive tutorial", right: "\(min(moves+1,3)) / 3")
                PageTitle(tag: "Flight school", text: moves == 3 ? "IN SYNC" : "MIRROR MOTION")
                Text(
                    [
                        "Move right. The cyan signal travels right while the orange signal travels left.",
                        "Move right again to line up both signals below their exits.",
                        "Move up. Both signals travel in the same vertical direction.",
                        "Both signals reached their exits on the same turn.",
                    ][moves]
                ).font(sans(15)).foregroundColor(Paint.muted)
                BoardCard(rows: l.alpha, position: s.alpha, beta: false).frame(height: 139)
                BoardCard(rows: l.beta, position: s.beta, beta: true).frame(height: 139)
                if moves < 3 {
                    HStack {
                        ForEach([Direction.left, .up, .down, .right], id: \.self) { d in
                            Button {
                                if d == expected[moves] {
                                    moves += 1
                                    message = ""
                                } else {
                                    message = "Try the highlighted direction."
                                }
                            } label: {
                                Image(systemName: d.symbol).foregroundColor(
                                    d == expected[moves] ? Paint.base : Paint.muted
                                ).frame(maxWidth: .infinity).frame(height: 46).background(
                                    d == expected[moves] ? Paint.ice : Paint.panel
                                ).clipShape(RoundedRectangle(cornerRadius: 8))
                            }.accessibilityLabel("Practice " + d.name.lowercased())
                        }
                    }
                    if !message.isEmpty { Micro(message, Paint.fire) }
                } else {
                    MainButton(title: "Enter campaign") { hub.continueCampaign() }
                }
            }
        }
    }
}
