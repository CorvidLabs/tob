import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import TobKit

/// REQ-core-50: provider registry slice 1 — parse/validate/resolve + the
/// council-pinned probe (5s timeout, cross-origin redirect refusal, omlx-only
/// /health pre-probe, keyless no-auth, ok = 2xx + model ids, 401 never
/// echoed). URLProtocol-level fakes only — no live server, no mock server
/// process (docs/DESIGN-provider-layer.md §12).
final class ProviderRegistryTests: XCTestCase {

    // MARK: - parse + validate

    private func writeConfig(_ text: String, in dir: URL) throws -> URL {
        let url = dir.appendingPathComponent("providers.toml")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func testParseValidConfig() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "tob.127.0.0.1:8000/omlx"

        [providers.omlx.models."GLM-5.3-Flash-oQ4e-mtp"]
        context_window = 262144
        max_tokens = 65536

        [providers.keyless]
        name = "keyless"
        base_url = "http://127.0.0.1:8080/v1"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        XCTAssertEqual(registry.profiles.count, 2)
        XCTAssertEqual(registry.profiles[0].name, "omlx")
        XCTAssertEqual(registry.profiles[0].apiKeyRef, "tob.127.0.0.1:8000/omlx")
        XCTAssertEqual(registry.profiles[0].models["GLM-5.3-Flash-oQ4e-mtp"]?.contextWindow, 262144)
        XCTAssertNil(registry.profiles[1].apiKeyRef, "keyless profile carries no ref")
        XCTAssertTrue(registry.profiles[0].isBuiltInOmlx)
        XCTAssertFalse(registry.profiles[1].isBuiltInOmlx)
    }

    func testMissingFileRefusesLoudly() {
        XCTAssertThrowsError(try ProviderRegistry.load(url: URL(fileURLWithPath: "/nonexistent/providers.toml"))) { error in
            let message = String(describing: error)
            XCTAssertTrue(message.contains("no built-in fallback"), "the refusal names the no-fallback rule: \(message)")
        }
    }

