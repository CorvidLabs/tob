import Foundation

/**
 * The dashboard's throughput card (REQ-dashboard-4, quest q-13-2).
 *
 * `tob omlx usage` (REQ-omlx-10) records one row per (day, model) in the usage
 * history file. This file reads those rows back and turns them into one point
 * per recorded day: the day's total completion tokens, and the day's *weighted*
 * average generation speed — that day's summed completion tokens over that
 * day's summed generation seconds, never the mean of the models' own
 * `generation_tps`, which would let a 20-second intern row outvote a 70-minute
 * orchestrator row.
 *
 * The aggregation, the card markup and the lenient read live here rather than
 * in `Dashboard.swift` so that file stays under the repository's 800-line file
 * ceiling (`tools/lint_limits.py`). Everything is pure except the read, which
 * degrades to no days: a missing, empty or unreadable history hides the card
 * and never fails the build.
 */

// MARK: - The day

/// One recorded day of the machine's throughput: every model of that day,
/// summed. Not the roster's — a model that is not seated still counts.
public struct DashboardUsageDay: Sendable, Equatable {
    /// The local calendar day, `yyyy-MM-dd`, exactly as the history files it.
    public var date: String
    /// That day's summed `completion_tokens` across every recorded model.
    public var completionTokens: Int
    /// That day's summed `generation_seconds` across every recorded model.
    public var generationSeconds: Double
    /// How many models (rows) made the day.
    public var models: Int

    /// The day's weighted average generation speed: tokens ÷ seconds. A day
    /// with no generation seconds is `0` tok/s, never `nan` (REQ-dash-4).
    public var weightedTps: Double {
        generationSeconds > 0 ? Double(completionTokens) / generationSeconds : 0
    }

    public init(date: String, completionTokens: Int, generationSeconds: Double, models: Int) {
        self.date = date
        self.completionTokens = completionTokens
        self.generationSeconds = generationSeconds
        self.models = models
    }
}

// MARK: - The aggregation

/// Collapse the daily usage rows into per-day points, oldest first, keeping at
/// most the newest `limit` days. Pure: no clock, no file, no roster.
public func dashboardUsageTrend(_ rows: [OmlxUsageRow], limit: Int = 14) -> [DashboardUsageDay] {
    var order: [String] = []
    var tokens: [String: Int] = [:]
    var seconds: [String: Double] = [:]
    var count: [String: Int] = [:]
    for row in rows {
        if tokens[row.date] == nil { order.append(row.date) }
        tokens[row.date, default: 0] += row.completionTokens
        seconds[row.date, default: 0] += row.generationSeconds
        count[row.date, default: 0] += 1
    }
    let days = order.sorted().map {
        DashboardUsageDay(
            date: $0, completionTokens: tokens[$0] ?? 0,
            generationSeconds: seconds[$0] ?? 0, models: count[$0] ?? 0
        )
    }
    return limit > 0 ? Array(days.suffix(limit)) : days
}

// MARK: - The card

/// `yyyy-MM-dd` as the page's short day label, `MM-dd`. An unparseable date is
/// the date itself, never a crash and never an empty label.
func dashboardUsageDayLabel(_ date: String) -> String {
    date.count >= 10 ? String(date.dropFirst(5)) : date
}

/// Tokens as a human reads them: the count under a thousand, thousands above.
/// Dividing everything by 1000 made a quiet 400-token day print "0K", which is
/// a real day with a real number, not zero.
func dashboardUsageTokenCount(_ tokens: Int) -> String {
    tokens < 1000 ? "\(tokens)" : DashboardRenderer.f(Double(tokens) / 1000, 1) + "K"
}

/**
 * One day-granularity series in the page's existing SVG vocabulary — a soft
 * area, a line, a dot on the newest day and a hover title per day. Recorded
 * days are evenly spaced, so a gap in the history reads as a shorter span in
 * the caption rather than as a hole the eye has to explain. A single day draws
 * no graph: it is the head line with the newest value.
 */
