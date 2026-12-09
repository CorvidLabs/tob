import XCTest
@testable import TobKit

final class OmlxTests: XCTestCase {
    // MARK: - Token formatting

    func testFormatTokenCountAddsThousandsSeparators() {
        XCTAssertEqual(formatTokenCount(3885530), "3,885,530")
        XCTAssertEqual(formatTokenCount(74736), "74,736")
        XCTAssertEqual(formatTokenCount(0), "0")
        XCTAssertEqual(formatTokenCount(nil), "0")
    }

    // MARK: - Size formatting

    func testFormatGiBBytesToGiB() {
        XCTAssertEqual(formatGiB(345548876485), "321.82")
        XCTAssertEqual(formatGiB(0), "0.00")
        XCTAssertEqual(formatGiB(nil), "0.00")
    }

    // MARK: - Text bar

    func testTextBarFillsAndClamps() {
        XCTAssertEqual(textBar(used: 100, maximum: 200, width: 4), "██░░")
        XCTAssertEqual(textBar(used: 0, maximum: 200, width: 4), "░░░░")
        XCTAssertEqual(textBar(used: 300, maximum: 200, width: 4), "████")
        XCTAssertEqual(textBar(used: 50, maximum: 0, width: 4), "░░░░")
    }

    // MARK: - Uptime formatting

    func testFormatUptime() {
        XCTAssertEqual(formatUptime(3122.8), "52m 03s")
        XCTAssertEqual(formatUptime(45.0), "45s")
        XCTAssertEqual(formatUptime(nil), "0s")
    }

    // MARK: - Cache efficiency

    func testFormatPercentReturnsPercentage() {
        XCTAssertEqual(formatPercent(0.9615), "96.15%")
        XCTAssertEqual(formatPercent(0.0), "0.00%")
        XCTAssertEqual(formatPercent(nil), "0.00%")
    }

    // MARK: - Usage ranges

    func testUsageRangeValidation() {
        XCTAssertTrue(isValidUsageRange("today"))
        XCTAssertTrue(isValidUsageRange("yesterday"))
        XCTAssertTrue(isValidUsageRange("7d"))
        XCTAssertTrue(isValidUsageRange("30d"))
        XCTAssertTrue(isValidUsageRange("90d"))
        XCTAssertTrue(isValidUsageRange("month"))
        XCTAssertFalse(isValidUsageRange("bogus"))
    }

    func testNormalizeUsageRangeDefaultsToToday() {
        XCTAssertEqual(normalizeUsageRange(nil), "today")
        XCTAssertEqual(normalizeUsageRange("7d"), "7d")
        XCTAssertEqual(normalizeUsageRange("MONTH"), "month")
        XCTAssertEqual(normalizeUsageRange("bogus"), "today")
    }

    // MARK: - Size parsing

    func testByteCountParsesSizeStrings() {
        XCTAssertEqual(OmlxClient.byteCount(from: "200GB"), 200.0 * 1024.0 * 1024.0 * 1024.0)
        XCTAssertEqual(OmlxClient.byteCount(from: NSNumber(value: 1024)), 1024.0)
        XCTAssertEqual(OmlxClient.byteCount(from: nil), nil)
    }
}

final class OmlxEndpointTests: XCTestCase {
    func testEndpointURLAppendsPathAndQuery() {
        let base = OmlxClient.baseURL(from: "http://127.0.0.1:8000")
        let url = OmlxClient.endpointURL(base: base, path: "/api/status")
        XCTAssertEqual(url.absoluteString, "http://127.0.0.1:8000/api/status")

        let usageURL = OmlxClient.endpointURL(base: base, path: "/admin/api/usage", query: ["range": "7d"])
        XCTAssertEqual(usageURL.absoluteString, "http://127.0.0.1:8000/admin/api/usage?range=7d")
    }

    func testBaseURLDefaultsAndOverrides() {
        // TOB_OMLX_URL wins over everything (the CI wedge fix); these default
        // and explicit-string assertions only hold when the environment does
        // not pin the endpoint.
        unsetenv("TOB_OMLX_URL")
        defer { unsetenv("TOB_OMLX_URL") }
        XCTAssertEqual(OmlxClient.baseURL(from: nil).absoluteString, "http://127.0.0.1:8000")
        XCTAssertEqual(OmlxClient.baseURL(from: "http://localhost:9999").absoluteString, "http://localhost:9999")
    }

    /// The CI wedge fix: `$TOB_OMLX_URL` wins over everything, so tests and
    /// operators can pin the oMLX endpoint (a dead port makes live probes fail
    /// fast instead of hanging on a busy one-request-at-a-time server).
    func testBaseURLHonorsTheEnvironmentOverride() {
        for (value, expected) in [("http://127.0.0.1:9", "http://127.0.0.1:9"),
                                  ("127.0.0.1:9", "http://127.0.0.1:9")] {
            setenv("TOB_OMLX_URL", value, 1)
            defer { unsetenv("TOB_OMLX_URL") }
            XCTAssertEqual(OmlxClient.baseURL(from: nil).absoluteString, expected,
                           "the environment override must win over the nil explicit string")
            XCTAssertEqual(OmlxClient.baseURL(from: "http://ignored.example:1").absoluteString, expected,
                           "the environment override must win over an explicit string")
        }
        unsetenv("TOB_OMLX_URL")
        XCTAssertEqual(OmlxClient.baseURL(from: nil).absoluteString, "http://127.0.0.1:8000",
                       "without the override the default applies")
    }
}
