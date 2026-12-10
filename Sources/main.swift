import Cocoa
import ServiceManagement

// MARK: - ASCII art

/// The dancer faces right and glides left, which is what makes it a moonwalk.
/// Raw strings (#"""..."""#) are used so backslashes need no escaping.
enum Art {
    static let rawFrames: [String] = [
        // 1: back leg stretched flat behind, front heel raised
        #"""
              _____
           ___|___|___
              (  -_-)
             __|##|__
            /  |##|  \
           o   |##|   o
               /  \
             _/    \
           _/_      \>
        """#,
        // 2: legs passing
        #"""
              _____
           ___|___|___
              (  -_-)
              _|##|_
             / |##| \
             o |##| o
               |  |
               | /
              _|/>
        """#,
        // 3: other leg stretched back, front knee bent on the toe
        #"""
              _____
           ___|___|___
              (  -_-)
             __|##|__
            /  |##|  \
           o   |##|   o
               /  \
              /   _\
           __/   /_>
        """#,
        // 4: legs passing again
        #"""
              _____
           ___|___|___
              (  -_-)
              _|##|_
             / |##| \
             o |##| o
               |  |
                \ |
               _/_|>
        """#,
    ]

    /// Frames padded to a common width and height so the figure never jitters.
    static let frames: [String] = {
        let split = rawFrames.map { $0.components(separatedBy: "\n") }
        let width = split.flatMap { $0 }.map(\.count).max() ?? 0
        let height = split.map(\.count).max() ?? 0
        return split.map { lines in
            var padded = lines.map { $0.padding(toLength: width, withPad: " ", startingAt: 0) }
            while padded.count < height {
                padded.insert(String(repeating: " ", count: width), at: 0)
            }
            return padded.joined(separator: "\n")
        }
    }()

    static let columns: Int = frames[0].components(separatedBy: "\n")[0].count
    static let rows: Int = frames[0].components(separatedBy: "\n").count
}

// MARK: - View

struct Star {
    var point: NSPoint
    var phase: Double
    var speed: Double
}

final class MoonwalkView: NSView {
    private var dancerX: CGFloat = .nan
    private var lastTick: TimeInterval = 0
    private var stars: [Star] = []
    private var starsSize: NSSize = .zero

    private let ink = NSColor(calibratedWhite: 0.92, alpha: 1)
    private let dim = NSColor(calibratedWhite: 0.45, alpha: 1)

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    // Sizes derive from the screen so the dancer looks right on any display.
    private var fontSize: CGFloat { max(10, bounds.height * 0.30 / CGFloat(Art.rows) / 1.2) }
    private var font: NSFont { NSFont.monospacedSystemFont(ofSize: fontSize, weight: .bold) }
    private var smallFont: NSFont { NSFont.monospacedSystemFont(ofSize: max(9, fontSize * 0.45), weight: .regular) }

    func tick(now: TimeInterval) {
        let dt = lastTick == 0 ? 0 : min(now - lastTick, 0.1)
        lastTick = now

        let charWidth = ("M" as NSString).size(withAttributes: [.font: font]).width
        let dancerWidth = charWidth * CGFloat(Art.columns)

        if dancerX.isNaN { dancerX = bounds.width }
        dancerX -= bounds.width / 14 * CGFloat(dt)          // ~14 s to cross the screen
        if dancerX < -dancerWidth { dancerX = bounds.width } // loop back in from the right

        needsDisplay = true
    }

    private func makeStarsIfNeeded() {
        guard starsSize != bounds.size else { return }
        starsSize = bounds.size
        stars = (0..<70).map { _ in
            Star(point: NSPoint(x: .random(in: 0...max(1, bounds.width)),
                                y: .random(in: 0...max(1, bounds.height * 0.55))),
                 phase: .random(in: 0...(2 * .pi)),
                 speed: .random(in: 0.4...1.6))
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        makeStarsIfNeeded()

        let now = ProcessInfo.processInfo.systemUptime

        // Twinkling stars
        for star in stars {
            let level = sin(now * star.speed + star.phase)
            let glyph = level > 0.6 ? "*" : (level > 0 ? "+" : ".")
            let color = level > 0.6 ? ink : dim
            (glyph as NSString).draw(at: star.point, withAttributes: [.font: smallFont, .foregroundColor: color])
        }

        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
        let charSize = ("M" as NSString).size(withAttributes: attrs)
        let frameIndex = Int(now / 0.22) % Art.frames.count
        let frame = Art.frames[frameIndex] as NSString
        let frameSize = frame.size(withAttributes: attrs)

        // Stage floor
        let floorY = bounds.height * 0.80
        let floorCount = Int(ceil(bounds.width / max(1, charSize.width))) + 1
        (String(repeating: "=", count: floorCount) as NSString)
            .draw(at: NSPoint(x: 0, y: floorY), withAttributes: [.font: font, .foregroundColor: dim])

        // Dancer, standing on the floor
        if !dancerX.isNaN {
            frame.draw(at: NSPoint(x: dancerX, y: floorY - frameSize.height + charSize.height * 0.15),
                       withAttributes: attrs)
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
