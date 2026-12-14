import XCTest
import Foundation
@testable import tob
@testable import TobKit

final class VaultTests: XCTestCase {
    // MARK: - Root resolution

    func testResolveRootDefaultsToHomeVault() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-home-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let root = Vault.resolveRoot(env: nil, home: home)
        XCTAssertEqual(root.path, home.appendingPathComponent("Vault", isDirectory: true).path)
        XCTAssertEqual(root.lastPathComponent, "Vault")
    }

    func testResolveRootHonorsInjectedEnvAndExpandsTilde() throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-home-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let custom = home.appendingPathComponent("CustomVault", isDirectory: true)
        XCTAssertEqual(Vault.resolveRoot(env: custom.path, home: home).path, custom.path)

        let tildeRoot = Vault.resolveRoot(env: "~/TobVaultOverride", home: home)
        XCTAssertEqual(tildeRoot.path, ("~/TobVaultOverride" as NSString).expandingTildeInPath)
    }

    // MARK: - init

    func testInitCreatesLayoutAndIsIdempotent() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-init-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let first = Vault.createLayout(root: root)
        XCTAssertFalse(first.isEmpty, "init creates the root, agents/ folders, people/, and README")
        for folder in Vault.agentFolders {
            XCTAssertTrue(FileManager.default.fileExists(atPath: root
                .appendingPathComponent("agents", isDirectory: true)
                .appendingPathComponent(folder, isDirectory: true).path))
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("people", isDirectory: true).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("README.md", isDirectory: false).path))

        let second = Vault.createLayout(root: root)
        XCTAssertTrue(second.isEmpty, "init never overwrites and a second run creates nothing")
    }

    // MARK: - add

    func testAddCreatesNewPeopleFolderWithStub() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-add-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let result = try Vault.addHuman(root: root, name: "leif")
        XCTAssertTrue(result.created)
        XCTAssertEqual(result.linkedTo, nil)
        let leifDir = root.appendingPathComponent("people", isDirectory: true)
            .appendingPathComponent("leif", isDirectory: true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: leifDir.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: leifDir.appendingPathComponent("README.md", isDirectory: false).path))

        XCTAssertThrowsError(try Vault.addHuman(root: root, name: "leif")) { error in
            XCTAssertEqual(error as? VaultError, VaultError.alreadyExists("leif"))
        }
    }

    func testAddLinksExistingDirectoryAndRejectsBadName() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-add-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-source-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)

        let result = try Vault.addHuman(root: root, name: "tob", linkPath: source.path)
        XCTAssertTrue(result.created)
        XCTAssertEqual(result.linkedTo, source.path)
        let link = root.appendingPathComponent("people", isDirectory: true)
            .appendingPathComponent("tob", isDirectory: true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: link.path))

        XCTAssertTrue(Vault.isValidName("tob"))
        XCTAssertTrue(Vault.isValidName("9lives"))
        XCTAssertFalse(Vault.isValidName("-lead"))
        XCTAssertFalse(Vault.isValidName("Lead_Name"))
        XCTAssertFalse(Vault.isValidName("lead name"))
        XCTAssertThrowsError(try Vault.addHuman(root: root, name: "Bad_Name")) { error in
            XCTAssertEqual(error as? VaultError, VaultError.invalidName("Bad_Name"))
        }
    }

    func testAddRejectsMissingOrFileLinkPath() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-add-bad-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-add-file-\(UUID().uuidString).txt", isDirectory: false)
        try "not a dir\n".write(to: file, atomically: true, encoding: .utf8)

        // missing path
        XCTAssertThrowsError(try Vault.addHuman(root: root, name: "leif", linkPath: "/no/such/dir/at/all")) { error in
            XCTAssertEqual(error as? VaultError, VaultError.missingFolder("/no/such/dir/at/all"))
        }
        // existing file, not a directory
        XCTAssertThrowsError(try Vault.addHuman(root: root, name: "leif", linkPath: file.path)) { error in
            XCTAssertEqual(error as? VaultError, VaultError.missingFolder(file.path))
        }
        // a real directory still links
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-add-src2-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let ok = try Vault.addHuman(root: root, name: "tob", linkPath: source.path)
        XCTAssertTrue(ok.created)
        XCTAssertEqual(ok.linkedTo, source.path)
    }

    // MARK: - ls

    func testListChildrenJoinsComponentsOntoRootLikeNewNote() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-ls-\(UUID().uuidString)", isDirectory: true)
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-ls-src-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        try Vault.noteContent(title: "Symlinked Note", date: "2026-11-21")
            .write(to: source.appendingPathComponent("2026-11-21-symlinked-note.md", isDirectory: false), atomically: true, encoding: .utf8)
        let inbox = root.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        try Vault.noteContent(title: "Agent Note", date: "2026-11-21")
            .write(to: inbox.appendingPathComponent("2026-11-21-agent-note.md", isDirectory: false), atomically: true, encoding: .utf8)
        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let leif = people.appendingPathComponent("leif", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: leif, withDestinationURL: source)

        // default: agents/
        XCTAssertEqual(try Vault.listChildren(root: root, folder: nil), ["inbox"])
        // `ls agents` lists agents/, not the root
        XCTAssertEqual(try Vault.listChildren(root: root, folder: "agents"), ["inbox"])
        // `ls people` lists people/
        XCTAssertEqual(try Vault.listChildren(root: root, folder: "people"), ["leif"])
        // `ls people/<name>` lists the linked person dir
        XCTAssertEqual(try Vault.listChildren(root: root, folder: "people/leif"), ["2026-11-21-symlinked-note.md"])
        // `ls inbox` lists agents/inbox
        XCTAssertEqual(try Vault.listChildren(root: root, folder: "inbox"), ["2026-11-21-agent-note.md"])
        // `ls agents/inbox` lists agents/inbox
        XCTAssertEqual(try Vault.listChildren(root: root, folder: "agents/inbox"), ["2026-11-21-agent-note.md"])

        do {
            _ = try Vault.listChildren(root: root, folder: "nope")
            return XCTFail("expected a missing-folder error")
        } catch let error as VaultError {
            guard case .missingFolder = error else { return XCTFail("wrong error: \(error)") }
        }
    }

    // MARK: - new

    func testNewNoteCreatesDatedSlugFile() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-new-\(UUID().uuidString)", isDirectory: true)
        let inbox = root.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)

        let url = try Vault.newNote(root: root, folder: "inbox", title: "Hello World! Foo")
        XCTAssertEqual(url.lastPathComponent.hasSuffix(".md"), true)
        let slugParts = Vault.slug(from: "Hello World! Foo").split(separator: "-").map(String.init)
        XCTAssertEqual(slugParts, ["hello", "world", "foo"])

        do {
            _ = try Vault.newNote(root: root, folder: "inbox", title: "Hello World! Foo")
            XCTFail("expected an already-exists error")
        } catch let error as VaultError {
            guard case .alreadyExists = error else { return XCTFail("wrong error: \(error)") }
        }

        do {
            _ = try Vault.newNote(root: root, folder: "nope", title: "x")
            return XCTFail("expected a missing-folder error")
        } catch let error as VaultError {
            guard case .missingFolder = error else { return XCTFail("wrong error: \(error)") }
        }
    }

    // MARK: - new: agent notes only

    func testNewNoteWritesAgentNotesOnly() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-new-only-\(UUID().uuidString)", isDirectory: true)
        let inbox = root.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)

        // `people/<name>` is rejected outright
        XCTAssertThrowsError(try Vault.newNote(root: root, folder: "people/leif", title: "Nope")) { error in
            XCTAssertEqual(error as? VaultError, VaultError.agentNotesOnly("people/leif"))
        }
        // escaping through `../` is rejected too
        XCTAssertThrowsError(try Vault.newNote(root: root, folder: "../people/leif", title: "Nope")) { error in
            XCTAssertEqual(error as? VaultError, VaultError.agentNotesOnly("../people/leif"))
        }
        // a leading `agents/` is accepted and lands in agents/
        let url = try Vault.newNote(root: root, folder: "agents/inbox", title: "Hello")
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertTrue(url.path.hasPrefix(root.appendingPathComponent("agents", isDirectory: true).path))
    }

    // MARK: - slug + note template

    func testSlugLowercasesCollapsesTrimsAndCuts() {
        XCTAssertEqual(Vault.slug(from: "Hello   World! Foo -- Bar"), "hello-world-foo-bar")
        XCTAssertEqual(Vault.slug(from: "  --Leading and trailing--  "), "leading-and-trailing")
        XCTAssertEqual(Vault.slug(from: "A"), "a")
        XCTAssertEqual(Vault.slug(from: "Émile"), "mile", "only a-z0-9 survive")
        XCTAssertEqual(Vault.slug(from: String(repeating: "a", count: 80)).count, 60)
    }

    func testNoteTemplateIsExact() {
        let content = Vault.noteContent(title: "My Title", date: "2026-11-21")
        XCTAssertEqual(
            content,
            "---\ntitle: My Title\ndate: 2026-11-21\ntags: []\nsource: \n---\n\n# My Title\n\n"
        )
    }

    // MARK: - front matter title

    func testFrontMatterTitleOnlyMatchesTitleLine() {
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: My Title\ndate: 2026-11-21\n---\n"), "My Title")
        XCTAssertNil(Vault.frontMatterTitle(ofContents: "---\ntitle:NoSpace\ndate: 2026-11-21\n---\n"))
        XCTAssertNil(Vault.frontMatterTitle(ofContents: "---\nTitle: Nope\n---\n"))
        XCTAssertNil(Vault.frontMatterTitle(ofContents: "---\nsource: leif\n---\n"))
    }

    func testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-title-fallback-\(UUID().uuidString)", isDirectory: true)
        let inbox = dir.appendingPathComponent("agents/inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)

        // No title line: the file name loses only the ".md" extension, not one character.
        let untitled = inbox.appendingPathComponent("My Note.md")
        try "\n# My Note\n\nBody.\n".write(to: untitled, atomically: true, encoding: .utf8)
        XCTAssertEqual(Vault.title(ofFile: untitled), "My Note")

        // The pre-fix behavior kept everything but the last character ("My Not").
        let short = inbox.appendingPathComponent("note.md")
        try "body only\n".write(to: short, atomically: true, encoding: .utf8)
        XCTAssertEqual(Vault.title(ofFile: short), "note")

        // Front matter still wins over the file name.
        let titled = inbox.appendingPathComponent("raw-name.md")
        try "---\ntitle: Front Title\ndate: 2026-11-25\n---\n\n# Front Title\n".write(to: titled, atomically: true, encoding: .utf8)
        XCTAssertEqual(Vault.title(ofFile: titled), "Front Title")

        // A name that is only the extension keeps its name rather than becoming empty.
        let bare = inbox.appendingPathComponent(".md")
        try "x\n".write(to: bare, atomically: true, encoding: .utf8)
        XCTAssertEqual(Vault.title(ofFile: bare), ".md")

        // End to end: the rebuilt index lists the untitled note under its full stem.
        let entries = Vault.indexEntries(agentsDir: dir.appendingPathComponent("agents", isDirectory: true))
        let mine = entries.first { $0.filename == "My Note.md" }
        XCTAssertEqual(mine?.title, "My Note")
    }

    func testIndexSkipsSymlinkedAndNonRegularNotes() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-index-boundary-\(UUID().uuidString)", isDirectory: true)
        let agents = dir.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let people = dir.appendingPathComponent("people/leif", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        try "---\ntitle: Leif Human Note\ndate: 2026-11-20\n---\n\n# Leif Human Note\n"
            .write(to: people.appendingPathComponent("n.md"), atomically: true, encoding: .utf8)

        // A regular note: still listed, exactly as before.
        try "---\ntitle: Regular Agent Note\ndate: 2026-11-25\n---\n\n# Regular Agent Note\n"
            .write(to: inbox.appendingPathComponent("regular.md"), atomically: true, encoding: .utf8)

        // The planted hole: a symlinked .md pointing at the people/ note.
        try FileManager.default.createSymbolicLink(
            at: inbox.appendingPathComponent("x.md", isDirectory: false),
            withDestinationURL: people.appendingPathComponent("n.md", isDirectory: false)
        )

        let entries = Vault.indexEntries(agentsDir: agents)
        XCTAssertEqual(entries.map(\.filename).sorted(), ["regular.md"], "the escaping symlink must not be indexed")
        let content = Vault.indexContent(entries: entries)
        XCTAssertTrue(content.contains("Regular Agent Note"))
        XCTAssertFalse(content.contains("Leif Human Note"), "the rebuilt index must never carry the outside note's title:\n\(content)")

        // A dangling escaping symlink is skipped as well.
        try FileManager.default.createSymbolicLink(
            at: inbox.appendingPathComponent("ghost.md", isDirectory: false),
            withDestinationURL: people.appendingPathComponent("never.md", isDirectory: false)
        )
        // And a non-regular entry (fifo) is not a note: listing it would be a read trap.
        let fifo = inbox.appendingPathComponent("pipe.md", isDirectory: false)
        _ = try Shell.run("/usr/bin/mkfifo", arguments: [fifo.path])
        let withExtras = Vault.indexEntries(agentsDir: agents)
        XCTAssertEqual(withExtras.map(\.filename).sorted(), ["regular.md"], "dangling symlinks and non-regular files are skipped")
    }

    func testFrontMatterTitleDropsSurroundingYamlQuotes() throws {
        // Double-quoted and single-quoted scalars index as their contents.
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: \"X\"\ndate: 2026-11-25\n---\n"), "X")
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: 'X'\ndate: 2026-11-25\n---\n"), "X")
        // Unquoted is unchanged; quotes must match on both ends to be stripped.
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: My Title\ndate: 2026-11-25\n---\n"), "My Title")
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: \"X\ndate: 2026-11-25\n---\n"), "\"X")
        XCTAssertEqual(Vault.frontMatterTitle(ofContents: "---\ntitle: X\"\ndate: 2026-11-25\n---\n"), "X\"")
        // A pair of nothing is empty, so the note falls back to its file name.
        XCTAssertNil(Vault.frontMatterTitle(ofContents: "---\ntitle: \"\"\ndate: 2026-11-25\n---\n"))

        // End to end: a quoted front-matter title reaches the index without quotes.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-quote-title-\(UUID().uuidString)", isDirectory: true)
        let inbox = dir.appendingPathComponent("agents/inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let url = inbox.appendingPathComponent("raw-name.md")
        try "---\ntitle: \"Quoted Note\"\ndate: 2026-11-25\n---\n\n# Quoted Note\n".write(to: url, atomically: true, encoding: .utf8)
        let entry = Vault.indexEntries(agentsDir: dir.appendingPathComponent("agents", isDirectory: true))
            .first { $0.filename == "raw-name.md" }
        XCTAssertEqual(entry?.title, "Quoted Note")
    }

    func testVaultErrorDescriptionsAreReadable() {
        XCTAssertEqual(VaultError.invalidName("Bad").description, "invalid name: Bad")
        XCTAssertEqual(VaultError.missingFolder("nope").description, "missing folder: nope")
        XCTAssertEqual(VaultError.git("git commit failed: boom").description, "git commit failed: boom")
        XCTAssertEqual(
            VaultError.agentNotesOnly("people/x").description,
            "tob vault new writes agent notes only; people write in their own vault (Obsidian)"
        )
    }

    // MARK: - find argv

    func testFindArgsBuildRgAndGrepArgv() {
        XCTAssertEqual(
            Vault.findArgs(regex: "flint", paths: ["/tmp/Vault/agents"], all: false, useRipgrep: true),
            ["-n", "-i", "--color=never", "-C", "1", "--glob", "*.md", "--", "flint", "/tmp/Vault/agents"]
        )
        XCTAssertEqual(
            Vault.findArgs(regex: "flint", paths: ["/tmp/Vault/agents"], all: true, useRipgrep: true),
            ["-n", "-i", "--color=never", "-C", "1", "--glob", "*.md", "-L", "--", "flint", "/tmp/Vault/agents"]
        )
        XCTAssertEqual(
            Vault.findArgs(regex: "flint", paths: ["/tmp/Vault/agents"], all: false, useRipgrep: false),
            ["-rniE", "-C", "1", "--include", "*.md", "--", "flint", "/tmp/Vault/agents"]
        )
        // BSD grep follows symlinks with -r -S. GNU grep follows them with -R.
#if os(Linux)
        let grepAll = ["-RniE", "-C", "1", "--include", "*.md", "--", "flint", "/tmp/Vault/agents"]
#else
        let grepAll = ["-rniE", "-C", "1", "--include", "*.md", "-S", "--", "flint", "/tmp/Vault/agents"]
#endif
        XCTAssertEqual(
            Vault.findArgs(regex: "flint", paths: ["/tmp/Vault/agents"], all: true, useRipgrep: false),
            grepAll
        )
    }

    // MARK: - index content

    func testIndexContentSectionsInOrderAndEmptySectionMarker() {
        let content = Vault.indexContent(entries: [])
        XCTAssertTrue(content.hasPrefix("# Agent vault index\n\n"))
        XCTAssertTrue(
            content.contains("Rebuilt by `tob vault index`. Rules: [AGENTS.md](AGENTS.md). Search: `tob vault find '<regex>'`.")
        )
        let order = ["## models", "## projects", "## playbooks", "## decisions", "## lessons", "## inbox"]
        var searchFrom = content.startIndex
        for header in order {
            let range = content.range(of: header, range: searchFrom..<content.endIndex)
            XCTAssertNotNil(range, "missing section \(header)")
            if let found = range { searchFrom = found.upperBound }
        }
        XCTAssertTrue(content.contains("- (empty)"))
    }

    func testIndexContentListsTitlesFromFrontMatter() {
        let entries = [
            VaultIndexEntry(folder: "models", filename: "2026-11-14-bakeoff.md", title: "#278 bake-off results"),
            VaultIndexEntry(folder: "decisions", filename: "2026-11-14-leifs.md", title: "Leif's decisions on 2026-11-14"),
        ]
        let content = Vault.indexContent(entries: entries)
        XCTAssertTrue(content.contains("- [#278 bake-off results](models/2026-11-14-bakeoff.md)"))
        XCTAssertTrue(content.contains("- [Leif's decisions on 2026-11-14](decisions/2026-11-14-leifs.md)"))
        XCTAssertTrue(content.contains("## decisions"))
    }

    // MARK: - sync

    func testSyncCommitsInTempGitRepoAndThenQuietlyNoops() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-sync-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let agents = dir.appendingPathComponent("agents", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let note = inbox.appendingPathComponent("2026-11-21-a-note.md", isDirectory: false)
        try Vault.noteContent(title: "A note", date: "2026-11-21").write(to: note, atomically: true, encoding: .utf8)

        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "init"])
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "config", "user.email", "tob@local"])
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "config", "user.name", "Tob"])

        let first = try VaultSync.run(agentsDir: agents)
        XCTAssertTrue(first.committed)
        XCTAssertFalse(first.output.isEmpty)

        let second = try VaultSync.run(agentsDir: agents)
        XCTAssertFalse(second.committed)
        XCTAssertEqual(second.output, "nothing to commit")
    }

    func testSyncRebuildsIndexAndCommitsNewNote() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-sync-index-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let agents = dir.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let url = try Vault.newNote(root: dir, folder: "inbox", title: "Roundtrip Note")
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "init"])
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "config", "user.email", "tob@local"])
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", dir.path, "config", "user.name", "Tob"])

        let result = try VaultSync.run(agentsDir: agents)
        XCTAssertTrue(result.committed)

        let index = try String(contentsOf: agents.appendingPathComponent("index.md", isDirectory: false), encoding: .utf8)
        XCTAssertTrue(index.contains("Roundtrip Note"), "index should list the new note: \(index)")
        XCTAssertTrue(index.contains("inbox/"))
    }

    // MARK: - find --all through a symlinked people/<name>

    func testFindAllFollowsSymlinkedPeopleDirThroughGrep() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-\(UUID().uuidString)", isDirectory: true)
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-src-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let note = source.appendingPathComponent("2026-11-21-symlinked-note.md", isDirectory: false)
        try Vault.noteContent(title: "Symlinked Note", date: "2026-11-21").write(to: note, atomically: true, encoding: .utf8)

        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let leif = people.appendingPathComponent("leif", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: leif, withDestinationURL: source)

        let result = try Shell.run("/usr/bin/grep", arguments: Vault.findArgs(regex: "Symlinked", paths: [people.path], all: true, useRipgrep: false))
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertTrue(result.standardOutput.contains("Symlinked Note"))
    }

    func testFindAllFollowsSymlinkedPeopleDirThroughRipgrep() throws {
        guard let rgPath = Shell.resolveExecutable("rg") else { return } // rg not on PATH here
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-\(UUID().uuidString)", isDirectory: true)
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-src-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let note = source.appendingPathComponent("2026-11-21-symlinked-note.md", isDirectory: false)
        try Vault.noteContent(title: "Symlinked Note", date: "2026-11-21").write(to: note, atomically: true, encoding: .utf8)

        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let leif = people.appendingPathComponent("leif", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: leif, withDestinationURL: source)

        let result = try Shell.run(rgPath, arguments: Vault.findArgs(regex: "Symlinked", paths: [people.path], all: true, useRipgrep: true))
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertTrue(result.standardOutput.contains("Symlinked Note"))
    }

    // MARK: - find --all end to end through the CLI backend lookup

    func testFindAllSearchesLinkedPeopleNoteEndToEnd() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-e2e-\(UUID().uuidString)", isDirectory: true)
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-e2e-src-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let note = source.appendingPathComponent("2026-11-21-symlinked-note.md", isDirectory: false)
        try Vault.noteContent(title: "Symlinked Note", date: "2026-11-21").write(to: note, atomically: true, encoding: .utf8)

        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let leif = people.appendingPathComponent("leif", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: leif, withDestinationURL: source)
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)

        // The same backend lookup the CLI uses: a PATH lookup for rg, else /usr/bin/grep.
        let rgPath = Shell.resolveExecutable("rg")
        let useRipgrep = rgPath != nil
        let executable = useRipgrep ? (rgPath ?? "rg") : "/usr/bin/grep"

        // Without --all the linked people/<name> note is not searched at all → no match.
        let withoutAll = try Shell.run(executable, arguments: Vault.findArgs(regex: "Symlinked", paths: [agents.path], all: false, useRipgrep: useRipgrep))
        XCTAssertEqual(withoutAll.exitCode, 1)

        // With --all the linked people/<name> note is found, printed as people/<name>/...
        let all = try Shell.run(executable, arguments: Vault.findArgs(regex: "Symlinked", paths: [people.path], all: true, useRipgrep: useRipgrep))
        XCTAssertEqual(all.exitCode, 0)
        let prefix = root.path + "/"
        let stripped = all.standardOutput
            .components(separatedBy: "\n")
            .filter { !$0.isEmpty }
            .map { $0.replacingOccurrences(of: prefix, with: "") }
        XCTAssertTrue(stripped.contains { $0.hasPrefix("people/leif/") })
    }

    func testFindAllToleratesBrokenPeoplePathAndKeepsAgentHits() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-broken-\(UUID().uuidString)", isDirectory: true)
        let agents = root.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        try Vault.noteContent(title: "Agent Note", date: "2026-11-21")
            .write(to: agents.appendingPathComponent("2026-11-21-agent-note.md", isDirectory: false), atomically: true, encoding: .utf8)
        let people = root.appendingPathComponent("people", isDirectory: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: people.appendingPathComponent("broken", isDirectory: true), withDestinationURL: URL(fileURLWithPath: "/no/such/dir/at/all", isDirectory: true))

        let rgPath = Shell.resolveExecutable("rg")
        let useRipgrep = rgPath != nil
        let executable = useRipgrep ? (rgPath ?? "rg") : "/usr/bin/grep"

        // agents/ is searched first and still yields its hits ...
        let agentRun = try Shell.run(executable, arguments: Vault.findArgs(regex: "Agent Note", paths: [agents.path], all: false, useRipgrep: useRipgrep))
        XCTAssertEqual(agentRun.exitCode, 0)
        XCTAssertTrue(agentRun.standardOutput.contains("2026-11-21-agent-note.md"))
        // ... and a broken people/<name> path is treated as no match, keeping the run going.
        let brokenRun = try Shell.run(executable, arguments: Vault.findArgs(regex: "Agent Note", paths: [people.path], all: true, useRipgrep: useRipgrep))
        XCTAssertNotEqual(brokenRun.exitCode, 0) // rg: exit 2 on broken link; grep: no match
    }

    // MARK: - recent notes (briefing)

    func testRecentNotesListsMostRecentAgentNotes() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-recent-\(UUID().uuidString)", isDirectory: true)
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let older = inbox.appendingPathComponent("2026-11-21-older-note.md", isDirectory: false)
        try Vault.noteContent(title: "Older Note", date: "2026-11-21").write(to: older, atomically: true, encoding: .utf8)
        let newer = inbox.appendingPathComponent("2026-11-22-newer-note.md", isDirectory: false)
        try Vault.noteContent(title: "Newer Note", date: "2026-11-22").write(to: newer, atomically: true, encoding: .utf8)
        try Vault.indexContent(entries: []).write(to: agents.appendingPathComponent("index.md", isDirectory: false), atomically: true, encoding: .utf8)

        let recent = Vault.recentNotes(root: root, limit: 5)
        XCTAssertEqual(recent.map { $0.lastPathComponent }, ["2026-11-21-older-note.md", "2026-11-22-newer-note.md"])
        XCTAssertEqual(recent.count, 2)
        XCTAssertEqual(Vault.recentNotes(root: root, limit: 1).map { $0.lastPathComponent }, ["2026-11-22-newer-note.md"])
    }

    func testRecentNotesDegradesGracefullyWhenVaultMissing() {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-recent-missing-\(UUID().uuidString)", isDirectory: true)
        XCTAssertEqual(Vault.recentNotes(root: root, limit: 5), [])
    }

    // MARK: - symlinked vault root

    func testSymlinkedVaultRootYieldsRelativeNotePaths() throws {
        let scratch = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-symlink-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        let inbox = scratch.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let note = inbox.appendingPathComponent("2026-11-22-symlinked-vault-note.md", isDirectory: false)
        try Vault.noteContent(title: "Symlinked Vault Note", date: "2026-11-22").write(to: note, atomically: true, encoding: .utf8)

        let rootLink = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-symlink-link-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: rootLink, withDestinationURL: scratch)

        let recent = Vault.recentNotes(root: rootLink, limit: 5)
        XCTAssertEqual(recent.count, 1, "the symlinked vault root must still enumerate its notes")
        let relative = Vault.relativePath(of: recent[0], root: rootLink)
        XCTAssertEqual(relative, "agents/inbox/2026-11-22-symlinked-vault-note.md")
        XCTAssertFalse(relative.hasPrefix("/"), "a symlinked vault root must print a relative note path, not a resolved absolute one")
    }

    func testFindPrintsRelativePathWhenVaultRootIsSymlink() throws {
        let source = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-symlink-src-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let agents = source.appendingPathComponent("agents", isDirectory: true)
            .appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        try Vault.noteContent(title: "Symlinked Note", date: "2026-11-21").write(
            to: agents.appendingPathComponent("2026-11-21-symlinked-note.md", isDirectory: false),
            atomically: true, encoding: .utf8)

        let rootLink = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-find-symlink-root-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: rootLink, withDestinationURL: source)

        let rgPath = Shell.resolveExecutable("rg")
        let useRipgrep = rgPath != nil
        let executable = useRipgrep ? (rgPath ?? "rg") : "/usr/bin/grep"
        let result = try Shell.run(executable, arguments: Vault.findArgs(regex: "Symlinked", paths: [Vault.agentsDirectory(root: rootLink).path], all: false, useRipgrep: useRipgrep))
        XCTAssertEqual(result.exitCode, 0)
        let lines = result.standardOutput
            .components(separatedBy: "\n")
            .filter { !$0.isEmpty && !$0.hasPrefix("--") }
        XCTAssertFalse(lines.isEmpty, "the real find should surface the symlinked note")

        for line in lines {
            let printed = Vault.relativeFindLine(line, root: rootLink)
            XCTAssertTrue(printed.hasPrefix("agents/"), "the printed line should be relative, got: \(printed)")
            XCTAssertFalse(printed.contains("/private"), "the printed line must not leak the resolved /private path, got: \(printed)")
        }
    }

    /// q-21-3 (dogfood 2026-12-14, REQ-vault-7): `tob vault init` must leave
    /// `agents/` as a git repository so `tob vault sync` works on a fresh
    /// vault — before the fix init did not git init and sync died with
    /// "fatal: not a git repository".
    func testVaultInitMakesAgentsAGitRepoSoSyncWorks() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-init-git-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        if let prior = getenv("TOB_VAULT").map({ String(cString: $0) }) { previouslySet["TOB_VAULT"] = prior } else { previouslyUnset.append("TOB_VAULT") }
        defer {
            for (name, value) in previouslySet { setenv(name, value, 1) }
            for name in previouslyUnset { unsetenv(name) }
        }
        setenv("TOB_VAULT", root.path, 1)

        var initCommand = VaultInit()
        try initCommand.run()
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: agents.appendingPathComponent(".git").path),
            "vault init must leave agents/ as a git repo so sync works (REQ-vault-7)"
        )

        // A second init is idempotent: it neither re-inits nor overwrites.
        var secondInit = VaultInit()
        try secondInit.run()
        XCTAssertTrue(FileManager.default.fileExists(atPath: agents.appendingPathComponent(".git").path))

        // Sync commits inside the init-created repo (the dogfood's failing path).
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", agents.path, "config", "user.email", "tob@local"])
        _ = try Shell.run("/usr/bin/git", arguments: ["-C", agents.path, "config", "user.name", "Tob"])
        let note = agents.appendingPathComponent("inbox/2026-12-14-a-note.md", isDirectory: false)
        try Vault.noteContent(title: "A note", date: "2026-12-14").write(to: note, atomically: true, encoding: .utf8)
        let result = try VaultSync.run(agentsDir: agents)
        XCTAssertTrue(result.committed, "sync must commit inside the init-created repo, got: \(result.output)")
    }

    /// q-21-3: the helper inits a fresh dir once and never re-inits an existing
    /// repo (the command-path test above pins the user-visible behavior).
    func testEnsureGitRepoInitsOnceAndNeverReInits() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ensure-git-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let agents = dir.appendingPathComponent("agents", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        XCTAssertTrue(try Vault.ensureGitRepo(agentsDir: agents), "a fresh agents/ dir is initialized")
        XCTAssertTrue(FileManager.default.fileExists(atPath: agents.appendingPathComponent(".git").path))
        XCTAssertFalse(try Vault.ensureGitRepo(agentsDir: agents), "an existing repo is never re-initialized")
    }
}
