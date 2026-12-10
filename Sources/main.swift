import Cocoa
import ServiceManagement

// MARK: - ASCII art

/// The dancer faces right and glides left, which is what makes it a moonwalk.
/// The figure is assembled from parts (head, arms, legs) so that the walk cycle
/// can have many frames without redrawing the whole body each time.
/// Raw strings (#"..."#) are used so backslashes need no escaping.
enum Art {
    // Head: three rows of hat and one of face. `tip` raises a hand to the brim.
    private static func head(_ face: String, tip: Bool = false) -> [String] {
        [
            #"       _____"#,
            #"      |     |"#,
            tip ? #"   ___|_____|___o"# : #"   ___|_____|___"#,
            "      " + face + (tip ? "  /" : ""),
        ]
    }

    // Arms: shoulders, upper arm, hand, then the belt row.
    private static let armsWide = [
        #"     .-'|##|'-."#,
        #"    /   |##|   \"#,
        #"   o    |##|    o"#,
        #"        |==|"#,
    ]
    private static let armsMid = [
        #"     .-'|##|'-."#,
        #"     |  |##|  |"#,
        #"     o  |##|  o"#,
        #"        |==|"#,
    ]
    private static let armsSwingBack = [
        #"     .-'|##|'-."#,
        #"    /   |##|  |"#,
        #"   o    |##|  o"#,
        #"        |==|"#,
    ]
    private static let armsSwingFront = [
        #"     .-'|##|'-."#,
        #"     |  |##|   \"#,
        #"     o  |##|    o"#,
        #"        |==|"#,
    ]
    private static let armsTip = [
        #"     .-'|##|'-'"#,
        #"    /   |##|"#,
        #"   o    |##|"#,
        #"        |==|"#,
    ]

    // Legs: eight steps of the glide. One foot stays flat and slides back while
    // the other is up on its toe, then they swap.
    private static let legs: [[String]] = [
        // 0: back leg stretched flat behind, front knee bent on the toe
        [
            #"        /  \"#,
            #"      _/    \"#,
            #"    _/      /"#,
            #"  _/_>     /_>"#,
        ],
        // 1: back foot sliding in
        [
            #"        /  |"#,
            #"       /   |"#,
            #"     _/    |"#,
            #"   _/_>   _|>"#,
        ],
        // 2: legs passing
        [
            #"        |  |"#,
            #"        |  |"#,
            #"        | /"#,
            #"       _|/_>"#,
        ],
        // 3: heel pops up, knee forward
        [
            #"        |  \"#,
            #"        |   \"#,
            #"        |   /"#,
            #"       _|> /_>"#,
        ],
        // 4: other leg stretched back
        [
            #"        /  \"#,
            #"       /    \"#,
            #"     _/    _/"#,
            #"  __/_>   /_>"#,
        ],
        // 5: sliding in again
        [
            #"        /  |"#,
            #"       /  /"#,
            #"     _/   \"#,
            #"   _/_>   _\>"#,
        ],
        // 6: legs passing again
        [
            #"        |  |"#,
            #"        |  |"#,
            #"         \ |"#,
            #"        _/_|>"#,
        ],
        // 7: heel pops up again
        [
            #"        |  /"#,
            #"        | /"#,
            #"        | \"#,
            #"       _|>_\>"#,
        ],
    ]

    private static let legsCrouch = [
        #"        |  |"#,
        #"        \  \"#,
        #"        /  /"#,
        #"       _|>_|>"#,
    ]
    private static let legsOnToes = [
        #"        |  |"#,
        #"        \  \"#,
        #"        /  /"#,
        #"        v  v"#,
    ]

    private static let spinSideRight = [
        #"        ___"#,
        #"       |   |"#,
        #"     __|___|__"#,
        #"       ( -_)"#,
        #"        |#|"#,
        #"        |#|"#,
        #"        |#o"#,
        #"        |=|"#,
        #"        | |"#,
        #"        | |"#,
        #"        | |"#,
        #"        |_|>"#,
    ]
    private static let spinBack = [
        #"       _____"#,
        #"      |     |"#,
        #"   ___|_____|___"#,
        #"      (     )"#,
        #"     .-'|##|'-."#,
        #"     |  |##|  |"#,
        #"     o  |##|  o"#,
        #"        |==|"#,
        #"        |  |"#,
        #"        |  |"#,
        #"        |  |"#,
        #"       <|  |>"#,
    ]
    private static let spinSideLeft = [
        #"        ___"#,
        #"       |   |"#,
        #"     __|___|__"#,
        #"       (_- )"#,
        #"        |#|"#,
        #"        |#|"#,
        #"        o#|"#,
        #"        |=|"#,
        #"        | |"#,
        #"        | |"#,
        #"        | |"#,
        #"       <|_|"#,
    ]

