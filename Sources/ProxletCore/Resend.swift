//
//  Resend.swift
//  ProxletCore
//
//  Created by Aji on 17/12/26
//  Copyright © 2026 Aji. Licensed under the GNU General Public License v3.0.
//

import Foundation
import NIOHTTP1

extension Flow {
    /// True when the stored request body is a placeholder (binary) or cut at `maxBody`.
    public var hasPartialRequestBody: Bool { Self.isPartial(requestBody) }

    /// The recorded request with optional changes (a nil header value removes it); nil when it can't be sent again.
    public func resendRequest(method: String? = nil, url: String? = nil, headers changes: [String: String?] = [:],
                              body: String? = nil) -> ProxyRequest? {
        guard self.method != "CONNECT", !websocket, body != nil || !hasPartialRequestBody else { return nil }
        var changed = Set(changes.keys.map { $0.lowercased() })
        // A new body is plain text, whatever encoding the recorded one had.
        if body != nil { changed.insert("content-encoding") }
        let headers = requestHeaders.filter { !changed.contains($0.name.lowercased()) }
            + changes.compactMap { name, value in value.map { Header(name: name, value: $0) } }
        return ProxyRequest(method: method ?? self.method, url: url ?? self.url, headers: headers,
                            body: Data((body ?? requestBody).utf8), clientApp: app, clientDevice: device)
    }
}

/// `POST /resend` on the proxy port: proxlet-mcp sends a JSON `ProxyRequest`, the app runs it and answers with the new `Flow`.
public enum Resend {
    static let path = "/resend"

    /// JSON and a 127.0.0.1 Host are required so a web page can't call this (CORS preflight, DNS rebinding).
    static func accepts(_ head: HTTPRequestHead, clientIP: String?) -> Bool {
        head.method == .POST && head.uri == path && clientIP.map(AccessControl.isLocal) == true
            && head.headers.first(name: "content-type") == "application/json"
            && head.headers.first(name: "host")?.hasPrefix("127.0.0.1:") == true
    }

    static func respond(to body: Data, flows: FlowPipeline) async -> ProxyResponse {
        guard let request = try? JSONDecoder().decode(ProxyRequest.self, from: body),
              let flow = await flows.process(request, force: true).flow,
              let json = try? FlowStore.encoder.encode(flow) else {
            return ProxyResponse(status: 400, headers: [], body: Data("Invalid resend request".utf8))
        }
        return ProxyResponse(status: 200, headers: [Header(name: "Content-Type", value: "application/json")], body: json)
    }

    /// Sends `request` through the Proxlet app listening on `port`; returns the recorded flow.
    public static func send(_ request: ProxyRequest, port: Int) async throws -> Flow {
        var post = URLRequest(url: URL(string: "http://127.0.0.1:\(port)\(path)")!)
        post.httpMethod = "POST"
        post.setValue("application/json", forHTTPHeaderField: "Content-Type")
        post.httpBody = try JSONEncoder().encode(request)
        // Longer than a Map Local delay or the upstream timeout (60 s each).
        post.timeoutInterval = 90
        let config = URLSessionConfiguration.ephemeral
        config.connectionProxyDictionary = [:]
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        return try FlowStore.decoder.decode(Flow.self, from: try await session.data(for: post).0)
    }
}