func dashboardUsageSeries(
    _ days: [DashboardUsageDay], span: String, label: String, unit: String,
    value: (DashboardUsageDay) -> Double, format: (Double) -> String, detail: (DashboardUsageDay) -> String
) -> String {
    guard !days.isEmpty, let last = days.last else { return "" }
    let esc = DashboardRenderer.esc
    let head = "<div class=sparkhead><span>\(esc(label)) <i class=muted>· \(esc(span))</i></span>"
        + "<b>\(esc(format(value(last)))) \(esc(unit))</b></div>"
    guard days.count > 1 else { return "<div class=spark>\(head)</div>" }
    let w = 300.0, h = 44.0, pad = 3.0
    let hi = max(days.map(value).max() ?? 1, 1e-9) * 1.15
    func x(_ i: Int) -> Double { pad + (w - 2 * pad) * Double(i) / Double(days.count - 1) }
    func y(_ v: Double) -> Double { h - pad - (h - 2 * pad) * v / hi }
    func n(_ v: Double) -> String { DashboardRenderer.f(v, 1) }
    let pts = days.enumerated().map { (x: x($0.offset), y: y(value($0.element))) }
    let lastX = n(pts[pts.count - 1].x), lastY = n(pts[pts.count - 1].y)
    let baseY = n(h - pad), firstX = n(pts[0].x)
    let path = pts.enumerated().map {
        "\($0.offset == 0 ? "M" : "L")\(n($0.element.x)),\(n($0.element.y))"
    }.joined(separator: " ")
    let area = path + " L\(lastX),\(baseY) L\(firstX),\(baseY) Z"
    let hits = days.enumerated().map { i, day in
        "<circle cx='\(n(x(i)))' cy='\(n(y(value(day))))' r='5' class=hit>"
            + "<title>\(esc(detail(day)))</title></circle>"
    }.joined()
    let grid = "<line x1='\(n(pad))' x2='\(n(w - pad))' y1='\(baseY)' y2='\(baseY)' class=base />"
    let shapes = "<path d='\(area)' class=area /><path d='\(path)' class=line />"
        + "<circle cx='\(lastX)' cy='\(lastY)' r='3.5' class=dot />"
    let svg = "<svg viewBox='0 0 \(Int(w)) \(Int(h))' class=spk preserveAspectRatio=none>\(grid)\(shapes)\(hits)</svg>"
    // The axis names its days: first, middle and last under the line, so an
    // interior day is readable without hovering (REQ-dashboard-4's "each day's
    // short date label"). Two days carry only their ends.
    let ticks = (days.count >= 3 ? [0, days.count / 2, days.count - 1] : [0, days.count - 1])
        .map { "<span class=muted>\(esc(dashboardUsageDayLabel(days[$0].date)))</span>" }
        .joined()
    let axis = "<div class=sparkhead>\(ticks)</div>"
    return "<div class=spark>\(head)\(svg)\(axis)</div>"
}

/// The whole throughput card, or `""` when the history holds no day: with no
/// data the card is absent from the page, not empty and not an error
/// (REQ-dashboard-4). No new page asset, no script, nothing by color alone.
public func dashboardUsageTrendCard(_ days: [DashboardUsageDay]) -> String {
    guard let last = days.last, let first = days.first else { return "" }
    let span = days.count > 1
        ? "\(dashboardUsageDayLabel(first.date)) → \(dashboardUsageDayLabel(last.date))"
        : dashboardUsageDayLabel(last.date)
    func detail(_ d: DashboardUsageDay) -> String {
        "\(d.date) · \(dashboardUsageTokenCount(d.completionTokens)) tokens · "
            + "\(DashboardRenderer.f(d.weightedTps)) tok/s · \(d.models) model\(d.models == 1 ? "" : "s")"
    }
    let tokens = dashboardUsageSeries(
        days, span: span, label: "Tokens per day", unit: "",
        value: { Double($0.completionTokens) },
        format: { dashboardUsageTokenCount(Int($0)) }, detail: detail)
    let speed = dashboardUsageSeries(
        days, span: span, label: "Weighted speed", unit: "tok/s",
        value: { $0.weightedTps }, format: { DashboardRenderer.f($0) }, detail: detail)
    let plural = days.count == 1 ? "day" : "days"
    let rule = "<div class=cap>\(days.count) \(plural) · tok/s = that day's tokens ÷ its generation seconds, every model that ran</div>"
    return "<div class=card><h2>Throughput <span>per day</span></h2>\(tokens)\(speed)\(rule)</div>"
}

// MARK: - The read

extension DashboardCollector {
    /**
     * The usage history's per-day points, read with the recorder's own tolerant
     * read (`OmlxUsageHistory.read(at:)`, which counts unreadable lines instead
     * of dropping them). A missing file, an empty file or a file with no
     * readable row is NO days — never an error, never an invented number
     * (REQ-dash-2's optional-everything rule).
     */
    static func usageTrend(at url: URL) -> [DashboardUsageDay] {
        let read = try? OmlxUsageHistory.read(at: url)
        return dashboardUsageTrend(read?.rows ?? [])
    }
}
