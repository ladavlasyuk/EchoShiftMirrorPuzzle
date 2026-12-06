import SwiftUI

enum Paint {
    static let base = Color(red: 8 / 255, green: 11 / 255, blue: 20 / 255)
    static let panel = Color(red: 20 / 255, green: 26 / 255, blue: 41 / 255)
    static let lifted = Color(red: 0.102, green: 0.132, blue: 0.166)
    static let line = Color(red: 0.184, green: 0.219, blue: 0.25)
    static let paper = Color(red: 241 / 255, green: 245 / 255, blue: 1)
    static let muted = Color(red: 0.62, green: 0.68, blue: 0.71)
    static let ice = Color(red: 0.42, green: 0.865, blue: 0.865)
    static let fire = Color(red: 1, green: 120 / 255, blue: 73 / 255)
    static let violet = Color(red: 0.72, green: 0.62, blue: 0.93)
}

func display(_ size: CGFloat) -> Font { .custom("AvenirNextCondensed-HeavyItalic", fixedSize: size) }
func sans(_ size: CGFloat, _ bold: Bool = false) -> Font {
    .custom(bold ? "AvenirNext-DemiBold" : "AvenirNext-Medium", fixedSize: size)
}
func two(_ n: Int) -> String { String(format: "%02d", n) }
func duration(_ seconds: Double) -> String {
    let n = Int(max(0, seconds))
    if n >= 3600 { return String(format: "%d:%02d:%02d", n / 3600, (n / 60) % 60, n % 60) }
    return String(format: "%d:%02d", n / 60, n % 60)
}

struct Micro: View {
    var text: String
    var color: Color
    var size: CGFloat
    init(_ text: String, _ color: Color = Paint.muted, _ size: CGFloat = 10) {
        self.text = text
        self.color = color
        self.size = size
    }
    var body: some View {
        Text(verbatim: text.uppercased()).font(.system(size: size, weight: .semibold, design: .monospaced)).tracking(
            size * 0.095
        ).foregroundColor(color)
    }
}

struct BrandMark: View {
    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width / 38, size.height / 32)
            for i in [0, 1] {
                let x = CGFloat(i) * 11 * k + 2 * k
                let y = CGFloat(i) * 4 * k + 1 * k
                var p = Path()
                p.move(to: CGPoint(x: x + 12 * k, y: y))
                p.addLine(to: CGPoint(x: x + 21 * k, y: y + 11 * k))
                p.addLine(to: CGPoint(x: x + 10 * k, y: y + 24 * k))
                p.addLine(to: CGPoint(x: x, y: y + 13 * k))
                p.closeSubpath()
                ctx.stroke(p, with: .color(i == 0 ? Paint.ice : Paint.fire), lineWidth: 3.2 * k)
            }
        }
        .accessibilityHidden(true)
    }
}

struct Avatar: View {
    var image: UIImage?
    var size: CGFloat = 34
    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(red: 0.13, green: 0.26, blue: 0.28), Paint.panel], startPoint: .topLeading,
                    endPoint: .bottomTrailing)
                Canvas { ctx, s in
                    let k = s.width / 100
                    let faces = [
                        ([CGPoint(x: 50, y: 12), CGPoint(x: 28, y: 47), CGPoint(x: 48, y: 58)], Paint.paper),
                        ([CGPoint(x: 50, y: 12), CGPoint(x: 74, y: 46), CGPoint(x: 48, y: 58)], Paint.ice),
                        (
                            [CGPoint(x: 28, y: 47), CGPoint(x: 48, y: 58), CGPoint(x: 50, y: 82)],
                            Paint.ice.opacity(0.65)
                        ), ([CGPoint(x: 74, y: 46), CGPoint(x: 48, y: 58), CGPoint(x: 50, y: 82)], Paint.fire),
                    ]
                    for (points, c) in faces {
                        var p = Path()
                        p.addLines(points.map { CGPoint(x: $0.x * k, y: $0.y * k) })
                        p.closeSubpath()
                        ctx.fill(p, with: .color(c))
                    }
                }
            }
        }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.23)).overlay(
            RoundedRectangle(cornerRadius: size * 0.23).strokeBorder(Paint.line, lineWidth: 1))
    }
}

