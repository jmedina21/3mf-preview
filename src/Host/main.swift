import AppKit

/// Minimal host app. Its only job is to be a registrable bundle that carries the
/// Quick Look extensions and declares the `.3mf` UTType. It shows a small status
/// window when launched.
final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 180),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered, defer: false)
        window.title = "3mf Preview"
        window.center()

        let label = NSTextField(wrappingLabelWithString:
            "3mf Preview is installed.\n\n" +
            "Finder now shows the embedded render for .3mf files as their icon, " +
            "and the spacebar Quick Look preview works too.\n\n" +
            "You can quit this window — the previews keep working.")
        label.alignment = .center
        label.isEditable = false
        label.frame = NSRect(x: 24, y: 24, width: 412, height: 132)
        window.contentView?.addSubview(label)

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
