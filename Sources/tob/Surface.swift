import ArgumentParser
import Foundation

/// The tob command surface (REQ-core-44 / approved change R3): help text, usage
/// strings and error hints derive from the registered ArgumentParser command
/// tree, which is the single source. Nothing here hand-writes a rendered help
/// string — the tree is the source and the generators render it.
enum TobSurface {
  /// One suggested next command: a registered command path plus the action
  /// the hint advises after it.
  struct TobHint: Equatable, Sendable {
    let path: [String]
    let action: String
  }

  /// A hint for one registered command path, e.g. ["quest", "new"] →
  /// `tob quest new`.
  static func hint(path: [String], action: String) -> TobHint {
    TobHint(path: path, action: action)
  }

  /// Render a hint into the plain one-line next action a refusal prints.
  static func render(_ hint: TobHint) -> String {
    "run 'tob \(hint.path.joined(separator: " "))' \(hint.action)"
  }

  /// Does the registered surface know this command path (e.g. ["quest", "new"])?
  static func knows(_ path: [String]) -> Bool {
    var known = Set<[String]>()
    var queue: [(type: ParsableCommand.Type, path: [String])] = [(Tob.self, [])]
    while !queue.isEmpty {
      let (type, path) = queue.removeFirst()
      let children = type.configuration.subcommands
      for child in children where child.configuration.shouldDisplay {
        let name = commandName(for: child)
        var childPath = path
        childPath.append(name)
        known.insert(childPath)
        queue.append((child, childPath))
      }
    }
    known.insert([])
    return known.contains(path)
  }

  /// The command name a registered command carries: its configuration's
  /// explicit name, else the ArgumentParser default derived from the type
  /// name (e.g. `Dashboard` → `dashboard`).
  static func commandName(for type: ParsableCommand.Type) -> String {
    if let configured = type.configuration.commandName, !configured.isEmpty { return configured }
    let text = String(describing: type)
    let parts = text.split(omittingEmptySubsequences: true, whereSeparator: { $0.isUppercase }).map
    { $0.lowercased() }
    return parts.joined(separator: "-")
  }

  /// Every command in the registered surface, breadth-first from the root,
  /// each with its path from the root (`[]` for the root itself).
  static func registeredEntries() -> [(command: ParsableCommand.Type, path: [String])] {
    var entries: [(command: ParsableCommand.Type, path: [String])] = [(Tob.self, [])]
    var queue: [(type: ParsableCommand.Type, path: [String])] = [(Tob.self, [])]
    while !queue.isEmpty {
      let (type, path) = queue.removeFirst()
      let children = type.configuration.subcommands
      for child in children where child.configuration.shouldDisplay {
        let name = commandName(for: child)
        var childPath = path
        childPath.append(name)
        entries.append((child, childPath))
        queue.append((child, childPath))
      }
    }
    return entries
  }

  /// The rendered help for one registered command, from the registered tree.
  static func helpMessage<C: ParsableCommand>(
    for command: C.Type, includeHidden: Bool = false, columns: Int? = nil
  ) -> String {
    C.helpMessage(for: command, includeHidden: includeHidden, columns: columns)
  }

  /// The rendered usage line for one registered command.
  static func usage<C: ParsableCommand>(for command: C.Type) -> String {
    C.usageString(for: command, includeHidden: false)
  }
}