    private static let face = #"(  -_-)"#
    private static let happy = #"(  ^_^)"#

    private static let rawWalk: [[String]] = {
        let arms = [armsWide, armsSwingBack, armsMid, armsSwingFront,
                    armsWide, armsSwingFront, armsMid, armsSwingBack]
        return legs.indices.map { head(face) + arms[$0] + legs[$0] }
    }()
    private static let rawSpin: [[String]] = [
        head(face) + armsMid + legs[2], spinSideRight, spinBack, spinSideLeft,
    ]
    private static let rawToe: [[String]] = [
        head(face) + armsMid + legsCrouch,
        head(happy, tip: true) + armsTip + legsOnToes,
    ]

    /// Every frame is padded to one width and height so the figure never jitters.
    static let columns: Int = (rawWalk + rawSpin + rawToe).flatMap { $0 }.map(\.count).max() ?? 0
    static let rows: Int = (rawWalk + rawSpin + rawToe).map(\.count).max() ?? 0

    private static func pad(_ lines: [String]) -> String {
        var padded = lines.map { $0.padding(toLength: columns, withPad: " ", startingAt: 0) }
        while padded.count < rows {
            padded.insert(String(repeating: " ", count: columns), at: 0)
        }
        return padded.joined(separator: "\n")
    }

    static let walk: [String] = rawWalk.map(pad)
    static let spin: [String] = rawSpin.map(pad)
    static let toe: [String] = rawToe.map(pad)

    static let moon = [
        #"     _.--''--._"#,
        #"   .'   o      '."#,
        #"  /        .     \"#,
        #" |    O         o |"#,
        #" |         o      |"#,
        #"  \   .        O /"#,
        #"   '._        _.'"#,
        #"      '--..--'"#,
    ].joined(separator: "\n")
}

// MARK: - View

private struct Star {
    var point: NSPoint
    var phase: Double
    var speed: Double
    var layer: Int          // 0 = far and faint, 2 = near and bright
}

private struct Particle {
    var pos: NSPoint
    var vel: CGVector
    var gravity: CGFloat
    var age: Double
    var life: Double
    var glyph: String
    var font: NSFont
    var bright: Bool
}

private struct Meteor {
    var pos: NSPoint
    var vel: CGVector
    var age: Double
    var life: Double
}

final class MoonwalkView: NSView {
    private enum Move { case walk, spin, toeStand }

    /// Everything that depends only on the view size, computed once per size.
    private struct Layout {
        let size: NSSize
        let font: NSFont
        let small: NSFont
        let tiny: NSFont
        let cell: NSSize        // one character of the dancer
        let figure: NSSize      // the whole dancer
        let floorY: CGFloat
        let moonOrigin: NSPoint
        let moonSize: NSSize
    }

    private var cachedLayout: Layout?
    private var lastTick: TimeInterval = 0
    private var clock: Double = 0

    private var dancerX: CGFloat = .nan
    private var stepPhase: Double = 0           // position in the walk cycle, in frames
    private var move: Move = .walk
    private var moveTime: Double = 0
    private var burstDone = false
    private var untilSpecial: Double = .random(in: 5...9)

    private var stars: [Star] = []
    private var starsSize: NSSize = .zero
    private var particles: [Particle] = []
    private var meteors: [Meteor] = []
    private var untilMeteor: Double = .random(in: 3...8)
    private var dustClock: Double = 0
    private var noteClock: Double = 0

