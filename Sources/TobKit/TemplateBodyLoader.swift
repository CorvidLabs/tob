import Foundation

/**
 Template body loading (REQ-core-54): resolves a template name to the template's
 body — the text after the closing `---` front matter — the way Herdr's
 dispatch delivers a template launch (installed templates home first,
 `~/.config/herdr-core/templates/`, repo mirror `herdr-templates/` fallback,
 a plain error when neither has it). The rune backend delivers that body as
 the agent's first message before the launch task, so a rune seat runs with
 its template's persona instead of the bare task prose (the 2026-12-06 bench
 found the herdr envelope and the rune bare task: same task, different
 delivered prompt).
 */
public enum TemplateBodyLoader {

    /// The repo's template mirror for one environment: `herdr-templates/`
    /// under the tob workspace (`TOB_WORKSPACE` override, else
    /// `~/Development/_tob`).
    public static func mirrorDirectory(in environment: [String: String]) -> URL {
        TobKit.tobWorkspaceDirectory(in: environment)
            .appendingPathComponent("herdr-templates", isDirectory: true)
    }

    /// Resolve the template file for `template`: the installed templates home
    /// first, then the repo mirror, a plain error naming the seat and the
    /// template when neither has it.
    public static func resolveTemplateFile(
        template: String,
        templatesHome: URL,
        mirror: URL?,
        seat: String
    ) throws -> URL {
        let trimmed = template.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AgentDrivingError.seatWithoutTemplate(seat: seat)
        }
        let homeFile = templatesHome.appendingPathComponent("\(trimmed).md", isDirectory: false)
        if FileManager.default.fileExists(atPath: homeFile.path) {
            return homeFile
        }
        if let mirror, !mirror.path.isEmpty {
            let mirrorFile = mirror.appendingPathComponent("\(trimmed).md", isDirectory: false)
            if FileManager.default.fileExists(atPath: mirrorFile.path) {
                return mirrorFile
            }
        }
        let mirrorNote = mirror.map { " (the repo mirror at \($0.path) has it too)" } ?? ""
        throw AgentDrivingError.templateUnresolved(
            seat: seat,
            template: trimmed,
            reason: "the template file is missing at \(homeFile.path) \(mirrorNote)"
        )
    }

    /// The template body for `template`: the text after the closing `---`
    /// front matter. Throws the honest refusal when the template file is
    /// missing (home or mirror) or unreadable; an empty body is the
    /// template's honest answer (a template with no body).
    public static func body(
        forTemplate template: String,
        templatesHome: URL,
        mirror: URL?,
        seat: String
    ) throws -> String {
        let file = try resolveTemplateFile(
            template: template,
            templatesHome: templatesHome,
            mirror: mirror,
            seat: seat
        )
        guard let contents = try? String(contentsOfFile: file.path, encoding: .utf8) else {
            throw AgentDrivingError.templateUnresolved(
                seat: seat,
                template: template,
                reason: "the template file is unreadable at \(file.path)"
            )
        }
        return Self.templateBody(in: contents)
    }

    /// The text after the closing `---` front matter, trimmed of surrounding
    /// whitespace: an empty string when the file carries no front matter or
    /// has no body after it.
    public static func templateBody(in contents: String) -> String {
        let lines = contents.components(separatedBy: "\n")
        var index = 0
        if index < lines.count, lines[index].trimmingCharacters(in: .whitespacesAndNewlines) == "---" {
            index += 1
        }
        var frontMatterClosed = false
        while index < lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if line == "---" {
                frontMatterClosed = true
                break
            }
            index += 1
        }
        guard frontMatterClosed else { return "" }
        return lines[(index + 1)...].joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
