import AppKit

// Keep the state-machine test runnable without a graphical login session.
if CommandLine.arguments.contains("--self-test") {
 selfTest()
} else {
 let app=NSApplication.shared
 let delegate=Welcome()
 app.delegate=delegate
 app.setActivationPolicy(.accessory)
 app.run()
}