    private let ink = NSColor(calibratedWhite: 0.94, alpha: 1)
    private let dim = NSColor(calibratedWhite: 0.45, alpha: 1)
    private let faint = NSColor(calibratedWhite: 0.28, alpha: 1)
    private let moonInk = NSColor(calibratedRed: 0.93, green: 0.90, blue: 0.74, alpha: 1)

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    // Sizes derive from the screen so the dancer looks right on any display.
    private var layout: Layout {
        if let cached = cachedLayout, cached.size == bounds.size { return cached }
        let fontSize = max(10, bounds.height * 0.36 / CGFloat(Art.rows) / 1.2)
        let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .bold)
        let small = NSFont.monospacedSystemFont(ofSize: max(9, fontSize * 0.5), weight: .regular)
        let tiny = NSFont.monospacedSystemFont(ofSize: max(7, fontSize * 0.32), weight: .regular)
        let figure = (Art.walk[0] as NSString).size(withAttributes: [.font: font])
        let charWidth = ("M" as NSString).size(withAttributes: [.font: font]).width
        let moonSize = (Art.moon as NSString).size(withAttributes: [.font: small])
        let made = Layout(
            size: bounds.size, font: font, small: small, tiny: tiny,
            cell: NSSize(width: charWidth, height: figure.height / CGFloat(Art.rows)),
            figure: figure,
            floorY: bounds.height * 0.80,
            moonOrigin: NSPoint(x: bounds.width * 0.80 - moonSize.width / 2, y: bounds.height * 0.07),
            moonSize: moonSize)
        cachedLayout = made
        return made
    }

    private func attrs(_ font: NSFont, _ color: NSColor) -> [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: color]
    }

    // MARK: Simulation

    func tick(now: TimeInterval) {
        let dt = lastTick == 0 ? 0 : min(now - lastTick, 0.1)
        lastTick = now
        guard dt > 0, bounds.width > 0, bounds.height > 0 else {
            needsDisplay = true
            return
        }
        clock += dt
        let l = layout
        let step = CGFloat(dt)

        if dancerX.isNaN { dancerX = bounds.width }
        let feetX = dancerX + l.cell.width * 9
        let bodyX = dancerX + l.cell.width * 10

        switch move {
        case .walk:
            stepPhase = (stepPhase + dt / 0.11).truncatingRemainder(dividingBy: Double(Art.walk.count))
            // The glide surges as each foot slides back and eases as the legs pass.
            let glide = 1 + 0.55 * cos(Double.pi * stepPhase / 2)
            dancerX -= bounds.width / 14 * CGFloat(glide) * step   // ~14 s to cross the screen

            dustClock += dt
            if dustClock > 0.08 {
                dustClock = 0
                particles.append(Particle(
                    pos: NSPoint(x: feetX + CGFloat.random(in: -l.cell.width...l.cell.width),
                                 y: l.floorY - l.cell.height * 0.25),
                    vel: CGVector(dx: CGFloat.random(in: 15...70), dy: CGFloat.random(in: -30 ... -6)),
                    gravity: 40, age: 0, life: Double.random(in: 0.5...1.1),
                    glyph: [".", "'", ",", "`"].randomElement() ?? ".",
                    font: l.tiny, bright: false))
            }

            noteClock += dt
            if noteClock > 1.3 {
                noteClock = 0
                particles.append(Particle(
                    pos: NSPoint(x: bodyX + l.cell.width * 4, y: l.floorY - l.figure.height * 0.85),
                    vel: CGVector(dx: CGFloat.random(in: 18...40), dy: CGFloat.random(in: -55 ... -35)),
                    gravity: -6, age: 0, life: Double.random(in: 1.8...2.6),
                    glyph: ["♪", "♫"].randomElement() ?? "♪",
                    font: l.small, bright: false))
            }

            untilSpecial -= dt
            let onStage = dancerX > bounds.width * 0.12
                && dancerX + l.figure.width < bounds.width * 0.88
            if untilSpecial <= 0 && onStage {
                begin(Bool.random() ? .spin : .toeStand)
            }

        case .spin:
            moveTime += dt
            if moveTime >= 0.07 * Double(Art.spin.count) * 3 {   // three quick turns
                begin(.toeStand)
            }

        case .toeStand:
            moveTime += dt
            if moveTime > 0.18 && !burstDone {
                burstDone = true
                sparkleBurst(at: NSPoint(x: bodyX, y: l.floorY - l.figure.height * 0.55), layout: l)
            }
            if moveTime >= 1.45 {
                begin(.walk)
                untilSpecial = .random(in: 7...13)
            }
        }

        // Let the trail leave the screen before looping back in from the right.
        if dancerX < -l.figure.width * 1.6 { dancerX = bounds.width }

        for i in particles.indices {
            particles[i].age += dt
            particles[i].vel.dy += particles[i].gravity * step
            particles[i].pos.x += particles[i].vel.dx * step
            particles[i].pos.y += particles[i].vel.dy * step
        }
        particles.removeAll { $0.age >= $0.life }

        untilMeteor -= dt
        if untilMeteor <= 0 {
            untilMeteor = .random(in: 5...14)
            meteors.append(Meteor(
                pos: NSPoint(x: CGFloat.random(in: bounds.width * 0.25...bounds.width),
                             y: CGFloat.random(in: 0...bounds.height * 0.2)),
                vel: CGVector(dx: -bounds.width * CGFloat.random(in: 0.30...0.45),
                              dy: bounds.height * CGFloat.random(in: 0.12...0.22)),
                age: 0, life: Double.random(in: 0.7...1.1)))
        }
        for i in meteors.indices {
            meteors[i].age += dt
            meteors[i].pos.x += meteors[i].vel.dx * step
            meteors[i].pos.y += meteors[i].vel.dy * step
        }
        meteors.removeAll { $0.age >= $0.life }

        needsDisplay = true
    }

    private func begin(_ next: Move) {
        move = next
        moveTime = 0
        burstDone = false
    }

    private func sparkleBurst(at center: NSPoint, layout l: Layout) {
        for _ in 0..<28 {
            let angle = CGFloat.random(in: 0...(2 * CGFloat.pi))
            let speed = CGFloat.random(in: 60...220)
            particles.append(Particle(
                pos: NSPoint(x: center.x + cos(angle) * l.cell.width * 2,
                             y: center.y + sin(angle) * l.cell.height * 2),
                vel: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed - 40),
                gravity: 90, age: 0, life: Double.random(in: 0.6...1.3),
                glyph: ["*", "+", "x", "."].randomElement() ?? "*",
                font: l.small, bright: true))
        }
    }

    private func makeStarsIfNeeded() {
        guard starsSize != bounds.size else { return }
        starsSize = bounds.size
        stars = (0..<150).map { index in
            Star(point: NSPoint(x: CGFloat.random(in: 0...max(1, bounds.width)),
                                y: CGFloat.random(in: 0...max(1, bounds.height * 0.5))),
                 phase: Double.random(in: 0...(2 * Double.pi)),
                 speed: Double.random(in: 0.4...1.8),
                 layer: index % 5 == 0 ? 2 : (index % 2 == 0 ? 1 : 0))
        }
    }

    // MARK: Drawing

    private var currentFrame: String {
        switch move {
        case .walk:
            return Art.walk[Int(stepPhase) % Art.walk.count]
        case .spin:
            return Art.spin[Int(moveTime / 0.07) % Art.spin.count]
        case .toeStand:
            return Art.toe[(moveTime < 0.18 || moveTime > 1.25) ? 0 : 1]
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        makeStarsIfNeeded()
        let l = layout
        let performing = move != .walk

        drawSky(l)
        drawStars(l)
        drawMeteors(l)

        // Stage floor, with a faint sheen fading away beneath it
        let floorCount = Int(ceil(bounds.width / max(1, l.cell.width))) + 1
        (String(repeating: "=", count: floorCount) as NSString)
            .draw(at: NSPoint(x: 0, y: l.floorY), withAttributes: attrs(l.font, dim))
        NSGradient(colors: [NSColor(calibratedWhite: 1, alpha: 0.07), NSColor(calibratedWhite: 1, alpha: 0)])?
            .draw(from: NSPoint(x: 0, y: l.floorY + l.cell.height * 0.7),
                  to: NSPoint(x: 0, y: bounds.height),
                  options: [])

        guard !dancerX.isNaN else { return }

        let bodyX = dancerX + l.cell.width * 10
        drawSpotlight(l, centerX: bodyX, boost: performing)

        // The dancer bobs a little with each step and rises onto the toes for the pose.
        var lift: CGFloat = 0
        switch move {
        case .walk: lift = CGFloat(abs(sin(Double.pi * stepPhase / 4))) * l.cell.height * 0.07
        case .spin: lift = 0
        case .toeStand: lift = (moveTime < 0.18 || moveTime > 1.25) ? 0 : l.cell.height * 0.3
        }
        let frame = currentFrame as NSString
        let origin = NSPoint(x: dancerX,
                             y: l.floorY - l.figure.height + l.cell.height * 0.15 - lift)

        // Reflection on the glossy floor: the same frame mirrored and squashed.
        if let ctx = NSGraphicsContext.current?.cgContext {
            ctx.saveGState()
            let feetY = origin.y + l.figure.height
            ctx.translateBy(x: 0, y: l.floorY + l.cell.height * 0.75 + lift + feetY * 0.5)
            ctx.scaleBy(x: 1, y: -0.5)
            frame.draw(at: origin, withAttributes: attrs(l.font, ink.withAlphaComponent(0.2)))
            ctx.restoreGState()
        }
        NSGradient(colors: [NSColor(calibratedWhite: 0, alpha: 0), NSColor(calibratedWhite: 0, alpha: 0.95)])?
            .draw(from: NSPoint(x: 0, y: l.floorY + l.cell.height),
                  to: NSPoint(x: 0, y: min(bounds.height, l.floorY + l.cell.height + l.figure.height * 0.45)),
                  options: [.drawsAfterEndingLocation])

        // Motion trail: earlier steps ghosted where the dancer has just been.
        if move == .walk {
            let count = Art.walk.count
            let index = Int(stepPhase) % count
            for (ghost, alpha) in [(2, 0.07), (1, 0.15)] {
                let past = Art.walk[(index - ghost + count) % count] as NSString
                past.draw(at: NSPoint(x: origin.x + CGFloat(ghost) * l.cell.width * 1.7, y: origin.y),
                          withAttributes: attrs(l.font, ink.withAlphaComponent(CGFloat(alpha))))
            }
        }

        frame.draw(at: origin, withAttributes: attrs(l.font, ink))

        // Dust, sparkles and notes
        for particle in particles {
            let fade = CGFloat(max(0, 1 - particle.age / particle.life))
            let color = (particle.bright ? ink : dim).withAlphaComponent(fade)
            (particle.glyph as NSString).draw(at: particle.pos, withAttributes: attrs(particle.font, color))
        }
    }

    private func drawSky(_ l: Layout) {
        // Deep night blue overhead, a touch lighter toward the horizon.
        NSGradient(colors: [
            NSColor(calibratedRed: 0.00, green: 0.00, blue: 0.02, alpha: 1),
            NSColor(calibratedRed: 0.03, green: 0.04, blue: 0.10, alpha: 1),
        ])?.draw(from: NSPoint(x: 0, y: 0), to: NSPoint(x: 0, y: l.floorY), options: [])

        // Moon with a soft halo that breathes slowly
        let center = NSPoint(x: l.moonOrigin.x + l.moonSize.width / 2,
                             y: l.moonOrigin.y + l.moonSize.height / 2)
        let halo = 0.13 + 0.03 * sin(clock * 0.5)
        NSGradient(colors: [
            NSColor(calibratedRed: 0.95, green: 0.92, blue: 0.75, alpha: CGFloat(halo)),
            NSColor(calibratedRed: 0.95, green: 0.92, blue: 0.75, alpha: 0),
        ])?.draw(fromCenter: center, radius: l.moonSize.height * 0.3,
                 toCenter: center, radius: l.moonSize.height * 1.5, options: [])
        (Art.moon as NSString).draw(at: l.moonOrigin, withAttributes: attrs(l.small, moonInk))
    }

    private func drawStars(_ l: Layout) {
        let moonRect = NSRect(origin: l.moonOrigin, size: l.moonSize).insetBy(dx: -8, dy: -8)
        let fonts = [l.tiny, l.tiny, l.small]
        let drift: [CGFloat] = [1.5, 3, 6]      // nearer stars slide past faster
        let wrap = bounds.width + 20
        for star in stars {
            let x = (star.point.x + CGFloat(clock) * drift[star.layer])
                .truncatingRemainder(dividingBy: wrap) - 10
            let point = NSPoint(x: x, y: star.point.y)
            if moonRect.contains(point) { continue }

            let level = sin(clock * star.speed + star.phase)
            let glyph: String
            let color: NSColor
            switch star.layer {
            case 2:
                glyph = level > 0.7 ? "*" : (level > 0 ? "+" : ".")
                color = level > 0.7 ? ink : dim
            case 1:
                glyph = level > 0.5 ? "+" : "."
                color = level > 0.5 ? dim : faint
            default:
                glyph = "."
                color = level > 0 ? dim : faint
            }
            (glyph as NSString).draw(at: point, withAttributes: attrs(fonts[star.layer], color))
        }
    }

    private func drawMeteors(_ l: Layout) {
        let trail = ["*", "+", "-", "-", "-", ".", ".", "."]
        for meteor in meteors {
            let length = max(1, hypot(meteor.vel.dx, meteor.vel.dy))
            let ux = meteor.vel.dx / length
            let uy = meteor.vel.dy / length
            let fade = CGFloat(sin(Double.pi * min(1, meteor.age / meteor.life)))   // in, then out
            let spacing = l.cell.width * 0.6
            for (i, glyph) in trail.enumerated() {
                let alpha = fade * (1 - CGFloat(i) / CGFloat(trail.count))
                let point = NSPoint(x: meteor.pos.x - ux * spacing * CGFloat(i),
                                    y: meteor.pos.y - uy * spacing * CGFloat(i))
                (glyph as NSString).draw(at: point,
                                         withAttributes: attrs(l.small, ink.withAlphaComponent(alpha)))
            }
        }
    }

    /// A beam from above the stage that follows the dancer, and its pool on the floor.
    private func drawSpotlight(_ l: Layout, centerX: CGFloat, boost: Bool) {
        let strength: CGFloat = boost ? 1.7 : 1
        let sourceX = centerX + (bounds.midX - centerX) * 0.35
        let poolRadius = l.figure.width * 0.62

        let beam = NSBezierPath()
        beam.move(to: NSPoint(x: sourceX - l.cell.width, y: 0))
        beam.line(to: NSPoint(x: sourceX + l.cell.width, y: 0))
        beam.line(to: NSPoint(x: centerX + poolRadius, y: l.floorY + l.cell.height * 0.5))
        beam.line(to: NSPoint(x: centerX - poolRadius, y: l.floorY + l.cell.height * 0.5))
        beam.close()

        NSGraphicsContext.saveGraphicsState()
        beam.addClip()
        NSGradient(colors: [
            NSColor(calibratedWhite: 1, alpha: 0.10 * strength),
            NSColor(calibratedWhite: 1, alpha: 0.025 * strength),
        ])?.draw(from: NSPoint(x: 0, y: 0), to: NSPoint(x: 0, y: l.floorY), options: [.drawsAfterEndingLocation])
        NSGraphicsContext.restoreGraphicsState()

        let poolY = l.floorY + l.cell.height * 0.5
        for (scale, alpha) in [(CGFloat(1.0), CGFloat(0.05)), (CGFloat(0.6), CGFloat(0.06))] {
            let rx = poolRadius * scale
            let ry = l.cell.height * 0.55 * scale
            NSColor(calibratedWhite: 1, alpha: alpha * strength).setFill()
            NSBezierPath(ovalIn: NSRect(x: centerX - rx, y: poolY - ry, width: rx * 2, height: ry * 2)).fill()
        }
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windows: [NSWindow] = []
    private var timer: Timer?
    private var statusItem: NSStatusItem!
    private var loginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        buildWindows()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            let now = ProcessInfo.processInfo.systemUptime
            self?.windows.forEach { ($0.contentView as? MoonwalkView)?.tick(now: now) }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// One borderless window per display, sitting at the wallpaper level:
    /// above the real wallpaper, below desktop icons and every normal window.
    private func buildWindows() {
        windows.forEach { $0.orderOut(nil) }
        windows = NSScreen.screens.map { screen in
            let window = NSWindow(contentRect: screen.frame, styleMask: .borderless,
                                  backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            window.ignoresMouseEvents = true
            window.hasShadow = false
            window.isOpaque = true
            window.backgroundColor = .black
            window.contentView = MoonwalkView(frame: NSRect(origin: .zero, size: screen.frame.size))
            window.setFrame(screen.frame, display: true)
            window.orderFront(nil)
            return window
        }
    }

    @objc private func screensChanged() { buildWindows() }

    private func buildMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🕺"

        let menu = NSMenu()
        loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
        loginItem.target = self
        if #available(macOS 13.0, *) {
            loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
            menu.addItem(loginItem)
            menu.addItem(.separator())
        }
        let quit = NSMenuItem(title: "Quit Moonwalk", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
        statusItem.menu = menu
    }

    @objc private func toggleLogin() {
        guard #available(macOS 13.0, *) else { return }
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Moonwalk: could not change login item: \(error.localizedDescription)")
        }
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // no Dock icon; lives in the menu bar
app.run()
