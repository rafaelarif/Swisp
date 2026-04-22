import AppKit

// Entry point — bootstraps the NSApplication with our AppDelegate.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
