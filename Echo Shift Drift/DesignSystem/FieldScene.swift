import SpriteKit
import SwiftUI

private struct FieldFrame: Equatable {
    let rows: [String]
    let position: Int
    let beta: Bool
    let open: Bool
    let phase: Int
    let reduced: Bool
    let theme: Int
}
struct FieldView: UIViewRepresentable {
    let rows: [String]
    let position: Int
    var beta = false
    var open = false
    var phase = 0
    var reduced = false
    var theme = 0
    func makeUIView(context: Context) -> SKView {
        let v = SKView()
        v.allowsTransparency = true
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = false
        let scene = FieldScene(size: CGSize(width: 340, height: 136))
        scene.scaleMode = .resizeFill
        scene.backgroundColor = .clear
        v.presentScene(scene)
        return v
    }
    func updateUIView(_ uiView: SKView, context: Context) {
        (uiView.scene as? FieldScene)?.apply(
            FieldFrame(
                rows: rows, position: position, beta: beta, open: open, phase: phase, reduced: reduced, theme: theme))
    }
}

private final class FieldScene: SKScene {
    private var frameData: FieldFrame?
    private var unit: CGFloat = 24
    private var origin = CGPoint.zero
    private var actor: SKNode?
    private let tilesLayer = SKNode()
    private var tint = UIColor.cyan
    private var dark = UIColor.black
    private var mid = UIColor.darkGray
    private func ink(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: 1)
    }
    override func didMove(to view: SKView) { if tilesLayer.parent == nil { addChild(tilesLayer) } }
    override func didChangeSize(_ oldSize: CGSize) { if let f = frameData { draw(f, previous: nil) } }
    func apply(_ value: FieldFrame) {
        guard frameData != value else { return }
        let prior = frameData
        frameData = value
        draw(value, previous: prior)
    }
    private func xy(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat = 0) -> CGPoint {
        CGPoint(x: origin.x + unit * (x - y * 0.52), y: origin.y + unit * (-x * 0.13 - y * 0.61 + z))
    }
    @discardableResult private func polygon(
        _ points: [CGPoint], _ fill: UIColor, _ stroke: UIColor, _ width: CGFloat = 0.7, _ parent: SKNode
    ) -> SKShapeNode {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        let n = SKShapeNode(path: path)
        n.fillColor = fill
        n.strokeColor = stroke
        n.lineWidth = width
        n.lineJoin = .round
        parent.addChild(n)
        return n
    }
    private func line(_ p: [CGPoint], _ c: UIColor, _ width: CGFloat, _ parent: SKNode) {
        let path = CGMutablePath()
        path.addLines(between: p)
        let n = SKShapeNode(path: path)
        n.strokeColor = c
        n.lineWidth = width
        n.lineCap = .round
        parent.addChild(n)
    }
    private func ellipse(
        _ center: CGPoint, _ w: CGFloat, _ h: CGFloat, _ fill: UIColor, _ stroke: UIColor, _ parent: SKNode,
        _ width: CGFloat = 1
    ) {
        let n = SKShapeNode(ellipseOf: CGSize(width: w, height: h))
        n.position = center
        n.fillColor = fill
        n.strokeColor = stroke
        n.lineWidth = width
        parent.addChild(n)
    }
    private func draw(_ f: FieldFrame, previous: FieldFrame?) {
        guard size.width > 20, size.height > 20 else { return }
        let b = Board(f.rows)
        let w = CGFloat(b.width)
        let h = CGFloat(b.height)
        let colors = [
            ink(0, 217 / 255, 1), ink(0.54, 0.66, 1), ink(0.44, 0.89, 0.65), ink(0.74, 0.61, 1), ink(0.97, 0.66, 0.54),
            ink(0.63, 0.85, 0.95), ink(0.83, 0.97, 0.73),
        ]
        let warm = [
            ink(1, 120 / 255, 73 / 255), ink(1, 0.64, 0.40), ink(0.98, 0.74, 0.35), ink(1, 0.61, 0.72),
            ink(0.70, 0.64, 1), ink(1, 0.50, 0.44), ink(0.95, 0.68, 0.49),
        ]
        tint = (f.beta ? warm : colors)[min(max(f.theme, 0), 6)]
        dark = f.beta ? ink(0.17, 0.115, 0.115) : ink(0.075, 0.15, 0.18)
        mid = f.beta ? ink(0.40, 0.24, 0.19) : ink(0.16, 0.34, 0.38)
        unit = min((size.width - 28) / (w + h * 0.52), (size.height - 8) / (h * 0.61 + w * 0.13 + 1.23))
        origin = CGPoint(
            x: (size.width - unit * (w - h * 0.52)) / 2, y: (size.height + unit * (h * 0.61 + w * 0.13 - 0.64)) / 2)
        let rebuild =
            previous == nil || previous?.rows != f.rows || previous?.open != f.open || previous?.phase != f.phase
            || previous?.theme != f.theme || previous?.beta != f.beta
        if rebuild {
            tilesLayer.removeAllChildren()
            let front = [xy(0, h), xy(w, h), xy(w, h, -0.17), xy(0, h, -0.17)]
            polygon(front, dark, mid, 0.7, tilesLayer)
            polygon([xy(w, 0), xy(w, h), xy(w, h, -0.17), xy(w, 0, -0.17)], dark, mid, 0.7, tilesLayer)
            for i in b.tiles.indices {
                let x = CGFloat(i % b.width)
                let y = CGFloat(i / b.width)
                let group = SKNode()
                group.zPosition = 0.5 + y * 2 + x * 0.33
                tilesLayer.addChild(group)
                let tile = b.tiles[i]
                let base = [
                    xy(x + 0.025, y + 0.025), xy(x + 0.975, y + 0.025), xy(x + 0.975, y + 0.975),
                    xy(x + 0.025, y + 0.975),
                ]
                polygon(
                    base, dark.withAlphaComponent((Int(x + y) % 2 == 0) ? 1 : 0.87), mid.withAlphaComponent(0.8), 0.65,
                    group)
                let center = xy(x + 0.5, y + 0.5)
                if tile == .wall || (tile == .gate && !f.open) {
                    let z: CGFloat = tile == .wall ? 0.41 : 0.57
                    let top = base.map { CGPoint(x: $0.x, y: $0.y + z * unit) }
                    polygon([top[2], top[3], base[3], base[2]], mid.withAlphaComponent(0.85), mid, 0.75, group)
                    polygon([top[1], top[2], base[2], base[1]], dark, mid, 0.75, group)
                    polygon(top, mid, tint.withAlphaComponent(0.55), 0.75, group)
                    for n in 1...4 {
                        let j = CGFloat(n) / 5
                        line(
                            [xy(x + 0.12, y + j, z + 0.01), xy(x + 0.33, y + j, z + 0.01)],
                            tint.withAlphaComponent(0.45), 0.7, group)
                    }
                    if tile == .gate { line([top[0], top[2]], tint, 2, group) }
                } else if tile == .portal {
                    let violet = ink(0.79, 0.68, 1)
                    var spiral = [CGPoint]()
                    for segment in 0...48 {
                        let t = CGFloat(segment) / 48
                        let angle = t * 3.8 * .pi
                        let radius = unit * (0.05 + 0.36 * t)
                        spiral.append(
                            CGPoint(
                                x: center.x + cos(angle) * radius,
                                y: center.y + sin(angle) * radius * 0.68 + unit * 0.09))
                    }
                    line(spiral, violet.withAlphaComponent(0.16), 4, group)
                    line(spiral, violet, 1.4, group)
                } else if tile == .exit {
                    let c = tint
                    for n in 0..<3 {
                        let k = CGFloat(n)
                        ellipse(
                            CGPoint(x: center.x, y: center.y + k * unit * 0.085), unit * (0.78 - k * 0.12),
                            unit * (0.38 - k * 0.052), c.withAlphaComponent(0.04),
                            c.withAlphaComponent(0.55 + k * 0.20), group, 1.3)
                    }
                    for j in [-1, 1] {
                        let p = CGPoint(x: center.x + CGFloat(j) * unit * 0.32, y: center.y)
                        line([p, CGPoint(x: p.x, y: p.y + unit * 0.32)], c.withAlphaComponent(0.62), 1, group)
                    }
                } else if tile == .rail, b.rails.count == 2 {
                    let dock = [
                        xy(x + 0.14, y + 0.18), xy(x + 0.86, y + 0.18), xy(x + 0.86, y + 0.82), xy(x + 0.14, y + 0.82),
                    ]
                    polygon(dock, .clear, mid, 0.9, group)
                    if i == b.rails[f.phase % 2] {
                        let shuttle = SKNode()
                        group.addChild(shuttle)
                        let deck = dock.map { CGPoint(x: $0.x, y: $0.y + unit * 0.12) }
                        polygon([deck[2], deck[3], dock[3], dock[2]], mid, tint, 0.7, shuttle)
                        polygon(deck, mid, tint, 1, shuttle)
                        for stripe in [0.35, 0.50, 0.65] {
                            line([xy(x + stripe, y + 0.28, 0.13), xy(x + stripe, y + 0.70, 0.13)], tint, 0.9, shuttle)
                        }
                        if let previous, previous.rows == f.rows, previous.phase % 2 != f.phase % 2, !f.reduced {
                            let old = b.rails[previous.phase % 2]
                            let other = xy(CGFloat(old % b.width) + 0.5, CGFloat(old / b.width) + 0.5)
                            shuttle.position = CGPoint(x: other.x - center.x, y: other.y - center.y)
                            shuttle.run(.move(to: .zero, duration: 0.16))
                        }
                    }
                } else if tile == .ice {
                    polygon(base, tint.withAlphaComponent(0.13), mid, 0.8, group)
                    for stripe in [0.20, 0.40, 0.60] {
                        line(
                            [xy(x + stripe, y + 0.75), xy(x + stripe + 0.22, y + 0.28)], tint.withAlphaComponent(0.85),
                            1.2, group)
                    }
                } else if tile != .floor && tile != .spawn {
                    let active = tile != .trap || f.phase % 3 == 2
                    let label = SKLabelNode(fontNamed: "Menlo-Bold")
                    label.text = tile.glyph
                    label.fontColor = active ? tint : mid
                    label.fontSize = unit * 0.49
                    label.position = center
                    label.verticalAlignmentMode = .center
                    group.addChild(label)
                } else {
                    ellipse(center, 1.6, 1.3, mid, .clear, group)
                }
            }
        }
        let oldActor = actor?.position
        actor?.removeAllActions()
        actor?.removeFromParent()
        let node = SKNode()
        let x = f.position % b.width
        let y = f.position / b.width
        let to = xy(CGFloat(x) + 0.5, CGFloat(y) + 0.5)
        node.zPosition = 50
        for n in [3, 2, 1] {
            let k = CGFloat(n)
            ellipse(
                .zero, unit * (0.55 + k * 0.21), unit * (0.26 + k * 0.10), tint.withAlphaComponent(0.038 * k), .clear,
                node)
        }
        ellipse(.zero, unit * 0.60, unit * 0.28, tint.withAlphaComponent(0.22), tint, node, 1)
        func v(_ a: CGFloat, _ b: CGFloat) -> CGPoint { CGPoint(x: a * unit, y: b * unit) }
        let light = f.beta ? ink(1, 0.90, 0.68) : ink(0.84, 1, 1)
        let tip = v(f.beta ? -0.07 : 0, -0.02)
        let top = v(f.beta ? 0.03 : 0, f.beta ? 0.65 : 0.79)
        let left = v(-0.25, 0.31)
        let right = v(0.24, 0.33)
        let ridge = v(0.03, 0.23)
        if f.beta {
            let apex = v(0.07, 0.70)
            let a = v(-0.34, 0.09)
            let b = v(0.33, 0.14)
            let c = v(0.06, 0.02)
            polygon([apex, a, c], tint, light, 0.8, node)
            polygon([apex, c, b], light, tint, 0.75, node)
            polygon([a, c, b], mid, tint, 0.7, node)
            line([v(-0.16, 0.15), v(0.06, 0.56), v(0.22, 0.18)], mid, 1, node)
        } else {
            polygon([top, left, ridge], light, tint, 0.65, node)
            polygon([top, ridge, right], tint, light, 0.6, node)
            polygon([left, ridge, tip], mid, tint, 0.6, node)
            polygon([ridge, right, tip], tint.withAlphaComponent(0.8), light, 0.6, node)
        }
        node.position = to
        addChild(node)
        actor = node
        if let prior = previous, prior.rows == f.rows, prior.position != f.position, !f.reduced, let old = oldActor {
            node.position = old
            let action = SKAction.move(to: to, duration: 0.16)
            action.timingMode = .easeOut
            node.run(action)
            let trail = SKNode()
            trail.zPosition = 40
            addChild(trail)
            line([old, to], tint.withAlphaComponent(0.40), unit * 0.08, trail)
            for i in 0..<6 {
                let t = CGFloat(i) / 6
                let dot = SKShapeNode(circleOfRadius: unit * 0.026)
                dot.fillColor = tint
                dot.strokeColor = .clear
                dot.position = CGPoint(
                    x: old.x + (to.x - old.x) * t,
                    y: old.y + (to.y - old.y) * t + unit * (i.isMultiple(of: 2) ? 0.11 : 0.04))
                trail.addChild(dot)
                dot.run(.moveBy(x: 0, y: unit * (0.12 + t * 0.20), duration: 0.25))
            }
            trail.run(.sequence([.fadeOut(withDuration: 0.26), .removeFromParent()]))
        }
    }
}
