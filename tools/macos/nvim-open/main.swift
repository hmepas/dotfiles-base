import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let ghosttyBundleID = "com.mitchellh.ghostty"
    private let nvimPath = "/opt/homebrew/bin/nvim"
    private var handledOpen = false

    func application(_ application: NSApplication, open urls: [URL]) {
        handledOpen = true
        let paths = urls.filter(\.isFileURL).map(\.path)
        openInGhostty(paths: paths)
        finishSoon()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self, !self.handledOpen else { return }
            self.openInGhostty(paths: [])
            self.finishSoon()
        }
    }

    private func openInGhostty(paths: [String]) {
        let workingDir = resolveWorkingDirectory(paths: paths)
        let pathEnv = buildPathEnv()

        if isGhosttyRunning(), openInRunningGhostty(paths: paths, workingDir: workingDir, pathEnv: pathEnv) {
            return
        }
        launchFreshGhostty(paths: paths, workingDir: workingDir, pathEnv: pathEnv)
    }

    private func isGhosttyRunning() -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: ghosttyBundleID).isEmpty
    }

    private func openInRunningGhostty(paths: [String], workingDir: String?, pathEnv: String) -> Bool {
        let cmdParts = [nvimPath] + paths.map(shellQuote)
        let command = cmdParts.joined(separator: " ")

        var lines: [String] = [
            "tell application id \"\(ghosttyBundleID)\"",
            "    set cfg to new surface configuration",
        ]
        if let workingDir {
            lines.append("    set initial working directory of cfg to \(appleScriptQuote(workingDir))")
        }
        lines.append("    set command of cfg to \(appleScriptQuote(command))")
        lines.append("    set wait after command of cfg to false")
        lines.append("    set environment variables of cfg to {\(appleScriptQuote("PATH=\(pathEnv)")), \"LANG=en_US.UTF-8\"}")
        lines.append("    set win to new window with configuration cfg")
        lines.append("    activate window win")
        lines.append("    activate")
        lines.append("end tell")

        let source = lines.joined(separator: "\n")
        guard let script = NSAppleScript(source: source) else { return false }
        var errorInfo: NSDictionary?
        _ = script.executeAndReturnError(&errorInfo)
        return errorInfo == nil
    }

    private func launchFreshGhostty(paths: [String], workingDir: String?, pathEnv: String) {
        var args = [
            "-na", "/Applications/Ghostty.app",
            "--args",
            "--env=PATH=\(pathEnv)",
            "--env=LANG=en_US.UTF-8",
        ]
        if let workingDir {
            args.append("--working-directory=\(workingDir)")
        }
        args.append(contentsOf: ["-e", nvimPath])
        args.append(contentsOf: paths)

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        proc.arguments = args
        try? proc.run()
        proc.waitUntilExit()
    }

    private func resolveWorkingDirectory(paths: [String]) -> String? {
        guard let first = paths.first else { return nil }
        var isDir: ObjCBool = false
        let dir: String
        if FileManager.default.fileExists(atPath: first, isDirectory: &isDir), isDir.boolValue {
            dir = first
        } else {
            dir = (first as NSString).deletingLastPathComponent
        }
        return dir.isEmpty ? nil : dir
    }

    private func buildPathEnv() -> String {
        let home = NSHomeDirectory()
        return [
            "\(home)/.local/bin",
            "\(home)/bin",
            "/opt/homebrew/bin",
            "/opt/homebrew/sbin",
            "/usr/local/bin",
            "\(home)/.cargo/bin",
            "\(home)/.swiftly/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin",
        ].joined(separator: ":")
    }

    private func shellQuote(_ s: String) -> String {
        "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func appleScriptQuote(_ s: String) -> String {
        let escaped = s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "\"\(escaped)\""
    }

    private func finishSoon() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            NSApp.terminate(nil)
        }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
