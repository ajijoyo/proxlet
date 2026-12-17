//
//  ResendTests.swift
//  ProxletCoreTests
//
//  Created by Aji on 17/12/26
//  Copyright © 2026 Aji. Licensed under the GNU General Public License v3.0.
//

import Foundation
@testable import ProxletCore
import XCTest

final class ResendTests: ProxletTestCase {
    private func recorded(_ url: String, body: Data = Data("{}".utf8), device: String? = nil) -> Flow {
        let headers = [Header(name: "Authorization", value: "old"), Header(name: "X-Keep", value: "1"),
                       Header(name: "Content-Encoding", value: "gzip")]
        return Flow(request: ProxyRequest(method: "POST", url: url, headers: headers, body: body, clientApp: "Shop", clientDevice: device),
                    response: ProxyResponse(status: 200, headers: [], body: Data()), startedAt: Date(), mocked: false, error: nil)
    }

    func testRequestChangesAndRefusals() throws {
        let flow = recorded("https://api.test/a")
        let same = try XCTUnwrap(flow.resendRequest())
        XCTAssertEqual(same.headers, flow.requestHeaders)
        XCTAssertEqual(same.body, Data("{}".utf8))

        let edited = try XCTUnwrap(flow.resendRequest(method: "PUT", url: "https://api.test/b",
                                                      headers: ["authorization": nil, "x-keep": "2"], body: "new"))
        XCTAssertEqual(edited.method, "PUT")
        XCTAssertEqual(edited.url, "https://api.test/b")
        XCTAssertEqual(edited.headers, [Header(name: "x-keep", value: "2")])
        XCTAssertEqual(edited.body, Data("new".utf8))

        let binary = recorded("https://api.test/a", body: Data([0xFF, 0xFE]))
        XCTAssertNil(binary.resendRequest())
        XCTAssertNotNil(binary.resendRequest(body: "text"))
        XCTAssertNil(self.flow("https://api.test", method: "CONNECT").resendRequest())
    }

    func testSendRunsDeviceRulesAndUpstreamThroughTheApp() async throws {
        let upstream = try await TestUpstream.start()
        let store = FlowStore()
        let proxy = ProxyServer(port: 0, ca: try CertificateAuthority.loadOrCreate(), pipeline: FlowPipeline(store: store))
        try await proxy.start()
        let port = try XCTUnwrap(proxy.boundPort)
        let device = UUID().uuidString
        try RuleStore.save(MockRule(id: "sim", urlPattern: "https://api.test/*", status: 299, body: "sim", devices: [device]))

        let mocked = try await Resend.send(try XCTUnwrap(recorded("https://api.test/a", device: device).resendRequest()), port: port)
        XCTAssertEqual(mocked.status, 299)
        XCTAssertEqual(mocked.device, device)
        XCTAssertEqual(mocked.app, "Shop")

        store.isRecording = false
        let echo = recorded("http://127.0.0.1:\(upstream.port)/echo")
        let real = try await Resend.send(try XCTUnwrap(echo.resendRequest(headers: ["Authorization": "new"])), port: port)
        XCTAssertTrue(real.responseBody.contains(#""authorization":"new""#), real.responseBody)
        XCTAssertEqual(FlowStore.load().map(\.id), [mocked.id, real.id])
        await proxy.stop()
        await upstream.stop()
    }

    func testEndpointRefusesWebPagesAndNetworkClients() {
        func accepts(_ type: String, host: String = "127.0.0.1:9191", ip: String = "127.0.0.1") -> Bool {
            Resend.accepts(.init(version: .http1_1, method: .POST, uri: "/resend", headers: ["Content-Type": type, "Host": host]), clientIP: ip)
        }
        XCTAssertTrue(accepts("application/json"))
        XCTAssertFalse(accepts("text/plain"))
        XCTAssertFalse(accepts("application/json", host: "evil.test:9191"))
        XCTAssertFalse(accepts("application/json", ip: "192.168.1.20"))
    }
}
