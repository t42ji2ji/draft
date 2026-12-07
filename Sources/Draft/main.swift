import AppKit

// `Draft mcp`: the library tools other AI apps connect to. `Draft mcp propose`: the assistant panel's edit tool,
// spawned by the Claude Code or Codex turn the panel runs.
if CommandLine.arguments.dropFirst().first == "mcp" {
    EditServer.run(library: CommandLine.arguments.dropFirst(2).first != "propose")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
