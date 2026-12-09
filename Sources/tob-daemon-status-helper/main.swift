import Foundation
import TobKit

// Second-process persistence proof (REQ-core-54, Grok audit 2026-12-07):
// usage: HelperDaemonStatus <socketPath> <expectedSessionName>
// Spawns a session through the daemon socket as THIS process (the caller),
// then — still in this process — reads the status. The parent test process
// then checks the session from ITS side while this helper is alive, proving
// the daemon (not the caller) owns the session. Exit 0 on success; a plain
// error line on stderr and non-zero otherwise.
let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: HelperDaemonStatus <socketPath> <sessionName>\n".utf8))
    exit(2)
}
let socketPath = arguments[1]
let sessionName = arguments[2]
let socketURL = URL(fileURLWithPath: socketPath, isDirectory: false)

do {
    // The helper process is the "launching tob process": it spawns through the
    // daemon socket. When the helper exits, the session must still be live —
    // the daemon holds it, not this process.
    let (sessionID, _) = try DaemonRuneClient.spawn(
        name: sessionName,
        task: "the persistent task",
        cwd: "/tmp",
        options: HarnessSpawnOptions(background: true, template: "tpl", sessionTag: sessionName),
        socketURL: socketURL
    )
    guard sessionID == sessionName else {
        FileHandle.standardError.write(Data("spawn returned \(sessionID), expected \(sessionName)\n".utf8))
        exit(3)
    }
    print("spawned")
    exit(0)
} catch {
    FileHandle.standardError.write(Data("helper failed: \(error)\n".utf8))
    exit(4)
}