struct Plate: View {
    let number: Int
    var position: Alignment = .center
    var body: some View {
        GeometryReader { geo in
            Image("Field\(number)").resizable().aspectRatio(contentMode: .fill).frame(
                width: geo.size.width, height: geo.size.height, alignment: position
            ).clipped()
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}

struct KeyButton: View {
    let icon: String
    let label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(Paint.paper).frame(
                width: 42, height: 40
            ).background(Paint.panel).clipShape(RoundedRectangle(cornerRadius: 9)).overlay(
                RoundedRectangle(cornerRadius: 9).strokeBorder(Paint.line, lineWidth: 1))
        }.accessibilityLabel(label)
    }
}

struct MainButton: View {
    let title: String
    var icon = "arrow.right"
    var tint = Paint.fire
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(sans(17, true))
                Spacer()
                Image(systemName: icon).font(.system(size: 17, weight: .bold))
            }.foregroundColor(Paint.base).padding(.horizontal, 18).frame(height: 52).background(tint).clipShape(
                RoundedRectangle(cornerRadius: 9))
        }.accessibilityLabel(title)
    }
}

struct BoxStyle: ViewModifier {
    var radius: CGFloat = 11
    func body(content: Content) -> some View {
        content.background(Paint.panel).clipShape(RoundedRectangle(cornerRadius: radius)).overlay(
            RoundedRectangle(cornerRadius: radius).strokeBorder(Paint.line.opacity(0.85), lineWidth: 1)
        ).contentShape(Rectangle())
    }
}
extension View { func box(_ radius: CGFloat = 11) -> some View { modifier(BoxStyle(radius: radius)) } }

struct PageTop: View {
    @EnvironmentObject var hub: Hub
    let label: String
    var right: String = ""
    var body: some View {
        HStack(spacing: 12) {
            KeyButton(icon: "arrow.left", label: "Back") { hub.back() }
            Micro(label, Paint.paper)
            Spacer()
            if !right.isEmpty { Micro(right) }
        }.padding(.bottom, 5)
    }
}
struct PageTitle: View {
    var tag: String
    var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                Capsule().fill(Paint.fire).frame(width: 20, height: 3)
                Micro(tag, Paint.fire)
            }
            Text(text).font(display(48)).tracking(-2.2).foregroundColor(Paint.paper).fixedSize(
                horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Metric: View {
    var value: String
    var label: String
    var color = Paint.paper
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(display(29)).foregroundColor(color)
            Micro(label, Paint.muted, 9)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct LineRow: View {
    var icon: String
    var title: String
    var note: String = ""
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).foregroundColor(Paint.ice).frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(sans(16, true)).foregroundColor(Paint.paper)
                    if !note.isEmpty { Text(note).font(sans(12)).foregroundColor(Paint.muted) }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundColor(Paint.muted)
            }.padding(16).box()
        }.accessibilityLabel(title)
    }
}

struct Ticks: View {
    let count: Int
    var filled: Int
    var accent = Paint.ice
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { i in
                Rectangle().fill(i < filled ? accent : Color.white.opacity(0.18)).frame(height: 3)
            }
        }
    }
}

struct SectionLine: View {
    var text: String
    var link: String = ""
    var action: () -> Void = {}
    var body: some View {
        HStack {
            Text(text).font(sans(20, true)).foregroundColor(Paint.paper)
            Spacer()
            if !link.isEmpty {
                Button(action: action) {
                    HStack(spacing: 5) {
                        Micro(link, Paint.muted, 9)
                        Image(systemName: "arrow.up.right").font(.caption2.bold()).foregroundColor(Paint.muted)
                    }.padding(.vertical, 7)
                }
            }
        }
    }
}

struct FrameMarks: View {
    var color = Paint.paper
    var body: some View {
        Canvas { ctx, s in
            for (x, y) in [(12.0, 12.0), (s.width - 12, 12.0), (12.0, s.height - 12), (s.width - 12, s.height - 12)] {
                var p = Path()
                p.move(to: CGPoint(x: x - 3, y: y))
                p.addLine(to: CGPoint(x: x + 3, y: y))
                p.move(to: CGPoint(x: x, y: y - 3))
                p.addLine(to: CGPoint(x: x, y: y + 3))
                ctx.stroke(p, with: .color(color.opacity(0.53)), lineWidth: 0.7)
            }
        }.allowsHitTesting(false)
    }
}