    func testUnknownKeyRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.a]
        name = "a"
        base_url = "http://127.0.0.1:8000/v1"
        secret_extra_field = "nope"
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("unknown profile key secret_extra_field"))
        }
    }

    func testNameTableKeyMismatchRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "something-else"
        base_url = "http://127.0.0.1:8000/v1"
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("one identity per profile"))
        }
    }

    func testRemotePlainHTTPRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.cloud]
        name = "cloud"
        base_url = "http://api.example.com/v1"
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("plain http"))
        }
    }

    func testLoopbackPlainHTTPAllowed() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.local]
        name = "local"
        base_url = "http://127.0.0.1:8080/v1"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        XCTAssertEqual(registry.profiles.first?.baseURL.host, "127.0.0.1")
    }

    // MARK: - resolve

    func testResolveUnknownProfileRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.a]
        name = "a"
        base_url = "http://127.0.0.1:8000/v1"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        XCTAssertThrowsError(try ProviderRegistry.resolve(name: "missing", in: registry, keyResolver: { _ in "k" })) { error in
            XCTAssertTrue(String(describing: error).contains("no profile named missing"))
        }
    }

    func testResolveRefusesNonNamespacedRef() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "some-other-ref"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        XCTAssertThrowsError(try ProviderRegistry.resolve(name: "omlx", in: registry, keyResolver: { _ in "k" })) { error in
            let message = String(describing: error)
            XCTAssertTrue(message.contains("not origin-namespaced"), "\(message)")
            XCTAssertTrue(message.contains("tob.127.0.0.1:8000/omlx"), "\(message)")
        }
    }

    func testResolveMissingKeyRefFailsLoud() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "tob.127.0.0.1:8000/omlx"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        XCTAssertThrowsError(try ProviderRegistry.resolve(name: "omlx", in: registry, keyResolver: { _ in throw NSError(domain: "test", code: 44) })) { error in
            XCTAssertTrue(String(describing: error).contains("names no Keychain item"))
        }
    }

    func testResolveKeylessReturnsNoKey() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.local]
        name = "local"
        base_url = "http://127.0.0.1:8080/v1"
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        let (profile, key) = try ProviderRegistry.resolve(name: "local", in: registry, keyResolver: { _ in XCTFail("keyless must not resolve a key"); return "" })
        XCTAssertEqual(profile.name, "local")
        XCTAssertNil(key)
    }

    func testOriginNamespace() {
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "http://127.0.0.1:8000/v1")!, profile: "omlx"),
            "tob.127.0.0.1:8000/omlx"
        )
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "https://api.openai.com/v1")!, profile: "openai"),
            "tob.api.openai.com:443/openai"
        )
        // IPv6 loopback is bracketed so the ref stays parseable (grok, council 2026-12-04).
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "http://[::1]:8000/v1")!, profile: "omlx"),
            "tob.[::1]:8000/omlx"
        )
    }

    // MARK: - probe (URLProtocol fakes)

    final class ProbeURLProtocol: URLProtocol {
        nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
        nonisolated(unsafe) static var lastRequest: URLRequest?

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            ProbeURLProtocol.lastRequest = request
            guard let handler = ProbeURLProtocol.handler else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            let (response, data) = handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }

    private func probeConfig() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ProbeURLProtocol.self]
        return configuration
    }

    private var omlxProfile: ProviderProfile {
        ProviderProfile(
            name: "omlx",
            baseURL: URL(string: "http://127.0.0.1:8000/v1")!,
            apiKeyRef: "tob.127.0.0.1:8000/omlx",
            models: ["GLM-5.3-Flash-oQ4e-mtp": ProviderModel(contextWindow: 262144, maxTokens: 65536)]
        )
    }

    private var keylessProfile: ProviderProfile {
        ProviderProfile(name: "llamacpp", baseURL: URL(string: "http://127.0.0.1:8080/v1")!, apiKeyRef: nil, models: ["m": ProviderModel(contextWindow: 8, maxTokens: 4)])
    }

    private func modelsBody(ids: [String]) -> Data {
        let list = ids.map { ["id": $0] }
        return try! JSONSerialization.data(withJSONObject: ["data": list])
    }

    func testProbeOKRunsOmlxHealthPreProbeThenModels() async throws {
        ProbeURLProtocol.handler = { request in
            let status = request.url?.path == "/health" ? 200 : 200
            let body: Data = request.url?.path == "/health" ? Data("{}".utf8) : self.modelsBody(ids: ["GLM-5.3-Flash-oQ4e-mtp"])
            return (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, body)
        }
        let result = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
        XCTAssertTrue(result.ok)
        XCTAssertEqual(result.summary, "providers: ok at http://127.0.0.1:8000/v1 — 1 model(s) available")
        XCTAssertTrue(result.modelAvailability["GLM-5.3-Flash-oQ4e-mtp"] ?? false)
    }

    func testProbeOmlxHealthFailureFailsWithSkipMessage() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data("{}".utf8))
        }
        let result = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
        XCTAssertFalse(result.ok)
        XCTAssertTrue(result.summary.contains("start it with: omlx start"))
    }

    func testProbeGenericProfileSkipsHealthPreProbe() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["m"]))
        }
        let result = try await ProviderProbe.run(profile: keylessProfile, key: nil, sessionConfiguration: probeConfig())
        XCTAssertTrue(result.ok)
        XCTAssertEqual(ProbeURLProtocol.lastRequest?.url?.path, "/v1/models", "a generic profile probes /models only — no /health pre-probe")
    }

    func testProbeKeylessSendsNoAuthorizationHeader() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["m"]))
        }
        let result = try await ProviderProbe.run(profile: keylessProfile, key: nil, sessionConfiguration: probeConfig())
        XCTAssertTrue(result.ok)
        XCTAssertNil(ProbeURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization"), "a keyless profile sends no Authorization header (glm53, council 2026-12-04)")
    }

    func testProbeAuthenticatedSendsBearer() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["GLM-5.3-Flash-oQ4e-mtp"]))
        }
        let result = try await ProviderProbe.run(profile: omlxProfile, key: "sekret", sessionConfiguration: probeConfig())
        XCTAssertTrue(result.ok)
        XCTAssertEqual(ProbeURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer sekret")
    }

    func testProbeUnauthenticatedNeverEchoesBody() async throws {
        let maskedEcho = Data("{\"error\":\"invalid key sk-tob…\"}".utf8) // what a 401 body may contain
        ProbeURLProtocol.handler = { request in
            if request.url?.path == "/health" {
                return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data("{}".utf8))
            }
            return (HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!, maskedEcho)
        }
        let result = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
        XCTAssertFalse(result.ok)
        XCTAssertTrue(result.summary.contains("unauthenticated"))
        XCTAssertFalse(result.summary.contains("sk-tob"), "a 401 body is never echoed into the summary (§6)")
    }

    func testProbeMissingModelIDFailsWithAvailability() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["other-model"]))
        }
        let result = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
        XCTAssertFalse(result.ok)
        XCTAssertTrue(result.summary.contains("missing from /models: GLM-5.3-Flash-oQ4e-mtp"))
        XCTAssertEqual(result.modelAvailability["GLM-5.3-Flash-oQ4e-mtp"], false)
    }

    func testProbeURLNotDoublePrefixed() async throws {
        ProbeURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["GLM-5.3-Flash-oQ4e-mtp"]))
        }
        _ = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
        XCTAssertEqual(ProbeURLProtocol.lastRequest?.url?.absoluteString, "http://127.0.0.1:8000/v1/models", "no double-prefix: base_url already carries /v1 (§6 F12)")
    }

    func testProbeUnreachableBecomesPlainFailure() async throws {
        ProbeURLProtocol.handler = nil
        do {
            _ = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: probeConfig())
            XCTFail("expected a failure")
        } catch let error as ProviderProbeFailure {
            XCTAssertTrue(String(describing: error).contains("unreachable"))
        }
    }

    // MARK: - redirect guard (grok, council 2026-12-04, blocking 4)

    func testRedirectGuardAllowsSameOrigin() throws {
        let guardDelegate = RedirectGuard(origin: URL(string: "http://127.0.0.1:8000/v1")!)
        let expectation = expectation(description: "same-origin redirect passes")
        var passed: URLRequest?
        guardDelegate.urlSession(
            URLSession.shared, task: URLSessionTask(),
            willPerformHTTPRedirection: HTTPURLResponse(url: URL(string: "http://127.0.0.1:8000/v1/x")!, statusCode: 302, httpVersion: nil, headerFields: nil)!,
            newRequest: URLRequest(url: URL(string: "http://127.0.0.1:8000/v1/y")!)
        ) { request in
            passed = request
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
        XCTAssertNotNil(passed, "a same-origin redirect is followed")
    }

    func testRedirectGuardRefusesCrossOrigin() throws {
        let guardDelegate = RedirectGuard(origin: URL(string: "http://127.0.0.1:8000/v1")!)
        let expectation = expectation(description: "cross-origin redirect refused")
        var passed: URLRequest?
        guardDelegate.urlSession(
            URLSession.shared, task: URLSessionTask(),
            willPerformHTTPRedirection: HTTPURLResponse(url: URL(string: "http://127.0.0.1:8000/v1/x")!, statusCode: 302, httpVersion: nil, headerFields: nil)!,
            newRequest: URLRequest(url: URL(string: "http://evil.example.com/steal")!)
        ) { request in
            passed = request
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
        XCTAssertNil(passed, "a cross-origin redirect is refused — the credential never leaves its origin (§3.3)")
    }

    // MARK: - serverRoot

    func testServerRootStripsPath() {
        let root = ProviderProbe.serverRoot(URL(string: "http://127.0.0.1:8000/v1")!)
        XCTAssertEqual(root.absoluteString, "http://127.0.0.1:8000")
    }


    func testInlineTableModelRowsParse() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "GLM-5.3-Flash-oQ4e-mtp" = { context_window = 262144, max_tokens = 65536 }
        "flint-oQ4e" = { context_window = 262144, max_tokens = 65536 }
        """, in: dir)
        let registry = try ProviderRegistry.load(url: url)
        let omlx = registry.profiles[0]
        XCTAssertEqual(omlx.models.count, 2)
        XCTAssertEqual(omlx.models["GLM-5.3-Flash-oQ4e-mtp"]?.contextWindow, 262144)
        XCTAssertEqual(omlx.models["flint-oQ4e"]?.maxTokens, 65536)
    }

    func testInlineTableModelRowUnknownKeyRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "m" = { context_window = 8, max_tokens = 4, extra = 1 }
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("unknown model key extra"), String(describing: error))
        }
    }

    func testInlineTableDuplicateModelRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // inline/inline:
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "m" = { context_window = 8, max_tokens = 4 }
        "m" = { context_window = 9, max_tokens = 9 }
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("duplicate model m"), String(describing: error))
        }
        // inline + subtable sharing an id:
        let url2 = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "m" = { context_window = 8, max_tokens = 4 }

        [providers.omlx.models."m"]
        context_window = 16
        max_tokens = 8
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url2)) { error in
            XCTAssertTrue(String(describing: error).contains("duplicate model table"), String(describing: error))
        }
    }

    func testInlineTableRowMissingFieldRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "m" = { context_window = 8 }
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("missing max_tokens"), String(describing: error))
        }
    }

    func testInlineTableRepeatedKeyRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models]
        "m" = { context_window = 1, context_window = 2, max_tokens = 3 }
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("repeats key context_window"), String(describing: error))
        }
    }

    func testBareModelsHeaderProfileKeyValidated() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for header in ["[providers..models]", "[providers.a.b.models]", "[providers.\"x\".models]"] {
            let url = try writeConfig("""
            \(header)
            "m" = { context_window = 8, max_tokens = 4 }
            """, in: dir)
            XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
                XCTAssertTrue(String(describing: error).contains("malformed table header"), "\(header): \(error)")
            }
        }
    }

    func testDuplicateProfileRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:9999/v1"
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("duplicate profile"), String(describing: error))
        }
    }

    func testDuplicateModelTableRefuses() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models."m"]
        context_window = 8
        max_tokens = 4

        [providers.omlx.models."m"]
        context_window = 16
        max_tokens = 8
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            XCTAssertTrue(String(describing: error).contains("duplicate model table"), String(describing: error))
        }
    }

    func testModelMissingFieldsRefuseLoudly() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = try writeConfig("""
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"

        [providers.omlx.models."m"]
        context_window = 8
        """, in: dir)
        XCTAssertThrowsError(try ProviderRegistry.load(url: url)) { error in
            let message = String(describing: error)
            XCTAssertTrue(message.contains("missing max_tokens"), message)
        }
    }

    func testProbeCapturedRequestsAllCarryPinnedTimeout() async throws {
        final class TimeoutLog: URLProtocol {
            nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
            nonisolated(unsafe) static var timeouts: [Double] = []
            override class func canInit(with request: URLRequest) -> Bool {
                Self.timeouts.append(request.timeoutInterval)
                return true
            }
            override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
            override func startLoading() {
                let (response, data) = Self.handler!(request)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            }
            override func stopLoading() {}
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [TimeoutLog.self]
        TimeoutLog.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, self.modelsBody(ids: ["GLM-5.3-Flash-oQ4e-mtp"]))
        }
        TimeoutLog.timeouts = []
        _ = try await ProviderProbe.run(profile: omlxProfile, key: "k", sessionConfiguration: configuration)
        XCTAssertEqual(TimeoutLog.timeouts, [ProviderProbe.timeoutSeconds, ProviderProbe.timeoutSeconds], "both the /health pre-probe and /models carry the pinned 5s timeout")
    }

    func testCrossOriginRedirectReportsTheRefusal() async throws {
        // A 302 response to another origin: the guard passes nil, URLSession
        // hands back the 3xx, and the probe reports the refusal plainly.
        final class Redirect3xx: URLProtocol {
            nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
            override class func canInit(with request: URLRequest) -> Bool { true }
            override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
            override func startLoading() {
                let (response, data) = Self.handler!(request)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            }
            override func stopLoading() {}
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Redirect3xx.self]
        Redirect3xx.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 302, httpVersion: nil, headerFields: ["Location": "http://evil.example.com/steal"])!, Data())
        }
        let result = try await ProviderProbe.run(profile: keylessProfile, key: nil, sessionConfiguration: configuration)
        XCTAssertFalse(result.ok)
        XCTAssertTrue(result.summary.contains("cross-origin redirect refused"), result.summary)
    }
}
